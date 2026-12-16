# Plantilla: Registro de reglas de negocio (RN-NNN) y preguntas abiertas (PQ-NNN)

**Cuándo usarla:** en cualquier proyecto cuyas reglas de negocio vivan en la cabeza de unas pocas personas, en hojas de cálculo heredadas o repartidas en el código. Es el lugar único donde una regla **confirmada** se registra con quién la confirmó, cuándo y dónde vive en el código.
**Quién la llena:** el asistente o el desarrollador **propone**; la persona de negocio **confirma**. Nadie registra una regla como confirmada por deducción.

Se alimenta de [discovery](../04_workflows/discovery-stage.md), del [inventario de herramientas heredadas](legacy-tools-inventory-template.md) y de la [especificación para el desarrollador](spec-for-developer-template.md); los PR la citan en su sección de reglas de negocio ([pull-request-description-template](pull-request-description-template.md)). Parte del principio de [reporte honesto](../00_philosophy/honest-reporting-and-verification.md).

---

## Esqueleto del documento

```markdown
# Registro de reglas de negocio: [proyecto]

Qué dice cada regla, quién y cuándo la confirmó, y dónde está en el código.
**Fecha de corte:** [AAAA-MM-DD]   **Mantiene:** [rol]
```

### 1. Peso de cada fuente
1. **La persona que confirma (negocio) manda.**
2. **El código** dice qué hace hoy el sistema, no si es correcto.
3. **Las hojas, macros o procesos heredados** son referencia parcial: no todos están cargados y no contienen necesariamente todas las validaciones.

Si dos fuentes no coinciden, se dice y se pregunta; no se promedia.

### 2. Cómo se usa (obligatorio para el asistente)
- (a) Al aprender o deducir una regla (del código, de una hoja o de una conversación), **pregunta si se tomó bien** antes de darla por buena. Redáctala en una línea con su alcance (tipo de registro, operación, cliente).
- (b) Una vez confirmada, regístrala con fecha y quién; cítala en el documento del área o en la especificación.
- (c) Si difiere del código, márcala «difiere del código» y **no corrijas el código sin un work item**.
- (d) Si no conoces una regla, **pregunta**; no completes con suposiciones ni la des por completa porque viene de una hoja heredada.

### 3. Estados
| Estado | Significado |
|---|---|
| `confirmada` | la confirmó una persona de negocio, con fecha |
| `por confirmar` | propuesta redactada, sin confirmación |
| `difiere del código` | confirmada, pero el código hace otra cosa |
| `sin implementar` | confirmada y no existe en el código |
| `en implementación (<work item>)` / `implementada` | seguimiento del cambio |

### 4. Tabla de reglas

| ID | Regla | Alcance | Confirmó (fecha) | Dónde en el código | Estado |
|---|---|---|---|---|---|
| RN-001 | [Condición y su excepción en una frase] | [tipo, operación, cliente] | [rol] ([AAAA-MM-DD]) | [archivo, método] | confirmada |
| RN-002 | [regla] | [alcance] | [rol] ([fecha]) | [archivo, método] | difiere del código: [qué hace el código, impacto hoy, qué work item lo corrige antes de activarlo] |

Notas de uso de la tabla:
- La celda de regla es una frase con la condición y su excepción; no un párrafo.
- La celda de código cita archivo y método (o «sin implementar»). Si el estado es «difiere del código», describe la discrepancia en la propia celda.
- Un matiz posterior a una confirmación se agrega a la misma fila con su fecha («matiz [fecha]: ...»); no se sobrescribe la fecha original.
- Una regla que cambia de dueño del dato (qué sistema es la fuente de verdad) se anota en alcance.

### 5. Tabla de preguntas abiertas

| ID | Pregunta | Contexto | Estado |
|---|---|---|---|
| PQ-001 | [pregunta concreta, respondible con sí/no o un valor] | [qué dice el código; respuesta parcial con quién y cuándo] | abierta ([fecha]), por verificar con [prueba] |
| PQ-002 | [pregunta] | [contexto] | cerrada ([fecha]) -> RN-003 |

Las preguntas cerradas **permanecen** en la tabla, con la regla a la que dieron origen.

### 6. Resumen de discrepancias
<!-- Lista corta de reglas «difiere del código» o «sin implementar», con su work item o con «sin work item todavía». -->

---

## Reglas de llenado

1. **Distingue lo confirmado de lo deducido.** Una regla leída del código entra como `por confirmar`.
2. Cada regla lleva su alcance: una regla de un cliente o de un tipo de registro no se generaliza.
3. Cuando una regla clasifica datos reales, confírmala con la lista de valores reales y haz que viva en **una sola función** del código.
4. Los requerimientos y las especificaciones citan el RN; al cerrar un requerimiento se listan los RN registrados.
5. Un aviso sin bloqueo o un comportamiento que parece un error puede ser intencional: pregúntalo antes de abrir un Bug, y registra la respuesta.
6. Errores típicos: registrar una regla sin fecha ni confirmante; corregir el código sin work item porque «la regla difiere»; borrar una pregunta cerrada; confiar en que la hoja heredada trae todas las validaciones; permisos que se ocultan en el menú pero que el servidor acepta (anótalo como «difiere del código»).
