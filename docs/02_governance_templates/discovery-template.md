# Plantilla: Discovery (análisis, diseño y planeación sin código)

> **Cuándo usarla:** antes de construir algo grande, riesgoso o poco entendido (una migración de plataforma, un rediseño de rendimiento, un módulo nuevo con muchas decisiones abiertas). El resultado es un documento, no código: no existe work item de implementación todavía. **Quién la llena:** el agente o la persona que analiza; la revisa y decide el dueño del producto. **Cómo se entrega:** como borrador en un PR de documentación que **no se fusiona** hasta que el dueño decida.
> Este formato es un documento técnico; no confundir con [discovery-questionnaire.md](discovery-questionnaire.md), que es el cuestionario de arranque con el cliente. Flujo completo: [discovery-stage.md](../04_workflows/discovery-stage.md).

Nombre de archivo sugerido: `DISCOVERY_<tema>_<AAAA-MM-DD>.md`.

---

## Esqueleto

```markdown
# DISCOVERY: [tema]

> **Fecha:** [AAAA-MM-DD] — **Estado:** borrador para revisión del dueño; no hay work item de implementación ni código.
> **Alcance:** [qué cubre y qué no]
> **Relacionado:** [documentos, diagnósticos, work item de discovery]

## 1. Resumen
<!-- 5 a 10 puntos numerados con la conclusión y la recomendación. Se lee solo. -->
1. ...

## 2. Estado actual verificado
| Dato | Valor | Cómo se verificó (comando, consulta, manifiesto; nunca «creo que») |
|---|---|---|

## 3. Destino y ciclo de vida
[Hacia dónde se va, soporte del proveedor, fechas de fin de vida, restricciones externas.]

## 4. Compatibilidad por salto
<!-- Una tabla por cada paso del cambio. -->
### Salto [A -> B]
| Qué se rompe | Qué se mantiene | Evidencia |
|---|---|---|

## 5. Hallazgos en el código
| # | Hallazgo | archivo:línea | Impacto |
|---|---|---|---|

## 6. Estrategia
[Por qué este orden y no otro; alternativas descartadas.]

## 7. Plan por salto o fase
### Fase [N]: [nombre]
- Puntos de atención: ...
- **Criterios de salida:** [medibles]
- **Reversión:** [cómo se deshace]

## 8. Liberación y reversa
[Cómo se promueve a producción, qué arrastra la promoción, cómo se deshace.]

## 9. Decisiones para el dueño
(ver tabla abajo)

## 10. Riesgos
| Riesgo | Probabilidad | Impacto | Mitigación |
|---|---|---|---|

## 11. Cómo repetir las consultas
[URLs, comandos y consultas exactas de solo lectura.]

## 12. Sin explicar todavía
[Lista honesta de lo medido y no explicado, y de lo que no se pudo verificar.]
```

## Tabla de decisiones del dueño (con recomendación)

Cierra el discovery, los planes y los resultados. Desglosa **cada** pendiente con su pregunta y su recomendación; no basta con «hay 5 pendientes».

```markdown
| # | Decisión | Opciones | Recomendación del asistente | Consecuencia | Respuesta (fecha, quién) |
|---|---|---|---|---|---|
| D1 | [pregunta concreta] | A: ... / B: ... | [A, porque ...] | [qué pasa con cada una] | |
```

Las respuestas se registran con fecha y quién en el propio documento y, si son reglas de negocio, en el registro de reglas. Lo decidido se lista aparte como «ya decidido, no reabrir» (ver [decision-log-template.md](decision-log-template.md)).

---

## Variante: discovery de rendimiento con spike acotado

Úsala cuando el problema es «es lento y no sabemos por qué». Conserva los apartados 1-12 y **añade o sustituye**:

```markdown
## A. Problema y evidencia
- Qué se midió (con método y rango de varias corridas) y qué NO se logra explicar.
- Hipótesis descartadas con su sonda (tabla «Sospecha | Sonda | Resultado»).
## B. Decisión de producto
[Qué experiencia se busca: tiempo objetivo, tamaño de caso, comportamiento mientras espera.]
## C. Propuesta por fases
| Fase | Qué cambia | Qué mide | Cuándo se abandona |
|---|---|---|---|
## D. Opciones de motor o enfoque (A / B / C)
| Opción | Pros | Contras | Costo de reversa |
|---|---|---|---|
## E. Spike
- **Objetivo:** [una pregunta que responde].
- **Datos que no se commitean:** [volcados, muestras].
- **Métricas a capturar:**
  | Métrica | Cómo se captura | Valor actual | Valor del spike |
  |---|---|---|---|
- **Tope de tiempo:** [p. ej. 1 día; si se agota, se documenta lo aprendido y se detiene].
- **Inventario de funciones a conservar:** [lo que el enfoque nuevo no puede perder].
## F. Criterios de éxito
[Numéricos: «p95 < X s con N filas», «sin diferencia funcional en el banco de equivalencia».]
## G. Riesgos, pendientes y decisiones
```

Las fases ya ejecutadas se enlazan con su medición posterior (antes/después por tamaño de caso). Método de medición: [performance-investigation.md](../04_workflows/performance-investigation.md).

---

## Reglas de llenado

- **Todo «estado actual» se verifica al escribir** (versiones contra los manifiestos, ramas contra el remoto tras un `git fetch`) y se anota cómo. Un dato sin método de verificación no entra en la tabla de la sección 2.
- Cada hallazgo de código lleva `archivo:línea`; las cifras estimadas se marcan «estimación».
- La recomendación debe poder discutirse: si solo hay una opción, explica por qué las otras no aplican.
- No empieces a escribir código ni abras work items de implementación hasta que el dueño responda las decisiones. Los work items se proponen en simulación.
- Termina siempre con «Sin explicar todavía»; ocultar lo no entendido es el error más caro del formato.
- Si el discovery produce un plan por olas, continúa en [migration-waves-plan-template.md](migration-waves-plan-template.md).

## Relacionado
[discovery-stage.md](../04_workflows/discovery-stage.md) · [performance-investigation.md](../04_workflows/performance-investigation.md) · [project-plan-template.md](project-plan-template.md) · [infrastructure-evaluation-template.md](infrastructure-evaluation-template.md)
