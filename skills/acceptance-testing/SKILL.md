---
name: acceptance-testing
description: Ejecutar la aceptación del ambiente previo a producción con criterio Go/No-go fijado antes de probar. Úsala cuando el usuario diga "prueba staging antes de liberar", "plan de aceptación", "podemos pasar a producción?", "matriz de pruebas", "go/no-go", o cuando vayas a validar un release completo en el ambiente intermedio. NO la uses para la validación posterior al despliegue en producción (post-release-validation) ni para comparar dos versiones de UI (ui-parity-validation).
---

# Aceptación previa a producción

Es un plan escrito, ejecutado con evidencia y cerrado con una decisión del dueño. Lo que no se ejecutó se
declara, y el riesgo lo acepta una persona por escrito.

## 0. El criterio va antes de las pruebas

Con el dueño, fija **qué bloquea el release y qué no**. Criterio Go/No-go típico:
- **Go:** todo OK, sin fallas de severidad alta sin aprobar, tiempos de referencia dentro de rango, respaldo
  hecho y plan de reversa escrito.
- **No-go:** pérdida o corrupción de datos, error 500 repetible, o diferencia entre lo desplegado y la rama.

## 1. Preparación (bloqueantes)

1. Mide el diff del release con el script (`scripts/release-diff.sh`): commits por repo y **migraciones
   nuevas**. Promueve lo pendiente **antes** de probar.
2. **Verifica la versión desplegada contra la rama** (bundle o commit) antes de la primera prueba.
3. **Confirma a qué base apunta el ambiente.** Una suposición falsa («staging usa la base de desarrollo»)
   invalidó datos. Un host llamado «de pruebas» puede alojar datos vivos; esa clasificación la confirma el
   dueño y queda escrita con fecha.
4. Respaldo y plan de reversa ensayado (`backup-before-risk`).
5. Datos de prueba propios, marcados «PRUEBA», y el proceso real (worker, tareas) levantado.

## 2. Matriz por bloques

Plantilla: `docs/02_governance_templates/acceptance-test-plan-template.md`. Bloques de humo y plataforma,
cada flujo principal, reportes y no funcionales. Cada fila:
`ID | verificación | evidencia | resultado (OK / FALLA (bug) / N/A / sin ejecutar)`.

- Evidencia: respuesta de API o captura **sin datos reales**.
- Un resultado sin ejecutar **nunca** se marca OK: se lista con motivo.
- Escribe solo en ambientes de prueba que el dueño declaró como tales (la declaración vale por ambiente y
  por sesión). Los correos de prueba van solo a direcciones del equipo.
- Cada hallazgo con causa verificada en log o código, severidad y bug de seguimiento.
- Una prueba de capacidad en un ambiente chico puede tumbarlo: no es evidencia de defecto de código. Sepárala
  del resto y trátala como capacidad.

## 3. Defectos y decisión

1. Lista los defectos abiertos conocidos con «¿bloquea?».
2. El dueño decide por hallazgo (tabla `hallazgo | decisión | motivo`): bloquea, otra ola, sin cambio, se
   acepta.
3. Los hallazgos **no bloqueantes** se agrupan en **un solo Bug de la ola siguiente**, con una Task por
   hallazgo. Reutiliza un Bug existente si cubre el tema.
4. Los bloqueantes se corrigen en un único PR de paquete de correcciones, no uno por hallazgo.

## 4. Limpieza verificada

Inventaría lo creado por pasada y bórralo **verificando con 404** (o consulta equivalente). Lo que no se
puede borrar se anota «queda a propósito». Restaura las banderas que alteraste. Documenta qué se limpió.

## 5. Riesgo aceptado por escrito

El documento de resultados incluye «Sin ejecutar y por qué» y «Aceptación de riesgo por pruebas no
ejecutadas»: qué casos, qué podría pasar, quién lo acepta y cuándo. Las pruebas con efectos irreversibles
(un correo real, un envío a un tercero) quedan sin ejecutar hasta que el dueño las autorice.

## 6. Línea base de fallos preexistentes

Si la suite completa falla por el entorno, no afirmes «todo en verde». Compárala contra la rama base y
demuestra que los fallos son idénticos con y sin el cambio. Lee la línea de resumen («N ejemplos, M
fallos»), no el código de salida del último comando encadenado.

## Checklist

- [ ] Criterio Go/No-go escrito antes de probar.
- [ ] Versión desplegada y base de datos del ambiente verificadas.
- [ ] Respaldo y plan de reversa listos.
- [ ] Matriz con evidencia; nada sin ejecutar marcado como OK.
- [ ] Decisión del dueño por hallazgo; no bloqueantes en un solo Bug.
- [ ] Datos de prueba limpiados y verificados; riesgo aceptado por escrito.

## Relacionado

- `docs/04_workflows/acceptance-testing-pre-production.md`
- `docs/02_governance_templates/acceptance-test-plan-template.md` y `docs/02_governance_templates/acceptance-test-results-template.md`
- `docs/04_workflows/test-data-and-environments.md` y `docs/04_workflows/post-release-validation.md`
- `skills/release-promotion/SKILL.md` y `skills/backup-before-risk/SKILL.md`
