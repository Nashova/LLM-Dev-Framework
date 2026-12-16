# Flujo: manuales de usuario

Proceso para crear, versionar y publicar manuales de usuario de una aplicación web, con capturas reproducibles y sin exponer datos reales. Los manuales son documentación de Nivel 1 (entregable): cambian poco y, cuando cambian, es una decisión consciente. Ver [two-tier-documentation.md](../00_philosophy/two-tier-documentation.md).

## Propósito

Producir manuales que una persona nueva pueda seguir sin ayuda, que digan solo lo verificado y que no filtren información privada. Y evitar el error real de dejar un manual desactualizado tras un cambio de interfaz.

## Cuándo aplica

- Un manual nuevo, o una versión nueva de uno existente (también lleva work item propio).
- Cualquier work item que cambie **login, layout o navegación**: revisa qué manual afecta. El pre-commit avisa cuando se toca esa zona sin tocar los manuales.
- Cuando cambia el comportamiento de un módulo: sube su versión y deja el manual al día.

## Precondiciones

- Work item propio.
- La audiencia descrita en **una frase** y la lista de tareas que debe poder hacer.
- El mapa de pantallas consultado en el catálogo **real** (secciones, módulos, rol mínimo) con una consulta de solo lectura, para no documentar lo que esa audiencia no ve.
- Una cuenta del rol correcto. Un superadministrador «engaña»: muestra menús que el rol no tiene.
- **El inicio de sesión lo hace siempre la persona.** El asistente no teclea, busca ni lee contraseñas ni mueve tokens de sesión. Si el ambiente de verificación comparte backend con producción, las credenciales son las mismas: avísalo antes de pedir el inicio de sesión y ofrece desplegar y verificar en producción como alternativa.

## Tipos de manual y alcance

| Tipo | Identificador | Alcance |
|---|---|---|
| General | `basico` | vacío = todos |
| Por sección | `sec-<seccion>` | lista de secciones |
| Por módulo | `mod-<modulo>` | lista de módulos, por código o nombre |
| Por rol | `rol-<rol>` | lista de roles |

Semántica del alcance: si trae varias claves se cumplen **todas**; dentro de una clave basta **una** coincidencia. El alcance por módulo usa el menú real de la persona (un módulo asignado pero por encima de su rol no cuenta). El superadministrador ve todos. El correo de alta incluye solo los que aplican a la persona recién creada. Un manual de sección o rol no repite al básico: remite a él.

Nombres en minúsculas, sin acentos ni espacios. HTML: `Manual_<Tema>_<App>.html`. PDF: `Manual_<Tema>_<App>_v<X.Y>.pdf`.

**Manual por módulo, en olas.** Tras el básico, se escribe un manual por módulo en olas priorizadas por uso y riesgo (primero los módulos que más personas usan o donde un error cuesta más). Cada ola cierra con su verificación visual, su entrada en el manifiesto y su aviso a las personas afectadas. Cuántas olas y de qué módulos lo decide el dueño del producto; no hay un criterio numérico fijo.

## Pasos

1. **Define** tipo, audiencia y alcance; abre el work item.
2. **Consigue la cuenta** del rol correcto con la sesión iniciada por la persona.
3. **Esquematiza** con la plantilla HTML.
4. **Captura** con el navegador del panel y un viewport emulado.
5. **Anota** las capturas con un script declarativo.
6. **Redacta** (HTML y CSS de impresión).
7. **Revisa** con el checklist: texto, figuras, privacidad.
8. **Genera el PDF** y comprueba la versión.
9. **Publica** dentro del backend con manifiesto.
10. **Despliega y verifica.**

### Estructura del manual

- Portada: nombre, subtítulo con el beneficio, URL, versión y mes.
- Contenido: a quién va, qué cubre y qué no, a qué otro manual remite.
- Secciones por **tarea**, no por pantalla: contexto en una línea, figura, pasos numerados que coinciden con los números de la figura, y un aviso solo si evita un error real.
- Tablas para mensajes, módulos y roles; avisos con moderación (máximo dos por página).
- Problemas frecuentes con los **mensajes exactos** de la aplicación.
- Historial de versiones. Longitud orientativa: el básico unas 16 páginas, los demás de 8 a 12.

### Capturas: solo del panel y sin datos reales

Regla de privacidad que no se negocia:

- **Nunca captures la pantalla completa del sistema.** Un intento con una API de captura de pantalla mostró chats y correos de la persona; se borró al instante. Solo el navegador del panel, acotado. Si ocurre, borra y avisa.
- **Sí:** pantallas sin datos de personas ni clientes (login, recuperación de contraseña, menú, ruta de navegación, módulos vacíos o de configuración).
- **No:** módulos con nombres, correos, montos o documentos reales. Si el manual los necesita, usa datos de prueba o **difumina** el dato con un rectángulo sólido en el script de anotación, y revisa antes de publicar.
- Nunca muestres credenciales, tokens ni la contraseña temporal. Revisa también el usuario y el nombre visibles en la barra superior.
- Todo documento que salga de la organización se revisa por datos de personas, clientes y cuentas.

Tamaños y trucos:

| Situación | Viewport |
|---|---|
| Antes del login | 1000 x 700 (marco 800 x 560) |
| Escritorio con menú ampliado | 1100 x 700 (debe ser al menos 1024 px, o el menú sale en íconos; marco 800 x 509) |
| Celular | preset móvil, 375 x 812 |

- Tamaño útil máximo cercano a 800 px de ancho; el zoom recorta, no magnifica; se amplía 2x al anotar.
- Toma **dos capturas seguidas** y usa la segunda: la primera llega a mitad de la animación de entrada.
- Si cambia el ancho del panel del navegador, se pierde el viewport emulado: vuelve a fijarlo y recarga.
- Los desplegables se capturan abiertos; Escape los cierra.
- El tema y el estado del menú viven en el almacenamiento local por usuario: déjalos como estaban (claro, ampliado) al terminar. Para el modo oscuro sin iniciar sesión, fija la clave de invitado, recarga y vuelve a claro.
- Guarda cada captura como archivo en una carpeta `capturas_originales/NN_descripcion`.

### Anotación con un plan declarativo

Un archivo `plan_anotaciones` por manual:

```python
PLAN = {
    "nombre_de_salida": [("caja", x0, y0, x1, y1), ("n", 1, cx, cy)],
}
```

Las coordenadas son del marco original (miradas en la captura o con el rectángulo del elemento por el factor de escala). El script amplía 2x, dibuja recuadros y números y deja el resultado en `img/`. **Revisa cada imagen**: los números no tapan texto y coinciden con los pasos. Numera desde 1 por figura, en el orden de explicación.

### Reglas de redacción verificables

- Español neutro (tú, «verifica», «aquí»), sin voseo ni coloquialismos. Los textos de la interfaz se citan **tal cual**, aunque tengan voseo.
- Frases cortas, verbos de acción, una instrucción por paso; botones y menús en negritas.
- **No inventes datos:** contactos, plazos y límites salen del código o de la configuración (la vigencia de una contraseña temporal viene de una variable). Si no hay contacto oficial, di «el administrador».
- **Verifica cada afirmación** contra la aplicación o el código antes de escribirla (por ejemplo, un avatar decorativo que no abre nada).
- Sin relleno.

### Versionado: el número va en cinco lugares

Nombre del PDF, portada, pie de página, `<meta name="version">` y tabla de historial. Mayor: reestructura o cambio grande de interfaz; menor: sección o procedimiento nuevo; parche: redacción. El PDF anterior se mueve a `versiones_anteriores/`. La herramienta de generación **valida** que portada, pie y meta digan la misma versión.

### Generación del PDF y revisión sin visor

Un script (`generar_pdf -Manual <id> -Version X.Y`) usa un navegador en modo headless con un directorio de perfil **temporal propio** (si ya hay una instancia abierta, absorbe el comando y no genera nada) y deja el PDF en el directorio de manuales del backend. Como el visor de PDF del panel no se maneja, revisa imprimiendo el HTML a una captura larga, cortándola en trozos y abriéndolos; el número de páginas sale de contar `/Type /Page` en el PDF. Un `.ps1` con tildes se guarda con BOM. Al editar HTML con saltos de línea de Windows, normaliza `\r\n` a `\n` antes de reemplazar y restaura al guardar.

### Publicación dentro del producto

Los PDF vigentes viven **dentro de la imagen del backend**, en `backend/app/manuals/` (el Dockerfile solo copia `app/`; un recurso fuera de ahí no llega al contenedor). El catálogo es un `manifest.json` con `id`, `titulo`, `descripcion`, `version`, `fecha`, `archivo`, `alcance` y `correo_alta`. Con `correo_alta: true`, el enlace de descarga va en el correo de alta de las personas a quienes aplica (en general solo el básico y quizá el de rol). Al subir versión: genera el PDF, cambia `version`, `fecha` y `archivo`, mueve el anterior a `versiones_anteriores/` y no dejes dos PDF del mismo manual. Una prueba automática comprueba que cada `archivo` del manifiesto existe y que no hay PDF huérfanos. Los PDF **no son públicos**: se sirven con sesión o con enlace firmado de vigencia limitada.

### Centro de ayuda

El ícono de ayuda de la barra superior abre un panel anclado y no modal que lista los manuales que la persona puede descargar según su rol y secciones (el alcance lo filtra el servidor). Con estados de carga, vacío y error con «Reintentar», y avisos de descarga en una región `aria-live`. Un manual sin entrada en el manifiesto no aparece.

## Verificación

- Cada afirmación comprobada contra la aplicación.
- Las capturas son del rol correcto y no muestran datos personales ni credenciales.
- La versión coincide en los cinco lugares.
- La prueba del manifiesto pasa.
- Verificación visual: revisa el PDF completo, sin páginas casi vacías, en los tres viewports si aplica.

## Errores frecuentes

| Error | Remedio |
|---|---|
| Captura de pantalla completa | Solo el panel; borrar y avisar |
| Manual escrito con la cuenta de superadministrador | Cuenta del rol real |
| Contacto o plazo inventado | Tomarlo del código o decir «el administrador» |
| PDF fuera de `app/` | No llega a la imagen; moverlo |
| Dos PDF de un mismo manual | Archivar el anterior |
| Navegador abierto al generar el PDF | Perfil temporal propio |
| Manual desactualizado tras cambiar login, layout o navegación | Versión nueva en el mismo work item |

## Checklist

- [ ] Audiencia y tareas definidas.
- [ ] Cada afirmación verificada.
- [ ] Capturas del rol correcto, sin datos personales ni credenciales.
- [ ] Capturas anotadas, revisadas una por una, numeración coincidente.
- [ ] Figuras numeradas de corrido.
- [ ] Español neutro; mensajes de la aplicación citados tal cual.
- [ ] Versión coincidente en los cinco lugares.
- [ ] PDF revisado completo.
- [ ] Manifiesto actualizado y PDF anterior archivado.
- [ ] README y changelog actualizados.
- [ ] Tema claro y menú ampliado restaurados; servidores y archivos temporales detenidos.
- [ ] Versión nueva comunicada a las personas afectadas, con el resumen del historial.

## Relacionado

- [two-tier-documentation.md](../00_philosophy/two-tier-documentation.md), [encoding-and-text-hygiene.md](../03_architecture_patterns/encoding-and-text-hygiene.md), [ui-parity-testing.md](./ui-parity-testing.md).
- [new-module-playbook.md](./new-module-playbook.md): manuales como parte de la documentación del módulo.
- [release-communications.md](./release-communications.md).
