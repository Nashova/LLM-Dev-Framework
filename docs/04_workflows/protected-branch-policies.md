# Flujo: políticas de rama protegida

Qué políticas se activan sobre la rama principal y las ramas de ambiente, por qué cada una existe y, sobre todo, qué **no** se hace con ellas. Las políticas son controles de servidor: valen aunque un hook local falte o un asistente se equivoque. Por eso su configuración es una decisión del dueño del producto y no una conveniencia de quien tenga el permiso técnico.

## Propósito

- Que el servidor imponga el flujo trazable ([traceable-change-flow.md](traceable-change-flow.md)) sin depender de la disciplina individual.
- Fijar los límites del asistente: puede recomendar y documentar, no cambiar políticas.
- Registrar con fecha los cambios de política y sus riesgos aceptados.

## Cuándo aplica

Cualquier repo con rama principal protegida y ramas de ambiente (Azure DevOps «branch policies», GitHub «branch protection rules»/rulesets, GitLab «protected branches» y reglas de merge request).

## Precondiciones

1. Un administrador del repo ejecuta o aprueba el cambio; el asistente no lo hace por su cuenta.
2. Un solo cambio abierto a la vez al activar las políticas (no con un PR a medias): se activan y recién entonces se retoma el trabajo.

## Políticas activas y su porqué

| Política | Qué hace | Por qué |
|---|---|---|
| Requerir PR y bloquear push directo | El servidor rechaza el push a la rama | Todo cambio deja registro, work item, pruebas y riesgo |
| Work item enlazado requerido | Sin vínculo, el PR no se puede completar | Es el hilo del flujo trazable |
| Revisores mínimos (1) | Hace falta una aprobación | Revisión humana; con un solo desarrollador, el voto del autor cuenta |
| Comentarios resueltos requeridos | No se fusiona con hilos activos | Los comentarios de revisión no se pierden |
| Tipo de merge «no fast-forward» | El commit de merge conserva `Related work items: #N` | Las ramas por work item quedan visibles en el historial |
| Build de validación | Compila (y quizá prueba) antes de fusionar | Ver [ci-pipeline-decisions.md](ci-pipeline-decisions.md) |
| Rama por defecto = la rama de trabajo real | Los PRs y clones nuevos parten de la correcta | Tras una migración, el proveedor deja como defecto la primera rama vista en el push |

Las políticas se acotan al repo propio (no a todos los repos del proyecto compartido).

Efectos prácticos después de activarlas:

- `git push` directo a la rama protegida falla en servidor (en Azure DevOps, un error de la familia TF4024xx) y el flag de emergencia del script de envío deja de funcionar: **la emergencia es un PR aprobado por uno mismo**.
- Con la política de work item enlazado, `NoWorkItem` deja de servir: crea siempre el work item ([pr-review-and-merge.md](pr-review-and-merge.md)).

## Qué NO se hace con las políticas

1. **No se tocan políticas de rama, rama por defecto ni permisos sin orden explícita del dueño.** Tener el permiso de editar políticas no autoriza a usarlo.
2. Ningún usuario recibe el permiso de «bypass policy». El asistente no completa un PR con `bypassPolicy`: el clasificador de permisos lo denegó en un caso real y no se reintentó por otra ruta.
3. Si algo bloquea, se pregunta al dueño; no se reintenta por una vía lateral (votar por REST directo tras un rechazo, por ejemplo).
4. El asistente **recomienda y documenta**: deja la recomendación y su motivo en el doc de políticas o de decisiones, y un administrador la aplica.
5. Los cambios de política se anotan como hechos fechados («a tal fecha y hora: el voto del creador dejó de contar; se desactivó la validación de build en tres repos») con su efecto práctico («los PRs abiertos con el token del propietario necesitan el voto de otra persona»). Si el comportamiento de una política cambia, lee el historial de revisiones de políticas en vez de adivinar.

## Políticas recomendadas que cambia un administrador

- Reiniciar los votos al haber commits nuevos (hoy la aprobación sobrevive a commits posteriores en algunos proyectos; pendiente de decisión).
- Exigir work item enlazado también hacia **todas** las ramas de ambiente (`staging` y `main`, no solo `development`).
- Build de validación en el repo de frontend si hoy no lo tiene.
- Rama por defecto = la rama de trabajo real.
- Plantilla de PR en la carpeta de plantillas del proveedor ([../02_governance_templates/pull-request-description-template.md](../02_governance_templates/pull-request-description-template.md)).
- Revisores automáticos al llegar la segunda persona; la política «el voto del autor cuenta» se desactiva ese día.

## Reiniciar votos con commits nuevos

Sin esta política, un PR aprobado puede recibir commits después y fusionarse sin que nadie los haya visto. Con ella, cada commit nuevo exige una nueva aprobación. Costo: en equipos de una persona implica volver a aprobar tras cada ajuste; por eso la decisión se registra con fecha y se marca «por confirmar» mientras no se tome.

## Validación con vigencia de N horas (riesgo aceptado)

Antes, la validación caducaba cada vez que la rama principal cambiaba, y obligaba a revalidar todos los PRs abiertos tras cada fusión. El dueño aceptó una vigencia de varias horas (en un caso, 12 h).

1. El gestor exige un **par** de parámetros: la duración de validez y «encolar solo ante actualización de la fuente». Configura ambos.
2. Riesgo aceptado: un PR puede fusionarse validado contra una rama principal de hace unas horas. Lo cubre el build que sigue corriendo en cada fusión a la rama principal (el disparador se deja a propósito).
3. Para revertir: duración 0 y «solo ante actualización de la fuente» en falso.
4. La validación caducada **no se relanza sola** (queda «queued» sin corrida): la herramienta de cierre detecta el caso y reencola. El reencolado automático se movió de 4 a 20 minutos porque a los 4 mandaba el build al final de la fila.
5. Registra el riesgo aceptado con la fecha y quién lo aceptó ([../02_governance_templates/decision-log-template.md](../02_governance_templates/decision-log-template.md)).

## Limitaciones de permisos: el token y los roles de cuenta

1. **Un token personal nunca da más permisos que la cuenta.** En un caso real, un token con permiso «Code: lectura/escritura» dio 401 al intentar cambiar el repositorio; con «Code: Full» dio 403 (autentica, pero falta permiso en la cuenta).
2. **Cambiar la rama por defecto exige un rol de cuenta** (administrador del proyecto o del repo) y se hace a mano en el portal, con la cuenta correcta.
3. Regla: automatiza contra el proveedor por REST directo, pero las tareas que requieren permisos de cuenta se hacen a mano y se documentan.
4. Detalle práctico: el portal de un proveedor solo aceptó llaves SSH RSA y rechazó otro tipo de llave; revisa qué tipos acepta antes de generar la llave.

## Verificación

- Prueba de push directo a la rama protegida en un clon de práctica: debe fallar.
- Prueba de PR sin work item: debe bloquearse.
- El comando `check` del CLI de work items verifica que las políticas sigan activas (lectura).
- En simulación, el comando de cierre muestra qué política sigue bloqueando.

## Errores frecuentes

| Error | Consecuencia |
|---|---|
| Usar el permiso de editar políticas «porque se puede» | Control de servidor alterado sin orden |
| Saltar una política con bypass | Cambio sin revisión ni validación |
| Dar por supuesto que el token puede cambiar la rama por defecto | 401/403 y tiempo perdido |
| Activar políticas con un PR a medias | Ese PR queda bloqueado en estado ambiguo |
| No fechar los cambios de política | Documentos contradictorios sobre qué está activo |

## Checklist

- [ ] Hay orden explícita del dueño antes de cualquier cambio de política, rama por defecto o permisos.
- [ ] Políticas activas verificadas con `check` y con las dos pruebas de bloqueo.
- [ ] Vigencia de validación configurada con ambos parámetros y riesgo registrado.
- [ ] Work item enlazado exigido hacia todas las ramas de ambiente.
- [ ] Cambios de política anotados con fecha, repos afectados y efecto práctico.
- [ ] Tareas que exigen rol de cuenta documentadas como manuales.

## Relacionado

- [traceable-change-flow.md](traceable-change-flow.md), [pr-review-and-merge.md](pr-review-and-merge.md), [release-promotion.md](release-promotion.md), [ci-pipeline-decisions.md](ci-pipeline-decisions.md).
- [../00_philosophy/collaboration-style.md](../00_philosophy/collaboration-style.md), [../03_architecture_patterns/secrets-management.md](../03_architecture_patterns/secrets-management.md).
