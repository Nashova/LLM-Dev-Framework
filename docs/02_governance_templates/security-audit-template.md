# Plantilla: Auditoría de seguridad estática

> **Cuándo usarla:** para una revisión de seguridad por lectura del código y la configuración (sin ejecutar ataques) antes de una liberación importante o cuando se hereda un sistema. **Quién la llena:** el auditor (persona o varios agentes revisores en paralelo). **Clasificación:** el documento es **confidencial**; sus hallazgos describen debilidades explotables. Complementa, no sustituye, la auditoría previa a publicar un repositorio ([skill pre-publication-audit](../../skills/pre-publication-audit/SKILL.md)) y el patrón [secrets-management.md](../03_architecture_patterns/secrets-management.md).

Nombre de archivo sugerido: `AUDITORIA_Seguridad_<sistema>_<AAAA-MM-DD>.md`.

---

## Esqueleto

```markdown
# AUDITORÍA DE SEGURIDAD: [sistema]

> **CONFIDENCIAL.** Distribución: [roles]. No copiar a canales abiertos ni a repositorios públicos.
> **Fecha:** [AAAA-MM-DD] — **Auditor:** [rol] — **Rama/commit auditado:** [hash]

## 1. Alcance y método
- Lectura estática por [N] revisores en paralelo, **sin ejecución** ni pruebas activas.
- Repositorios y capas cubiertos: [lista].
- **Etiqueta de confianza de cada hallazgo:**
  - `[V]` verificado: lo vi en código, configuración o dato.
  - `[R]` razonado: se deduce de lo verificado, no se probó.
  - `[S]` supuesto o sospecha: falta confirmar.

## 2. Resumen ejecutivo
| Severidad | Cantidad | Principales |
|---|---|---|
| Crítica | | C1, C2 |
| Alta | | |
| Media | | |
| Baja | | |

## 3. Hallazgos críticos
### C1 [V|R|S]: [título]
- **Dónde:** `archivo:línea` (los secretos se citan por ubicación, **nunca por valor**).
- **Qué permite:** [impacto concreto].
- **Cómo se explota (nivel conceptual):** ...
- **Remediación:** ...
- **Fase del plan:** 0 / 1 / 2.

## 4. Hallazgos altos (H1...), medios (M1...) y bajos (L1...)
[Mismo formato, más breve.]

## 5. Dependencias vulnerables
| Paquete | Versión | Problema | Corrección sugerida |
|---|---|---|---|

## 6. Plan de remediación por fases
| Fase | Qué | Plazo | Responsable |
|---|---|---|---|
| 0 — Contención | [rotar o revocar lo expuesto, cerrar lo explotable ya] | 48 h | |
| 1 — Corto plazo | | | |
| 2 — Estructural | | | |

## 7. Qué NO cubre esta auditoría
[Infraestructura no revisada, pruebas activas, terceros, ingeniería social, ejecución en vivo.]

## 8. Aspectos correctos observados
[Controles que sí funcionan; evitan rehacer trabajo y reconocen lo bueno.]
```

---

## Reglas de llenado

- **Nunca escribas el valor de un secreto**; indica ubicación, tipo y desde cuándo está expuesto. Si encontraste credenciales vivas, el hallazgo va a la fase 0 y se activa el procedimiento de [secret-leak-incident-patterns.md](../03_architecture_patterns/secret-leak-incident-patterns.md).
- La etiqueta `[V]/[R]/[S]` es obligatoria en cada hallazgo. El resumen ejecutivo no presenta un `[S]` como hecho.
- Un hallazgo sin `archivo:línea` o sin consulta no es verificable: etiquétalo `[S]`.
- La evidencia con tokens o datos reales se guarda fuera del repositorio y no se copia al documento.
- Declara siempre «qué no cubre»: el lector no debe inferir que lo no mencionado es seguro.
- Incluye aspectos correctos; una auditoría solo negativa se desacredita.
- Verifica los hallazgos de otros revisores antes de elevarlos a `[V]`; el cruce entre revisores reduce falsos positivos.
- Marca el documento con su clasificación y no lo publiques en un repositorio abierto.

## Relacionado
[secrets-management.md](../03_architecture_patterns/secrets-management.md) · [secret-leak-incident-patterns.md](../03_architecture_patterns/secret-leak-incident-patterns.md) · [external-integration-safety.md](../03_architecture_patterns/external-integration-safety.md) · [known-issues-list-template.md](known-issues-list-template.md)
