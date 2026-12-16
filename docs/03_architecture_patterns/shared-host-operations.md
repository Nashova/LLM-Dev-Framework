# Patrón: operar en un host compartido con otro equipo

Aplica cuando tu ambiente de pruebas (o producción) corre en un servidor que también hospeda el stack de otro equipo o proyecto, con sus propios archivos de Compose. Docker no reserva puertos ni memoria entre proyectos independientes: lo que hace el vecino puede tumbar tu servicio y lo que haces tú puede tumbar el suyo. Los peligros de despliegue que no dependen del vecino están en `deployment-hazards-catalog.md`.

## Incidente 1: otro stack se queda con tu puerto

- **Síntoma engañoso:** «el servidor no funciona», pero tus contenedores de backend y frontend están `Up (healthy)`. El puerto público responde 404 de otra aplicación.
- **Causa raíz:** tu proxy estaba caído (crash, poca RAM) justo cuando el otro stack se reinició con el mismo puerto de host; Docker no reserva puertos entre proyectos, así que el vecino se lo quedó y el tuyo ya no pudo volver a levantar. No quedó traza del contenedor desaparecido.
- **Regla:** si «no funciona» pero tus contenedores están sanos, sospecha primero de un conflicto de puerto. Corre `docker ps -a` **sin filtrar por proyecto** y busca quién tiene el puerto.
- **Fix no destructivo:** `docker compose up -d <solo el proxy>`. Si el puerto está ocupado falla con «port is already allocated» en vez de quedarse a medias. Si el conflicto es permanente, mueve **tu** mapeo a otro puerto, nunca el del vecino.

## Incidente 2: un contenedor ajeno en bucle de reinicio congeló todo el host

- **Síntoma engañoso:** además de la aplicación, SSH deja de responder: el puerto 22 no completa el handshake TCP y el de la aplicación acepta TCP pero nunca contesta HTTP. Es un host colgado, no un contenedor caído.
- **Diagnóstico sin poder entrar:** una prueba de conectividad por puerto separa los casos (ping responde, el 22 se rechaza, el de la aplicación da handshake sin respuesta HTTP). Tras reiniciar el host desde consola: `journalctl --list-boots` (el arranque anterior murió sin OOM ni pánico: congelamiento duro) y `journalctl -k -b -1` con privilegios. La firma del contenedor en bucle es una interfaz de red virtual de un bridge destruida y recreada cada pocos minutos durante más de una hora. `docker ps -a` señala el contenedor ajeno en `Restarting`.
- **Causa raíz:** un servidor de aplicaciones del vecino corría como PID 1 del contenedor y escribía su propio PID (=1) en un pidfile. En el arranque siguiente comprobaba si ese PID seguía vivo y, como el PID 1 siempre existe, daba falso positivo y salía. Borrar el pidfile a mano no sirve: el nuevo arranque vuelve a escribir `1`, y el archivo vive en la capa escribible del contenedor, no en un volumen. Un contenedor «autoheal» del mismo stack agravaba el bucle.
- **Regla:** ante «no funciona» con SSH también caído, sospecha primero de un congelamiento del host causado por un vecino y revisa el churn de red en el journal del arranque previo.

## Normas operativas en un host compartido

1. Nunca detengas, reinicies ni modifiques contenedores, redes o volúmenes de otro equipo. Avisa a su equipo.
2. Nunca descargues imágenes sin avisar: los contenedores auxiliares se lanzan con `--pull never` y una imagen que ya exista. Un «image not found» se arregla corrigiendo la imagen, no el flag.
3. Tu fix siempre es acotado y no destructivo (`up -d <un solo servicio>`), no un `down` completo.
4. Mide recursos (RAM, swap, load) antes y durante el deploy; el healthcheck posterior al deploy imprime la memoria libre.
5. Lo que instalas en el servidor es de solo lectura salvo decisión explícita del responsable.
6. El disyuntor protector corre fuera de los contenedores.
7. Sin SMTP ni webhook, el canal de aviso es un log persistente más un banner en el script de estado, que no se borra solo.
8. Antes de tocar configuración del host (por ejemplo, opciones de un montaje en `fstab`): respalda el archivo, aplica el cambio, prueba escribiendo como el usuario real del contenedor y deja escrito cómo revertir.

## Orden de diagnóstico de «está lento» o «no funciona»

1. Script de estado con healthchecks (solo lectura).
2. ¿Tus contenedores están sanos? Si sí, conflicto de puerto: `docker ps -a` completo.
3. ¿Hay banner del watchdog de host? Léelo antes de reiniciar nada.
4. Memoria, swap y load del host: un build o un trabajo pesado propio o ajeno suele ser la causa.
5. Si el host no responde por SSH, pruebas de puerto desde fuera y reinicio por consola; después journal del arranque previo.
6. Solo después, revisa el código. Todo lo anterior es de solo lectura.

## Watchdog de host contra contenedores en bucle

Un disyuntor, no una reparación: protege al host de un vecino que reinicia sin parar.

- **Dónde vive:** un timer de systemd del **host**, deliberadamente fuera de cualquier contenedor (si viviera dentro se habría congelado con todo). Corre cada 60 s, con un arranque 30 s después del boot.
- **Qué hace:** para cada contenedor que **no** empieza con el prefijo propio compara su `RestartCount` actual con el guardado unos 10 minutos antes (estado en un directorio por contenedor). Si subió 3 o más, ejecuta `docker update --restart=no` y `docker stop`, escribe en el journal (`logger -p daemon.crit`) y en un archivo de log persistente, y borra el estado para medir desde cero.
- **Qué no hace:** nunca toca contenedores propios (eso exige decisión humana) y no arregla la aplicación que entró en bucle. El umbral y la ventana quedan fijos en el script a propósito: es un script de emergencia de una sola función.
- **Aviso:** el script de estado muestra un banner mientras exista el archivo de log y **no se autoborra**: alguien debe revisarlo y borrarlo. Punto de extensión futuro: un `curl` a un webhook en el bloque de log, sin crear un mecanismo paralelo.
- **Variables:** prefijo propio, ventana, umbral, directorio de estado, archivo de log. Se instala a mano con privilegios, fuera del flujo de deploy.
- **Revertir:** `docker update --restart=<política> <c> && docker start <c>`, pero primero entiende por qué reinició.

## Colector de capacidad de solo lectura

Un script instalable en los servidores recoge CPU, RAM, disco y contenedores; la aplicación lo lee por SSH **sin privilegios**.

- Escribe solo en un directorio propio y su instalador no toca Docker, contenedores, firewall ni usuarios.
- Todo comando es fijo: nunca se arma con texto externo. No imprime variables de entorno ni argumentos de tareas programadas.
- `docker inspect` va siempre con `--format` de campos concretos; un `inspect` completo arrastraría secretos del bloque `Env`. Un test lo vigila con un `docker` falso cuya salida trae secretos.
- Los scripts van en LF y pasan `bash -n`.
- Una fuente que falla es «sin lectura», **no cero**: un cero engaña a los dashboards.
- No amplíes su alcance sin pruebas. Para listar tareas programadas, localízalas sin imprimir su contenido, porque puede incluir credenciales.

## Capacidad: un trabajo pesado a la vez

- Un trabajo pesado a la vez en el host (build, suite, importación). Un build de frontend dentro de un host de 2 GB lo dejó sin SSH; la salida es construir fuera del host (`deployment-hazards-catalog.md`, entrada 13).
- Pon un límite de memoria por contenedor; un worker de segundo plano sin límite con swap saturado dejó una API sin responder unos 14 minutos y la corrida quedó «en curso» para siempre. Los trabajos de segundo plano llevan latido y cierre de corridas huérfanas (`background-jobs-heartbeat.md`).
- `docker kill` cuenta como parada manual y la política `unless-stopped` no reinicia; un OOM real sí.
- Una prueba de capacidad en un ambiente chico que lo tumba **no es evidencia de un defecto de código**: sepárala en un discovery de capacidad (`../02_governance_templates/infrastructure-evaluation-template.md`).
- Si el host es de pruebas compartido, documenta las fechas de riesgo y las preguntas pendientes al responsable; sin decisión, no se implementa.

## Ejemplo real (caso A)

Una consola administrativa compartía host con otro producto. En pocas semanas hubo un puerto robado por el stack del vecino, un build que colgó el host y un contenedor ajeno en bucle que congeló todo. La respuesta fue un conjunto de normas de convivencia, un disyuntor en el host y el paso a construir imágenes fuera del servidor.

## Relacionado

- `deployment-hazards-catalog.md`: peligros de despliegue que no dependen del vecino.
- `secret-leak-incident-patterns.md`: qué no debe imprimir un colector.
- `limited-machine-discipline.md`: límites de memoria en hosts y equipos chicos.
- `../04_workflows/backup-baseline-rollback.md`: baseline y rollback antes de tocar el host.

## Checklist corto

- [ ] ¿Tu primer reflejo ante «no funciona» con contenedores sanos es `docker ps -a` sin filtro?
- [ ] ¿Tu fix toca solo tus servicios y nunca los del vecino?
- [ ] ¿El disyuntor corre en el host y está documentado cómo revertir?
- [ ] ¿El colector de capacidad distingue «sin lectura» de cero y no imprime secretos?
- [ ] ¿Hay un solo trabajo pesado a la vez y límites de memoria por contenedor?
