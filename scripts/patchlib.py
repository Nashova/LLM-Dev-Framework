"""patchlib.py - Libreria de parches para que un LLM edite archivos sin heredocs ni sed -i.

Por que existe: los parches escritos como heredoc de shell fallan por comillas (unexpected EOF,
barras invertidas que se comen, sed -i que no cambia nada y no avisa). Regla del framework:
el codigo nunca viaja como argumento. Se escribe un script corto con la herramienta de archivos
y se ejecuta con python.

Ejemplo (guardar como fix.py y ejecutar `python fix.py`):

    import sys; sys.path.insert(0, "scripts")
    from patchlib import Patch
    p = Patch("src/app.py")
    p.replace("timeout = 5", "timeout = 30")             # falla si el ancla no existe o no es unica
    p.insert_after("import os\\n", "import json\\n")
    p.save(dry_run=True)                                # muestra el diff sin escribir
    # p.save() escribe solo si algo cambio

Garantias:
  - Conserva el fin de linea del archivo (LF o CRLF); el texto se escribe con \\n.
  - replace/insert exigen ancla UNICA por defecto (unique=True): si aparece 0 o 2+ veces, falla.
  - save() escribe solo si hubo cambios y devuelve True/False.
Despues de parchear, corre de inmediato las pruebas del archivo: un parche con texto de otro
lenguaje (p. ej. JS dentro de Python) puede convertir secuencias \\n en saltos reales.
"""
import difflib
import re


class PatchError(AssertionError):
    pass


class Patch:
    def __init__(self, path, encoding="utf-8"):
        self.path = path
        self.encoding = encoding
        with open(path, "r", encoding=encoding, newline="") as fh:
            raw = fh.read()
        self.eol = "\r\n" if "\r\n" in raw else "\n"
        self.original = raw.replace("\r\n", "\n")
        self.text = self.original

    def _norm(self, s):
        return s.replace("\r\n", "\n")

    def _check(self, anchor, unique):
        anchor = self._norm(anchor)
        n = self.text.count(anchor)
        if n == 0:
            raise PatchError("ancla no encontrada en %s: %r" % (self.path, anchor[:90]))
        if unique and n > 1:
            raise PatchError("ancla ambigua (%d apariciones) en %s: %r" % (n, self.path, anchor[:90]))
        return anchor

    def replace(self, before, after, unique=True):
        before = self._check(before, unique)
        self.text = self.text.replace(before, self._norm(after), 1)
        return self

    def replace_all(self, before, after):
        before = self._check(before, False)
        self.text = self.text.replace(before, self._norm(after))
        return self

    def insert_before(self, anchor, text, unique=True):
        anchor = self._check(anchor, unique)
        self.text = self.text.replace(anchor, self._norm(text) + anchor, 1)
        return self

    def insert_after(self, anchor, text, unique=True):
        anchor = self._check(anchor, unique)
        self.text = self.text.replace(anchor, anchor + self._norm(text), 1)
        return self

    def append(self, text):
        if self.text and not self.text.endswith("\n"):
            self.text += "\n"
        self.text += self._norm(text)
        return self

    def delete_between(self, start, end, keep_markers=False):
        start = self._check(start, True)
        end = self._check(end, True)
        i = self.text.index(start)
        j = self.text.index(end, i + len(start))
        if keep_markers:
            self.text = self.text[:i + len(start)] + self.text[j:]
        else:
            self.text = self.text[:i] + self.text[j + len(end):]
        return self

    def regex(self, pattern, repl, count=0, flags=0):
        new, n = re.subn(pattern, self._norm(repl), self.text, count=count, flags=flags)
        if n == 0:
            raise PatchError("patron sin coincidencias en %s: %r" % (self.path, pattern[:90]))
        self.text = new
        return self

    def diff(self):
        return "".join(difflib.unified_diff(
            self.original.splitlines(True), self.text.splitlines(True),
            "a/" + self.path, "b/" + self.path))

    def save(self, dry_run=False):
        if self.text == self.original:
            return False
        if dry_run:
            print(self.diff())
            return False
        with open(self.path, "w", encoding=self.encoding, newline="") as fh:
            fh.write(self.text.replace("\n", self.eol))
        self.original = self.text
        return True
