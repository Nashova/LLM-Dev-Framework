# Patrón: trampas de Windows, PowerShell 5.1 y Git Bash

Aplica a equipos que desarrollan en Windows con PowerShell 5.1, Git Bash y contenedores Linux, y a los asistentes de IA que ejecutan comandos en ese entorno. Amplía `encoding-and-text-hygiene.md` (BOM, mojibake, comillas tipográficas en `.ps1`), que no se repite aquí. Los comandos de esta lista son los errores que más tiempo costaron; la mayoría falla **sin avisar**.

## 1. El código nunca viaja como argumento

Un comando que escribes a mano atraviesa hasta cinco intérpretes (Bash local, PowerShell, `plink`, bash remoto, `docker exec`) y cada uno reinterpreta comillas, barras invertidas y comillas invertidas. Fallos reales: un heredoc con `unexpected EOF`; una barra invertida «comida» (`\\` se vuelve `\`); `\b` convertido en retroceso y `\1` en carácter de control; un `sed -i` con comillas invertidas que no cambió nada y no avisó; un parche de Python con texto JS dentro que convirtió los `\n` de las cadenas en saltos de línea reales y dejó el archivo sin compilar; un comando remoto con comillas escapadas que «no hacía nada» sin error.

**Regla:**

1. Todo código con comillas, barras, `$` o comillas invertidas se escribe a un archivo con la herramienta de escritura (nunca heredoc, `echo` ni `-c "..."`) y se ejecuta por stdin con una herramienta de ejecución remota que acepte el archivo: `.py` a `python -`, `.sh` a `sh -s`, `.sql` al cliente de la base.
2. Los cambios de archivos se hacen con la herramienta de edición o con un `.py` escrito a archivo. Para parches con barras invertidas, usa una librería de parches (`replace` con aserción de que el ancla existe y es única) o construye el carácter con `chr(92)`. Normaliza `\r\n` a `\n` antes de reemplazar y restáuralo al guardar.
3. Con `ssh` solo comandos cortos de una capa, sin comillas anidadas.
4. En PowerShell, cadenas con símbolos en here-string de comillas simples `@'...'@` con el cierre en la columna 0.
5. Si ya escapaste dos veces, **para** y escribe un archivo.
6. Después de parchear, corre de inmediato las pruebas de ese archivo.

Detalles del transporte por stdin: PowerShell convierte lo que va por tubería a ASCII salvo que fijes la codificación de salida a UTF-8 sin BOM, y agrega un `\r` final al enviar a un programa nativo (añade una línea final de comentario que lo absorba, o bash falla con `\r: command not found` en la última línea). Los scripts enviados por stdin no sirven para procesos hijos que reimportan `__main__`.

## 2. La política de ejecución bloquea `npm.ps1` y `npx.ps1`

Un subproceso resuelve `npm` al `npm.ps1` bloqueado por la política de ejecución. Soluciones: llama `cmd /c "npm ..."` o el ejecutable del CLI con `node` directamente; ejecuta tus propios scripts con `powershell -NoProfile -ExecutionPolicy Bypass -File <script>`. **Nunca cambies la política del sistema.**

## 3. `$ErrorActionPreference = "Stop"` y stderr de programas nativos

- Con `Stop`, cualquier texto que un programa nativo (git, docker, npm) escribe en stderr se convierte en error, aunque el código de salida sea 0. Los avisos de SSH y `npm warn` abortan el script a medias.
- En scripts que llaman a programas nativos, usa `Continue` y revisa `$LASTEXITCODE`.
- **No uses `2>&1` sobre ejecutables nativos en 5.1:** envuelve cada línea de stderr en un `ErrorRecord` y deja `$?` en falso aun con exit 0. Tampoco `*>` con scripts de envío.
- Al lanzar un script de entrega, ejecútalo en un proceso aparte (`Start-Process` con redirección a archivo) y lee el resumen.
- `ConvertTo-Json -AsArray` no existe en 5.1.

## 4. Git Bash convierte rutas

Un argumento que empieza con `/` (por ejemplo `/api/...`) se convierte a `C:/Program Files/Git/api/...`. Anteponte `MSYS_NO_PATHCONV=1` al llamar programas de Windows con rutas tipo `/tmp` o `/c/...`, o ejecuta desde PowerShell. Al enviar rutas a otro sistema desde Python, usa `.as_posix()`; los importadores de bundlers con `\\` fallan.

## 5. Variables vacías en Docker en Windows

Una variable de entorno vacía cuenta como no definida: usa un valor nulo explícito (`-`) cuando necesites que el contenedor la reciba.

## 6. CRLF en `.sh` y `.gitattributes`

Un clon en Windows entrega un `.sh` con CRLF y dentro del contenedor falla con `set: -` o `cd: $'/w\r'`. Fija `*.sh text eol=lf` en `.gitattributes`; si un script se genera en ejecución, genéralo con LF. `git apply` de un parche guardado falla si tiene BOM o CRLF: reaplícalo con la herramienta de edición (`deployment-hazards-catalog.md`, entrada 1).

## 7. Codificación de archivos y de texto

Complementos de `encoding-and-text-hygiene.md`:

- No edites UTF-8 con `Get-Content`/`Set-Content`: corrompen el archivo o cambian la codificación e invalidan una comparación con línea base. Compara con `git show <rev>:<ruta> > archivo`.
- Para enviar texto con acentos a una API, lee un JSON UTF-8 y manda bytes con `charset=utf-8`: un cuerpo sin charset produce 400. En títulos, usa ASCII.
- Python bajo cp1252 falla al imprimir una flecha Unicode: usa `python -X utf8` o `PYTHONUTF8=1`. Si ya hubo mojibake: `s.encode('cp1252').decode('utf-8')`.
- Un `.js` con JSX falla en el build: nómbralo `.jsx`.

## 8. Las llamadas largas en primer plano se interrumpen

Una suite o un build de varios minutos en primer plano choca con el timeout de la herramienta. Lánzalos en segundo plano con salida a un archivo (la opción de ejecución en segundo plano de la herramienta, no un `&` de Bash para un `.ps1`, que no ejecuta el envío), espera la notificación de término y lee **solo las últimas líneas**. Sin bucles de `sleep` ni sondeos de avance. El filtro de salida debe conservar el código de salida real del proceso interior. Un servidor de desarrollo se lanza sin tuberías.

## 9. Resumen y código de salida, no el último comando

Un script que encadenó otro comando tras las pruebas leyó solo el último código de salida y reportó verde con 14 fallos. Lee la línea de resumen de la suite («N examples, M failures»). Prueba cada verificador con un caso que debe fallar antes de confiar en él.

## 10. No detengas procesos por nombre

`taskkill /IM node.exe` mata procesos ajenos y suele estar denegado. Busca por puerto, confirma la línea de comando y mata por PID. El servidor de desarrollo que levantaste tú se detiene por el PID del puerto.

## 11. Otras trampas

- `tar.exe`: PowerShell puede resolver al `tar` de Git Bash (GNU) en vez de al `bsdtar` de System32; GNU tar interpreta `D:\...` como un host remoto y aborta con «Cannot connect to D:». Fija la ruta a `$env:WinDir\System32\tar.exe`. Haz lo mismo con otros nombres ambiguos (`find`, `sort`).
- `MAX_PATH`: al preparar archivos largos, usa una ruta corta.
- `stash@{0}` en PowerShell requiere comillas simples.
- Un parámetro con coma en un script que acepta una sola ruta se resuelve a «0 archivos» sin error: pasa una vez por archivo.
- Edge con `--print-to-pdf` no genera nada si ya hay un Edge abierto: usa un `--user-data-dir` temporal propio.
- Los `.ps1` que usan caracteres no ASCII requieren BOM; los que no, ASCII puro.
- `cd` y el directorio de trabajo pueden desviarse: fija la ruta al inicio de cada script.
- Un entorno aislado puede rechazar comandos compuestos y `git -C` con rutas calculadas: un comando por llamada.
- Los antivirus pueden poner en cuarentena scripts con base64 más exec (`deployment-hazards-catalog.md`, entrada 9).
- Nunca capturar la pantalla completa del sistema: acota la captura al panel de la aplicación.

## Ejemplo real (caso A y caso B)

En dos proyectos distintos los errores de comillas fueron la causa más repetida de reintentos; uno de ellos llegó a corromper un archivo de instrucciones con un heredoc con barras invertidas. La salida fue una herramienta de ejecución por stdin de un archivo, una librería de parches y la regla «si ya escapaste dos veces, escribe un archivo». En el segundo proyecto, además, un script `.sh` entregado con CRLF en un clon de Windows falló dentro del contenedor; se resolvió con el `.gitattributes` y generando el script con LF en ejecución.

## Checklist corto

- [ ] ¿El código con símbolos viaja por archivo y stdin, nunca como argumento?
- [ ] ¿Los scripts propios se ejecutan con `-NoProfile -ExecutionPolicy Bypass -File` y la política del sistema queda intacta?
- [ ] ¿Los scripts que llaman a programas nativos usan `Continue` y `$LASTEXITCODE`, sin `2>&1`?
- [ ] ¿Las llamadas largas corren en segundo plano y se lee solo la cola?
- [ ] ¿Los `.sh` están en LF por `.gitattributes`?
- [ ] ¿Los procesos se detienen por PID, tras confirmar qué son?
