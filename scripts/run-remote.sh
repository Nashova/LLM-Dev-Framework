#!/usr/bin/env bash
# run-remote.sh - Ejecuta un ARCHIVO local en una maquina remota (o dentro de un contenedor remoto) por stdin.
#
# Regla que implementa: el codigo nunca viaja como argumento. Cada capa de shell (local, ssh, docker)
# reinterpreta las comillas, y los heredocs con comillas anidadas son la causa de errores mas repetida.
# Se escribe el script en un archivo con la herramienta de archivos y se envia por stdin.
#
# Uso: bash scripts/run-remote.sh --target usuario@host --file script.py [--interpreter python3] [--in-container NOMBRE] [--read-only-note]
#   --target       destino ssh (usa llaves; nunca pases contrasenas por linea de comandos)
#   --file         archivo local a ejecutar
#   --interpreter  programa remoto que lee el codigo por stdin (defecto python3; usa "bash -s" para shell)
#   --in-container nombre de un contenedor remoto: ejecuta con `docker exec -i <c> <interprete> -`
#   --ssh-opts     opciones extra para ssh (p. ej. "-p 2222")
# Solo lectura por convencion: el archivo debe contener consultas/inspeccion; revisa su contenido antes de enviarlo.
set -u
TARGET=""; FILE=""; INTERP="python3"; CONTAINER=""; SSH_OPTS=""
while [ $# -gt 0 ]; do
    case "$1" in
        --target) TARGET="$2"; shift 2 ;;
        --file) FILE="$2"; shift 2 ;;
        --interpreter) INTERP="$2"; shift 2 ;;
        --in-container) CONTAINER="$2"; shift 2 ;;
        --ssh-opts) SSH_OPTS="$2"; shift 2 ;;
        -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
        *) echo "Error: flag no reconocido: $1" >&2; exit 2 ;;
    esac
done
[ -n "$TARGET" ] && [ -n "$FILE" ] || { echo "Error: --target y --file son obligatorios" >&2; exit 2; }
[ -f "$FILE" ] || { echo "Error: no existe el archivo $FILE" >&2; exit 2; }
if [ -n "$CONTAINER" ]; then
    # shellcheck disable=SC2086
    ssh $SSH_OPTS "$TARGET" "docker exec -i $CONTAINER $INTERP -" <"$FILE"
else
    # shellcheck disable=SC2086
    ssh $SSH_OPTS "$TARGET" "$INTERP -" <"$FILE"
fi
