# Skills del framework

Una **skill** es un protocolo que se auto-dispara según la forma de la tarea, en vez de depender de que
el LLM recuerde leer un párrafo. La diferencia importa: una regla escrita en un documento de 400 líneas
se lee la primera sesión y se olvida; una skill con la descripción correcta se activa exactamente cuando
hace falta.

Estas veintitrés skills son **propias del framework** (MIT, sin dependencias de terceros) y codifican su
filosofía en forma ejecutable. Para skills de stack específico (React, .NET, Docker…) ver
[`CATALOG.md`](CATALOG.md), que apunta a los repos upstream sin redistribuirlos.

## Las skills

| Skill | Se dispara cuando | Evita |
|---|---|---|
| [verify-before-claiming](verify-before-claiming) | Estás por afirmar que algo existe, no existe, o está en uso | La clase de error más caro: una afirmación falsa dicha con confianza |
| [project-onboarding](project-onboarding) | Empieza una sesión o cambias de contexto | Gastar turnos adivinando el estado del repo |
| [safe-change-gate](safe-change-gate) | Vas a tocar datos, permisos, CI/CD, scripts o archivos protegidos | La clase entera de incidente que el checklist previene |
| [ship-changes](ship-changes) | El usuario dice "commitea", "sube", "despliega" | Saltarse el safety-check y desplegar a producción sin autorización |
| [incident-capture](incident-capture) | Algo se rompió y ya se diagnosticó la causa raíz | Que la lección se pierda y el error se repita |
| [doc-drift-check](doc-drift-check) | Antes de un PR o release | Documentación que miente sobre el código |
| [requirements-intake](requirements-intake) | Llega una petición de negocio sin especificar | Adivinar decisiones que sólo el negocio puede tomar |
| [pre-publication-audit](pre-publication-audit) | Un repo privado va a volverse público | Filtrar datos de cliente o secretos en el historial |
| [small-model-handoff](small-model-handoff) | Vas a trabajar con un modelo local o pequeño | Pedirle juicio a un modelo que no puede darlo |
| [ux-design-audit](ux-design-audit) | Vas a diseñar, revisar o auditar la usabilidad, copy o diseño visual de una interfaz | Interfaces con jerga técnica, estética genérica de IA, scrolls anidados o recortes |
| [production-readonly-diagnosis](production-readonly-diagnosis) | «En producción falla X», «diagnostica este caso» | Escribir en producción o diagnosticar sin dejar el método registrado |
| [release-promotion](release-promotion) | «Promueve a staging», «libera», «hotfix» | Arrastrar de más al promover o destruir la rama de ambiente |
| [ui-parity-validation](ui-parity-validation) | «Compara con la versión anterior», «se ve distinto» | Aprobar una migración de UI por impresión visual en vez de medir |
| [session-handoff](session-handoff) | «Cierro sesión», «haz el handoff», «retomamos» | Perder el estado entre sesiones o heredar credenciales por chat |
| [token-economy](token-economy) | Vas a leer un archivo grande o correr algo largo y ruidoso | Gastar contexto en lecturas repetidas, sondeos y salidas sin filtrar |
| [work-item-hygiene](work-item-hygiene) | «Crea el work item», «mueve a Done», «qué ID le pongo» | Inventar IDs, Tasks sin horas, estados incoherentes con el ambiente |
| [pr-flow](pr-flow) | «Abre el PR», «¿está fusionado?», «completa el PR» | Confundir PR abierto, aprobado y completado; fusionar sin orden |
| [knowledge-capture](knowledge-capture) | «Documenta esto» o al descubrir algo del dominio | Investigar dos veces lo mismo y hallazgos que no quedan registrados |
| [acceptance-testing](acceptance-testing) | «Plan de aceptación», «¿podemos pasar a producción?» | Salir a producción sin Go/No-go escrito ni riesgo aceptado por escrito |
| [discovery-first](discovery-first) | Petición grande o ambigua, «analiza cómo hacerlo» | Construir antes de entender y reabrir decisiones ya tomadas |
| [backup-before-risk](backup-before-risk) | «Voy a migrar», «toca el compose», «haz un rollback» | Cambios riesgosos sin respaldo restaurable ni rollback ensayado |
| [windows-shell-safety](windows-shell-safety) | Pasar código con comillas a un shell, errores de EOF o stderr | Las trampas de PowerShell 5.1, Git Bash y herramientas de Windows |
| [authorization-boundaries](authorization-boundaries) | Antes de escribir en el gestor, desplegar, tocar producción, borrar o enviar | Dar por autorizado lo que no lo está; tratar una notificación como aprobación |

Si tuvieras que instalar sólo dos: **`verify-before-claiming`** y **`safe-change-gate`**. Son las que
atacan los dos modos de falla más caros. Para un equipo que trabaja con un asistente que ejecuta cambios de
punta a punta, agrega `authorization-boundaries`, `pr-flow` y `token-economy`: cubren los límites de
autonomía, el cierre correcto de un PR y el gasto de contexto.

## Instalación

Una skill se escribe **una sola vez** en formato Agent Skills (`SKILL.md` con frontmatter `name` +
`description`) y el instalador la traduce al formato nativo de cada herramienta. No se mantienen copias
a mano.

```bash
# Ver qué hay disponible
bash scripts/install-skills.sh --list

# Instalar todas en un proyecto, para Claude Code
bash scripts/install-skills.sh --target /ruta/a/mi-proyecto --tool claude

# Sólo dos skills, para Cursor
bash scripts/install-skills.sh --target . --tool cursor --skills verify-before-claiming,safe-change-gate

# Todas las herramientas a la vez (útil si el equipo usa varias)
bash scripts/install-skills.sh --target . --tool all

# Ver qué haría sin escribir nada
bash scripts/install-skills.sh --target . --tool all --dry-run
```

En Windows: `powershell -File scripts/install-skills.ps1 -Target . -Tool claude`. Ambos scripts son
funcionalmente equivalentes y producen los mismos archivos.

### Qué genera para cada herramienta

| `--tool` | Genera | Activación |
|---|---|---|
| `claude` | `.claude/skills/<n>/SKILL.md` | Automática por `description` |
| `cursor` | `.cursor/rules/<n>.mdc` | Automática (`alwaysApply: false`, el modelo decide) |
| `copilot` | `.github/instructions/<n>.instructions.md` | Automática (`applyTo: '**'`) |
| `windsurf` | `.windsurf/rules/<n>.md` | Automática (`trigger: model_decision`) |
| `continue` | `.continue/rules/<n>.md` | Automática — la vía para modelos locales vía Continue.dev |
| `gemini` | (generado) `.gemini/skills-playbook.md` | Manual: agrega `@.gemini/skills-playbook.md` a tu `GEMINI.md` |
| `codex` | `.agent-skills-playbook.md` | Manual: refiérelo desde tu `AGENTS.md` |
| `generic` | `LLM_PLAYBOOK.md` | Manual: pégalo como system prompt |

Las tres últimas concatenan todas las skills en **un solo archivo con tabla de ruteo** al principio. Es
la vía para cualquier herramienta o modelo sin soporte nativo de skills — ver
[`working-with-small-models.md`](../docs/00_philosophy/working-with-small-models.md).

Los detalles por herramienta (incluido ChatGPT, Ollama y LM Studio) están en
[`docs/01_bootstrap/llm-setup-guide.md`](../docs/01_bootstrap/llm-setup-guide.md).

### Seguridad al instalar

El instalador **nunca sobrescribe un archivo que no generó él mismo**. Si ya tienes una regla escrita a
mano en `.cursor/rules/`, la deja intacta y avisa. Con `--force` la respalda como `<archivo>.bak` antes de
reemplazarla. Los archivos que sí generó se resincronizan en silencio, así que correr el instalador de
nuevo después de editar una skill es seguro e idempotente.

## Escribir una skill nueva

```
skills/mi-skill/SKILL.md
```

```markdown
---
name: mi-skill
description: Qué hace y CUÁNDO usarla. Incluye los disparadores literales que un usuario diría.
---

# Título

Cuerpo: el procedimiento, los antipatrones, un checklist.
```

Lo único que determina si una skill se activa es su **`description`**. Reglas que funcionan:

- Empieza con el verbo de la acción, no con "Esta skill...".
- Incluye los **disparadores literales**: las frases exactas que un usuario diría ("commitea esto",
  "se cayó producción"). El modelo hace *matching* contra esas frases.
- Declara explícitamente cuándo **NO** usarla. Una skill que se activa de más es peor que una que no se
  activa: consume contexto y entrena al usuario a ignorarla.
- Mantén el cuerpo bajo ~200 líneas. Si necesita más, divídelo en archivos auxiliares que el `SKILL.md`
  referencie con rutas relativas.

Después de crearla, corre el instalador de nuevo para propagarla a todas las herramientas.

## Relacionado

- [`docs/03_architecture_patterns/skills-and-triggers.md`](../docs/03_architecture_patterns/skills-and-triggers.md)
  — cuándo un protocolo merece ser skill y cuándo alcanza con un párrafo.
- [`docs/03_architecture_patterns/universal-multi-ai-setup.md`](../docs/03_architecture_patterns/universal-multi-ai-setup.md)
  — la misma idea aplicada a la guía de entrada.
- [`CATALOG.md`](CATALOG.md) — skills externas por stack, con su licencia.
