# Plantilla: Revisión visual de una pantalla nueva

> **Cuándo usarla:** al cerrar la construcción de una pantalla o módulo nuevo (o de un prototipo de UI) y antes de proponer el PR final: documenta qué se revisó, qué se decidió al cerrar brechas y qué se vio con cada tipo de sesión. **Quién la llena:** quien construyó o revisó la pantalla. Para comparar versiones completas de una aplicación usa el [plan integral comparativo](integrated-comparison-test-plan-template.md). Patrón de diseño: [strict-ui-layout-boundaries.md](../03_architecture_patterns/strict-ui-layout-boundaries.md).

Nombre de archivo sugerido: `REVISION_VISUAL_<pantalla>_<AAAA-MM-DD>.md`.

---

## Esqueleto

```markdown
# REVISIÓN VISUAL: [pantalla]

> **Fecha:** [AAAA-MM-DD] — **Revisó:** [rol] — **Estado:** [en revisión / cerrada]

## 1. Ramas y commits revisados
| Repositorio | Rama | Commit | Desplegado en |
|---|---|---|---|

## 2. Decisiones tomadas al cerrar brechas
| # | Brecha (lo que faltaba o sobraba) | Decisión | Quién decidió | Fecha |
|---|---|---|---|---|

## 3. Qué se vio por tipo de sesión
| Tipo de sesión | Menú y acceso | Carga de datos | Permisos / acciones visibles | Observaciones |
|---|---|---|---|---|
| [interno] | | | | |
| [autoservicio externo] | | | | |
| [interno con perfil externo] | | | | |

## 4. Hallazgos
| # | Hallazgo | Dónde | Evidencia (captura sin datos reales o medición) | Estado |
|---|---|---|---|---|
| 1 | | | | corregido / decidido / pendiente |

## 5. Estados de la pantalla
| Estado | ¿Revisado? | Nota |
|---|---|---|
| Carga (skeleton) | | |
| Vacío | | |
| Error | | |
| Muchos datos / datos largos | | |
| Tamaños de ventana ([1440x900], [1100x700], [móvil]) | | |

## 6. Cómo reproducir
- Comandos para levantar el ambiente y la pantalla.
- **Trampas del equipo:** [p. ej. «con 8 GB de RAM no se levanta todo a la vez; arranca solo X e Y»].
- Credenciales de prueba: [dónde están; nunca el valor].

## 7. Rol o acceso temporal
- Qué se usó para poder ver la pantalla, **el único lugar** donde reemplazarlo y la decisión sobre cuándo quitarlo.
```

---

## Reglas de llenado

- **Revisa con cada tipo de sesión del producto**, no solo con la sesión del desarrollador. La sesión cambia menús, permisos y carga de datos.
- Cada hallazgo termina en un estado: corregido, decidido (con quién) o pendiente. Ninguno queda «visto».
- La evidencia es una captura del panel sin datos reales o una medición, no una impresión.
- Las decisiones tomadas al cerrar brechas se registran con quién y cuándo; son las que el siguiente revisor no debe reabrir.
- Documenta cómo reproducir, incluidas las limitaciones de la máquina; sin eso la revisión no es repetible.
- Un rol o acceso temporal se declara siempre, con el punto único de reemplazo. Nunca se deja un atajo de autenticación sin documentar.
- Una revisión visual no sustituye las pruebas de comportamiento: si no ejecutaste el flujo, dilo.

## Relacionado
[prototype-report-template.md](prototype-report-template.md) · [integrated-comparison-test-plan-template.md](integrated-comparison-test-plan-template.md) · [ui-design-rules-as-code.md](../03_architecture_patterns/ui-design-rules-as-code.md) · [new-module-playbook.md](../04_workflows/new-module-playbook.md)
