# Plantilla: Handoff de sesión (traspaso entre sesiones de IA)

**Cuándo usarla:** al cerrar una sesión que deja un frente abierto, o al dividir el trabajo entre dos sesiones. Permite que una sesión nueva continúe **sin el chat anterior**.
**Quién la llena:** la sesión que cierra (o la persona que la supervisa). La sesión que recibe la lee completa antes de actuar.

Principio: el handoff no hereda notas, las **verifica y corrige**. Ver [continuidad de sesiones](../00_philosophy/session-continuity.md), el flujo de [onboarding](../04_workflows/onboarding-new-developer.md) y la plantilla del [prompt de arranque](session-start-prompt-template.md). La skill [session-handoff](../../skills/session-handoff/SKILL.md) automatiza su redacción.

---

## Esqueleto base

```markdown
# Handoff: [frente de trabajo]

**Fecha de corte:** [AAAA-MM-DD]. Todo lo que sigue se verificó contra el repositorio y el sistema en esa fecha.
**Regla de precedencia:** el código manda sobre la documentación; si este documento contradice a un archivo de reglas del proyecto, manda el archivo.
```

### 0. Prompt de arranque (copiar y pegar)
```text
Eres el asistente de [proyecto]. Abre el repositorio en [ruta relativa a la raíz].
Antes de hacer nada:
1. Lee, en este orden: [archivo de entrada], [este handoff], [guía de flujo de cambios].
2. Verifica la conexión con [comando de comprobación] SIN imprimir tokens ni contraseñas.
3. Haz git fetch y compara tu rama con la remota antes de afirmar estado alguno.
Reglas: el código manda; todo cambio parte de un work item real (no inventes IDs: pregunta);
no empujes a ramas protegidas; las escrituras en el gestor de trabajo se simulan primero;
no toques archivos protegidos salvo agregar líneas; no commitees secretos.
No escribas código hasta que la persona responsable confirme las decisiones pendientes
y exista un work item. Confirma con un resumen de 5 líneas lo que entendiste antes de actuar.
```

### 1. Orden de lectura
| # | Documento | Para qué | Tiempo |
|---|---|---|---|
| 1 | [archivo de entrada] | reglas y mapa | [5 min] |
| 2 | [documento] | [motivo] | [min] |

### 2. Ya está hecho: no lo rehagas
<!-- Lista con fecha y evidencia (PR, commit, despliegue). Lo que aquí figura no se vuelve a investigar. -->
- [Qué se hizo] ([fecha]; evidencia: [PR / commit]).

### 3. Correcciones a notas previas
<!-- Obligatoria. Qué afirmaban las notas anteriores y ya no es cierto, y cómo se comprobó. -->
| Nota previa decía | Estado real al corte | Cómo se verificó |
|---|---|---|
| [«los cambios X no están en producción»] | [se liberaron el día D] | [git, comparando árbol de ramas] |

### 4. Estado actual
Ramas, PR abiertos, ambientes, archivos locales no versionados y qué se perderá si se cierra el entorno (con la ubicación de la copia buena).

### 5. Pendientes por urgencia
| # | Pendiente | Quién | Depende de | Estado |
|---|---|---|---|---|
| 1 | [pendiente] | [persona o sesión] | [bloqueo] | [abierto / ~~cerrado: hecho el fecha~~] |

### 6. Decisiones ya tomadas (no reabrir)
<!-- Decisión, fecha, quién y alcance exacto. Ver decision-log-template.md. -->

### 7. Conexión en esta sesión
| Canal | Qué comprobar | Respuesta esperada |
|---|---|---|
| [git remoto] | [comando de solo lectura] | [qué debe verse] |

Sin secretos. Si falta un acceso, la sesión nueva lo dice y se detiene; no usa credenciales de otra máquina.

### 8. Lo que esta sesión NO debe hacer sin permiso explícito
- Empujar a la rama principal o a ramas de ambiente.
- Crear, mover, etiquetar o editar work items, o completar PR, sin simulación y confirmación.
- Cambiar políticas de rama, rama por defecto o permisos.
- Escribir en bases externas más allá de lo que ya hace la aplicación; borrar respaldos.
- Modificar archivos protegidos más allá de agregar líneas.
- Commitear secretos locales, credenciales o volcados con datos de clientes.

### 9. Lecciones de entorno «para no redescubrir»
<!-- Una línea por trampa, con el síntoma y la causa. -->

### 10. Cómo repetir las consultas
<!-- Comandos exactos de solo lectura que reproducen las cifras de este documento. -->

---

## Variante A: coordinación de dos sesiones

Agrega al handoff estas reglas de coordinación:
1. **Una sesión por repositorio o rama de trabajo.** Ambas pueden *leer* el mismo gestor o repositorio; solo una *escribe* en cada rama.
2. Antes de editar documentos: `git status` y `git pull` (la otra sesión pudo cambiarlos).
3. Si hay conflicto, **gana el código y el último commit de la persona responsable**; no se sobrescribe.
4. Cada sesión deja constancia al terminar: entrada en la bitácora ([bitacora-template](bitacora-template.md)), hallazgos en la base de conocimiento y pendientes en el tracker.
5. Stage solo lo propio: si el archivo tiene cambios sin commitear de la otra sesión, prepara en el índice únicamente tu cambio.
6. Una sola carga pesada de contenedores a la vez en la máquina compartida.

## Variante B: feature a construir

Sustituye las secciones 2 y 3 por:
- **Qué construir:** [una frase] y el criterio de terminado.
- **Tabla de tareas**

  | Tarea | Qué entrega | Secciones a leer |
  |---|---|---|
  | [T1] | [entregable] | [documento § n] |

- **Orden sugerido** y dependencias entre tareas.
- **Reglas innegociables** y **decisiones ya tomadas (no reabrir)**.
- **Puntos técnicos** para quien construye (zonas sensibles, archivos protegidos).
- Regla de negocio desconocida: pregunta primero y luego regístrala en el [registro de reglas](business-rules-registry-template.md).

---

## Reglas de llenado

1. Escríbelo con **fecha de corte** y verifica cada afirmación de estado con `git fetch` y el sistema real, no con tus notas.
2. Una corrección se fecha y dice cómo se comprobó; no se borra la nota errónea en silencio.
3. Los pendientes se agrupan por persona y urgencia; lo cerrado se tacha con el hecho y la fecha.
4. Errores típicos: heredar «producción no tiene X» sin comprobarlo; omitir la sección 8; pegar tokens en el documento; dar por hecho que la sesión nueva tiene los mismos archivos locales.
5. Comprueba el resultado con la batería de la [plantilla de prompt de arranque](session-start-prompt-template.md): el primer movimiento de la sesión nueva debe ser verificar versiones y ramas.
