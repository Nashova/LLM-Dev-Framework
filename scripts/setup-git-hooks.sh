#!/usr/bin/env bash
# setup-git-hooks.sh - Activa los hooks de scripts/hooks en ESTE clon (cada clon debe correrlo una vez).
# Uso: bash scripts/setup-git-hooks.sh [--off]
set -u
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "ERROR: no estoy en un repo git" >&2; exit 1; }
cd "$ROOT"
if [ "${1:-}" = "--off" ]; then
    git config --unset core.hooksPath && echo "Hooks desactivados en este clon."
    exit 0
fi
HOOKS_DIR="scripts/hooks"
[ -d "$HOOKS_DIR" ] || { echo "ERROR: no existe $HOOKS_DIR" >&2; exit 1; }
chmod +x "$HOOKS_DIR"/* 2>/dev/null
git config core.hooksPath "$HOOKS_DIR"
echo "Hooks activados: core.hooksPath = $HOOKS_DIR"
echo "  commit-msg : exige work item en el mensaje (hooks.requireWorkItem=false lo desactiva)"
echo "  pre-push   : bloquea push directo a ramas protegidas (hooks.protectedBranches)"
