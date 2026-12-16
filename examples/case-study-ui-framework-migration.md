# Caso E: migración de un framework de interfaz validada contra la versión vigente

> Caso de estudio **anonimizado**. Los nombres, el dominio de negocio, las organizaciones, los hosts y las cifras identificadoras se omitieron o se generalizaron; tampoco se nombran bibliotecas ni versiones. Ver [`README.md`](../README.md) para el criterio de anonimización. Es un caso sobre cómo comparar dos versiones de una interfaz sin depender de la vista; se apoya en la forma de promoción descrita en el [Caso D](case-study-environment-promotion-ecosystem.md).

## La forma del proyecto

- Una **SPA** de gestión con decenas de pantallas (listas, detalles, modales, importaciones, reportes) y una API detrás.
- La migración atravesaba **varias versiones mayores** del framework de interfaz y de su entorno de ejecución, además de un **cambio de biblioteca de componentes**. No había paso intermedio seguro: era un salto grande.
- Dos ambientes disponibles: **desarrollo**, donde se desplegaría la versión nueva, y **staging**, que seguía con la versión vigente. Eso permitió comparar las dos versiones con los mismos datos y la misma sesión.
- La persona dueña del producto revisaba en otra sesión y en otra rama; el trabajo tenía que estar documentado de forma que se pudiera revisar sin el chat.
- Un equipo muy pequeño y un asistente LLM con acceso a un navegador automatizado.

## Los retos reales

### Estrategia de ramas y documentación primero

El trabajo se partió en tres ramas con propósito distinto. Una rama de **discovery** guardó el análisis (fases, spike técnico, riesgos, decisiones del dueño) y se dejó en un PR sin fusionar para revisión. Una rama de **migración** contenía el cambio de código y la preparación de la suite de pruebas. Una rama de **correcciones visuales**, posterior, reunió lo que salió de las comparaciones. La persona dueña pidió que el discovery estuviera «completamente documentado»: la plantilla de [discovery](../docs/02_governance_templates/discovery-template.md) y la etapa descrita en [`discovery-stage`](../docs/04_workflows/discovery-stage.md) existen por esa razón.

### Un plan de pruebas comparativo integrado

Antes de mirar pantallas se escribió un **plan integrado de pruebas comparativas**: una matriz de pantallas (lista, detalle, modales, estados vacío y de error) por rol de usuario, con los mismos datos en ambos ambientes y los tres tipos de sesión que tenía el producto. El plan se ejecutaba por **pasadas**, no por pantalla aislada, y cada pasada tenía su documento de resultados. Las plantillas están en [`integrated-comparison-test-plan-template`](../docs/02_governance_templates/integrated-comparison-test-plan-template.md) y [`integrated-comparison-test-results-template`](../docs/02_governance_templates/integrated-comparison-test-results-template.md).

Antes de nada se probó que el **backend era idéntico** entre ambos ambientes: la comparación de ramas de la API daba cero commits de diferencia. Así, cualquier discrepancia sería de la interfaz y no del servicio.

### Medir estilos computados en lugar de mirar capturas

Las primeras comparaciones se hicieron con capturas escaladas al 55-60 % para que cupieran lado a lado. Eso llevó a malinterpretar botones y espaciados. El método que funcionó fue:

1. Para cada pantalla, misma sesión y mismos datos en ambos ambientes.
2. Un script lee con JavaScript los **estilos computados** (tamaño, color, espaciado, fuente) de los mismos elementos y los compara como números.
3. Las diferencias numéricas son hallazgos; las capturas quedan como apoyo.
4. Para validar un arreglo antes de desplegar, se **inyecta el CSS candidato** en la página del ambiente nuevo y se vuelve a medir.
5. Se documenta qué se verificó solo por código y qué se vio a ojo.

El procedimiento está en [`ui-parity-testing`](../docs/04_workflows/ui-parity-testing.md) y la [revisión visual](../docs/02_governance_templates/visual-review-template.md).

### Hallazgos clasificados

Cada diferencia se clasificó en una de cuatro categorías: **Defecto**, **Regresión visual**, **Diferencia esperada** (propia de la biblioteca nueva) o **Mejora**. Solo las diferencias que **mejoran** el comportamiento original se aceptan; el resto se corrige «a como estaba». La persona dueña decidía en la reunión de hallazgos, no el asistente: una diferencia de color en un estado hover se aceptó como mejora por contraste; un espaciado que desalineaba un formulario no.

### Un solo paquete de correcciones, una Task por hallazgo

En lugar de corregir hallazgo por hallazgo, se juntaron todos en **un Bug con una Task por hallazgo** y se corrigieron en un solo PR. Esto redujo revisiones, ramas cruzadas y despliegues intermedios. Las correcciones se validaban antes con la inyección de CSS. Mira [`acceptance-testing-pre-production`](../docs/04_workflows/acceptance-testing-pre-production.md).

### Rondas sucesivas hasta cerrar

Hubo **tres rondas** de comparación. La primera encontró diferencias gruesas (tamaños de botones, altura de filas, un modal fuera de lugar). La segunda, tras el paquete de correcciones, encontró residuos que la primera tapaba. La tercera confirmó que no quedaban diferencias de la lista. Las **pruebas funcionales profundas** se pospusieron hasta que lo visual estaba correcto: si no, se mezclaban fallas de estilo con fallas de comportamiento.

### Qué se pudo y qué no se pudo verificar

El informe final separó tres niveles: lo **medido** con estilos computados y red, lo **visto a ojo** y lo **no ejecutado** (casos con datos que el ambiente de desarrollo no tenía, o flujos que dependían de sistemas externos). Lo no ejecutado se declaró y el riesgo lo aceptó la persona dueña. Una pantalla con miles de filas, que se congelaba, necesitó además una investigación aparte: se capturó el perfil de memoria del navegador, se aisló por bisección entre cuerpo de tabla, listener de scroll y plantilla, y el arreglo (scroll virtual con altura de fila fija sobre un umbral) se probó con volumen real antes de proponerlo. La persona dueña aceptó el scroll virtual con la condición de que las filas largas se acortaran con detalle bajo demanda. Mira [`performance-investigation`](../docs/04_workflows/performance-investigation.md).

### Trampas de la automatización del navegador

- La sesión caduca a mitad de tarea: el asistente **no inicia sesión por la persona**; avisa y espera.
- Los ids de pestaña cambian: se consulta el contexto de pestañas antes de actuar.
- Una tabla enorme congela la pestaña, a veces las demás: se cierra y se abre otra.
- Una llamada de más de unos 45 segundos choca con el límite del protocolo: se sondea en llamadas cortas.
- Un JavaScript asíncrono devuelve un objeto vacío: se guarda el resultado en una variable global y se lee después.
- Se bloquea la salida que parece un token o una cadena de consulta: se devuelven campos simples.
- Los avisos desaparecen rápido: se disparan y miden en la misma llamada.
- Las capturas llegan a medio pintar tras abrir un modal: se espera y se repite.
- Las coordenadas de una captura escalada no coinciden con el viewport: se usan referencias de elemento, no píxeles.
- El historial de red de una pestaña es acumulado: se prueba en pestaña nueva.

La regla común: el hecho visual se confirma con una medición del DOM, los estilos o la red; una captura es apoyo.

## Lo que se aplicó del framework

1. [Etapa de discovery](../docs/04_workflows/discovery-stage.md) y [plantilla](../docs/02_governance_templates/discovery-template.md).
2. [Paridad de interfaz](../docs/04_workflows/ui-parity-testing.md) con las plantillas de plan y resultados [integradas](../docs/02_governance_templates/integrated-comparison-test-plan-template.md).
3. [Pruebas de aceptación](../docs/04_workflows/acceptance-testing-pre-production.md): clasificación y paquete único de correcciones.
4. [Investigación de rendimiento](../docs/04_workflows/performance-investigation.md).
5. [Reglas de diseño como código](../docs/03_architecture_patterns/ui-design-rules-as-code.md), porque el linter sirve para no reintroducir defectos tras la migración.
6. El skill [`ui-parity-validation`](../skills/ui-parity-validation/SKILL.md).
7. [Catálogo de incidentes](../docs/05_reference/incident-catalog.md): síntomas de verificación visual en el área de frontend y UI.

## La lección meta

En una migración grande el costo no está en el cambio de código sino en saber **qué cambió de verdad**. Mirar capturas produce discusiones; medir produce listas. La decisión de qué diferencia se acepta como mejora es del dueño y se toma sobre números. El asistente aporta la matriz, las mediciones y el registro de lo que no pudo verificar; no decide el criterio.
