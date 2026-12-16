# Flujo: investigar y medir rendimiento sin engañarse

Cómo diagnosticar una lentitud, optimizarla y publicar resultados que resistan una segunda ronda de
medición: perfilar antes de tocar código, usar una métrica estable, comparar versiones de forma que el ruido
no decida y nunca prometer una cifra sin medirla.

## Propósito

Evitar dos errores caros: optimizar lo que no era el cuello y afirmar mejoras (o latencias) que la siguiente
medición contradice. El flujo produce un informe con método, métrica, rango y entorno por cada cifra.

## Cuándo aplica

- Un usuario reporta lentitud o cortes por tiempo de espera.
- Se va a optimizar una operación y hay que demostrar el antes y el después.
- Se necesita una medición de carga en un entorno al que el autor no tiene acceso.

## Precondiciones

- Un ambiente local con una **copia saneada** de los datos y el mismo código que el ambiente medido.
- Una carga de prueba con la **forma real** (tamaño, número de líneas, adjuntos) o el informe lo dice.
- Un perfilador de muestreo y un contador de objetos asignados o de consultas.
- Un banco de equivalencia si vas a cambiar código ([equivalence-testing.md](equivalence-testing.md)).

## Pasos

1. **Reproduce el caso lento en local**, con una copia saneada. **Nunca arranques procesos extra dentro de
   los contenedores de un ambiente compartido**: el host puede tener poca memoria y compartirse con otros.
2. **Perfila antes de optimizar.** Mide CPU y objetos asignados y reparte el costo por función en una tabla
   `parte | % del tiempo | causa`. El primer instinto («es la base de datos») suele estar equivocado: en
   un caso real la base era menos del 1 % y el costo estaba en código del propio framework.
3. **Usa una métrica estable.** El conteo de **objetos asignados** (o de consultas) es determinista entre
   corridas y equipos; el tiempo de reloj varía. Reporta ambas, pero decide con la estable.
4. **Compara versiones alternándolas en el mismo proceso** o repitiendo en orden invertido (A, B, B, A) para
   quitar la deriva del equipo.
5. **No prometas una cifra tras una sola ronda.** Publica el rango («esperar entre 20 y 45 %; confirmar
   midiendo en el ambiente tras desplegar»). Una segunda ronda puede contradecir la primera. Cuando eso
   pase, corrige en voz alta y **retira las afirmaciones no medidas** del mismo documento.
6. **Calibra entre máquinas antes de proyectar.** Mide el factor entre tu equipo y el ambiente con una
   prueba común (en un caso el ambiente era casi el doble de lento en CPU). No proyectes tiempos del ambiente
   desde el portátil sin ese factor.
7. **Si la herramienta no muestra el plan de ejecución** (el canal solo devuelve filas), cronometra cada
   pieza de la consulta por separado.
8. **Optimiza por fases**, cada una con su work item, su Task y sus horas, y su banco de equivalencia. No
   abras el work item de una optimización hasta definir la solución. Las optimizaciones de carga útil
   (respuesta mínima, recarga selectiva) son opt-in y no cambian el contrato por defecto; mide en la
   pantalla afectada antes de generalizar.
9. **Verifica en el ambiente después de desplegar**, con el mismo caso y los mismos filtros que el reporte
   original, y publica el informe antes y después con rangos y condiciones.

## Hallazgos transferibles

- **Filtrado de parámetros por clave.** Una lista permitida de parámetros comparada contra las claves
  recibidas en cada elemento cuesta O(claves recibidas × claves permitidas) por elemento: con miles de
  elementos domina el tiempo. Revisa el costo del filtrado antes de culpar a la base.
- **Búsquedas lineales con igualdad de modelo.** Un `index`/`find` sobre una colección con comparación de
  entidades por igualdad completa es cuadrático; indexa por id (diccionario) y mide.
- **N+1 con precarga tardía.** Una operación por lote hacía varias consultas externas por línea (del orden
  de miles de consultas). El código de precarga por lote ya existía pero corría **después** de la acción, y
  las instancias precargadas no eran las que usaba el generador. Mide con una tabla A (actual), B (precarga
  correcta) y C (B más precarga de asociaciones) con consultas y tiempo, y comprueba **qué instancias**
  reciben la precarga. Antes de aplicarlo, prueba de equivalencia byte a byte del resultado.
- **Parámetros globales al proceso.** Un trabajo largo fallaba siempre a un mismo tiempo aunque se le pasó
  timeout 0: el timeout del driver era global al proceso y otra conexión concurrente lo pisaba. Aísla en
  proceso separado y verifica con un script real, no por entrada estándar.
- **Un valor medido tiene que cuadrar.** Comprueba la aritmética (tamaño × cantidad = total). El panel de
  red muestra tamaño **transferido** (comprimido): no lo confundas con el tamaño del cuerpo. Dos peticiones
  con el mismo nombre pueden ser métodos distintos (lectura y escritura de la misma ruta), no «doble carga».

## Paquete de medición de carga de solo lectura

Cuando la medición debe hacerla otra persona en un entorno al que no tienes acceso, entrega un paquete
autosuficiente ([load-measurement-package-template.md](../02_governance_templates/load-measurement-package-template.md)):
un maestro con las reglas innegociables (solo lectura, no imprimir secretos, «sin lectura» nunca se rellena
con 0, los promedios no son picos), una tabla de hipótesis (qué medir, con qué herramienta, «se confirma
si…»), scripts de solo lectura, consultas con «cómo leer el resultado» y una plantilla de resultados. Las
pruebas de carga sintéticas solo en un ambiente de pruebas con autorización expresa y condiciones de parada.
Las conclusiones de infraestructura siguen
[infrastructure-evaluation-template.md](../02_governance_templates/infrastructure-evaluation-template.md).

## Trabajo largo en segundo plano con ventana de estado

Cuando una acción supera el tope de respuesta del perímetro de red:

- El umbral para pasar a segundo plano es configurable por ambiente y lo decide el servidor.
- El servidor responde 202 con un id de corrida; si hay una corrida activa de lo mismo, la reutiliza.
- Una tabla de corridas con estado y latido; cierre automático de corridas huérfanas.
- La interfaz muestra fases y un informe completo al fallar, y se reanuda tras recargar.
- Ruta de reversa: un parámetro fuerza el modo síncrono mientras se repara el proceso.
- Compatibilidad entre API y SPA en cualquier orden de despliegue; opt-in hasta validar.

Detalle del patrón en `../03_architecture_patterns/background-jobs-heartbeat.md`.

## Fallo intermitente: N corridas contra N corridas

Ante una prueba que falla a veces, no culpes al cambio con una corrida. Repite la suite N veces en el mismo
entorno sobre la **rama base** y N sobre la **rama del cambio** y compara (p. ej. 10 corridas de la base con
0 fallos contra 10 de la rama con 4), y bisecta por archivo. Un script que repite la suite dentro del mismo
contenedor lo hace rápido.

## Verificación

- Cada cifra del informe trae método, métrica, rango y entorno.
- Las comparaciones alternan versiones o repiten en orden invertido.
- La métrica estable respalda la decisión; el tiempo de reloj se publica como rango.
- Lo no medido dice «sin medir».

## Errores frecuentes

- Optimizar la base sin perfilar.
- Afirmar una latencia sin cronómetro.
- Una sola ronda, o medir en un portátil y proyectar al ambiente sin calibrar.
- Una carga de prueba más grande o más chica que la real sin decirlo.
- Perfilar dentro de un contenedor de un ambiente compartido.
- Medir con una identidad ajena: para algo que requiere identidad, pide una captura de la petición real o
  lee logs.

## Checklist

- [ ] Reproducido en local con copia saneada; sin procesos extra en ambientes compartidos.
- [ ] Perfil con tabla parte, porcentaje y causa; métrica estable elegida.
- [ ] Versiones comparadas alternadas o en orden invertido.
- [ ] Rango publicado; afirmaciones no medidas retiradas.
- [ ] Factor entre máquinas calibrado; carga con forma real.
- [ ] Banco de equivalencia antes de aplicar la optimización.
- [ ] Verificación posterior en el ambiente con el mismo caso.

## Relacionado

- [equivalence-testing.md](equivalence-testing.md)
- [production-incident-diagnosis.md](production-incident-diagnosis.md)
- [test-data-and-environments.md](test-data-and-environments.md)
- [load-measurement-package-template.md](../02_governance_templates/load-measurement-package-template.md)
- [infrastructure-evaluation-template.md](../02_governance_templates/infrastructure-evaluation-template.md)
- `../03_architecture_patterns/background-jobs-heartbeat.md`
- `../03_architecture_patterns/limited-machine-discipline.md`
- `../00_philosophy/honest-reporting-and-verification.md`
