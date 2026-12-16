# Patrón: tareas programadas que escriben en recursos de clientes o de terceros

Aplica a cualquier tarea recurrente (cron, planificador de la aplicación, tarea del sistema) cuyo efecto no es solo leer: mover archivos, escribir en una carpeta compartida, modificar una base, enviar correos. Un error en una tarea programada se repite sin que nadie lo mire. La disciplina general de automatización recurrente está en `../04_workflows/recurring-automation.md`; el modo de simulación como mecanismo, en `sandbox-mode-safety.md`.

## Regla general: nacen inactivas, simulan primero, la primera corrida la hace el dueño

1. **Fase 1 = informe.** La primera versión de la herramienta solo dice qué haría (un reporte de lo que movería o escribiría), sin ejecutar.
2. **Prueba con archivos ficticios** en un entorno equivalente. Esa prueba reveló un error real: un contenedor sin privilegios no podía crear carpetas en un recurso montado con otro uid.
3. **La tarea se siembra inactiva.** La corrida real inicial la hace el responsable del producto («Ejecutar ahora» una vez), revisa el historial y solo entonces activa el horario.
4. **El interruptor de ejecución real está apagado de fábrica** y lo enciende el responsable desde la interfaz.
5. **Límite máximo por corrida** y registro de cada movimiento en una tabla, para poder deshacer a mano. Empieza con un tope bajo (alrededor de 50), revisa la pestaña de movimientos y la carpeta antes de subirlo o de dejar la corrida nocturna sola.
6. **No amplíes el alcance «para que funcione».** No agregues patrones de nombres, no quites la antigüedad mínima de un archivo, no permitas sobrescritura: el consumidor aguas abajo toma cualquier archivo de la carpeta como entrada de trabajo.
7. La ejecución manual desde la herramienta reutiliza el mismo camino de escritura que la programada y no puede ampliarse a borrado ni sobrescritura.

Un permiso de ejecución permanente del responsable se escribe con fecha, alcance y límite; ninguna sesión lo amplía por inercia (`../00_philosophy/authorization-and-autonomy.md`).

## Incidente: una tarea de mantenimiento de base apuntó a un servidor con datos reales

- **Qué pasó:** una tarea de mantenimiento del framework se enganchó a un comando de preparación de pruebas y ejecutó `DROP DATABASE` contra bases de clientes reales. Los ambientes de desarrollo y staging apuntaban sus conexiones externas al mismo servidor real, y la documentación decía por error que era local, por lo que nadie lo revisó.
- **Regla:** una tarea de mantenimiento de base de datos **nunca** apunta a un servidor compartido con datos reales.
- **Qué se hizo:** se borró la tarea y sus fixtures y se reemplazó por una **verificación de solo lectura**. El servidor compartido de pruebas tiene reglas explícitas (qué se puede escribir desde desarrollo, qué réplicas no se borran desde la aplicación, producción solo lectura). Los comandos destructivos de esquema (`drop`, `reset`, `setup`, `seed`) quedaron prohibidos mientras el ambiente de pruebas apunte a un servidor compartido.
- **Lección de documentación:** tras un incidente se corrige el documento que mentía, no solo el código. Y la afirmación «este servidor es de pruebas» se confirma con el responsable y se registra con fecha; el nombre del host no la establece.

## Nombres inocuos que destruyen

Una tarea llamada «prepare», «cleanup» o «reset» no dice qué destruye. Antes de enganchar código a un comando de otro ecosistema (un hook de preparación de pruebas, un `postinstall`), lee qué ejecuta y contra qué recursos. Regla práctica: si una tarea escribe fuera del repositorio, su nombre incluye el recurso y el verbo («mover archivos a carpetas de cliente»), y ninguna tarea de mantenimiento puede tener credenciales de escritura de un servidor real si su propósito es de pruebas.

## Carpeta compartida de lectura y escritura

Patrón de una herramienta que mueve archivos en un share de clientes, sin ampliar los permisos de la aplicación:

- **La aplicación monta el share en solo lectura** y no se cambia a escritura. La escritura va por SSH hacia un **contenedor auxiliar efímero** que monta solo la carpeta de esa tarea.
- **El helper corre con `--pull never`** y una imagen que ya existe (host compartido: no se descargan imágenes ni se tocan contenedores ajenos; `shared-host-operations.md`).
- **`--cap-drop ALL` implica que no puede saltarse permisos.** Con un CIFS montado con un uid, gid y modo de directorio fijos, un contenedor `--user 0` **no** puede crear carpetas aunque una comprobación de escritura diga OK. Debe correr con `--user <uid>:<gid>` del dueño del montaje; si cambia el uid del `fstab`, cambia ese campo de la tarea. La comprobación de escritura previa usa el mismo usuario que la escritura real.
- **Montaje del host:** con `x-systemd.automount` el CIFS se monta en el primer acceso, y `rslave` en el bind mount hace visible dentro del contenedor un montaje que aparece después de arrancarlo (el `/` del host es `shared`). Sin `rslave`, tras un reinicio el contenedor vería una carpeta vacía hasta reiniciarlo.
- **Montaje ausente al arrancar:** Docker crea una carpeta **vacía** y la herramienta dice «carpeta no disponible»: no es un bug del código.
- **Mover = renombrar dentro del mismo recurso**, nunca copiar y borrar (una macro original perdía el archivo si la copia fallaba) y nunca sobrescribir.
- **Nombres:** usa nombres completos de host (el corto no resuelve) y entrecomilla rutas con `&`. Carpetas con espacio final se emparejan sin distinguir mayúsculas ni espacios sobrantes.
- **Permiso denegado:** revisa el ACL del montaje en el host, no el código.
- **Credenciales de montaje:** guárdalas solo después de validar que el montaje funciona.

## Ejecución con límites y registro

- Cada corrida registra qué hizo, con qué usuario y cuántos elementos; un historial consultable permite deshacer a mano.
- Una tarea larga (horas) corre como trabajo en segundo plano con latido y cierre de corridas huérfanas (`background-jobs-heartbeat.md`); si no, queda «en curso» para siempre cuando el proceso muere.
- Una tarea diaria nueva se siembra inactiva y la activa el responsable; la primera corrida de una tarea nueva la hace él.
- Una carga repetible de datos es idempotente (actualiza por clave natural) y se audita: conteos por origen y destino, sumas por grupo, muestra manual.

## Corridas huérfanas

Un trabajo largo cuyo proceso muere (memoria, reinicio del contenedor) deja su registro «en curso» para siempre si nada lo marca como fallido. En un caso, el cierre de corridas obsoletas solo se ejecutaba si alguien repetía la petición, el plazo era de horas y un trabajo reencolado se ignoraba por figurar ya «en curso». Regla: el cierre de huérfanas depende de un latido y corre por sí solo (`background-jobs-heartbeat.md`).

## Qué revisa el responsable en la primera corrida

1. El informe de simulación: qué habría movido o escrito, y que nada quedó fuera del patrón esperado.
2. Que ninguna ruta de destino apunte a un cliente distinto del esperado.
3. El historial tras «Ejecutar ahora» una vez: elementos tocados contra el tope.
4. Que el usuario con el que corre sea el previsto (no root).
5. Solo entonces, el horario.

## Diseño mínimo de una tarea con efectos

| Elemento | Valor esperado |
|---|---|
| Estado inicial | Inactiva |
| Modo inicial | Simulación |
| Tope por corrida | Bajo, ajustable por el responsable |
| Montaje del recurso | Solo lectura en la app; el helper monta solo lo necesario |
| Registro | Una fila por elemento tocado, con origen y destino |
| Interruptor de ejecución real | Apagado de fábrica |
| Quién lo activa | El responsable, desde la interfaz |

## Ejemplo real (caso B)

Un framework MVC con una tarea de mantenimiento enganchada al comando de preparación de pruebas ejecutó `DROP DATABASE` contra servidores con bases de clientes, porque dos ambientes apuntaban al mismo servidor compartido y la documentación lo describía como local. La tarea se reemplazó por una verificación de solo lectura y se escribieron reglas del servidor compartido. En otro caso, una herramienta que movía archivos a carpetas de clientes se entregó solo en simulación, con la tarea inactiva y un tope por corrida.

## Checklist corto

- [ ] ¿La tarea nace inactiva y su primera ejecución real la hace el responsable?
- [ ] ¿Hay simulación, tope por corrida y registro para deshacer?
- [ ] ¿Verificaste a qué servidor apunta de verdad (no el que dice la documentación)?
- [ ] ¿Ninguna tarea de mantenimiento puede ejecutar comandos destructivos contra un servidor compartido?
- [ ] ¿El share se monta en solo lectura en la app y el helper usa el uid del dueño del montaje?
