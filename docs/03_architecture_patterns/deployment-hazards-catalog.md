# Patrón: catálogo de peligros de despliegue (síntoma engañoso, causa raíz, regla, verificación)

Aplica a cualquier proyecto que despliega con Docker Compose (o algo equivalente) sobre uno o pocos servidores. Cada entrada de este catálogo nació de un incidente real en un host de pruebas: el síntoma que se ve casi nunca apunta a la causa, así que la entrada empieza por el síntoma engañoso y termina por la forma de verificarlo. El detalle de los incidentes de host compartido está en `shared-host-operations.md`; el de la cadena de migraciones, en `migration-chain-hygiene.md`.

## Cómo usar este catálogo

- Ante un despliegue que "salió bien" y aun así falla, busca el síntoma exacto aquí antes de revisar el código recién cambiado: la mayoría de estos fallos no tiene nada que ver con él.
- Cuando un incidente se repite, la regla escrita no basta: conviértela en un chequeo mecánico (pre-commit, script de deploy). Ejemplos de esa conversión están en cada entrada, en «Cómo verificar».
- Cada regla nueva se registra en el catálogo de incidentes del proyecto (`incident-log-pattern.md`) y, si es verificable, en el script de verificación.

## 1. CRLF en un script que corre dentro de un contenedor

- **Síntoma engañoso:** el contenedor del backend queda en bucle de reinicio y el log dice `exec ./entrypoint.sh: no such file or directory`, aunque el archivo existe.
- **Causa raíz:** una configuración de fin de línea automática del cliente de git (típica en Windows y, sobre todo, en worktrees) convirtió el script a CRLF al hacer checkout. El kernel Linux intenta ejecutar el intérprete `/bin/sh\r`, que no existe.
- **Regla:** todo `*.sh` que viaje a un contenedor se versiona en LF; el `.gitattributes` fija `*.sh text eol=lf`; nunca construyas una imagen desde un checkout que convierta finales de línea. Si un script se genera en tiempo de ejecución, genéralo con LF.
- **Cómo verificar:** el pre-commit busca el byte CR en cada `*.sh` rastreado (no te apoyes en `file`, que da falsos positivos) y corre `bash -n`. Antes de desplegar, `file <script>` no debe decir «CRLF».

## 2. 502 inmediatamente después del deploy (DNS cacheado por el proxy)

- **Síntoma engañoso:** deploy correcto, contenedores `Up`, y el navegador recibe `502 Bad Gateway` en las rutas de API.
- **Causa raíz:** el proxy resuelve el nombre del upstream una sola vez al arrancar; al recrear el contenedor en una red bridge cambia su IP y el proxy sigue con la vieja. El mecanismo y el reinicio del proxy están en `proxy-dns-cache-invalidation.md`.
- **Matiz sobre el patrón existente:** reiniciar el proxy en cada deploy es un parche, no la solución. Ese reinicio corta brevemente todo el tráfico (API y frontend) por un problema que solo afectaba a un upstream. La solución de fondo fue cambiar la topología: los upstreams corren en la red del host y el proxy los alcanza por un nombre estable que no cambia entre deploys; el script de deploy dejó de reiniciar el proxy. Si agregas otro servicio detrás del proxy en red bridge, usa el mismo patrón en vez de reintroducir el reinicio manual.
- **No lo confundas con:** un 502 por crash de arranque (error de import o sintaxis en un archivo crítico: nadie escucha en el puerto). Distínguelos con `docker logs <backend> --tail 40`; el pre-commit que parsea el AST de cada archivo modificado previene el segundo caso.
- **Cómo verificar:** tras el deploy, un `curl` al endpoint de salud público devuelve 200 sin haber reiniciado el proxy.

## 3. DNS split: el healthcheck falla pero el navegador abre

- **Síntoma engañoso:** el healthcheck de una aplicación interna da `ConnectTimeout`, pero la misma URL funciona desde el navegador del usuario.
- **Causa raíz:** el DNS del segmento donde vive el servidor resuelve el dominio corporativo a una IP pública bloqueada por el firewall; la IP interna sí es alcanzable.
- **Regla:** corrige con `extra_hosts` en el compose (`"host.dominio:IP_interna"`): conserva la URL pública, el certificado TLS sigue validando y el cambio queda versionado. Funciona también con la red del host. Antipatrón: cambiar la URL del healthcheck a la IP directa; falla con error de verificación de certificado porque este se emitió para el hostname.
- **Cómo verificar:** `curl` desde dentro del servidor a la URL pública; el script de estado revisa las sobrescrituras de `/etc/hosts` del contenedor.

## 4. Datos de infraestructura editados a mano en la base

- **Síntoma engañoso:** tras cambiar una IP, un puerto o un hostname en una tabla de configuración, la aplicación "acepta" el valor pero la red no responde.
- **Causa raíz:** esos valores también viven en el compose, el proxy, el firewall y los certificados. Editar la tabla con un cliente SQL los deja desincronizados.
- **Regla:** cambia datos de infraestructura solo desde la pantalla del módulo (valida y deja bitácora de auditoría), con un script que actualice también los archivos de infraestructura, o con un plan de implementación documentado. Nunca con un cliente SQL.

## 5. Claves de cifrado y de firmado: rotarlas tiene efectos distintos

- **Síntoma engañoso:** tras "rotar una clave por higiene", todos los usuarios pierden la sesión o, peor, ninguna contraseña guardada se puede leer.
- **Causa raíz:** la clave de firmado de tokens y la clave que cifra datos almacenados no son equivalentes. Rotar la primera invalida todas las sesiones (re-login global). Rotar la segunda vuelve indescifrables todos los secretos que cifró.
- **Regla:** no rotes la clave de cifrado de datos sin un plan de migración (descifrar con la vieja, recifrar con la nueva). Rota la de sesión solo para forzar un re-login, avisando antes. Lo que dice `secrets-management.md` sobre rotar secretos de automatización no aplica a estas claves; el detalle está en `secret-leak-incident-patterns.md`.

## 6. El volumen de la base sobrevive al deploy, y `down -v` lo destruye

- **Regla:** el volumen de datos persistente no se sobrescribe en el deploy (el paquete excluye los archivos de base; `up --build -d` recrea contenedores pero conserva volúmenes). `docker compose down -v` borra el volumen: solo para un reset total deliberado. Nunca borres el archivo de la base anterior tras migrar de motor sin orden explícita del responsable (ver `db-engine-migration.md`).
- **Cómo verificar:** antes de cualquier `down`, lee el comando completo y busca `-v`; haz el respaldo previo al deploy.

## 7. Una variable de build-time del frontend exige rebuild completo

- **Síntoma engañoso:** cambiaste la URL del API en el compose, reiniciaste, y los usuarios siguen llamando al endpoint anterior.
- **Causa raíz:** la variable se inyecta al compilar el bundle (argumento de build). Un `restart` no la cambia, y quien tenga el bundle viejo en caché seguirá con el valor anterior. Además, el frontend corre en el navegador: la URL debe apuntar al proxy público, nunca al nombre interno del contenedor backend. La relación con la configuración por rama está en `branch-per-environment-config.md`.
- **Regla:** al cambiar el argumento, despliega sin saltar el build del frontend.
- **Cómo verificar:** busca una cadena ASCII nueva en el bundle desplegado (ver «Verificación posterior al deploy»).

## 8. Versiones ancladas críticas

- **Causa raíz típica:** una librería SSH anclada a una versión menor porque las mayores posteriores dejaron de soportar un tipo de clave que usa el wrapper de túneles; un ORM donde `engine.connect()` no hace auto-commit; un cliente de dump que debe coincidir con la mayor del servidor.
- **Regla:** en el archivo de dependencias solo se agregan líneas; no cambies una versión anclada sin regresión completa; el motivo de cada pin se escribe junto al pin. Una actualización "de rutina" de una dependencia anclada es el origen habitual del bucle de reinicio tras un rebuild.

## 9. El antivirus elimina scripts con el patrón base64 + exec

- **Síntoma engañoso:** escribir un `.ps1` reporta éxito y el archivo no aparece en disco, o desaparece a los segundos.
- **Causa raíz:** el antivirus del equipo (reglas de reducción de superficie de ataque) detecta `decodificar base64 + exec(...)` como ofuscación de malware y lo pone en cuarentena sin avisar.
- **Regla:** para ejecutar código en un contenedor remoto no uses base64 más exec. Pásalo por stdin, con un heredoc en el servidor, o copia el archivo y ejecútalo. Mantén un script de estado que sirva de ejemplo a copiar (`windows-shell-pitfalls.md`).

## 10. Deploy por tar y sincronización destructiva: huérfanos y exclusiones

- **Síntoma engañoso (huérfanos):** tras adoptar un gestor de migraciones, el backend entra en bucle con «Multiple head revisions are present».
- **Causa raíz:** otra sesión había dejado en el servidor un archivo de migración que no existía en el repositorio local. Una extracción con `tar -xzf` sobrescribe pero no elimina, así que el archivo sobrevivió a todos los deploys y terminó dentro de la imagen por el `COPY`.
- **Fix:** extraer a un directorio temporal y sincronizar con `rsync -a --delete-after` contra el destino, con una lista de exclusiones común para todos los scripts de deploy (un solo lugar donde editarla).
- **Síntoma engañoso (exclusiones):** tras un deploy rutinario, el proxy entra en bucle con `cannot load certificate ... no such file`.
- **Causa raíz:** el directorio de certificados estaba (correctamente) en `.gitignore`, pero no en las exclusiones del rsync. Cualquier worktree o clon sin copia manual de los certificados empaquetaba el deploy sin ellos y el `--delete` los borraba del servidor. Ocurrió en dos sesiones distintas.
- **Regla:** todo sync destructivo necesita una lista de exclusión de todo lo que existe solo en el servidor (certificados, logs que escribe el cron del host, datos, archivos generados) y debe revisarse cada vez que aparece un nuevo tipo de archivo ignorado. Rotar un certificado es una acción explícita y aparte.
- **Cómo verificar:** antes de un deploy estructural, inspecciona el servidor (`find <dir> -name '*.py' -newer <compose>`); tras un incidente de certificados, recupera los archivos de un clon que los tenga, resincroniza sin rebuild y reinicia el proxy.

## 11. Un volumen nuevo nace `root:root`

- **Síntoma engañoso:** el módulo de respaldos falla siempre con `Permission denied` al escribir en el volumen recién montado.
- **Causa raíz:** montaste un volumen nombrado en una ruta que no existía en la imagen; Docker lo inicializa con propietario root. El contenedor corre como usuario sin privilegios y con `cap_drop: ALL`, así que ni `docker exec -u root` puede hacer `chown`.
- **Regla:** (a) fix permanente en el Dockerfile: `mkdir -p <ruta> && chown -R <usuario> <ruta>` como root antes de `USER`; (b) para un volumen ya creado el Dockerfile no es retroactivo (Docker copia solo en el primer montaje): `docker run --rm -v <nombre_real>:<ruta> alpine chown -R <uid>:<gid> <ruta>`; (c) Compose antepone el nombre del proyecto al volumen: si usas el nombre sin prefijo, creas en silencio un volumen distinto y huérfano. Confírmalo con `docker inspect <c> --format '{{json .Mounts}}'`.

## 12. Logs persistentes: fuera del código y fuera de un volumen

- **Regla:** los logs que debes conservar cuando algo se rompe viven en un directorio del host montado en el contenedor, ni dentro del árbol que el deploy sincroniza con `--delete` (los archivos rotados llevan fecha en el nombre y una exclusión `*.log` no los cubre) ni en un volumen nombrado (`volume prune` y `down -v` los borran). El script de deploy crea el directorio con el propietario correcto antes de `compose up`; si no, Docker lo crea como root y el contenedor sin privilegios no puede escribir. Si el backend avisa «los logs no se guardan en archivo», revisa el propietario del directorio, no el código.
- **Nunca registres** contraseñas, tokens, cabeceras `Authorization` ni cuerpos de petición.

## 13. Imágenes construidas en el equipo de desarrollo para hosts chicos

- **Síntoma original:** `npm run build` en un host de 2 GB de RAM compartido con otro equipo dejó el load average en tres cifras, el swap al 100 % y el host sin SSH ni web.
- **Regla:** construye las imágenes en tu equipo (mismo compose, mismo contexto y argumentos, plataforma forzada a la del servidor), sube solo las que cambiaron y levanta con `up -d --no-build`. Si el build falla, el servidor no se tocó.
- **Detección de cambios:** usa una huella de contenido (hash del árbol de git de la carpeta del servicio) guardada en el servidor como etiqueta; no compares IDs de imagen, porque dos almacenes de imágenes distintos dan IDs distintos para la misma imagen. La huella no cubre cambios en el compose ni en la imagen base: ten una bandera para forzar.
- **Rollback:** etiqueta la imagen que corre ahora como `previous` antes de cargar la nueva; revertir es intercambiar `latest` y `previous` y recrear solo ese servicio (repetirlo deshace el rollback). Un modo de simulación construye y dice qué subiría sin tocar el servidor.
- **Complemento:** `.dockerignore` obligatorio en backend y frontend; sin el del frontend, `COPY . .` copia el `node_modules` de Windows sobre el de Linux. Las etiquetas por commit se acumulan (~100 MB cada una): límpialas.

## 14. No despliegues desde una rama que no contiene las migraciones ya aplicadas

- **Síntoma engañoso:** el backend no arranca con «Can't locate revision» aunque nadie tocó migraciones.
- **Causa raíz:** el ambiente ya aplicó la migración de otra rama (otro PR aún sin fusionar) y tú desplegaste desde una rama basada en la principal que no la tiene.
- **Regla:** despliega siempre desde la rama que contiene todas las migraciones que el ambiente ya aplicó. Un archivo de migración se aplica una vez y se descubre en el siguiente arranque.

## 15. El entrypoint y el arranque de producción

El script de entrada (inicialización de base, respaldo, migraciones, servidor) es un archivo protegido: no se modifica sin un baseline previo del estado del ambiente (`../04_workflows/backup-baseline-rollback.md`). Un cambio ahí toca el arranque de todo el sistema.

## Checklist previa a cambios de infraestructura

- [ ] ¿Toca un archivo protegido (compose, Dockerfile, entrypoint, proxy)? Entonces rebuild completo y baseline previo.
- [ ] ¿Algún `.sh` quedó en LF?
- [ ] ¿El cambio es visible en el frontend o cambia una variable de build? Rebuild del contenedor, sin saltar el build.
- [ ] ¿Hay DNS u hosts de por medio? `extra_hosts`, no cambiar la URL.
- [ ] ¿Hay TLS? El certificado tiene SAN para el hostname o IP que vas a usar.
- [ ] ¿El volumen nuevo tiene propietario correcto para el usuario del contenedor?
- [ ] ¿La lista de exclusiones del sync cubre todo lo que vive solo en el servidor?
- [ ] ¿Las pruebas están verdes y el script de deploy termina en «exitoso»?
- [ ] ¿Verificaste la rama de origen contra las migraciones que el ambiente ya aplicó?

## Verificación posterior al deploy

1. El script de estado con healthchecks da todo OK. El endpoint de salud debe ser uno que solo responde 200 si toda la cadena (proxy a backend) está viva y no depende de un router concreto; un endpoint sin ruta (404) o que cae en el `index.html` de la SPA engaña. Corre el `curl` desde dentro del servidor contra `localhost` para evitar redirecciones a HTTPS del hostname público.
2. El healthcheck reintenta con espera (por ejemplo cada 5 s hasta 90 s) y acepta los códigos que la arquitectura considera sanos; un solo intento tras un `sleep` fijo produce falsos fallos mientras corren las migraciones.
3. Para un cambio de UI, busca en el bundle desplegado cadenas **ASCII** (atributos `data-*`, claves de almacenamiento, nombres de endpoint): el minificador escapa los acentos y una cadena con acento da «falta» aunque esté desplegada.
4. Prueba el verificador con un caso que debe fallar antes de confiar en él; si declaras un problema de infraestructura, repite el chequeo con un método independiente.
5. Orden de entrega: desplegar, verificar con éxito y solo entonces fusionar.

## Ejemplo real (caso A)

Una consola administrativa sobre un host de pruebas compartido acumuló, en pocos meses, la mayoría de las entradas de arriba: CRLF en el entrypoint, 502 tras cada rebuild, un archivo de migración huérfano en el servidor, certificados borrados por un sync destructivo (dos veces) y un build de frontend que dejó el host sin SSH. Cada una terminó como una línea numerada en el catálogo de cambios seguros del proyecto y, cuando se repitió, como un chequeo en el script de deploy o en el pre-commit.

## Checklist corto

- [ ] ¿El síntoma que ves está en este catálogo antes de que empieces a revisar código?
- [ ] ¿Cada incidente repetido tiene ya un chequeo mecánico y no solo una regla escrita?
- [ ] ¿La lista de exclusiones del sync destructivo está en un único archivo compartido por todos los scripts de deploy?
- [ ] ¿El deploy no reinicia el proxy como parche, sino que usa un nombre estable para los upstreams?
