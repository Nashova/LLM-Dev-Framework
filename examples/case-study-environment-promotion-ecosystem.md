# Caso D: ecosistema con ramas por ambiente y promoción por PR

> Caso de estudio **anonimizado**. Los nombres, el dominio de negocio, las organizaciones, los hosts y las cifras identificadoras se omitieron o se generalizaron. Ver [`README.md`](../README.md) para el criterio de anonimización. Complementa al [Caso B](case-study-multi-repo-ecosystem.md), que describe cómo nació el orquestador de varios repositorios: este caso cubre lo que pasó después, cuando el equipo adoptó ramas por ambiente, promoción por PR y varias sesiones de asistentes de distintos proveedores.

## La forma del proyecto

- Un ecosistema de **varios repositorios de código** (una API, una SPA y algún módulo de apoyo) más un **repositorio raíz de documentación** que los reúne como submódulos y guarda la base de conocimiento, los diagnósticos y los traspasos.
- **Tres ramas de ambiente** por repositorio: desarrollo, staging y principal. Cada fusión en una de ellas despliega el ambiente correspondiente. El pipeline nunca escribe en las ramas.
- Un **gestor de trabajo** con work items (PBI, Bug, Task) en una secuencia de ids compartida, y políticas de rama que exigen revisor y work item enlazado.
- Un **equipo muy pequeño**: una persona dueña del producto, una o dos personas desarrolladoras y varias sesiones de asistentes LLM con scripts propios.
- Un **host de pruebas compartido** de poca memoria y un ambiente de producción de un solo servidor.
- El «Done» del tablero significaba, al principio, «fusionado en desarrollo». Eso cambió.

## Los retos reales

### Promover arrastra todo, no solo lo que prometiste

El equipo prometió liberar a producción dos arreglos de rendimiento. La rama de staging contenía ya unas dos decenas de commits de la API, otra decena larga de la SPA y dos migraciones que nadie había decidido liberar. Promover «solo los dos arreglos» era imposible sin un cherry-pick, y el cherry-pick entró en conflicto con las historias de las ramas.

Se adoptó la regla del **arrastre**: antes de prometer un cambio suelto, se calcula `origen..destino` por repositorio y se comunica lo que entraría junto. Un hotfix se libera como **un solo commit en tres PR**, uno por rama de ambiente. La explicación completa está en [`release-promotion`](../docs/04_workflows/release-promotion.md).

### La casilla que borra la rama del ambiente

Al fusionar un PR de promoción, la plataforma ofrece «borrar la rama de origen» y la casilla viene **marcada por defecto**. En un PR de staging hacia principal esa casilla borraba la rama de staging. Nadie lo notó hasta el siguiente despliegue. Desde entonces la casilla se desmarca en cada PR de promoción y las ramas de ambiente se protegen contra el borrado. Está en [`protected-branch-policies`](../docs/04_workflows/protected-branch-policies.md).

### Un 200 no es una fusión

La herramienta que cerraba PR imprimió «completado» y movió tres work items a Done. Los PR seguían activos, con conflictos. La plataforma devuelve 200 al aceptar la orden de completar; la fusión es asíncrona. Se corrigió la herramienta para que espere el estado final `completed`, exija que el fallo de fusión no aparezca en dos lecturas seguidas y no mueva nada a Done hasta producción. Además se distinguieron tres estados en los reportes: abierto, aprobado, completado. Mira [`pr-review-and-merge`](../docs/04_workflows/pr-review-and-merge.md).

Una variante: cerrar cuatro PR a la vez costó más de hora y media de espera, porque cada fusión invalida la validación de los demás. Se cierra uno por vez.

### La aceptación con criterio de Go/No-go

Antes de promover a producción un lote grande, se ejecutó una **matriz de aceptación** en el ambiente destino, con casos por letra (felices, límite, regresiones, rendimiento básico, permisos), con criterio de Go/No-go acordado con la persona dueña y con los datos de prueba limpiados y verificados (el borrado se confirma con un 404). Los hallazgos no bloqueantes se agruparon en un único Bug «de la ola siguiente», aceptado como riesgo por escrito. Las correcciones de la ronda salieron en un solo paquete con una Task por hallazgo, no en un PR por hallazgo. Mira [`acceptance-testing-pre-production`](../docs/04_workflows/acceptance-testing-pre-production.md).

### Diagnóstico de producción solo de lectura

Una queja de usuarios llevó a leer datos de producción. El clasificador de seguridad del entorno denegó la lectura hasta que la persona dueña dio un permiso **acotado**: solo `SELECT`, por la vía auditada, sobre esa base y para ese problema. Cuando el clasificador deniega, no se busca otra ruta: se pide permiso. El permiso no se hereda a otra tarea ni a otra sesión. El `UPDATE` correctivo lo redacta el asistente y lo ejecuta la persona autorizada. Mira [`production-incident-diagnosis`](../docs/04_workflows/production-incident-diagnosis.md) y el skill [`production-readonly-diagnosis`](../skills/production-readonly-diagnosis/SKILL.md).

### Pruebas de equivalencia para una optimización

Para demostrar que una optimización de rendimiento no cambiaba el comportamiento, se ejecutó la misma petición HTTP sobre la versión vieja y la nueva dentro de una transacción con rollback y se compararon respuesta y estado final de la base: casi un millar de casos, todos idénticos, entre éxitos y errores de validación. Las secuencias de la base no se revierten, así que los ids difieren y hay que normalizarlos antes de comparar; las marcas de tiempo también. Hubo una corrida de control para comprobar que el banco detectaba una diferencia inyectada. Mira [`equivalence-testing`](../docs/04_workflows/equivalence-testing.md).

### El estado 0 que parecía un fallo de validación

Las operaciones de guardado de una orden grande tardaban decenas de segundos y la red cortaba la respuesta antes. El servidor guardaba, pero el navegador veía «error desconocido» (estado 0) y algunos usuarios reintentaban, creando duplicados. La solución fue en capas: optimizar; en la interfaz, ante estado 0, releer el recurso a los 3, 10, 25 y 50 segundos y comparar la marca de actualización del servidor; y ofrecer una ejecución asíncrona opcional. Mira [`save-status-zero-verification`](../docs/03_architecture_patterns/save-status-zero-verification.md).

### Ejecuciones huérfanas

La ejecución asíncrona devolvía 202 con un id de ejecución y el cliente consultaba. Un servidor sin memoria mató el proceso y la ejecución quedó «en curso» para siempre. Se añadió un heartbeat y el cierre de huérfanas pasados 20 minutos, con una ruta de rollback para volver al modo síncrono. Mira [`background-jobs-heartbeat`](../docs/03_architecture_patterns/background-jobs-heartbeat.md).

### Instrucciones para varios asistentes sin duplicar reglas

Con asistentes de varios proveedores, cada uno tenía su propio archivo de instrucciones y las reglas **se duplicaron y divergieron**. Se dejó un archivo maestro como única fuente y los demás son **punteros delgados** que dicen «lee el maestro». Además se exigió que cada error crítico deje una entrada de postmortem. Mira [`llm-entry-file-design`](../docs/03_architecture_patterns/llm-entry-file-design.md).

### Economía de tokens como diseño de herramientas

La revisión de una sesión larga mostró que la mayor parte del costo venía de lecturas completas de archivos, salidas sin filtrar y heredocs fallidos. Se aplicaron: un mapa del archivo antes de leer más de unas 300 líneas, ejecutores de pruebas con salida filtrada y código de salida real, procesos largos en segundo plano y comandos de estado compactos para PR. Mira [`token-economy-and-context`](../docs/00_philosophy/token-economy-and-context.md).

## El lote de mejoras de proceso y por qué

Tras estos incidentes se juntó un lote reciente de mejoras de proceso, en dos commits:

1. Una auditoría estática de «solo lo cambiado» antes de compilar, una herramienta para leer comentarios de PR, una reescritura del ejecutor de pruebas del frontend y un skill de PR; además la regla `*.sh` en LF en `.gitattributes`.
2. Punteros delgados para los asistentes, sincronización directa del repositorio raíz por nombre de archivo, una herramienta de estado de PR y la opción de auditar solo lo cambiado.

Los motivos fueron cinco: reducir el retrabajo de PR (menos idas y vueltas por problemas mecánicos), recortar el costo en tokens, arreglar la causa de los saltos de línea de Windows en vez de parchearlos, hacer que todos los asistentes vean las mismas reglas y quitar fricción a los PR de documentación.

## Lo que se aplicó del framework

1. [Promoción de releases](../docs/04_workflows/release-promotion.md): arrastre, hotfix, orden API antes que SPA.
2. [Revisión y fusión de PR](../docs/04_workflows/pr-review-and-merge.md): estados, un PR por vez.
3. [Pruebas de aceptación antes de producción](../docs/04_workflows/acceptance-testing-pre-production.md): Go/No-go, paquete de correcciones.
4. [Diagnóstico de incidentes en producción](../docs/04_workflows/production-incident-diagnosis.md): lectura acotada.
5. [Pruebas de equivalencia](../docs/04_workflows/equivalence-testing.md).
6. [Estado 0 al guardar](../docs/03_architecture_patterns/save-status-zero-verification.md) y [trabajos en segundo plano](../docs/03_architecture_patterns/background-jobs-heartbeat.md).
7. [Diseño del archivo de entrada para asistentes](../docs/03_architecture_patterns/llm-entry-file-design.md) y [economía de tokens](../docs/00_philosophy/token-economy-and-context.md).
8. [Catálogo de incidentes](../docs/05_reference/incident-catalog.md): los síntomas de este caso aparecen indexados por área.

## La lección meta

El proceso de promoción se rompe por defaults de la plataforma (una casilla marcada, un 200 engañoso) y por lo que se afirma sin comprobar (qué arrastra un release, qué hay en producción). Cada vez, la regla útil fue **mecanizar la comprobación**: una herramienta que espera el estado real, una lista de arrastre calculada, una política que protege la rama. Lo que quedó solo como texto se repitió.
