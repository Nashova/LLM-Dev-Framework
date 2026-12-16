# Plantilla: Diagnóstico de incidente

> **Cuándo usarla:** cuando un usuario o soporte reporta un comportamiento incorrecto y hay que responder «por qué pasó» **antes** de tocar código o datos. Es un documento de solo lectura: no autoriza ningún cambio. **Quién la llena:** el agente o la persona que investiga. El registro posterior al arreglo vive en [postmortem-log-template.md](postmortem-log-template.md); el método de investigación, en [production-incident-diagnosis.md](../04_workflows/production-incident-diagnosis.md).

Nombre de archivo sugerido: `DIAG_<caso>_<AAAA-MM-DD>.md`.

---

## Esqueleto base

```markdown
# DIAG: [caso corto] ([AAAA-MM-DD])

> **Pedido por:** [rol] — **Síntoma exacto:** «[mensaje textual, hora, identificador del caso]»
> **Alcance:** solo lectura. No se modificó código ni datos.
> **Relacionado:** [documentos, work items, PR]
> **Límite de acceso:** [qué NO se pudo consultar y por qué: base de otro cliente sin acceso,
> log con retención de N horas, canal que trunca resultados, etc.]

## 1. Respuesta corta
<!-- 3 a 6 líneas con la conclusión ANTES de toda la evidencia. Una hipótesis
     nunca se presenta aquí como hecho: indica su nivel. -->
| Causa | Evidencia | Nivel |
|---|---|---|
| [causa 1] | [dato/consulta/archivo:línea] | verificado / inferido / sin confirmar |

## 2. Hechos verificados
| # | Hecho | Dónde / fuente | Hora u origen | Nivel |
|---|---|---|---|---|
| 1 | [qué] | [archivo:línea, tabla, log] | [cuándo] | verificado / inferido |

**Mensaje que ve el usuario -> origen exacto**
| Mensaje visible | Capa que lo emite (navegador, aplicación, proxy) | archivo:línea |
|---|---|---|

## 3. Línea de tiempo y alcance
- Línea de tiempo: [hora] [evento] ... (zona horaria declarada).
- Alcance: [cuántos registros, usuarios o casos afectados; cómo se contó].

## 4. Hipótesis
| # | Hipótesis | Sonda que la confirma o descarta | Resultado | Nivel |
|---|---|---|---|---|

## 5. Cadena causal
1. [Acción del usuario] (verificado)
2. [Paso intermedio] (inferido de 2.3)
3. [Síntoma] (sin confirmar: falta [qué])

## 6. Descartado con evidencia
| Sospecha | Sonda que la probó (comando, consulta o medición repetible) | Resultado |
|---|---|---|

## 7. Causa raíz
[Mecanismo causal en 2-4 frases. Incluye por qué el sistema lo permitió, no solo qué falló.]

## 8. Qué NO se pudo verificar
| Pendiente | Qué haría falta para verificarlo | Quién puede hacerlo |
|---|---|---|

## 9. Por qué no lo detectaron las pruebas
[Caso que no estaba cubierto, dobles que ocultan diferencias reales, caché desactivada en pruebas...]

## 10. Corrección propuesta
> Cada propuesta requiere su propio work item. Este documento no autoriza el cambio.

| Opción | Efecto | Riesgo | Quién la ejecuta | Work item |
|---|---|---|---|---|
| A | | | | [ID real o «sin work item todavía»] |

## 11. Método y fuente de cada consulta (cómo repetirla)
| # | Fuente (ambiente, rol de solo lectura) | Consulta o endpoint exacto | Fecha | Advertencias |
|---|---|---|---|---|
<!-- Límite de filas explícito en cada consulta, retención del log, líneas de log enormes,
     formato del proxy (si no registra tiempo de respuesta, no se mide desde ahí). -->

## 12. Cómo se verificó
- Código leído: [archivos y rama/commit desplegado].
- Consultas y reproducciones: [lista].
- **Sin confirmar:** [lo que sigue siendo hipótesis].

## Actualización [AAAA-MM-DD]
- Estado de cada propuesta: hecha / en PR / pendiente.
- **Corrige el hallazgo [N]:** [qué se dijo, qué era en realidad, cómo se descubrió].
```

---

## Variante 1: regresión urgente tras un release

**Cuándo:** un release reciente rompió un flujo y hay que decidir un hotfix. Prioriza la decisión sobre la exhaustividad.

```markdown
# DIAG-HOTFIX: [flujo roto] tras [release] ([AAAA-MM-DD])

1. **Reporte** — texto del cliente y síntoma.
2. **Causa** — una frase, con el commit que la introdujo.
3. **Evidencia** — consulta de solo lectura y cuántos registros están afectados.
4. **Por qué no lo detectaron las pruebas** — qué caso faltaba.
5. **Corrección propuesta** — mínima; criterio: «devuelve el comportamiento anterior al release».
6. **Alternativa operativa sin desplegar** y por qué NO funciona
   (p. ej. un `UPDATE` de datos que el código ignora porque la fuente de verdad es otro sistema).
7. **Bug y despliegue** — work item, flujo de hotfix, verificación posterior
   (ver [release-promotion.md](../04_workflows/release-promotion.md) y [post-release-validation.md](../04_workflows/post-release-validation.md)).
8. **Pendiente por decidir** — el dato malo de origen sigue ahí; quién lo corrige.
```
Reglas propias: el hotfix se prueba con una prueba que **falla sin la corrección y pasa con ella**; el PR toca solo los archivos de la corrección; si el flujo promueve en bloque, abre un PR por rama de entorno con el mismo y único commit.

## Variante 2: duplicados con causas múltiples y consultas A-E

**Cuándo:** un síntoma (p. ej. filas duplicadas) tiene varias causas posibles y quien investiga no tiene acceso a los datos. El documento no elige una causa: las enumera y entrega consultas para que otra persona las ejecute.

````markdown
## Síntoma
## Causas posibles
| Causa | Cómo se manifiesta | Qué evidencia la confirma |
|---|---|---|
## Consultas de solo lectura
### Consulta A — [qué mide]
```sql
-- límite explícito; sin escritura
```
**Cómo leer el resultado:** si [resultado X] se confirma la causa [1]; si [Y] se descarta.
### Consulta B ... E (mismo formato)
## Correcciones propuestas (ordenadas: primero la que protege datos)
## Preguntas para el operador y para el cliente (lo que solo ellos saben)
## Qué falta para cerrar
````
Se cierra cuando quien tiene acceso devuelve los resultados y cada causa queda confirmada o descartada.

## Variante 3: comparación contra el proceso legado

**Cuándo:** un sistema nuevo reemplaza a una hoja de cálculo, script o macro y los resultados no coinciden.

```markdown
## Qué coincide
## Diferencias críticas
| # | Diferencia | Severidad | Evidencia |
|---|---|---|---|
## Mapa de acoplamiento (qué depende de qué, incluidos lectores externos de los archivos generados)
## Estado en el gestor de trabajo
## Estado de la solución y de la entrega
```

---

## Reglas de llenado

- **Nada se descarta por intuición ni por un valor mostrado en pantalla.** Descarta con la respuesta cruda del servicio o el dato de la base, e identifica qué propiedad lee la validación frente a la que muestra la interfaz.
- Una hipótesis descartada **también** se documenta: evita que otra sesión la reinvestigue.
- Todo hecho de código lleva `archivo:línea`; todo hecho de datos, la consulta.
- Un documento publicado no se reescribe: se añade «Actualización» fechada. Un hallazgo propio erróneo se corrige con nombre («corrige el hallazgo N»), sin borrarlo.
- Antes de proponer un arreglo de datos, traza qué ruta lee el valor y cuál es la fuente de verdad; indica si el arreglo deja rastro de auditoría.
- No inventes IDs de work item: usa «sin work item todavía».
- Los secretos se citan por ubicación, nunca por valor.

## Relacionado
[production-incident-diagnosis.md](../04_workflows/production-incident-diagnosis.md) · [performance-investigation.md](../04_workflows/performance-investigation.md) · [honest-reporting-and-verification.md](../00_philosophy/honest-reporting-and-verification.md) · [postmortem-log-template.md](postmortem-log-template.md)
