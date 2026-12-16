# Flujo: promoción entre ramas de ambiente (development -> staging -> main)

Cuando los ambientes (DEV, QA, PROD) se mueven promoviendo código entre ramas de git, la liberación es un proceso con trampas propias que no aparecen en ningún diff de configuración. Este documento cubre el flujo de PRs, el orden entre repos, la trampa del arrastre, el hotfix, la forma correcta de medir qué hay en producción y la herramienta de estado de sincronización multi-repo. Para el drift de configuración entre ramas, ver [../03_architecture_patterns/branch-per-environment-config.md](../03_architecture_patterns/branch-per-environment-config.md).

## Propósito

- Liberar con la certeza de qué viaja, en qué orden y con qué compatibilidad entre versiones.
- Evitar prometer «liberar solo el cambio X» cuando la promoción arrastra todo lo pendiente.
- Que el estado de producción se afirme con evidencia de git y no con notas desactualizadas.

## Cuándo aplica

Proyectos con tres ramas de ambiente (`development` -> `staging` -> `main`, o equivalentes) en uno o varios repos de código, con un pipeline que despliega según la rama.

## Precondiciones

1. Cada rama de ambiente está ligada a un ambiente de despliegue; cada merge despliega **un solo** ambiente (las etapas del pipeline se activan por la rama de origen y son independientes).
2. El pipeline no escribe en ramas; quien promueve es el aprobador del PR, no un botón dentro de la ejecución.
3. Política de servidor que rechaza el push directo a ramas de ambiente ([protected-branch-policies.md](protected-branch-policies.md)).
4. Herramientas de lectura: diferencia entre ramas, estado de PR y estado de sincronización ([../../scripts/release-diff.sh](../../scripts/release-diff.sh), [../../scripts/repo-sync-check.sh](../../scripts/repo-sync-check.sh)).

## Flujo: un PR por work item hacia la rama base y promoción en bloque

1. Crea la rama `<id>-<slug>` desde `development` (el ID puede ser de una Task solo si cuelga de un PBI/Bug).
2. Abre el PR contra `development`: título `PBI <id>: ...` o `Bug <id>: ...` (un ticket externo va a la derecha con `#<n>`), work item enlazado (la política bloquea el merge sin enlace) y descripción con la plantilla ([pr-review-and-merge.md](pr-review-and-merge.md)).
3. Build de validación y aprobación (ver qué valida realmente cada etapa en [ci-pipeline-decisions.md](ci-pipeline-decisions.md)).
4. Merge a `development`: despliega DEV.
5. PR de promoción `development` -> `staging`, con título estándar **`Release: development -> staging (PBI.., Bug..)`**, sin descripción larga pero con **todos los work items enlazados**. Despliega QA. Se valida con una Task `[QA] Validar <id>` por work item ([acceptance-testing-pre-production.md](acceptance-testing-pre-production.md)).
6. PR `staging` -> `main` con revisor. Despliega PROD.
7. **Orden entre repos: API/backend primero y SPA después.** Las migraciones corren con el backend, así que las dos combinaciones de versión (backend nuevo con SPA vieja, y al revés durante la ventana) deben ser compatibles; documenta esa compatibilidad y la lista de migraciones y cambios de rutas que arrastra el release. Un parámetro nuevo opcional, por ejemplo, es compatible en ambos sentidos.
8. Al completar **cualquier** PR, **NUNCA borrar la rama de ambiente**.

### Nunca borrar la rama de ambiente al completar

La casilla «eliminar rama de origen» está activa por omisión en la interfaz de algunos proveedores y, en un PR de promoción, la rama de origen **es** una rama de ambiente. Es una trampa de interfaz: el valor por omisión destruye la rama que sostiene el ambiente. El script que crea el PR de promoción imprime el recordatorio («no se completa solo; necesita aprobador y build; al completar no borres la rama de ambiente»), las recetas lo repiten y la herramienta nunca completa el PR por su cuenta.

## La trampa del arrastre

Promover `development` trae **todo** lo pendiente de `development`, no solo lo que prometiste. En un caso real, dos correcciones de rendimiento ya probadas en DEV no pudieron liberarse solas: aplicar el commit sobre `main` conflictuaba porque otro cambio había reescrito la misma función, y el procedimiento solo documentaba la promoción en bloque. Al promover llegaron, además de lo prometido, decenas de commits de API y de SPA, dos migraciones y un cambio de rutas.

1. **Antes de prometer «liberar solo el cambio X», lista qué arrastra la promoción:** `git log origin/main..origin/development` por repo, con migraciones y archivos. Ejecuta `git fetch` primero.
2. Si una corrección debe salir sola, créala **desde la rama superior** (hotfix).
3. Anota que producción no tiene lo demás.
4. Tras el release, verifica el estado real con git, no con las notas.

### Flujo de hotfix

1. Reproduce y escribe la prueba que falla; corrige y comprueba que pasa.
2. Abre un Bug con Task y horas ([work-items-and-estimation.md](work-items-and-estimation.md)).
3. Rama desde `main` (la rama superior), con **solo** el archivo afectado y su prueba.
4. **Un commit, un PR en cada una de las tres ramas** (`development`, `staging`, `main`), cada uno con su aprobación humana. El mismo commit en las tres evita divergencias.
5. Verificación de solo lectura en producción ([post-release-validation.md](post-release-validation.md)).
6. Registra en la base de conocimiento; cierra el Bug cuando el cambio esté en producción.
7. Si hace falta corregir datos: entrega la consulta para que la ejecute la persona autorizada; no se ejecuta DML en producción desde el asistente.

## Empaquetar contra la lista completa de commits

Dos incidentes enseñaron a no empaquetar de memoria:

- Al preparar el PR hacia producción se olvidó un cambio que sí estaba en staging.
- Un commit «no relacionado» arrastró un `include` de un commit anterior cuyo archivo se había excluido de la liberación: el código llegó a `main` sin su archivo y falló en producción (hubo que aplicar un hotfix directo).

Regla: compara la rama destino contra la origen con la **lista real de commits** y verifica que ningún commit seleccionado dependa de uno excluido. Con `-Files` o equivalente, lista también los archivos sin pruebas asociadas. Ten en cuenta los falsos positivos de la topología de merges en las herramientas que detectan «posibles hotfixes que solo están en la rama superior».

## Estado de producción: por diff de árbol, no por conteo de commits

- Compara el **contenido (el árbol)** y no el mensaje de commit: «el mismo mensaje con distinto diff en dos ramas» y «el hotfix solo en main» fueron hallazgos reales.
- Para saber qué hay en producción frente a staging, usa `git diff --stat origin/main origin/staging` por repo; un conteo de commits engaña con merges, squashes y hotfixes.
- Las notas de estado de producción llevan fecha de corte y se corrigen con una sección de corrección: en un caso, las notas decían que producción no tenía cambios que se habían liberado días antes, y otra nota daba por abiertos PRs ya fusionados.
- Antes de afirmar estado de ramas, PRs o producción: `git fetch` y compara `origin/main` con la rama de trabajo.

## Qué valida cada etapa y por qué toda afirmación sobre pipelines lleva fecha

Un caso real: el procedimiento operativo decía que el SPA no validaba PRs; otro documento, más reciente, decía que ya lo hacía tras una migración. Ambos estaban escritos con días de diferencia y ninguno llevaba fecha en la afirmación. Regla: toda afirmación sobre qué valida una etapa (compila, corre pruebas, solo despliega) lleva fecha de corte y se revisa en cada cambio de pipeline. Detalle en [ci-pipeline-decisions.md](ci-pipeline-decisions.md). Si no hay pruebas en CI, la suite local completa es el requisito de entrega y se declara en el PR.

## Estado de sincronización multi-repo

Con un repo raíz de documentación que contiene directorios con enlaces a repos de código (gitlinks) y varios repos independientes, una herramienta de solo lectura revisa cada uno y emite un estado explícito:

| Estado | Significado |
|---|---|
| FALTA | El directorio o repo no existe en el clon |
| ORIGEN | El remoto es distinto del esperado |
| ERROR | No se pudo evaluar |
| DETACHED | HEAD sin rama |
| DIVERGIDO | Hay commits propios y ajenos a la vez |
| ATRASADO | Detrás del remoto |
| ADELANTADO | Delante del remoto |
| OK | Sincronizado |
| RAMA DE TRABAJO | Una rama `<id>-slug` detrás de la rama de ambiente |

Notas:

- **Una rama de trabajo detrás de la de ambiente es normal**: no es un error.
- Opciones típicas: omitir el fetch, sincronizar con `pull --ff-only` solo si el árbol está limpio, actualizar gitlinks, modo estricto. La herramienta **nunca** hace push, merge, rebase ni reset; imprime los comandos sugeridos. El repo raíz se compara contra su propia rama (`origin/master` en el caso de origen). Código de salida 0/1.
- **Los gitlinks del repo raíz no se commitean junto con documentación**: apuntan a un commit concreto del repo de código y ensucian el historial.
- **Leer desde `origin/<rama>` en un worktree**: en un worktree del repo raíz, los directorios de código están vacíos y la rama de cada repo cambia con el tiempo. Tras `git fetch`, lee con `git show origin/<rama>:ruta` y confirma con `git branch --show-current` antes de afirmar «no está implementado». Busca en las ramas de ambiente, no solo en el checkout local.
- Auditoría periódica de diff entre ramas, también de los archivos de pipeline y de configuración por ambiente ([../03_architecture_patterns/multi-repo-orchestrator.md](../03_architecture_patterns/multi-repo-orchestrator.md)).

## Sincronización directa del repo raíz de documentación

Decisión de un equipo para el repo que es documentación y flujo, no código desplegable: los agentes confirman cambios **por nombre de archivo** (`git add -- <archivos propios>`), **nunca `git add -A`** y **nunca los gitlinks**, hacen commit y push a la rama del repo sin PR ni pausas por paso. Antes revisan que no vayan valores locales, credenciales ni reportes de bugs. Los colaboradores externos usan PR. Los repos de código siempre van por rama y PR; el asistente nunca autocompleta un PR ni empuja a ramas de ambiente. Motivo: la fricción del PR para documentación hacía que los documentos llegaran tarde y otros asistentes no vieran las mejoras. Con trabajo de otra sesión en el árbol, prepara solo lo propio; un stash con etiqueta propia y aplicar por SHA (no `pop`) evita contaminar un PR en curso.

## Verificación

- La lista `origin/main..origin/development` fue revisada antes de aprobar la promoción.
- Los PRs de promoción tienen título estándar y todos los work items enlazados.
- Backend desplegado antes que SPA; compatibilidad documentada.
- Las ramas de ambiente existen tras completar.
- La herramienta de sincronización no reporta DIVERGIDO ni ORIGEN.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Prometer liberar un solo cambio sin listar el arrastre | Llega mucho más de lo prometido |
| Cherry-pick selectivo sobre una función reescrita | Conflictos; liberación frágil |
| Borrar la rama de ambiente al completar | Ambiente sin rama |
| Contar commits para saber qué hay en producción | Estado falso |
| Afirmar un estado de pipeline sin fecha | Contradicciones entre documentos |
| `git add -A` en el repo raíz | Gitlinks y secretos al historial |

## Checklist

- [ ] `git fetch` y diff `origin/main..origin/development` por repo, con migraciones.
- [ ] Título `Release: <origen> -> <destino> (PBI.., Bug..)` y work items enlazados.
- [ ] API/backend antes que SPA; compatibilidad de versiones anotada.
- [ ] Casilla de borrar rama de origen desmarcada.
- [ ] Hotfix: un commit, tres PRs.
- [ ] Estado de producción medido por diff de árbol, con fecha de corte.
- [ ] Herramienta de sincronización sin DIVERGIDO ni ORIGEN.

## Relacionado

- [traceable-change-flow.md](traceable-change-flow.md), [pr-review-and-merge.md](pr-review-and-merge.md), [protected-branch-policies.md](protected-branch-policies.md), [ci-pipeline-decisions.md](ci-pipeline-decisions.md), [post-release-validation.md](post-release-validation.md), [acceptance-testing-pre-production.md](acceptance-testing-pre-production.md).
- [../03_architecture_patterns/branch-per-environment-config.md](../03_architecture_patterns/branch-per-environment-config.md), [../03_architecture_patterns/multi-repo-orchestrator.md](../03_architecture_patterns/multi-repo-orchestrator.md).
