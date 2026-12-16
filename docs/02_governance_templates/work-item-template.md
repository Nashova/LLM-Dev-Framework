# Plantilla: Work item (PBI, Bug y Task)

**Cuándo usarla:** al registrar cualquier trabajo en el gestor de tareas (Azure DevOps, Jira, ClickUp, GitHub Issues u otro). Tres formatos: PBI (una capacidad que el usuario nota), Bug (algo que no se comporta como se esperaba) y Task (trabajo con entregable dentro de un PBI o Bug).
**Quién la llena:** quien registra el trabajo; el responsable la aprueba con la definición de listo.

Complementa a [requirement-spec-template](requirement-spec-template.md) (requisito de negocio) y a [requirements-tracking-template](requirements-tracking-template.md). Reglas de proceso en [work items y estimación](../04_workflows/work-items-and-estimation.md); la skill [work-item-hygiene](../../skills/work-item-hygiene/SKILL.md) las revisa.

---

## Reglas previas

1. **Una sola secuencia de IDs** para todos los tipos: el número no dice el tipo. Antes de titular una rama o un PR, consulta el tipo real por API. Nunca inventes un ID: pídelo o créalo (primero en simulación).
2. **Una petición por correo o ticket interno no es un work item:** se convierte en PBI o Bug antes de empezar.
3. Si el tablero se comparte con otros equipos, **etiqueta del proyecto** y, si existe, área o equipo propio en todo work item; sin etiqueta no sale en reportes ni auditorías.

## Convención de títulos

| Tipo | Formato | Ejemplo genérico |
|---|---|---|
| PBI | `<Módulo>: <capacidad que el usuario nota>` | `Pedidos: filtrar por estado y fecha` |
| Bug | `<Módulo>: <síntoma observable>` | `Pedidos: el total se guarda en 0 al editar una línea` |
| Task | `[<repo o área>] <verbo> + <objeto>` | `[Backend] Agregar validación de estado en el endpoint` |
| Task de QA | `[QA] Validar <id> en <ambiente>` | `[QA] Validar 123 en staging` |

Un PBI describe una **capacidad**, no un paso técnico. Los tipos de Task permitidos: `[Backend]`, `[Frontend]`, `[Docs]`, `[Spike]` (máximo 1 día) y `[QA]`.

---

## Esqueleto PBI

```markdown
Título: [Módulo]: [capacidad]
Etiquetas: [etiqueta del proyecto], [módulo]
Sprint: [se asigna al pasar a Committed]   Puntos: [1 | 2 | 3 | 5 | 8 | 13]   Prioridad: [Must / Should / Could / Won't | Por priorizar]

**Qué se pide y para qué:** [2-4 líneas, desde el punto de vista del usuario].
**Módulos afectados:** [lista].
**Dependencias:** [work items que bloquean o son bloqueados].
**Criterios de aceptación (verificables):**
- [ ] Dado [contexto], cuando [acción], entonces [resultado observable].
- [ ] [Criterio con dato concreto: código de respuesta, texto de mensaje, valor en pantalla].
**Fuera de alcance:** [lo que no se hace aquí].
```

## Esqueleto Bug

```markdown
Título: [Módulo]: [síntoma]
Severidad: [crítica / alta / media / baja]   Ambiente y fecha: [ambiente, AAAA-MM-DD hh:mm]

**Qué pasó:** [lo observado, con el mensaje exacto].
**Qué se esperaba:** [comportamiento correcto].
**Pasos para reproducir:**
1. [paso]
2. [paso]
**Evidencia:** [captura o respuesta cruda, **sin contraseñas, tokens ni datos reales de clientes**].
**Causa y corrección (al cerrar):** [causa verificada, archivo:línea, cambio hecho].
```

Un Bug sin pasos de reproducción no entra a un sprint.

## Esqueleto Task

```markdown
Título: [Backend] [verbo + objeto]
Padre: [PBI o Bug]   Actividad: [Development / Documentation / Testing / Design]   Dueño: [persona]
Horas: Estimadas [1-8]   Trabajadas [0]   Restantes [= estimadas al crear]

**Qué se hace:** [entregable].
**Criterios de aceptación:** [cómo se sabe que terminó].
**Pendientes al cerrar:** [lo que quedó fuera, con enlace a su work item].
```

Una Task de más de 8 horas se divide. `Estimadas` no se cambia después de empezar (se conserva para comparar); cada sesión suma a `Trabajadas` y baja `Restantes`; al pasar a Done, `Restantes` queda en 0.

---

## Definición de listo (New -> Approved)

- **PBI:** qué se pide y para qué; criterios verificables; módulos afectados; dependencias.
- **Bug:** esperado vs observado; pasos de reproducción; ambiente y fecha; severidad; evidencia enmascarada.
- Sin esto no se aprueba.

## Definición de hecho (a Done)

- [ ] PR fusionado en la rama principal **y** cambio desplegado en el ambiente definido como destino de «Done».
- [ ] Criterios de aceptación verificados, con constancia en el work item.
- [ ] Verificación estática, suite de pruebas del backend y, si hubo frontend, compilación y pruebas del cliente en verde.
- [ ] Si cambió el esquema: migración idempotente y probada.
- [ ] Si cambió una regla de negocio, un archivo protegido o los permisos: documentos vivos actualizados en el mismo cambio.
- [ ] Hallazgos sobre servidores, tablas o procesos registrados en la base de conocimiento.
- [ ] Ninguna Task abierta; las cerradas con `Restantes` = 0.
- [ ] Esfuerzo en puntos asignado.

`Done` significa «en producción». Mientras un cambio esté fusionado pero no desplegado, el PBI sigue en Committed aunque sus Tasks estén en Done. Si solo existe un ambiente, el criterio es «fusionado + desplegado + verificado».

## Tasks: qué sí y qué no

Una Task es **trabajo con entregable**. No son Tasks: crear o fusionar el PR, desplegar, revisar; el gestor ya los registra. Excepción: `[QA] Validar <id>`, que puede cerrarse después de que el padre esté Done. Un PBI de 1-2 puntos puede no tener Tasks; de 3 o más se desglosa. **Todo PBI o Bug cierra con al menos una Task** con descripción completa y horas estimadas y trabajadas.

## Escala de estimación

| Puntos | Referencia |
|---|---|
| 1 | cambio puntual de un archivo, sin riesgo |
| 2 | un día, un módulo |
| 3 | dos o tres días, backend y frontend |
| 5 | una semana, o toca permisos, esquema o varias pantallas |
| 8 | más de una semana o integración sin precedente |
| 13 | señal de que hay que partirlo |

Los puntos no son horas ni se convierten.

---

## Reglas de llenado

1. Sin criterios verificables («funciona bien») no hay PBI: reescribe con dato observable.
2. Un hallazgo menor durante una prueba se convierte en work item o en una línea de «pendientes sin work item todavía»; nada se queda solo en el chat.
3. Las correcciones por lote se agrupan en un work item paraguas con Tasks, no en uno por cada hallazgo menor.
4. Errores típicos: titular con el tipo equivocado; Tasks que son pasos del flujo; PBI sin Task ni horas; cerrar a Done por «fusionado»; pegar evidencia con credenciales.
