# Flujo: aceptación del ambiente previo a producción antes de promover

Cómo ejecutar una ronda de pruebas de aceptación en el ambiente previo a producción (QA o staging) con un
criterio de Go/No-go escrito antes de probar, evidencia por bloque, decisiones del dueño por hallazgo y
riesgo aceptado por escrito para lo que no se ejecutó.

## Propósito

Que la decisión de promover a producción se tome con evidencia y no por sensación. La ronda produce dos
documentos: el plan ([acceptance-test-plan-template.md](../02_governance_templates/acceptance-test-plan-template.md))
y los resultados ([acceptance-test-results-template.md](../02_governance_templates/acceptance-test-results-template.md)).

## Cuándo aplica

- Antes de promover un conjunto de cambios de un ambiente previo a producción.
- Cuando el release arrastra migraciones, cambios de rendimiento o cambios en varios repositorios.

No sustituye la validación posterior al despliegue ([post-release-validation.md](post-release-validation.md)),
que ocurre ya en producción.

## Precondiciones

- Un dueño que decide el Go/No-go y confirma qué ambientes son de pruebas (ver
  [test-data-and-environments.md](test-data-and-environments.md)).
- Respaldo del ambiente y plan de reversa escrito.
- Datos de prueba propios, marcados como tales, y una forma de borrarlos.
- Los componentes reales levantados (procesos en segundo plano incluidos), no solo la API.

## Pasos

1. **Escribe el criterio Go/No-go antes de probar.** Ejemplo de criterio:
   - Go: todo OK, sin fallas de severidad alta sin aprobar, tiempos de referencia dentro del rango, respaldo
     hecho y reversa escrita.
   - No-go: pérdida o corrupción de datos, error 500 repetible, o diferencia entre lo desplegado y la rama.
   Fijarlo antes evita ajustar el criterio al resultado.
2. **Mide el alcance del release con un script**: commits por repositorio, qué falta promover antes de
   probar y migraciones nuevas. Promueve lo pendiente **antes** de probar, no después.
3. **Verifica la versión desplegada contra la rama** (commit, hash del bundle, etiqueta de imagen). Probar
   una versión distinta de la que se va a promover invalida toda la ronda.
4. **Confirma a qué base apunta el ambiente** y qué ve el mismo usuario en él. Una suposición como «el
   ambiente previo apunta a la base de desarrollo» puede ser falsa: los datos no coincidirían.
5. **Arma la matriz por bloques** (humo y plataforma, cada flujo principal, reportes, no funcionales):

   | ID | Verificación | Evidencia | Resultado |
   |----|--------------|-----------|-----------|
   | B3 | Guardar un registro grande | Respuesta de API; captura sin datos reales | OK / FALLA(bug) / N/A |

   La evidencia es una respuesta de API o una captura sin datos reales. Un resultado sin ejecutar **nunca**
   se marca OK: se lista con su motivo.
6. **Lista los defectos conocidos con «¿bloquea?»** (bug, severidad, resumen, decisión). Así la ronda no
   redescubre lo ya sabido.
7. **Registra los hallazgos sin interrumpir la ronda.** Cada uno con causa verificada en logs o código,
   severidad y, si aplica, el bug de seguimiento. No corrijas hallazgo por hallazgo durante la ronda.
8. **El dueño decide por hallazgo**: «otra ola», «sin cambio» o «se acepta». Se registra en una tabla de
   hallazgo, decisión y motivo.
9. **Agrupa lo no bloqueante en un solo Bug de «ola siguiente»**, con una Task por hallazgo. Si ya existe un
   Bug del tema, reutilízalo. Los bloqueantes se corrigen en un solo paquete.
10. **Acepta por escrito el riesgo de lo no ejecutado.** Una sección «Sin ejecutar y por qué» y otra
    «Aceptación de riesgo» con qué casos, qué podría pasar, quién lo acepta y cuándo. Las pruebas con
    efectos irreversibles (enviar un correo real) quedan sin ejecutar hasta que el dueño las autorice.
11. **Limpia y verifica.** Inventario de lo creado por pasada y lo borrado, comprobado con una consulta que
    devuelve 404. Lo que no se puede borrar (sin herramienta de baja) se anota «queda a propósito».
12. **Decide Go o No-go** contra el criterio del paso 1 y los hallazgos abiertos.

## Prueba de capacidad: no es evidencia de defecto

Una prueba de capacidad en un ambiente chico puede tumbar el servicio y **no prueba un defecto de código**.
En un caso real, guardar un registro muy grande dejó la API sin responder varios minutos: el host tenía poca
memoria con swap saturado, el proceso en segundo plano no tenía límite y se reinició por política. Trata la
capacidad del ambiente como un discovery aparte, no como un hallazgo bloqueante del release. Una tarea pesada
a la vez y un límite de memoria por contenedor son parte de la preparación (ver
`../03_architecture_patterns/limited-machine-discipline.md`).

## Verificación

- La matriz está llena y cada fila tiene evidencia o razón de no ejecución.
- El Go/No-go se evalúa contra el criterio escrito y la lista de defectos abiertos.
- El inventario de datos de prueba coincide con la limpieza verificada.
- Las decisiones del dueño y el riesgo aceptado tienen fecha y nombre del que decide.
- La lista de hallazgos no bloqueantes existe como un único Bug con Tasks y horas.

## Ejemplo real (ecosistema multi-repo)

Una ronda en el ambiente previo a producción, con una matriz de nueve bloques, produjo una docena larga de hallazgos.
Ninguno bloqueó: el dueño los envió a un solo Bug de la ola siguiente con una Task por hallazgo. Una prueba
con un registro enorme tumbó la API del ambiente por falta de memoria; se separó como capacidad y no como
defecto. Varias pruebas con efecto real quedaron sin ejecutar y se aceptaron por escrito. Un cambio de
decisión del dueño sobre qué ambiente era de pruebas permitió ejecutar después las pruebas pendientes, y la
nota antigua se marcó «reemplazada».

## Errores frecuentes

- Escribir el criterio después de ver los resultados.
- Probar sin comprobar qué versión está desplegada ni a qué base apunta el ambiente.
- Marcar OK lo que no se ejecutó.
- Un PR por hallazgo en lugar de un paquete (salvo hotfix urgente).
- Dejar datos de prueba sin inventario ni comprobación de borrado.
- Tratar un colapso por falta de recursos del ambiente como defecto del código.
- Probar con filtros activos en una herramienta sin modo de prueba y enviar a usuarios reales: quita los
  filtros y agrega solo la dirección propia.

## Checklist

- [ ] Criterio Go/No-go escrito antes de la primera prueba.
- [ ] Diff del release medido por script; pendientes promovidos; migraciones listadas.
- [ ] Versión desplegada verificada contra la rama; base del ambiente confirmada.
- [ ] Matriz con evidencia; defectos conocidos con «¿bloquea?».
- [ ] Decisión del dueño por hallazgo; no bloqueantes en un solo Bug.
- [ ] Sin ejecutar y por qué; riesgo aceptado por escrito.
- [ ] Datos de prueba inventariados y limpieza verificada con 404.
- [ ] Respaldo y plan de reversa antes de promover.

## Relacionado

- [acceptance-test-plan-template.md](../02_governance_templates/acceptance-test-plan-template.md)
- [acceptance-test-results-template.md](../02_governance_templates/acceptance-test-results-template.md)
- [known-issues-list-template.md](../02_governance_templates/known-issues-list-template.md)
- [release-promotion.md](release-promotion.md)
- [post-release-validation.md](post-release-validation.md)
- [test-data-and-environments.md](test-data-and-environments.md)
- [backup-baseline-rollback.md](backup-baseline-rollback.md)
- `../../skills/acceptance-testing/SKILL.md`
