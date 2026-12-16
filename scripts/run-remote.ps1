# run-remote.ps1 - Ejecuta un ARCHIVO local en una maquina remota (o dentro de un contenedor remoto) por stdin.
#
# Regla que implementa: el codigo nunca viaja como argumento. Cada capa de shell (local, ssh, docker)
# reinterpreta las comillas, y los heredocs con comillas anidadas son la causa de errores mas repetida.
# Se escribe el script en un archivo con la herramienta de archivos y se envia por stdin.
#
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run-remote.ps1 -Target usuario@host -File script.py [-Interpreter python3] [-InContainer NOMBRE] [-SshOpts "-p 2222"]
#   -Interpreter  programa remoto que lee el codigo por stdin (defecto python3; "bash -s" para shell)
#   -InContainer  contenedor remoto: usa `docker exec -i <c> <interprete> -`
# Requiere ssh con llaves (nunca pases contrasenas por linea de comandos). Solo lectura por convencion.
# Nota: el contenido se lee como bytes y se envia tal cual (no se reinterpreta el encoding).
param(
    [Parameter(Mandatory = $true)][string]$Target,
    [Parameter(Mandatory = $true)][string]$File,
    [string]$Interpreter = "python3",
    [string]$InContainer = "",
    [string]$SshOpts = ""
)
$ErrorActionPreference = "Continue"
if (-not (Test-Path $File)) { Write-Host "Error: no existe el archivo $File"; exit 2 }
$remoteCmd = "$Interpreter -"
if ($InContainer) { $remoteCmd = "docker exec -i $InContainer $Interpreter -" }

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = "ssh"
$psi.Arguments = (($SshOpts + " " + $Target + " `"" + $remoteCmd + "`"").Trim())
$psi.RedirectStandardInput = $true
$psi.UseShellExecute = $false
$proc = [System.Diagnostics.Process]::Start($psi)
$bytes = [System.IO.File]::ReadAllBytes((Resolve-Path $File).Path)
$proc.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
$proc.StandardInput.Close()
$proc.WaitForExit()
exit $proc.ExitCode
