#!/usr/bin/env python3
"""ratchet.py - Linter de reglas decididas con linea base (ratchet): solo bloquea violaciones NUEVAS.

Permite introducir una regla en un codigo que ya la viola sin bloquear a nadie: la deuda existente
se congela en una linea base y solo se castiga lo que la aumenta. Cuando alguien corrige violaciones,
la linea base solo se puede bajar (nunca subir sin una decision explicita).

Uso:
    python scripts/ratchet.py --rules ratchet-rules.json --baseline ratchet-baseline.json [opciones] [rutas...]

Opciones:
    --freeze               escribe la linea base con el conteo ACTUAL (adopcion inicial o decision explicita de aceptar deuda)
    --update-baseline      baja la linea base a lo que ya se corrigio (nunca sube)
    --changed-only RAMA    revisa solo los archivos cambiados respecto a RAMA (git diff + sin seguimiento)
    --no-baseline          ignora la linea base (muestra toda la deuda)
    --show-baseline        resumen de la deuda congelada por regla
    --quiet                solo imprime violaciones nuevas y el resumen final
    rutas                  limita el escaneo a estas rutas o carpetas (defecto: todo lo versionado)

Formato de ratchet-rules.json:
    {"rules": [
      {"id": "D01", "description": "Sin colores hexadecimales fijos", "severity": "error",
       "include": ["src/**/*.css", "src/**/*.jsx"], "exclude": ["src/theme/**"],
       "pattern": "#[0-9a-fA-F]{6}\\\\b", "flags": "i"} ]}
  severity: "error" (bloquea, exit 1) o "warn" (informa).
  include/exclude: globs con ** (rutas relativas a la raiz del repo, separador /).

Limites conocidos (declaralos a quien use el linter):
  - La linea base cuenta por archivo y regla, no por linea: corregir una violacion y agregar otra igual
    en el mismo archivo pasa sin aviso; renombrar un archivo hace que sus violaciones congeladas bloqueen.
  - Un regex es una heuristica, no un parser: revisa los falsos positivos antes de convertir una regla en error.
Exit: 0 sin violaciones nuevas de severidad error; 1 con violaciones nuevas; 2 error de uso.
"""
import argparse
import fnmatch
import json
import os
import re
import subprocess
import sys

MAX_BYTES = 2 * 1024 * 1024


def glob_to_regex(glob):
    i, out = 0, ""
    while i < len(glob):
        c = glob[i]
        if c == "*":
            if glob[i:i + 3] == "**/":
                out += "(?:.*/)?"
                i += 3
                continue
            if glob[i:i + 2] == "**":
                out += ".*"
                i += 2
                continue
            out += "[^/]*"
        elif c == "?":
            out += "[^/]"
        else:
            out += re.escape(c)
        i += 1
    return re.compile("^" + out + "$")


def matches_any(path, globs):
    return any(glob_to_regex(g).match(path) for g in globs)


def git(args, cwd):
    try:
        res = subprocess.run(["git"] + args, cwd=cwd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    except OSError:
        return None
    return res.stdout if res.returncode == 0 else None


def repo_root():
    out = git(["rev-parse", "--show-toplevel"], os.getcwd())
    return out.strip() if out else os.getcwd()


def list_files(root, changed_base, paths):
    if changed_base:
        names = set()
        for args in (["diff", "--name-only", changed_base + "...HEAD"], ["diff", "--name-only", "HEAD"],
                     ["ls-files", "--others", "--exclude-standard"]):
            out = git(args, root)
            if out:
                names.update(x for x in out.splitlines() if x)
        files = sorted(names)
    else:
        out = git(["ls-files"], root)
        if out is not None:
            files = [x for x in out.splitlines() if x]
        else:
            files = []
            for base, dirs, fs in os.walk(root):
                dirs[:] = [d for d in dirs if d not in {".git", "node_modules", "__pycache__"}]
                for f in fs:
                    files.append(os.path.relpath(os.path.join(base, f), root).replace(os.sep, "/"))
    if paths:
        norm = [p.replace("\\", "/").strip("./").rstrip("/") for p in paths]
        files = [f for f in files if any(f == p or f.startswith(p + "/") for p in norm)]
    return [f for f in files if os.path.isfile(os.path.join(root, f))]


def compile_rules(path):
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
    rules = []
    for r in data.get("rules", []):
        flags = 0
        for ch in r.get("flags", ""):
            flags |= {"i": re.I, "m": re.M, "s": re.S}.get(ch, 0)
        rules.append({"id": r["id"], "description": r.get("description", ""), "severity": r.get("severity", "error"),
                      "include": r.get("include", ["**"]), "exclude": r.get("exclude", []),
                      "regex": re.compile(r["pattern"], flags)})
    return rules


def scan(root, rules, files):
    """Devuelve {regla: {archivo: [lineas]}}."""
    result = {r["id"]: {} for r in rules}
    for f in files:
        applicable = [r for r in rules if matches_any(f, r["include"]) and not matches_any(f, r["exclude"])]
        if not applicable:
            continue
        full = os.path.join(root, f)
        try:
            if os.path.getsize(full) > MAX_BYTES:
                continue
            with open(full, "r", encoding="utf-8", errors="ignore") as fh:
                lines = fh.read().splitlines()
        except OSError:
            continue
        for r in applicable:
            hits = [i for i, line in enumerate(lines, 1) if r["regex"].search(line)]
            if hits:
                result[r["id"]][f] = hits
    return result


def load_baseline(path):
    if not path or not os.path.exists(path):
        return {}
    with open(path, "r", encoding="utf-8") as fh:
        return json.load(fh).get("counts", {})


def write_baseline(path, counts):
    clean = {rid: dict(sorted(files.items())) for rid, files in sorted(counts.items()) if files}
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"version": 1, "counts": clean}, fh, indent=2, ensure_ascii=False)
        fh.write("\n")


def main(argv):
    ap = argparse.ArgumentParser(description="Linter con linea base (ratchet).")
    ap.add_argument("paths", nargs="*")
    ap.add_argument("--rules", required=True)
    ap.add_argument("--baseline", default="ratchet-baseline.json")
    ap.add_argument("--freeze", action="store_true")
    ap.add_argument("--update-baseline", action="store_true")
    ap.add_argument("--changed-only", metavar="RAMA")
    ap.add_argument("--no-baseline", action="store_true")
    ap.add_argument("--show-baseline", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args(argv)
    try:
        rules = compile_rules(a.rules)
    except (OSError, ValueError, KeyError, re.error) as exc:
        print("ERROR leyendo reglas: %s" % exc, file=sys.stderr)
        return 2
    root = repo_root()
    base = {} if a.no_baseline else load_baseline(a.baseline)

    if a.show_baseline:
        for r in rules:
            total = sum(base.get(r["id"], {}).values())
            print("%-6s %-5s deuda congelada: %4d  %s" % (r["id"], r["severity"], total, r["description"]))
        return 0

    files = list_files(root, a.changed_only, a.paths)
    found = scan(root, rules, files)
    counts = {rid: {f: len(h) for f, h in fs.items()} for rid, fs in found.items()}

    if a.freeze:
        full_scan = not a.changed_only and not a.paths
        if not full_scan:
            print("ERROR: --freeze exige un escaneo completo (sin --changed-only ni rutas).", file=sys.stderr)
            return 2
        write_baseline(a.baseline, counts)
        print("Linea base escrita en %s (%d violaciones congeladas)." % (a.baseline, sum(sum(v.values()) for v in counts.values())))
        return 0

    new_errors, new_warns, improved = 0, 0, []
    for r in rules:
        for f, hits in sorted(found[r["id"]].items()):
            allowed = base.get(r["id"], {}).get(f, 0)
            if len(hits) > allowed:
                tag = "ERROR" if r["severity"] == "error" else "WARN "
                print("%s %s %s: %d (linea base %d) lineas %s  - %s" % (
                    tag, r["id"], f, len(hits), allowed, ",".join(str(x) for x in hits[:8]), r["description"]))
                if r["severity"] == "error":
                    new_errors += 1
                else:
                    new_warns += 1
        for f, allowed in base.get(r["id"], {}).items():
            current = counts[r["id"]].get(f, 0)
            scanned = (not a.changed_only and not a.paths) or f in files
            if scanned and current < allowed:
                improved.append((r["id"], f, allowed, current))

    if a.update_baseline:
        if a.changed_only or a.paths:
            print("ERROR: --update-baseline exige un escaneo completo.", file=sys.stderr)
            return 2
        lowered = {rid: {f: min(n, base.get(rid, {}).get(f, n)) for f, n in fs.items() if f in base.get(rid, {})}
                   for rid, fs in counts.items()}
        write_baseline(a.baseline, lowered)
        print("Linea base actualizada a la baja (%d archivos mejoraron)." % len(improved))
    elif improved and not a.quiet:
        print("Mejoras detectadas (%d): corre con --update-baseline para bajar la linea base." % len(improved))
        for rid, f, old, new in improved[:10]:
            print("  %s %s: %d -> %d" % (rid, f, old, new))

    print("ratchet: %d archivos revisados, %d violaciones nuevas (error), %d (warn)." % (len(files), new_errors, new_warns))
    return 1 if new_errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
