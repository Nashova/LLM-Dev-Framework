# Flujo: playbook de módulo o pantalla nueva

Proceso completo, en seis fases, para añadir un módulo o una pantalla a una aplicación con backend, frontend y base de datos propios. Es independiente del stack: las reglas hablan de «el registro de módulos», «el linter de diseño» y «el wrapper de tests», y cada proyecto los nombra a su manera.

## Propósito

Entregar un módulo funcional sin rehacerlo. En un caso real, una pantalla se reescribió cuatro veces en 48 horas por errores que ya estaban escritos en otro documento y que nadie leyó a tiempo: colores fijos en el código, cabeceras de tabla sin alinear, rutas del cliente sin prefijo, modal sin portal, encabezado pegajoso translúcido. Ninguno era difícil. El remedio no fue más prosa: fue concentrar las reglas en un playbook y automatizar la mayoría en un linter.

## Cuándo aplica

- Una pantalla o módulo nuevo, o uno existente modificado de forma sustancial.
- El reemplazo de la implementación de un módulo (mismo código de navegación, componente nuevo).

## Precondiciones

- Un work item con alcance acordado ([traceable-change-flow.md](./traceable-change-flow.md)). Si hay ambigüedad, primero un [Discovery](./discovery-stage.md).
- Las herramientas del flujo instaladas: pre-commit, linter de diseño, wrapper de tests y verificador de despliegue.
- Lectura previa de la [lista de archivos protegidos](../03_architecture_patterns/protected-files-protocol.md) del proyecto.

## Las tres reglas que gobiernan todo

1. **Corre los scripts, no adivines.** Lo que un script verifica cuesta cero tokens.
2. **Copia del archivo de referencia viva, no de tu memoria.** Las clases de estilo que «suenan bien» fallan en silencio; un módulo que «se ve razonable» copiado de memoria puede violar cinco o seis reglas sin que test ni build lo detecten.
3. **La verdad está en el sistema corriendo, no en el documento de diseño.** Nombres de columna, nulabilidad y conteos se consultan a la base real. Ver [verify-external-assumptions.md](../03_architecture_patterns/verify-external-assumptions.md).

## Pasos

### Fase 1: antes de escribir una línea (cero tokens)

1. **Sincroniza con el remoto** (`git pull` o actualizar la rama). Varias personas y agentes trabajan a la vez; empezar sobre una rama atrasada produce conflictos, migraciones divergentes y trabajo ajeno perdido cuando un despliegue sincroniza con borrado.
2. **¿Algún archivo que vas a tocar está protegido?** Solo se añaden líneas de registro (un import, una ruta, una entrada en el registro de módulos). Nunca se elimina ni reordena lo existente.
3. **¿Reemplazas un módulo?** El código viejo se borra en el mismo commit (ver más abajo).
4. **¿Toca una tabla externa?** Lee completa la guía de datos externos del proyecto y su referencia de integración.
5. **¿Toca el schema propio?** Migración, nunca el script de inicialización.
6. **¿Necesitas el estado o los pendientes de un módulo?** Consulta el tracker por línea de comandos; no hagas un barrido del repositorio.
7. **Rama y contexto.** Verifica la rama actual antes de cualquier cambio estructural. Si piden empezar un segundo módulo con otro abierto, **pregunta de forma explícita: «¿terminamos el módulo anterior?»**. Si sí, finalízalo primero; si trabajan en paralelo, guarda o confirma lo pendiente antes de cambiar de rama. Nunca trabajes directo en la rama principal en cambios grandes. El flujo vigente por work item y PR está en [traceable-change-flow.md](./traceable-change-flow.md).

### Fase 2: backend, en este orden

1. Confirma el **esquema real** de cada tabla externa. Paso obligatorio, no «porque lo dice el diseño».
2. Schemas de entrada y salida: todos los campos de actualización son opcionales; en creación, los defaults salen de la distribución real de los datos.
3. Servicio: un archivo por dominio, con una cabecera de reglas numeradas y las trampas del dominio.
4. Router registrado en el punto de entrada; las rutas estáticas van **antes** de las dinámicas.
5. Tests con un doble en memoria del sistema externo, ejecutados con el wrapper de tests (`test -Target <archivo>`).

### Fase 3: frontend, siete pasos

1. Registra el módulo en el registro de módulos con el **mismo código literal** que la base de datos.
2. Cliente de API con cada ruta empezando por `/api/` escrita a mano.
3. Pantalla copiando el layout raíz de la referencia viva (sin relleno en la raíz; espaciado por tarjetas).
4. Todo overlay (modal, drawer, toast) va dentro de un portal.
5. Estados de carga con esqueletos, nunca un indicador central que tape el bloque.
6. Estado vacío con marca de agua.
7. Errores visibles; `console.error` no es un destino.

### Fase 4: verificar antes de desplegar

Corre el pre-commit completo (fines de línea, sintaxis, linter de diseño, aviso de documentación desincronizada) y después el build del frontend. El build **no** detecta clases o tokens inexistentes: eso lo detecta el linter.

### Fase 5: desplegar y comprobar contra datos reales

1. El script de envío corre el pre-commit como primer paso y aborta si falla.
2. Verificador posterior al despliegue, de solo lectura, en tres modos: código ejecutado dentro del contenedor (datos reales), una cadena ASCII dentro del bundle desplegado (confirma que la interfaz llegó), y una ruta del proxy.
3. Comprobar «porque compiló» no es verificar.

### Fase 6: documentar en el mismo commit

| Qué cambió | Dónde se documenta |
|---|---|
| Regla de negocio de un servicio | Manual técnico de módulos |
| Arquitectura, archivo protegido o RBAC | Documento de arquitectura y guía de onboarding para LLM |
| Hito de producto | Changelog |
| Decisión de diseño nueva | Guía de estilos **y**, si es verificable, una regla del linter |
| Incidente de infraestructura | Catálogo de incidentes |
| Hallazgo del dominio (servidores, tablas, procesos) | Base de conocimiento ([knowledge-base-operations.md](./knowledge-base-operations.md)) |
| Cambio de login, layout o navegación | Manuales de usuario ([user-manuals-process.md](./user-manuals-process.md)) |

El pre-commit avisa (no bloquea) si se tocan servicios, modelos o RBAC sin tocar ninguna documentación viva. No ignores ese aviso dos veces seguidas.

## Reglas que se cumplen siempre

### Independencia de módulos

Cada módulo es autónomo: su carpeta de modelos, schemas, servicios, API y tests, y su carpeta y servicio de frontend. Puede **consumir** servicios compartidos pero no modificarlos; puede hablar con otro módulo por API, **nunca** importando sus servicios internos. Si falta funcionalidad compartida, se crea un servicio compartido nuevo y se documenta. Los endpoints y schemas de respuesta son contratos: no se renombran tras el despliegue sin coordinar con el frontend, y los campos nuevos son siempre opcionales. Ver [module-independence-and-3d-mapping.md](../03_architecture_patterns/module-independence-and-3d-mapping.md).

### Mapeo pantalla, endpoint, tabla

Todo proceso documentado se expresa como «se ve en [pantalla] → se procesa en [endpoint] → se guarda en [tabla]». Un proceso sin ese mapeo no existe para quien mantiene el sistema; un código sin documentación es deuda técnica.

### Reemplazar un módulo es borrar el viejo

Servicio, schemas y componentes del módulo anterior se eliminan **en el mismo commit**, tras un `grep` del nombre que confirme que nada los importa. Nada de «por si acaso». En un caso real, el servicio reemplazado tenía su propio helper manual de escape de SQL; se eliminó en el mismo cambio que introdujo parámetros enlazados.

### Cuando algo no está decidido

1. **Precedente.** No inventes una convención en silencio; busca el caso más reciente (historial del módulo más parecido, referencia viva).
2. **Pregunta.** Si es una decisión de negocio (qué columna es la autoritativa, qué ve un rol, qué default aplica), pregunta. Un dato distinto entre dos tablas puede ser una decisión de negocio, no un bug.
3. **Decisión técnica documentada.** Si es técnica y hay un default sensato, tómala, documéntala en el mismo commit y, si es verificable, conviértela en regla del linter.

### Decisiones de layout ya cerradas

Cada decisión cerrada lleva fecha, motivo y, si se puede, una regla de linter. Se cierran para que ningún agente las reabra: un estilo se reintrodujo por desconocer que se había revertido, y un patrón de alta de módulo se reinvestigó cuatro veces. Lo no decidido sigue el árbol anterior. Ejemplos de decisiones cerradas de este tipo:

- Overlays en un portal, por el `transform` residual que dejan las animaciones y rompe `position: fixed`.
- Solo existen los tokens de color del tema; se agrega al tema en lugar de inventar nombres.
- Tabla con contenedor, encabezado opaco y pegajoso, columnas alineadas explícitamente, scroll interno y cabeceras inteligentes con más de cinco columnas.
- Contenedor raíz sin relleno ni alturas calculadas.
- Selectores de catálogo ordenados alfabéticamente en el frontend.
- Navegación por ruta con selector desplegable, sin barras de pestañas.
- Sin gradientes; un único color de acento.
- Rutas del API con prefijo escrito a mano; los errores nunca se tragan.
- Una función nueva para un tipo de usuario se prueba con **todos** los tipos de sesión.

Las reglas verificables viven en [ui-design-rules-as-code.md](../03_architecture_patterns/ui-design-rules-as-code.md) y [strict-ui-layout-boundaries.md](../03_architecture_patterns/strict-ui-layout-boundaries.md).

## Qué verifica cada script

| Script | Qué verifica |
|---|---|
| Pre-commit | CRLF en `*.sh`, compilación de cada `.py` modificado, parse de cada `.js`/`.jsx` modificado, reglas del linter de diseño, longitud de la revisión de cada migración nueva (máximo 32 caracteres), aviso de documentación desincronizada |
| Linter de diseño | Reglas de diseño decididas, con línea base: solo bloquea violaciones **nuevas**. Ver [ratchet-linter-baseline.md](../03_architecture_patterns/ratchet-linter-baseline.md) |
| Wrapper de tests | Resuelve el entorno virtual, fija el entorno de desarrollo y la base de pruebas y limpia la base; no se setean las variables a mano |
| Verificador post-despliegue | Código en el contenedor, cadenas en el bundle, rutas del proxy; solo lectura |
| Script de estado | Contenedores, aplicaciones y healthchecks sin gastar tokens |

## Recetas completas, con código, en el playbook del proyecto

Lo que se reconstruyó dos veces se convierte en receta con código copiable, no en prosa. Candidatas típicas: registrar un módulo en el catálogo (modelo, migración idempotente, entrada del registro de frontend), refresco en vivo por WebSocket (tareas en segundo plano, difusión, contexto y listener), subperfiles por módulo y alcance por región. En un caso real, reconstruir una sola de esas recetas costó decenas de miles de tokens de agentes de investigación. Ver [rbac-extensions.md](../03_architecture_patterns/rbac-extensions.md).

### Índice de patrones de UI ya resueltos

Una tabla «necesito… → referencia viva → rango de líneas» (tabla con cabeceras inteligentes, layout con panel doble, editor de colores, bitácora de notas, selector en cascada, modal de detalle con checklist). Se agrega una fila cada vez que se construye un patrón reusable. Cada fila cuesta una lectura acotada con `offset` y `limit`; no se relee el archivo completo. En una sola sesión, reconstruir patrones ya resueltos costó del orden de 250 mil tokens.

## Checklist previa de módulo nuevo

- [ ] ¿Necesito modificar un archivo protegido más allá de añadir un registro? Si sí, detente y consulta.
- [ ] Creé los archivos backend y frontend previstos (cinco y dos en el proyecto de origen).
- [ ] Registré: paquete, punto de entrada, registro de módulos, catálogo en la interfaz.
- [ ] Schemas de actualización con campos opcionales.
- [ ] Escrituras externas con la función de escritura con transacción.
- [ ] Modal con salida animada correcta (sin `return null` anticipado).
- [ ] Errores serializados a texto antes de renderizarlos.
- [ ] Cabeceras inteligentes en tablas anchas. El umbral debe quedar escrito sin ambigüedad (más de cinco columnas); en el proyecto de origen una guía decía «5 o más» y otra «más de 5».
- [ ] Tests verdes con el wrapper.
- [ ] No eliminé ni modifiqué archivos de otro módulo.
- [ ] Documenté en el mismo commit según la tabla de la fase 6.

## Verificación

El pre-commit pasa, el verificador confirma el cambio en el ambiente real, la suite completa está verde y la documentación afectada está en el mismo commit.

## Errores frecuentes

| Error | Remedio |
|---|---|
| Copiar clases de memoria | Copiar de la referencia viva y correr el linter |
| Leer un archivo de 500 líneas para encontrar un fragmento | Índice con rango de líneas |
| Modificar un archivo protegido «de paso» | Solo añadir registros; excepción con autorización |
| Dejar el módulo viejo «por si acaso» | `grep` y borrar en el mismo commit |
| Guías con reglas obsoletas contradictorias | Al cerrar una decisión, `grep` del patrón viejo en toda la documentación y marcar o borrar lo obsoleto; el linter ejecutable manda sobre la prosa |
| Función probada solo con un tipo de sesión | Probar todos los tipos |

## Relacionado

- [new-project-checklist.md](../01_bootstrap/new-project-checklist.md), [zero-routing-frontend.md](../03_architecture_patterns/zero-routing-frontend.md), [rbac-cascade.md](../03_architecture_patterns/rbac-cascade.md).
- [recurring-automation.md](./recurring-automation.md), [backup-baseline-rollback.md](./backup-baseline-rollback.md), [onboarding-new-developer.md](./onboarding-new-developer.md) (prompt base de módulo).
- [safe-change-gate](../../skills/safe-change-gate/SKILL.md).
