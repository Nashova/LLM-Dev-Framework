# compact-run.ps1 - Ejecuta un comando ruidoso y devuelve solo un resumen compacto.
#
# Por que: volcar el log completo de una suite, un build o un envio cuesta decenas de miles de
# tokens. Este script guarda TODO en un archivo y muestra: codigo de salida REAL del comando,
# cantidad de lineas, las ultimas N lineas y las lineas que parecen fallos.
# Lanzalo en segundo plano si tarda y NO lo sondees: espera la notificacion de fin.
#
# Uso:
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\compact-run.ps1 -Command "npm test" [-Log f.log] [-Tail 25] [-Pattern "error|fail"]
# El comando se ejecuta con cmd /c (asi resuelve npm.cmd y .bat sin tocar la ExecutionPolicy).
# Para comandos con comillas complejas, escribe un archivo .cmd o .ps1 y pasa ese archivo como -Command.
# Exit: el codigo de salida del comando (nunca el de los filtros); 2 si el uso es incorrecto.
# Nota: no usa 2>&1 sobre ejecutables nativos (en PowerShell 5.1 envuelve el stderr en ErrorRecord).
param(
    [Parameter(Mandatory = $true)][string]$Command,
    [string]$Log = "",
    [int]$Tail = 25,
    [string]$Pattern = "error|fail|exception|traceback"
)
$ErrorActionPreference = "Continue"

if (-not $Log) {
    if (-not (Test-Path ".compact-run")) { New-Item -ItemType Directory -Path ".compact-run" | Out-Null }
    $Log = ".compact-run\" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".log"
}
$logFull = [System.IO.Path]::GetFullPath($Log)

$start = Get-Date
# La redireccion la hace cmd.exe, no PowerShell: conserva el exit code real y todo el texto.
$proc = Start-Process -FilePath "cmd.exe" -ArgumentList @("/c", ($Command + ' > "' + $logFull + '" 2>&1')) -NoNewWindow -Wait -PassThru
$code = $proc.ExitCode
$secs = [int]((Get-Date) - $start).TotalSeconds

$content = @()
if (Test-Path $logFull) { $content = @(Get-Content -LiteralPath $logFull) }
Write-Host ("compact-run: exit={0} lineas={1} duracion={2}s log={3}" -f $code, $content.Count, $secs, $Log)
Write-Host ("--- ultimas {0} lineas ---" -f $Tail)
$content | Select-Object -Last $Tail | ForEach-Object { Write-Host $_ }
$hits = @($content | Select-String -Pattern $Pattern | Select-Object -First 30)
if ($hits.Count -gt 0) {
    Write-Host ("--- lineas de interes (max 30, patron: {0}) ---" -f $Pattern)
    $hits | ForEach-Object { Write-Host ("{0}: {1}" -f $_.LineNumber, $_.Line) }
}
exit $code
