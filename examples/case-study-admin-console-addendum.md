# Caso A, segunda etapa: la consola administrativa en operación

> Caso de estudio **anonimizado**. Los nombres, el dominio de negocio, las organizaciones, los hosts y las cifras identificadoras se omitieron o se generalizaron. Ver [`README.md`](../README.md) para el criterio de anonimización. Esta adenda continúa el [Caso A](case-study-admin-console.md): ahí se cuenta cómo nació la consola y su primer ciclo de incidentes; aquí se cuenta qué pasó cuando la consola creció, compartió servidor con otro producto y empezó a actuar sobre recursos de clientes.

## Qué cambió respecto de la primera etapa

- La consola pasó de un puñado de módulos a **decenas**, con **subperfiles por módulo** y **alcance por región y cliente** encima del control de acceso en cascada que ya existía.
- Se migró el **motor de base de datos** de uno embebido a uno servidor.
- El despliegue vivía en un **host compartido** con otro producto del mismo equipo, de poca memoria.
- Aparecieron **tareas programadas** con efecto sobre carpetas compartidas de clientes.
- La documentación dejó de ser apoyo y se volvió un entregable: **manuales de usuario** y una **base de conocimiento**.
- Un equipo de una o dos personas más asistentes LLM; el costo de contexto se volvió un problema operativo.

## Los retos nuevos

### Cambio de motor de base de datos

El motor embebido ya no alcanzaba y se migró a uno servidor. La migración trajo cinco trampas: un puerto no estándar publicado solo en la interfaz local (el estándar era del proxy); el backend con red del host no resolvía nombres de contenedores, así que la URL real vive en el `.env` del servidor y `environment:` gana a `env_file:`; el cliente de volcado debía fijarse a la versión mayor del servidor, con una comprobación al construir la imagen; el motor anterior **no se retira** sin orden del dueño; y el motor nuevo **sí valida claves foráneas**: aparecieron dos referencias huérfanas y pruebas con ids inventados que el motor anterior toleraba. Además, el motor anterior no impone longitudes de columnas, y un error de revisión de migración demasiado larga solo se veía en el motor real. Mira [`db-engine-migration`](../docs/03_architecture_patterns/db-engine-migration.md).

El incidente más caro fue un **respaldo que no se podía restaurar**: el script imprimía «Completado» con un tamaño razonable, pero el cliente de volcado era más nuevo que el servidor y la restauración fallaba por versión de formato. Un respaldo que nunca se restauró no es un respaldo; desde entonces se restaura y se comparan conteos. Mira [`backup-baseline-rollback`](../docs/04_workflows/backup-baseline-rollback.md).

### Host compartido y vigilante

El host lo compartían dos productos. Aparecieron fallos que no eran del código propio: otro stack tomaba un puerto y respondía un 404 ajeno con los contenedores propios sanos; un contenedor vecino en bucle de reinicios congeló todo el host. El diagnóstico salió del log del kernel del arranque anterior; la mitigación fue un **temporizador del host** (un circuit breaker) que detiene los contenedores que no son propios tras unos pocos reinicios en pocos minutos y avisa en el status, sin autodestruirse. Y una regla fija: **nunca se tocan contenedores ajenos**; ante un conflicto de puertos se levanta solo el proxy propio. Dos extras: un endpoint de larga vida (un WebSocket) dejaba la sesión de base `idle in transaction`, agotaba el pool y el autoheal del vecino reiniciaba el backend; y el reinicio del proxy en cada despliegue, que una guía recomendaba, tumbaba brevemente todo el tráfico, así que el arreglo de fondo fue un **nombre estable con red del host** y dejar de reiniciar el proxy. Mira [`shared-host-operations`](../docs/03_architecture_patterns/shared-host-operations.md) y [`proxy-dns-cache-invalidation`](../docs/03_architecture_patterns/proxy-dns-cache-invalidation.md).

### Tareas programadas con efecto sobre recursos de clientes

Una tarea nueva debía mover archivos en una carpeta compartida de un cliente. La rodearon seis salvaguardas, todas nacidas de incidentes cercanos:

1. La tarea **nace inactiva**: la primera corrida la hace la persona dueña.
2. **Simula** por omisión y solo una bandera aplica.
3. El contenedor de la aplicación sigue en modo `:ro`; el cambio lo hace un **contenedor auxiliar efímero** con el montaje mínimo y sin descargar imágenes.
4. Mueve por **renombrado**, no copiando y borrando.
5. Un **interruptor apagado de fábrica**, un tope de archivos por corrida (se empieza en unas pocas decenas) y una bitácora de movimientos.
6. Si el montaje no existe, Docker crea una carpeta vacía en su lugar: se comprueba el montaje y se usa la propagación adecuada; el auxiliar corre con el uid:gid del propietario del montaje porque `--user 0` sin capacidades no puede crear carpetas en el recurso de red.

Mira [`scheduled-tasks-with-side-effects`](../docs/03_architecture_patterns/scheduled-tasks-with-side-effects.md) y [`recurring-automation`](../docs/04_workflows/recurring-automation.md).

### Subperfiles por módulo y alcance por región y cliente

El rol único del Caso A ya no bastaba para algunos módulos. Se añadió un **subperfil por módulo**: se siembra en la migración **conservando el acceso que cada usuario ya tenía**, se protege con una guarda de endpoint y un hook de interfaz, y se cumple a la vez que el rol (el rol es el techo). Encima, el **alcance por región y cliente**: sin alcance no se ve nada, el fuera de alcance responde 404 y el administrador ve todo. Una decisión explícita: Usuarios, Navegación y Conexiones son solo para el administrador, sin desglose por función. Mira [`rbac-extensions`](../docs/03_architecture_patterns/rbac-extensions.md).

Un fallo útil: una búsqueda rápida de módulos cargaba solo si el usuario tenía id, y las sesiones de otro tipo (con id nulo) se quedaban en «Cargando módulos…» para siempre. Desde entonces los cambios que dependen del usuario se evalúan para **todos los tipos de sesión**.

### Linter con línea base

Con decenas de pantallas, las reglas de diseño decididas (sin colores fijos, sin gradientes, todo `fixed` en portal, sin scroll global, cabeceras alineadas) se escribieron como un linter de doce reglas con una **línea base congelada**: bloquea las violaciones nuevas y deja las heredadas, que solo pueden disminuir. Incidentes que lo justificaron: tokens inexistentes que no rompen el build, colores fijos que se leían mal en el otro tema, un modal que devolvía `null` y dejaba un fondo fantasma, una animación con modo de espera que dejaba la pantalla en blanco. Un módulo llegó a reescribirse **cuatro veces en 48 horas** por errores ya documentados; se resolvió con un índice archivo:línea de los patrones resueltos y la regla «copia la pantalla viva». Mira [`ratchet-linter-baseline`](../docs/03_architecture_patterns/ratchet-linter-baseline.md) y [`ui-design-rules-as-code`](../docs/03_architecture_patterns/ui-design-rules-as-code.md).

### Economía de tokens

Se midió el gasto de una temporada: más de la mitad iba a lecturas repetidas, sondeos de «¿ya terminó?» y la salida larga de los envíos. Se aplicaron un mapa de archivo antes de leer, un envolvente de salida corta, un comando de estado al retomar, parches con librería en lugar de heredocs, un divisor de archivos JSX grandes por AST y un archivo de entrada de unos 14 KB (antes casi 35) con una referencia detallada aparte. Un agente de exploración amplio gastó más de cien mil tokens y no aportó más que una búsqueda directa. Mira [`token-economy-and-context`](../docs/00_philosophy/token-economy-and-context.md) y [`llm-entry-file-design`](../docs/03_architecture_patterns/llm-entry-file-design.md).

### Documentación como producto: manuales y base de conocimiento

Los **manuales de usuario** tienen un proceso (tipos y alcance, diez pasos, capturas solo del panel a tamaños fijos, sin datos reales, versión en cinco lugares, PDF generado con el navegador y revisado sin visor, publicación dentro de la imagen con un manifiesto y una prueba de PDF huérfano). Una política: todo work item que cambie la interfaz revisa sus manuales. Una captura de pantalla completa mostró aplicaciones privadas; desde entonces solo se captura el panel.

La **base de conocimiento** exige que todo hallazgo se registre en el mismo commit con fecha y método de verificación; lo que queda solo en el chat se vuelve a investigar. Una tabla de cobertura dice qué se verificó y cómo. Mira [`user-manuals-process`](../docs/04_workflows/user-manuals-process.md) y [`knowledge-base-operations`](../docs/04_workflows/knowledge-base-operations.md).

## Incidentes nuevos y reglas que dejaron

| Qué pasó | Regla |
|---|---|
| Un identificador de revisión de migración de más de 32 caracteres hizo entrar al backend en bucle de reinicios; volvió a pasar dos días después. | Una comprobación previa al commit; no basta con documentarlo. |
| Un script de despliegue con borrado posterior eliminó los certificados del servidor, dos veces. | Toda sincronización destructiva lleva exclusiones de lo propio del servidor. |
| Un volumen nuevo era `root:root` y el proceso, sin privilegios, no podía escribir ni con `exec -u root`. | Crea el directorio con su propietario antes de levantar el servicio. |
| Los logs rotados se perdían con cada despliegue. | Logs persistentes fuera del código y de los volúmenes. |
| La construcción de la imagen en el host de 2 GB lo dejó colgado. | Construye fuera del host y despliega imágenes; etiqueta `:previous` para el rollback. |
| Un antivirus eliminó scripts que usaban `base64` y `exec`. | No uses ese patrón. |
| Una contraseña estaba documentada como guardada en un archivo ignorado por git que nunca existió. | Documenta lo que existe; el getter falla si falta el archivo. |
| Una consulta «de solo lectura» a otra base conectaba como superusuario. | La barrera real es la transacción de solo lectura de la sesión. |
| Un módulo nuevo olvidó el escape de SQL en ocho sitios. | Parámetros enlazados en todas partes; los identificadores, de literales fijos. |
| Se propuso rotar la clave de cifrado de datos. | No se rota sin plan de migración: la clave de sesión obliga a un re-login global y la de la bóveda deja todo lo guardado ilegible. |

La lista completa está en el [catálogo de incidentes](../docs/05_reference/incident-catalog.md).

## Lo que se aplicó del framework

1. [Migración de motor](../docs/03_architecture_patterns/db-engine-migration.md) y [respaldos que se restauran](../docs/04_workflows/backup-baseline-rollback.md).
2. [Operación de host compartido](../docs/03_architecture_patterns/shared-host-operations.md).
3. [Tareas programadas con efectos laterales](../docs/03_architecture_patterns/scheduled-tasks-with-side-effects.md).
4. [Extensiones de RBAC](../docs/03_architecture_patterns/rbac-extensions.md) sobre la [cascada ya existente](../docs/03_architecture_patterns/rbac-cascade.md).
5. [Linter con línea base](../docs/03_architecture_patterns/ratchet-linter-baseline.md).
6. [Economía de tokens](../docs/00_philosophy/token-economy-and-context.md).
7. [Manuales de usuario](../docs/04_workflows/user-manuals-process.md) y [base de conocimiento](../docs/04_workflows/knowledge-base-operations.md).

## La lección meta

En la primera etapa las reglas nacieron de incidentes dentro del código. En la segunda, de incidentes **entre** el código y lo que lo rodea: el host, el motor, los recursos del cliente y las personas que usan lo que se documenta. Lo que más repitió incidentes fueron las reglas que solo existían como texto; lo que más los evitó fueron las comprobaciones mecánicas: el linter con línea base, la restauración de respaldos, el interruptor apagado de fábrica y el borrado con exclusiones.
