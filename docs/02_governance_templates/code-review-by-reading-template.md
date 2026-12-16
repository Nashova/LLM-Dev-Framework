# Plantilla: Revisión de código por lectura de un work item

> **Cuándo usarla:** cuando revisas un PR o un conjunto de commits **leyendo el código**, sin haber ejecutado el comportamiento (por falta de ambiente, datos o tiempo). El documento deja claro que es una revisión por lectura y entrega, como pendiente, la verificación de comportamiento. **Quién la llena:** el revisor (persona o agente). Flujo de revisión y fusión: [pr-review-and-merge.md](../04_workflows/pr-review-and-merge.md).

Nombre de archivo sugerido: `REVISION_<work-item>_<tema>.md`.

---

## Esqueleto

````markdown
# REVISIÓN: [work item] — [título]

> **Estado:** revisión **por lectura de código**; falta verificar el comportamiento.
> **Revisado:** [PR, rama y commits, con el hash]
> **Ambiente de la revisión:** [qué se pudo y qué no se pudo ejecutar]

## 1. Veredicto
[Aprobado / Aprobado con ajustes / Requiere cambios], en 2-3 líneas. Qué es seguro afirmar y qué no.

## 2. Lo que quedó bien
| Requisito o criterio de aceptación | Dónde está en el código (archivo:línea) |
|---|---|
| | |

## 3. Ajustes pendientes
### Medios
| # | Ajuste | archivo:línea | Por qué importa |
|---|---|---|---|
### Bajos
| # | Ajuste | archivo:línea | Por qué importa |
|---|---|---|---|

## 4. Qué falta verificar en ejecución
- Script o prueba de comportamiento: [archivo] — **escrito pero no corrido**.
- Cómo correrlo contra una base de pruebas:
  ```bash
  # comandos exactos; indica la base de pruebas y que NO es producción
  ```
- Resultados esperados por caso: [lista].

## 5. Siguientes pasos
| Paso | Quién | Depende de |
|---|---|---|

## 6. Nota de ambiente
[Limitaciones: sin acceso a datos reales, suite que no carga completa, etc.]
````

---

## Reglas de llenado

- **Una revisión por lectura no se presenta como verificación de comportamiento.** El encabezado lo dice; el veredicto no usa «funciona», usa «el código implementa».
- El script de comportamiento que no se corrió se entrega como pendiente, con instrucciones para correrlo; no lo cuentes como evidencia.
- Contrasta contra los criterios de aceptación del work item, requisito por requisito, con `archivo:línea`. Un requisito sin línea es una brecha.
- Revisa el **diff real**, no el título del PR: el título es una pista y no prueba qué cambió. Comprueba también el tipo real del work item enlazado.
- Separa ajustes por severidad. Un ajuste «medio» es algo que cambia el comportamiento en un caso realista.
- Revisa lo que no está en el diff: pruebas que faltan, migraciones, el caso de datos ausentes o centinela, autorización en el servidor.
- No apruebes ni fusiones en nombre del dueño; el veredicto es una recomendación.

## Relacionado
[acceptance-test-results-template.md](acceptance-test-results-template.md) · [pr-review-and-merge.md](../04_workflows/pr-review-and-merge.md) · [honest-reporting-and-verification.md](../00_philosophy/honest-reporting-and-verification.md) · [test-suite-hygiene.md](../03_architecture_patterns/test-suite-hygiene.md)
