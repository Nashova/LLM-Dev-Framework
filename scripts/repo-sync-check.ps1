# repo-sync-check.ps1 - Estado de sincronizacion de un repo raiz y de los repos de codigo que orquesta.
#
# Nunca hace push, merge, rebase ni reset. Con -Sync solo ejecuta `git pull --ff-only` en los repos
# ATRASADO con el arbol limpio. Imprime los comandos que sugiere; los ejecuta una persona.
#
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File scripts\repo-sync-check.ps1 [-NoFetch] [-Sync] [-Strict] [-Dirs a,b]
#   sin -Dirs: revisa el repo actual y cada subdirectorio inmediato que sea un repo git
#   -Strict  sale con 1 si algun repo esta DIVERGIDO, DETACHED, FALTA o con ERROR
# Ramas de ambiente: variable de entorno ENV_BRANCHES (defecto "development staging main master").
# Estados: OK, ATRASADO, ADELANTADO, DIVERGIDO, DETACHED, SIN UPSTREAM, RAMA DE TRABAJO (una rama de
# trabajo detras de la de ambiente es normal), FALTA, ERROR.
param(
    [switch]$NoFetch,
    [switch]$Sync,
    [switch]$Strict,
    [string[]]$Dirs = @()
)
$ErrorActionPreference = "Continue"
$envBranches = "development staging main master"
if ($env:ENV_BRANCHES) { $envBranches = $env:ENV_BRANCHES }
$envList = $envBranches -split "\s+"

if ($Dirs.Count -eq 0) {
    $Dirs = @(".")
    Get-ChildItem -Directory | Where-Object { Test-Path (Join-Path $_.FullName ".git") } | ForEach-Object { $Dirs += $_.Name }
}

function Show-Row($dir, $state, $detail) { Write-Host ("{0,-28} {1,-16} {2}" -f $dir, $state, $detail) }

$bad = $false
foreach ($d in $Dirs) {
    if (-not (Test-Path $d)) { Show-Row $d "FALTA" "el directorio no existe"; $bad = $true; continue }
    git -C $d rev-parse --git-dir *> $null
    if ($LASTEXITCODE -ne 0) { Show-Row $d "ERROR" "no es un repo git (en un worktree los repos de codigo pueden aparecer vacios)"; $bad = $true; continue }
    if (-not $NoFetch) { git -C $d fetch --quiet *> $null }
    $branch = (git -C $d symbolic-ref --short -q HEAD)
    if (-not $branch) { Show-Row $d "DETACHED" ("HEAD suelto en " + (git -C $d rev-parse --short HEAD)); $bad = $true; continue }
    $dirty = ""
    if (git -C $d status --porcelain) { $dirty = " (cambios sin commitear)" }
    $upstream = (git -C $d rev-parse --abbrev-ref --symbolic-full-name "@{u}" 2>$null)
    if ($LASTEXITCODE -ne 0) { $upstream = "" }
    $isEnv = $envList -contains $branch
    if (-not $upstream) {
        $st = "SIN UPSTREAM"; if (-not $isEnv) { $st = "RAMA DE TRABAJO" }
        Show-Row $d $st ($branch + $dirty); continue
    }
    $counts = (git -C $d rev-list --left-right --count "$upstream...HEAD") -split "\s+"
    $behind = [int]$counts[0]; $ahead = [int]$counts[1]
    if ($behind -gt 0 -and $ahead -gt 0) { $st = "DIVERGIDO"; $bad = $true }
    elseif ($behind -gt 0) { $st = "ATRASADO" }
    elseif ($ahead -gt 0) { $st = "ADELANTADO" }
    else { $st = "OK" }
    if (-not $isEnv -and $st -ne "OK") { $st = "RAMA DE TRABAJO" }
    Show-Row $d $st ("{0} vs {1}: -{2}/+{3}{4}" -f $branch, $upstream, $behind, $ahead, $dirty)
    if ($behind -gt 0 -and $ahead -eq 0 -and $isEnv) {
        if ($Sync -and -not $dirty) { git -C $d pull --ff-only --quiet; Write-Host "    sincronizado con pull --ff-only" }
        else { Write-Host "    sugerido: git -C $d pull --ff-only" }
    }
    if ($st -eq "DIVERGIDO") { Write-Host "    sugerido: revisa con git -C $d log --oneline --left-right $upstream...HEAD (decide merge o rebase tu mismo)" }
}
if ($Strict -and $bad) { exit 1 }
exit 0
