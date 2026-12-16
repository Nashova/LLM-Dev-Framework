# Economía de tokens y manejo de contexto

El costo de una sesión con un LLM no está en el trabajo útil (escribir el código, decidir el diseño) sino en la rutina que se repite sin que nadie la mire: releer el mismo archivo grande, preguntar cada pocos segundos si un proceso terminó, pegar en la conversación la salida completa de un script ruidoso. Este documento reúne las mediciones que lo demostraron y las tácticas que bajaron el costo, para que un proyecto nuevo las aplique desde el inicio. Complementa `working-with-small-models.md` (que trata de reducir contexto por la capacidad del modelo) y `why-scripts-not-instructions.md` (que justifica mover lógica a scripts).

## 1. Medir antes de optimizar: dónde se fue el costo

Se midió el registro completo de un proyecto real (decenas de miles de mensajes, unos 8 millones de tokens de entrada y salida de herramientas, estimados a 4 caracteres por token). El reparto fue este.

| Categoría | Tokens (aprox.) | Qué había detrás | ¿Evitable? |
|---|---|---|---|
| Leer archivos | 2.3 M | Casi 1,900 lecturas; unas 1,400 eran repeticiones del mismo archivo. El manual técnico se leyó más de 100 veces. Una lectura completa de esos archivos costaba entre 10,000 y 21,000 tokens | Sí, en su mayoría |
| Escribir archivos | 1.4 M | Trabajo útil. Lo evitable es reescribir completo un archivo que solo necesitaba un parche | Parcial |
| Editar | 0.9 M | Trabajo útil | No |
| Sondear procesos largos | 0.66 M | Unas 1,400 consultas del tipo «¿ya terminó?» (`tail`, `grep` sobre una salida) que la notificación de término hacía innecesarias | Sí, casi todo |
| Salida del script de envío | 0.43 M | Unas 260 llamadas con unos 6,000 caracteres de ruido cada una: un renglón por archivo de pruebas, avisos de librerías, el log del build | Sí |
| Verificaciones remotas | 0.26 M | Útil; lo evitable es imprimir listas largas en vez del dato que prueba el cambio | Parcial |
| Git y gestor de tareas | 0.25 M | Cerrar un PR eran unas cinco llamadas sueltas por work item | Sí |

Una medición independiente en otro proyecto dio la misma forma: alrededor del 78 % del costo de una sesión larga venía de lecturas completas con `cat`/`sed`, salidas sin filtrar de herramientas de contenedores y pruebas, y fallos de comillas con heredoc que obligaban a repetir.

Conclusiones de la medición:

1. El costo está en la rutina repetida, no en el trabajo. Se ataca por los tres o cuatro rubros más grandes.
2. Cada rubro se resuelve con una herramienta que comprime la rutina, no con una instrucción de «sé más breve».
3. Criterio de éxito: menos lecturas repetidas del mismo archivo y menos llamadas de sondeo. Se vuelve a medir (sección 4).

## 2. Tácticas

### 2.1 Lectura

1. **Mapa antes de leer un archivo largo (más de unas 300 líneas).** Un script de mapa (`../../scripts/file-map.py`) lista clases, funciones, componentes o encabezados con su rango de líneas. Un archivo de 20,000 tokens se resume en cien y se lee solo el tramo con `offset`/`limit`.
2. **Ubicar con búsqueda, no con lectura.** `grep -n` (o la herramienta de búsqueda) para encontrar dónde vive algo.
3. **No releer lo recién editado.** Las herramientas de edición y escritura ya fallan si el cambio no se aplicó.
4. **No despachar un agente amplio para un módulo ya ubicable.** Un pedido del tipo «sé exhaustivo, compara con tres archivos hermanos» a un agente de exploración costó 142K tokens y luego el asistente releyó los mismos archivos para escribir el código; el informe fue redundante. El mismo día otros dos agentes (80K y 90K) reconstruyeron recetas que ya se habían reconstruido antes.
   - Si puedes inferir con una o dos búsquedas en qué archivos vive lo que necesitas, usa búsqueda y lectura directas con rangos.
   - Reserva el agente para exploración de alcance realmente incierto (todo el repo, sin punto de partida).
   - Si despachas, acota: qué preguntas exactas, qué archivos excluir, qué formato de respuesta. La comparación de patrones se hace con lectura directa.
   - Antes de despachar para «cómo se registra un módulo nuevo», consulta el playbook (2.5). Si la receta no existe, investiga y agrégala al playbook en el mismo commit: la tercera vez cuesta cero.

### 2.2 Procesos largos y salida ruidosa

1. **No sondees.** Una suite completa o un envío tarda minutos. Lánzalo en segundo plano, espera la notificación de término y no consultes el avance. Los `sleep` en bucle suelen estar bloqueados y de todos modos gastan tokens.
2. **Si falla, busca solo el nombre de la prueba** (`grep FAILED` sobre el log) en vez de abrir el log completo.
3. **Salida corta por diseño.** Una herramienta de uso frecuente con salida voluminosa necesita un modo conciso por defecto y el log completo en un archivo. Un contenedor de salida que lanza el script de envío en un proceso aparte y resume los pasos, los totales de pruebas, los nombres de las pruebas que fallaron, la URL del PR y el código de salida redujo unos 6,000 caracteres a unas 15 líneas (patrón genérico: `compact-run`, ver `../../scripts/README.md`). El contenedor devuelve el código de salida real del proceso interior, no el del filtro.
4. **Las verificaciones imprimen lo esencial:** conteos y el dato que prueba el cambio, no listas completas. Se corta con `head` o con rebanadas dentro del script.
5. **Servidores de desarrollo** sin tuberías, en segundo plano y con la salida a un archivo.

### 2.3 Retomar y cerrar

1. **Un comando de estado al retomar.** En lugar de `git status` + `git branch` + `git log` + consulta de cada PR, un script devuelve en 4 a 8 líneas la rama, los cambios y los PR activos. Sirve también para confirmar que un PR realmente se fusionó (`honest-reporting-and-verification.md`).
2. **Cierre de PR en una llamada.** Un comando en segundo plano que aprueba (si se ordenó), espera, completa, espera el estado `completed`, mueve el work item y sincroniza la rama principal reemplaza unas cinco llamadas sueltas. Se corre como comando simple, un PR por llamada; encadenado o en bucle suele ser bloqueado por el clasificador de permisos.
3. **Una sesión por work item o lote.** Cada compactación arrastra un resumen largo. Tras fusionar, el siguiente work item puede arrancar en una sesión nueva con el documento de handoff y el comando de estado (`session-continuity.md`).
4. **Tope de caracteres en descripciones de PR.** Algunas plataformas rechazan descripciones de más de 4,000 caracteres. Descripción corta; el detalle va en los mensajes de commit y en un documento.
5. **Lectura compacta de PR y comentarios.** Un script que resume votos, estado de merge, hilos activos y el último build, y recorta cada comentario a unos 500 caracteres, sustituye el volcado de JSON crudo (decenas de miles de tokens por consulta).

### 2.4 Edición y pruebas

1. **Parches con librería y archivo, no heredoc.** Se escribe un script corto con la herramienta de archivos y se ejecuta (`../../scripts/patchlib.py`). La librería conserva el fin de línea del archivo, falla si el texto a reemplazar no existe y escribe solo si algo cambió. Evita los fallos de comillas, que cuestan una repetición completa (`../03_architecture_patterns/windows-shell-pitfalls.md`).
2. **Pruebas dirigidas antes de la suite completa.** Corre solo las pruebas que tocan lo cambiado. La suite completa la corre el script de envío. Ojo: las contaminaciones entre pruebas solo aparecen con la suite completa, así que nunca se declara «verde» sobre archivos sueltos.
3. **Máquina limitada.** Con poca RAM, limita los workers de pruebas (por ejemplo, 2 para el runner del frontend) y corre una sola carga pesada a la vez (`../03_architecture_patterns/limited-machine-discipline.md`).
4. **Pruebas visuales en vivo solo si el usuario no puede verlas.** Si la persona va a probar el cambio de todas formas, se entrega con pasos concretos y no se gastan capturas y navegación.

### 2.5 Documentación y contexto fijo

1. **Archivo de entrada corto, detalle en una referencia aparte.** El archivo de entrada se carga en cada sesión y tras cada compactación (unos 9,000 tokens en el caso medido). Se recortó de unos 35 KB a unos 14 KB dejando reglas no negociables, flujo, checklist y enlaces; el texto completo pasó a un documento de referencia con la instrucción «búscalo ahí antes de preguntar». Se fija un presupuesto de tamaño y se avisa si se supera (`../03_architecture_patterns/llm-entry-file-design.md`, `two-tier-documentation.md`).
2. **Recetas completas en un playbook.** Lo que se reconstruyó dos veces pasa a ser una receta con código copiable, no prosa. Incluye un índice archivo:línea de patrones ya resueltos (`../04_workflows/new-module-playbook.md`).
3. **Hechos estables en una referencia compacta.** Cuando una investigación descubre hechos estables (columnas que la app usa, ubicación de archivos clave, endpoints), se anotan en la sección del módulo del manual técnico para resolverlos la próxima vez con un grep. Se aclara que es «lo que la app usa hoy», no un volcado del esquema (se desactualiza).
4. **Apagar conectores y plugins sin uso.** Cada plugin o conector habilitado carga sus descripciones y skills en el contexto de cada sesión. Los del proyecto se apagan en la configuración local no versionada; los de la cuenta del proveedor se desactivan en la configuración de la aplicación.
5. **Dividir archivos gigantes con una herramienta basada en AST.** Una herramienta que usa un parser real mueve declaraciones, extrae bloques de UI como componentes (calcula sola props, imports y `key`) y extrae lógica a hooks. Páginas de 1,500 a 2,100 líneas pasaron a entre 150 y 400 sin leerlas completas. Después de cada operación se corre una verificación, porque el build no detecta un identificador sin importar (falla al renderizar). Se extrae de abajo hacia arriba y se re-analiza, porque los números de línea se corren.

### 2.6 Herramientas diseñadas para ahorrar

Toda herramienta que el asistente consulta con frecuencia devuelve:

- un resumen compacto (conteo, fallos, ruta del log completo);
- el JSON crudo solo bajo demanda (`--full-log`, `--json`);
- comentarios recortados y lectura por rangos;
- un código de salida significativo, para que no haga falta leer un log;
- el código de salida real del proceso interior cuando la herramienta filtra.

## 3. Tabla táctica y ahorro observado

| Táctica | Rubro que ataca | Ahorro observado |
|---|---|---|
| Mapa + lectura por tramos | Lecturas repetidas de archivos grandes | De 10,000-21,000 tokens por lectura a unos 300-600 por mapa más el tramo |
| Segundo plano + notificación | Sondeo de procesos largos | Elimina un rubro de unos 0.66 M |
| Contenedor de salida corta | Ruido del script de envío | De unos 6,000 caracteres a unas 15 líneas por corrida |
| Comando de estado | Git y gestor al retomar | De varias llamadas a una de 4-8 líneas |
| Cierre de PR en una llamada | Git y gestor al cerrar | De unas 5 llamadas a 1 por work item |
| Archivo de entrada corto | Contexto fijo por sesión | De unos 35 KB a unos 14 KB (unos 9,000 tokens menos por sesión) |
| División con AST | Lectura y edición de páginas enormes | De 1,500-2,100 líneas a 150-400 por archivo |
| Playbook con recetas | Reconstrucción por agentes | Un agente de 80K-142K evitado por receta |
| Parches con librería | Fallos de comillas y reescrituras | Evita la repetición completa del paso |
| Apagar conectores sin uso | Contexto fijo por sesión | Menos descripciones cargadas en cada sesión (no medido) |

Las cifras vienen de proyectos concretos; úsalas como orden de magnitud y mide las propias.

## 4. Cómo medir

Sobre el registro de una sesión (o de un conjunto de sesiones) cuenta:

1. **Lecturas repetidas:** cuántas veces se leyó el mismo archivo y cuánto pesa una lectura completa (caracteres / 4).
2. **Sondeos:** cuántas llamadas son consultas de avance sobre procesos que ya notificarían su término.
3. **Salida de comandos:** tamaño medio de la salida de los scripts más usados.
4. **Cierre y retoma:** cuántas llamadas sueltas de git y del gestor por work item.
5. **Subagentes:** tokens consumidos por cada agente frente a lo que se usó de su informe.
6. **Contexto fijo:** tamaño del archivo de entrada y de los conectores cargados al inicio.
7. **Compactaciones por work item:** si hay más de una, la sesión es demasiado larga.

Repite la medición tras introducir una táctica. Si el rubro no bajó, la táctica no está en uso o la herramienta no comprime lo que debía.

## Ejemplo real (caso del manual técnico releído)

En el registro medido, el manual técnico del proyecto se leyó completo más de cien veces y una página grande de frontend unas cien, con un costo de entre 10,000 y 21,000 tokens por lectura. La respuesta fue un mapa por archivo, una regla en el archivo de entrada («antes de abrir un archivo de más de 300 líneas, corre el mapa y lee el tramo») y la división de las páginas más grandes. El criterio para confirmar que funcionó fue volver a contar las lecturas repetidas.

## Checklist corto

- [ ] ¿Medí antes de optimizar (lecturas repetidas, sondeos, salida de comandos)?
- [ ] ¿Corrí el mapa antes de abrir un archivo de más de 300 líneas?
- [ ] ¿Los procesos largos corren en segundo plano, sin sondeo?
- [ ] ¿Los scripts ruidosos tienen modo corto y log completo a archivo?
- [ ] ¿Hay un comando de estado y un cierre de PR en una llamada?
- [ ] ¿Los parches se escriben en archivo y no en heredoc?
- [ ] ¿Las pruebas dirigidas van antes, y la suite completa la corre el envío?
- [ ] ¿El archivo de entrada respeta su presupuesto de tamaño?
- [ ] ¿Desactivé conectores y plugins que el proyecto no usa?
- [ ] ¿Un agente amplio es realmente necesario, o bastan búsqueda y lectura directa?
- [ ] ¿La descripción del PR cabe en el tope de caracteres de la plataforma?

## Relacionado

- `working-with-small-models.md`, `why-scripts-not-instructions.md`, `two-tier-documentation.md`
- `session-continuity.md` (una sesión por work item, estado al retomar)
- `honest-reporting-and-verification.md`
- `../03_architecture_patterns/llm-entry-file-design.md`, `limited-machine-discipline.md`, `windows-shell-pitfalls.md`
- `../04_workflows/new-module-playbook.md`, `pr-review-and-merge.md`
- `../../scripts/file-map.py`, `../../scripts/patchlib.py`
- `../../skills/token-economy/SKILL.md`
