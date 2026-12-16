# Flujo: control de sprint para equipos de una o dos personas

Un sprint de equipo pequeño no necesita ceremonias; necesita tres momentos fijos, un reporte que nadie escribe a mano y un cierre que no deje trabajo huérfano. Este documento describe esa cadencia, el reporte generado, el cierre paso a paso, el arrastre de lo no terminado (carry-over) y el registro de decisiones del dueño con su fecha. Se apoya en [work-items-and-estimation.md](work-items-and-estimation.md) (estimación y horas) y [traceable-change-flow.md](traceable-change-flow.md) (el ID como hilo).

## Propósito

- Saber, con datos recalculados y no con memoria, qué se comprometió, qué se terminó y qué se arrastra.
- Detectar deuda de higiene (commits sin work item, PBIs sin criterios) a mitad de sprint y no al cierre.
- Dejar un reporte por sprint que se pueda auditar.

## Cuándo aplica

Equipos de 1-2 personas (con o sin asistente de IA) sobre un gestor con sprints. Con equipos mayores, la cadencia se ensancha pero el reporte generado y el cierre siguen igual.

## Precondiciones

1. Etiqueta de proyecto en todos los work items propios (sin ella no aparecen en el reporte).
2. Tasks con horas ([work-items-and-estimation.md](work-items-and-estimation.md)).
3. Un CLI de work items con los comandos `sprint`, `audit`, `carry-over` y `move`, todos con simulación primero.

## Reporte de sprint: generado, no escrito

El reporte se recalcula **siempre** desde tres fuentes y se escribe como un Markdown por sprint. No se edita a mano: si algo está mal, se corrige en la fuente y se regenera.

| Fuente | Qué aporta |
|---|---|
| Gestor | Sprints, work items, estado, responsable, historial de arrastre |
| Git local | Commits y archivos creados (A), movidos (R), eliminados (D) y modificados (M), con detección de renombrado |
| Repos remotos | Commits y PRs enlazados |

Un commit cuenta para un work item si cita su `#id` o está enlazado en el gestor.

Contenido:

1. Resumen: work items por estado, commits con y sin work item, archivos por tipo de cambio, migraciones nuevas.
2. Por work item: estado, responsable, arrastre, PRs, commits, artefactos.
3. Artefactos por categoría (migraciones, modelos, servicios, API, pantallas, pruebas, docs, scripts).
4. Commits sin work item, con los justificados aparte.
5. Puntos del sprint, Tasks, horas estimadas contra completadas y restantes, y cuántas Tasks quedaron sin estimar.

Límites que conviene conocer: sin etiqueta no aparece; los commits de merge se excluyen; un archivo cuenta como «movido» solo si git detecta renombrado (similitud de al menos 50 %); los sprints futuros sin fechas no generan reporte de commits; solo cubre el repo propio.

## Cadencia de tres momentos

| Momento | Qué se hace |
|---|---|
| Inicio | Comprometer work items (Committed + etiqueta + sprint). Generar un reporte inicial como punto de partida. |
| Durante | Todo cambio sale con el script de envío y su work item. A mitad de sprint, correr `audit`. |
| Cierre (último día hábil) | Arrastrar lo no terminado, generar y subir el reporte, cerrar work items. |

## Cierre de sprint paso a paso

1. **Auditoría** (`audit`): higiene y deuda (ver [traceable-change-flow.md](traceable-change-flow.md)).
2. **Sincronizar** el tracker interno con el gestor en simulación y aplicar ([tracker-sync.md](tracker-sync.md)); hazlo antes del carry-over para que los estados estén reconciliados.
3. **Lo terminado a Done**, con su verificación y según la definición de Done del ambiente (`move <id> --state Done`).
4. **Carry-over** de lo demás: `carry-over --from "Sprint N" --to "Sprint N+1"` simula; con la bandera de aplicar, escribe. Arrastra PBIs/Bugs no Done ni Removed y las Tasks abiertas de esos padres, conservando las horas restantes.
5. **Reporte final** del sprint que se cierra.
6. **Subir el reporte** como cualquier cambio. No nace de un PBI (es artefacto del cierre), así que se declara `NoWorkItem "cierre de sprint: reporte generado"` y sigue su PR con aprobación y fusión. Si hay una política de «work item enlazado» en servidor, crea un work item de cierre y úsalo.
7. **Tag opcional** `sprint-N-<fecha>` para poder volver a lo que había en la rama principal.

## Calendario de sprint y despliegues libres

- Sprints de dos semanas, de lunes a viernes (12 días corridos).
- El **nombre** del sprint manda sobre las fechas del nodo; un administrador ajusta las fechas después. El calendario se calcula localmente y no se confía en las fechas del nodo remoto.
- Los sprints son nodos compartidos en la raíz del proyecto. Crear los que falten requiere el permiso de crear nodos hijos; sin él, el gestor responde con error de autorización.
- **Despliegues libres**: se despliega cuando un cambio está listo, sin día fijo, mientras no exista un ambiente de producción separado. «Hecho» = está en el único servidor. Cuando aparezca un ambiente intermedio, se revisa la definición de Done y se registra la decisión.
- Comandos de apoyo (todos simulan primero): crear nodos que falten, repartir trabajo ya hecho por fecha de commits (`sprint-history`; omite los marcados `retroactivo`) y suscribir al equipo a los sprints.
- Un sprint cerrado con cambios fusionados pero sin desplegar deja esos work items en Committed y se arrastran.

## Registro de decisiones del dueño con su fecha

Los documentos de proceso cierran con una lista numerada «Decisiones tomadas el AAAA-MM-DD» y una lista de «Pendientes» explícitos. Patrón:

1. Cada decisión (ramas, tablero, escritura en el gestor, definición de Done, estimación, calendario, borrado de ramas, políticas) lleva la fecha y quién la tomó.
2. Lo que es propuesta con valor por defecto se marca **por confirmar**; no se presenta como decidido.
3. Los pendientes se enumeran con la pregunta concreta, la recomendación, quién decide y qué desbloquea (no «faltan decisiones 1, 2 y 3»).
4. Una decisión que cierra un tema (por ejemplo, no rotar cierto tipo de credencial) se registra con fecha en el handoff, en el tracker y en memoria para que una sesión futura no la reabra.
5. Plantilla: [../02_governance_templates/decision-log-template.md](../02_governance_templates/decision-log-template.md).

## Verificación

- El reporte final existe, se regeneró desde las fuentes y se subió por PR.
- `audit` no lista deuda abierta que el sprint pudo resolver.
- Los work items del sprint siguiente conservan las horas restantes de lo arrastrado.
- Los work items Done lo están por una verificación y no por estar fusionados.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Escribir el reporte a mano | Se desactualiza y nadie confía en él |
| Olvidar la etiqueta del proyecto | El trabajo no aparece en el reporte |
| Arrastrar sin simular | Work items movidos al sprint equivocado |
| Cerrar sprint sin `audit` | La deuda de higiene se acumula |
| Subir el reporte directo a la principal | Se salta el flujo de PR |
| Comprometer sin historial de velocidad | Sobrecompromiso en los primeros sprints |

## Checklist

- [ ] Inicio: work items Committed con etiqueta y sprint; reporte inicial generado.
- [ ] Mitad: `audit` corrido y deuda registrada.
- [ ] Cierre: `audit`, sync en simulación y aplicado, Done verificado, carry-over simulado y aplicado, reporte final subido.
- [ ] Decisiones nuevas registradas con fecha; propuestas marcadas «por confirmar».
- [ ] Tag de sprint si el equipo lo usa.

## Relacionado

- [work-items-and-estimation.md](work-items-and-estimation.md), [traceable-change-flow.md](traceable-change-flow.md), [tracker-sync.md](tracker-sync.md), [pr-review-and-merge.md](pr-review-and-merge.md).
- [../02_governance_templates/decision-log-template.md](../02_governance_templates/decision-log-template.md), [../02_governance_templates/project-plan-template.md](../02_governance_templates/project-plan-template.md).
