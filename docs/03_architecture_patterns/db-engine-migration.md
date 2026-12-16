# Patrón: migrar de un motor de base de datos embebido a uno cliente-servidor

Aplica al paso de un motor embebido (SQLite u otro basado en archivo) a uno cliente-servidor (PostgreSQL u otro) cuando la aplicación corre en contenedores. El cambio de motor no es solo un cambio de URL: cambia la red, la integridad referencial, el respaldo y los tipos de fecha. La higiene de las migraciones de esquema está en `migration-chain-hygiene.md` y en `tolerant-migrations.md`.

## Las cinco cosas que rompen

1. **El puerto.** Si otro servicio del host ya ocupa el puerto estándar del motor nuevo (por ejemplo, el proxy), publicar en el estándar rompe ese servicio. Usa otro puerto y publícalo solo en `127.0.0.1`.
2. **La red.** Un backend que corre en la red del host no resuelve nombres de contenedor: la URL es `localhost:<puerto publicado>`, nunca `nombre-contenedor:<puerto>`. No lo confundas con el DNS cacheado del proxy (`proxy-dns-cache-invalidation.md`): allí el nombre resuelve y la IP está vieja; aquí el nombre no existe.
3. **De dónde sale la URL real.** La URL de conexión se arma en el bloque `environment:` del Compose desde un `.env` del servidor (ignorado por git). `environment:` gana a `env_file:`, de modo que el valor del archivo versionado queda solo como referencia del motor anterior. Rotar la contraseña de la base es un cambio en ese `.env` y nada más.
4. **El cliente de dump.** Fija el cliente del motor en la imagen a la versión mayor del servidor (un `ARG` en el Dockerfile) y termina el `RUN` con una comprobación de versión que falle el build si el pin no quedó bien. Si sube el servidor, sube el pin en el mismo cambio.
5. **El motor anterior no se retira** hasta que el responsable lo ordene. El archivo íntegro es la red de seguridad; el script de respaldo y la configuración de pruebas conservan su camino hacia él.

## Post-mortem: el respaldo automático producía dumps que el servidor no podía restaurar

- **Síntoma:** `pg_restore: error: unsupported version (1.16) in file header`.
- **Causa raíz:** el script de respaldo corría el dump dentro del contenedor del backend, cuya imagen traía un cliente de una versión mayor más nueva que la del servidor. El formato de archivo de esa versión no lo lee el `pg_restore` del servidor. Restaurar con el cliente nuevo recupera los datos pero emite una opción que solo existe en la versión nueva; el servidor la rechaza y `pg_restore` sale con código 1, de modo que cualquier automatización concluye que falló.
- **Lo grave:** durante casi toda la migración el respaldo de cada arranque produjo archivos inservibles mientras el script imprimía «Completado» con un tamaño. Nada lo detectó.
- **Regla (aplica a cualquier motor):** un respaldo que nunca se restauró no es un respaldo. Todo cambio al script de respaldo se verifica **restaurando** un dump en una base de prueba y comparando conteos, no viendo que imprima «Completado». La prueba de restauración lo encontró en su primera ejecución real.
- **Detalles útiles:** respaldo rotativo (uno productivo y dos anteriores) en cada arranque; «solo respalda si cambió» requiere conservar la fecha de modificación al copiar archivos (`cp -p`, no `cp -f`).

## Claves foráneas: el motor viejo no las validaba

- Con las claves foráneas apagadas (el default de SQLite) y nunca encendidas por la aplicación, años de datos acumularon referencias a filas inexistentes. Una auditoría automática (script idempotente que cruza cada FK declarada con los datos) encontró dos huérfanas reales y la misma clase de error en las pruebas: dos casos insertaban un `user_id` inventado.
- **Regla:** audita las FK **antes** de mover los datos. Después de migrar, las pruebas validan integridad de verdad: un test que inserta un id inventado falla; crea la fila padre con un helper.

## Otras diferencias de comportamiento que aparecen tras el cambio

- **Fechas con zona horaria.** Las columnas pasan a ser con zona (aware) y tu helper de fecha devuelve aware; el camino SQLite de pruebas devuelve datetimes naive al leer. Comparar ambos lanza `TypeError`. Usa siempre el helper central de fecha y aplica una función `ensure_aware()` sobre el lado leído (no hace nada en el motor nuevo y corrige el viejo).
- **Longitud de columnas.** SQLite no impone la longitud de un `varchar`; el motor nuevo sí. Añade una prueba de longitud declarada y una de migración corrida en el motor real: un error solo visible en el motor de producción es el peor de detectar.
- **Booleanos y valores por omisión.** Usa expresiones portables (`sa.false()`/`sa.true()` en un gestor de migraciones; nunca texto `"0"`): SQLite acepta el entero y el motor nuevo lo rechaza.
- **Pool de conexiones.** Un endpoint de larga vida (WebSocket, SSE, streaming) retiene su sesión de base hasta terminar; cada socket mantenía una conexión `idle in transaction` y el pool se agotó, lo que provocó reinicios por el contenedor «autoheal» del vecino. Un endpoint así no conserva la sesión: tras usarla, `rollback`/`close`, o abre una sesión corta por operación. Prueba: la sesión no está en transacción con el socket abierto.
- **Entorno de pruebas.** El default de la URL de pruebas apunta al motor de producción, que solo existe en el servidor: desde el equipo de desarrollo fuerza el motor embebido (un wrapper de pruebas lo hace por ti). Con el entorno en modo producción la cookie de refresh sale con `Secure` y los tests de login fallan por el entorno, no por el código. Si una sesión de pruebas compartida queda en `PendingRollbackError`, arrastra a todos los tests siguientes: ante una cascada, busca el primero.

## Qué hacer si la base propia no responde

1. `compose ps`: el contenedor de la base debe estar `Up (healthy)`.
2. Reiniciar solo ese contenedor con el backend arriba es seguro si el entrypoint espera a la base en un loop (cubre lo que `depends_on` no).
3. Un `down && up -d` completo debe quedar sano en segundos y con `RestartCount=0`. Nunca toques contenedores ajenos (`shared-host-operations.md`).
4. **Rollback ensayado:** ensaya el regreso al motor anterior con un override de Compose que cambie solo la URL (ida y vuelta en segundos). Advertencia escrita: cualquier escritura durante esa ventana se pierde al volver, y el ensayo modifica el archivo del motor viejo. El procedimiento general está en `../04_workflows/backup-baseline-rollback.md`.

## Patrones de sincronización entre varias bases

Cuando la aplicación escribe en bases de otros sistemas que dependen de ella (credenciales, catálogos replicados):

- **No uses servidores enlazados para consultas masivas.** Suelen fallar por falta de mapeo de seguridad, por el coordinador de transacciones distribuidas o por latencia. En su lugar, consulta el catálogo de conexiones propio, busca el servidor del cliente registrado como conexión independiente y abre una conexión directa por IP.
- **Handshake seguro.** Si la base por omisión del registro no existe en el servidor destino, el login falla antes de ejecutar nada: fuerza la base inicial a la maestra del motor y califica las tablas con `[base_cliente].dbo.tabla`.
- **Validación previa a una actualización masiva.** `SELECT 1 ... WHERE clave = :v`; si existe, actualiza; si no, registra un «skip». Evita «0 filas afectadas» que ensucian logs y permite saltar servidores lentos.
- **Escritura dual.** Si varios sistemas cliente leen el mismo dato, puede haber que escribirlo en dos tablas con formatos distintos (codificado y plano). Hazlo por compatibilidad del sistema externo, no por diseño propio, y documéntalo.
- **Estados críticos.** Un estado que desencadena un proceso en varias bases no se edita con un checkbox: se muestra como insignia de solo lectura y cambia con botones de acción que manejan rollback y confirmación (`destructive-action-confirmation.md`).
- **Mayúsculas.** Si el sistema externo busca sin distinguir mayúsculas pero guarda en mayúsculas, normaliza en backend y frontend y compara con `LOWER(col) = LOWER(:v)`.
- **Escrituras multi-base sin transacción real:** compensación explícita ante fallo parcial y, si la compensación también falla, un error que diga exactamente qué quedó escrito.

## Qué registrar en el baseline tras migrar

El estado de datos de un baseline de ambiente cambia con el motor. Con un archivo embebido bastaba el hash del archivo; con un motor cliente-servidor registra: motor y versión, versión actual de la cadena de migraciones, conteo de las tablas con datos y tamaño del último dump. Un generador de baseline que sigue leyendo «el hash de un archivo SQLite» tras la migración queda desactualizado en silencio; actualízalo en el mismo cambio que el motor.

## Verificación del movimiento de datos

1. Respalda los dos lados antes de empezar y deja el motor anterior intacto.
2. Mueve los datos en una ventana acordada y compara conteos por tabla entre origen y destino.
3. Corre la auditoría de FK sobre el destino y la suite completa contra el motor nuevo (no solo contra el embebido de las pruebas).
4. Restaura el respaldo del destino en una base de prueba y compara conteos (la prueba del post-mortem).
5. Solo entonces retira, si el responsable lo ordena, cualquier camino al motor anterior; el script de respaldo y la configuración de pruebas conservan su soporte hasta ese momento.

## Ejemplo real (caso A)

Una consola administrativa pasó de SQLite a PostgreSQL con un contenedor propio. El puerto estándar lo ocupaba el proxy, el backend no resolvía el nombre del contenedor, y el respaldo de cada arranque produjo meses de archivos que el servidor no podía restaurar. El archivo anterior se conservó íntegro hasta nueva orden.

## Relacionado

- `migration-chain-hygiene.md`: nombres de revisión, heads y entrypoint.
- `tolerant-migrations.md`: idempotencia y seeds tolerantes.
- `deployment-hazards-catalog.md`: volúmenes, `down -v` y respaldo previo al deploy.
- `../04_workflows/backup-baseline-rollback.md`: respaldo, baseline y rollback ensayado.

## Checklist corto

- [ ] ¿Elegiste un puerto no estándar publicado solo en `127.0.0.1` y una URL con `localhost`?
- [ ] ¿El cliente de dump está fijado a la mayor del servidor y el build falla si no?
- [ ] ¿Restauraste un dump real en una base de prueba y comparaste conteos?
- [ ] ¿Auditaste las FK antes de mover datos?
- [ ] ¿Ensayaste el rollback y escribiste qué se pierde en la ventana?
- [ ] ¿Conservas el archivo del motor viejo hasta orden explícita del responsable?
