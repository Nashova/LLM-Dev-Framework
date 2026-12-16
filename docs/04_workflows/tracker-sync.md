# Flujo: sincronizar el tracker interno con el gestor de tareas

Cuando un producto tiene un tracker de backlog dentro de la propia aplicación (módulos, pendientes, bitácora) y además un gestor de tareas externo (sprints, estados, commits, PRs), terminan siendo dos listas que no se hablan. Este documento describe cómo mantenerlas como dos vistas del mismo trabajo, con un sincronizador idempotente que simula primero y nunca borra.

## Propósito

- Que el usuario de la aplicación vea qué módulos existen y qué les falta sin salir de ella, y que el equipo vea sprint y esfuerzo en el gestor, sobre los mismos datos.
- Evitar el estado inicial típico: decenas de pendientes sin work item frente a PBIs sin módulo.
- Que todo hallazgo de backlog quede registrado y no se pierda en un chat.

## Cuándo aplica

Proyectos con un tracker propio dentro de la aplicación y un gestor externo. Si solo existe uno de los dos, basta [work-items-and-estimation.md](work-items-and-estimation.md).

## Precondiciones

1. Un campo de texto existente en el pendiente del tracker que pueda llevar el vínculo (ver «Dos vistas»).
2. Acceso a ambas APIs, con credenciales locales ignoradas por git.
3. Un CLI del tracker para operar el backlog desde la conversación (login, una operación y terminar; salida de texto compacta; reintentos con backoff ante 502/503/504; validación contra la CA interna pineada, nunca `verify=False`).

## Dos vistas del mismo trabajo

| Vista | Papel |
|---|---|
| Gestor de tareas | Sistema de trabajo: sprint, estado, responsable, commits, PRs, estimación |
| Tracker interno | Vista de producto: qué módulos existen, estatus, qué les falta, bitácora |

Mapeo:

- Epic = todo el proyecto. Feature = módulo del tracker. PBI = pendiente del tracker (y Task al comprometerlo en un sprint).
- Estado del Feature, derivado del módulo y sus PBIs: Done si está en producción sin nada abierto; New si es Discovery sin entregas o está pausado; In Progress el resto.
- Estado del pendiente: `pendiente` = New/Approved; `parcial` = Committed (o Approved con etiqueta `parcial`); `completo` = Done.
- El vínculo se guarda **en los propios datos**, en un campo existente del pendiente (por ejemplo `origen` = `PBI <id> | <origen original>`), no en una tabla aparte. Respeta el largo máximo del campo (el script recorta): más de eso y la base responde 500.

## Algoritmo del sync

Propiedades: **idempotente** (repetirlo no duplica), **simula primero** (el gestor valida cada parche sin guardar), **nunca borra**.

1. **Configuración**: da de alta módulos nuevos, corrige estatus desactualizados y cierra pendientes que el código ya resolvió, con una nota de bitácora que dice por qué.
2. **Estructura**: crea el Epic y un Feature por módulo; cuelga de su Feature los PBIs existentes y uniforma el título.
3. **PBIs base**: crea un PBI Done «de base» por cada módulo en producción sin PBI propio (alcance entregado antes, registrado retroactivamente y sin commits) y un PBI por cada pendiente sin vínculo.
4. **Hacia el tracker**: cada PBI del gestor que no esté en el tracker entra como pendiente (con nota si ya está Done).
5. **Estados distintos en un par**: gana el que cambió después (fecha de cambio del PBI contra actualización del pendiente). Riesgo: si los relojes difieren, puede pisar un cambio intencional.
6. **Features**: ajusta el estado de cada uno.

Cómo se verifica una corrida: la simulación sale validada por el gestor (en la primera corrida real de un caso, decenas de parches aceptados y ninguno rechazado); una segunda corrida en simulación debe responder «ya estaban sincronizados»; no queda ningún PBI sin Feature.

## Procedimiento para mantenerlo vivo

1. **Trabajo nuevo** puede nacer en cualquier lado (pendiente en pantalla o por CLI; PBI en el gestor colgado de su Feature). El siguiente sync lo refleja.
2. **Durante el sprint** se planea como siempre; cerrar en un lado equivale a cerrar en el otro (gana el más reciente).
3. **Al terminar un PBI**: Done en el gestor deja el pendiente `completo`. Deja además una nota en la bitácora del módulo con lo que cambió para el usuario y sube la `version` del módulo si cambió su comportamiento, con el manual al día.
4. **Cada semana y al cerrar el sprint**: sync en simulación, revisa, aplica; después reporte de sprint y carry-over ([sprint-control.md](sprint-control.md)).
5. **Módulo nuevo** en el tracker: el sync le crea su Feature. **Módulo retirado**: inactivo en el tracker y su Feature a Removed a mano.
6. **Pendiente ya resuelto por el código que sigue abierto**: se registra en una lista `reconciliar` con su motivo; no se cierra «porque sí».
7. **Pendiente cerrado por decisión de no hacerlo**: se marca `descartar: true`. Queda `completo` con nota en el tracker y su PBI pasa a **Removed**, nunca a Done. Done significa en producción; contarlo inflaría las entregas del reporte.

Qué revisa quien corra el sync:

- Que la simulación no proponga crear PBIs que ya existen (señal de un pendiente que perdió su vínculo).
- Que los PBIs nuevos cuelguen de un Feature: los que no, no entran al tracker y el script no los señala.
- Que el login del tracker responda: el proxy puede dar 503 con muchos logins seguidos, por eso se usa una sola sesión por corrida.

## Qué se deja fuera a propósito

| Fuera | Motivo |
|---|---|
| Crear Tasks | Se crean al comprometer en sprint; antes serían inventadas |
| Estimar o asignar sprint | Es decisión de planeación |
| Copiar la bitácora como comentarios del gestor | El historial de código ya vive en commits y CHANGELOG |
| Que un PBI Removed cierre su pendiente | Se revisa a mano |
| Juzgar pendientes que parecen verificaciones o decisiones | Se convirtieron en PBI sin juzgarlos; si no son trabajo, se cierran desde el tracker y el siguiente sync lo refleja |
| Títulos largos | Se fijan a mano en un mapa `titulos` del archivo de configuración |

El título del PBI sale de la «primera idea» del pendiente (función de corte de la primera oración); el mapa de títulos lo sobrescribe.

## Todo hallazgo de backlog se registra en el tracker, no solo en el chat

Antes, hallazgos reales (código huérfano, TODOs, deuda de seguridad de auditorías, funciones diferidas del CHANGELOG) quedaban dispersos en documentos de una sola sesión y se perdían. Regla permanente del dueño:

1. Cuando aparezca trabajo pendiente que no se resuelve en el momento (TODO real, función diferida, hallazgo de auditoría, decisión de producto sin tomar), se agrega al módulo correspondiente (`add-pendiente <módulo> "..." --origen "..."`); si no encaja, se crea el módulo antes.
2. **No aplica** a: lo resuelto en la misma sesión, falsos positivos de grep (la palabra TODO en prosa) ni deuda genérica sin archivo y línea citables.
3. Al cierre de un Discovery o lote, lista cada pendiente por separado con su pregunta y su recomendación; no resumas «faltan decisiones».

## Ejemplo real (caso de consola administrativa)

Un proyecto tenía un tracker interno con decenas de pendientes sin work item y un gestor con unas pocas decenas de PBIs sin módulo. El sincronizador creó el Epic, un Feature por módulo, PBIs base para los módulos ya en producción y un PBI por pendiente. La primera corrida se simuló completa y el gestor aceptó todos los parches; la segunda respondió «ya estaban sincronizados». Desde entonces el sync corre cada semana y al cerrar sprint.

## Verificación

- Segunda corrida en simulación sin cambios.
- Ningún PBI sin Feature; ningún pendiente sin vínculo que no esté justificado.
- Los estados Done del gestor coinciden con `completo` en el tracker; los descartados están en Removed.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Aplicar sin simular | PBIs duplicados o mal colgados |
| Descartar un pendiente pasando su PBI a Done | Entregas infladas |
| Vínculo mayor que el largo del campo | Error 500 en la base |
| Varios logins seguidos | 503 del proxy |
| Editar a mano el campo de vínculo | El pendiente pierde su par |

## Checklist

- [ ] Sync en simulación revisado antes de aplicar.
- [ ] Segunda corrida vacía.
- [ ] Nota de bitácora y `version` del módulo al terminar un PBI.
- [ ] Descartes marcados como `descartar` (Removed, no Done).
- [ ] Hallazgos nuevos registrados en el tracker en el mismo cierre.

## Relacionado

- [work-items-and-estimation.md](work-items-and-estimation.md), [sprint-control.md](sprint-control.md), [traceable-change-flow.md](traceable-change-flow.md).
- [../03_architecture_patterns/requirements-to-task-pipeline.md](../03_architecture_patterns/requirements-to-task-pipeline.md), [../02_governance_templates/requirements-tracking-template.md](../02_governance_templates/requirements-tracking-template.md).
