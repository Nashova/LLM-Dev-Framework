---
name: windows-shell-safety
description: Evitar las trampas de PowerShell 5.1, Git Bash y herramientas de Windows antes de escribir o ejecutar comandos. Úsala cuando trabajes en Windows y vayas a pasar código con comillas a un shell, ejecutar un .ps1, usar npm o npx desde un subproceso, correr un script con rutas que empiezan con /, lanzar un proceso largo, guardar archivos con acentos, o cuando un comando falle con errores de comillas, EOF inesperado o texto en stderr. NO la uses para sistemas Linux nativos.
---

# Seguridad de shell en Windows

Un comando atraviesa varias capas (el shell local, SSH, el shell remoto, `docker exec`) y cada una
reinterpreta comillas, barras invertidas y el carácter de escape. Los errores de comillas fueron la causa
más repetida de fallos en un proyecto real.

## 1. El código nunca viaja como argumento

1. Todo texto con comillas, barras, `$` o acentos graves (SQL, JSON, scripts, parches) se escribe a un
   **archivo** con la herramienta de escritura y se ejecuta el archivo. Nada de heredocs, `echo` ni
   `-c "..."` con comillas anidadas.
2. Para ejecutar en un servidor o contenedor remoto entrega el archivo por stdin:
   `scripts/run-remote.sh --target usuario@host --file consulta.py`.
3. Para cambiar archivos: la herramienta de edición, o un `.py` corto con `scripts/patchlib.py`. No uses
   `sed -i` con símbolos: puede no cambiar nada y no avisar.
4. En PowerShell, cadenas con símbolos en here-string de comillas simples; el cierre `'@` va en la columna 0.
5. Con `ssh`, solo comandos cortos de una capa, sin comillas anidadas.
6. Si ya escapaste dos veces, **para** y escribe un archivo.
7. Parches con texto de otro lenguaje (JS dentro de Python): las secuencias `\n` pueden volverse saltos
   reales. Usa la herramienta de edición o construye la barra con `chr(92)`, y corre las pruebas de ese
   archivo de inmediato. Al reemplazar texto en archivos de Windows, normaliza `\r\n` y restáuralo al guardar.

## 2. Política de ejecución y subprocesos

- `npm` y `npx` se resuelven a `.ps1` bloqueados por la ExecutionPolicy: llama `cmd /c "npm ..."` o el
  `.cmd`. Tus propios scripts: `powershell -NoProfile -ExecutionPolicy Bypass -File script.ps1`. Nunca
  cambies la política del sistema.

## 3. `$ErrorActionPreference` y stderr

- Con `Stop`, cualquier texto en stderr de un programa nativo (avisos de git, de SSH, de docker) se vuelve
  error terminante y aborta el script a medias. Dentro de scripts que llaman git, docker o npm usa `Continue`
  y revisa `$LASTEXITCODE`.
- **No uses `2>&1` sobre ejecutables nativos en PowerShell 5.1**: envuelve las líneas en `ErrorRecord` y
  pone `$?` en falso aun con exit 0. Ejecuta los scripts a secas, sin redirecciones ni tuberías.
- Si un script de envío se abortó, comprueba con `git ls-remote` si el push ya llegó antes de reintentar.

## 4. Codificación

- 5.1 lee los `.ps1` sin BOM como ANSI. Con caracteres no ASCII, guarda con BOM; sin BOM, ASCII puro (incluidos
  los guiones largos y las comillas tipográficas, que se leen como delimitadores).
- No edites UTF-8 con `Get-Content` o `Set-Content`: cambian la codificación. Para datos que consumen otras
  herramientas escribe UTF-8 sin BOM.
- Para texto con acentos hacia una API, envía bytes con charset explícito; los títulos, en ASCII.
- Python bajo cp1252: `python -X utf8` o `PYTHONUTF8=1`.

## 5. Git Bash y rutas

- Git Bash convierte los argumentos que empiezan con `/` (`/api/x` se vuelve `C:/Program Files/Git/api/x`).
  Anteponer `MSYS_NO_PATHCONV=1` o ejecuta desde PowerShell.
- Si PowerShell resuelve `tar` al de Git Bash en lugar del de Windows, el empaquetado falla: fija la ruta
  del sistema.
- Los `.sh` que correrán en Linux o en contenedores deben ser LF (`*.sh text eol=lf` en `.gitattributes`).
  Con CRLF fallan con `set: -` o rutas con `\r`.

## 6. Procesos largos y detención

- Sin tuberías en servidores (con `| head` terminan solos cuando se cierra la tubería). Lánzalos en segundo
  plano con salida a archivo y lee solo la cola. No uses `&` de Bash para un script de PowerShell.
- **Nunca detengas procesos por nombre** (`taskkill /IM node.exe` mata procesos ajenos). Busca el PID por
  puerto, confirma por línea de comando que es el tuyo y entonces `Stop-Process -Id`.
- Una sola carga pesada (Docker, build, suite) a la vez en equipos de poca RAM.

## 7. Misceláneo que ya costó tiempo

- Un parámetro con coma puede resolverse como un solo valor y dar «0 archivos» sin error: pasa uno por vez.
- Rutas con barra invertida: `.as_posix()` al enviarlas a otro sistema.
- `ConvertTo-Json -AsArray` no existe en 5.1.
- Un `.js` con JSX falla en el build: nómbralo `.jsx`.
- Los archivos ignorados por git no viajan a un worktree.

## Checklist

- [ ] Ningún código con comillas viaja como argumento: va en archivo.
- [ ] Scripts propios con `-ExecutionPolicy Bypass -File`; sin `2>&1` sobre nativos.
- [ ] `.ps1` con BOM o ASCII puro; `.sh` en LF.
- [ ] `MSYS_NO_PATHCONV=1` si hay rutas con `/` en Git Bash.
- [ ] Proceso largo en segundo plano; detención por PID confirmado.

## Relacionado

- `docs/03_architecture_patterns/windows-shell-pitfalls.md`
- `docs/03_architecture_patterns/encoding-and-text-hygiene.md`
- `scripts/run-remote.sh`, `scripts/patchlib.py`, `scripts/compact-run.sh`
- `skills/token-economy/SKILL.md` y `skills/ship-changes/SKILL.md`
