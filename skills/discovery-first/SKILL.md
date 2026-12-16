---
name: discovery-first
description: Tratar una petición grande o ambigua como Discovery (análisis, diseño y planeación sin código) y llevar las decisiones al dueño con recomendación. Úsala cuando el usuario diga "analiza cómo hacerlo", "necesito una propuesta", "evalúa la migración", "qué opciones hay", cuando la petición toque varias pantallas, un cambio de plataforma o una regla de negocio dudosa, o cuando estés por programar algo cuyo alcance no está acordado. NO la uses para un bug con causa clara ni para un cambio pequeño ya especificado.
---

# Discovery primero

Si no puedes escribir los criterios de aceptación sin adivinar, todavía no toca programar. Discovery es una
etapa con entregables propios: tres documentos cortos y una revisión del dueño.

## Cuándo disparar

- Cambio de plataforma o de versión mayor, rendimiento sin causa conocida, módulo nuevo con reglas del
  negocio, integración sin precedente.
- Alcance que suma más de 13 puntos o varias pantallas.
- Un término ambiguo o una regla que solo el negocio puede dar.

## Los tres documentos

Plantilla: `docs/02_governance_templates/discovery-template.md`. Un directorio por tema.

1. **Análisis:** situación actual, usuarios y qué necesita cada uno, **fuentes de datos verificadas con
   fecha y método**, restricciones, preguntas abiertas, alcance y lo que queda fuera. El estado actual se
   verifica al escribir (versiones contra manifiestos, ramas contra el remoto), nunca «creo que».
2. **Diseño:** solución propuesta, alternativas descartadas y por qué, datos y reglas, casos límite,
   riesgos. Incluye siempre la alternativa **más simple** que cubra la regla real; la complejidad (tablas de
   mapeo, precedencias, autoaprendizaje) solo si el dueño la pide.
3. **Planeación:** work items y puntos propuestos, criterios de aceptación, Tasks con horas (hasta 8),
   dependencias, sprint propuesto, Definition of Done y lo que se decide en la revisión.

Para rendimiento, añade un **spike acotado**: objetivo, datos que no se commitean, métricas, tope de tiempo
y criterios de éxito numéricos. Mide antes de proponer.

## Reglas

1. Los borradores nacen en una rama y un PR **sin fusionar**: la revisión del dueño es la revisión del PR.
   Al fusionar queda aprobada la Discovery.
2. Lo no confirmado se marca como pregunta abierta o interpretación, no como hecho.
3. El work item se crea al abrir la Discovery (estado New, etiqueta de Discovery) y **no se estima ni se
   asigna a sprint** hasta que la planeación esté aprobada. Entonces pasa a Approved con criterios y puntos.
4. Si concluye que no vale la pena: Removed con motivo; los borradores se conservan como registro.
5. Un cambio de más de 13 puntos se parte en work items usables por separado.
6. Sin código ni escrituras externas durante Discovery, salvo lecturas y mediciones declaradas.

## Preguntas al dueño

- Agrúpalas y priorízalas; siempre que haya una regla de negocio nueva, pregunta (ver `knowledge-capture`).
- Confirma el vocabulario antes de construir: escribe el glosario que usarás. Cuando exista un módulo de
  referencia («como en X»), copia su comportamiento en vez de reinterpretarlo.
- Tabla de decisiones: `# | decisión | opciones | recomendación | consecuencia | respuesta (fecha)`.
  Ofrece siempre tu recomendación.
- Pide el cierre uno por uno: no digas «faltan tus decisiones 1, 2 y 6»; lista cada pendiente con su
  pregunta concreta, la recomendación, quién decide y qué desbloquea.

## Decisiones que no se reabren

Cada respuesta se registra con fecha y quién (en el documento, en el handoff, y en el tracker si cierra un
pendiente). Se aplica con **alcance exacto**: «solo X» significa que el diff contiene solo X. Una sesión
futura no la reabre ni la amplía por inercia.

## Cierre

- Lista el backlog que salió de la Discovery en el tracker.
- Sección «Sin explicar todavía» con lo medido y no entendido.
- Tras la aprobación, la implementación sigue el flujo normal (`work-item-hygiene`, `pr-flow`).

## Checklist

- [ ] Estado actual verificado con fecha y método; alternativa simple incluida.
- [ ] Preguntas agrupadas, con recomendación; términos confirmados.
- [ ] PR de borradores abierto y sin fusionar; work item sin estimar.
- [ ] Decisiones del dueño registradas con fecha y alcance exacto.

## Relacionado

- `docs/04_workflows/discovery-stage.md`
- `docs/02_governance_templates/discovery-template.md` y `docs/02_governance_templates/decision-log-template.md`
- `skills/requirements-intake/SKILL.md`, `skills/work-item-hygiene/SKILL.md`, `skills/knowledge-capture/SKILL.md`
