# Flujo: validación posterior al despliegue en producción (solo lectura)

Recorrido para comprobar, sin escribir nada en producción, que lo que se promovió es lo que corre, que el
servicio está sano y que el caso que motivó el cambio quedó resuelto. Termina con el registro del release en
la base de conocimiento.

## Propósito

Cerrar la brecha entre «el pipeline terminó en verde» y «el cambio funciona para el usuario». Un despliegue
puede completarse con una imagen vieja, un bundle que no incluye el cambio o un error que solo aparece con
tráfico real. Cada paso es una comprobación observable, no una inferencia.

## Cuándo aplica

- Después de cada promoción a producción, incluidos los hotfixes.
- Después de un despliegue a un ambiente único (staging que es a la vez el servidor real) antes de fusionar
  el PR: el orden es desplegar desde la rama, verificar con éxito y solo entonces fusionar.

## Precondiciones

- El PR de promoción está completado y conoces el commit de merge (verifica el estado real del PR; un 200
  de la plataforma al pedir el completado no es una fusión).
- Un canal de solo lectura al servicio: endpoints públicos, logs, un ejecutor de código de lectura dentro
  del contenedor, consultas `SELECT` por la vía auditada.
- La lista de casos reales que reportó el usuario (identificadores) y, si hay migraciones, su revisión.

## Pasos

1. **Identifica qué se promovió.** Commit de merge, rama de producción, lista de commits del diff y
   migraciones nuevas. Si el modelo de ramas promueve en bloque, el release trae todo lo pendiente: lee el
   diff real, no los títulos de los PR.
2. **Confirma que el despliegue terminó bien.** Estado del build y de la etapa de despliegue a producción,
   consultados por la API del gestor de pipelines. Si usas una herramienta de verificación propia, pruébala
   antes con un caso que **debe fallar** (prueba negativa) para saber que sabe fallar.
3. **Verifica la versión desplegada contra la rama.** La etiqueta de la imagen que corre en el contenedor
   debe coincidir con el build, y el commit o el hash del bundle con los de la rama de producción.
4. **Comprueba que el código nuevo está dentro del contenedor.** Busca un nombre de método, archivo o
   constante que solo exista en el cambio. Ejecuta código de lectura dentro del contenedor, no en tu
   equipo: así ves lo desplegado y no tus ediciones locales.
5. **Busca cadenas en el bundle del frontend**, sin abrir un navegador: descarga el HTML desplegado,
   resuelve el nombre del bundle con hash y confirma que cada cadena aparece.
   - **Usa cadenas ASCII** (un atributo `data-*`, una clave de `localStorage`, un nombre de endpoint). El
     minificador **escapa los acentos**: buscar un texto con tilde da «falta» aunque esté desplegado.
   - **Trampa de rutas en shells tipo Git Bash**: una ruta que empieza con `/` se convierte en una ruta del
     sistema de archivos (`C:/Program Files/Git/...`). Ejecuta la verificación desde PowerShell o antepón
     `MSYS_NO_PATHCONV=1`.
   - En modo no interactivo, silencia la barra de progreso de las peticiones web.
6. **Consulta el endpoint de salud** con reintentos y retroceso, no con una lectura única: el chequeo puede
   correr segundos antes de que el contenedor termine de arrancar. Usa un endpoint que no dependa de un
   router de la aplicación.
7. **Revisa los logs desde el despliegue.** Cuenta las respuestas por código de estado y comprueba que no
   hay 5xx ni errores de aplicación nuevos. Conoce la retención de los logs y captúralos pronto. Si el
   cambio debía eliminar un comportamiento (líneas de log antiguas a nivel INFO, un aviso), verifica que
   desapareció.
8. **Compara migraciones.** La revisión aplicada en la base debe ser la cabeza de las migraciones de la
   rama. Si el servicio está en bucle de reinicios, mira primero los logs del arranque (migración con
   revisión demasiado larga, archivos huérfanos, cabezas múltiples).
9. **Confirma con un caso real del usuario.** Con un `SELECT` acotado sobre el identificador reportado,
   comprueba que el dato ya es el esperado o que el comportamiento corregido se observa.
   - Si la confirmación del usuario **no se puede reproducir en los datos** (el dato está bien y él sigue
     viendo el problema), no lo des por resuelto ni por falso: reporta «no confirmado» y pide la hora y el
     error exacto para seguir el request id en los logs.
10. **Qué NO tocar.** No escribas datos, no ejecutes DDL, no imprimas secretos, no pases a la herramienta de
    verificación código que escriba (la lectura es una convención, no una barrera técnica), no toques
    contenedores o procesos ajenos en un host compartido. Si hace falta corregir datos, redacta la
    consulta y que la ejecute la persona autorizada, anotando que no deja auditoría.
11. **Registra el release en la base de conocimiento**: qué se desplegó, cómo se comprobó, qué sigue sin
    confirmar y quién lo confirmará. El work item pasa a Done solo cuando el cambio está en producción y
    verificado.

## Verificación

El informe de la validación contiene, para cada paso, el comando o la consulta y su resultado literal:

| Comprobación | Evidencia |
|--------------|-----------|
| Build y despliegue | Estado de la etapa de producción |
| Versión | Etiqueta de imagen = build; hash del bundle = rama |
| Código nuevo | Nombre buscado dentro del contenedor, encontrado |
| UI desplegada | Cadenas ASCII halladas en el bundle |
| Salud | Respuesta 200 tras reintentos |
| Logs | Conteo por código desde el despliegue, 0 de 5xx |
| Migraciones | Revisión aplicada = cabeza de la rama |
| Caso real | Resultado del `SELECT` o «no confirmado» con lo que falta |

## Ejemplo real (ecosistema multi-repo)

Tras una cadena de hotfix por una regresión de release se verificó producción sin escribir: PR completado y
commit de merge identificado; etapa de producción terminada; etiqueta de imagen igual al build; un nombre de
método nuevo presente dentro del contenedor; endpoint de salud respondiendo; conteo de códigos desde el
despliegue sin picos; y los dos casos del reporte, consultados con `SELECT`, con el valor ya correcto. El
dato malo de origen seguía en otro sistema y se dejó anotado como pendiente de decisión del dueño.

## Errores frecuentes

- Fusionar el PR antes de que la verificación dé éxito, o fusionar sin entender por qué falló.
- Declarar «problema de infraestructura» por un falso positivo del propio verificador (acentos escapados,
  chequeo de salud demasiado temprano): repite la comprobación con un método independiente.
- Buscar en el bundle textos con acentos o rutas convertidas por el shell.
- Verificar solo la salud y no que el código nuevo llegó.
- Marcar Done al fusionar a una rama intermedia en lugar de cuando está en producción.
- Dar por resuelto un caso del usuario que no pudiste reproducir en los datos.

## Checklist

- [ ] PR completado verificado por estado, no por el código HTTP.
- [ ] Etapa de producción terminada; versión desplegada = rama.
- [ ] Código nuevo presente en el contenedor; cadenas ASCII presentes en el bundle.
- [ ] Salud OK con reintentos; logs sin 5xx desde el despliegue (conteo por código).
- [ ] Migraciones aplicadas = cabeza de la rama.
- [ ] Caso real confirmado o reportado como «no confirmado» con hora y error pedidos.
- [ ] Nada escrito en producción; correcciones de datos entregadas como consulta.
- [ ] Release registrado en la base de conocimiento con pendientes y responsables.

## Relacionado

- [production-incident-diagnosis.md](production-incident-diagnosis.md)
- [release-promotion.md](release-promotion.md)
- [acceptance-testing-pre-production.md](acceptance-testing-pre-production.md)
- [knowledge-base-operations.md](knowledge-base-operations.md)
- `../03_architecture_patterns/deployment-hazards-catalog.md`
- `../03_architecture_patterns/windows-shell-pitfalls.md`
- `../00_philosophy/honest-reporting-and-verification.md`
- `../../skills/release-promotion/SKILL.md`
