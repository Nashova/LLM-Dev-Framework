# Patrón: trabajos largos en segundo plano con heartbeat y cierre de corridas huérfanas

Aplica a cualquier backend que ejecuta procesos de minutos u horas (sincronizaciones, cargas masivas, reportes, escaneos) o mantiene conexiones largas (WebSocket, SSE). Define cómo se lanzan, cómo se sabe que siguen vivos, cómo se limpian los que murieron y por qué un servidor sin límites de memoria convierte un trabajo pesado en una caída general.

## El problema

Un proceso de horas lanzado dentro de la petición HTTP choca con el tiempo de espera del proxy, del navegador o del driver. Peor: si el worker muere a mitad (falta de memoria, reinicio), la corrida queda marcada «en ejecución» para siempre. La limpieza de corridas viejas solo corría cuando alguien volvía a pedir el trabajo, y solo pasadas dos horas; el nuevo pedido se ignoraba por «ya hay uno en curso». La pantalla mostraba progreso eterno.

Segunda variante: un host de 2 GB con swap saturado y un worker sin tope de memoria. El trabajo no explotó con un error claro: la conexión de BD de la corrida murió y el resto del servidor se degradó hasta que otro proceso del host lo reinició.

## El patrón

1. **El umbral lo decide el servidor, configurable por variable de entorno.** Si la operación estimada supera el umbral, el servidor responde 202 con un identificador de corrida y no ejecuta en la petición. El cliente no adivina la duración.
2. **Una tabla de corridas con estado:** `queued`, `running`, `done`, `failed`, `orphaned`; fechas de inicio y fin; fase actual; mensaje de error. Es la única fuente de verdad del progreso.
3. **Deduplicación:** si ya hay una corrida viva para la misma clave de negocio, la respuesta devuelve la existente (`reused: true`) en vez de lanzar otra.
4. **Heartbeat:** el worker actualiza una marca (`last_heartbeat`) cada pocos segundos. «Vivo» significa heartbeat reciente, no «estado = running».
5. **Cierre de huérfanas con una ventana corta:** toda corrida `running` sin heartbeat durante, por ejemplo, 20 minutos se marca `orphaned` o `failed`. El cierre corre en un barrido periódico y también al consultar el estado, no solo al volver a pedir el trabajo. La ventana debe ser menor que la duración normal de la corrida más lenta que toleras.
6. **La interfaz muestra fases** (no un porcentaje inventado) y avisa explícitamente cuando el worker está caído («la corrida no reporta actividad desde hace N minutos»).
7. **Ruta inversa:** un parámetro (`?async=0`) fuerza la ejecución síncrona para depurar o para tareas pequeñas.

## Capacidad: un trabajo pesado a la vez y con límites

- **Un trabajo pesado a la vez** por servidor compartido; el resto espera en cola.
- **Límite de memoria por contenedor.** Sin él, un proceso desbocado se lleva al host. Con él, el contenedor se reinicia solo por la política de reinicio. Una advertencia de operación: `docker kill` cuenta como parada manual y la política de reinicio no vuelve a levantar el contenedor; un OOM sí.
- **Separa «límite de capacidad» de «defecto de código».** Si con el límite correcto el trabajo cabe, el defecto es del código; si no cabe, es dimensionamiento. Mezclarlos produce parches a lo equivocado.
- **Dos tiempos de espera independientes:** el del driver de BD y el HTTP. Un timeout global del driver puede ser sobrescrito por otra conexión; para la consulta larga, aísla en un proceso propio o fija el timeout por conexión.

## Conexiones largas que no deben retener la sesión de BD

Un endpoint de larga vida (WebSocket, SSE) que obtiene la sesión de BD por dependencia la retiene mientras el socket sigue abierto. Con cinco conexiones el pool quedó agotado («QueuePool limit of size 5 overflow 10 reached»), la aplicación dejó de responder y el autoheal de un vecino reinició el backend dos veces.

- Toma la sesión solo para el instante en que necesitas la BD y suéltala.
- Prueba: con el socket abierto, `db_session.in_transaction()` debe ser falso.
- Cancela cualquier reconexión automática en la limpieza del cliente; si no, un componente desmontado sigue abriendo sockets.

## Trampas

- Marcar `done` antes de confirmar la escritura final.
- Un barrido de huérfanas que no distingue «lento» de «muerto»: usa el heartbeat, no la antigüedad.
- Reencolar una corrida que el sistema considera todavía en curso: se ignora sin aviso.
- Medir el progreso por una variable de memoria del proceso: se pierde con el reinicio.

## Ejemplo real (caso B)

Una sincronización nocturna de horas se ejecutaba como trabajo en segundo plano con tabla de corridas. Cuando el host sufrió falta de memoria, la corrida quedó eternamente «running» y la siguiente petición se descartó. Se agregaron heartbeat, cierre de huérfanas a los 20 minutos, deduplicación visible (`reused: true`), un tope de memoria por contenedor y una nota en pantalla para worker caído. El arreglo del pool de sockets se verificó con la prueba de `in_transaction()`.

## Esquema mínimo de la tabla de corridas

| Columna | Uso |
|---|---|
| `id` | Identificador que devuelve el 202 |
| `job_key` | Clave de negocio para deduplicar |
| `status` | `queued`, `running`, `done`, `failed`, `orphaned` |
| `phase` | Texto de la fase actual que muestra la interfaz |
| `started_at`, `finished_at` | Duración y auditoría |
| `last_heartbeat` | Última señal de vida del worker |
| `error` | Mensaje del fallo, visible para quien soporta |

Un índice único parcial sobre `job_key` para estados vivos garantiza la deduplicación incluso con dos peticiones simultáneas.

## Qué decidir con el dueño

- La ventana de huérfanas y el umbral para pasar a segundo plano son decisiones operativas, no constantes del código: viven en variables de entorno documentadas.
- Qué corridas se pueden reintentar solas y cuáles exigen una persona.

## Checklist corto

- [ ] ¿El umbral de ejecución en segundo plano es configurable y lo decide el servidor?
- [ ] ¿Existe una tabla de corridas con estado, fase y heartbeat?
- [ ] ¿Las huérfanas se cierran por barrido y al consultar, con ventana corta?
- [ ] ¿Una solicitud repetida devuelve la corrida viva en lugar de lanzar otra?
- [ ] ¿Hay límite de memoria por contenedor y un solo trabajo pesado a la vez?
- [ ] ¿Los endpoints de larga vida no retienen la sesión de BD (probado)?
- [ ] ¿La interfaz avisa cuando el worker no responde?

Relacionado: [save-status-zero-verification.md](save-status-zero-verification.md), [resumable-agent-workflows.md](resumable-agent-workflows.md).
