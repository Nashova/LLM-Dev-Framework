# Plantilla: Plan de migración por olas

> **Cuándo usarla:** cuando una migración (de plataforma, de librería de UI, de motor de datos) es demasiado grande para un solo cambio y se divide en olas liberables por separado. Sale normalmente de un [discovery](discovery-template.md) aprobado. **Quién la llena:** quien lidera la migración; el dueño aprueba olas y decisiones.
> Continúa con [equivalence-testing.md](../04_workflows/equivalence-testing.md) para la estrategia de equivalencia y con [ui-parity-testing.md](../04_workflows/ui-parity-testing.md) si hay interfaz.

Nombre de archivo sugerido: `PLAN_Migracion_<tema>_<AAAA-MM-DD>.md`.

---

## Esqueleto

```markdown
# PLAN: Migración [tema] por olas

> **Fecha de corte:** [AAAA-MM-DD] — **Estado:** [borrador / aprobado]
> **Si algo contradice al código, manda el código.**

## 1. Alcance
- **Dentro:** ...
- **Fuera:** ...

## 2. Resumen
[5-8 líneas: qué se migra, en cuántas olas, riesgo principal, recomendación.]

## 3. Inventario verificado
| Elemento (pantallas, módulos, tablas, endpoints) | Cantidad | Fuente de la cifra (comando o consulta) |
|---|---|---|
<!-- Cada cifra con su método. Lo estimado se marca «estimación». -->

## 4. Principios
- [p. ej. el backend no cambia durante la migración del cliente; una ola = un PR por work item; nada se libera sin equivalencia demostrada]

## 5. Olas
| Ola | Contenido | Tamaño (S/M/L/XL) | Depende de | Criterio de salida |
|---|---|---|---|---|
| 0 | Base y herramientas | | — | |
| 1 | | | 0 | |

<!-- Diagrama de dependencias: lista «Ola 2 -> Ola 1 -> Ola 0» o un bloque mermaid. -->

### Ola [N]: [nombre]
- Qué entra · Qué se deja a propósito · Riesgos propios · Reversión de esta ola.

## 6. Estrategia de equivalencia
(ver sección siguiente)

## 7. Riesgos
| Riesgo | Probabilidad | Impacto | Mitigación |
|---|---|---|---|

## 8. Liberación y reversa
- Cómo se promueve cada ola (¿en bloque con el resto pendiente?) y cómo se deshace.
- Orden de despliegue y compatibilidad de las dos combinaciones de versión.

## 9. Mantenimiento continuo durante la migración
[Cómo se siguen aplicando correcciones y funciones nuevas sin romper la migración: congelar, doble aplicación, ramas.]

## 10. Backlog sugerido
(ver lista de work items abajo)

## 11. Decisiones para el dueño
| # | Decisión | Opciones | Recomendación | Consecuencia | Respuesta |
|---|---|---|---|---|---|

## 12. Cómo repetir las consultas
```

## Estrategia de equivalencia

```markdown
- **Referencia (golden master):** el código real de la rama base, no un módulo de prueba activado por bandera.
- **Escenarios:** [lista: sin cambios, editar un campo, quitar elementos, entrada inválida, id inexistente, claves extra, tipos inesperados, la forma exacta que envía la interfaz].
- **Muestra de casos reales:** [criterios: los más grandes, con casos raros, tipos y estados distintos, algunos al azar]. Semilla fija.
- **Aislamiento:** cada caso corre en una transacción que se revierte.
- **Corrida de control:** el mismo código contra sí mismo debe dar 0 diferencias.
- **Se normaliza:** secuencias, URL firmadas con expiración, marcas de tiempo.
- **Se compara:** respuesta HTTP + estado persistido (todas las tablas implicadas).
- **Resultado a publicar:** casos totales, idénticos, por tipo de respuesta, y no cubiertos con motivo.
- **Para la interfaz:** matriz de pantallas, tres tipos de sesión y estilos computados (ver el plan integral comparativo).
```

---

## Lista de work items de una ola («para crear»)

Se escribe **antes** de crear los work items. El documento es la fuente: se crean primero en simulación y luego, con confirmación, de verdad.

```markdown
# Work items para crear: Ola [N]

| Campo común | Valor |
|---|---|
| Sprint | [sprint] |
| Etiquetas | [etiqueta del proyecto, ola-N] |
| Área | [área] |
| Prioridad | [valor o «Por priorizar»] |
| Estimación | [puntos 1-2-3-5-8-13 por PBI; horas por Task] |

## Ítem [N.1]: [título con prefijo de módulo]
- **Descripción:** ...
- **Criterios de aceptación:**
  - [ ] ...
- **Origen en el código:** `archivo:línea`
- **IDs en los commits:** [se completa al crear: `Related work items: #ID`]
- **Tasks:** [Backend] / [Frontend] / [Docs] con horas.
```

---

## Reglas de llenado

- **Inventario antes que olas:** una ola sin inventario verificado es una conjetura. Cada cifra con su comando.
- Cada ola debe poder liberarse y revertirse sola; si no, junta olas hasta que pueda.
- Si el flujo de ramas promueve en bloque, cada ola arrastra lo pendiente: mide el diff antes de prometer una liberación parcial ([release-promotion.md](../04_workflows/release-promotion.md)).
- La equivalencia no se declara con «las pruebas pasan»: se publica con números y cobertura declarada.
- No inventes IDs de work item en el backlog; el documento dice «a crear».
- Un hallazgo menor de una ola va a un único work item de la ola siguiente, no a uno por hallazgo.

## Relacionado
[discovery-template.md](discovery-template.md) · [project-plan-template.md](project-plan-template.md) · [work-items-and-estimation.md](../04_workflows/work-items-and-estimation.md) · [db-engine-migration.md](../03_architecture_patterns/db-engine-migration.md)
