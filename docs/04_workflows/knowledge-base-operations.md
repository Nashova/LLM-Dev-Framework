# Flujo: operar la base de conocimiento (Nivel 2)

Cómo se mantiene viva la base de conocimiento operativa que describe [two-tier-documentation.md](../00_philosophy/two-tier-documentation.md): estructura, cuándo nace un documento, cómo se registra cada hallazgo, cómo se revisa documento por documento y cómo se llevan las reglas de negocio confirmadas y la bitácora. Aplica sobre todo a conocimiento de dominio: servidores, bases, tablas, procedimientos, procesos y reglas del negocio.

## Propósito

Que lo ya investigado no se investigue otra vez, y que lo documentado no mienta. Un hallazgo que solo queda en el chat se pierde: en un caso real hubo que redescubrir dos veces la misma tabla y el mismo estado de cifrado de unos procedimientos.

## Cuándo aplica

- Antes de investigar una tabla, base, servidor, procedimiento o proceso: se busca primero en la base.
- Después de investigar algo nuevo o de corregir algo que estaba mal.
- Al cerrar una tarea, un release o una auditoría.

## Precondiciones

- Existe la carpeta de Nivel 2 con su índice, creada con [ai-knowledge-base-template.md](../02_governance_templates/ai-knowledge-base-template.md).
- Hay un validador de citas ([ai-knowledge-base-verification.md](../03_architecture_patterns/ai-knowledge-base-verification.md)).

## Pasos

### 1. Estructura numerada con índice

La carpeta contiene `00_INDEX.md` y documentos `NN_tema.md` numerados en el orden en que nacieron. Agrupación que funcionó para un dominio de infraestructura y datos:

| Rango | Contenido |
|---|---|
| Base del sistema | Arquitectura, dominio y datos, endpoints, servicios, flujo central de negocio, autenticación, interfaz, infraestructura, riesgos, **huecos de documentación**, inventario de documentos |
| Topología y datos | Servidores y bases (qué conexión de la aplicación llega a cada una), diccionario de tablas con conteos verificados, catálogo de procedimientos almacenados (legibles, cifrados, rotos) |
| Registro de hallazgos | Cronológico, con identificadores estables `H-NN` que otros documentos referencian |
| Glosario y flujos | Términos tal como aparecen en los datos |
| Decisiones y operación | Decisiones tecnológicas, auditoría de ramas y ambientes, entorno local, conexión al gestor de trabajo |
| Bitácoras y reglas | Bitácora vigente, bitácoras históricas, registro de reglas de negocio |
| Estudios por tema | Un documento por estudio: evaluación de infraestructura, rendimiento, carga, caché, trabajo en segundo plano |

El **índice** lleva: fecha de creación y propósito; «cómo usar» (empieza por el documento 01 y por el archivo de reglas del proyecto; **antes de decir «esto no existe en el código», verifica la rama**); tabla `Doc | Tema | Estado` con un nivel de verificación (una marca para «revisado por lectura» y otra para «contrastado además contra el sistema vivo»); y una nota de lo que sigue pendiente de verificación adversarial, declarada, no escondida.

Cada documento de estudio abre con origen y **fecha de corte**, y la línea «si algo contradice al código, manda el código». Después: resumen, cronología (tabla fase, work item, PR, estado a la fecha), evidencia, cómo se comprobó, estado de liberación, pendientes sin work item todavía y lecciones numeradas agrupadas por tema.

### 2. Cuándo se crea un documento nuevo y cuándo basta una sección

Se crea un documento numerado cuando un estudio tiene (a) causa y evidencia propias, (b) una decisión o cambio que otra sesión podría rehacer, o (c) un procedimiento operativo repetible (qué log mirar, cómo consultar). Se agrega al índice **en el mismo commit**. Los casos individuales de soporte quedan en sus documentos de diagnóstico y se **resumen** en el documento numerado del tema; si no cumplen (a), (b) ni (c), basta una sección.

**Nota de numeración.** Si dos ramas toman el mismo número, se renumera y se deja una nota en el documento afectado; se actualizan las referencias cruzadas. En PR de documentos largos, renumera los identificadores de hallazgos, las versiones del changelog y los prefijos `NN_` **antes de fusionar**, y haz `grep` de las referencias a números de documento después.

### 3. El código manda; los documentos viejos llevan banner

- Cada documento de estado lleva fecha de corte y el aviso de que manda el código.
- Los documentos obsoletos que se conservan llevan un banner `HISTÓRICO` con la fecha de su triaje. Estados de revisión: `pendiente`, `en revisión`, `validado`, `histórico`, `archivar`.
- Antes de afirmar que algo «no existe», verifica la rama correcta (`git fetch` y la rama remota, no el checkout local). Compara **contenido (árbol), no mensajes de commit**: el mismo mensaje con distinto diff en dos ramas, o un arreglo solo en la rama principal, fueron hallazgos reales.
- Cuando una decisión cambia lo documentado, la nota vieja se marca como reemplazada y se enlaza la nueva.

### 4. Todo hallazgo del dominio se registra en el MISMO commit

Regla en cuatro puntos:

1. Antes de investigar, busca en la base.
2. Después de investigar algo nuevo o corregir algo erróneo, regístralo **en el mismo commit**. Sin eso, la tarea no está cerrada.
3. Todo dato lleva **fecha y método de verificación**: consulta en vivo, lectura de la definición de un procedimiento, lectura del código de un script heredado, o «interpretación, sin confirmar con negocio». Lo no verificado se marca así y no se presenta como hecho. Anota de qué instancia se leyó (desarrollo y producción pueden diferir).
4. Cuando algo cambia en los servidores (renombres, tablas nuevas, procedimientos modificados), se corrige el documento y se anota en el registro de hallazgos.

Distingue tres categorías en cada tabla: existencia y número de filas, verificados **en vivo**; uso de cada objeto, tomado de **la lectura del código**; significado de negocio, que puede ser **interpretación**.

Complementos:

- Una **tabla de cobertura** con área, estado, fecha y método («topología: verificada en vivo, fecha»; «procedimientos: 6 de 7 extraídos, el restante está cifrado»), para saber de un vistazo qué no se puede asumir.
- Una lista de **pendientes de consolidación** al final del índice, cada duda con su identificador de hallazgo.
- **Enlaza, no dupliques**: la base enlaza a la referencia de integración, a las lecciones de escritura, al manual técnico de módulos y a las definiciones extraídas; un solo lugar por hecho.
- Los hechos estables de un módulo (columnas que la app usa, ubicación de archivos clave) van a la sección del módulo del manual técnico, aclarando «lo que la aplicación usa hoy», no un volcado del catálogo del motor.
- Si además existe una biblioteca de lectura organizada fuera del repositorio (por dominio y por proceso de punta a punta), cada hallazgo en la base técnica actualiza también su página.
- El descubrimiento es de **solo lectura**: se documenta *dónde* está una credencial (archivo y línea), nunca el valor; las transcripciones salen con `[REDACTADO]`. Las credenciales se piden al dueño por el catálogo de conexiones.

### 5. Revisión integral, documento por documento

Cuando el conjunto acumuló deriva, se revisa completo con un registro único `# | documento | estado | fecha | hallazgos y decisiones`:

1. Toma una **línea base medible** (validador de citas: N citas, M rotas) y actualiza las referencias remotas.
2. Rama local dedicada, un commit por documento validado, sin push hasta pasar pruebas y abrir el PR.
3. Para cada documento, presenta una **ficha** en el chat con seis puntos: (1) lo que entiendes, en puntos numerados; (2) cómo actuarás con eso; (3) contraste con el código; (4) contraste con las reglas de negocio; (5) propuesta de cambios; (6) **máximo tres preguntas**.
4. La persona valida punto por punto («1 sí, 3 no porque…»). Aplica las ediciones, actualiza el registro y confirma con commit por nombre de archivo.
5. Cada decisión queda en el propio documento; si es preferencia de trabajo, en la memoria del proyecto; si cambia el comportamiento del asistente, en el skill o la regla correspondiente.
6. Para retomar en otra sesión: cambiar a la rama, `git fetch` y seguir con el primer documento en `pendiente`.

Hallazgos típicos: reglas copiadas que ya habían divergido (se sustituyen por una referencia al archivo único), scripts que daban por bueno un token caducado (devolvían la página de login con código 200), rutas que dependen de la máquina (se sustituyen por `<raíz>`), siglas mal expandidas en el glosario.

### 6. Registro de reglas de negocio (RN y PQ)

Tabla única de reglas **confirmadas**: ver [business-rules-registry-template.md](../02_governance_templates/business-rules-registry-template.md).

- **Peso de las fuentes:** (1) la persona de negocio que confirma manda; (2) el código dice qué hace hoy el sistema, no si es correcto; (3) las macros u hojas heredadas son referencia parcial.
- **Uso obligatorio para el asistente:** al aprender o deducir una regla, **pregunta si la entendió bien** antes de darla por buena, redactada en una línea con su alcance. Una vez confirmada, se registra con fecha y quién, y se menciona en el documento del área. Si difiere del código, se marca «difiere del código» y no se corrige el código sin work item. Si no conoce una regla, **pregunta**; no la completa con suposiciones ni la da por completa porque viene de una hoja heredada.
- **Estados:** `confirmada`, `por confirmar`, `difiere del código`, `sin implementar` (con variantes «en implementación» e «implementada»).
- **Preguntas abiertas (PQ)** en tabla aparte, con lo que dice el código y una respuesta parcial; las cerradas permanecen con la regla (RN) a la que dieron origen.
- Antes de proponer una regla nueva, **dimensiona con una consulta** (cuántas filas, qué valores) y distingue ausencia de dato (un valor centinela) de dato válido.

### 7. Bitácora con fecha de corte

Una bitácora vigente por periodo (la que indica el archivo de reglas del proyecto); las anteriores quedan con banner histórico y solo se anotan cuando un pendiente suyo cambia. Plantilla en [bitacora-template.md](../02_governance_templates/bitacora-template.md). Las cifras de estado se reproducen con comandos listados en la propia bitácora y el estado de producción contra staging se mide por **diff de árbol**, no por conteo de commits. Los problemas conocidos para no redescubrir y los ya resueltos se mantienen en [known-issues-list-template.md](../02_governance_templates/known-issues-list-template.md) y se mueven de una lista a otra al corregirse.

### 8. Los avisos del pre-commit no se ignoran

Un documento de onboarding se desactualizó tres veces (roles renombrados, conteo de tests, migraciones); cada vez se acumuló un bloque «parche puntual fechado» que dice que no es un refresco completo. El mecanismo de defensa es el aviso (no bloqueante) del pre-commit cuando se tocan modelos, servicios o permisos sin tocar documentación viva: **no lo ignores sin pensarlo**, y mantén actualizada la lista de «documentación viva» (un aviso con falsos positivos entrena a ignorarlo). Sobre listas que cambian cada semana (migraciones, conteo de tests), **no las mantengas a mano**: apunta al comando que da el dato real. Ver [doc-freshness-strategy.md](../00_philosophy/doc-freshness-strategy.md).

### 9. Correcciones propias, con nombre

Si un hallazgo previo propio estaba mal, se registra «corrige el hallazgo N» con qué se dijo, qué era y cómo se vio; no se reescribe en silencio. No se publica una cifra sin cronómetro: lo no medido se declara «sin medir». Todo hallazgo menor de una ronda de pruebas recibe un work item o una línea en «pendientes sin work item todavía».

## Verificación

- El validador de citas corre y la cifra de citas rotas es conocida y explicada. Valida que el archivo exista, **no el número de línea**; anótalo.
- Cada documento nuevo está en el índice.
- Cada dato nuevo tiene fecha y método.
- No quedan referencias a números de documento obsoletos tras renumerar.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Hallazgo solo en el chat | Se investiga otra vez |
| Dato sin método | No se sabe si confiar |
| Documento viejo sin banner | Otra sesión lo toma por vigente |
| Duplicar un hecho en dos documentos | Las copias se desincronizan |
| Regla deducida del código dada por buena | Se programa una regla no confirmada |
| Contar commits en vez de comparar árboles | Estado de producción incorrecto |

## Checklist

- [ ] Busqué en la base antes de investigar.
- [ ] Registré el hallazgo en el mismo commit, con fecha y método.
- [ ] Actualicé índice, tabla de cobertura y pendientes.
- [ ] Marqué interpretaciones como tales.
- [ ] Reglas nuevas confirmadas con negocio y registradas con fecha y persona.
- [ ] Atendí los avisos del pre-commit de documentación.
- [ ] Renumeré identificadores si fusiono un documento largo.

## Relacionado

- [two-tier-documentation.md](../00_philosophy/two-tier-documentation.md), [doc-freshness-strategy.md](../00_philosophy/doc-freshness-strategy.md), [ai-knowledge-base-template.md](../02_governance_templates/ai-knowledge-base-template.md), [ai-knowledge-base-verification.md](../03_architecture_patterns/ai-knowledge-base-verification.md).
- [business-rules-registry-template.md](../02_governance_templates/business-rules-registry-template.md), [bitacora-template.md](../02_governance_templates/bitacora-template.md), [known-issues-list-template.md](../02_governance_templates/known-issues-list-template.md).
- [new-module-playbook.md](./new-module-playbook.md), [onboarding-new-developer.md](./onboarding-new-developer.md).
- Skill: [knowledge-capture](../../skills/knowledge-capture/SKILL.md).
