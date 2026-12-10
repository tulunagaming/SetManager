"""SetManager-App: Datendatei im Ordner AddOns\\SetManager_Daten schreiben (PLAN Abschnitt 3 Weg c, Probe P4 bestanden).

Schreiben über Zwischendatei im selben Ordner und os.replace, danach Größe und Inhalt prüfen (Fehlerklasse „Datei leer geschrieben“).
Die Datei trägt App-Version, Formatversion und den Zeitpunkt des neuesten Laufs (PLAN V6/V7). Nur dieser Ordner wird beschrieben.
"""
import os
import time
from pathlib import Path

FORMAT = 1
TOC = (
    "## Interface: {interface}\n"
    "## Title: Set Manager Daten\n"
    "## Notes: Data written by the Set Manager app. Do not edit.\n"
    "## Notes-deDE: Daten, geschrieben von der Set Manager-App. Nicht von Hand ändern.\n"
    "## Author: Tuluna\n"
    "## Version: 1\n"
    "\n"
    "Daten.lua\n"
)
MAX_LAEUFE = 500


def lua(v, einzug=""):
    """Python-Wert -> Lua-Literal (Zeichenketten sicher maskiert)."""
    if v is None:
        return "nil"
    if v is True:
        return "true"
    if v is False:
        return "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return repr(round(v, 3))
    if isinstance(v, str):
        s = v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r")
        return '"' + s + '"'
    if isinstance(v, (list, tuple)):
        if all(isinstance(x, (int, float)) for x in v):
            return "{ " + ", ".join(lua(x) for x in v) + " }" if v else "{}"
        return "{\n" + "".join(einzug + "  " + lua(x, einzug + "  ") + ",\n" for x in v) + einzug + "}"
    if isinstance(v, dict):
        teile = []
        for k in sorted(v, key=lambda x: (isinstance(x, str), str(x))):
            key = f"[{k}]" if isinstance(k, int) else (k if isinstance(k, str) and k.isidentifier() else f"[{lua(str(k))}]")
            teile.append(einzug + "  " + key + " = " + lua(v[k], einzug + "  ") + ",\n")
        return "{\n" + "".join(teile) + einzug + "}"
    raise TypeError(type(v))


def schreibe_atomar(datei: Path, text: str):
    tmp = datei.with_name(datei.name + ".tmp")
    tmp.write_text(text, encoding="utf-8")
    os.replace(tmp, datei)
    if datei.stat().st_size == 0 or datei.read_text(encoding="utf-8") != text:
        raise OSError(f"{datei}: nach dem Schreiben leer oder anders als geschrieben")


def schreibe(addons: Path, laeufe, app_version, warnungen=(), interface="120107"):
    ordner = addons / "SetManager_Daten"
    ordner.mkdir(exist_ok=True)
    toc = ordner / "SetManager_Daten.toc"
    toc_text = TOC.replace("{interface}", str(interface))     # Interface wie SetManager.toc (fremde Prüfung Punkt 12)
    if not toc.exists() or toc.read_text(encoding="utf-8") != toc_text:
        schreibe_atomar(toc, toc_text)
    laeufe = sorted(laeufe, key=lambda l: l["beginn"])[-MAX_LAEUFE:]
    neuester = max((l["beginn"] + int(l["dauer"]) for l in laeufe), default=0)
    # Für das Addon nur, was es anzeigt: keine Ausrüstung/Knoten (die bleiben in der App), Abschnitte für den späteren Graphen
    kurz = [{k: l.get(k) for k in ("art", "guid", "karte", "encounter", "instanz", "stufe", "affixe", "beginn", "dauer", "erfolg", "spec", "schaden",
                                    "dps", "preset", "veraendert", "kombination", "talentVon", "talentDiff", "abschnitte")}
            for l in laeufe]
    daten = {"format": FORMAT, "app": app_version, "zeit": int(time.time()), "neuesterLauf": neuester, "laeufe": kurz,
             "warnungen": list(warnungen)}
    text = ("-- Geschrieben von der Set Manager-App. Nicht von Hand ändern.\n"
            "SetManagerDaten = " + lua(daten) + "\n")
    schreibe_atomar(ordner / "Daten.lua", text)
    return ordner / "Daten.lua"
