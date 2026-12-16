---
name: production-readonly-diagnosis
description: Diagnosticar un incidente de producción sin escribir nada en producción y dejar el método registrado. Úsala cuando el usuario diga "en producción falla X", "el usuario no ve su dato", "por qué dio ese error", "diagnostica este caso", "revisa los logs de producción", o cuando necesites datos reales para entender un defecto reportado. NO la uses para corregir el dato o el código (eso va por work item) ni para bugs que reproduces en local sin datos reales.
---

# Diagnosticar producción en solo lectura

Un diagnóstico responde "por qué pasó esto" y termina en un documento, no en un cambio. Producción solo se
lee, por una vía acotada y declarada. Cada corrección que salga del diagnóstico requiere su propio work
item.

## Paso 0: pide el permiso antes de leer

1. Escribe una línea: «Voy a leer X en producción para Y, con este filtro». Espera un sí.
2. El permiso cubre lo dicho (esa base, ese problema). No se hereda a otra tarea ni a otra sesión.
3. La vía es la auditada del proyecto (ejecutor de consultas de solo lectura, API de logs). Nunca una
   conexión directa con credenciales sueltas.
4. Si el entorno o el clasificador deniega el acceso, **no busques otra ruta al mismo dato**. Informa y
   pide permiso.
5. Los resultados se reportan agregados o enmascarados. No copies identificadores personales completos a
   un documento.

## Pasos del diagnóstico

1. **Fija el síntoma textual**: mensaje exacto, hora, quién y qué identificador del caso. Anota desde el
   principio qué no puedes consultar (una base de cliente inaccesible, un log que solo guarda unas horas).
2. **Verifica qué código corre en producción** con git contra el remoto (`git fetch`, `origin/<rama>`), no
   con memoria ni notas. Confirma el commit desplegado y qué trae la promoción pendiente.
3. **Mapea cada mensaje visible a su origen** (`archivo:línea`) y a la capa que lo emite: navegador,
   aplicación o proxy.
4. **Consulta solo con SELECT**, con límite explícito en cada consulta: los ejecutores suelen truncar en
   silencio (100 filas por omisión). Averigua la retención del log y captúralo pronto.
5. **Sigue la petición por su identificador** (request id) a través de los logs de cada capa. Si el proxy
   no registra tiempo de respuesta, no mides tiempos desde ahí.
6. **Formula hipótesis numeradas**, cada una con la sonda que la confirmaría o descartaría.
7. **Reproduce** en local o desarrollo con una copia saneada de los datos y con el código que corre en
   producción (no el de tu rama), usando el mismo tipo de evento (uno real del navegador, no uno sintético).
8. **Confirma con el cuerpo crudo de la respuesta** (JSON de la API o el dato de la base), no con un valor
   de pantalla: puede venir de otra propiedad o ser un valor por omisión del cliente.
9. **Escribe el documento** con la plantilla; la conclusión va primero.
10. **Propón, no ejecutes.** La corrección de datos en producción la ejecuta la persona autorizada; tú
    redactas la sentencia con `WHERE` acotado y un conteo previo.

## Hipótesis con nivel de verificación

| Nivel | Significa |
|---|---|
| verificado | lo viste en código, dato o log |
| inferido | se deduce de lo verificado |
| sin confirmar | hipótesis; dilo así en el resumen |

La cadena causal puede mezclar niveles, pero cada paso declara el suyo. El resumen no presenta una
hipótesis como hecho. Cuando se cierra una hipótesis, anótalo como actualización fechada.

## Tabla de descartes

`Sospecha | Sonda que la probó | Resultado`. Se descarta con una medición que cualquiera pueda repetir,
nunca por intuición ni por lo que muestra la pantalla. Una hipótesis descartada también va al documento:
evita que otra sesión la reinvestigue.

## Trampas que ya costaron tiempo

- **Descartar por un valor de pantalla.** Una celda mostraba un valor por omisión calculado en el cliente
  mientras la API enviaba nulo. La hipótesis descartada era la correcta.
- **Arreglar el dato local cuando la fuente de verdad es otra.** Antes de proponer un `UPDATE`, traza qué
  ruta lee el valor y cuál sistema manda. Si el valor lo decide el negocio, se pregunta.
- **Verificar el verificador.** Un límite silencioso, un script que ejecuta el código desplegado y no tus
  ediciones, o una UI con estado distinto producen diferencias falsas. Descarta el método antes que el
  sistema.
- **«Mi entorno no lo reproduce» no es evidencia de que no exista.** Un arnés con datos simulados puede no
  ser fiel a la página real.
- **Fallos de entorno contados como fallos de código**, y al revés. Compara contra la rama base.

## Registrar el método

El documento cita para cada hecho la consulta, la fuente y la fecha. Si una fuente fue inalcanzable, el
caso se declara «no cubierto» y no se omite. Añade una sección «Cómo repetir la consulta» y una línea
«Sin confirmar». Un documento publicado no se reescribe: se agrega «Actualización <fecha>», y si corriges
un hallazgo propio, dices cuál y por qué estaba mal.

## Checklist

- [ ] Permiso acotado pedido y recibido; la vía es de solo lectura.
- [ ] Código desplegado verificado contra el remoto.
- [ ] Cada mensaje visible mapeado a `archivo:línea`.
- [ ] Consultas con límite explícito y retención de logs conocida.
- [ ] Hipótesis con nivel de verificación y tabla de descartes.
- [ ] Evidencia final tomada del cuerpo crudo, no de la pantalla.
- [ ] Documento con límites, método y «cómo repetir»; propuestas sin ejecutar.

## Relacionado

- `docs/04_workflows/production-incident-diagnosis.md` — el flujo completo con ejemplos.
- `docs/02_governance_templates/incident-diagnosis-template.md` — plantilla del documento.
- `skills/verify-before-claiming/SKILL.md` y `skills/incident-capture/SKILL.md` — antes y después.
- `skills/authorization-boundaries/SKILL.md` — alcance de un permiso.
- `docs/03_architecture_patterns/sandbox-mode-safety.md`
