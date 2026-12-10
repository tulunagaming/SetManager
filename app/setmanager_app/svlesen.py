"""SetManager-App: SavedVariables des Addons lesen (nur lesen).

WoW schreibt `WTF\\Account\\<Konto>\\SavedVariables\\SetManager.lua` als Lua-Zuweisung `SetManagerDB = { ... }`. Gelesen wird mit einem kleinen
Parser für genau diese Form (Tabellen, Zeichenketten mit Escapes, Zahlen, true/false/nil), damit die App ohne Lua-Laufzeit auskommt.
"""
from pathlib import Path


class LuaFehler(ValueError):
    pass


class _Parser:
    def __init__(self, text):
        self.s, self.i = text, 0

    def leer(self):
        s, n = self.s, len(self.s)
        while self.i < n:
            c = s[self.i]
            if c in " \t\r\n":
                self.i += 1
            elif s.startswith("--", self.i):
                if s.startswith("--[[", self.i):
                    e = s.find("]]", self.i)
                    self.i = n if e < 0 else e + 2
                else:
                    e = s.find("\n", self.i)
                    self.i = n if e < 0 else e + 1
            else:
                break

    def wert(self):
        self.leer()
        s = self.s
        if self.i >= len(s):
            raise LuaFehler("unerwartetes Dateiende")
        c = s[self.i]
        if c == "{":
            return self.tabelle()
        if c in "\"'":
            return self.zeichenkette()
        if s.startswith("true", self.i):
            self.i += 4; return True
        if s.startswith("false", self.i):
            self.i += 5; return False
        if s.startswith("nil", self.i):
            self.i += 3; return None
        return self.zahl()

    def zahl(self):
        s, j = self.s, self.i
        while j < len(s) and (s[j].isalnum() or s[j] in "+-.xX"):
            j += 1
        roh = s[self.i:j]
        self.i = j
        try:
            if roh.lower().startswith(("0x", "-0x")):
                return int(roh, 16)
            v = float(roh)
            return int(v) if v.is_integer() and "." not in roh and "e" not in roh.lower() else v
        except ValueError:
            raise LuaFehler(f"keine Zahl: {roh!r}")

    def zeichenkette(self):
        s = self.s
        q = s[self.i]
        self.i += 1
        teile = []
        while True:
            if self.i >= len(s):
                raise LuaFehler("Zeichenkette nicht beendet")
            c = s[self.i]
            if c == q:
                self.i += 1
                break
            if c == "\\":
                n = s[self.i + 1]
                if n.isdigit():
                    j = self.i + 1
                    while j < len(s) and j < self.i + 4 and s[j].isdigit():
                        j += 1
                    teile.append(chr(int(s[self.i + 1:j])))
                    self.i = j
                    continue
                teile.append({"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"', "'": "'", "\n": "\n"}.get(n, n))
                self.i += 2
                continue
            teile.append(c)
            self.i += 1
        roh = "".join(teile)
        # \ddd-Escapes stehen für Bytes: als Latin-1 sammeln und dann als UTF-8 lesen
        try:
            return roh.encode("latin-1").decode("utf-8")
        except (UnicodeEncodeError, UnicodeDecodeError):
            return roh

    def tabelle(self):
        self.i += 1
        t, n = {}, 1
        while True:
            self.leer()
            if self.s[self.i] == "}":
                self.i += 1
                break
            if self.s[self.i] == "[":
                self.i += 1
                k = self.wert()
                self.leer()
                if self.s[self.i] != "]":
                    raise LuaFehler("] erwartet")
                self.i += 1
                self.leer()
                if self.s[self.i] != "=":
                    raise LuaFehler("= erwartet")
                self.i += 1
                t[k] = self.wert()
            else:
                # Name = Wert oder reiner Listeneintrag
                j = self.i
                while j < len(self.s) and (self.s[j].isalnum() or self.s[j] == "_"):
                    j += 1
                rest = self.s[j:j + 3].lstrip()
                if j > self.i and not self.s[self.i].isdigit() and self.s[self.i:j] not in ("true", "false", "nil") and rest.startswith("="):
                    k = self.s[self.i:j]
                    self.i = j
                    self.leer()
                    self.i += 1
                    t[k] = self.wert()
                else:
                    t[n] = self.wert()
                    n += 1
            self.leer()
            if self.s[self.i] in ",;":
                self.i += 1
        return t


def lies_lua_zuweisungen(text):
    """`Name = Wert` je Zeile oberster Ebene -> {Name: Wert}."""
    p = _Parser(text)
    erg = {}
    while True:
        p.leer()
        if p.i >= len(p.s):
            break
        j = p.i
        while j < len(p.s) and (p.s[j].isalnum() or p.s[j] == "_"):
            j += 1
        name = p.s[p.i:j]
        if not name:
            raise LuaFehler(f"Name erwartet bei {p.i}")
        p.i = j
        p.leer()
        if p.s[p.i] != "=":
            raise LuaFehler("= erwartet")
        p.i += 1
        erg[name] = p.wert()
    return erg


def liste(t):
    """Lua-Liste (Schlüssel 1..n) als Python-Liste."""
    if not isinstance(t, dict):
        return []
    return [t[k] for k in sorted(k for k in t if isinstance(k, int))]


def setmanager_speicherdateien(retail: Path):
    return sorted(retail.glob("WTF/Account/*/SavedVariables/SetManager.lua"))


def lies_setmanager(retail: Path):
    """Alle SetManagerDB der Konten: Liste von {datei, spieler {guid: {...}}, presets [...]}."""
    erg = []
    for datei in setmanager_speicherdateien(retail):
        try:
            db = lies_lua_zuweisungen(datei.read_text(encoding="utf-8", errors="replace")).get("SetManagerDB") or {}
        except (LuaFehler, IndexError) as e:
            erg.append({"datei": str(datei), "fehler": str(e), "spieler": {}, "presets": []})
            continue
        erg.append({"datei": str(datei), "spieler": db.get("spieler") or {}, "presets": liste(db.get("presets")),
                    "specModus": db.get("specModus") or {}, "specSets": db.get("specSets") or {}})
    return erg
