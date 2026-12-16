#!/usr/bin/env bash
# compact-run.sh - Ejecuta un comando ruidoso y devuelve solo un resumen compacto.
#
# Por que: volcar el log completo de una suite, un build o un envio cuesta decenas de miles de
# tokens. Este script guarda TODO en un archivo y muestra: codigo de salida REAL del comando,
# cantidad de lineas, las ultimas N lineas y las lineas que parecen fallos.
# Lanzalo en segundo plano si tarda y NO lo sondees: espera la notificacion de fin y lee el resumen.
#
# Uso:  bash scripts/compact-run.sh [--log ARCHIVO] [--tail N] [--grep REGEX] -- <comando> [args...]
#   --log    donde guardar la salida completa (defecto: .compact-run/<fecha>.log)
#   --tail   cuantas lineas finales mostrar (defecto 25)
#   --grep   regex (egrep, sin distinguir mayusculas) de lineas de interes (defecto: error|fail|exception|traceback)
# Exit: el codigo de salida del comando ejecutado (nunca el de los filtros); 2 si el uso es incorrecto.
set -u

LOG=""; TAIL=25; PATTERN='error|fail|exception|traceback'
while [ $# -gt 0 ]; do
    case "$1" in
        --log)  LOG="$2"; shift 2 ;;
        --tail) TAIL="$2"; shift 2 ;;
        --grep) PATTERN="$2"; shift 2 ;;
        --)     shift; break ;;
        -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
        *)      echo "Error: flag no reconocido: $1 (usa -- antes del comando)" >&2; exit 2 ;;
    esac
done
if [ $# -eq 0 ]; then echo "Error: falta el comando despues de --" >&2; exit 2; fi

if [ -z "$LOG" ]; then
    mkdir -p .compact-run
    LOG=".compact-run/$(date +%Y%m%d-%H%M%S).log"
fi

START=$(date +%s)
"$@" >"$LOG" 2>&1
CODE=$?
END=$(date +%s)

LINES=$(wc -l <"$LOG" | tr -d ' ')
echo "compact-run: exit=$CODE lineas=$LINES duracion=$((END-START))s log=$LOG"
echo "--- ultimas $TAIL lineas ---"
tail -n "$TAIL" "$LOG"
HITS=$(grep -n -i -E "$PATTERN" "$LOG" | head -n 30)
if [ -n "$HITS" ]; then
    echo "--- lineas de interes (max 30, patron: $PATTERN) ---"
    echo "$HITS"
fi
exit "$CODE"
