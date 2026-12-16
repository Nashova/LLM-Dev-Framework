# Flujo: pruebas de paridad de interfaz entre una versión nueva y la vigente

Cómo validar una versión nueva del cliente (típicamente tras migrar el framework o la librería de
componentes de UI) contra la versión vigente, pantalla por pantalla, con mediciones y no con impresiones.
Incluye también cómo revisar visualmente una pantalla nueva.

## Propósito

Demostrar que la versión nueva se comporta y se ve como la actual, salvo diferencias decididas. Toda
diferencia queda clasificada, medida y con un responsable. El método se apoya en tres ideas: el backend es
idéntico, se compara con números (estilos computados, red, consola) y las correcciones se validan en vivo
antes de escribirlas en el código.

## Cuándo aplica

- Migración de un framework de UI o de su librería de componentes (salto de varias versiones mayores).
- Cambios masivos de tema, de librería de estilos o de estructura de layout.
- Revisión de una pantalla nueva contra una pantalla de referencia.

## Precondiciones

- Dos ambientes accesibles: la versión nueva (desarrollo) y la vigente (staging), con la versión desplegada
  verificada en ambos lados.
- Las mismas credenciales de prueba, el mismo navegador y los mismos tamaños de ventana (p. ej. 1440x900,
  1100x700, 768 y móvil).
- Los **tres tipos de sesión** del producto disponibles (p. ej. interno, autoservicio externo, interno con
  perfil externo), porque la sesión determina menús, permisos y carga de datos.
- Plantillas: [integrated-comparison-test-plan-template.md](../02_governance_templates/integrated-comparison-test-plan-template.md),
  [integrated-comparison-test-results-template.md](../02_governance_templates/integrated-comparison-test-results-template.md)
  y [visual-review-template.md](../02_governance_templates/visual-review-template.md).

## Pasos

1. **Prueba que el backend es idéntico.** Un script de diff entre las ramas del backend de ambos ambientes
   debe dar 0 commits de diferencia. Así toda diferencia observada se atribuye a la migración del cliente.
2. **Prepara la comparación.** Los datos difieren entre ambientes: se compara **comportamiento y
   apariencia**, no cifras. Registra versiones, sesiones y tamaños.
3. **Define la matriz.** Rutas y diálogos principales (decenas) y, por cada una: consola (códigos de error
   propios del framework nuevo), red (mismas llamadas, mismos códigos y cargas útiles) y funcional.
   Repite cada flujo con los tres tipos de sesión.
4. **Sondea estilos computados lado a lado.** Con una función de lectura en la consola de cada ambiente,
   extrae `getComputedStyle` de los elementos clave (tamaño, color, espaciado, tipografía) y compara en una
   tabla `elemento | propiedad | vigente | nueva`. No mires capturas reducidas: una captura escalada al
   55 % llevó a malinterpretar botones.
5. **Toma capturas solo del panel** (sin datos reales ni pantalla completa) para lo que no se puede medir.
6. **Valida la regla CSS inyectándola en vivo** en la versión nueva y vuelve a medir **antes** de escribirla
   en el código. Evita ciclos de PR por prueba y error y ciclos de despliegue lentos.
7. **Clasifica cada diferencia:**

   | Clase | Significado | Acción |
   |-------|-------------|--------|
   | Defecto | Algo no funciona | Corregir |
   | Regresión visual | Se ve distinto sin razón | Corregir «a como estaba» |
   | Esperada | Consecuencia del framework o de una mejora acordada | Documentar con la causa |
   | Mejora | Se ve mejor | Anotar; no bloquea |

   Aceptable: solo lo que mejora el comportamiento original o es inherente a la librería nueva y el dueño
   decide dejarlo (se registra como decisión).
8. **Registra cada defecto** como una Task bajo el work item de la migración, con archivo:línea de la causa
   probable, horas y PR. Los hallazgos de toda la ronda se juntan en **un solo PR** con una Task por
   hallazgo.
9. **Pasadas sucesivas.** Primero lo visual; las pruebas profundas (funcionales) solo cuando lo visual
   está correcto. Cada pasada actualiza el documento de resultados, lista los «sin diferencias» para no
   repetirlos y deja pendiente lo no ejecutado de la matriz.
10. **Criterio de salida:** cero defectos funcionales abiertos y todas las diferencias visuales clasificadas
    con decisión.

## Un solo PR para todos los hallazgos: cuándo sí y cuándo no

Sí: una ronda declarada de pruebas integrales. Menos PR, menos revisión, menos riesgo de ramas cruzadas, y
los hallazgos pequeños comparten pruebas. No: un hotfix urgente (un PR, tres promociones) o un hallazgo que
bloquea el despliegue y no puede esperar al resto.

## Falsos positivos y negativos

- Diferencias de 1 px en el alto de un encabezado de tabla y filas vacías que dependen de los datos: no son
  defectos si la medición muestra que provienen de la librería o de datos distintos.
- Los toasts desaparecen rápido: dispáralos y mídelos en la misma llamada.
- `innerText` no incluye el valor de los inputs; los inputs de archivo ocultos aparecen tras pulsar la
  acción de importar.
- Una captura puede llegar con un fotograma de retraso o a medio pintar tras abrir un modal: espera 2 s o
  toma dos seguidas.
- Las coordenadas de una captura escalada no coinciden con el viewport: usa referencias de elemento, no
  píxeles. Un clic por coordenadas que «no hizo nada» se confirma con la petición de red.
- El historial de red de una pestaña es acumulado: prueba en una pestaña nueva.
- Un arnés con datos simulados no reproduce lo que ve el usuario. Si el arnés dice que está bien y el
  usuario ve el defecto, el arnés es sospechoso.
- Estados que no se pueden provocar de forma segura (un error de servidor, una condición destructiva) se
  declaran **«no verificados»**, no «sin diferencias».

## Trampas del navegador automatizado

- La sesión expira a mitad de la tarea. **No inicies sesión por la persona**: avisa y espera a que ella
  inicie sesión; no hagas clic en iniciar sesión ni toques el formulario de login.
- Los ids de pestaña cambian: consulta el contexto de pestañas antes de actuar.
- Las tablas enormes congelan la pestaña: ciérrala y abre otra.
- Una llamada de herramienta de más de unos 45 s choca con el timeout del protocolo: sondea en llamadas
  cortas.
- El JavaScript asíncrono que devuelve `{}`: guarda el resultado en una variable global de la ventana y lee
  después. Se bloquea la salida con forma de token o de query string: devuelve campos simples.
- Un `select` rellenado con la herramienta de formularios puede guardar el valor equivocado: verifica el
  valor persistido en la base.
- No adivines endpoints: obtén la ruta de una captura real.
- Nunca reutilices el token de otra persona ni imprimas tokens.

## Una medición de interfaz tiene que cuadrar aritméticamente

Con scroll virtual la tabla «rebotaba» al final. Se midió: alto de fila declarado 40 px, real 53,6 px;
espaciador esperado unos 82 000 px frente a unos 110 000 reales. La corrección fijó **un único valor de alto
de fila** que alimenta el componente y el CSS, y la prueba comprueba que cada fila mide ese valor, que el
espaciador es un múltiplo exacto (`espaciador = N × alto de fila`) y que una fila con contenido enorme no
crece. Si una celda suma relleno y borde (6,6 px), un contenedor que parecía suficiente no cabe por
décimas. Si los números no cuadran, la medición o el diagnóstico están mal.

## Revisión visual de una pantalla nueva

Tabla de ramas y commits revisados; decisiones al cerrar brechas; qué se vio por tipo de sesión; hallazgos
numerados con estado (corregido, decidido, pendiente); cómo reproducir (incluidas las trampas del equipo,
p. ej. poca RAM para levantar todo); y la decisión sobre cualquier rol temporal. Compara contra una pantalla
de referencia ya conforme, no contra la memoria.

## Verificación

- El resultado trae medición o captura por fila; las «esperadas» citan la causa del framework.
- El backend idéntico está probado (0 commits de diferencia).
- Las tres sesiones están cubiertas o declaradas «no verificadas».
- Cada defecto tiene Task, PR y horas; las diferencias dejadas tienen decisión del dueño.

## Ejemplo real (migración de UI)

Una migración de varias versiones mayores del framework y de la librería de componentes se validó contra el
ambiente vigente en tres pasadas. Las diferencias numéricas halladas (alto de selects, peso de fuente de los
mensajes, color del menú activo, tamaño del botón de filtro) se validaron inyectando CSS en vivo y se
corrigieron en un solo paquete con una Task por hallazgo; una pasada posterior de estilos computados sobre
las pantallas principales no halló diferencias reales. Lo visual no verificado a ojo se declaró.

## Errores frecuentes

- Comparar capturas reducidas o confiar en un arnés en lugar de medir.
- Escribir el CSS en el código sin validarlo antes en vivo.
- Corregir hallazgo por hallazgo en PR separados durante la ronda.
- Mezclar pruebas profundas con pasadas visuales antes de cerrar lo visual.
- Llamar «sin diferencias» a un estado que no se pudo provocar.

## Checklist

- [ ] Backend idéntico probado con diff de ramas.
- [ ] Versiones desplegadas verificadas; mismas credenciales, navegador y tamaños.
- [ ] Matriz con consola, red y funcional para los tres tipos de sesión.
- [ ] Estilos computados medidos y comparados; CSS validado en vivo.
- [ ] Clasificación Defecto, Regresión visual, Esperada o Mejora en cada diferencia.
- [ ] Un PR con todos los hallazgos y una Task por hallazgo.
- [ ] «No verificado» declarado donde no se pudo provocar el estado.

## Relacionado

- [integrated-comparison-test-plan-template.md](../02_governance_templates/integrated-comparison-test-plan-template.md)
- [integrated-comparison-test-results-template.md](../02_governance_templates/integrated-comparison-test-results-template.md)
- [visual-review-template.md](../02_governance_templates/visual-review-template.md)
- [acceptance-testing-pre-production.md](acceptance-testing-pre-production.md)
- `../03_architecture_patterns/ui-design-rules-as-code.md`
- `../03_architecture_patterns/strict-ui-layout-boundaries.md`
- `../../examples/case-study-ui-framework-migration.md`
- `../../skills/ui-parity-validation/SKILL.md`
