# Plantilla: Registro de decisiones del dueño y tabla de decisiones con recomendación

**Cuándo usarla:** (1) al cerrar un discovery, plan o resultado de pruebas, cuando hay decisiones que solo el dueño del producto puede tomar (tabla con recomendación); (2) de forma continua, para dejar constancia de lo ya decidido y que una sesión futura no lo reabra.
**Quién la llena:** quien prepara las opciones (persona o sesión de IA) llena la tabla de decisiones pendientes con su recomendación; el dueño responde; quien registra anota la respuesta con fecha y alcance exacto.

Se conecta con el [discovery](discovery-template.md), el [handoff de sesión](session-handoff-template.md), la [bitácora](bitacora-template.md) y el [registro de reglas de negocio](business-rules-registry-template.md) (si la decisión es una regla). Ver [autorización y autonomía](../00_philosophy/authorization-and-autonomy.md).

---

## Parte A. Tabla de decisiones pendientes (con recomendación)

```markdown
## Decisiones para el dueño

| # | Decisión | Opciones | Recomendación | Consecuencia | Respuesta (fecha, quién) |
|---|---|---|---|---|---|
| D1 | [pregunta concreta] | A: [opción]; B: [opción]; C: [opción] | [A / B / C] porque [razón en una frase] | [qué pasa si se elige cada una, incluido el costo de revertir] | [pendiente] |
| D2 | [pregunta] | [opciones] | [recomendación] | [consecuencia] | [pendiente] |
```

Reglas de esta tabla:
- Desglosa los pendientes **uno por uno**, cada uno con su pregunta y su recomendación; «hay 5 pendientes» no es una pregunta.
- Una decisión por fila. Si dos están acopladas, dilo en «Consecuencia».
- La recomendación es del asistente; la decisión es del dueño. Nunca se registra la recomendación como decisión.

Variantes que usan la misma forma:
- **Hallazgos de pruebas:** `hallazgo | decisión | motivo` (por ejemplo, «ninguno bloquea: todos van a un solo Bug de la ola siguiente»).
- **Diferencias que se dejan** tras una comparación de versiones: `diferencia | decisión | motivo`.
- **Decisión sobre recursos:** «no comprar hasta tener la medición del servidor».

## Parte B. Registro de decisiones tomadas

```markdown
# Registro de decisiones: [proyecto]

| ID | Fecha | Decisión | Alcance exacto | Quién | Qué reabre | Qué NO reabre | Dónde se aplica |
|---|---|---|---|---|---|---|---|
| DEC-001 | [AAAA-MM-DD] | [qué se decidió, en una frase] | [a qué módulos, roles, ambientes o casos aplica; a cuáles no] | [rol del dueño] | [condiciones que obligan a revisarla] | [lo que sigue cerrado aunque cambie algo cercano] | [archivo o documento que la hace cumplir] |
```

Estados de una decisión: `vigente`, `por confirmar` (propuesta con valor por defecto), `reemplazada por DEC-nnn`. La reemplazada se conserva marcada, con enlace a la nueva.

### Decisiones de proceso con fecha
Para decisiones de flujo de trabajo, usa una lista numerada «Decisiones tomadas el [AAAA-MM-DD]» y una lista de «Pendientes» explícitos. Marca «por confirmar» lo que es propuesta con valor por defecto.

---

## Reglas de llenado

1. **Aplica la decisión con su alcance exacto, sin ampliarla.** Si el dueño decidió que un módulo es solo para administradores sin desglose por función, eso no autoriza aplicar lo mismo a otros módulos; y no se «restaura» una restricción creyendo que corrige un error.
2. **Escribe la decisión junto al código que la hace cumplir** (un comentario con el ID) y cítala en el documento del área.
3. **Un tema cerrado se registra en tres lugares:** el handoff («ya decidido, no reabrir»), el tracker (descartado con motivo) y la memoria del asistente, para que una sesión futura no lo proponga otra vez. Ejemplo genérico: «no rotar credenciales del repositorio» cierra los pendientes asociados; nunca copies un valor a un documento nuevo.
4. **Una decisión sobre ambientes cambia lo documentado.** Si el dueño confirma que un ambiente es de pruebas, marca la nota antigua como «reemplazada» y enlaza la decisión; a partir de ahí las pruebas con escritura se hacen sin volver a preguntar, dentro de ese alcance.
5. **Una decisión no es permiso para otra acción.** La autorización es por acción y por sesión; el registro dice qué se decidió, no autoriza acciones nuevas.
6. Registra la respuesta con fecha y quién, en el mismo documento donde se preguntó y, si es una regla de negocio, en el registro de reglas.
7. Errores típicos: guardar la recomendación como decisión; omitir el alcance (y que alguien lo generalice); no marcar la decisión reemplazada; dejar decisiones solo en el chat; proponer como pendiente algo que el dueño ya cerró.
