# Patrón: interfaz diseñada para humanos, estética natural y lenguaje cotidiano

Aplica a cualquier aplicación con interfaz de usuario (web, escritorio o móvil), en especial cuando la operan personas no técnicas o en contextos de uso rápido/en vivo.

## El problema

Cuando un agente de IA diseña una interfaz o redacta textos desde cero sin restricciones explícitas, tiende a producir tres defectos sistemáticos:

1. **Estética genérica "hecha con IA"**: fondos oscuros genéricos con gradientes neón morado/rosa/cian, decenas de emojis Unicode repetidos en cada botón/pestaña/encabezado como sustituto de iconografía, e imágenes o logotipos 3D plásticos que se perciben artificiales.
2. **Fuga de jerga técnica al usuario final**: botones, alertas, ayudas o placeholders muestran nombres de librerías, codecs, protocolos, formatos o excepciones crudas (`FFmpeg`, `yt-dlp`, `DPI`, `SSID`, `OCR`, `kbps`, `JSON`, `HTTP`, `cache`, `metadata`, `String(err)`). Para una persona no técnica, eso vuelve opaca o intimidante una acción simple.
3. **Sobrecarga visual y ergonomía pobre en móvil**: barras superiores saturadas con 20 controles simultáneos, formularios que exponen campos avanzados por defecto y botones en interfaces táctiles que dependen de tooltips hover o símbolos crípticos (`±`).

## El patrón: lenguaje humano, sobriedad visual y verificación en pantalla real

1. **Lenguaje cotidiano en cada superficie visible**: cero jerga de ingeniería, acrónimos de protocolo o mensajes de excepción sin traducir en botones, estados, diálogos o avisos. Todo mensaje de error debe explicar **qué pasó** y **qué puede hacer la persona**, nunca el stacktrace o código interno.
2. **Identidad visual sobria y propia del dominio**: elegir una paleta acotada e inspirada en el mundo físico del producto (p. ej. estudio acústico, taller, cuaderno de papel), usar un kit uniforme de íconos SVG monocromáticos en vez de emojis decorativos y aplicar números tabulares en contadores y relojes para evitar vibración visual.
3. **Revelación progresiva y confirmaciones seguras**: mostrar primero la acción principal; agrupar filtros secundarios o ajustes avanzados tras controles explícitos (*Más filtros*, detalles colapsables) y proteger acciones masivas o destructivas con confirmaciones inline en dos pasos.
4. **Ergonomía táctil explícita**: en vistas móviles nunca depender de `title` ni de símbolos ambiguos; etiquetar acciones claras (*Subir tono*, *Bajar tono*) y respetar áreas táctiles cómodas.
5. **Verificación visual obligatoria**: un cambio de interfaz no termina cuando compila sin errores — hay que inspeccionarlo renderizado en navegador real (escritorio y móvil) buscando contrastes pobres, texto truncado, superposiciones o barras de desplazamiento duplicadas.

## Regla práctica

- Prohibido usar emojis en botones operativos, pestañas o títulos de control; reemplazarlos por SVG monocromáticos consistentes.
- Auditar cada cadena visible de UI buscando acrónimos técnicos (`HTTP`, `JSON`, `API`, `cache`, `metadata`, nombres de binarios/librerías o extensiones crudas) y reescribirlas en lenguaje natural.
- Antes de mostrar campos opcionales o avanzados en una pantalla principal, evaluar si deben ir colapsados bajo revelación progresiva.
- Validar visualmente todo rediseño o vista nueva en al menos un viewport de escritorio y uno móvil.

## Ejemplo real (caso anónimo)

Una aplicación multimedia con portal web móvil para invitados acumuló más de 40 emojis como íconos, gradientes neón morado/cian, controles de ajuste técnico expuestos en portada y textos como error crudo en pantalla o menciones a herramientas de extracción de audio/video. Al reemplazar la paleta por tonos cálidos de estudio, unificar la iconografía en SVG, ocultar filtros secundarios tras un botón colapsable y reescribir el copy completo en lenguaje cotidiano con verificación visual en navegador (escritorio y móvil), el sistema pasó de percibirse como prototipo técnico a una herramienta operable en segundos sin explicación previa.

## Checklist corto

- [ ] ¿Todos los textos visibles (botones, estados, vacíos, errores) están libres de jerga técnica y excepciones crudas?
- [ ] ¿Se evitó el uso de emojis como íconos de interfaz, usando iconografía SVG uniforme y una paleta coherente?
- [ ] ¿Los filtros o ajustes secundarios están bajo revelación progresiva en lugar de saturar la vista principal?
- [ ] ¿Los controles táctiles en móvil son autoexplicativos sin depender de tooltips hover?
- [ ] ¿Se verificó la interfaz renderizada en vivo (escritorio y móvil) después del último ajuste visual?
