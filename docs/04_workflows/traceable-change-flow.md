# Flujo: cambio trazable de punta a punta (work item -> rama -> commit -> PR -> merge -> cierre)

Describe el ciclo completo de un cambio de código en un proyecto con un gestor de tareas compartido y una rama principal protegida. El hilo conductor es el ID del work item: el mismo número aparece en la rama, en el commit, en el título del PR y en el vínculo formal del PR. Sin ese hilo, nadie puede responder meses después «¿por qué se hizo este cambio y quién lo aprobó?». Está pensado para equipos de una o dos personas con un asistente de IA; las reglas de revisión para equipos más grandes están en [pr-review-and-merge.md](pr-review-and-merge.md).

## Propósito

- Que todo cambio se pueda seguir en ambos sentidos: del work item al código desplegado y del commit al motivo.
- Que el asistente no invente IDs, no titule un PR con el tipo equivocado y no cierre trabajo que solo está fusionado.
- Que el safety-check corra siempre, aunque quien entrega vaya con prisa.

## Cuándo aplica

- Cualquier cambio de código, configuración o documentación viva en un repo con rama protegida.
- No aplica a documentación de un repo raíz que el equipo haya declarado de sincronización directa (ver [release-promotion.md](release-promotion.md), apartado del repo raíz).

## Precondiciones

1. Un gestor de tareas con work items de varios tipos (Azure DevOps, GitHub Issues, GitLab Issues u otro) y un proveedor de git con PR/MR.
2. Hooks locales activados en cada clon (ver «Hooks locales» más abajo).
3. Un script de envío (`ship`) y un safety-check. El `ship` base del framework ([../../skills/ship-changes/SKILL.md](../../skills/ship-changes/SKILL.md), `scripts/ship.sh`) ejecuta safety-check, commit, deploy opcional, push y PR. Las extensiones de este documento (rama por ID, tipo real del work item, `Amend`, reanudación) son el patrón a implementar sobre ese esqueleto; no existen todavía en el script base.
4. Token personal por persona para el gestor (ver [work-items-and-estimation.md](work-items-and-estimation.md)).

## El ID como hilo

| Lugar | Formato | Quién lo verifica |
|---|---|---|
| Rama | `<id>-<slug-corto-en-minusculas>` | script de envío |
| Commit | convención de commits + línea final `Related work items: #<id>` | hook `commit-msg` |
| Título del PR | `PBI <id>: <resumen>` o `Bug <id>: <resumen>` (tipo real) | script de envío; política de rama |
| Vínculo del PR | relación formal PR <-> work item | política «work item enlazado» |
| Sin work item | `Sin work item: <motivo>` en commit y PR | auditoría (ver más abajo) |

### Comprobar el tipo real del ID

Feature, Bug y Task comparten una sola secuencia de IDs: el número no dice el tipo. Titular un PR «PBI <id>» cuando ese ID es un Bug produce metadatos falsos en reportes y auditorías. Reglas:

1. El script de envío lee el tipo real del work item desde el gestor y solo entonces pone el prefijo del título.
2. Si no puede leerlo, falla con un mensaje claro («no pude leer el work item #N»): el ID no existe o el token no tiene alcance de lectura. No se adivina.
3. Si el ID es una Task suelta (sin PBI/Bug padre), el asistente se detiene y pregunta si se reclasifica.
4. Una petición que llega por correo o por un ticket externo no es un work item: el equipo la convierte primero en PBI/Bug y el ID nuevo es el que viaja.

## Reglas de captura del work item

En un tablero compartido con otros equipos hay que separar el trabajo propio:

1. Etiqueta de proyecto en todo work item. Sin ella no aparece en reportes ni en la auditoría.
2. Sprint asignado al pasar a Committed (ver [sprint-control.md](sprint-control.md)).
3. Título con prefijo de módulo («Proyecto - Módulo X: ...»). Un PBI es una capacidad que un usuario nota, no un paso técnico.
4. Área o equipo propio cuando el administrador del tablero lo habilite.

## Ciclo de vida de estados

Cada cambio de estado corresponde a un hecho verificable; el estado no se mueve «porque sí».

| Estado | Hecho que lo provoca |
|---|---|
| New | Alguien lo registró. |
| Approved | Alcance aprobado y Definition of Ready cumplida (aprobación explícita). |
| Committed | Comprometido en un sprint; existe la rama `<id>-slug` y el primer PR. |
| Done | Definition of Done cumplida: PR fusionado, desplegado y criterios verificados. |

Coherencia: un PBI/Bug no pasa a Done con Tasks abiertas; una Task no pasa a Done mientras su PR no esté fusionado. Un cambio fusionado pero sin desplegar sigue en Committed.

### «Done» según el tipo de ambiente

- Con ambiente de producción separado: Done = el cambio está en producción y verificado.
- Con un único ambiente (el «staging» es el servidor real): Done = PR fusionado + desplegado + criterios verificados con constancia en el work item. Si más adelante aparece un ambiente intermedio, la definición se revisa y se registra la fecha del cambio.
- Variante observada en un proyecto con ramas por ambiente: Done = fusionado a la rama de desarrollo, y la liberación se sigue por el release. La fuente de esa variante contradice a otra del mismo ecosistema, que usa «en producción»: elige una definición, escríbela y no la mezcles. Este framework recomienda «en producción».
- Mientras no esté en producción, el work item permanece abierto aunque sus Tasks estén Done.

### Definition of Ready (New -> Approved)

- PBI: qué se pide y para qué; criterios de aceptación verificables; módulos afectados; dependencias con otros work items.
- Bug: qué pasó frente a qué se esperaba; pasos para reproducir; ambiente y fecha; severidad; evidencia sin contraseñas, tokens ni datos de clientes (enmascarada).
- Sin Ready no se aprueba. Un Bug sin reproducción no entra a sprint.

### Definition of Done

- [ ] PR fusionado en la rama principal y cambio desplegado en el ambiente.
- [ ] Criterios de aceptación verificados, con constancia en el work item.
- [ ] Pasan safety-check, suite de backend y, si hubo frontend, build y pruebas.
- [ ] Si cambió el schema: migración idempotente y probada.
- [ ] Si cambió una regla de negocio, un archivo protegido o el modelo de permisos: documentación viva actualizada en el mismo cambio.
- [ ] Lo descubierto sobre servidores, tablas o procesos está registrado en la base de conocimiento.
- [ ] Ninguna Task abierta y las terminadas con Remaining Work en 0.
- [ ] Esfuerzo en puntos asignado.

## Convenciones de nombres

| Elemento | Convención |
|---|---|
| Rama | `<id>-<slug>`; varios work items: `<id1>-<id2>-<slug>` |
| Commit | Conventional Commits (`feat(modulo): ...`) y la línea `Related work items: #<id>`; la IA agrega su línea de coautoría si el proyecto la usa |
| Título de PR | `PBI <id>: ...` o `Bug <id>: ...`; promoción: `Release: <origen> -> <destino> (PBI.., Bug..)` |
| Descripción de PR | desde plantilla ([../02_governance_templates/pull-request-description-template.md](../02_governance_templates/pull-request-description-template.md)), tope de caracteres del proveedor |
| Sin work item | `Sin work item: <motivo>` en commit y PR |

## Flujo de siete pasos

1. **Tomar el work item** Approved con Ready cumplida, con etiqueta y sprint, y pasarlo a Committed. Si no existe, crearlo en simulación (`<cli> new --type pbi --title "..." --sprint "Sprint N"`) y confirmar antes de aplicar. No inventar IDs: se crean o se piden.
2. **Trabajar sobre la rama principal actualizada** (`git pull`). No hace falta crear la rama a mano; el script la crea.
3. **Subir con el script de envío**: `ship -Message "feat(modulo): ..." -WorkItem <id>`. Crea la rama, corre las pruebas que apliquen, commitea con el ID, empuja y abre el PR enlazado.
4. **Validar en el ambiente** cuando el cambio sea desplegable: desplegar desde la rama y comprobar los criterios de aceptación. Orden fijo: desplegar, verificar con éxito y solo entonces fusionar.
5. **Revisión y fusión** (ver [pr-review-and-merge.md](pr-review-and-merge.md)). Un PR está fusionado solo cuando el gestor lo muestra `completed`.
6. **Volver a la rama principal** (`git checkout main && git pull`). Si lo desplegado desde la rama difiere de la principal, desplegar de nuevo desde la principal.
7. **Cerrar el work item** (Done) con constancia de la verificación, respetando la definición de Done del ambiente.

## El script de envío: qué hace y en qué orden

1. Safety-check (aborta si falla).
2. Build y pruebas de frontend/backend solo si cambiaron esos directorios; si fallan, aborta antes de commitear.
3. Crea la rama `<id>-<slug>` (slug sin acentos, `[a-z0-9-]`, máximo unos 40 caracteres) o, si ya está en una rama de trabajo, reutiliza el ID del nombre.
4. Commit con el ID (`git add -A` salvo en modo `OnlyStaged`; revisa `git status` antes: entran secretos y binarios con la misma facilidad que el código).
5. Deploy opcional entre commit y push (si falla, el commit queda y no se empuja).
6. Push de la rama.
7. Crea el PR contra la rama principal con el tipo real, el work item enlazado y la plantilla rellena; si ya hay un PR abierto de esa rama, el push lo actualizó.

Variantes: desde una rama `<id>-slug` reutiliza el ID; `Amend` itera antes de fusionar (push con `--force-with-lease`, solo ramas de trabajo, nunca la principal); `DryRun` imprime lo que haría; `SkipTests` solo si ya pasaron sobre ese commit; `NoPR`.

### Reanudar un envío abortado

1. Comprueba si el push llegó: `git ls-remote origin refs/heads/<rama>`.
2. Reanuda con `ship ... -OnlyStaged -Amend`: repite el commit, empuja con `--force-with-lease` a la propia rama y crea el PR con la plantilla. Sin `Amend` falla porque «nothing to commit» devuelve exit 1.
3. Con el árbol ya commiteado, `ship -Deploy` sale con «nada que commitear» y no despliega ni sube: reintenta con `Amend` (y `SkipTests` si ya pasaron).

### No redirigir stderr en PowerShell 5.1

Invocar el script con `2>&1` o canalizando a `Select-Object` convierte los avisos inocuos de git («LF will be replaced by CRLF») y de SSH («not using a post-quantum key exchange») en errores terminantes cuando el script usa `$ErrorActionPreference = "Stop"`. El script se corta a mitad: en un caso real abortó en `git add`, luego en `git push` (el push sí llegó) y quedó un commit sin PR. Ejecuta los scripts a secas, sin redirecciones; para reducir el ruido usa un contenedor que lo lance en proceso aparte y resuma la salida ([../00_philosophy/token-economy-and-context.md](../00_philosophy/token-economy-and-context.md)). No lances el script desde bash con `powershell.exe ... &`: se pierde la salida y el aviso de término.

## Casos especiales

| Caso | Qué hacer |
|---|---|
| Cambio que de verdad no nace de un work item (retoque de docs, chore) | `NoWorkItem "motivo"`; va igual por PR; queda como `Sin work item: <motivo>` y aparece en la auditoría. Con política de servidor «work item enlazado» esto se bloquea: crea el work item ([pr-review-and-merge.md](pr-review-and-merge.md)). |
| Otra ronda del mismo work item | Seguir en la misma rama; el ID se reutiliza y el push actualiza el PR. |
| Iterar antes de fusionar | `Amend`. |
| El PBI que crea el propio flujo | Se crea a mano, aparte, antes del primer `ship` con rama: el PR de arranque necesita su ID (huevo-gallina de todo proceso que se autoadopta). |
| Emergencia con la rama principal rota | Push directo con motivo escrito y regularización al día siguiente con su work item. Con políticas de servidor activas el push directo falla (el servidor rechaza) y la emergencia pasa a ser un PR aprobado por uno mismo. |
| Tocar infraestructura (compose, Dockerfile, proxy) | Mismo PR; el despliegue es rebuild completo y reinicio del proxy. |
| Dos personas en el mismo work item | Una sola rama; quien llega después hace `git pull origin <rama>`. |
| Cambio sin desplegar aún | Cerrar el PR sin mover el work item a Done; se mueve al desplegar. |

## Hooks locales: cada clon debe activarlos

Git no versiona su propia configuración. `core.hooksPath` apunta a una carpeta versionada (por ejemplo `.githooks`) y se activa con un script de setup idempotente que es el primer paso de quien se incorpora.

- `commit-msg`: ignora merges, reverts y fixups; acepta el mensaje si cita un work item o declara `Sin work item: <motivo>`. Por omisión avisa y deja pasar; con una variable de entorno bloquea.
- `pre-push`: bloquea el push directo a la rama principal y a las ramas de ambiente. El script de envío lo habilita solo para un push de emergencia y exige un motivo escrito.
- Ambos hooks deben quedar en LF (`.gitattributes` lo impone): con CRLF fallan con un error de intérprete poco claro.
- Un clon o worktree nuevo sin `core.hooksPath` pasa sin hooks: verifica con `git config --get core.hooksPath`.
- Regla del agente: nunca `--no-verify`; si un hook bloquea, hay un motivo. Mientras no haya políticas de servidor, el hook es el control; con políticas, el servidor manda y el hook solo recuerda.

## Reglas git que no se negocian

1. Nunca empujar directo a la rama principal ni a las de ambiente.
2. Nada de `push --force` a ramas compartidas; solo `--force-with-lease` a la propia rama del work item.
3. Todo commit cita su work item o declara `Sin work item: <motivo>`.
4. Los secretos nunca entran a git (archivos locales ignorados; si algo sensible se commitea, se rota primero y se limpia después). Ver [../03_architecture_patterns/secrets-management.md](../03_architecture_patterns/secrets-management.md).
5. Los `.sh` terminan en LF; un entrypoint con CRLF deja el contenedor en bucle de reinicios.
6. No `git commit` a mano si el script de envío puede hacerlo: su safety-check atrapó varias regresiones (CRLF que rompe Docker, archivos huérfanos, errores de ejecución que el build no ve).

## Limpieza de ramas y worktrees

- Las ramas remotas de sesiones anteriores ya fusionadas no se conservan: se listan con la auditoría y se borran dejando registro (un documento que lista lo retirado y el estado de las que quedan). Nunca las ramas de ambiente ([release-promotion.md](release-promotion.md)).
- Worktrees de sesiones anteriores: tras fusionar su rama, `git worktree remove` y `git branch -d`.
- Un worktree o clon auxiliar no trae los archivos ignorados por git (secretos locales, configuración local): hay que copiarlos del checkout principal.

## Auditoría de higiene (solo lectura)

Un comando `audit` lista: (a) commits sin work item y sin motivo (cuenta como «con work item» el que lo cita en el mensaje o está enlazado en el gestor); (b) PBIs/Bugs sin descripción o sin criterios; (c) work items citados en commits sin la etiqueta del proyecto; (d) PRs sin work item enlazado; (e) ramas remotas ya fusionadas. Se corre a mitad de sprint y antes del cierre ([sprint-control.md](sprint-control.md)).

## Hitos con tags

Los hitos de despliegue se etiquetan con el script de baseline (`baseline-<ambiente>-<fecha>-T<n>`); el cierre de sprint puede etiquetarse (`sprint-N-<fecha>`) para poder volver a lo que había en la rama principal. Ver [backup-baseline-rollback.md](backup-baseline-rollback.md).

## No desplegar desde una rama sin las migraciones que el ambiente ya aplicó

Desplegar desde una rama basada en la principal tumbó el backend (`Can't locate revision '<rev>'`) porque el módulo cuya migración ya estaba aplicada en el servidor vivía en un PR sin fusionar. Costó horas de ambiente caído.

1. Antes de cualquier deploy, compara el head de migraciones del servidor (tabla de versión del gestor de migraciones) con las migraciones de la rama.
2. Si el servidor tiene revisiones que la rama no contiene, no despliegues: integra primero la rama que las trae.
3. «Multiple heads» o «Can't locate revision» después de un deploy indican un archivo huérfano o una rama atrasada; ver [../03_architecture_patterns/tolerant-migrations.md](../03_architecture_patterns/tolerant-migrations.md).

## Verificación

- `git log -1` muestra el pie `Related work items: #<id>` (o `Sin work item: <motivo>`).
- El PR existe en el proveedor, con título de tipo correcto y work item enlazado (no basta con que el script diga que lo creó).
- El gestor muestra el PR como `completed` antes de mover el work item.
- La auditoría no lista el commit ni el PR.

## Errores frecuentes

| Error | Consecuencia | Regla |
|---|---|---|
| Titular por intuición «PBI <id>» | Tipo falso en reportes | Leer el tipo real del gestor |
| `git commit` a mano | Se salta el safety-check | Usar el script de envío |
| `2>&1` sobre el script en PS 5.1 | Aborto a mitad con commit sin PR | Ejecutar a secas; reanudar con `OnlyStaged Amend` |
| Mover a Done al fusionar | Work item cerrado sin estar en producción | Done solo con el cambio verificado en el ambiente definido |
| Fusionar antes de que la verificación pase | Fusión sin entender el fallo | Desplegar, verificar, fusionar |
| Clon sin hooks | Push directo posible | Script de setup como primer paso |

## Checklist

- [ ] El work item existe, está Approved/Committed, con etiqueta y sprint; el ID no es inventado.
- [ ] El tipo del ID fue leído del gestor.
- [ ] Hooks activos en este clon (`core.hooksPath`).
- [ ] `git status` revisado antes del envío; nada sensible.
- [ ] Envío por script, sin redirecciones.
- [ ] PR con tipo correcto y work item enlazado.
- [ ] Head de migraciones del servidor comparado con la rama antes de desplegar.
- [ ] PR `completed` confirmado antes de cerrar el work item.

## Relacionado

- [pr-review-and-merge.md](pr-review-and-merge.md), [work-items-and-estimation.md](work-items-and-estimation.md), [sprint-control.md](sprint-control.md), [protected-branch-policies.md](protected-branch-policies.md), [release-promotion.md](release-promotion.md).
- [../../skills/ship-changes/SKILL.md](../../skills/ship-changes/SKILL.md), [../00_philosophy/collaboration-style.md](../00_philosophy/collaboration-style.md).
