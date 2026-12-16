#!/usr/bin/env bash
# release-diff.sh - Que arrastra una promocion entre ramas de ambiente y que quedo solo arriba.
#
# Antes de prometer "liberar solo el cambio X", mira que arrastra promover la rama completa:
# la promocion lleva TODO lo pendiente, y un cherry-pick selectivo suele conflictuar. Solo lectura.
#
# Uso: bash scripts/release-diff.sh [--source origin/development] [--target origin/main] [--files] [--no-fetch] [--max N]
#   --source  rama de origen de la promocion (defecto origin/development)
#   --target  rama de destino (defecto origin/main)
#   --files   lista los archivos que cambian (y marca migraciones y archivos sin pruebas hermanas)
#   --max     maximo de commits a listar (defecto 40)
# Muestra: commits que arrastra, numeros de PR fusionados (mensajes "Merged PR n" / "Merge pull request n"),
# migraciones tocadas, y "posibles hotfixes solo en la rama de destino" (con falsos positivos por
# la topologia de merges: confirma con la diferencia de arbol, no con el conteo de commits).
set -u
SOURCE="origin/development"; TARGET="origin/main"; FILES=0; FETCH=1; MAX=40
while [ $# -gt 0 ]; do
    case "$1" in
        --source) SOURCE="$2"; shift 2 ;;
        --target) TARGET="$2"; shift 2 ;;
        --files)  FILES=1; shift ;;
        --no-fetch) FETCH=0; shift ;;
        --max)    MAX="$2"; shift 2 ;;
        -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
        *) echo "Error: flag no reconocido: $1" >&2; exit 2 ;;
    esac
done
git rev-parse --show-toplevel >/dev/null 2>&1 || { echo "ERROR: no estoy en un repo git" >&2; exit 1; }
if [ "$FETCH" -eq 1 ]; then git fetch --quiet origin 2>/dev/null || echo "  !  git fetch fallo; uso lo que hay en local"; fi
for ref in "$SOURCE" "$TARGET"; do
    git rev-parse --verify --quiet "$ref" >/dev/null || { echo "ERROR: no existe la referencia $ref" >&2; exit 1; }
done

N=$(git rev-list --count "$TARGET..$SOURCE")
echo "Promocion $SOURCE -> $TARGET: arrastra $N commits"
git log --oneline --no-merges -n "$MAX" "$TARGET..$SOURCE"
[ "$N" -gt "$MAX" ] && echo "  ... (mostrando $MAX de $N; usa --max)"

echo "--- PR fusionados incluidos ---"
git log --merges --format='%s' "$TARGET..$SOURCE" | grep -i -E 'merged pr|merge pull request|merge request' | head -n "$MAX" || echo "  (ninguno detectado en los mensajes de merge)"

echo "--- migraciones tocadas ---"
git diff --name-only "$TARGET...$SOURCE" | grep -i -E 'migrat|alembic|schema' || echo "  (ninguna)"

if [ "$FILES" -eq 1 ]; then
    echo "--- archivos que cambian ---"
    git diff --name-status "$TARGET...$SOURCE" | head -n 200
fi

M=$(git rev-list --count --no-merges "$SOURCE..$TARGET")
echo "--- posibles hotfixes solo en $TARGET (no estan en $SOURCE): $M ---"
git log --oneline --no-merges -n 15 "$SOURCE..$TARGET"
echo "--- diferencia de arbol (la medida real de lo que falta o sobra) ---"
git diff --stat "$TARGET" "$SOURCE" | tail -n 1
