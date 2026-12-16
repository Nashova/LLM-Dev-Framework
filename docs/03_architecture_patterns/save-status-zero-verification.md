# Patrón: verificar un guardado cuya respuesta nunca llegó (status 0)

Aplica a una SPA que guarda recursos grandes o lentos a través de un proxy o un perímetro de red que no controlas. Cuando el navegador reporta estado 0 (sin respuesta) pero el servidor sí procesó la petición, mostrar un error es mentirle al usuario y no mostrar nada es peor. Complementa [centralized-api-interceptors.md](centralized-api-interceptors.md) (donde vive el manejo común de errores) y [double-submit-and-locking.md](double-submit-and-locking.md) (qué pasa si el usuario reintenta).

## El problema

Síntoma típico: un PUT de decenas de segundos. El log del proxy registra 200; el navegador muestra «Unknown Error» con estado 0. Los datos sí se guardaron. El usuario ve un error, reintenta (o reporta un fallo que no existe) y a veces duplica trabajo.

Causas posibles, todas fuera del código de la aplicación: un tiempo de espera de un dispositivo perimetral más corto que el del servidor, un límite de tamaño de cuerpo, una conexión que se corta antes de que llegue la respuesta, un cambio de red del cliente. Un estado 0 no es un error de validación y no se trata como uno.

## El patrón

Cuando una petición de guardado termina con estado 0, el cliente no decide por sí mismo: **verifica en el servidor**.

1. **No muestres un falso error.** La causa real es desconocida.
2. **No dejes el objeto de errores vacío.** Los llamadores leen «hay errores = falló» y «sin errores = guardó». Un objeto vacío parece éxito. Reemplázalo por un mensaje de red con la misma forma que usan los errores de validación.
3. **Relee el recurso** a intervalos crecientes (por ejemplo 3, 10, 25 y 50 segundos) y compara **servidor contra servidor** por `updated_at`: la marca previa al guardado contra la posterior. Nunca compares contra el reloj local, que puede estar desfasado.
4. **Decide con tres desenlaces:** «guardado» (la marca cambió), «no confirmado» (no cambió tras agotar los intentos) o «error real» (la relectura devolvió un código distinto de 0).
5. **Mantén visible el indicador de carga** mientras verificas, y no habilites el botón de guardar para que no haya un segundo envío.
6. **Una creación (POST) sin respuesta no se puede verificar** de la misma forma, porque no hay una marca previa que comparar ni un identificador. Avisa de inmediato que el resultado es incierto e indica dónde comprobarlo.

```
estado 0 → mensaje de red (misma forma que errores de validación)
         → relectura en t = 3, 10, 25, 50 s
         → updated_at nuevo ≠ previo  → "guardado"
         → agotado sin cambio          → "no confirmado, revisa antes de reintentar"
```

## Opciones del lado del servidor

- **Respuesta mínima opcional** (`?minimal=1`): el cliente pide solo el identificador y la marca de actualización en lugar del recurso completo, para que la respuesta quepa antes del tiempo de espera. Es opt-in y solo afecta las respuestas exitosas.
- **Guardado asíncrono opt-in:** el servidor responde 202 de inmediato y el cliente consulta el estado. Reservado para los casos donde el tiempo de procesamiento no se puede acotar (ver [background-jobs-heartbeat.md](background-jobs-heartbeat.md)).
- **Medir antes de optimizar:** el log del proxy debe registrar el tiempo de la petición (`$request_time` o equivalente), para saber si el problema es el servidor o el perímetro.

## Qué pedir a TI

Cuando el problema persiste, el arreglo no está en la aplicación. Pide por escrito:

- los tiempos de espera de cada dispositivo perimetral entre el usuario y el servidor (cortafuegos, balanceadores, proxy inverso);
- el tamaño máximo de cuerpo permitido;
- que el proxy registre el tiempo total de cada petición.

Con eso se separa «el servidor tarda» de «el perímetro corta».

## Trampas

- Comparar contra `Date.now()` del navegador: un reloj adelantado confirma guardados que no ocurrieron (ver [silent-failure-antipatterns.md](silent-failure-antipatterns.md), un valor vacío que dispara un «guardado confirmado» falso).
- Reintentar de forma automática la misma petición sin verificar primero: duplica efectos.
- Cancelar los temporizadores de relectura al desmontar la pantalla; si no, siguen disparando contra un componente muerto.
- Tratar el estado 0 por una causa distinta (el usuario navegó o canceló) como un fallo de red: distingue cancelación de corte.

## Ejemplo real (caso A)

Un guardado de una orden con más de mil partidas tardaba entre 11 y 36 segundos. El proxy mostraba 200 y el navegador estado 0. Tras corregir un patrón de consultas N+1 (ver [data-and-query-pitfalls.md](data-and-query-pitfalls.md)) el tiempo bajó, pero quedaron casos de estado 0 por el perímetro. Se implementó la verificación por relectura con las pausas indicadas y la respuesta mínima opcional. El usuario ahora ve «guardado» tras unos segundos, o «no confirmado, revisa antes de reintentar», nunca un error falso. El equipo de TI recibió las tres peticiones de la sección anterior.

## Cómo probarlo

- Simula el estado 0 en pruebas del cliente HTTP con un mock que rechaza la promesa sin respuesta.
- Usa temporizadores simulados para avanzar 3, 10, 25 y 50 segundos sin esperar de verdad.
- Casos mínimos: la marca cambia en el primer intento, cambia en el último, no cambia nunca, la relectura devuelve un error real y el usuario navega a otra pantalla a mitad.
- Para el entorno real, reproduce con una petición lenta detrás del proxy (un endpoint de pruebas que duerme más que el tiempo de espera del perímetro) y observa los tres desenlaces.

## Qué comunicar al usuario

- «Guardando… verificando» mientras dura la relectura, nunca un error rojo.
- «Guardado» cuando la marca cambió.
- «No pudimos confirmar el guardado; revisa el registro antes de reintentar» cuando se agotan los intentos, con un enlace para recargar el recurso.

## Checklist corto

- [ ] ¿El estado 0 se distingue de un error de validación y de una cancelación?
- [ ] ¿El objeto de errores nunca queda vacío en un fallo?
- [ ] ¿La verificación compara `updated_at` del servidor, no el reloj local?
- [ ] ¿El indicador de carga sigue activo y el botón bloqueado mientras se verifica?
- [ ] ¿Un POST sin respuesta avisa de inmediato en vez de fingir una verificación?
- [ ] ¿Los temporizadores de relectura se cancelan al desmontar?
- [ ] ¿Está registrado el tiempo de petición en el proxy para diagnosticar?
