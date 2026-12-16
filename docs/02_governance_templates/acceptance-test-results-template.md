# Plantilla: Resultados de pruebas de aceptación

> **Cuándo usarla:** al ejecutar (parcial o totalmente) el [plan de pruebas de aceptación](acceptance-test-plan-template.md). **Quién la llena:** quien ejecuta las pruebas; el dueño completa «Decisiones sobre los hallazgos» y la aceptación de riesgo. Cada pasada deja el documento coherente y fechado.

Nombre de archivo sugerido: `RESULTADOS_Pruebas_Aceptacion_<ambiente>_<AAAA-MM-DD>.md`.

---

## Esqueleto

```markdown
# RESULTADOS: Pruebas de aceptación [ambiente] ([AAAA-MM-DD])

> **Plan:** [enlace] — **Versiones probadas:** [commits o builds por repositorio] — **Ambiente:** [nombre; base a la que apunta, verificado]
> **Estado global:** [parcial / completo] — **Recomendación:** [Go / No-go / Go condicionado]

## 1. Resumen por bloque
| Bloque | Casos | OK | Falla | N/A | Sin ejecutar |
|---|---|---|---|---|---|

## 2. Tiempos medidos
| Operación | Tamaño del caso | Corrida 1 | 2 | 3 | Referencia |
|---|---|---|---|---|---|
<!-- Rango de varias corridas, nunca una sola cifra. Las cifras no medidas dicen «sin medir». -->

## 3. Hallazgos
### Hallazgo 1: [título]
- **Bloque / caso:** [ID de la matriz]
- **Severidad:** [1-4]
- **Qué se observó:** [evidencia sin datos reales]
- **Causa verificada:** [log con id de petición, o archivo:línea] — o «causa sin confirmar»
- **Bug de seguimiento:** [ID real o «ola siguiente»]
### Hallazgo 2: ...

## 4. Decisiones del dueño sobre los hallazgos
| Hallazgo | Decisión (bloquea / otra ola / sin cambio / se acepta) | Motivo | Fecha |
|---|---|---|---|

## 5. Causas y propuesta por bug
| Bug | Causa | Propuesta | Estimación |
|---|---|---|---|

## 6. Aceptación de riesgo por pruebas no ejecutadas
| Qué no se ejecutó | Por qué | Qué podría pasar | Quién acepta el riesgo | Fecha |
|---|---|---|---|---|

## 7. Datos de prueba por pasada
| Pasada | Qué se creó | Qué se borró | Verificación del borrado (404/consulta) | Queda a propósito |
|---|---|---|---|---|

## 8. Sin ejecutar y por qué
- [caso] — [motivo: sin acceso, efecto irreversible pendiente de autorización, herramienta de baja inexistente...]

## 9. Siguiente paso
[Go ejecutado / Bug de la ola siguiente creado: ID / re-prueba de qué].
```

---

## Reglas de llenado

- **Un resultado no ejecutado jamás se marca OK:** va a la sección 8 con motivo.
- Cada hallazgo se explica con una causa **verificada** en log o código; si no la hay, dilo («sin confirmar») y no la presentes como hecho.
- Los hallazgos no bloqueantes se agrupan en **un único Bug de la ola siguiente**, no en uno por hallazgo. El dueño decide por hallazgo; el documento registra su decisión, la fecha y el motivo.
- Un fallo de capacidad del ambiente pequeño se clasifica aparte del defecto de código (y se trata en un discovery de capacidad).
- Si una suposición previa resultó falsa (p. ej. a qué base apunta el ambiente), regístrala como hallazgo y corrige el plan; no la borres.
- La aceptación de riesgo lleva nombre de quien la acepta y fecha; sin eso no es una aceptación.
- Los datos de prueba se inventarían **por pasada** y se verifica su borrado; los restos se declaran.
- Las cifras de tiempo se publican con rango y con la advertencia «techo del ambiente de pruebas» si aplica.

## Relacionado
[acceptance-test-plan-template.md](acceptance-test-plan-template.md) · [acceptance-testing-pre-production.md](../04_workflows/acceptance-testing-pre-production.md) · [post-release-validation.md](../04_workflows/post-release-validation.md) · [known-issues-list-template.md](known-issues-list-template.md)
