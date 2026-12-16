# Scripts Operativos Universales

Colección de herramientas automatizadas (PowerShell `.ps1` para Windows y Bash `.sh` para Linux/macOS/WSL) diseñadas para diagnosticar, validar, conectar y desplegar proyectos con asistencia de IA.

## Catálogo de Scripts

| Script | Propósito | Cuándo se usa |
|---|---|---|
| `get-project-map.ps1` / `.sh` | Genera un mapa mental instantáneo del proyecto: ramas activas, archivos sin commitear, últimos commits, métricas por stack y puertos Docker. | **Al inicio de cada sesión** con el LLM o al cambiar de contexto. |
| `validate-knowledge-base.ps1` / `.sh` | Valida que el **archivo** de cada cita tipo `archivo:línea` en la documentación exista en el código activo (incluso en ramas no promovidas). No verifica que el número de línea siga siendo el correcto — eso requeriría anclar contenido, no solo rutas. Resuelve la cita relativa al documento que la cita, a la raíz del proyecto, a submódulos, y a los repos externos que declares en `KB_EXTERNAL_ROOTS` de `_config.*`. | **Antes de cualquier PR o release**, para evitar documentación que miente. |
| `bootstrap-ai.ps1` / `.sh` | Genera o sincroniza los puntos de entrada para Claude (`CLAUDE.md`), Antigravity/Gemini (`GEMINI.md`), la convención multi-agente (`AGENTS.md`), Cursor (`.cursorrules`), Windsurf (`.windsurfrules`) y Copilot (`.github/copilot-instructions.md`). Los destinos que caen en un subdirectorio reciben los enlaces relativos reescritos con el `../` de su profundidad. Nunca sobrescribe un archivo que no haya generado él mismo sin `-Force`/`--force`. | **Al iniciar el proyecto** o al modificar `AGENT_GUIDE.md`. |
| `sanitize-encoding.ps1` / `.sh` | Elimina de archivos ya UTF-8 los caracteres de control no compatibles con XML (`\x00`-`\x08`, `\x0B`-`\x0C`, `\x0E`-`\x1F`) y los reescribe sin BOM. Omite (nunca reescribe) cualquier archivo que no sea UTF-8 válido. Soporta `-DryRun`/`--dry-run`. | Cuando se detecta mojibake o errores de conversión en pipelines documentales. |
| `safety-check.ps1` / `.sh` | Chequeo de sintaxis/formato (Bash, Python y Rust vía `cargo fmt --check` / `cargo check`), line-endings LF en scripts shell y alerta de "archivos de alto riesgo modificados sin actualizar doc viva". | En local antes de commitear. |
| `ship.ps1` / `.sh` | Pipeline automatizado: safety-check -> commit -> deploy opcional -> push -> creación/actualización de PR vía API REST (GitHub / Azure DevOps / GitLab). | Para entregar cambios formalmente. |
| `git-provider-pr.ps1` / `.sh` | Cliente REST desacoplado de CLIs externos para interactuar con proveedores Git sin fallar bajo firewalls corporativos. | Invocado internamente por `ship`. |
| `install-skills.ps1` / `.sh` | Traduce las skills de `skills/` al formato nativo de 8 herramientas (Claude Code, Cursor, Copilot, Windsurf, Continue, Gemini, Codex, y un playbook genérico para modelos locales). Una skill se escribe una vez, no seis. | **Al iniciar el proyecto** y cada vez que se edite o agregue una skill. |
| `file-map.py` | **Mapa de un archivo grande** (Python, JS/TS, Markdown, PowerShell, Bash): funciones, clases o encabezados con su rango de líneas y un estimado de tokens. Flags: `--level N`, `--find texto`, `--json`, `--scan DIR --min-lines N`. Solo biblioteca estándar. | **Antes de leer un archivo de más de ~300 líneas**: se lee solo el tramo necesario (ver `token-economy-and-context.md`). |
| `patchlib.py` | Biblioteca de parches por ancla (`Patch(ruta).replace/insert_after/append/...`). Conserva el fin de línea del archivo, **exige ancla única por defecto** y falla en voz alta si no existe o es ambigua. `save(dry_run=True)` muestra el diff. | Para editar archivos con precisión desde un script, en vez de heredocs con comillas anidadas. |
| `ratchet.py` | Linter de reglas decididas con **línea base**: la deuda existente se congela y solo se bloquean violaciones nuevas. Flags: `--rules`, `--baseline`, `--freeze`, `--update-baseline`, `--changed-only RAMA`, `--no-baseline`, `--show-baseline`, `--quiet`. Reglas por regex en un JSON. | Como paso del `safety-check` o del pipeline, para introducir una regla sin congelar el proyecto (ver `ratchet-linter-baseline.md`). |
| `compact-run.ps1` / `.sh` | Ejecuta un comando ruidoso, guarda **toda** la salida en un archivo y muestra solo el código de salida real, el número de líneas, la cola y las líneas con aspecto de fallo. | Suites de pruebas, builds y envíos largos: lánzalo en segundo plano y no lo sondees. |
| `release-diff.ps1` / `.sh` | **Solo lectura.** Muestra qué arrastra promover una rama de ambiente a la siguiente: commits, PR fusionados, migraciones, posibles correcciones solo en destino y la diferencia de árbol. | **Antes de prometer** «liberar solo el cambio X» (ver `release-promotion.md`). |
| `repo-sync-check.ps1` / `.sh` | Estado de sincronización del repo raíz y de los repos de código que orquesta: `OK`, `ATRASADO`, `ADELANTADO`, `DIVERGIDO`, `DETACHED`, `SIN UPSTREAM`, `RAMA DE TRABAJO`, `FALTA`, `ERROR`. **Nunca** hace push, merge, rebase ni reset; `--sync` solo hace `pull --ff-only` en los atrasados con árbol limpio. | Al empezar la sesión y antes de afirmar que algo «no existe» en una rama. |
| `setup-git-hooks.ps1` / `.sh` + `hooks/` | Activa en el clon los hooks `commit-msg` (exige que el mensaje cite un work item o declare `no-work-item: motivo`) y `pre-push` (bloquea el push directo a ramas protegidas, con salida de emergencia explícita y registrada). | **Una vez por clon**; los hooks no se heredan al clonar. |
| `run-remote.ps1` / `.sh` | Ejecuta un **archivo** local en una máquina remota (o en un contenedor remoto) por stdin. El código nunca viaja como argumento. | Cuando haya que correr algo remoto con comillas complejas (ver `windows-shell-pitfalls.md`). |

## Dependencias

- **PowerShell 5.1+** para los `.ps1`; **Bash 4+** para los `.sh`. Cada script existe en ambos sabores.
- `git` en el `PATH` (todos).
- Los `.sh` que hablan con APIs de git (`git-provider-pr.sh`, y `ship.sh` por transitividad) requieren
  además **`curl`** y **`python3`** — `python3` se usa para parsear JSON sin depender de `jq`.
  `sanitize-encoding.sh` también requiere `python3`.
- `file-map.py`, `patchlib.py` y `ratchet.py` requieren **Python 3.8+** y solo usan la biblioteca estándar.
- `release-diff`, `repo-sync-check` y los hooks requieren solo `git`; los `.sh` de este bloque usan `bash` (en Windows, el de Git for Windows).
- `run-remote` requiere `ssh` con llaves; nunca pases contraseñas por la línea de comandos.
- `gh` CLI es **opcional**: si no está, `git-provider-pr` usa la API REST directamente.

Los tokens **nunca** se pasan como argumento de `curl` (serían visibles en `ps` para cualquier usuario
del host); viajan por stdin vía `curl --config -`. Ver `git-provider-pr.sh`.

### Convención de encoding en los `.ps1` (no es cosmética)

**Los `.ps1` de este framework se escriben en ASCII puro, sin acentos ni guiones largos.** No es una
preferencia de estilo: PowerShell 5.1 lee un archivo `.ps1` sin BOM como ANSI (CP1252), y varios
caracteres tipográficos comunes se decodifican como comillas que **PowerShell acepta como delimitador de
cadena**. Un guion largo `—` (`E2 80 94` en UTF-8) se convierte en `â€"`, cuyo último byte es `U+201D` —
una comilla de cierre. El resultado es que la cadena termina antes de tiempo y el script falla con una
cascada de errores de sintaxis que no señalan la línea culpable.

Al agregar o editar un `.ps1`, usa `--` en vez de `—` y `a` en vez de `á`. Los `.sh` y los `.md` no tienen
esta restricción: usan UTF-8 sin problema. Ver
[`encoding-and-text-hygiene.md`](../docs/03_architecture_patterns/encoding-and-text-hygiene.md).

## Cómo adaptar a un proyecto nuevo

1. Copia `_config.template.ps1` (o `.sh`) como `_config.ps1`/`_config.sh` y ajusta las variables básicas (archivos riesgosos, docs vivas, y `ADO_*` si usas Azure DevOps). Ese archivo **sí se commitea** en tu proyecto: no contiene secretos.
2. Crea el archivo de secretos gitignored que documenta [`secrets-management.md`](../docs/03_architecture_patterns/secrets-management.md) — solo si vas a usar `ship` con creación automática de PR.
3. Ejecuta `bootstrap-ai.ps1` (o `.sh`) para sincronizar las reglas en todas las herramientas de IA que tu equipo use.
4. Ejecuta `setup-git-hooks.ps1` (o `.sh`) **en cada clon**: activa el work item obligatorio en los commits y el bloqueo de push directo a ramas protegidas.
5. Ejecuta `get-project-map.ps1` para verificar el estado de partida.
6. Ejecuta `safety-check.ps1` para confirmar que los chequeos pasan en verde antes de tu primer commit.

## Convenciones de diseño de los scripts nuevos

Las comparten todos los scripts de esta carpeta y son lo que los hace baratos de usar por un LLM:

- **Salida corta y accionable**: una línea de resumen con el código de salida y, solo si hay problema, el detalle.
  Un script ruidoso se envuelve con `compact-run`.
- **Código de salida honesto**: `0` éxito, `1` hallazgo o fallo real, `2` error de uso. El de `compact-run` es el del
  comando ejecutado, nunca el de los filtros.
- **Solo lectura por defecto**: los que inspeccionan (`release-diff`, `repo-sync-check`) no modifican nada; los que
  escriben tienen un modo de simulación (`--dry-run`, `save(dry_run=True)`) y **simulan primero**.
- **Sin secretos en argumentos**: ni contraseñas ni tokens en la línea de comandos; llaves SSH o stdin.
- **Ayuda integrada**: `-h`/`--help` imprime el encabezado del script.
