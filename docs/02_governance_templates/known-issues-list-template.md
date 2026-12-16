# Plantilla: Listas «problemas conocidos» y «resueltos, no los reportes como pendientes»

**Cuándo usarla:** en el archivo de entrada del proyecto (o en un documento enlazado desde él), cuando las sesiones de IA y las personas nuevas pierden tiempo o tokens **redescubriendo** defectos ya investigados, o **reportando como pendiente** algo que ya se arregló.
**Quién la llena:** quien investiga o corrige el problema, en el mismo cambio que lo investiga o lo corrige.

Son dos listas hermanas. Un elemento vive en una o en la otra, y se mueve cuando cambia su estado. Complementa el [catálogo de incidentes](../05_reference/incident-catalog.md), el [registro posterior a un incidente](postmortem-log-template.md) y el diseño del [archivo de entrada para LLM](../03_architecture_patterns/llm-entry-file-design.md).

---

## Esqueleto

```markdown
## Problemas conocidos (no los redescubras)

Defectos y límites ya investigados. Cada fila dice cuándo y cómo se verificó.
Antes de gastar tiempo en un síntoma de esta lista, lee la fila: ya se sabe la causa o la restricción.

| # | Síntoma | Causa conocida o límite | Qué hacer / cómo esquivarlo | Verificado (fecha) | Método de verificación | Seguimiento |
|---|---|---|---|---|---|---|
| K-01 | [lo que se ve] | [causa o restricción] | [acción segura o «no corregir» y por qué] | [AAAA-MM-DD] | [comando, consulta o prueba] | [work item / sin work item / decisión: no corregir] |

## Resueltos (no los reportes como pendientes)

Lo que ya se corrigió. Si lo ves otra vez, primero comprueba que tu entorno tenga el cambio.

| # | Síntoma que podrías ver | Cómo se resolvió | Resuelto (fecha) | Verificación | Si reaparece |
|---|---|---|---|---|---|
| R-01 | [síntoma] | [cambio y dónde] | [AAAA-MM-DD] | [comando o prueba] | [qué comprobar primero: versión, caché, entorno antiguo] |
```

---

## Cómo se mueve un elemento

1. **De «conocido» a «resuelto»:** al corregirse, en el **mismo commit** de la corrección: elimina la fila de la primera lista, agrégala a la segunda con la fecha y la verificación posterior (prueba que falla sin el cambio y pasa con él; comprobación en el ambiente).
2. **De «resuelto» a «conocido»:** si reaparece, se mueve de vuelta con una nota («reaparece [fecha]: causa distinta/igual») y se vincula al registro de incidentes.
3. **Retiro:** una fila de «resueltos» se elimina cuando ya nadie puede encontrar el entorno viejo (por ejemplo, tras una migración completa), con una línea en el changelog.
4. **Descarte:** un conocido que el dueño decide no corregir pasa a una fila con «decisión: no corregir», fecha y motivo, y se anota en el [registro de decisiones](decision-log-template.md).

## Rarezas que se documentan como «decisión: no corregir»

Nombres heredados engañosos, valores de entorno que no significan lo que dicen, archivos de configuración muertos tras una migración. Se documentan con la advertencia explícita de **no «arreglarlos»**: corregirlos rompería un ambiente que hoy funciona. Si es solo confusión y no riesgo, la fila explica qué significa realmente.

## Ejemplo (genérico)

| # | Síntoma | Causa conocida | Qué hacer | Verificado | Método |
|---|---|---|---|---|---|
| K-01 | El script de arranque falla dentro del contenedor con «archivo no encontrado» | Los saltos de línea del script son CRLF y el contenedor Linux los interpreta como parte del intérprete | Verifica los saltos de línea del archivo antes de reconstruir la imagen | [fecha] | abrir el archivo con un visor que muestre fines de línea; el error desaparece al convertirlo |

Cuando se agregó una regla de atributos de Git que fuerza LF en esos archivos, la fila pasó a «Resueltos».

---

## Reglas de llenado

1. **Toda fila lleva fecha y método de verificación.** Sin ellos la lista envejece sin avisar: una afirmación sobre el estado de un pipeline o de un ambiente es verdad *en una fecha*.
2. Escribe el **síntoma** tal como lo vería quien llega sin contexto (mensaje literal si existe), no tu nombre interno del problema.
3. Pon la lista cerca del inicio del archivo de entrada o enlázala con una línea de enrutamiento («si ves X, lee K-nn»); una lista que nadie lee a tiempo no ahorra nada.
4. Mantén la lista corta: lo que ya tiene documento propio se enlaza, no se copia.
5. Revisa ambas listas cuando cambies un pipeline, un ambiente o una política; dos documentos del mismo proyecto llegaron a contradecirse por no hacerlo.
6. Errores típicos: dejar en «conocidos» algo ya corregido; mover a «resueltos» sin verificarlo en el ambiente; no registrar el método (nadie puede repetirlo); poner credenciales o hosts reales en una fila.
