# Lecciones por tema

> Índice temático de las reglas que más se repiten en los casos reales del framework. Cada regla cabe en una línea y enlaza al documento, skill o plantilla que la desarrolla. Si buscas el síntoma exacto que estás viendo, usa en cambio el [`incident-catalog.md`](incident-catalog.md); para el significado de un término, el [`glossary.md`](glossary.md).

## Las 20 reglas que más evitan retrabajo

Ordenadas por el valor que dieron en los proyectos donde se midieron o se repitieron más veces.

1. **Corre los scripts, no reinterpretes las instrucciones.** Lo determinista se vuelve script a la tercera vez. -> [`why-scripts-not-instructions`](../00_philosophy/why-scripts-not-instructions.md)
2. **Un incidente que se repite se convierte en una comprobación mecánica**, no en un párrafo más de documentación (la revisión de migración demasiado larga se repitió dos días después). -> [`silent-failure-antipatterns`](../03_architecture_patterns/silent-failure-antipatterns.md)
3. **Un respaldo que nunca se restauró no es un respaldo.** Restaura y compara conteos. -> [`backup-baseline-rollback`](../04_workflows/backup-baseline-rollback.md)
4. **Un 200 de la plataforma no es una fusión.** Espera el estado final del PR antes de afirmar o de mover work items. -> [`pr-review-and-merge`](../04_workflows/pr-review-and-merge.md)
5. **Promover una rama de ambiente arrastra todo lo pendiente.** Calcula el arrastre antes de prometer un cambio suelto. -> [`release-promotion`](../04_workflows/release-promotion.md)
6. **Toda sincronización destructiva lleva lista de exclusiones** de lo que solo existe en el servidor (certificados, volúmenes, datos). -> [`deployment-hazards-catalog`](../03_architecture_patterns/deployment-hazards-catalog.md)
7. **Linter con línea base congelada («ratchet»):** bloquea lo nuevo, no lo heredado. -> [`ratchet-linter-baseline`](../03_architecture_patterns/ratchet-linter-baseline.md)
8. **Todo valor que no es literal fijo va por parámetros enlazados**, nunca interpolado en SQL. -> [`external-integration-safety`](../03_architecture_patterns/external-integration-safety.md)
9. **Los nombres y la nulabilidad de una tabla externa salen del catálogo real**, no del documento de diseño. -> [`external-integration-safety`](../03_architecture_patterns/external-integration-safety.md)
10. **El estado 0 del navegador no es un error de validación.** Relee el recurso antes de reintentar o de avisar de un fallo. -> [`save-status-zero-verification`](../03_architecture_patterns/save-status-zero-verification.md)
11. **Diagnostica producción en solo lectura, con permiso acotado y por la vía auditada;** el permiso no se hereda. -> [`production-readonly-diagnosis`](../../skills/production-readonly-diagnosis/SKILL.md)
12. **Declara qué verificaste y qué no pudiste verificar.** -> [`honest-reporting-and-verification`](../00_philosophy/honest-reporting-and-verification.md)
13. **Cada autorización aplica a la acción nombrada;** abrir, aprobar y completar un PR son tres permisos. -> [`authorization-and-autonomy`](../00_philosophy/authorization-and-autonomy.md)
14. **Todo hallazgo se registra en el mismo commit, con fecha y método;** lo que queda en el chat se vuelve a investigar. -> [`knowledge-capture`](../../skills/knowledge-capture/SKILL.md)
15. **Un work item es un entregable con Task y horas;** Done significa en producción. -> [`work-items-and-estimation`](../04_workflows/work-items-and-estimation.md)
16. **Un paquete de correcciones por ronda de pruebas**, con una Task por hallazgo, en lugar de un PR por hallazgo. -> [`acceptance-testing-pre-production`](../04_workflows/acceptance-testing-pre-production.md)
17. **El código nunca viaja como argumento entre capas de shell:** escribe un archivo y ejecútalo. -> [`windows-shell-pitfalls`](../03_architecture_patterns/windows-shell-pitfalls.md)
18. **Mapa antes de leer archivos grandes y procesos largos en segundo plano;** no sondees. -> [`token-economy-and-context`](../00_philosophy/token-economy-and-context.md)
19. **Copia la pantalla de referencia viva y valida estilos medidos, no capturas.** -> [`ui-parity-testing`](../04_workflows/ui-parity-testing.md)
20. **Ante dos fuentes que no coinciden, pregunta cuál manda** antes de corregir una de ellas. -> [`business-rules-registry-template`](../02_governance_templates/business-rules-registry-template.md)

## Flujo de cambio

- Todo cambio parte de un work item real con su tipo comprobado por API; nunca inventes ids. -> [`traceable-change-flow`](../04_workflows/traceable-change-flow.md)
- Una rama y un PR por work item, con título que lleve el tipo real; el cambio no se empuja a una rama de ambiente. -> [`pr-review-and-merge`](../04_workflows/pr-review-and-merge.md)
- Simula primero cualquier escritura en la plataforma de work items, confirma y aplica. -> [`work-item-hygiene`](../../skills/work-item-hygiene/SKILL.md)
- Commit por nombre de archivo y stash con etiqueta propia; nunca `git add -A` en un árbol compartido. -> [`pr-flow`](../../skills/pr-flow/SKILL.md)
- Sincroniza con el remoto antes de cambiar y fusiona migraciones antes de integrar ramas largas. -> [`migration-chain-hygiene`](../03_architecture_patterns/migration-chain-hygiene.md)
- Reemplazar un módulo implica borrar el viejo en el mismo commit, tras comprobar que nadie lo importa. -> [`new-module-playbook`](../04_workflows/new-module-playbook.md)
- Los archivos protegidos solo admiten líneas nuevas; la excepción tiene protocolo. -> [`protected-files-protocol`](../03_architecture_patterns/protected-files-protocol.md)
- Antes de tocar: ¿archivo protegido?, ¿esquema?, ¿RBAC?, ¿acción del usuario para todos los tipos de sesión? -> [`safe-change-gate`](../../skills/safe-change-gate/SKILL.md)

## Promoción

- Tres ramas de ambiente, un despliegue por fusión, API antes que interfaz. -> [`release-promotion`](../04_workflows/release-promotion.md)
- Desmarca «borrar rama de origen» en los PR de promoción. -> [`release-promotion`](../04_workflows/release-promotion.md)
- Hotfix = un commit y un PR por rama de ambiente. -> [`release-promotion`](../04_workflows/release-promotion.md)
- Matriz de aceptación con Go/No-go antes de promover; limpia y verifica los datos de prueba. -> [`acceptance-testing-pre-production`](../04_workflows/acceptance-testing-pre-production.md)
- Verificación posterior de solo lectura: imagen, código presente, health, 5xx. -> [`post-release-validation`](../04_workflows/post-release-validation.md)
- El comunicado se escribe desde el diff real, tras el despliegue y sin ids ni fechas. -> [`release-communications`](../04_workflows/release-communications.md)
- Sin pipeline obligatorio no significa sin pruebas: suite completa local con línea base. -> [`ci-pipeline-decisions`](../04_workflows/ci-pipeline-decisions.md)

## Pruebas

- Corre la suite completa antes de cada envío y compárala contra la línea base de fallos preexistentes. -> [`test-suite-hygiene`](../03_architecture_patterns/test-suite-hygiene.md)
- Lee la línea de resumen del ejecutor, no el código de salida del último comando. -> [`test-suite-hygiene`](../03_architecture_patterns/test-suite-hygiene.md)
- Prueba el verificador con un caso que debe fallar. -> [`silent-failure-antipatterns`](../03_architecture_patterns/silent-failure-antipatterns.md)
- Espera estado, no tiempo; un test flaky tiene causa. -> [`test-suite-hygiene`](../03_architecture_patterns/test-suite-hygiene.md)
- Una verificación contra la fuente real de solo lectura antes de dar un prototipo por confirmado. -> [`prototype-report-template`](../02_governance_templates/prototype-report-template.md)
- Para refactors de rendimiento prueba equivalencia con peticiones reales y normaliza ids y marcas de tiempo. -> [`equivalence-testing`](../04_workflows/equivalence-testing.md)
- Los datos de prueba se crean, se usan y se limpian con verificación (404). -> [`test-data-and-environments`](../04_workflows/test-data-and-environments.md)
- Declara las pruebas no ejecutadas y el riesgo que acepta el dueño. -> [`acceptance-test-results-template`](../02_governance_templates/acceptance-test-results-template.md)

## Diagnóstico

- Respuesta corta primero; separa lo verificado de lo inferido. -> [`incident-diagnosis-template`](../02_governance_templates/incident-diagnosis-template.md)
- Reproduce con el código de producción, no con tu rama de trabajo, y confirma con el JSON real, no con la pantalla. -> [`production-incident-diagnosis`](../04_workflows/production-incident-diagnosis.md)
- Captura temprano los logs de retención corta y usa el id de petición. -> [`production-incident-diagnosis`](../04_workflows/production-incident-diagnosis.md)
- Perfila antes de optimizar; publica rangos, no cifras sueltas; no publiques lo que no mediste. -> [`performance-investigation`](../04_workflows/performance-investigation.md)
- Cuando un resultado contradice lo esperado, descarta primero el método y luego el sistema. -> [`verify-before-claiming`](../../skills/verify-before-claiming/SKILL.md)
- Dimensiona con consulta antes de proponer una regla nueva. -> [`incident-diagnosis-template`](../02_governance_templates/incident-diagnosis-template.md)
- Si la causa es de datos, entrega reporte y propuesta; la decisión de borrar es del dueño. -> [`production-incident-diagnosis`](../04_workflows/production-incident-diagnosis.md)

## Economía de tokens

- Mapa del archivo antes de leer más de 300 líneas. -> [`token-economy-and-context`](../00_philosophy/token-economy-and-context.md)
- Envolvente de salida corta para los envíos y comando de estado al retomar. -> [`token-economy-and-context`](../00_philosophy/token-economy-and-context.md)
- Procesos largos en segundo plano con aviso; sin sondeos. -> [`token-economy-and-context`](../00_philosophy/token-economy-and-context.md)
- Guía de entrada corta con tabla de enrutamiento; el detalle en una referencia aparte. -> [`llm-entry-file-design`](../03_architecture_patterns/llm-entry-file-design.md)
- Lectura directa para lo ubicable; agentes amplios solo para lo incierto. -> [`token-economy`](../../skills/token-economy/SKILL.md)
- Una sesión por work item. -> [`session-handoff`](../../skills/session-handoff/SKILL.md)
- Recetas con código real en el playbook: lo que se rehízo dos veces pasa a receta. -> [`new-module-playbook`](../04_workflows/new-module-playbook.md)

## Autorización

- Un ambiente es «de pruebas» solo si el dueño lo declara, por ambiente y sesión. -> [`authorization-and-autonomy`](../00_philosophy/authorization-and-autonomy.md)
- Producción es de solo lectura; lectura con permiso acotado. -> [`authorization-boundaries`](../../skills/authorization-boundaries/SKILL.md)
- Ante una denegación no busques otra ruta: autoservicio, autorización acotada o pasos simples. -> [`authorization-boundaries`](../../skills/authorization-boundaries/SKILL.md)
- Abrir, aprobar y completar un PR son tres estados. -> [`pr-review-and-merge`](../04_workflows/pr-review-and-merge.md)
- El DML correctivo en producción lo redacta el asistente y lo ejecuta la persona autorizada. -> [`production-readonly-diagnosis`](../../skills/production-readonly-diagnosis/SKILL.md)
- No modifiques políticas de rama, rama por defecto ni permisos sin orden expresa. -> [`protected-branch-policies`](../04_workflows/protected-branch-policies.md)
- Tras una autorización amplia dentro de un ambiente de prueba, avanza sin preguntar cada paso, pero no salgas del alcance. -> [`authorization-and-autonomy`](../00_philosophy/authorization-and-autonomy.md)

## Documentación

- El código manda; cada documento de estado lleva fecha de corte. -> [`doc-freshness-strategy`](../00_philosophy/doc-freshness-strategy.md)
- Todo hallazgo a la base de conocimiento en el mismo commit, con fecha y método. -> [`knowledge-base-operations`](../04_workflows/knowledge-base-operations.md)
- Documenta en el mismo commit con una tabla «qué cambió -> dónde». -> [`traceable-change-flow`](../04_workflows/traceable-change-flow.md)
- Registro de reglas de negocio con quién las confirmó y cuándo; si el código difiere, no se corrige sin work item. -> [`business-rules-registry-template`](../02_governance_templates/business-rules-registry-template.md)
- Bitácora fechada con decisiones que no se reabren. -> [`bitacora-template`](../02_governance_templates/bitacora-template.md)
- Los manuales de usuario se revisan en todo work item que cambie la UI. -> [`user-manuals-process`](../04_workflows/user-manuals-process.md)
- Una sola fuente para las reglas de los asistentes y punteros delgados para el resto. -> [`llm-entry-file-design`](../03_architecture_patterns/llm-entry-file-design.md)
- Handoff con prompt de arranque, correcciones y lista «no sin permiso». -> [`session-handoff-template`](../02_governance_templates/session-handoff-template.md)

## Infraestructura

- Persiste logs fuera del código desplegado y de los volúmenes; crea el directorio antes de `compose up`. -> [`shared-host-operations`](../03_architecture_patterns/shared-host-operations.md)
- En un host compartido nunca toques lo ajeno; levanta solo tu proxy. -> [`shared-host-operations`](../03_architecture_patterns/shared-host-operations.md)
- Prefiere un nombre estable al reinicio del proxy. -> [`proxy-dns-cache-invalidation`](../03_architecture_patterns/proxy-dns-cache-invalidation.md)
- Una sola carga pesada a la vez en una máquina limitada. -> [`limited-machine-discipline`](../03_architecture_patterns/limited-machine-discipline.md)
- Las tareas programadas con efecto sobre recursos de clientes nacen inactivas y simulan primero. -> [`scheduled-tasks-with-side-effects`](../03_architecture_patterns/scheduled-tasks-with-side-effects.md)
- Heartbeat y cierre de ejecuciones huérfanas para procesos de horas. -> [`background-jobs-heartbeat`](../03_architecture_patterns/background-jobs-heartbeat.md)
- Verifica a qué base, carpeta y correo apunta cada ambiente antes de escribir. -> [`test-data-and-environments`](../04_workflows/test-data-and-environments.md)
- Cambiar de motor de base de datos tiene sus cinco trampas. -> [`db-engine-migration`](../03_architecture_patterns/db-engine-migration.md)

## Seguridad

- Credenciales en un solo archivo ignorado por git; el getter falla si falta. -> [`secrets-management`](../03_architecture_patterns/secrets-management.md)
- Nunca pases secretos como argumento de línea de comandos. -> [`secret-leak-incident-patterns`](../03_architecture_patterns/secret-leak-incident-patterns.md)
- No rotes una clave de cifrado de datos sin plan de migración. -> [`secret-leak-incident-patterns`](../03_architecture_patterns/secret-leak-incident-patterns.md)
- La barrera real de «solo lectura» es de la sesión de base de datos, no de un filtro de texto. -> [`external-integration-safety`](../03_architecture_patterns/external-integration-safety.md)
- Cada corrección de seguridad lleva una nota «no revertir». -> [`rbac-extensions`](../03_architecture_patterns/rbac-extensions.md)
- Autenticación simulada solo con triple guarda. -> [`dev-only-mock-auth`](../03_architecture_patterns/dev-only-mock-auth.md)
- Revisa con etiquetas [V]/[R]/[S] de confianza. -> [`security-audit-template`](../02_governance_templates/security-audit-template.md)
- Antes de publicar, audita el repositorio. -> [`pre-publication-audit`](../../skills/pre-publication-audit/SKILL.md)

## Windows

- Escribe un archivo y ejecútalo en lugar de escapar comillas. -> [`windows-shell-safety`](../../skills/windows-shell-safety/SKILL.md)
- `.ps1` con BOM UTF-8 y código ASCII; no redirijas stderr de scripts de envío. -> [`windows-shell-pitfalls`](../03_architecture_patterns/windows-shell-pitfalls.md)
- Normaliza a LF los `.sh` con `.gitattributes`. -> [`encoding-and-text-hygiene`](../03_architecture_patterns/encoding-and-text-hygiene.md)
- Ante una conversión de rutas de Git Bash, fija la variable que la desactiva. -> [`windows-shell-pitfalls`](../03_architecture_patterns/windows-shell-pitfalls.md)
- Mata procesos por PID, nunca por nombre de imagen. -> [`windows-shell-pitfalls`](../03_architecture_patterns/windows-shell-pitfalls.md)
- Firewall corporativo con inspección TLS: inyecta la CA o usa REST directo. -> [`corporate-network-pitfalls`](../03_architecture_patterns/corporate-network-pitfalls.md)
- Entorno reproducible con scripts que autodescubren venv y secretos. -> [`dev-environment-reproducibility`](../03_architecture_patterns/dev-environment-reproducibility.md)

## UI

- Reglas de diseño decididas se lintean, no se recuerdan. -> [`ui-design-rules-as-code`](../03_architecture_patterns/ui-design-rules-as-code.md)
- Solo tokens que existan; todo `fixed` en portal; sin scroll global. -> [`strict-ui-layout-boundaries`](../03_architecture_patterns/strict-ui-layout-boundaries.md)
- Cada ruta de API empieza con `/api/` escrito a mano. -> [`centralized-api-interceptors`](../03_architecture_patterns/centralized-api-interceptors.md)
- Oculta lo que no se puede usar; no lo deshabilites. -> [`rbac-cascade`](../03_architecture_patterns/rbac-cascade.md)
- Mide estilos computados lado a lado y valida el CSS inyectado antes del PR. -> [`ui-parity-testing`](../04_workflows/ui-parity-testing.md)
- Tablas grandes: scroll virtual con altura fija sobre un umbral y detalle bajo demanda. -> [`performance-investigation`](../04_workflows/performance-investigation.md)
- Plantilla de revisión visual con clasificación de diferencias. -> [`visual-review-template`](../02_governance_templates/visual-review-template.md)

## Datos

- Sin `TOP` ni límite por defecto silencioso; pagina o exporta. -> [`data-and-query-pitfalls`](../03_architecture_patterns/data-and-query-pitfalls.md)
- Escritura en varias tablas o servidores: compensación explícita y error parcial exacto. -> [`external-integration-safety`](../03_architecture_patterns/external-integration-safety.md)
- Distingue ausencia de dato (centinela) de dato válido. -> [`data-and-query-pitfalls`](../03_architecture_patterns/data-and-query-pitfalls.md)
- Distingue líneas de entidades en los conteos. -> [`data-and-query-pitfalls`](../03_architecture_patterns/data-and-query-pitfalls.md)
- Evita el doble envío con bloqueo, borrado solo del propietario y subida atómica. -> [`double-submit-and-locking`](../03_architecture_patterns/double-submit-and-locking.md)
- Alcance por región y cliente: sin alcance no se ve nada. -> [`rbac-extensions`](../03_architecture_patterns/rbac-extensions.md)
- Operaciones largas en segundo plano con 202 e identificador de ejecución. -> [`background-jobs-heartbeat`](../03_architecture_patterns/background-jobs-heartbeat.md)

## Colaboración

- Corrige tus errores en voz alta: qué fue, el dato correcto, el efecto y la regla anti-repetición. -> [`honest-reporting-and-verification`](../00_philosophy/honest-reporting-and-verification.md)
- Ante varias soluciones propón primero la más simple. -> [`collaboration-style`](../00_philosophy/collaboration-style.md)
- Confirma el vocabulario de dominio antes de construir una pantalla. -> [`discovery-stage`](../04_workflows/discovery-stage.md)
- Desglosa los pendientes uno por uno con pregunta y recomendación. -> [`decision-log-template`](../02_governance_templates/decision-log-template.md)
- Una sesión por rama; gana el último commit del líder. -> [`session-continuity`](../00_philosophy/session-continuity.md)
- Las decisiones cerradas del dueño no se reabren y se aplican con su alcance exacto. -> [`persistent-memory-pattern`](../00_philosophy/persistent-memory-pattern.md)
- Onboarding de personas nuevas con protocolo de complemento de solicitudes. -> [`onboarding-new-developer`](../04_workflows/onboarding-new-developer.md)
- Descubre antes de construir y deja los borradores en PR para revisión. -> [`discovery-first`](../../skills/discovery-first/SKILL.md)
