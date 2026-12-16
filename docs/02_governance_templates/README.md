# Plantillas de Gobernanza y Procesos (Docs/)

Estructura estandarizada de plantillas listas para instanciar en cualquier proyecto nuevo, cubriendo desde la arquitectura y la seguridad operativa hasta el seguimiento de requerimientos y la resolución de incidentes.

## Estructura de destino en TU proyecto (convención canónica)

Estas plantillas viven en el framework bajo `docs/` (minúscula). Al instanciarlas en tu proyecto, la
convención que asume el resto del framework es **`Docs/`** (mayúscula inicial), con cuatro dominios
numerados:

```
Docs/
├── 01_business_analysis/          -- procesos de negocio reales, una vez que existe código real
├── 02_technical_architecture/     -- system overview, modelo de datos, endpoints
├── 03_governance_and_guidelines/  -- architecture.md, change-safety.md, CHANGELOG.md, guidelines de stack
└── 04_product_roadmap/            -- deuda técnica, requerimientos, roadmap
```

**Regla de llenado:** no hace falta crear los cuatro el mismo día. Cada dominio se empieza cuando hay
superficie real que describir — `03_governance_and_guidelines/` desde el día 1 (es el que un LLM lee
antes de tocar nada), `01_business_analysis/` y `04_product_roadmap/` solo cuando ya existe una versión
desplegada. El orden exacto está en
[`../01_bootstrap/new-project-checklist.md`](../01_bootstrap/new-project-checklist.md).

Si tu proyecto crece más allá de lo que `architecture.md` puede cubrir bien, el Nivel 2 (base de
conocimiento operativa para IAs) va en una carpeta **aparte** de esta estructura — ver
[`../00_philosophy/two-tier-documentation.md`](../00_philosophy/two-tier-documentation.md) y
[`ai-knowledge-base-template.md`](ai-knowledge-base-template.md).

## Catálogo de Plantillas

| Plantilla | Propósito | Audiencia |
|---|---|---|
| `ai-knowledge-base-template.md` | Estructura de Base de Conocimiento operativa para IAs dividida por dominio (Arquitectura, Datos, Endpoints, Flujos, Auth, Infra). | Asistentes de IA y Developers |
| `architecture-template.md` | Documento de diseño de sistema (SDD): stack, componentes, diagramas, archivos protegidos y dependencias ancladas. | Equipo Técnico |
| `change-safety-template.md` | Catálogo de incidentes reales y reglas de seguridad nacidas de cada fallo ("no repitas este error"). | Todos |
| `postmortem-log-template.md` | Bitácora de postmortems con 5 campos obligatorios: Fecha, Problema, Causa Raíz, Solución y Deuda/SOPs. | Operaciones y QA |
| `sop-template.md` | Procedimiento Operativo Estandarizado (SOP) con precondiciones, comandos paso a paso y plan de rollback. | Operaciones y DevOps |
| `requirement-spec-template.md` | Plantilla de captura de requerimiento de negocio (`REQ-YYYY-NNN`) con criterios de aceptación Gherkin. | Negocio y PM |
| `project-plan-template.md` | Especificación técnica de proyecto (`PROY-YYYY-NNN`) con desglose de tareas por fases. | Líder Técnico |
| `clickup-jira-task-export-template.csv` | Esquema CSV para exportar tareas autocontenidas a ClickUp, Jira o Asana en 1 clic. | PM / Agile |
| `discovery-questionnaire.md` | Cuestionario de descubrimiento para nuevos clientes o sistemas legados. | Consultoría / Tech Lead |
| `changelog-template.md` | Historial de versiones y entregables formal. | Clientes y Equipo |
| `requirements-tracking-template.md` | Control de requerimientos y proyectos pedidos pero no entregados, con IDs secuenciales, priorización MoSCoW y máquina de estados. | PM y Líder Técnico |

### Plantillas de flujos de trabajo (`docs/04_workflows/`)

Cada plantilla se produce o consume en un flujo concreto; la última columna indica cuál.

| Plantilla | Propósito | Audiencia | Flujo |
|---|---|---|---|
| `incident-diagnosis-template.md` | Diagnóstico de un incidente en producción: respuesta corta, hechos con nivel de certeza, cadena causal, hipótesis verificadas/inferidas, qué no se pudo verificar y propuestas. Incluye variantes (regresión urgente, duplicados, comparación con proceso legado). | Soporte y desarrollo | [production-incident-diagnosis](../04_workflows/production-incident-diagnosis.md) |
| `discovery-template.md` | Documento de Discovery (entender antes de construir): hallazgos, opciones, decisiones del dueño con recomendación y qué queda cerrado. | Líder técnico y dueño | [discovery-stage](../04_workflows/discovery-stage.md) |
| `spec-for-developer-template.md` | Especificación para quien construye: alcance, reglas, zona sensible, criterios de aceptación; variantes de limpieza segura y de reportes con caché. | Desarrollo | [new-module-playbook](../04_workflows/new-module-playbook.md) |
| `migration-waves-plan-template.md` | Plan de migración por olas con estrategia de equivalencia y lista de work items por ola. | Líder técnico | [equivalence-testing](../04_workflows/equivalence-testing.md) |
| `acceptance-test-plan-template.md` | Plan de aceptación previo a producción: matriz por bloques, Go/No-go escrito antes, datos de prueba y limpieza. | QA y dueño | [acceptance-testing-pre-production](../04_workflows/acceptance-testing-pre-production.md) |
| `acceptance-test-results-template.md` | Resultados de la aceptación: hallazgos numerados, decisión del dueño por hallazgo, riesgo aceptado por escrito. | QA y dueño | [acceptance-testing-pre-production](../04_workflows/acceptance-testing-pre-production.md) |
| `integrated-comparison-test-plan-template.md` | Plan de comparación integral entre dos versiones (por ejemplo, UI migrada contra la original). | QA | [ui-parity-testing](../04_workflows/ui-parity-testing.md) |
| `integrated-comparison-test-results-template.md` | Resultados por pasadas de la comparación integral, con clasificación Defecto / Regresión visual / Esperada / Mejora. | QA | [ui-parity-testing](../04_workflows/ui-parity-testing.md) |
| `visual-review-template.md` | Revisión visual de una pantalla nueva por tipo de sesión, con cómo reproducirla. | QA y diseño | [ui-parity-testing](../04_workflows/ui-parity-testing.md) |
| `prototype-report-template.md` | Informe de un prototipo (sin push, PR ni work item): desviaciones del contrato y qué falta. | Desarrollo | [discovery-stage](../04_workflows/discovery-stage.md) |
| `code-review-by-reading-template.md` | Revisión de código por lectura del diff real: veredicto, lo que quedó bien y ajustes por severidad. | Revisores | [pr-review-and-merge](../04_workflows/pr-review-and-merge.md) |
| `security-audit-template.md` | Auditoría de seguridad estática con etiquetas de verificación, severidades, fases de contención y qué no cubre. | Seguridad y líder técnico | [secret-leak-incident-patterns](../03_architecture_patterns/secret-leak-incident-patterns.md) |
| `load-measurement-package-template.md` | Paquete de medición de carga de solo lectura: maestro, hipótesis, reglas y plantilla de resultados. | Operaciones | [performance-investigation](../04_workflows/performance-investigation.md) |
| `infrastructure-evaluation-template.md` | Evaluación de infraestructura y proyección de capacidad. | Operaciones | [shared-host-operations](../03_architecture_patterns/shared-host-operations.md) |
| `legacy-tools-inventory-template.md` | Inventario de herramientas heredadas con ficha por herramienta y marca de no verificado. | Consultoría y líder técnico | [discovery-stage](../04_workflows/discovery-stage.md) |
| `session-handoff-template.md` | Handoff entre sesiones o personas: prompt copiable, orden de lectura, qué ya está hecho, correcciones y qué NO hacer. | Humanos y asistentes | [onboarding-new-developer](../04_workflows/onboarding-new-developer.md) |
| `session-start-prompt-template.md` | Prompt de inicialización (completo y corto) con batería de equivalencia y lectura en frío. | Humanos y asistentes | [onboarding-new-developer](../04_workflows/onboarding-new-developer.md) |
| `pull-request-description-template.md` | Descripción de PR con tope de caracteres, convención de títulos y variantes (promoción, hotfix). | Desarrollo | [pr-review-and-merge](../04_workflows/pr-review-and-merge.md) |
| `work-item-template.md` | Work item completo: captura, definición de listo y de hecho, Tasks con horas, Task de QA y escala de estimación. | Todos | [work-items-and-estimation](../04_workflows/work-items-and-estimation.md) |
| `business-rules-registry-template.md` | Registro de reglas de negocio (RN) y preguntas pendientes (PQ) con estados y peso de las fuentes. | Negocio y desarrollo | [knowledge-base-operations](../04_workflows/knowledge-base-operations.md) |
| `bitacora-template.md` | Bitácora de estado: fecha de corte, pendientes por persona y qué cambió desde la anterior. | Todos | [knowledge-base-operations](../04_workflows/knowledge-base-operations.md) |
| `known-issues-list-template.md` | Lista de problemas conocidos y resueltos, con rarezas marcadas «decisión: no corregir». | Todos | [knowledge-base-operations](../04_workflows/knowledge-base-operations.md) |
| `release-announcement-template.md` | Comunicado de cambios para clientes y para el equipo interno, con reglas fijas y validador. | Producto y soporte | [release-communications](../04_workflows/release-communications.md) |
| `decision-log-template.md` | Registro de decisiones del dueño con fecha, alcance y si se reabre o no. | Líder técnico y dueño | [traceable-change-flow](../04_workflows/traceable-change-flow.md) |

> Nota: las plantillas de esta sección son **esqueletos**. Llénalas con lo que realmente verificaste y deja
> explícito lo que no pudiste verificar: una plantilla completa con campos inventados es peor que una con
> campos marcados «sin confirmar».
