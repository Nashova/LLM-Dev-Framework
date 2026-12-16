# Flujo: ambientes de prueba, datos de prueba y ejecución confiable de la suite

Cómo saber, antes de probar, qué base usa cada ambiente y qué puede escribirse en él; cómo crear y limpiar
datos de prueba; y cómo correr la suite de tests sin que el entorno, la contaminación entre pruebas o un
script que miente produzcan conclusiones falsas.

## Propósito

Que una prueba nunca toque datos reales por una suposición, y que «la suite está en verde» signifique lo que
dice. Reúne las reglas de ambientes, de datos y de ejecución que sostienen los demás flujos de prueba.

## Cuándo aplica

- Antes de cualquier prueba con escritura (aceptación, paridad, equivalencia).
- Al configurar o diagnosticar la suite de tests de un proyecto.
- Antes de entregar un cambio: pruebas dirigidas, suite completa y PR.

## Precondiciones

- La clasificación de ambientes del proyecto escrita en el archivo de reglas (cuál es de pruebas, cuál
  productivo, cuál de solo lectura).
- Un wrapper de pruebas versionado que fija el entorno y limpia artefactos (no setees variables a mano).
- Una línea base de la suite en la rama de integración.

## Pasos

### A. Ambientes

1. **Verifica a qué base apunta cada ambiente y qué ve el mismo usuario en cada uno**, leyendo la
   configuración real (no el nombre del host ni la documentación). Un servidor llamado «de pruebas» puede
   alojar la base de un cliente real; un ambiente previo puede no apuntar a la base de desarrollo como se
   suponía. Completa una tabla ambiente, destino real y permisos de escritura, y confírmala con el dueño.
2. **Un ambiente es de pruebas solo si el dueño lo designa.** Ni el nombre del host ni un texto en una página
   lo establecen. Registra la designación en el archivo de reglas con **confirmación del dueño, fecha y
   alcance exacto**: qué se puede escribir, qué no (producción solo lectura, no borrar réplicas hacia
   bases de clientes, nunca operaciones destructivas de esquema). Una vez registrada, las pruebas con efecto
   real se hacen sin volver a preguntar, pero **no se amplía** el alcance por inercia.
3. **Cuando una decisión cambia lo documentado**, marca la nota antigua como reemplazada y enlaza la nueva.
4. **Mantén la separación entre «es un defecto» y «es la capacidad del ambiente»**: un ambiente pequeño puede
   caerse con una carga que producción soportaría (ver
   [acceptance-testing-pre-production.md](acceptance-testing-pre-production.md)).

### B. Datos de prueba

5. **Escribe solo en ambientes de prueba, con datos propios marcados como tales** («PRUEBA»). Todo correo de
   prueba va a una dirección del propio equipo; en una herramienta sin modo de prueba, quita los filtros y
   agrega solo tu dirección.
6. **Inventaría lo creado por pasada** (qué, dónde, cuándo) y **bórralo verificando con 404** o una consulta
   que no devuelve nada. Lo que no se puede borrar se anota «queda a propósito». Si alteraste un estado
   (una bandera), restáuralo como estaba.
7. **No asumas datos sembrados.** Una base de pruebas puede no traer un rol o un catálogo; la prueba que lo
   necesita lo crea. Las claves foráneas se validan en los motores reales: la fila padre tiene que existir y
   las pruebas no usan ids inventados.

### C. Ejecución de la suite

8. **Corre la suite con el wrapper.** Resuelve el entorno virtual, fija el entorno de desarrollo y una base
   de pruebas aislada, y limpia artefactos antes y después. Las dos trampas de entorno típicas:
   - La URL por defecto de la base de pruebas apunta a un servicio que solo existe en el servidor: desde tu
     equipo, cada prueba falla con «conexión rechazada» hasta que apuntas a una base local.
   - Con el entorno en modo producción, la cookie de sesión sale con el atributo `Secure`; el cliente de
     pruebas usa `http`, la cookie no viaja y fallan las pruebas de login por el **entorno**, no por el
     código.
9. **Cascada por sesión compartida.** Si la sesión de base de datos de pruebas es compartida, un fallo de
   escritura la deja en estado de reversión pendiente y arrastra a todas las pruebas siguientes del
   archivo: ante una cascada de fallos, busca el **primero**.
10. **Línea base de fallos preexistentes.** Si la suite no carga en un solo proceso (un parche global de un
    archivo rompe la carga) o falla en masa por el entorno, no afirmes «todo en verde»: corre por bloques o
    archivos, compara contra la rama base y demuestra que los fallos son **idénticos con y sin el cambio**
    (p. ej. «los mismos fallos que la base, ninguno nuevo»). Cita el número de fallos junto al de ejemplos.
11. **Pruebas que leen el texto del código.** Se rompen con refactors sin cambio de comportamiento (mover una
    cadena a una constante). Prueba comportamiento: compara contra una copia literal del filtro anterior con
    entradas raras.
12. **Mocks globales.** Un mock que reemplaza selectores o constantes a nivel global contamina a otras
    pruebas según el orden aleatorio: restaura en cada prueba (p. ej. `resetSelectors()` en un store
    mockeado). Un override de dependencias a nivel de módulo contamina toda la sesión: solo dentro de una
    fixture con `yield`, con un guard que falle si queda sucio. Detecta la contaminación repitiendo la suite
    N veces en el mismo contenedor y comparando la base contra la rama.
13. **Un fallo de una prueba nueva puede ser un hallazgo.** Antes de «arreglar la prueba», pregunta qué dice
    del código (un reloj por defecto, un dato ausente que daría un falso «guardado»). Deja explícitas las
    dependencias implícitas: reloj, orden, datos sembrados. Las fechas relativas se calculan dentro de cada
    prueba, no al importar el módulo (una corrida que cruza la medianoche falla de forma intermitente).
14. **Antipatrón: el script que declara «en verde» por el código de salida del último comando.** Un script
    que encadena otro comando tras el ejecutor reportó verde con fallos. Lee siempre la línea resumen del
    propio ejecutor («N ejemplos, M fallos») y prueba tus verificadores con un caso que debe fallar.
15. **Un fallo que solo ocurre en tu ejecución es primero un problema de tu ejecución.** Reproduce con el
    comando oficial completo, sin filtros, antes de reportarlo o publicarlo.
16. **Declara lo no ejecutado.** Si Docker está apagado o la suite no cupo en la máquina, dilo en el PR:
    «pruebas escritas, no ejecutadas, por esta causa» y muestra que los archivos relevantes pasaron aparte.
    No lo calles ni lo marques como verde.

### D. Orden de entrega

17. **Pruebas dirigidas, suite completa, PR.** Primero las pruebas del archivo o área cambiada; después la
    suite completa (las contaminaciones solo salen con la suite completa) y, si no hay pipeline de pruebas, la
    suite completa local es el requisito de entrega y se menciona en el PR.
18. **Auditoría estática de «solo lo cambiado».** Un linter que compara contra la rama de integración (diff,
    área de preparación y archivos sin seguimiento) corre en segundos y detecta lo que de otro modo solo
    fallaría en el build o en el PR.
19. **API en contenedores y su costo.** Una imagen de pruebas puede tardar decenas de minutos la primera vez
    y minutos en cargar; es una carga pesada: una a la vez, con límite de CPU y memoria, y en segundo plano
    con salida a un archivo leyendo solo la cola. Un modo que apunta las pruebas a un servidor compartido
    es riesgoso (algunas conexiones se crean a mitad de la prueba y no participan de las transacciones que
    revierten): solo para lo afectado y con el riesgo aceptado por el dueño.

## Verificación

- La tabla ambiente, destino real y permisos está completa y confirmada.
- Todo dato de prueba creado está inventariado y su borrado comprobado.
- El informe de la suite cita ejemplos y fallos, la línea base y la comparación con la rama base.
- Lo no ejecutado está declarado con su causa.

## Ejemplo real (ecosistema multi-repo)

Una tarea de mantenimiento de base de datos enganchada al preparador de pruebas ejecutó un borrado de base
contra servidores con datos reales, porque dos ambientes apuntaban al mismo servidor y la documentación
decía por error que era local. Se eliminó la tarea, se sustituyó por una verificación de solo lectura y se
corrigió el documento que mentía. Después el dueño confirmó dos veces que ese servidor era de pruebas y
se registró en el archivo de reglas con fecha y alcance: pruebas con efecto real desde desarrollo sin volver
a preguntar, no borrar réplicas, producción solo lectura. En otro caso, una suite con miles de pruebas falló
casi por completo por una base vacía; se separó el entorno del código corriendo por bloques y comparando
contra la rama base.

## Errores frecuentes

- Suponer el destino de un ambiente por su nombre.
- Ampliar una autorización de escritura a otro ambiente o a otra operación.
- Dejar datos de prueba sin inventario, o borrar sin comprobar.
- Fijar a mano variables de entorno de pruebas y olvidar una.
- Decir «en verde» por el código de salida de un encadenado.
- Subir un tiempo de espera de una prueba intermitente sin entender su causa.
- Arrancar dos cargas pesadas a la vez en una máquina con poca RAM.

## Checklist

- [ ] Destino real de cada ambiente verificado y designación del dueño registrada con fecha y alcance.
- [ ] Datos de prueba marcados, inventariados y borrados con comprobación.
- [ ] Wrapper de pruebas usado; entorno de desarrollo y base aislada.
- [ ] Línea base de fallos preexistentes comparada contra la rama base.
- [ ] Sin pruebas que lean el texto del código; mocks globales restaurados.
- [ ] Lectura de la línea resumen del ejecutor, no del código de salida de un encadenado.
- [ ] Lo no ejecutado declarado; pruebas dirigidas, suite completa y PR en ese orden.

## Relacionado

- [acceptance-testing-pre-production.md](acceptance-testing-pre-production.md)
- [equivalence-testing.md](equivalence-testing.md)
- [ui-parity-testing.md](ui-parity-testing.md)
- [production-incident-diagnosis.md](production-incident-diagnosis.md)
- `../03_architecture_patterns/test-suite-hygiene.md`
- `../03_architecture_patterns/sandbox-mode-safety.md`
- `../03_architecture_patterns/dev-environment-reproducibility.md`
- `../03_architecture_patterns/limited-machine-discipline.md`
- `../00_philosophy/authorization-and-autonomy.md`
