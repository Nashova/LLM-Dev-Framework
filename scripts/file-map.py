#!/usr/bin/env python3
"""file-map.py - Mapa de un archivo largo para leerlo por tramos (y no completo).

Medicion real: la mayor fuente de gasto de tokens de una sesion larga fue releer archivos grandes.
Un mapa cuesta unos cientos de tokens y permite leer solo el tramo con offset/limit.

Uso:
    python scripts/file-map.py <archivo> [--level N] [--find texto] [--json]
    python scripts/file-map.py --scan <directorio> [--min-lines 300] [--json]

Solo biblioteca estandar (Python 3.8+). Soporta:
  .py                  clases, funciones y metodos con rango exacto (ast)
  .js .jsx .ts .tsx    declaraciones con expresiones regulares; el fin es una heuristica por sangria
  .md                  encabezados hasta --level (ignora los # dentro de bloques de codigo)
  .ps1 .sh             funciones (solo linea de inicio)
Salida: primera linea "archivo: N lineas, ~T tokens si se lee completo" y una linea por entrada
"Lini-Lfin  texto". Los rangos de JS/TS son aproximados: confirma leyendo unas lineas antes y despues.

Exit: 0 ok; 2 uso incorrecto o tipo de archivo no soportado.
"""
import argparse
import ast
import json
import os
import re
import sys

JS_EXT = {".js", ".jsx", ".ts", ".tsx", ".mjs", ".cjs"}
SKIP_DIRS = {".git", "node_modules", "__pycache__", ".venv", "venv", "dist", "build", "vendor", ".next"}
SCAN_EXT = {".py", ".js", ".jsx", ".ts", ".tsx", ".mjs", ".cjs", ".md", ".ps1", ".sh", ".rb", ".go", ".java", ".cs"}

JS_PATTERNS = [
    re.compile(r"^(?P<ind>\s*)(?:export\s+)?(?:default\s+)?(?:async\s+)?function\s*\*?\s*(?P<n>\w+)"),
    re.compile(r"^(?P<ind>\s*)(?:export\s+)?(?:const|let|var)\s+(?P<n>\w+)\s*(?::[^=]+)?=\s*(?:async\s*)?(?:\(|function|memo\(|forwardRef\(|React\.memo\(|React\.forwardRef\()"),
    re.compile(r"^(?P<ind>\s*)(?:export\s+)?(?:abstract\s+)?class\s+(?P<n>\w+)"),
    re.compile(r"^(?P<ind>\s*)(?P<n>(?:describe|it|test)\s*\(\s*['\"`][^'\"`]{1,80})"),
    re.compile(r"^(?P<ind>\s*)(?P<n>export\s+default\s+\w+)"),
]


def read_lines(path):
    with open(path, "r", encoding="utf-8", errors="replace", newline="") as fh:
        return fh.read().splitlines()


def map_python(path, lines):
    src = "\n".join(lines)
    tree = ast.parse(src)
    out = []

    def deco_hint(node):
        for d in getattr(node, "decorator_list", []):
            text = ast.get_source_segment(src, d) or ""
            if text.startswith(("router", "app.", "pytest", "pytest.")):
                return "  @" + text
        return ""

    def walk(nodes, depth):
        for node in nodes:
            if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                kind = "class" if isinstance(node, ast.ClassDef) else "def"
                start = min([node.lineno] + [d.lineno for d in node.decorator_list])
                out.append((start, node.end_lineno, depth, "%s %s%s" % (kind, node.name, deco_hint(node))))
                if isinstance(node, ast.ClassDef):
                    walk(node.body, depth + 1)

    walk(tree.body, 0)
    return out


def indent_of(text):
    return len(text) - len(text.lstrip(" \t"))


def map_js(path, lines):
    entries = []
    for i, line in enumerate(lines, 1):
        for pat in JS_PATTERNS:
            m = pat.match(line)
            if m and indent_of(line) <= 8:
                entries.append([i, i, indent_of(line), m.group("n").strip()])
                break
    for k, e in enumerate(entries):
        end = len(lines)
        for nxt in entries[k + 1:]:
            if nxt[2] <= e[2]:
                end = nxt[0] - 1
                break
        e[1] = end
    return [tuple(e) for e in entries]


def map_markdown(path, lines, level):
    heads = []
    fenced = False
    for i, line in enumerate(lines, 1):
        if re.match(r"^\s*(```|~~~)", line):
            fenced = not fenced
            continue
        if fenced:
            continue
        m = re.match(r"^(#{1,6})\s+(.*\S)", line)
        if m and len(m.group(1)) <= level:
            heads.append([i, len(lines), len(m.group(1)) - 1, m.group(2)])
    for k, h in enumerate(heads):
        if k + 1 < len(heads):
            h[1] = heads[k + 1][0] - 1
    return [tuple(h) for h in heads]


def map_shell(path, lines):
    out = []
    pat = re.compile(r"^\s*(?:function\s+)?(?P<n>[A-Za-z_][\w-]*)\s*\(\)\s*\{|^\s*function\s+(?P<n2>[A-Za-z_][\w-]*)")
    for i, line in enumerate(lines, 1):
        m = pat.match(line)
        if m:
            out.append((i, i, 0, "function " + (m.group("n") or m.group("n2"))))
    return out


def build_map(path, level):
    ext = os.path.splitext(path)[1].lower()
    lines = read_lines(path)
    if ext == ".py":
        entries = map_python(path, lines)
    elif ext in JS_EXT:
        entries = map_js(path, lines)
    elif ext == ".md":
        entries = map_markdown(path, lines, level)
    elif ext in {".ps1", ".sh"}:
        entries = map_shell(path, lines)
    else:
        raise ValueError("tipo de archivo no soportado: %s (usa grep -n para ubicar y lee por rangos)" % ext)
    chars = sum(len(x) + 1 for x in lines)
    return lines, entries, chars


def print_map(path, level, find, as_json):
    lines, entries, chars = build_map(path, level)
    tokens = chars // 4
    if find:
        entries = [e for e in entries if find.lower() in e[3].lower()]
    if as_json:
        print(json.dumps({"file": path, "lines": len(lines), "approx_tokens": tokens,
                          "entries": [{"start": s, "end": e, "depth": d, "text": t} for s, e, d, t in entries]},
                         ensure_ascii=False))
        return
    print("%s: %d lineas, ~%d tokens si se lee completo" % (path, len(lines), tokens))
    for s, e, d, t in entries:
        rng = "L%d-L%d" % (s, e) if e != s else "L%d" % s
        print("%-12s %s%s" % (rng, "  " * d, t))


def scan(root, min_lines, as_json):
    found = []
    for base, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for name in files:
            if os.path.splitext(name)[1].lower() not in SCAN_EXT:
                continue
            p = os.path.join(base, name)
            try:
                n = len(read_lines(p))
            except OSError:
                continue
            if n >= min_lines:
                found.append((n, p))
    found.sort(reverse=True)
    if as_json:
        print(json.dumps([{"file": p, "lines": n} for n, p in found], ensure_ascii=False))
    else:
        print("archivos con >= %d lineas en %s: %d" % (min_lines, root, len(found)))
        for n, p in found:
            print("%6d  %s" % (n, p))


def main(argv):
    ap = argparse.ArgumentParser(description="Mapa de un archivo para leerlo por tramos.")
    ap.add_argument("path", nargs="?", help="archivo a mapear")
    ap.add_argument("--level", type=int, default=2, help="nivel maximo de encabezados en .md (defecto 2)")
    ap.add_argument("--find", help="filtra las entradas del mapa por texto (sin distinguir mayusculas)")
    ap.add_argument("--json", action="store_true", help="salida JSON")
    ap.add_argument("--scan", metavar="DIR", help="lista archivos largos en un directorio")
    ap.add_argument("--min-lines", type=int, default=300, help="umbral para --scan (defecto 300)")
    args = ap.parse_args(argv)
    try:
        if args.scan:
            scan(args.scan, args.min_lines, args.json)
        elif args.path:
            print_map(args.path, args.level, args.find, args.json)
        else:
            ap.print_usage(sys.stderr)
            return 2
    except (ValueError, FileNotFoundError, SyntaxError) as exc:
        print("ERROR: %s" % exc, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
