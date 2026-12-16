# Flujo: diagnosticar un incidente de producción sin tocar producción

Cómo responder «por qué pasó X» ante un caso reportado por un usuario o por soporte usando solo lectura:
reproducir en un ambiente de desarrollo, consultar producción con `SELECT` acotados, seguir la petición por
su identificador y entregar un documento donde cada afirmación declara su nivel de verificación. El
resultado es un diagnóstico, no un arreglo: toda corrección nace en un work item aparte.

## Propósito

Separar el diagnóstico (barato, reversible, de solo lectura) de la corrección (con riesgo, con trazabilidad).
Un diagnóstico bien hecho permite que otra persona o sesión repita las consultas, compruebe las
conclusiones y decida sin depender del chat donde se investigó.

## Cuándo aplica

- Un usuario reporta un mensaje de error, un dato incorrecto, una pantalla que no muestra lo esperado o una
  lentitud en producción.
- Hay que decidir si la causa está en el código, en los datos o en el ambiente antes de abrir un Bug.
- Una regresión aparece tras un release y hay que decidir si se hace un hotfix (ver variante A).

No aplica cuando la causa ya está identificada y solo falta corregirla (usa el flujo de cambio trazable).

## Precondiciones

- Permiso de lectura **acotado**: qué base o servicio, solo `SELECT`, para este problema. El permiso no se
  hereda a otra tarea ni a otra sesión. Si el entorno o un clasificador de seguridad lo deniega, no rodees
  el bloqueo: informa y pide el permiso (ver `../00_philosophy/authorization-and-autonomy.md`).
- Un canal auditado para consultar (un ejecutor de consultas de solo lectura de la propia plataforma, la
  API de logs, las bitácoras del proxy). Nada de conexiones directas con credenciales sueltas.
- Un ambiente de desarrollo donde reproducir, con el mismo código que corre en producción.
- El límite de acceso anotado desde el inicio: qué fuentes no puedes consultar (la base de un cliente, un
  log que solo conserva unas horas).

## Pasos

1. **Fija el síntoma textual.** Mensaje exacto, hora, quién lo vio y el identificador del caso. Pide solo
   lo mínimo que falte (captura, hora, usuario). Anota el límite de acceso.
2. **Verifica el código que corre en producción.** `git fetch` y compara contra la rama remota de
   producción, no contra tu checkout ni contra notas previas. Averigua qué commit está desplegado y qué
   trae una promoción pendiente.
3. **Mapea cada mensaje visible a su origen**: archivo:línea y capa que lo emite (navegador, aplicación,
   proxy). Una tabla «mensaje que ve el usuario → origen exacto» evita discutir sobre interpretaciones.
4. **Consulta producción solo en lectura.**
   - Un límite explícito en **cada** consulta: el ejecutor trunca en silencio en su valor por omisión
     (p. ej. 100 filas). Si haces una consulta de datos y otra de conteo, las dos llevan límite alto.
   - No metas `TOP`/`LIMIT` dentro del SQL si el ejecutor ya envuelve la consulta en su paginación: puede
     devolver cero filas sin error. Pasa el límite por el parámetro del ejecutor.
   - Valores por parámetros, nunca interpolados en el SQL.
   - No encadenes comandos que cortan archivos; avisa de líneas de log enormes.
   - Anota qué consulta, contra qué fuente y cuándo: el diagnóstico registra el método.
5. **Sigue la petición por su request id** a través de los logs de cada capa: tiempos, códigos y errores.
   **Conoce la retención de los logs** (puede ser de pocas horas) y captura la evidencia pronto. Si el
   proxy no registra el tiempo de respuesta, no puedes medir latencia desde ahí: dilo.
6. **Formula hipótesis numeradas**, cada una con la sonda que la confirmaría o descartaría y su nivel de
   verificación (tabla más abajo). Prueba, anota el resultado y mueve a «Descartado con evidencia» lo que
   no se sostenga.
7. **Reproduce en desarrollo** con una copia saneada de los datos y el código de producción (no el de tu
   rama de trabajo), usando el mismo tipo de evento que el usuario (un evento real del navegador, no uno
   sintético). Si el usuario dice que sigue fallando y tu arnés de pruebas dice que no, sospecha del
   arnés: reproduce en la aplicación completa con datos reales o lo más parecidos.
8. **Confirma con el cuerpo crudo de la respuesta de la API**, no con un valor mostrado en pantalla. Ese
   valor puede venir de otra propiedad o ser un valor por defecto calculado por la interfaz. Identifica qué
   propiedad lee la validación y cuál muestra la pantalla.
9. **Escribe el diagnóstico** con la plantilla
   [incident-diagnosis-template.md](../02_governance_templates/incident-diagnosis-template.md): respuesta
   corta, hechos verificados, cadena causal, qué no se pudo verificar, propuestas, cómo repetir.
10. **Propone, no ejecutes.**
    - Antes de proponer un `UPDATE` local, **traza la fuente de verdad**: qué ruta lee ese valor y si el
      sistema externo lo recalcula o lo ignora. Un arreglo en la base propia puede no hacer nada.
    - Si el valor lo decide el negocio (una unidad, un factor, una clasificación), no lo rellenes por
      inercia con un valor «para que pase»: pregunta y registra la regla.
    - Toda corrección manual de datos se documenta con los ids afectados y la fecha, se declara que **no
      deja auditoría**, se señala la vía alternativa con rastro y la ejecuta el dueño, no el asistente.
    - El `SELECT` de verificación y el análisis de alcance los haces tú; el `UPDATE` lo redactas con
      `WHERE` acotado y conteo previo, y lo ejecuta la persona autorizada.
11. **Después del arreglo**: una prueba que falla sin la corrección y pasa con ella, y verificación en
    producción de solo lectura ([post-release-validation.md](post-release-validation.md)).

## Tablas modelo

### Hipótesis con nivel de verificación

| # | Hipótesis | Sonda | Nivel | Resultado |
|---|-----------|-------|-------|-----------|
| 1 | La validación lee un valor nulo | Cuerpo crudo de la API del registro | verificado | Confirmada: el campo viene nulo |
| 2 | Hubo un corte de red a mitad de la petición | Logs del proxy por request id | inferido | Compatible; falta ver el lado cliente |
| 3 | El proceso en segundo plano murió | Estado de las corridas | sin confirmar | No hay acceso al host |

`verificado` = lo viste en código, dato o log. `inferido` = se deduce de lo verificado. `sin confirmar` =
hipótesis. La cadena causal puede mezclar niveles, pero cada paso declara el suyo y el resumen no presenta
una hipótesis como hecho.

### Descartado con evidencia

| Sospecha | Sonda que la probó | Resultado |
|----------|--------------------|-----------|
| El servidor es el cuello | Cronometrar la corrida y la descarga por separado | Descartada: la corrida es una fracción del total |
| Los modelos son lentos | Deserializar y validar el lote completo | Descartada: costo despreciable |

Nada se descarta por intuición ni por un valor de pantalla: se descarta con una medición que cualquiera
puede repetir. La hipótesis descartada también se escribe, para que otra sesión no la reinvestigue.

## Secciones obligatorias del documento

- **Qué NO se pudo verificar**, con lo que haría falta para verificarlo (acceso, hora del log, una captura).
- **Por qué no lo detectaron las pruebas** (si es una regresión): qué caso faltaba. Una prueba con dobles
  puede no ver diferencias reales de esquema; al menos una verificación contra la fuente real de solo
  lectura antes de dar algo por confirmado.
- **Cómo repetir la consulta**: SQL exacto, endpoints con filtros, advertencias de uso.
- **Cómo se verificó**: archivos leídos, consultas, reproducciones y una línea «Sin confirmar».

## Convención «Actualización <fecha>» y «corrige el hallazgo N»

Un diagnóstico publicado no se reescribe: se agrega una sección «Actualización <fecha>» con el estado de
cada propuesta (hecha, en revisión, pendiente) y las correcciones. Si un hallazgo previo era erróneo se
escribe «corrige el hallazgo 2d», qué se dijo, qué era en realidad y cómo se descubrió. Los errores propios
quedan visibles; el dato corregido se comprueba contra git o contra el sistema, no contra otra nota.

## Variantes

**A. Regresión urgente tras un release.** Versión corta que prioriza la decisión: reporte del usuario;
causa en una frase con el commit que la introdujo; evidencia con conteo de registros afectados; **por qué
no lo detectaron las pruebas**; corrección mínima que devuelve el comportamiento anterior; alternativa
operativa sin desplegar y por qué no funciona (p. ej. un `UPDATE` que el código ignora); work item y
despliegue; pendiente por decidir (el dato malo de origen sigue ahí). El hotfix se prueba con una prueba que
falla sin la corrección y el PR toca solo los archivos de la corrección. Si el modelo de ramas promueve en
bloque, antes de prometer un hotfix aislado calcula qué arrastra la promoción.

**B. Duplicados con causas múltiples.** No elijas una causa: enumera una tabla de causas posibles (cómo se
manifiesta, qué evidencia la confirma) y entrega consultas de solo lectura rotuladas A a E, cada una con
«cómo leer el resultado». Ordena las correcciones (primero la que protege datos) y escribe las preguntas
para quien opera y para quien reportó. Se cierra cuando regresan los resultados.

**C. Comparación contra el proceso legado.** Qué coincide; diferencias críticas con severidad; mapa de
acoplamiento (incluidos los lectores externos de los archivos generados); estado en el gestor de trabajo.

**D. Ante una queja de datos.** Consultas agregadas (conteo por clave natural, duplicados exactos, fechas
de carga) y contraste con la regla de negocio y el código que genera esos datos. Respuesta de una de dos
formas: causa en código (flujo normal) o causa en datos (reporte específico y propuesta, sin borrar). Las
eliminaciones las decide y ejecuta el dueño.

## Ejemplo real (ecosistema multi-repo)

Un usuario no veía su cliente en una herramienta multi-tenant. Los logs no mostraban nada. Con permiso de
lectura acotado se consultaron las tablas de usuarios y relaciones y apareció un usuario auto-creado vacío en
otro tenant, que era el que usaba el sistema. Se entregó una tabla «registro real vs registro usado» y la
causa mecánica; el arreglo (borrar o fusionar el duplicado) quedó como propuesta para el dueño. En otro
caso se descartó la hipótesis correcta («el factor es nulo») porque una celda mostraba «1.0»: era un valor
por defecto de la interfaz mientras la API enviaba nulo. El cuerpo crudo de la respuesta lo corrigió.

## Verificación

- Cada hecho de código tiene archivo:línea; cada consulta tiene su texto y fuente.
- Otra persona puede repetir los pasos 4 y 5 con la sección «Cómo repetir».
- La respuesta corta es contrastable con los hechos verificados.
- Las propuestas apuntan a un work item o dicen «sin work item todavía».

## Errores frecuentes

- Presentar una inferencia como hecho en el resumen.
- Olvidar el límite explícito y sacar conclusiones de las primeras 100 filas.
- Una consulta de verificación que corre el código desplegado y no tus ediciones locales, o que depende de
  un proceso hijo que reimporta el módulo principal: **verifica el verificador** antes de culpar al sistema.
- Descartar una hipótesis por un valor de pantalla.
- Proponer un `UPDATE` local sin trazar la fuente de verdad.
- Reescribir en silencio un hallazgo erróneo en vez de «corrige el hallazgo N».
- Dejar los hallazgos en el chat: cada uno recibe un work item o una línea de «pendientes sin work item».

## Checklist

- [ ] Síntoma textual y límite de acceso anotados.
- [ ] Código de producción verificado contra la rama remota.
- [ ] Todas las consultas de solo lectura, con límite explícito y parámetros.
- [ ] Petición seguida por request id; retención de logs conocida.
- [ ] Hipótesis con nivel de verificación y tabla «Descartado con evidencia».
- [ ] Confirmación con el cuerpo crudo de la API.
- [ ] Secciones «Qué NO se pudo verificar» y «Por qué no lo detectaron las pruebas».
- [ ] Correcciones propuestas, no ejecutadas; correcciones manuales con ids y sin auditoría declarada.

## Relacionado

- [incident-diagnosis-template.md](../02_governance_templates/incident-diagnosis-template.md)
- [post-release-validation.md](post-release-validation.md)
- [performance-investigation.md](performance-investigation.md)
- [test-data-and-environments.md](test-data-and-environments.md)
- `../03_architecture_patterns/data-and-query-pitfalls.md`
- `../00_philosophy/honest-reporting-and-verification.md`
- `../../skills/production-readonly-diagnosis/SKILL.md`
- `../../skills/verify-before-claiming/SKILL.md`
