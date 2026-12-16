---
name: session-handoff
description: Cerrar una sesión dejando el estado por escrito y arrancar una nueva sin perder nada. Úsala cuando el usuario diga "voy a cerrar la sesión", "haz el handoff", "retomamos mañana", "continúa donde quedamos", "se cortó la sesión", cuando el contexto esté por compactarse, o cuando empieces una sesión sobre un frente que otra sesión dejó abierto. NO la uses para preparar tareas para un modelo pequeño (eso es small-model-handoff).
---

# Handoff entre sesiones

El chat no es memoria. Lo que no queda en un documento, en el tracker o en git se pierde en el siguiente
corte, y la sesión nueva lo redescubre a un costo alto o, peor, lo reabre.

## Cerrar una sesión

Escribe el documento de traspaso con la plantilla (`docs/02_governance_templates/session-handoff-template.md`).
Contenido mínimo:

1. **Fecha de corte.** Todo estado lleva fecha; «el código manda sobre el documento».
2. **Prompt de arranque** para copiar y pegar: rol, qué leer y en qué orden, reglas obligatorias, y
   «confirma con un resumen de 5 líneas lo que entendiste antes de actuar».
3. **Ya está hecho, no lo rehagas**, con fechas.
4. **Pendientes** ordenados por urgencia y agrupados por quién (dueño, otro equipo, otra sesión), con de qué
   dependen. Tacha los cerrados con el hecho que los cerró.
5. **Decisiones cerradas, no reabrir**, con fecha y quién decidió. Registra también el motivo para que una
   sesión futura no las «restaure» creyendo corregir un error.
6. **Correcciones a notas anteriores**: lo que antes se afirmó y ya no es cierto, verificado contra git y
   contra el sistema.
7. **Qué NO hacer sin permiso explícito**: empujar a la rama principal, escribir en el gestor de tareas sin
   simulación, cambiar políticas o permisos, tocar archivos protegidos, escribir en bases externas,
   commitear secretos.
8. **Cómo repetir las consultas** y lecciones de entorno «para no redescubrir».
9. **Archivos de trabajo no durables**: qué se perderá y dónde está la copia buena.

Además, deja constancia donde corresponde: entrada de CHANGELOG, hallazgos del dominio en la base de
conocimiento, pendientes nuevos en el tracker, y la memoria del asistente corregida (marca como obsoletas
las entradas que ya no aplican).

## Arrancar una sesión nueva

1. Lee el archivo de entrada y el handoff **completo**; usa la plantilla de prompt
   (`docs/02_governance_templates/session-start-prompt-template.md`).
2. Obtén el estado real con **un** comando de estado (rama, cambios, PRs activos) en vez de varios sueltos.
   Verifica versiones y ramas antes de afirmar nada (`verify-before-claiming`).
3. Comprueba los requisitos de acceso (llave, token, hooks) con comandos que no impriman secretos. Una
   sesión nueva **no hereda credenciales por chat**: si falta el token o la llave, dilo y detente. Nunca
   copies secretos entre máquinas.
4. Confirma con un resumen corto lo que entendiste; la persona corrige antes de que actúes.

## Sesiones en paralelo

- Una sesión por rama de trabajo. Ambas pueden leer el gestor a la vez; solo una escribe en la misma rama.
- Antes de editar documentos: `git status` y `git pull`. Si hay conflicto, gana el código y el último commit
  de la persona; no se sobrescribe.
- En un árbol con trabajo ajeno sin commitear, prepara solo lo propio (por nombre de archivo, nunca
  `git add -A`). Si usas stash, con etiqueta propia y `apply`, no `pop`.
- Los archivos locales ignorados por git no viajan a un worktree: cópialos desde el checkout principal.
- Tras un corte de sesión o de equipo, comprueba el estado real (git, gestor, archivos) antes de continuar.

## Una sesión por work item

Cada compactación arrastra un resumen largo. Después de fusionar, el siguiente work item puede arrancar en
sesión nueva con el handoff y el comando de estado.

## Checklist de cierre

- [ ] Fecha de corte y prompt de arranque escritos.
- [ ] Hecho / pendiente / decidido separados; correcciones a notas viejas incluidas.
- [ ] Lista de «no hacer sin permiso» presente.
- [ ] Hallazgos en la base de conocimiento, pendientes en el tracker, memoria al día.
- [ ] Nada importante vive solo en el chat.

## Relacionado

- `docs/00_philosophy/session-continuity.md`
- `docs/02_governance_templates/session-handoff-template.md`
- `docs/02_governance_templates/session-start-prompt-template.md`
- `docs/00_philosophy/persistent-memory-pattern.md` y `docs/00_philosophy/multi-agent-doc-sync.md`
- `skills/project-onboarding/SKILL.md` y `skills/authorization-boundaries/SKILL.md`
