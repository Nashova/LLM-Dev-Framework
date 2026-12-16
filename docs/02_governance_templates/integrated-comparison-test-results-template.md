# Plantilla: Resultados de las pruebas integrales comparativas (por pasadas)

> **Cuándo usarla:** durante y después de ejecutar el [plan integral comparativo](integrated-comparison-test-plan-template.md). **Quién la llena:** quien ejecuta; el dueño responde «diferencias que se dejan». Se trabaja por **pasadas**: cada una actualiza el mismo documento y lo deja coherente y fechado.

Nombre de archivo sugerido: `RESULTADOS_Pruebas_Integrales_<nuevo>_<AAAA-MM-DD>.md`.

---

## Esqueleto

```markdown
# RESULTADOS: Pruebas integrales [versión nueva] vs [vigente]

> **Plan:** [enlace] — **Versiones:** vigente [commit/bundle], nueva [commit/bundle]
> **Tipos de sesión probados:** [lista]
> **Aviso:** los datos difieren entre ambientes; se compara comportamiento y apariencia, no cifras.
> **Estado global:** [parcial: N de la matriz ejecutados] — última pasada: [AAAA-MM-DD]

## 1. Tabla de defectos
| # | Clasificación | Dónde (pantalla, sesión) | Observación | Causa probable (archivo:línea) | Task | PR | Estado |
|---|---|---|---|---|---|---|---|
| 1 | Defecto / Regresión visual | | | | [ID, horas] | | abierto / corregido |

## 2. Sin diferencias
<!-- Lo comparado que no mostró hallazgos. Evita repetirlo en la siguiente pasada. -->
- [pantalla o flujo] — [sesiones] — [pasada en que se comparó]

## 3. Pasadas
### Primera pasada ([fecha])
- Alcance: [filas de la matriz]. Resultado: [N defectos, M sin diferencias].
### Segunda pasada ([fecha])
- Estilos computados medidos:
  | Elemento | Propiedad | Vigente | Nuevo |
  |---|---|---|---|
  | [botón primario] | altura (px) | | |
- Regla candidata validada por inyección: [selector y valor].
### Tercera y cuarta pasada
- [mismo formato]

## 4. Registro de PR y Tasks
| Task | Horas estimadas | Horas trabajadas | PR | Estado |
|---|---|---|---|---|

## 5. Hallazgos de causa raíz
[Defectos que comparten causa: un único selector, una opción de configuración de la librería, una API retirada.]

## 6. Diferencias que se dejan (decisión del dueño)
| Diferencia | Clasificación | Motivo para dejarla | Decisión (fecha) |
|---|---|---|---|

## 7. Pendientes de la matriz
| Bloque / fila | Qué falta | Motivo |
|---|---|---|

## 8. Criterios de salida
- [ ] Cero defectos funcionales abiertos.
- [ ] Todas las diferencias visuales clasificadas con decisión.
```

---

## Reglas de llenado

- Cada fila de defecto trae medición o captura; cada «esperada» cita la causa del framework.
- La lista «Sin diferencias» es obligatoria: sin ella la pasada siguiente repite el trabajo.
- Lo no ejecutado queda como pendiente de la matriz con motivo; nunca se asume equivalente.
- Los estilos se miden en ambos ambientes con el mismo tamaño de ventana y la misma sesión; una diferencia de 0.6 px importa si el contenedor tenía margen cero.
- Un defecto sin Task con horas no existe: registra ID y horas al abrirlo.
- Las diferencias que el dueño decide dejar se anotan como decisión (con fecha), no se borran de la tabla.
- Una medición de interfaz debe cuadrar aritméticamente (p. ej. en una lista virtualizada, espaciador = N × alto de fila); si no cuadra, la medición está mal.
- Las capturas son solo del panel y sin datos reales.

## Relacionado
[integrated-comparison-test-plan-template.md](integrated-comparison-test-plan-template.md) · [visual-review-template.md](visual-review-template.md) · [ui-parity-testing.md](../04_workflows/ui-parity-testing.md) · [decision-log-template.md](decision-log-template.md)
