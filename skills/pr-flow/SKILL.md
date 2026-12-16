---
name: pr-flow
description: Crear, seguir y cerrar un pull request verificando que de verdad se fusionó. Úsala cuando el usuario diga "abre el PR", "cómo va el PR", "está fusionado?", "completa el PR", "aprueba el PR", "cierra el work item", cuando un PR quede en cola o bloqueado, o cuando vayas a decir «listo» sobre un cambio que depende de un merge. NO la uses para promociones entre ramas de ambiente (release-promotion) ni para el commit en sí (ship-changes).
---

# Flujo de un PR

El PR es el registro del cambio: work item, pruebas, riesgo. Aunque trabaje una sola persona, es
obligatorio. Lo que más daño ha hecho es dar por cerrado algo que el gestor no fusionó.

## Crear

1. Rama `<id>-<slug>`; título `PBI <id>: ...` o `Bug <id>: ...` con el tipo **real** (ver
   `work-item-hygiene`); work item enlazado (la política de la rama suele bloquear sin enlace).
2. Descripción desde la plantilla (`docs/02_governance_templates/pull-request-description-template.md`):
   qué cambia, por qué, reglas de negocio aplicadas, cómo se probó, riesgos y despliegue, otros repos
   afectados. Respeta el tope de caracteres del gestor; el detalle va a los commits y a documentos.
3. Un PR por work item y por repo afectado. Un PR de lote existe solo como paquete de correcciones de una
   ronda de pruebas declarada.
4. Sin pipeline de pruebas en el PR, di en la descripción que la suite completa corrió en local.
5. Un PR subido sin work item en un repo con política de enlace queda bloqueado. No lo saltes: crea el
   work item y enlaza el PR.

## Tres estados distintos

Reporta siempre cuál es: **abierto**, **aprobado**, **completado**.
- Abrir un PR está dentro del flujo del work item.
- **Aprobar** solo si la persona lo pide («si está correcto, apruébalo»). Aprobar no es completar.
- **Completar o fusionar** solo con orden explícita y literal. Un «sí» a una cosa no se extiende a la
  vecina. Nunca uses una vía lateral (saltar la política de CI, votar por API directa tras un rechazo).
  Si algo bloquea, pregunta.

## Seguir: el 200 no es un merge

Completar es **asíncrono**. El gestor responde 200 cuando acepta la petición; el merge corre después y
puede fallar por conflictos o política, dejando el PR activo.
1. Espera a ver `status = completed` (y el commit de merge presente). Compruébalo con la herramienta de
   estado, no con el código HTTP.
2. Si queda activo: es el resultado, no un éxito parcial. No muevas el work item a Done ni sincronices main.
3. «Build en cola» eterno suele ser un PR con conflictos con la rama destino: integra el destino en tu rama
   (`git merge origin/<destino>`), resuelve, sube. `git merge-tree --write-tree origin/<destino> <rama>`
   confirma que no habrá conflictos.
4. Conflictos típicos: archivos donde todas las ramas insertan arriba (registros, CHANGELOG). Conserva ambos
   lados en orden.
5. En documentos de larga vida (hallazgos numerados, versiones de CHANGELOG, prefijos `NN_`) renumera lo
   propio al siguiente libre antes de aprobar, y busca con `grep` las referencias al número viejo.

## Cerrar

- **Un merge a la vez.** Cada fusión puede caducar la validación de los demás; encadenar cierres en
  paralelo sobrecarga la cola. Un PR, espera, el siguiente.
- Orden: desplegar desde la rama, verificar con éxito, **después** fusionar. Si la verificación falla,
  entiende por qué antes.
- Ejecuta el comando de cierre como comando simple, uno por llamada, en segundo plano; los comandos
  compuestos de aprobar y completar suelen ser bloqueados por el control de permisos.
- Tras fusionar: vuelve a la rama principal y actualízala; el work item pasa a Done solo según la
  definición del proyecto (`work-item-hygiene`).

## Lectura compacta

Para ver votos, estado de merge, hilos humanos activos y último build, usa un resumen de una línea por
dato, no el JSON crudo. Si publicas hallazgos de revisión bajo la identidad de la persona, márcalos como
«revisión asistida» y reproduce cada fallo con el comando oficial completo antes de publicarlo; si retiras
uno, cierra el hilo y explica por qué.

## Revisión según el equipo

Un solo desarrollador: el autor puede aprobar su PR, y la descripción completa es la autorrevisión. Dos o
más: nadie aprueba su propio PR, los commits nuevos exigen reaprobar, los comentarios se resuelven antes de
fusionar.

## Checklist

- [ ] Título con tipo real, work item enlazado, descripción completa.
- [ ] Reporté abierto / aprobado / completado como estados separados.
- [ ] Solo aprobé o completé con orden explícita.
- [ ] Verifiqué `completed` en el gestor antes de decir «listo».
- [ ] Un merge a la vez; desplegué y verifiqué antes de fusionar.

## Relacionado

- `docs/04_workflows/pr-review-and-merge.md` y `docs/04_workflows/traceable-change-flow.md`
- `docs/04_workflows/protected-branch-policies.md`
- `docs/02_governance_templates/pull-request-description-template.md`
- `skills/ship-changes/SKILL.md`, `skills/release-promotion/SKILL.md`, `skills/authorization-boundaries/SKILL.md`
