# Reportar con honestidad y verificar con la herramienta correcta

Un reporte final de una IA se lee como un hecho. Si mezcla lo que se comprobó con lo que se supone, la persona decide sobre una base que no existe. Este documento fija cómo separar lo verificado de lo no verificado, cómo tratar los errores propios, cómo confirmar que algo quedó hecho y qué verificación habría evitado los errores más repetidos del asistente. Extiende `collaboration-style.md` §2 y §7 y el patrón `../03_architecture_patterns/verify-external-assumptions.md`.

## 1. Declarar lo que viste y lo que no pudiste verificar

Toda respuesta final separa dos listas.

1. **Verificado:** qué se comprobó y con qué método (lectura del código, medición, consulta de solo lectura, petición de red real, estado leído de la plataforma).
2. **No verificado:** qué se supone, qué no se pudo ejecutar y por qué (herramienta ausente, ambiente apagado, falta de acceso, visor que no admite clics).

Reglas:

- Lo visual que no se revisó a ojo se declara. Si el visor de PDF del panel no admitía clics, se dijo y se revisó por otro medio (captura larga del HTML y conteo de páginas).
- Cada comportamiento descrito en un manual se contrasta con el código antes de escribirlo. Se afirmó que un avatar era un botón y era decorativo.
- Las pruebas que se escribieron pero no se ejecutaron se reportan como tales.
- Los casos que no se pudieron consultar se listan como «no cubiertos» en lugar de omitirse.
- Cada cifra lleva cómo se midió y en qué entorno. Sin cronómetro, se dice «sin medir».
- Cada afirmación de estado lleva fecha («al corte del día X»). Dos documentos del mismo proyecto afirmaron cosas opuestas sobre si un pipeline validaba PR; ninguno tenía fecha.

## 2. Reportar los errores propios con sus consecuencias

El error silencioso es lo que no se tolera; el error dicho a tiempo se valora. Un error propio se reporta en cuatro pasos:

1. Decir que fue un error propio.
2. Dar el dato correcto y cómo se midió.
3. Decir qué efecto tuvo (si se publicó algo, se retira: se cierra el hilo y se explica, no se borra en silencio).
4. Dejar la regla que evita repetirlo.

Casos reales que debían reportarse: un comando demasiado amplio que fue bloqueado, una fusión hecha antes de entender por qué fallaba la verificación, un comando que no cambió nada y no avisó, un diagnóstico de «problema de infraestructura» que era un falso positivo del propio verificador, y un hallazgo previo propio que estaba mal (se corrige indicando cuál era el hallazgo y qué era en realidad, no se reescribe).

## 3. Documentar los errores en una tabla «qué pasó -> regla»

Los errores del asistente van a un documento de lecciones, organizado por área (proceso y CI, backend, frontend y pruebas, verificación y despliegue, shell y sistema operativo, capturas y manuales, seguridad y privacidad, comunicación).

| Columna | Contenido |
|---|---|
| Qué pasó | El hecho, con su mecanismo causal. Solo cosas que ocurrieron, no hipotéticas |
| Regla | Qué se hace distinto |
| Automatización | Si la regla ya la aplica un script o un hook, dónde |

Reglas del documento:

- Se lee antes de empezar un work item, en la sección del área que se va a tocar.
- Si algo se vuelve obsoleto, se corrige en el mismo PR.
- Cierra con una tabla de las automatizaciones que existen gracias a esas lecciones.
- Las reglas que se pudieron automatizar ya lo están; las demás se enlazan desde el archivo de entrada.

Ver también `../03_architecture_patterns/incident-log-pattern.md` y `../05_reference/incident-catalog.md`.

## 4. Desglosar cada pendiente de un lote

Al cerrar un lote o un discovery, no se resume en números («quedan 5 pendientes»). Cada pendiente lleva:

- un título legible (nunca solo el identificador; la persona no recuerda los números);
- su estado;
- la pregunta que requiere decisión;
- la recomendación de la IA.

| # | Pendiente | Pregunta para el responsable | Recomendación |
|---|---|---|---|
| 1 | Qué hacer con registros duplicados | ¿Se borran o se fusionan? | Fusionar; borrar pierde historial |

Todo lo observado durante una ronda de pruebas recibe un work item o una línea en «pendientes sin work item todavía». Nada se queda solo en el chat.

## 5. Ofrecer el seguimiento cuando un cambio deja algo desactualizado

Un cambio de interfaz (por ejemplo, un menú minimizable) dejó el manual de usuario describiendo el control anterior. Regla: al terminar, ofrecer el seguimiento y hacerlo en su propio work item. Un aviso del safety-check dispara el recordatorio cuando se tocan login, layout o navegación sin tocar los manuales. Los avisos de ese tipo no se ignoran por inercia; si se ignoran, se dice por qué.

## 6. Verificar que algo quedó hecho con la herramienta, no con el código HTTP

| Qué se afirma | Verificación incorrecta | Verificación correcta |
|---|---|---|
| «El PR quedó fusionado» | El 200 de la llamada de completar | Consultar el PR: estado `completed` y commit de merge presente. El 200 solo significa que la plataforma aceptó la petición; el merge corre después y puede quedar con conflictos |
| «Se desplegó» | Que el script terminó | El bundle o la imagen en ejecución coincide con la rama; el código nuevo está dentro del contenedor |
| «Producción tiene el cambio» | Una nota de estado | `git fetch` y comparar el diff de árbol entre ramas (no el mensaje de commit ni el conteo de commits) |
| «El dato se guardó» | Que la pantalla no mostró error | Leer el recurso desde el servidor y comparar la marca de actualización |
| «Las pruebas pasan» | Un «verde» impreso por el script | La línea `N tests, M failures` del propio ejecutor |

Reglas anexas:

- Al fusionar por cualquier vía (herramienta, botón, API) se comprueba, con el comando de estado, que el PR ya no figura como activo antes de dar el trabajo por cerrado.
- El orden de entrega es desplegar, verificar con éxito y solo entonces fusionar. Si la verificación falla, se entiende por qué antes de fusionar.
- Los verificadores se prueban con un caso que debe fallar. Una verificación de bundle marcaba «FALTA» para cadenas con acentos porque el minificador las escapa; el asistente la tomó por un problema de infraestructura. Las cadenas se buscan en ASCII.
- Los health checks esperan con reintentos y backoff. Una sola lectura segundos antes de que arranque el contenedor da un falso fallo.
- Antes de declarar un problema de infraestructura se repite el chequeo con un método independiente.

## 7. Definiciones de negocio: confirmarlas antes de construir

### Términos ambiguos

Un filtro se construyó llamando «nodo» a lo que el negocio llama «región» (y «nodo» era en realidad un cliente o una planta). Se rehízo el diseño. Regla:

1. Antes de construir una pantalla con vocabulario de dominio, escribe el glosario que usarás y confírmalo.
2. Si el responsable dice «como en el módulo X», copia el comportamiento y los componentes de ese módulo; no lo reinterpretes.

### Reglas que clasifican datos reales

Una categoría se implementó como «toda clave que empieza con T» y la regla real era «solo T1 y T5». Una regla que clasifica datos reales (qué claves cuentan, qué es «activo» o «vencido») se confirma antes de codificarla, así:

1. Muestra la lista de valores que existen y cuántas filas tendría cada uno.
2. Registra la regla con fecha y quién la confirmó.
3. Haz que viva en una sola función (no repartida entre SQL, servicio y pantalla).
4. Si la persona debe poder corregir el dato, guárdalo (columna propia; NULL = sin dato), calcúlalo al capturar o importar, y marca la contradicción con el origen como «por corregir» en vez de pisar la corrección.
5. Antes de proponer una regla nueva, dimensiona con una consulta: cuántas filas, qué clientes, qué valores. Distingue «sin dato» (un valor centinela) de dato válido.

Si la regla confirmada difiere del código, se declara y se abre un work item; no se corrige el código por cuenta propia.

## 8. Lo construido para un tipo de sesión se evalúa para todos

Un buscador cargaba solo si `user.id` era no nulo. Una sesión de otro tipo (id nulo por diseño, identificada por nombre de usuario) veía «Cargando...» para siempre.

- Todo cambio que dependa del usuario (menús, buscadores, permisos, preferencias, carga de datos) se evalúa para todos los tipos de sesión: usuario normal, sesión externa sin fila en la tabla de usuarios y usuario normal con perfil externo fusionado.
- Se prueba con una sesión de cada tipo, incluida una con `{ id: null, username: 'x' }`.
- Nunca se usa `user.id` como condición para cargar algo.
- Solo se excluye un tipo si el responsable lo dice, y entonces queda explícito en código y changelog.

## 9. Diagnósticos: orden y método

### Ante «no puedo entrar»

Mira primero la red, no las credenciales. Un servidor de desarrollo local apuntaba a un backend inexistente y el login mostraba «error de conexión»; parecía un problema de contraseña y era `ERR_CONNECTION_REFUSED`. Usa la lista de peticiones de red del navegador antes de pensar en credenciales.

### Ante «el servidor está lento» en un host compartido (solo lectura, en este orden)

1. Carga y memoria del host (`uptime`, `free -m`).
2. Consumo por contenedor (`docker stats --no-stream`).
3. Inspección del contenedor del backend: hora de inicio y bandera de OOM.
4. Logs del autoheal o del supervisor: ¿reinició algo?
5. Logs del backend anteriores al reinicio.
6. Conexiones de base de datos (sesiones `idle in transaction`).

Un backend con «Up X minutes» mientras el resto lleva horas casi siempre fue reiniciado por un health check que no respondió. En un host compartido se sospecha primero de un conflicto de puertos o recursos con un contenedor ajeno antes que de un bug propio, y nunca se tocan contenedores ajenos (`../03_architecture_patterns/shared-host-operations.md`).

### No adivinar identificadores de infraestructura

`psql` falló con «role does not exist» porque el usuario de la base no era el supuesto. No adivines el usuario ni variantes de nombres de columnas por prueba y error contra un sistema real. Consulta con la sesión de la propia aplicación, o pregunta a quien conoce el esquema.

### Cuando el resultado contradice lo esperado, primero el método

Antes de culpar al sistema pregunta: ¿qué código corre realmente (el desplegado o mis ediciones locales)? ¿hay un tope silencioso (un `limit` por omisión que trunca a 100 filas y produce una diferencia de conjuntos falsa)? ¿qué estado tiene la interfaz? Un arnés con datos simulados que muestra el comportamiento correcto no refuta a un usuario que sigue viendo el defecto.

## 10. Privacidad en capturas y documentos que salen de la organización

1. Nunca se captura la pantalla completa del sistema; solo el área de la aplicación a tamaño acotado. Si ocurre, se borra de inmediato y se avisa.
2. Las capturas de un manual no muestran datos reales (usuario, nombre del administrador, clientes).
3. Todo documento que salga de la organización se revisa por datos de personas, clientes y cuentas.
4. Los PDF no se publican abiertos; se sirven con sesión o con un enlace con vigencia.
5. Los documentos que mencionan secretos describen la ubicación y nunca el valor; las auditorías se marcan como confidenciales.
6. Dos capturas seguidas, usando la segunda (la primera puede salir a medio pintar tras una animación).
7. Los resultados con identificadores personales se reportan agregados o enmascarados.

## 11. Anti-slop

- Sin relleno («es importante notar que», «en el panorama actual», «en esta sección veremos»). Ir directo al hecho.
- Nombres que digan qué representa el dato; evita `data`, `result`, `temp`, `item`, `handleData()`.
- Frases con el mecanismo causal, no con adjetivos.
- Un documento no comenta sobre sí mismo.
- Cuando un texto largo se siente genérico, se revisa antes de entregarlo; no se hace por rutina.
- Idioma y tono acordados una sola vez, aplicados antes de escribir y no como corrección posterior.

## 12. Errores típicos del asistente y la verificación que los habría evitado

| Qué pasó | Verificación que lo habría evitado |
|---|---|
| Se editó la copia principal con rutas absolutas desde un worktree | `git rev-parse --show-toplevel` antes de editar; `git fetch` y comparar la base con la rama principal al empezar |
| Se afirmó que «124 kB equivalían a unas 45 líneas»; era el tamaño comprimido de una orden de más de 2,000 líneas | Decir «transferido» o medir el cuerpo; revisar método y estado de cada petición (dos peticiones con el mismo nombre eran GET y PUT) |
| Se proyectó un tiempo del ambiente de desarrollo desde el portátil sin calibrar | Calibrar el factor entre máquinas con una prueba común; usar una carga de prueba con el tamaño real |
| Se descartó una hipótesis porque una celda mostraba «1.0» (valor por defecto de la interfaz; el API enviaba null) | Leer el JSON de la respuesta, no la pantalla |
| Un script imprimió «en verde» con 14 fallos (leyó el código del último comando encadenado) | Leer la línea de resumen del ejecutor; no encadenar comandos tras él |
| Un hallazgo de revisión publicado era un error de ejecución propia (se corrió con filtro sin el proveedor necesario) | Reproducir con el comando oficial completo antes de publicar |
| Una corrección de datos solo en el sistema propio cuando la fuente de verdad era un sistema externo | Preguntar cuál es la fuente de verdad y si el cambio local es visible para el otro sistema |
| Conteos de «líneas» presentados como conteos de «entidades»; índices de campo desplazados en un formato posicional | Distinguir líneas de entidades en el informe; construir los índices desde la especificación y probar con un registro conocido |
| Una suite falló por poca memoria y workers huérfanos y se reportó como fallo de código | Correr la misma suite en la rama base y comparar las líneas base |
| La herramienta de cierre dijo «completado» y movió work items a Done con PR aún activos | Consultar el estado del PR; el work item pasa a Done solo en producción |
| «No existe» afirmado por un subagente que auditó una rama desactualizada | Verificar en el HEAD real antes de usar una afirmación negativa |
| Una pantalla quedó en blanco tras el despliegue; el build no lo detectó (variable usada antes de declararse) | Correr pruebas de render del frontend antes de desplegar; el build no prueba que la pantalla renderice |
| Una afirmación de rendimiento («20-45 s por consulta») sin medir; luego se midieron 1.6-2.3 s con picos | No publicar una cifra sin cronómetro; una ronda no basta; retirar la afirmación en el mismo documento |
| Un documento afirmaba un comportamiento por el título del PR, no por el diff | Leer el diff real; consultar el tipo del work item por API, no por el título |
| Pruebas con dobles ocultaron una diferencia de esquema (36 columnas reales, 34 en el doble) | Al menos una verificación de solo lectura contra la fuente real antes de dar un prototipo por confirmado |

## Checklist corto

- [ ] ¿Mi reporte separa «verificado» de «no verificado» y dice cómo verifiqué?
- [ ] ¿Cada afirmación de estado tiene fecha y cada cifra, método y entorno?
- [ ] ¿Reporté mis errores con su efecto y la regla que los evita?
- [ ] ¿Cada pendiente tiene título, pregunta y recomendación?
- [ ] ¿Ofrecí el seguimiento de lo que mi cambio dejó desactualizado, en su propio work item?
- [ ] ¿Confirmé el PR, el despliegue y el dato guardado con la herramienta y no con el código HTTP?
- [ ] ¿Probé mi verificador con un caso que debe fallar?
- [ ] ¿Confirmé los términos ambiguos y la lista de valores de toda regla que clasifica datos?
- [ ] ¿Evalué el cambio para todos los tipos de sesión?
- [ ] ¿Un resultado inesperado: ya descarté el método (código que corre, topes, estado de la UI)?
- [ ] ¿Las capturas y documentos que salen no muestran datos reales?

## Relacionado

- `collaboration-style.md`, `authorization-and-autonomy.md`, `session-continuity.md`
- `../03_architecture_patterns/verify-external-assumptions.md`, `incident-log-pattern.md`, `shared-host-operations.md`, `save-status-zero-verification.md`
- `../04_workflows/post-release-validation.md`, `pr-review-and-merge.md`
- `../05_reference/incident-catalog.md`, `lessons-by-theme.md`
- `../../skills/verify-before-claiming/SKILL.md`
