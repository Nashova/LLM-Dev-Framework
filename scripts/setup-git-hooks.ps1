# setup-git-hooks.ps1 - Activa los hooks de scripts/hooks en ESTE clon (cada clon debe correrlo una vez).
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File scripts\setup-git-hooks.ps1 [-Off]
# Los hooks son scripts bash: Git for Windows los ejecuta con su bash incluido.
param([switch]$Off)
$ErrorActionPreference = "Continue"
$root = (git rev-parse --show-toplevel)
if (-not $root) { Write-Host "ERROR: no estoy en un repo git"; exit 1 }
Set-Location $root
if ($Off) { git config --unset core.hooksPath; Write-Host "Hooks desactivados en este clon."; exit 0 }
$hooksDir = "scripts/hooks"
if (-not (Test-Path $hooksDir)) { Write-Host "ERROR: no existe $hooksDir"; exit 1 }
git config core.hooksPath $hooksDir
Write-Host "Hooks activados: core.hooksPath = $hooksDir"
Write-Host "  commit-msg : exige work item en el mensaje (git config hooks.requireWorkItem false lo desactiva)"
Write-Host "  pre-push   : bloquea push directo a ramas protegidas (git config hooks.protectedBranches '...')"
Write-Host "Nota: los hooks deben guardarse con fin de linea LF (el .gitattributes del framework ya lo exige para *.sh; agrega 'scripts/hooks/* text eol=lf')."
exit 0
