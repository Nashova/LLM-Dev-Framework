# Plantilla: Evaluación de infraestructura y proyección de capacidad

**Cuándo usarla:** cuando alguien pregunta «¿aguanta el servidor?», «¿hay que comprar hardware?» o «¿qué pasa si el volumen se duplica?» y tienes evidencia de **configuración** pero todavía no mediciones del servidor.
**Quién la llena:** quien hace el análisis (persona o sesión de IA). El dueño del producto decide sobre el hardware; el documento le entrega la decisión con su recomendación.

Se complementa con el [paquete de medición de carga](load-measurement-package-template.md), que produce los datos que aquí faltan, y con el flujo de [investigación de rendimiento](../04_workflows/performance-investigation.md). Los riesgos de compartir host están en [shared-host-operations](../03_architecture_patterns/shared-host-operations.md).

---

```markdown
# Evaluación de infraestructura y proyección: [sistema o servicio]

**Fecha de corte:** [AAAA-MM-DD]
**Elaboró:** [rol o persona]
**Estado:** [p. ej. «evaluación con evidencia de configuración; faltan mediciones del servidor»]
**Regla de precedencia:** si algo contradice a la configuración real o a una medición, mandan estas.
```

## 1. Conclusión
<!-- Antes que toda la evidencia: 3-6 líneas con la respuesta y la tabla de prioridades. -->

| Prioridad | Cambio | Cuándo |
|---|---|---|
| 1 | [cambio de mayor impacto y menor costo] | [antes de X / esta semana] |
| 2 | [cambio] | [fecha o condición] |

**Decisión sobre hardware:** [p. ej. «no comprar hasta tener la foto del servidor» / «ampliar memoria antes del hito X»]. Motivo en una frase.

## 2. Qué se revisó y qué no
- **Revisado:** [configuración de contenedores, pipelines, límites de memoria, topología, ...].
- **No revisado (sin acceso):** [métricas del host, logs del proxy, base de datos de producción, ...]. Cada elemento con quién podría darlo.

## 3. Topología verificada

| Componente | Dónde corre | Recursos asignados | Fuente de verificación |
|---|---|---|---|
| [componente] | [host] | [CPU / RAM / disco] | [archivo de configuración, pipeline, inventario] |

## 4. Hallazgos
<!-- Numerados. Cada uno con nivel de verificación: verificado (lo vi en configuración o dato), inferido (se deduce), sin confirmar. -->

1. **[Hallazgo].** Evidencia: [archivo o comando]. Nivel: [verificado / inferido / sin confirmar].

## 5. Proyección
- **Datos de partida y su límite:** [qué cifras se usaron, de cuándo y qué no representan].
- **Lo que NO es el cuello:** [componentes descartados, con la medición o configuración que lo respalda].
- **El primer problema real:** [qué se agota primero y con qué volumen].
- **Riesgos que el equipo no controla:** [proveedor, red, host compartido con otros equipos].
- **Hitos:** [volumen o fecha en que cada límite se alcanza].

Toda cifra estimada lleva la marca «estimación» junto al número.

## 6. Plan por fases

| Fase | Qué se hace | Criterio de salida | Reversa |
|---|---|---|---|
| 0 | [contención inmediata o medición] | [condición verificable] | [cómo se deshace] |
| 1 | [cambio] | [condición] | [reversa] |

## 7. Qué falta medir y cómo
<!-- Lista de mediciones pendientes; cada una apunta a una hipótesis del paquete de medición y a quien puede ejecutarla. -->

## 8. Impacto del trabajo en curso
<!-- Qué cambios planeados o en vuelo (migraciones, nuevos módulos, cargas masivas) aumentan o reducen la carga estimada. -->

---

## Reglas de llenado

1. **Separa lo verificado por configuración de lo que requiere medición.** Una configuración dice cuánto *puede* usar un proceso, no cuánto *usa*.
2. **No recomiendes comprar** antes de medir; si hay presión por decidir, la recomendación es una medición con fecha y responsable.
3. Si hay otros equipos en el mismo host, nómbralo como riesgo y no propongas tocar lo ajeno.
4. Cuando llegue una medición que contradice una cifra de este documento, agrega una sección «Actualización [fecha]» que diga qué se dijo, qué era y cómo se vio; no reescribas en silencio.
5. Errores típicos: presentar una estimación sin marcarla; llamar «cuello de botella» a algo que no se midió; olvidar la sección 2 (lo no revisado) y dar la impresión de una cobertura que no existe.
6. Si el documento nace de una medición hecha por otra persona, enlaza la plantilla de resultados recibida y cita las mediciones con su ventana (promedio o pico).
