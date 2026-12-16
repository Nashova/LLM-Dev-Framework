# Plantilla: Inventario de herramientas heredadas con fichas

**Cuándo usarla:** antes de reconstruir, migrar o retirar un conjunto de herramientas administrativas, macros, scripts o pantallas internas que alguien construyó con el tiempo y que nadie documentó. Sirve para que quien las reconstruya no dependa de la memoria de quien las escribió.
**Quién la llena:** quien hace el análisis leyendo el código y probando en un ambiente de pruebas. Las partes que dependen de conocimiento del negocio las confirma el responsable del área.

Es un documento de [discovery](../04_workflows/discovery-stage.md): no autoriza ningún cambio. Cada hallazgo de reglas de negocio se registra además en el [registro de reglas](business-rules-registry-template.md).

---

## Marca de verificación

Usa estas marcas en todo el documento:

| Marca | Significado |
|---|---|
| `V` | verificado: lo vi en código, dato o prueba |
| `I` | inferido: se deduce de lo verificado |
| `NV` | no verificado: pregunta abierta para el responsable |

---

```markdown
# Inventario de herramientas heredadas: [conjunto o área]

**Fecha de corte:** [AAAA-MM-DD]   **Estado:** [borrador para revisión del dueño; sin work item ni código]
**Alcance:** [qué herramientas entran y cuáles quedan fuera]
```

## 1. Hechos clave antes de leer
<!-- 5-8 puntos que cambian cómo se lee el resto: cuántas herramientas hay, cuáles escriben datos, cuáles las usa solo un rol, cuáles tienen efectos fuera del sistema (correos, archivos, otros servicios). -->

## 2. Tabla de inventario

| # | Herramienta | Pantalla o entrada | Quién la usa | ¿Escribe datos? | Efectos externos | Riesgo | Ficha |
|---|---|---|---|---|---|---|---|
| 1 | [nombre] | [ruta o menú] | [rol] | [sí / no] | [correo, archivo, servicio] | [alto / medio / bajo] | [§3.1] |

## 3. Fichas por herramienta
Una ficha por fila del inventario, con esta forma:

### 3.N [Nombre de la herramienta]
- **Qué hace:** [una frase en lenguaje de negocio].
- **Pantalla:** [campos, botones, validaciones visibles].
- **API:** [endpoints, método, parámetros, respuestas; archivo y línea de cada uno].
- **Datos:** [tablas o colecciones que lee y escribe; columnas relevantes].
- **Efectos secundarios:** [lo que ocurre fuera de la pantalla: correos, archivos, tareas programadas, llamadas a otros servicios].
- **Reglas y trampas:** [reglas de negocio ocultas, valores centinela, orden obligatorio de pasos, comportamientos que parecen errores y no lo son].
- **Cómo reconstruirla:** [orden de construcción, dependencias, qué se puede reutilizar y qué no].
- **Verificación:** [qué se leyó o probó; marca V / I / NV por afirmación].

## 4. Arquitectura recomendada
<!-- Cómo agrupar las herramientas en la aplicación destino: módulos, permisos, qué se comparte. Una recomendación por línea, con su razón. -->

## 5. Hallazgos
<!-- Defectos, riesgos de seguridad, duplicaciones y lógica muerta encontrados al leer. Cada uno con severidad y archivo:línea. -->

## 6. Prerrequisitos
<!-- Accesos, datos de prueba, decisiones del dueño y dependencias que deben existir antes de construir. -->

## 7. Orden de construcción
<!-- Secuencia sugerida con la justificación (riesgo, dependencia, valor). -->

## 8. No verificado y preguntas abiertas

| # | Pregunta | Contexto (lo que dice el código) | Quién responde | Estado |
|---|---|---|---|---|
| NV-1 | [pregunta] | [hallazgo que la origina] | [rol] | [abierta / cerrada (fecha) -> RN-xxx] |

---

## Reglas de llenado

1. **Lee primero, juzga después.** Una herramienta que parece inútil puede tener un efecto externo que alguien aún necesita; confirma con el responsable antes de proponer retirarla.
2. Documenta **qué hace hoy**, no qué debería hacer. Si difiere de lo esperado, anótalo como hallazgo.
3. No copies credenciales, tokens ni cadenas de conexión que encuentres en el código: indica **dónde** están y pide que las gestione el responsable.
4. Todo lo que aprendas de una regla de negocio se **confirma con el responsable antes de darla por buena** y se registra con fecha y quién la confirmó.
5. Errores típicos: omitir los efectos secundarios (la herramienta «solo muestra una pantalla» pero también envía un archivo); mezclar V con NV; describir la interfaz en lugar de los datos que mueve; no registrar quién la usa realmente.
6. Si una herramienta no se pudo probar, la ficha lo dice y la sección 8 recoge la pregunta; no se completa con suposiciones.
