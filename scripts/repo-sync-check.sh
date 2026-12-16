#!/usr/bin/env bash
# repo-sync-check.sh - Estado de sincronizacion de un repo raiz y de los repos de codigo que orquesta.
#
# Nunca hace push, merge, rebase ni reset. Con --sync solo ejecuta `git pull --ff-only` en los repos
# ATRASADO con el arbol limpio. Imprime los comandos que sugiere; los ejecuta una persona.
#
# Uso: bash scripts/repo-sync-check.sh [--no-fetch] [--sync] [--strict] [directorio ...]
#   sin directorios: revisa el repo actual y cada subdirectorio inmediato que sea un repo git
#   --strict  sale con 1 si algun repo esta DIVERGIDO, DETACHED o con ERROR (util en un hook o en CI local)
# Ramas de ambiente (para distinguir RAMA DE TRABAJO): variable ENV_BRANCHES (defecto "development staging main master").
#
# Estados: OK, ATRASADO (hay commits nuevos en el remoto), ADELANTADO (commits locales sin subir),
#          DIVERGIDO (ambos), DETACHED (HEAD suelto), SIN UPSTREAM, RAMA DE TRABAJO (una rama de trabajo
#          detras de la de ambiente es normal), FALTA (el directorio no existe), ERROR.
set -u
FETCH=1; SYNC=0; STRICT=0; DIRS=()
while [ $# -gt 0 ]; do
    case "$1" in
        --no-fetch) FETCH=0; shift ;;
        --sync)     SYNC=1; shift ;;
        --strict)   STRICT=1; shift ;;
        -h|--help)  sed -n '2,15p' "$0"; exit 0 ;;
        -*)         echo "Error: flag no reconocido: $1" >&2; exit 2 ;;
        *)          DIRS+=("$1"); shift ;;
    esac
done
ENV_BRANCHES="${ENV_BRANCHES:-development staging main master}"

if [ ${#DIRS[@]} -eq 0 ]; then
    DIRS=(".")
    for d in */; do [ -e "${d}.git" ] && DIRS+=("${d%/}"); done
fi

bad=0
for d in "${DIRS[@]}"; do
    if [ ! -d "$d" ]; then printf '%-28s %-16s %s\n' "$d" "FALTA" "el directorio no existe"; bad=1; continue; fi
    if ! git -C "$d" rev-parse --git-dir >/dev/null 2>&1; then
        printf '%-28s %-16s %s\n' "$d" "ERROR" "no es un repo git (en un worktree los repos de codigo pueden aparecer vacios)"; bad=1; continue
    fi
    [ "$FETCH" -eq 1 ] && git -C "$d" fetch --quiet 2>/dev/null
    branch=$(git -C "$d" symbolic-ref --short -q HEAD)
    if [ -z "$branch" ]; then
        printf '%-28s %-16s %s\n' "$d" "DETACHED" "HEAD suelto en $(git -C "$d" rev-parse --short HEAD)"; bad=1; continue
    fi
    dirty=""; [ -n "$(git -C "$d" status --porcelain 2>/dev/null)" ] && dirty=" (cambios sin commitear)"
    upstream=$(git -C "$d" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || upstream=""
    is_env=0; for b in $ENV_BRANCHES; do [ "$b" = "$branch" ] && is_env=1; done
    if [ -z "$upstream" ]; then
        state="SIN UPSTREAM"; [ "$is_env" -eq 0 ] && state="RAMA DE TRABAJO"
        printf '%-28s %-16s %s\n' "$d" "$state" "$branch$dirty"; continue
    fi
    read -r behind ahead < <(git -C "$d" rev-list --left-right --count "$upstream...HEAD" 2>/dev/null | tr '\t' ' ')
    if   [ "${behind:-0}" -gt 0 ] && [ "${ahead:-0}" -gt 0 ]; then state="DIVERGIDO"; bad=1
    elif [ "${behind:-0}" -gt 0 ]; then state="ATRASADO"
    elif [ "${ahead:-0}" -gt 0 ];  then state="ADELANTADO"
    else state="OK"; fi
    [ "$is_env" -eq 0 ] && [ "$state" != "OK" ] && state="RAMA DE TRABAJO"
    printf '%-28s %-16s %s\n' "$d" "$state" "$branch vs $upstream: -${behind:-0}/+${ahead:-0}$dirty"
    case "$state" in
        ATRASADO)
            if [ "$SYNC" -eq 1 ] && [ -z "$dirty" ]; then git -C "$d" pull --ff-only --quiet && echo "    sincronizado con pull --ff-only"
            else echo "    sugerido: git -C $d pull --ff-only"; fi ;;
        DIVERGIDO) echo "    sugerido: revisa con git -C $d log --oneline --left-right $upstream...HEAD (decide merge o rebase tu mismo)" ;;
        ADELANTADO) echo "    sugerido: git -C $d push (si corresponde; nunca a una rama de ambiente sin PR)" ;;
    esac
done
[ "$STRICT" -eq 1 ] && [ "$bad" -eq 1 ] && exit 1
exit 0
