# Flujos de trabajo (workflows)

Los principios de `00_philosophy` dicen **por qué**; los patrones de `03_architecture_patterns` dicen **qué
estructura de código o de infraestructura evita un error**; los flujos de esta carpeta dicen **qué hacer, en
qué orden y cómo se sabe que terminó**. Cada flujo se destiló de trabajo real repetido varias veces y cada
paso existe porque su ausencia ya causó un incidente.

Todos los flujos comparten la misma estructura: Propósito, Cuándo aplica, Precondiciones, Pasos,
Verificación, Errores frecuentes, Checklist y Relacionado. Son **neutros respecto al proveedor**: donde dicen
«gestor de trabajo» se refiere a Azure DevOps, Jira, GitHub Issues, GitLab o el que uses; donde dicen «PR»,
a Pull Request o Merge Request.

## Mapa por situación

| Situación | Flujo |
|---|---|
| Voy a cambiar algo y entregarlo | [traceable-change-flow](traceable-change-flow.md) → [pr-review-and-merge](pr-review-and-merge.md) |
| Tengo que crear, estimar o cerrar un ítem de trabajo | [work-items-and-estimation](work-items-and-estimation.md) |
| Es inicio, mitad o cierre de sprint | [sprint-control](sprint-control.md) |
| El tablero y mi herramienta interna no coinciden | [tracker-sync](tracker-sync.md) |
| Hay que promover una rama de ambiente a la siguiente | [release-promotion](release-promotion.md) |
| Quiero entender qué política de rama protegida es razonable | [protected-branch-policies](protected-branch-policies.md) |
| El pipeline automático falla, es lento o hay que decidir si existe | [ci-pipeline-decisions](ci-pipeline-decisions.md) |
| Un usuario reporta un error en producción | [production-incident-diagnosis](production-incident-diagnosis.md) |
| Acabo de desplegar y quiero comprobar que quedó bien | [post-release-validation](post-release-validation.md) |
| Debo decidir si una versión está lista para producción | [acceptance-testing-pre-production](acceptance-testing-pre-production.md) |
| Migré una interfaz y debo comprobar que se ve y se comporta igual | [ui-parity-testing](ui-parity-testing.md) |
| Reescribí una lógica y debo demostrar que da el mismo resultado | [equivalence-testing](equivalence-testing.md) |
| Algo es lento o falla de forma intermitente | [performance-investigation](performance-investigation.md) |
| Necesito datos y ambientes de prueba sin dañar a nadie | [test-data-and-environments](test-data-and-environments.md) |
| La pregunta no está clara y hay que entender antes de construir | [discovery-stage](discovery-stage.md) |
| Voy a hacer algo riesgoso y quiero poder volver atrás | [backup-baseline-rollback](backup-baseline-rollback.md) |
| Hay que automatizar una tarea que se repite | [recurring-automation](recurring-automation.md) |
| Voy a construir un módulo o pantalla nueva | [new-module-playbook](new-module-playbook.md) |
| Hay que registrar un hallazgo o mantener la base de conocimiento | [knowledge-base-operations](knowledge-base-operations.md) |
| Hay que escribir o actualizar manuales de usuario | [user-manuals-process](user-manuals-process.md) |
| Entra una persona (o una sesión de IA) nueva | [onboarding-new-developer](onboarding-new-developer.md) |
| Hay que comunicar un cambio a quienes lo usan | [release-communications](release-communications.md) |

## Orden de lectura sugerido para un proyecto nuevo

1. [traceable-change-flow](traceable-change-flow.md) y [pr-review-and-merge](pr-review-and-merge.md): el esqueleto de todo cambio.
2. [work-items-and-estimation](work-items-and-estimation.md) y [protected-branch-policies](protected-branch-policies.md): lo que hace que el esqueleto se cumpla.
3. [release-promotion](release-promotion.md) y [post-release-validation](post-release-validation.md): llegar a producción sin sorpresas.
4. [production-incident-diagnosis](production-incident-diagnosis.md): cómo investigar sin empeorar nada.
5. El resto según la necesidad del momento (consulta el mapa de arriba).

## Cómo se relacionan con el resto del framework

- Cada flujo enlaza a las **plantillas** de `02_governance_templates` que produce (por ejemplo, el diagnóstico de
  incidentes usa `incident-diagnosis-template.md`).
- Los flujos con partes mecánicas se apoyan en los **scripts** de `scripts/` (`ship`, `safety-check`,
  `release-diff`, `repo-sync-check`, `compact-run`, `ratchet`, los hooks de git).
- Los que un LLM debe seguir sin que se lo recuerden tienen una **skill** equivalente en `skills/`
  (`release-promotion`, `production-readonly-diagnosis`, `ui-parity-validation`, `pr-flow`, etc.), que se activa
  por descripción en el momento en que hace falta.
- Los límites de lo que un asistente puede hacer por su cuenta en cada paso están en
  [`authorization-and-autonomy`](../00_philosophy/authorization-and-autonomy.md); cómo informar con honestidad,
  en [`honest-reporting-and-verification`](../00_philosophy/honest-reporting-and-verification.md).
- Los incidentes concretos que justifican cada regla están en
  [`incident-catalog`](../05_reference/incident-catalog.md) y las lecciones agrupadas por tema en
  [`lessons-by-theme`](../05_reference/lessons-by-theme.md).

## Cómo adaptarlos

Estos flujos describen un equipo pequeño con un asistente de IA que ejecuta gran parte del trabajo y una persona
que decide. Si tu equipo es mayor, endurece lo que ya es obligatorio (revisores, aprobaciones) pero **no quites
la trazabilidad ni la verificación posterior**: son lo que permite auditar. Si tu proyecto no tiene alguna
capa (por ejemplo, no hay un ambiente de pruebas separado), sustituye el paso por la mejor aproximación que
tengas y **declara por escrito que falta**, en vez de omitirlo en silencio.
