# Patrón: doble envío y bloqueo de operaciones concurrentes

Aplica a cualquier operación que escribe en disco o en BD y que el usuario puede lanzar dos veces (doble clic, reintento tras un timeout, dos pestañas). Define las capas de defensa: guard de doble envío en la interfaz, bloqueo por clave de negocio, borrado solo por el dueño, carga atómica y bloqueo optimista. Se apoya en [save-status-zero-verification.md](save-status-zero-verification.md), porque un estado 0 invita al reintento.

## El problema

Un doble clic en «Subir» generó dos cargas simultáneas hacia la misma carpeta de trabajo. Sin serialización y con una limpieza que ejecutaba un borrado recursivo sin comprobar de quién era la carpeta, una de las cargas **borró los archivos de la solicitud de otro usuario**. Cada pieza parecía correcta aislada: la subida funcionaba, la limpieza ante error también. Juntas, bajo concurrencia, destruyeron datos ajenos.

Las operaciones con efectos en disco o en varias tablas no son idempotentes por accidente; hay que diseñarlas para serlo o para serializarse.

## Capas de defensa

1. **Guard en la interfaz.** Un estado «enviando» deshabilita el botón y descarta clics mientras dure; se libera en `finally`, no solo en el caso de éxito. Es una comodidad, no una garantía: el servidor no debe depender de ella.
2. **Bloqueo por clave de negocio en el servidor.** Un advisory lock del motor (o una tabla de bloqueos con expiración) por la clave que identifica el recurso (cliente, solicitud, carpeta). La segunda petición espera o recibe 409 con un mensaje claro. El bloqueo se libera siempre, incluso ante excepción.
3. **Borrar solo lo propio.** Toda limpieza compensatoria (borrado de carpeta, archivos temporales) verifica que quien borra es el dueño: la carpeta se crea con un identificador de la corrida y la limpieza comprueba que coincide. Nunca borres por ruta calculada a partir de datos compartidos, ni ejecutes un borrado recursivo sin esa comprobación.
4. **Carga atómica con rollback.** Escribe en un área temporal y mueve al destino al terminar; si falla a mitad, el destino queda como estaba. En BD, una sola transacción que confirma al final.
5. **Bloqueo optimista para ediciones.** Cada registro lleva una versión o `updated_at`; el PUT la envía y el servidor rechaza con 409 si cambió. La interfaz muestra «alguien modificó este registro» y ofrece recargar, en vez de pisar el cambio ajeno.
6. **Idempotencia donde se pueda.** Una clave de idempotencia por operación permite reintentar sin duplicar.

## Cuándo aplicar cada capa

| Operación | Mínimo exigible |
|---|---|
| Edición de un registro compartido | bloqueo optimista + guard de UI |
| Alta que crea archivos o carpetas | clave de negocio + borrado por dueño |
| Carga masiva | clave de negocio + carga atómica |
| Tarea programada | bloqueo por nombre de tarea (que no se solapen) |

## Trampas

- Liberar el guard de la UI solo en el éxito: el botón queda muerto tras un error.
- Un advisory lock sin timeout: una corrida colgada bloquea a todos. Define expiración y registra quién lo tiene.
- Usar la fecha como identificador de dueño: dos corridas en el mismo segundo comparten la carpeta.
- Reintento automático tras un estado 0 sin verificar primero (ver [save-status-zero-verification.md](save-status-zero-verification.md)).
- Probar solo la ruta feliz: la prueba que importa lanza dos peticiones simultáneas y comprueba que no se pierde nada.

## Ejemplo real (caso A)

Tras el incidente de la carga duplicada se aplicaron las cinco capas en este orden: guard de doble envío en la interfaz, advisory lock por clave de solicitud, borrado condicionado a que la carpeta sea de la corrida actual, carga atómica con rollback y bloqueo optimista en la edición. Las pruebas se escribieron, pero no se ejecutaron en esa sesión porque Docker estaba apagado, y así se declaró en el reporte de cierre; se corrieron en cuanto el entorno estuvo disponible.

## Cómo diseñar la clave de bloqueo

- Debe identificar el recurso, no la petición: `cliente:solicitud`, no un UUID nuevo por solicitud.
- Debe ser estable entre procesos y reinicios: un advisory lock del motor lo es; un diccionario en memoria no, si hay más de un worker.
- Registra quién y cuándo lo tomó, para poder liberarlo a mano si una corrida muere.
- Define qué hace la segunda petición: esperar con un límite, o responder 409 de inmediato. En interfaces interactivas es preferible el 409 con un mensaje claro.

## Mensajes para el usuario

- Doble envío descartado por la interfaz: ninguno (el botón ya estaba bloqueado).
- 409 por bloqueo del servidor: «Ya hay una operación en curso para este registro. Espera a que termine».
- 409 por bloqueo optimista: «Este registro cambió mientras lo editabas. Recarga para ver los cambios».

## Checklist corto

- [ ] ¿El botón se bloquea mientras envía y se libera en `finally`?
- [ ] ¿Hay un bloqueo por clave de negocio con expiración?
- [ ] ¿Toda limpieza verifica que el recurso es de la corrida actual?
- [ ] ¿La carga es atómica y vuelve atrás ante un fallo?
- [ ] ¿Las ediciones comparan versión o `updated_at` y devuelven 409?
- [ ] ¿Existe una prueba con dos peticiones simultáneas?
- [ ] ¿Declaré las pruebas escritas y no ejecutadas?

Relacionado: [destructive-action-confirmation.md](destructive-action-confirmation.md), [background-jobs-heartbeat.md](background-jobs-heartbeat.md).

## Qué probar

- Dos peticiones simultáneas a la misma clave: una avanza, la otra recibe 409 o espera, y ninguna borra lo de la otra.
- Una excepción a mitad de carga: el destino queda como antes y el bloqueo se libera.
- Una edición con versión vieja: 409 y el registro conserva el cambio ajeno.
- Un reintento tras un tiempo de espera: no duplica el efecto.
