# Patrón: errores reales escondidos detrás de mensajes genéricos

Aplica a cualquier código con manejo de errores, scripts de prueba y tareas de arranque. Reúne ocho formas reales en que un fallo se convirtió en un éxito aparente, un «no encontrado» o un silencio, y la regla común: el error real se muestra o se propaga.

## El problema

Un fallo silencioso se ve exactamente igual que «no hay datos» o que «todo salió bien». Quien lo sufre no tiene nada que reportar, y quien depura no tiene un mensaje que buscar. Los LLM los producen con frecuencia porque «manejar el error» se interpreta como «que no explote», y lo más corto para que no explote es tragarlo.

## Ocho formas reales

### 1. El operador de reactividad que convierte errores HTTP en emisiones normales

Un operador genérico de captura de errores en el flujo reactivo del cliente devolvía un valor por omisión en vez de propagar el fallo. La interfaz mostró «creado» mientras el backend respondía error. Regla: un operador de captura global no se coloca antes del punto donde la interfaz decide qué mostrar; el error HTTP llega a esa decisión.

### 2. `rescue` con fallback que devuelve nulo

Un bloque que captura cualquier excepción, la registra y devuelve nulo (o una lista vacía) hace que el llamador siga como si hubiera dato. Regla: captura la excepción específica que sabes manejar; si el fallback es deliberado, lleva un comentario con el porqué y una prueba que lo cubre.

### 3. `destroy` en cualquier error

Una rutina de limpieza borraba el recurso de un usuario ante cualquier excepción, incluidas las que no tenían que ver con ese recurso. Regla: el borrado compensatorio se condiciona al error que lo justifica y a que quien borra sea el dueño de lo que borra (ver [double-submit-and-locking.md](double-submit-and-locking.md)).

### 4. El alta que falla y el usuario solo ve «no encontrado»

El motivo real del fallo se registraba en el log a nivel informativo; la pantalla decía «no encontrado». Quien soportaba el caso no tenía por dónde empezar. Regla: no mostrar el motivo en pantalla es un defecto. El log registra el motivo a un nivel visible, y la respuesta lleva un mensaje que lo distingue de la ausencia real de datos.

### 5. El valor vacío que dispara un «guardado confirmado» falso

Una verificación posterior al guardado comparaba marcas de tiempo; con un dato ausente, la comparación contra el reloj por defecto daba verdadero. Se encontró porque una prueba nueva falló y reveló la fragilidad. Regla: una verificación de éxito no puede pasar por un dato ausente; la ausencia es «no confirmado». Ver [save-status-zero-verification.md](save-status-zero-verification.md).

### 6. La caché que guardó una respuesta vacía

Una caché de 24 horas almacenó la respuesta vacía de un fallo transitorio y la pantalla quedó en blanco todo el día. Regla: no cachees nulos ni vacíos; un resultado degradado no se guarda. Ver [data-and-query-pitfalls.md](data-and-query-pitfalls.md).

### 7. El script de pruebas que declara «en verde» por el código del último comando

El script imprimía «en verde» según el código de salida del último comando de una cadena; un fallo de la suite quedó oculto. Regla: lee siempre la línea de resumen del propio ejecutor («N ejemplos, M fallos») y no encadenes comandos después de él. Un filtro de salida debe conservar el código de salida real del proceso interior.

### 8. El scheduler del arranque que tumba toda la app

Un módulo inicializaba su planificador en el ciclo de vida compartido de la aplicación y dejó propagar un error de BD (la tabla aún no existía en una base sin migrar). Rompió el arranque completo y, con él, más de doscientas pruebas ajenas. Regla: cualquier lógica que un módulo agregue al ciclo de vida compartido envuelve su propia inicialización en `try/except` tolerante; nunca supone que su tabla o dato ya existe.

## La regla común

> El error real se muestra o se propaga. Un fallback silencioso requiere un comentario que diga por qué y una prueba que lo cubra.

Corolarios:

- `console.error` o un `log.info` no son manejo de errores: todo fallo termina en algo visible (un banner, un mensaje en la tabla, el detalle de la respuesta).
- Un 422 con una lista de errores de validación no se renderiza como objeto crudo en la interfaz; se serializa a texto antes. Un objeto renderizado como hijo de un componente deja la pantalla en blanco.
- Si un resultado puede ser «vacío» por dos razones distintas (no hay datos / falló la consulta), el código y la interfaz los distinguen.
- Un chequeo que se salta en silencio es un chequeo ausente; imprime «saltado: falta X».
- Un script que dice «completado» sin que el resultado se haya comprobado de forma observable (restaurar el respaldo, hacer la petición, listar los contenedores) no ha demostrado nada.

## Ejemplo real (caso B)

El log de postmortems de un proyecto repetía el mismo patrón: capturas genéricas que devolvían un valor por omisión, un alta que solo decía «no encontrado» y una limpieza que borraba lo ajeno. En cada una el arreglo fue pequeño; lo caro fue encontrar el fallo, porque la aplicación no decía nada. La regla adoptada fue la de la sección anterior, verificada en revisión de código con una búsqueda de capturas que no vuelven a lanzar ni muestran el error.

## Cómo detectarlos en revisión

- Busca `catch`, `except` y `rescue` que no relanzan ni muestran nada: cada uno necesita una justificación visible.
- Busca valores por omisión (`|| []`, `?? {}`, `.presence || x`) que enmascaran una consulta fallida.
- Busca mensajes genéricos («Error», «Algo salió mal») en el único punto donde se podría mostrar el detalle.
- En cada alta o guardado, comprueba que existe una prueba del camino de fallo, no solo del éxito.
- Provoca el fallo a propósito (tabla ausente, servicio caído, respuesta vacía) y mira qué ve el usuario.

## Checklist corto

- [ ] ¿Todo `catch` o `rescue` captura algo específico y hace visible el error o lo propaga?
- [ ] ¿Cada fallback silencioso tiene comentario y prueba?
- [ ] ¿El mensaje de pantalla distingue «no hay datos» de «falló»?
- [ ] ¿Una verificación de éxito trata el dato ausente como «no confirmado»?
- [ ] ¿La caché excluye nulos, vacíos y resultados degradados?
- [ ] ¿Los scripts leen el resumen del ejecutor de pruebas y no el código del último comando?
- [ ] ¿La inicialización de un módulo en el ciclo de vida compartido está envuelta en un manejo tolerante?
