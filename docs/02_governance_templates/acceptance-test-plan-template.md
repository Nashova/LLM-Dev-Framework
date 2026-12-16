# Plantilla: Plan de pruebas de aceptación (ambiente previo a producción)

> **Cuándo usarla:** antes de promover un release del ambiente previo (staging) a producción. **Quién la llena:** quien coordina la liberación; el dueño fija el criterio de bloqueo **antes** de probar. Los resultados se registran en [acceptance-test-results-template.md](acceptance-test-results-template.md). Flujo: [acceptance-testing-pre-production.md](../04_workflows/acceptance-testing-pre-production.md).

Nombre de archivo sugerido: `PLAN_Pruebas_Aceptacion_<origen>_a_<destino>_<AAAA-MM-DD>.md`.

---

## Esqueleto

```markdown
# PLAN: Pruebas de aceptación [ambiente previo] -> [producción]

## 0. Criterio del dueño
<!-- Se fija antes de probar. -->
- **Bloquea el release:** [p. ej. pérdida o corrupción de datos, error 500 repetible, diferencia entre lo desplegado y la rama, falla de severidad 1-2 sin aprobar].
- **No bloquea:** [p. ej. defectos cosméticos, diferencias ya documentadas].

## 1. Alcance del release
Medido con un script, no a mano.
| Repositorio | Commits por promover | Falta promover antes de probar | Migraciones nuevas |
|---|---|---|---|

## 2. Bloqueantes antes de empezar
- [ ] Lo pendiente se promovió **antes** de probar.
- [ ] La versión desplegada coincide con la rama (commit o hash del bundle verificado).
- [ ] Confirmado a qué base de datos apunta el ambiente de pruebas (no se asume).
- [ ] Respaldo hecho y plan de reversa escrito.
- [ ] Datos de prueba preparados (ver sección 6).
- [ ] Los procesos reales (workers, colas, tareas programadas) están levantados.

## 3. Matriz por bloques
| ID | Verificación | Evidencia (respuesta de API o captura sin datos reales) | Resultado |
|---|---|---|---|
| **A. Humo y plataforma** | | | |
| A1 | Healthcheck y versión desplegada | | OK / FALLA(bug) / N/A |
| **B. [Flujo principal 1]** | | | |
| **C. [Flujo principal 2]** | | | |
| **D. Permisos y tipos de sesión** | | | |
| **E. Reportes y archivos generados** | | | |
| **F. Procesos en segundo plano** | | | |
| **G. Integraciones externas** | | | |
| **H. No funcionales (tiempos, tamaños grandes)** | | | |
| **I. Migraciones y datos** | | | |

## 4. Defectos abiertos conocidos
| Bug | Severidad | Resumen | ¿Bloquea? |
|---|---|---|---|

## 5. Criterios Go / No-go
- **Go:** todo OK; sin fallas de severidad 1-2 sin aprobar; tiempos de referencia dentro del rango; respaldo hecho y reversa escrita.
- **No-go:** pérdida o corrupción de datos; error 500 repetible; diferencia entre lo desplegado y la rama.
- **Zona gris:** [quién decide y con qué información].

## 6. Datos de prueba y limpieza
- Se escribe solo en ambientes de prueba, con datos propios marcados «PRUEBA».
- Todo lo creado se inventaría y se borra; la limpieza se verifica con un 404 o una consulta.
- Lo que no puede borrarse se anota «queda a propósito».
- Todo correo de prueba va a una dirección del propio equipo; en una herramienta sin modo de prueba, quita los filtros antes de enviar.
- Nunca se toca producción.

## 7. Cómo se ejecutó
[Herramientas, sesión de prueba, quién, fecha.]
```

---

## Reglas de llenado

- **El criterio de bloqueo se escribe antes de ejecutar.** Decidirlo después, con los hallazgos delante, contamina el juicio.
- Cada fila de la matriz termina con evidencia o con la razón de no haberse ejecutado. «Sin ejecutar» nunca se marca OK.
- Verifica qué base usa el ambiente; una suposición falsa («apunta a la base de desarrollo») invalida la matriz. Registra la decisión del dueño sobre ambientes designados como de pruebas para no volver a preguntar ([test-data-and-environments.md](../04_workflows/test-data-and-environments.md)).
- El alcance (sección 1) sale de un diff medido, no de la memoria ni de títulos de PR.
- Las pruebas con efecto irreversible (enviar un correo real) esperan autorización expresa del dueño.
- Una prueba de capacidad en un ambiente pequeño que tumba el servicio es un hallazgo de capacidad, no necesariamente un defecto de código: sepáralo.
- Evidencia sin datos reales: nada de capturas con datos de clientes ni tokens.

## Relacionado
[acceptance-test-results-template.md](acceptance-test-results-template.md) · [known-issues-list-template.md](known-issues-list-template.md) · [release-promotion.md](../04_workflows/release-promotion.md) · [acceptance-testing skill](../../skills/acceptance-testing/SKILL.md)
