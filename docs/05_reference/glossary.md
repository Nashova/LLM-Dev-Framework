# Glosario

> Términos que el framework usa con un sentido preciso. Cada definición ocupa de una a tres líneas y enlaza al documento que la desarrolla. Están en orden alfabético.

**Arrastre.** Todo lo que entra en una promoción además de lo que se quería liberar: una rama de ambiente lleva consigo cada commit y migración pendientes. Se calcula antes de prometer un cambio suelto. Mira [`release-promotion`](../04_workflows/release-promotion.md).

**Banner histórico.** Aviso al inicio de un documento obsoleto que conserva su contenido pero indica que ya no manda. Mira [`knowledge-base-operations`](../04_workflows/knowledge-base-operations.md).

**Baseline / línea base.** Instantánea reproducible del sistema en un momento sano (código, datos, configuración, documentación y etiqueta). También designa la lista congelada de violaciones heredadas de un linter o de fallos preexistentes de una suite. Mira [`backup-baseline-rollback`](../04_workflows/backup-baseline-rollback.md) y [`ratchet-linter-baseline`](../03_architecture_patterns/ratchet-linter-baseline.md).

**Bitácora.** Documento fechado que sustituye a la memoria del chat: resumen, cronología, decisiones que no se reabren, estado y pendientes. Mira [`bitacora-template`](../02_governance_templates/bitacora-template.md).

**Bug.** Work item que describe un defecto en comportamiento existente. Comparte la secuencia de ids con los demás tipos. Mira [`work-items-and-estimation`](../04_workflows/work-items-and-estimation.md).

**Caso de estudio anonimizado.** Relato de un proyecto real sin nombres, dominio ni cifras identificadoras. Mira [`README.md`](../../README.md).

**Checklist de aceptación (matriz A-I).** Lista de casos agrupados por letra que se ejecuta en el ambiente destino antes de promover. Mira [`acceptance-testing-pre-production`](../04_workflows/acceptance-testing-pre-production.md).

**Clasificador.** Control de seguridad del entorno que deniega acciones sin permiso explícito. No se elude: se pide permiso o se ofrece un procedimiento autoservicio. Mira [`authorization-boundaries`](../../skills/authorization-boundaries/SKILL.md).

**Dato centinela.** Valor que significa «sin dato» pero tiene forma de dato válido. Mira [`data-and-query-pitfalls`](../03_architecture_patterns/data-and-query-pitfalls.md).

**Discovery.** Etapa de análisis, diseño y planeación previa a construir; produce un documento revisable por el dueño y suele viajar en un PR sin fusionar. Mira [`discovery-stage`](../04_workflows/discovery-stage.md) y [`discovery-template`](../02_governance_templates/discovery-template.md).

**Doble envío.** Dos solicitudes iguales que llegan casi a la vez (doble clic o reintento). Se contiene con bloqueo, idempotencia y guarda en la interfaz. Mira [`double-submit-and-locking`](../03_architecture_patterns/double-submit-and-locking.md).

**Done.** Estado de un work item que ya está en producción y verificado. Fusionado en desarrollo no es Done. Mira [`work-items-and-estimation`](../04_workflows/work-items-and-estimation.md).

**Estado 0.** Respuesta de red sin código HTTP: el navegador no recibió respuesta aunque el servidor pudo terminar. No es un error de validación. Mira [`save-status-zero-verification`](../03_architecture_patterns/save-status-zero-verification.md).

**Excepción auditable.** Salida del flujo normal (por ejemplo, sin work item) que exige motivo escrito y queda registrada. Mira [`traceable-change-flow`](../04_workflows/traceable-change-flow.md).

**Golden master.** Resultado de referencia de una versión que se compara contra otra para probar equivalencia: misma petición, misma respuesta y mismo estado de datos. Mira [`equivalence-testing`](../04_workflows/equivalence-testing.md).

**Go/No-go.** Criterio acordado de antemano que decide si una promoción procede, con la lista de defectos que bloquean y los que se aceptan como riesgo. Mira [`acceptance-test-plan-template`](../02_governance_templates/acceptance-test-plan-template.md).

**Handoff.** Documento de traspaso que permite continuar un frente sin el chat anterior: prompt de arranque, estado, decisiones cerradas y lo que no se rehace. Mira [`session-handoff-template`](../02_governance_templates/session-handoff-template.md).

**Heartbeat.** Señal periódica de que un proceso largo sigue vivo; permite cerrar como huérfana una ejecución cuya señal se detuvo. Mira [`background-jobs-heartbeat`](../03_architecture_patterns/background-jobs-heartbeat.md).

**Hotfix.** Corrección urgente que se libera fuera del ciclo normal; con tres ramas de ambiente son tres PR con el mismo commit. Mira [`release-promotion`](../04_workflows/release-promotion.md).

**Línea base de fallos.** Conjunto de fallos que ya existían en la rama limpia, usado para separar lo preexistente de lo nuevo. Mira [`test-suite-hygiene`](../03_architecture_patterns/test-suite-hygiene.md).

**Modo seco / simulación por omisión.** Las herramientas que escriben fuera del repositorio solo muestran lo que harían; solo una bandera explícita aplica. Mira [`external-integration-safety`](../03_architecture_patterns/external-integration-safety.md).

**Paridad.** Igualdad de comportamiento y apariencia entre dos versiones de una interfaz, comprobada con mediciones y no a ojo. Mira [`ui-parity-testing`](../04_workflows/ui-parity-testing.md).

**PBI.** Elemento del backlog que aporta valor a una persona usuaria; se estima en puntos y siempre lleva Tasks con horas. Mira [`work-items-and-estimation`](../04_workflows/work-items-and-estimation.md).

**PR de promoción / release PR.** Pull request que lleva una rama de ambiente a la siguiente y despliega ese ambiente al fusionarse. Mira [`release-promotion`](../04_workflows/release-promotion.md).

**Ratchet.** Mecanismo que solo permite mejorar: el linter bloquea violaciones nuevas y las heredadas se congelan en una línea base que solo disminuye. Mira [`ratchet-linter-baseline`](../03_architecture_patterns/ratchet-linter-baseline.md).

**Rama de ambiente.** Rama de larga vida asociada a un ambiente desplegable (desarrollo, staging, producción); solo se modifica por PR y nunca se borra. Mira [`branch-per-environment-config`](../03_architecture_patterns/branch-per-environment-config.md).

**Registro de reglas de negocio.** Tabla de reglas confirmadas con quién las confirmó, cuándo y dónde viven en el código. Mira [`business-rules-registry-template`](../02_governance_templates/business-rules-registry-template.md).

**Rollback.** Retorno a un estado anterior; se distingue de código, de datos, completo y de esquema porque un downgrade destructivo no restaura datos. Mira [`backup-baseline-rollback`](../04_workflows/backup-baseline-rollback.md).

**Segunda sesión / sesión paralela.** Otra sesión de asistente sobre el mismo repositorio; se coordina con una sesión por rama. Mira [`session-continuity`](../00_philosophy/session-continuity.md).

**Skill.** Paquete de instrucciones y scripts que el asistente carga por disparador para una tarea repetible. Mira [`skills-and-triggers`](../03_architecture_patterns/skills-and-triggers.md).

**Sprint.** Periodo de trabajo con alcance fijado y control de arrastre entre periodos. Mira [`sprint-control`](../04_workflows/sprint-control.md).

**Task.** Entregable concreto dentro de un PBI o Bug, estimado en horas (hasta 8); no es un paso de flujo. Mira [`work-items-and-estimation`](../04_workflows/work-items-and-estimation.md).

**Tracker.** Registro vivo del backlog propio del proyecto, sincronizado con la plataforma de work items. Mira [`tracker-sync`](../04_workflows/tracker-sync.md).

**Triple guarda.** Tres condiciones simultáneas (solo desarrollo, solo local, solo con bandera) que impiden que una función peligrosa llegue a otro ambiente. Mira [`dev-only-mock-auth`](../03_architecture_patterns/dev-only-mock-auth.md).

**Verificación posterior.** Comprobación de solo lectura tras un despliegue: imagen, código presente, health y conteo de errores. Mira [`post-release-validation`](../04_workflows/post-release-validation.md).

**Work item.** Unidad de trabajo trazable en la plataforma de gestión (Feature, PBI, Bug o Task) con id único dentro de una secuencia compartida. Mira [`traceable-change-flow`](../04_workflows/traceable-change-flow.md).

**Worktree.** Copia de trabajo aislada de un repositorio con su propia rama; en ella los archivos locales no versionados pueden no existir. Mira [`multi-repo-orchestrator`](../03_architecture_patterns/multi-repo-orchestrator.md).
