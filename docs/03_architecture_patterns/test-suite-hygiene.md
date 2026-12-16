# Patrón: higiene de la suite de pruebas

Aplica a cualquier proyecto con pruebas automáticas de backend y frontend que se ejecutan en el equipo del desarrollador o de la sesión de LLM. Reúne las causas reales de pruebas que mienten (pasan sin probar, fallan sin motivo o contaminan a otras) y las reglas para detectarlas.

## El problema

Una suite en la que no se confía se ignora. Las fuentes de desconfianza son pocas y repetidas: contaminación entre pruebas, un resumen «en verde» que oculta fallos, pruebas que dependen del texto del código fuente, dobles que esconden diferencias con la realidad y entornos de prueba que no se parecen al de ejecución.

## Contaminación entre pruebas

- **Sobrescritura de dependencias a nivel de módulo.** Una sobrescritura (`dependency_overrides`) hecha al importar un archivo contaminó más de 40 pruebas y escondió un bug real; solo aparecía con la suite completa. Regla: las sobrescrituras viven solo dentro de una fixture con `yield` que las limpia, y un guard `autouse` falla si queda alguna al terminar una prueba.
- **Cliente compartido mutado con cabeceras.** No agregues credenciales a un `TestClient` compartido: crea uno nuevo por cada variante autenticada.
- **Mocks globales entre specs de frontend.** Un `provideMockStore({selectors})` sin `resetSelectors()` en `afterEach` contamina los siguientes specs según el orden aleatorio. Un linter estático lo detecta (ver [ratchet-linter-baseline.md](ratchet-linter-baseline.md)).
- **Un spec restaura lo que sobrescribe.** Si reemplaza una función global, la devuelve en la limpieza. No cambies la firma de una función parcheada.
- **Parches globales que impiden cargar la suite en un solo proceso** (un monkey-patch de `Object#present?` en once archivos). Corre por bloques, registra una línea base de fallos y reporta aparte los preexistentes: el criterio es «mismos fallos que la rama base, ninguno nuevo».

## Intermitencias y cómo aislar la causa

- Compara **N corridas de la base contra N de la rama** (en un caso: 10 corridas de la base con cero fallos contra 10 de la rama con cuatro) y bisecta por archivo. Un script que repite la corrida N veces dentro del mismo contenedor evita variables de entorno distintas.
- Las fechas relativas calculadas al importar fallan al cruzar la medianoche.
- No asumas datos sembrados: crea los que necesitas.
- Espera el estado asíncrono con `findBy`/`waitFor`, nunca con pausas fijas.
- En jsdom: agrega los componentes nuevos a los mocks de la librería de UI y protege `window.matchMedia`.

## Trampas del entorno de pruebas

- El wrapper de pruebas fija `ENV=development`: con producción la cookie `Secure` del refresh token no viaja en el cliente de pruebas.
- SQLite no valida claves foráneas (el `PRAGMA` está apagado) y PostgreSQL sí: los ids falsos pasan en uno y fallan en el otro.
- Una sesión compartida de módulo con `PendingRollbackError` en cascada: busca el **primer** fallo, no el último.
- Los dobles ocultaron una diferencia de esquema (34 columnas contra 36): corre al menos una prueba de solo lectura contra la fuente real.

## Ejecutar completo y leer el resumen

- Corre la suite completa, no solo el archivo tocado; la completa del backend puede tardar unos 17 minutos, así que se lanza en segundo plano. En frontend limita los workers (`--maxWorkers=2`) para no saturar la memoria.
- Un script «en verde» que ocultó fallos tomaba el código de salida del último comando encadenado. Lee siempre la línea de resumen («N ejemplos, M fallos») y verifica que el filtro de salida preserve el código de salida (ver [silent-failure-antipatterns.md](silent-failure-antipatterns.md)).
- Si no pudiste ejecutarlas (Docker apagado, entorno ausente), declara «pruebas escritas pero no ejecutadas»; no las des por pasadas.

## Pruebas que prueban lo correcto

- **Una prueba de regresión debe fallar sin el arreglo y pasar con él.** Es la respuesta a «por qué no lo detectaron las pruebas».
- Un fallo de una prueba nueva puede ser un hallazgo, no un problema de la prueba (un reloj por defecto daba un «guardado confirmado» falso).
- Las pruebas que leen el texto del código fuente se rompen en un refactor sin cambio de comportamiento (13 specs en 4 archivos). Prueba comportamiento observable.
- Una medición debe cuadrar aritméticamente (en un scroll virtual, el espaciador es N por la altura de fila).
- Una matriz parametrizada solo cuando el diseño la justifica: reutiliza ayudantes en vez de multiplicar archivos.

## Ejemplo real (caso A)

Un grupo de pruebas empezó a fallar solo con la suite completa. La causa era una sobrescritura de dependencia colocada a nivel de módulo en un archivo que nadie había tocado. Se agregó el guard `autouse` anti-fuga, se movieron las sobrescrituras a fixtures y se corrió el script de comparación N contra N para confirmar cero fallos. Desde entonces, cualquier fuga hace fallar la prueba que la causa, con su nombre.

## Orden de trabajo ante una suite roja

1. Identifica el **primer** fallo (los siguientes suelen ser cascada).
2. Ejecuta ese archivo solo; si pasa solo y falla en la suite, es contaminación: busca estado compartido.
3. Si falla de forma intermitente, repite N veces en la base y en la rama y compara.
4. Comprueba si ya fallaba en la base: «mismos fallos que la rama base, ninguno nuevo» es un criterio válido, pero se escribe en el reporte.
5. Corrige la causa, no el síntoma: no subas un timeout para esconder una carrera.

## Checklist corto

- [ ] ¿Las sobrescrituras de dependencias viven en fixtures con `yield` y hay guard anti-fuga?
- [ ] ¿Cada mock global se restaura en `afterEach`?
- [ ] ¿Ante una intermitencia comparé N corridas de la base y de la rama?
- [ ] ¿Corrí la suite completa y leí la línea de resumen?
- [ ] ¿Cada prueba de regresión falla sin el arreglo?
- [ ] ¿Hay al menos una prueba contra la fuente real y no solo dobles?
- [ ] ¿Declaré las pruebas escritas que no pude ejecutar?

## Qué registrar en el reporte de cierre

- Comando exacto de la suite, número de pruebas y la línea de resumen tal como la imprime el ejecutor.
- Fallos preexistentes, con la corrida de la base que los demuestra.
- Pruebas escritas y no ejecutadas, con el motivo.
- Cualquier prueba omitida o marcada como pendiente en este cambio.

Relacionado: [verify-external-assumptions.md](verify-external-assumptions.md), [ratchet-linter-baseline.md](ratchet-linter-baseline.md).
