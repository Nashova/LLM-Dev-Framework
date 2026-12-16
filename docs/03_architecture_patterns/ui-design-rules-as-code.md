# Patrón: reglas de diseño de interfaz verificables como código

Aplica a una SPA con una librería de componentes y utilidades CSS, construida en gran parte por sesiones de LLM. Recoge las trampas de interfaz que producen defectos sin errores de build, y propone convertir cada decisión verificable en una regla del linter de [ratchet-linter-baseline.md](ratchet-linter-baseline.md). Complementa [strict-ui-layout-boundaries.md](strict-ui-layout-boundaries.md) (estructura de scroll y contenedores) y [standardized-loading-framework.md](standardized-loading-framework.md) (estados de carga).

## El problema

Un LLM genera CSS plausible: clases que «suenan bien» pero no existen, un color que coincide con el fondo del tema oscuro, un modal posicionado respecto al ancestro equivocado. Nada de eso rompe el build ni muestra un error; solo se ve mal. Un módulo se rehízo cuatro veces en 48 horas por reglas ya escritas que nadie había leído. La decisión que se repite es una regla de linter, no un párrafo más.

## Trampas que generan los LLM

1. **Token de tema inexistente.** Las utilidades CSS solo se generan si el token existe en el tema. Una clase como «texto secundario» que nadie definió no falla el build ni se pinta. Verifica que el token **existe** en la hoja de estilos (en el caso real eran solo ocho: fondo, superficie, primario, primario hover, acento, texto, texto atenuado, borde). Una regla global con `!important` también «pisaba» el diseño.
2. **Hex fijo que coincide con el fondo del tema oscuro** y queda ilegible en el claro. Cero colores fijos y cero gradientes; solo tokens. Si una decisión revierte un estilo (los gradientes de texto), regístrala con fecha como regla.
3. **`position: fixed` bajo un ancestro con `transform`.** La librería de animación deja un `transform` residual en línea incluso en reposo, y el ancestro pasa a ser el bloque contenedor. Todo `position: fixed` va en un `ModalPortal`; no pongas un `createPortal` crudo como hijo directo de `AnimatePresence`.
4. **Modal con `return null`.** Quedaba un telón fantasma montado que bloqueaba los clics. Renderiza siempre `<AnimatePresence>` y condiciona con `{isOpen && ...}`.
5. **`AnimatePresence mode="wait"`** deja la pantalla en blanco si la clave cambia por causa automática poco después del montaje. Apareció en tres sitios; usa un crossfade simultáneo. Diagnostica con un `console.log` temporal.
6. **Ancho de flex sin `min-w-0`.** Una tabla de 35 columnas generó una columna de 4,228 px en una vista de 1,000 px. Pon `min-w-0` en los hijos `flex-1` con tablas anchas, y en dos niveles en las tarjetas de nombre más botones.
7. **Altura fija `calc(100vh-...)`** en el contenedor raíz. Usa `h-full min-h-0` dentro del contenedor con scroll declarado; no hay scroll global.
8. **`<th>` sin alineación** (el navegador centra) y **encabezado fijo con fondo translúcido**: debe ser opaco y distinto del contenedor.
9. **Llamada del cliente HTTP sin el prefijo `/api/`.** Con `baseURL` vacío a propósito, sin el prefijo la SPA devuelve `index.html` con 200 y el error es invisible.

## Reglas de pantalla que se verifican

- Contenedor raíz canónico: `h-full min-h-0 flex flex-col space-y-4 bg-background`, sin padding en la raíz.
- Cargas grandes con `SkeletonTable`/`SkeletonCards`/`SkeletonForm`/`SkeletonBlock`; una acción puntual lleva spinner en el botón; las operaciones largas usan un bloqueador de pantalla.
- Tablas de más de cinco columnas con encabezados inteligentes (orden más filtro de texto por columna). Orden de aplicación: búsqueda global, selectores, interruptores, filtros por columna y el orden al final; los nulos al final.
- Selectores ordenados alfabéticamente; los botones de acción dentro de la barra de pestañas (`forwardRef` más `useImperativeHandle`); el hook de acciones del módulo limpia siempre al desmontar.
- Estados vacíos con la marca de agua obligatoria (ejemplo de un requisito transversal que un linter puede comprobar).
- Fechas: los valores UTC ingenuos llegan sin `Z`; añade `Z` solo si no hay zona. Los filtros de texto pasan por un único ayudante que recorta espacios. Actualización optimista de fila; oculta, no deshabilites.

## Decisiones de layout cerradas

Una lista corta de decisiones que no se vuelven a discutir: menú lateral colapsable, panel de ayuda anclado, buscador de módulos tipo combobox, migas con desplegable en lugar de barras de pestañas, tema claro por omisión, ninguna ruta `/` escrita a mano (una sola utilidad la define). Revisa los diseños a 1280x720, 800x600 y 375x812.

## Cómo se mantiene

- **Copiar de una pantalla de referencia viva**, no de memoria (regla 2 de [module-independence-and-3d-mapping.md](module-independence-and-3d-mapping.md)); un índice de patrones resueltos con archivo y rango de líneas permite una lectura acotada.
- Cada regla verificable pasa al linter. Los 12 tipos de regla se describen en la sección correspondiente de [ratchet-linter-baseline.md](ratchet-linter-baseline.md).
- **Barrido de documentos tras cambiar una decisión:** busca guías contradictorias; el linter vence a la prosa.

## Ejemplo real (caso A)

Una sesión creó una tabla con `text-text-secondary`, una clase inexistente. El build pasó, el texto salió con el color heredado y nadie lo notó hasta una revisión visual semanas después. Se añadió la regla «token de tema inexistente», que lee los tokens válidos del bloque de tema en cada corrida. En la misma pasada el linter encontró 70 violaciones antiguas en 20 archivos, que se limpiaron al día siguiente.

## Receta para agregar una regla

1. Describe el defecto con un ejemplo real y un enlace a su post-mortem.
2. Escribe el patrón (regex) y los globs de archivos donde aplica; prueba contra el código vivo con `--no-baseline`.
3. Revisa los falsos positivos: si hay muchos, empieza como `warn`.
4. Congela la deuda existente con `--freeze` o límpiala en el mismo cambio.
5. Documenta la regla en la guía de estilos con su identificador, para que una sesión sepa qué la disparó.

## Qué verificar a ojo todavía

El linter no ve contraste real, espaciado perceptible ni animaciones. Mantén una revisión visual corta por pantalla nueva a los tres tamaños (1280x720, 800x600, 375x812) y anota en el PR qué se revisó y qué no. Si no pudiste verificar lo visual, dilo.

## Checklist corto

- [ ] ¿Cada clase de color o tamaño existe en el tema (verificado por el linter)?
- [ ] ¿Cero colores fijos y cero gradientes?
- [ ] ¿Todo `position: fixed` está en el portal y los modales nunca devuelven `null`?
- [ ] ¿Los hijos `flex-1` con tablas anchas llevan `min-w-0`?
- [ ] ¿El contenedor raíz es el canónico y no hay scroll global?
- [ ] ¿Cada ruta del cliente HTTP empieza con `/api/`?
- [ ] ¿Las cargas usan skeleton y las tablas grandes encabezados inteligentes?
- [ ] ¿Copié de una pantalla viva y revisé a los tres tamaños?

## Indicadores de que una regla falta

- La misma corrección de estilo aparece por tercera vez en revisiones.
- Una sesión nueva repite un error ya documentado.
- Un reporte de «se ve raro» se resolvió con un cambio mecánico de clase.

Cualquiera de los tres convierte la corrección en una regla del linter.
