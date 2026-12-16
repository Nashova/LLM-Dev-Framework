# Plantilla: Especificación para el desarrollador

> **Cuándo usarla:** cuando una sesión de análisis (o el líder) entrega a otra persona o agente lo que se va a construir. Separa el **qué y por qué** (decidido por el líder) del **cómo**. **Quién la llena:** quien analizó y decidió. Es distinta de [requirement-spec-template.md](requirement-spec-template.md), que es el requisito de negocio: esta es la especificación de implementación, con cambios por archivo, aceptación y orden de despliegue.

Nombre de archivo sugerido: `SPEC_<tema>.md`.

---

## Esqueleto base

```markdown
# SPEC: [tema]

> **Alcance:** [qué entra y qué no]
> **Regla de PR:** un PR por work item.
> **Work item:** [ID real]. Si no existe, se crea o se pide; **no se inventa**.
> **Origen del pedido:** [quién y cuándo]
> **Zona sensible:** [qué no se debe tocar sin preguntar: formatos de ancho fijo, archivos protegidos, contratos con terceros]

## 1. Problema con evidencia
| # | Hecho | Dónde (archivo:línea / consulta) |
|---|---|---|

## 2. Reglas de negocio
<!-- Decisión del líder, con fecha. Si la regla no está confirmada, márcala «por confirmar» y NO la implementes. -->
| ID | Regla | Decidió (fecha) | Estado |
|---|---|---|---|

## 3. Diseño
- Qué cuenta como [concepto central] (criterio verificable).
- Endpoints o contratos: método, ruta, entrada, salida, errores.
- Cómo se hace cumplir en **cada petición** (en el servidor, no solo ocultando un botón).
- Flujo de baja o eliminación (lógica o física, qué pasa con lo dependiente).
- Autorización y trazabilidad (quién puede, qué queda auditado).

## 4. Cambios por archivo y por repositorio
| Repo | Archivo | Cambio | Tipo (nuevo / modifica / borra) |
|---|---|---|---|

## 5. Interfaz
| Pantalla o elemento | Comportamiento | Estados (carga, vacío, error) |
|---|---|---|

## 6. Pruebas a escribir
- [ ] [caso] (debe fallar sin el cambio y pasar con él)

## 7. Checklist de aceptación
- [ ] [criterio observable]

## 8. Orden de despliegue y riesgos
- Orden (servicio antes que cliente, migración antes que código) y compatibilidad de las dos combinaciones de versión.
- Tarea de limpieza o migración de datos: **`dry-run` por omisión**.
- Riesgos y mitigación. **Fuera de alcance.**

## 9. Referencias
```

---

## Variante: limpieza o borrado seguro de datos

Úsala cuando la especificación borra o modifica datos en masa. Sustituye los apartados 3 y 8 por:

```markdown
## 3. Diseño de la limpieza
### 3.1 Relaciones y llaves foráneas
| Tabla | Depende de | Regla de FK (restrict / cascade) | Orden de borrado |
|---|---|---|---|
### 3.2 Qué se considera «basura»
[Criterio verificable por consulta, no por intuición.]
### 3.3 Cómo se protegen los datos de otros clientes o ámbitos
- Se identifica por **id**, no por nombre.
- Se re-acota el alcance en **cada tabla** del borrado.
- Pruebas de integridad **dentro de la transacción**, antes del commit.
### 3.4 Vista previa obligatoria con ROLLBACK
La herramienta siempre calcula el efecto completo y revierte; solo una segunda ejecución explícita confirma.
### 3.5 Aislamiento y topes
- Nivel de aislamiento alto (p. ej. `REPEATABLE READ`) + bloqueo de filas afectadas.
- Topes de cantidad por ejecución; parámetros y valores por defecto.
### 3.6 Flujo de la herramienta y qué NO hace
## 8. Hallazgos descubiertos al diseñar y decisiones pendientes
## 9. Plan de pruebas sobre una copia
| Caso | Tipo (borde / inyección de fallo / concurrencia) | Resultado esperado |
|---|---|---|
## 10. Pasos siguientes
```
Confirmación del usuario y diseño de borrados: [destructive-action-confirmation.md](../03_architecture_patterns/destructive-action-confirmation.md).

## Variante: reporte con caché (causa raíz con evidencia)

Úsala cuando un reporte o salida generada se sirve desactualizada o incorrecta por una caché.

```markdown
# SPEC: [reporte] desactualizado por caché
## Resumen
Causa, alcance, por qué no basta quitar la caché, qué se propone.
## Hechos
| Hecho | Dónde (archivo:línea) |
|---|---|
## Entradas que cambian el contenido
| Entrada (base propia, sistema externo, otro servicio, plantilla en otro repo) | ¿La clave de caché la refleja? | ¿Algún evento la invalida? |
|---|---|---|
<!-- Si alguna fila dice «no» y «no», esa es la causa. -->
## Agravantes
[Ej.: un resultado degradado (la fuente externa falló y se toleró) se guardó todo el periodo.]
## Síntomas relacionados
[Ej.: un botón «Recargar» que pide la misma URL.]
## Mediciones
| Caso | Corrida 1 | Corrida 2 | Corrida 3 | Rango |
|---|---|---|---|---|
> Techo local: no es una promesa de producción.
## Solución por fases
1. Corrección pequeña (invalidar o ampliar la clave).
2. Raíz del rendimiento (por qué se necesitaba la caché).
3. Regla y prueba para que no reaparezca.
## Criterios de aceptación · Mientras tanto · Cómo repetir la medición
## Límites del análisis (qué cifra no se midió)
```

---

## Reglas de llenado

- Cada afirmación sobre cómo funciona hoy se ancla a `archivo:línea` o a una consulta.
- **Antes de cualquier caché enumera todas las entradas que cambian la salida.** Una clave solo vale si las refleja todas, o se invalida por evento. Un resultado degradado no se cachea. En pruebas, la caché debe estar activa al menos en la prueba del reporte: con un almacén nulo nada puede detectar el defecto.
- La spec no autoriza reglas no confirmadas: pregunta y registra (ver [business-rules-registry-template.md](business-rules-registry-template.md)).
- En cambios de datos: vista previa con reversión, `dry-run` por omisión, topes y una copia para probar; nunca pruebes la limpieza por primera vez en el ambiente real.
- Una sola fuente de verdad para el contrato: si cambia el diseño, actualiza este documento en el mismo PR.

## Relacionado
[work-item-template.md](work-item-template.md) · [traceable-change-flow.md](../04_workflows/traceable-change-flow.md) · [data-and-query-pitfalls.md](../03_architecture_patterns/data-and-query-pitfalls.md) · [requirement-spec-template.md](requirement-spec-template.md)
