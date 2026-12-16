---
name: work-item-hygiene
description: Mantener cada cambio ligado a un work item real, con Tasks, horas y estado coherente con el ambiente. Úsala cuando el usuario diga "crea el PBI", "registra esto en el tablero", "qué ID le pongo", "mueve a Done", "estima esto", "cierra el sprint", cuando estés por commitear o abrir un PR sin ID, o antes de escribir en el gestor de tareas. NO la uses para decidir el alcance de una petición (eso es requirements-intake).
---

# Higiene de work items

El ID del work item es el hilo de todo cambio: nombre de rama, commit, título del PR y vínculo formal.
Sin ID no hay cambio trazable.

## 1. Nunca inventes un ID

1. Pide el ID o créalo (en simulación, con confirmación).
2. **Comprueba su tipo real** consultando el gestor. Feature, bug y task suelen compartir una sola
   secuencia: el número no dice el tipo, y titular «PBI N» un Bug produce metadatos falsos.
3. Si el ID es una Task suelta (sin padre PBI o Bug), detente y pregunta si se reclasifica.
4. Una petición que llega por correo o chat no es un work item: se convierte primero.
5. Excepción auditable: cambio que de verdad no nace de un work item (retoque de docs, chore). Se declara
   con un motivo escrito en el commit (`Sin work item: <motivo>`). Si la rama exige work item enlazado, el
   PR igual se bloquea: crea el work item.

## 2. Convenciones

| Elemento | Formato |
|---|---|
| Rama | `<id>-<slug-corto>` |
| Commit | convencional + línea `Related work items: #<id>` |
| Título de PR | `PBI <id>: ...` o `Bug <id>: ...` con el tipo real |
| Varios work items | rama `<id1>-<id2>-<slug>`, un commit por work item, título `Bug A, Bug B: ...` |

Antes de crear uno, busca si ya existe uno del tema: agrega una Task o un parche en vez de duplicar.

## 3. Tasks y horas

- Todo PBI o Bug lleva **al menos una Task** con descripción **autocontenida** (qué se hizo, criterios de
  aceptación, pendientes; sin depender de rutas del repo), horas estimadas y horas trabajadas.
- Task = trabajo con entregable (`[Backend]`, `[Frontend]`, `[Docs]`, `[Spike]` acotado, `[QA] validar <id>`
  solo si hay casos de prueba). **No son Tasks** los pasos del flujo: crear el PR, desplegar, revisar; el
  gestor los registra solo.
- Escalas distintas: puntos para PBI o Bug (1, 2, 3, 5, 8, 13; más de 13 se divide), horas para Task (hasta
  8). No se convierten entre sí. Estima en horas moderadas: ni de manual sin IA ni optimista al extremo.
- Registra horas al terminar (`trabajadas`, `restante = 0`); el estimado original no se cambia. Muchos
  gestores rechazan cerrar una Task con trabajo restante.

## 4. Estados: cada cambio responde a un hecho

| Estado | Hecho que lo provoca |
|---|---|
| New | alguien lo registró |
| Approved | alcance aprobado y Definition of Ready cumplida |
| Committed | comprometido en un sprint; existe rama y primer PR |
| Done | **en el ambiente que el proyecto define como final**, con criterios verificados |

- **Done según el ambiente:** con producción real, Done = en producción; con un único servidor, Done = en
  ese servidor; si el equipo decidió otra cosa (por ejemplo, fusionado a desarrollo), está escrito y fechado.
  «Fusionado» no basta salvo que esa sea la definición.
- Un PBI no pasa a Done con Tasks abiertas; una Task no pasa a Done mientras su PR no esté fusionado.
- Un pendiente descartado por decisión de no hacerlo va a Removed con motivo, no a Done.
- Bug sin pasos de reproducción, ambiente y fecha no entra a un sprint.

## 5. Escrituras al gestor

El tablero es compartido y lo ve la dirección.
1. **Simula primero** (dry-run, idealmente con validación del gestor sin guardar). Solo la bandera explícita
   de aplicar escribe.
2. Muestra el lote: tipo, título e ID. **Confirma con la persona** antes de cada lote.
3. Verifica leyendo el work item después de escribir.
4. No toques políticas de rama, rama por defecto ni permisos sin orden expresa del dueño.
5. Títulos en ASCII y descripciones dentro del límite del gestor; los tokens nunca se imprimen.
6. Una sesión nueva no escribe en el gestor sin simulación y confirmación.

## Checklist

- [ ] ID real, tipo verificado, o motivo escrito de excepción.
- [ ] Al menos una Task con descripción completa y horas estimadas y trabajadas.
- [ ] Estado coherente con el hecho y con la definición de Done del proyecto.
- [ ] Escritura simulada, confirmada y verificada después.
- [ ] Hallazgos de backlog nuevos registrados en el tracker, no solo en el chat.

## Relacionado

- `docs/04_workflows/work-items-and-estimation.md` y `docs/04_workflows/traceable-change-flow.md`
- `docs/02_governance_templates/work-item-template.md`
- `docs/04_workflows/sprint-control.md` y `docs/04_workflows/tracker-sync.md`
- `skills/requirements-intake/SKILL.md`, `skills/pr-flow/SKILL.md`, `skills/authorization-boundaries/SKILL.md`
