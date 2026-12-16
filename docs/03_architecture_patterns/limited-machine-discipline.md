# Patrón: disciplina para trabajar en una máquina limitada

Aplica a equipos de desarrollo con poca memoria (por ejemplo, 8 GB) que ejecutan Docker, un subsistema de Linux (WSL2) y suites de pruebas en el mismo equipo, y a servidores chicos donde se construye o se ejecuta trabajo pesado. Los síntomas (reinicios del motor de Docker, builds que mueren, suites con fallos de disco) se parecen a defectos de código y no lo son. Las trampas de shell están en `windows-shell-pitfalls.md`; el host compartido, en `shared-host-operations.md`; la preparación del entorno, en `dev-environment-reproducibility.md`.

## 1. Una sola carga pesada a la vez

- **Qué pasó:** el runner de pruebas del frontend y el del backend corriendo en paralelo reiniciaron el motor de Docker. En otro caso, los builds de Node fallaron por falta de memoria con Docker y WSL en marcha, y se agotó el límite de «commit» de Windows (errores `unexpected EOF`, fallos de fork en bash).
- **Regla:** serializa. Un solo trabajo pesado a la vez: un build, una suite, un conjunto de contenedores. Los workers huérfanos de corridas abortadas se esperan o se detienen por PID antes de reintentar.

## 2. Configuración de memoria y CPU

- **Subsistema de contenedores:** limita el consumo en el archivo de configuración de WSL. Ejemplo usado en una máquina de 8 GB: memoria 8 GB, 6 procesadores y 2 GB de swap. Usa solo WSL2.
- **Límites por contenedor de pruebas:** por ejemplo `--cpus 2 --memory 3g`, y ajusta el heap de Node (`NODE_OPTIONS=--max-old-space-size=2048`) para que quepa dentro del límite del contenedor.
- **Workers de pruebas:** limita el paralelismo del runner del frontend (dos workers) y del backend (tres o cuatro); abrir tantos workers como núcleos con poca RAM produce falsos fallos de `disk I/O error`. Agrupa por archivo en vez de repartir los tests de un mismo módulo entre workers.
- **No hibernes** el equipo durante la suite.
- **Mucho disco libre.** Un disco lleno se arregla purgando el caché de build; el disco virtual del subsistema no se reduce solo: `Optimize-VHD` falla con «archivo en uso» hasta ejecutar `wsl --shutdown`.

## 3. Esperar a que el motor de Docker responda

Docker Desktop puede estar apagado al día siguiente. El error «failed to connect to docker API» es esa causa. Espera a que `docker version` o `docker info` respondan antes de seguir; un script de prueba debería detectarlo y dejar el arranque del motor a quien lo necesita.

## 4. Apaga el motor y el subsistema solo si los arrancaste tú

Tras las pruebas, detén el motor y el subsistema para recuperar memoria, **pero únicamente si los arrancaste tú en esa sesión**: otro proceso del usuario puede estar usándolos. Para un build de Node que falla por memoria: detén contenedores, cierra Docker Desktop, `wsl --terminate` y `wsl --shutdown`; así la RAM libre pasó de unos 0.8 GB a unos 4.2 GB.

## 5. Tiempos que deben cambiar tus expectativas

- La primera construcción de la imagen de pruebas del backend puede tardar 15 a 25 minutos; el primer arranque de la suite tarda unos minutos en cargar y la aplicación 30 a 40 segundos en arrancar.
- La suite completa del backend puede tardar unos 17 minutos: se lanza en segundo plano y se espera la notificación.
- Cancelar un build en cola no lo detiene una vez asignado: el despliegue intermedio ocurre.

## 6. Un servidor chico no es un servidor de build

- **Qué pasó:** en un servidor de desarrollo con menos de 2 GB de RAM, el build de la imagen fue terminado por falta de memoria y dejó el agente de CI fuera de servicio 46 minutos. Arreglos: añadir swap, reiniciar la unidad con su nombre completo escapado (un comodín no coincide con unidades descargadas) y, sobre todo, **construir fuera del host** (`deployment-hazards-catalog.md`, entrada 13).
- Un job de varios miles de líneas murió por falta de memoria en un host de pruebas y la ejecución quedó «en curso» para siempre: ponle latido y cierre de corridas huérfanas (`background-jobs-heartbeat.md`).
- La prueba de capacidad que tumba un ambiente chico es evidencia de un límite del ambiente, no de un defecto de código (`shared-host-operations.md`).

## 7. Un contenedor con JVM que muere por falta de memoria (exit 137)

- **Síntoma:** el contenedor del motor de reportes se reinicia con código 137.
- **Causa raíz:** el heap de la JVM más la memoria **fuera del heap** (metaspace, hilos, buffers nativos) superó el límite del contenedor, y el kernel lo mató.
- **Regla:** deja margen entre el heap máximo y el límite del contenedor (por ejemplo, heap de 2048 MB con un límite de 3072 MB); añade un `HEALTHCHECK`; programa una limpieza periódica de los temporales que el motor acumula. Distingue un OOM real (la política `unless-stopped` reinicia) de un `docker kill` manual (cuenta como parada deliberada y no reinicia).

## 8. Fallos de entorno contra fallos de código

Una suite que falla por poca memoria, workers huérfanos, `disk I/O error` o pruebas que cruzan la medianoche no indica un defecto. Compara la misma suite en la rama base limpia y en la tuya (por ejemplo 370 fallos contra 347) para separar lo preexistente de lo nuevo; corre un archivo por proceso cuando hay contaminación; y si omites las pruebas con una bandera, dilo en el PR y muestra que los archivos relevantes pasaron aparte. Un test que falla a veces tiene causa: no subas su timeout sin entenderla.

## Señales de que el problema es el entorno

| Señal | Causa habitual |
|---|---|
| `unexpected EOF` o fallo de fork en bash | Límite de «commit» de Windows agotado |
| `disk I/O error` en una suite con SQLite | Demasiados workers para la RAM disponible |
| `failed to connect to docker API` | Motor de Docker apagado o aún arrancando |
| Contenedor en `Exited (137)` | Falta de memoria (OOM) |
| Fallo en un archivo que no tocaste, solo cerca de la medianoche | Fechas calculadas al importar el módulo de pruebas |
| Una suite que tarda el doble de lo habitual | Otro trabajo pesado en marcha o workers huérfanos |

Ante cualquiera de ellas, repite el chequeo con un método independiente antes de declarar un defecto de código o un problema de infraestructura.

## Orden de acciones cuando el equipo se queda sin memoria

1. Detén lo que lanzaste tú (contenedores, servidores de desarrollo) por PID o por nombre de contenedor propio, nunca por nombre de imagen.
2. Cierra Docker Desktop y, si lo arrancaste tú, termina el subsistema (`wsl --shutdown`).
3. Vuelve a medir la RAM libre.
4. Relanza solo la carga que necesitas, con límites explícitos de memoria y CPU.

## Ejemplo real (caso B)

En el equipo de desarrollo de un ecosistema multi-repo con 8 GB de RAM, correr el runner del frontend y el del backend a la vez reinició Docker. La solución fue la combinación de arriba: una sola carga pesada, límites por contenedor (`--cpus 2 --memory 3g`), workers acotados, esperar al motor y cerrarlo al terminar. El servidor de desarrollo de 2 GB mostró lo contrario: allí nada de esto basta y el build se hace fuera del host.

## Relacionado

- `dev-environment-reproducibility.md`: suite en contenedores y su costo.
- `shared-host-operations.md`: un trabajo pesado a la vez en el host.
- `deployment-hazards-catalog.md`: construir imágenes fuera del servidor.
- `../00_philosophy/token-economy-and-context.md`: salida compacta y ejecución en segundo plano.

## Checklist corto

- [ ] ¿Corre una sola carga pesada (build, suite, contenedores) a la vez?
- [ ] ¿El subsistema de contenedores y cada contenedor de pruebas tienen límites de memoria y CPU, y el heap de Node cabe dentro?
- [ ] ¿Esperaste a que `docker info` responda antes de lanzar la suite?
- [ ] ¿Apagas el motor y el subsistema solo si los arrancaste tú?
- [ ] ¿Los builds corren fuera de los hosts chicos?
- [ ] ¿Comparaste contra la rama base antes de culpar al código por un fallo de suite?
