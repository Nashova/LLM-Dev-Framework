# release-diff.ps1 - Que arrastra una promocion entre ramas de ambiente y que quedo solo arriba.
#
# Antes de prometer "liberar solo el cambio X", mira que arrastra promover la rama completa:
# la promocion lleva TODO lo pendiente, y un cherry-pick selectivo suele conflictuar. Solo lectura.
#
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File scripts\release-diff.ps1 [-Source origin/development] [-Target origin/main] [-Files] [-NoFetch] [-Max 40]
# Muestra: commits que arrastra, PR fusionados, migraciones tocadas, "posibles hotfixes solo en la rama
# de destino" (con falsos positivos por la topologia de merges) y la diferencia de arbol, que es la
# medida real de lo que falta o sobra (no el conteo de commits).
param(
    [string]$Source = "origin/development",
    [string]$Target = "origin/main",
    [switch]$Files,
    [switch]$NoFetch,
    [int]$Max = 40
)
$ErrorActionPreference = "Continue"

git rev-parse --show-toplevel *> $null
if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: no estoy en un repo git"; exit 1 }
if (-not $NoFetch) { git fetch --quiet origin; if ($LASTEXITCODE -ne 0) { Write-Host "  !  git fetch fallo; uso lo que hay en local" } }
foreach ($ref in @($Source, $Target)) {
    git rev-parse --verify --quiet $ref *> $null
    if ($LASTEXITCODE -ne 0) { Write-Host "ERROR: no existe la referencia $ref"; exit 1 }
}

$n = [int](git rev-list --count "$Target..$Source")
Write-Host "Promocion $Source -> ${Target}: arrastra $n commits"
git log --oneline --no-merges -n $Max "$Target..$Source"
if ($n -gt $Max) { Write-Host "  ... (mostrando $Max de $n; usa -Max)" }

Write-Host "--- PR fusionados incluidos ---"
$merges = @(git log --merges --format="%s" "$Target..$Source" | Select-String -Pattern "merged pr|merge pull request|merge request" | Select-Object -First $Max)
if ($merges.Count -eq 0) { Write-Host "  (ninguno detectado en los mensajes de merge)" } else { $merges | ForEach-Object { Write-Host $_.Line } }

Write-Host "--- migraciones tocadas ---"
$mig = @(git diff --name-only "$Target...$Source" | Select-String -Pattern "migrat|alembic|schema")
if ($mig.Count -eq 0) { Write-Host "  (ninguna)" } else { $mig | ForEach-Object { Write-Host $_.Line } }

if ($Files) {
    Write-Host "--- archivos que cambian ---"
    git diff --name-status "$Target...$Source" | Select-Object -First 200
}

$m = [int](git rev-list --count --no-merges "$Source..$Target")
Write-Host "--- posibles hotfixes solo en $Target (no estan en ${Source}): $m ---"
git log --oneline --no-merges -n 15 "$Source..$Target"
Write-Host "--- diferencia de arbol (la medida real de lo que falta o sobra) ---"
git diff --stat $Target $Source | Select-Object -Last 1
exit 0
