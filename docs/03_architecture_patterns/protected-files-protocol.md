# Patrón: archivos protegidos y protocolo de excepción autorizada

Aplica a cualquier proyecto con varias sesiones de LLM o varias personas agregando módulos sobre una base compartida. Define qué archivos fundacionales solo admiten líneas nuevas, cómo se declaran y cómo se toca uno cuando de verdad hace falta.

## El problema

Un módulo nuevo necesita registrarse (una ruta, un import, una entrada en un registro). Un LLM con prisa resuelve un problema ajeno «de paso» en el mismo archivo: reordena imports, renombra un parámetro, elimina un registro que le parece sobrante. Cada uno de esos cambios es razonable aislado y puede romper un módulo en producción que nadie está mirando. El costo es asimétrico: añadir una línea casi nunca rompe nada; modificar o quitar una existente rompe a quien dependía de ella.

## La regla: solo agregar líneas, nunca modificar las existentes

Los archivos protegidos admiten únicamente adiciones: un import, una inclusión de router, una entrada en el registro de módulos, una variable nueva en la hoja de estilos. Nunca se eliminan, reordenan ni reescriben las líneas existentes.

**Criterio para clasificar un archivo como protegido:** ¿un cambio de paso en este archivo, hecho para resolver otro problema, podría romper algo que no estoy mirando?

## Cómo se declaran en `architecture.md`

El documento de arquitectura (ver [architecture-template.md](../02_governance_templates/architecture-template.md)) lleva una tabla por categoría con tres columnas: archivo, por qué es protegido y regla para módulos nuevos.

| Categoría | Ejemplos de archivo | Regla para módulos nuevos |
|---|---|---|
| Infraestructura | compose, configuración del proxy, Dockerfiles, script de entrada del contenedor, script de respaldo | No tocar sin un baseline previo; reconstrucción completa tras cualquier cambio |
| Núcleo del backend | punto de entrada, dependencias y guards, configuración, seguridad, sesión de BD, base de modelos | Solo agregar la línea de registro |
| Servicios compartidos | autenticación, conexiones externas, vault de credenciales, catálogos, RBAC, usuarios, logs | Consumir, nunca modificar; si falta algo, crear un servicio nuevo y documentarlo |
| Núcleo del frontend | punto de entrada, componente raíz, rutas, hoja de estilos global, cliente HTTP, contextos, registro de módulos | Registro: una línea. Estilos: solo variables nuevas |
| Dependencias | archivo de requisitos del backend, manifiesto del frontend | Solo agregar líneas |

## Versiones ancladas y «solo agregar líneas a requirements»

Algunas versiones están fijadas por una razón que no se ve en el código. En un caso real una librería SSH quedó fija en una versión antigua porque las mayores rompen el soporte de un tipo de clave que usa el wrapper de túneles; un ORM quedó en una versión donde `engine.connect()` no confirma transacciones solas, así que las escrituras usan `engine.begin()`; el cliente de volcado de la base se fijó a la versión mayor del servidor.

- En el archivo de requisitos solo se agregan líneas. Cambiar una versión ya anclada exige regresión completa.
- El motivo de cada pin se documenta junto al pin (sección «Notas de protección»), con el síntoma que produce soltarlo. Un pin sin motivo documentado es el primero que alguien «actualiza».

## Protocolo de excepción autorizada

A veces un bug real obliga a modificar un archivo protegido. El caso real acumuló una docena de excepciones; el patrón se repitió siempre igual:

1. **Autorización explícita del dueño del producto, antes de tocar el archivo.** Un permiso para otro archivo o para otra tarea no se hereda.
2. **Preferir la adición pura.** Un parámetro opcional nuevo con un valor por omisión que preserva el comportamiento de todos los llamadores existentes (por ejemplo `params=None`, `query_timeout=None`, `save_history=True`); una función nueva en vez de modificar una existente; o un cambio mecánico (leer una propiedad calculada en vez de la columna cruda).
3. **Caracterización primero.** Si el archivo no tenía pruebas, escribe pruebas de caracterización de su comportamiento actual antes del cambio, y un test por cada parámetro nuevo.
4. **Anotar la excepción en `architecture.md`:** fecha, qué cambió, el bug real que la motivó, quién es el único llamador que usa el nuevo parámetro, qué pruebas la cubren y quién la autorizó.
5. **Clasificar el riesgo:** adición pura (bajo); cambio mecánico de nombres (medio); reemplazo sustancial (alto). Un reemplazo alto, como reescribir el modelo de permisos, exige pruebas reescritas y verificar la migración de datos contra una copia de datos reales.
6. **Aclarar siempre que la protección sigue vigente:** fue una autorización puntual, no un cambio de política.

## Qué NO es una excepción

- Un permiso general («puedes tocar lo que haga falta») no es una excepción: cada archivo y cada cambio se autoriza por separado.
- Formatear, reordenar imports o «limpiar» un archivo protegido no cuenta como adición, aunque el comportamiento no cambie; ese diff oculta los cambios reales y complica la revisión.
- Una excepción no crea un precedente. La siguiente sesión que necesite tocar el mismo archivo vuelve a pedir autorización y a documentar.

## Señales de que un archivo debería ser protegido

- Lo importan más de tres módulos distintos.
- Un error en él tumba el arranque de toda la aplicación.
- Un cambio previo suyo ya rompió algo ajeno a la tarea en curso.

Cuando aparezcan esas señales, agrégalo a la tabla de `architecture.md` en el mismo commit que lo descubre.

## Checklist antes de modificar un archivo protegido

- [ ] ¿Es de verdad necesario modificarlo, o basta una línea de registro?
- [ ] ¿Hay autorización explícita del dueño para este archivo y este cambio?
- [ ] ¿El cambio es una adición con valor por omisión compatible?
- [ ] ¿Hay pruebas de caracterización previas y una prueba por cada rama nueva?
- [ ] ¿Se corrió la suite completa, no solo el archivo tocado?
- [ ] Si es infraestructura: ¿existe un baseline reciente (ver [tolerant-migrations.md](tolerant-migrations.md) para la parte de datos) y se planeó la reconstrucción completa?
- [ ] ¿Quedó registrada la excepción en la documentación de arquitectura, en el mismo commit?

## Cómo se verifica

- El safety-check avisa si se tocan servicios, modelos o RBAC sin tocar ninguna documentación viva.
- La revisión del diff compara los archivos cambiados contra la lista de protegidos; un diff con líneas eliminadas en un protegido necesita la nota de excepción.
- Un pre-commit puede rechazar líneas eliminadas en una lista configurable de archivos.

## Ejemplo real (caso A)

El servicio compartido que ejecuta consultas contra bases externas era protegido. Un incidente de inyección SQL, un timeout de 30 s del driver y un procedimiento almacenado cuyo resultado se descartaba obligaron a tres excepciones: un parámetro `params`, un `query_timeout` y un `fetch_result`, todos opcionales con default que dejaba idénticos a los llamadores existentes. Cada una se autorizó, se cubrió con tests de caracterización escritos antes y se anotó con fecha y motivo. Ninguna cambió la política: el archivo siguió protegido.

Relacionado: [module-independence-and-3d-mapping.md](module-independence-and-3d-mapping.md), [rbac-extensions.md](rbac-extensions.md), [zero-routing-frontend.md](zero-routing-frontend.md).
