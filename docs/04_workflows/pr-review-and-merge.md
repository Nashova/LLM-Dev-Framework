# Flujo: revisión, fusión y cierre de un PR

Cubre lo que pasa después de que el PR existe: revisión, aprobación, fusión y cierre del work item. La mayoría de los incidentes de este tramo nacen de una misma confusión: tratar la respuesta de una API como si fuera el resultado de la operación. El flujo anterior (crear la rama, el commit y el PR) está en [traceable-change-flow.md](traceable-change-flow.md); las políticas de la rama protegida, en [protected-branch-policies.md](protected-branch-policies.md).

## Propósito

- Fusionar solo PRs que de verdad quedaron fusionados y cerrar work items solo cuando el cambio está donde la definición de Done dice.
- Evitar tres pérdidas de tiempo recurrentes: builds en cola eternos, validaciones que caducan con cada merge y PRs bloqueados por falta de work item.
- Dejar claro qué hace el asistente y qué hace una persona.

## Cuándo aplica

Todo PR contra una rama protegida o de ambiente.

## Precondiciones

1. PR abierto con título de tipo correcto, work item enlazado y descripción completa.
2. Herramienta de cierre (CLI o script) que consulte el estado real del PR, o disciplina equivalente a mano.
3. Para PRs que arrastren documentos de larga vida, la rama debe estar integrada con la principal.

## Completar un PR es asíncrono: un 200 no es un merge

La petición «completar» (por ejemplo, un PATCH con `status=completed`) responde 200 cuando el gestor **acepta** la petición. El merge corre después. Si falla (conflictos con la rama principal, política), el PR sigue `active` con un estado de merge `conflicts` o `failure` y sin commit de merge.

Incidente real: una herramienta de cierre dijo «completado» y movió a Done los work items de tres PRs que seguían activos; el dueño lo notó porque los veía sin aprobar en su lista. Reglas:

1. Tras fusionar por cualquier vía (herramienta, botón, API), espera a ver `status=completed` y un commit de merge presente. No te fíes del código HTTP.
2. Un estado de merge de fallo debe observarse en **dos lecturas seguidas** antes de darlo por definitivo: puede ser un valor calculado antes de que arranque el merge.
3. Si el PR queda activo con conflictos, la herramienta termina con error, explica qué hacer, **no** mueve el work item a Done y no sincroniza la rama principal local.
4. Quien fusione por otra vía comprueba con un comando de estado que el PR ya no aparece como activo antes de dar el trabajo por cerrado.
5. Si falla por conflictos: resuelve en la rama (o en un worktree) con la principal integrada, sube, vuelve a aprobar y repite.
6. El reporte distingue tres estados: PR abierto, aprobado y completado.

## Orden fijo: desplegar, verificar, fusionar

Se fusionó un PR antes de que la verificación del bundle diera OK (fallaba por acentos escapados por el minificador, ver [post-release-validation.md](post-release-validation.md)) y se fusionó sin entender el fallo. Orden: desplegar desde la rama, verificación remota en OK y solo después el cierre del PR. Si la verificación falla, entiende por qué antes de fusionar y reporta el error propio con su consecuencia.

## Un «build en cola» eterno significa conflictos

Si el gestor no puede armar el merge ref (commit de merge en ceros, estado `conflicts`), el build de validación nunca arranca aunque se reencole.

1. En la rama del PR: `git merge origin/main`, resuelve y empuja. El build arranca solo.
2. Conflictos típicos: archivos donde todas las ramas insertan arriba (registro de hallazgos, CHANGELOG, `.gitignore`). Conserva ambos lados en orden cronológico inverso.
3. Si el build quedó `rejected` (no solo `queued`), reencolar no sirve: actualiza la rama con un merge de la principal y empuja para disparar un build nuevo; vuelve a aprobar.
4. Para ver por qué falló, lee el timeline y el log del build por API en solo lectura (el log es texto plano).
5. Comprobación previa: `git merge-tree --write-tree origin/main <rama>` debe devolver sin conflictos.

## Cada merge caduca la validación de los demás: fusiona de uno en uno

Con un solo job paralelo en el CI y una política «la validación expira cuando la rama principal cambia», lanzar cuatro cierres a la vez puso cuatro builds en fila y cada fusión invalidó a los demás: unos 100 minutos de carril para 24 de trabajo útil.

1. Un PR a la vez, o una cadena explícita (`cierre A && cierre B`).
2. Cada merge exige reencolar, esperar y repetir.
3. Mitigación posterior: una validación con vigencia de varias horas, riesgo aceptado por el dueño ([protected-branch-policies.md](protected-branch-policies.md)).
4. Si se agotan los minutos del CI hospedado, ver [ci-pipeline-decisions.md](ci-pipeline-decisions.md).

## La política exige work item enlazado

Un PR subido con `NoWorkItem` quedó 30 minutos en la herramienta de cierre y terminó en tiempo agotado: la política «work item linking» lo bloquea. No se salta (nunca con `bypassPolicy` ni por otra vía lateral). Camino correcto:

1. Crea el work item (en simulación y con confirmación del dueño, ver [work-items-and-estimation.md](work-items-and-estimation.md)).
2. Enlaza el PR existente: agrega al work item una relación de tipo enlace a artefacto hacia el PR (en Azure DevOps, `vstfs:///Git/PullRequestId/<proyecto>%2F<repo>%2F<pr>`; en GitHub y GitLab se cita el número en el cuerpo o se usa la palabra clave de cierre).
3. Vuelve a correr el cierre con el ID del work item.
4. Mejor: sube desde el principio con `WorkItem <id>`. Corolario: `NoWorkItem` solo sirve mientras no haya política de servidor.

Nunca saltarse una política por una vía lateral: si algo bloquea, se pregunta al dueño y no se reintenta por otra ruta. Reintentar el mismo comando legítimo tras un rechazo del clasificador de permisos es válido; saltarlo por REST directo no.

## Renumerar documentos de larga vida al fusionar

En PRs de documentación de larga vida chocaron tres numeraciones porque cada rama tomó «el siguiente número libre» al abrirse: el ID de hallazgo `H-NN` del registro, la versión del CHANGELOG y el prefijo `NN_` de los documentos de la base de conocimiento.

1. Antes de abrir o aprobar el PR: `git merge origin/main` en la rama y renumera lo propio al siguiente libre (hallazgo nuevo arriba del registro, que va en orden descendente con separador; versión nueva del CHANGELOG con la fecha real; prefijo libre).
2. `grep` de las referencias al número viejo.
3. Comprueba sin conflictos con `git merge-tree --write-tree origin/main <rama>`.

## Reglas de revisión según el número de desarrolladores

| Situación | Regla |
|---|---|
| Un solo desarrollador | El PR es obligatorio igual (deja registro del cambio, work item, pruebas y riesgo). El autor puede aprobar y fusionar su PR; la descripción completa de la plantilla es la autorrevisión. La política «el voto del autor cuenta» se desactiva el día que llega la segunda persona. |
| Dos o más | Al menos un aprobador distinto del autor; nadie aprueba su propio PR; commits nuevos tras aprobar exigen re-aprobación; comentarios resueltos antes de fusionar. Si el revisor designado está ausente, el creador puede aprobar dejando una línea que diga qué revisó. |

Checklist genérico del revisor: título y work item del tipo/ID correctos; descripción completa; pruebas; archivos protegidos solo con líneas agregadas (si se tocó lógica existente, consta quién autorizó, ver [../03_architecture_patterns/protected-files-protocol.md](../03_architecture_patterns/protected-files-protocol.md)); modelos nuevos registrados y migración idempotente; valores a SQL externo por parámetros; cero colores fijos o tokens inexistentes; sin secretos en el diff; idioma y tono acordados.

Cuando el comportamiento de la política cambia (el voto del autor deja de contar), lee el historial de revisiones de políticas en vez de adivinar por qué una persona no puede aprobar su propio PR.

## Nunca borrar la rama de ambiente al completar

La casilla «eliminar rama de origen» suele estar activa por omisión y borraría `development` o `staging` en un PR de promoción. Detalle y mitigaciones en [release-promotion.md](release-promotion.md).

## Un PR por repo afectado y varios work items en un PR

1. Un PR por cada repo afectado (API y SPA, por ejemplo), con el mismo título y referencia cruzada en «Otros repos afectados».
2. Varios work items revisados juntos: una sola rama `<id1>-<id2>-<slug>`, un commit por work item con el ID al inicio del mensaje y título `Bug <id1>, Bug <id2>: ...`.
3. Una ronda de pruebas integrales puede cerrarse con un único PR «paquete de correcciones» (una Task por hallazgo dentro de un Bug): menos PRs, menos revisión y menos riesgo de ramas cruzadas. Excepción: un hotfix urgente va solo ([release-promotion.md](release-promotion.md)).
4. Antes de crear un work item, busca uno existente del mismo tema y añade el caso como Task o parche.
5. El orden de despliegue entre repos (servicio antes que cliente) se documenta con la compatibilidad de las dos combinaciones de versión.

## Plantilla de descripción y su tope

Secciones: Qué cambia (1-2 frases) / Por qué (problema o requisito, `#id`) / Reglas de negocio (identificador o «ninguna»; si es nueva, quién la confirmó y cuándo) / Cómo se probó (casillas: pruebas automáticas del área y prueba manual con pasos y ambiente) / Riesgos y despliegue (migraciones, variables, orden entre repos, rollback, anchos de campo de formatos de intercambio) / Otros repos afectados. Plantilla en [../02_governance_templates/pull-request-description-template.md](../02_governance_templates/pull-request-description-template.md).

- El proveedor rechaza descripciones largas (en un caso, más de 4,000 caracteres): el detalle va en los mensajes de commit y en el documento de decisión. Un script de PR que falla por esto es una lección, no un bug aislado: registra los límites de la plataforma.
- El PR de promoción no necesita descripción si el título y los work items enlazados bastan.
- Copia la plantilla a la carpeta de plantillas del proveedor del repo (por ejemplo `.azuredevops/` o `.github/`) para que se precargue.
- Con un caracter no ASCII en el título o la descripción, envía el cuerpo como bytes UTF-8 con `charset=utf-8`; en PS 5.1 el cuerpo sin charset devolvió 400.

## Lectura compacta del estado de un PR y de sus comentarios

Volcar el JSON crudo de hilos, votos y builds cuesta decenas de miles de tokens por consulta. Usa herramientas que resuman:

- Estado: votos, estado de merge, hilos humanos activos sobre el total y el último build con los registros fallidos del timeline.
- Comentarios: solo los humanos, recortados (unos 500 caracteres cada uno), con filtro por fecha; los de sistema y el JSON completo, solo bajo demanda.
- Un comando `estado` de una sola llamada: rama actual, archivos sin guardar, último commit y cada PR abierto con el estado de sus políticas («listo para completar», «espera: X», «build falló»).

## Cierre de un PR con un solo comando, en segundo plano

Un comando de cierre reemplaza unas cinco llamadas sueltas por work item: aprobar, esperar políticas bloqueantes, completar, esperar `status=completed`, mover el work item (si se indica) y, opcionalmente, `checkout` y `pull --ff-only` de la rama principal. Imprime una línea por cambio de estado y usa códigos de salida 0 (éxito), 1 (error) y 2 (tiempo agotado, se puede repetir). Ejecútalo como comando simple, uno por llamada, en segundo plano: encadenado con `;`, dentro de un bucle o de un monitor, el clasificador de permisos lo bloquea como autoaprobación, y las reglas de permisos por prefijo no cubren comandos compuestos.

## La regla «el asistente no completa ni aprueba»

1. Abrir un PR dentro del flujo del work item: permitido.
2. Aprobar: solo si la persona lo pide («si está correcto, apruébalo»).
3. Completar o fusionar: solo con orden explícita y literal. Aprobar no es completar.
4. Nunca saltarse políticas de rama (CI, revisores, comentarios resueltos) aunque el sistema lo permita.
5. Todo comentario publicado a nombre de la persona lleva etiqueta de origen asistido («Revisión asistida»). Antes de publicar un hallazgo que es un fallo de prueba, reprodúcelo con el comando oficial completo, no con filtros. Si lo retiras, cierra el hilo y explica por qué.
6. Si la herramienta reutilizó una rama existente y empujó un commit dentro de otro PR, deshacerlo exige force-push, que requiere autorización acotada. El script de envío crea siempre una rama nueva por work item.

## Verificación

- El gestor muestra `status=completed` y el commit de merge.
- El comando de estado ya no lista el PR como activo.
- La rama de ambiente sigue existiendo.
- El work item cambió de estado solo si procede.

## Errores frecuentes

| Error | Regla |
|---|---|
| Dar por fusionado un PR por el 200 | Esperar `completed` |
| Lanzar varios cierres a la vez | Uno a uno o en cadena |
| Reencolar un build `rejected` | Integrar la principal y empujar |
| Subir sin work item con política activa | Crear y enlazar; no saltar |
| Dos PRs de docs con el mismo número de hallazgo | Renumerar al fusionar |
| Completar con la casilla de borrar rama marcada | Desmarcarla en promociones |

## Checklist

- [ ] Desplegado y verificado antes de fusionar.
- [ ] Sin conflictos con la principal (`merge-tree`).
- [ ] Work item enlazado; si falta, creado y enlazado (no saltado).
- [ ] Numeración de documentos de larga vida reconciliada.
- [ ] Un PR por repo; orden de despliegue documentado.
- [ ] Descripción dentro del tope del proveedor.
- [ ] Cierre confirmado por estado, no por el código HTTP.
- [ ] El asistente no aprobó ni completó sin orden.

## Relacionado

- [traceable-change-flow.md](traceable-change-flow.md), [protected-branch-policies.md](protected-branch-policies.md), [release-promotion.md](release-promotion.md), [ci-pipeline-decisions.md](ci-pipeline-decisions.md).
- [../00_philosophy/collaboration-style.md](../00_philosophy/collaboration-style.md) (alcance de las autorizaciones).
