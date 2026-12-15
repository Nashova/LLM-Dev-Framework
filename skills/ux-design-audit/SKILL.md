---
name: ux-design-audit
description: Usar al disenar, revisar o auditar la usabilidad, textos, diseno visual o layout de una interfaz web, movil o de escritorio — elimina jerga tecnica, evita estetica generica de IA, previene scrolls anidados y exige verificacion visual real.
---

# Auditoría integral de usabilidad, lenguaje natural y diseño visual

## Cuándo se activa

- Al diseñar o rediseñar una aplicación con interfaz web, móvil o de escritorio.
- Cuando el usuario reporta que la interfaz "parece hecha con IA", se ve amontonada, tiene demasiados scrolls, muestra textos técnicos o cuesta entender cómo usarla.
- Antes de cerrar un cambio visual relevante en cualquier SPA, app de escritorio o portal móvil.

## Cuándo NO usarla

- En APIs sin interfaz, scripts CLI o librerías internas sin vistas ni textos orientados al usuario final.

## Ejes obligatorios de auditoría

Sigue `docs/03_architecture_patterns/human-crafted-ui-and-plain-copy.md` y `docs/03_architecture_patterns/strict-ui-layout-boundaries.md`:

1. **Copywriting cotidiano (cero jerga técnica)**
   - Revisa etiquetas, botones, tooltips, placeholders, estados vacíos y mensajes de error.
   - Elimina acrónimos o tecnicismos expuestos al usuario final (`HTTP`, `JSON`, `API`, `cache`, `metadata`, `DPI`, `SSID`, `OCR`, codecs, extensiones crudas o `String(err)`).
   - Todo error debe explicar en una frase humana qué ocurrió y qué acción puede intentar la persona.

2. **Identidad visual natural (sin clichés de IA)**
   - Sustituye gradientes neón genéricos y fondos oscuros por defecto por una paleta cohesiva y acotada con intención de marca/producto.
   - Reemplaza emojis decorativos en botones, pestañas y títulos por iconografía SVG monocromática consistente.
   - Aplica jerarquía tipográfica clara y números tabulares (`tabular-nums`) para duraciones, precios y contadores.

3. **Simplicidad y revelación progresiva**
   - Mantén visible solo la tarea principal; mueve filtros secundarios, métricas auxiliares o configuración avanzada detrás de controles explícitos colapsables.
   - Exige confirmación inline de dos pasos para operaciones masivas o destructivas.

4. **Layout sin scrolls anidados ni recortes**
   - Verifica que en vistas tipo consola o bandeja de mensajes el shell externo use altura fija de viewport (`100dvh`/`h-screen` con `overflow: hidden`) y cada panel independiente haga scroll interno (`min-h-0 overflow-y-auto`), sin scrollbar global de página compitiendo con scrolls internos.

5. **Ergonomía táctil y verificación visual real**
   - En pantallas móviles o táctiles, elimina la dependencia de hover tooltips o símbolos crípticos (`±`).
   - Verifica la interfaz **renderizada en navegador real** (ancho de escritorio y ancho móvil) antes de reportar el cambio como terminado.

## Checklist de salida

- [ ] Cero jerga técnica o errores crudos visibles al usuario.
- [ ] Cero emojis usados como íconos de control; iconografía SVG uniforme y paleta natural coherente.
- [ ] Cero scroll global compitiendo con scrolls internos; sin tarjetas recortadas ni texto truncado.
- [ ] Inspección visual realizada en vivo en escritorio y móvil tras el último ajuste.
