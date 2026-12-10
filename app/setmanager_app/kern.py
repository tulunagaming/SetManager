"""SetManager-App: Ablauf ohne Oberfläche – Logs finden, nur Neues auswerten, zuordnen, Datendatei schreiben.

Liest nur `_retail_\\Logs` (samt Archivordner) und die SetManager-SavedVariables; schreibt nur `Interface\\AddOns\\SetManager_Daten` und den
eigenen Zustand in %APPDATA%\\SetManager (Index je Logdatei, ausgewertete Läufe, Protokoll). Sendet nichts (PLAN Abnahme 14).
Eine Logdatei wird erst ausgewertet, wenn sie einige Sekunden nicht mehr gewachsen ist (WoW schreibt seit 10.2 erst bei Kampfende, V6).
"""
import hashlib
import json
import os
import time
from pathlib import Path

from . import datendatei, logauswertung, svlesen, zuordnung

APP_VERSION = "1.0.0"
# Anzeigename der App: die einzige Stelle. Technische Namen (SetManager.exe, %APPDATA%\\SetManager, AddOns\\SetManager, SetManager_Daten,
# SetManagerDB, Autostart-Eintrag) bleiben davon unberührt.
NAME = "Set Manager"
RUHE_S = 10


def appdaten() -> Path:
    p = Path(os.environ.get("APPDATA", str(Path.home()))) / "SetManager"
    p.mkdir(parents=True, exist_ok=True)
    return p


def protokoll(text, ordner=None):
    with (ordner or appdaten()).joinpath("protokoll.txt").open("a", encoding="utf-8") as f:
        f.write(time.strftime("%d.%m.%Y %H:%M:%S ") + text + "\n")


def wow_retail_kandidaten():
    """Mögliche _retail_-Ordner (Registry wie Taint-Finder taint_finder.py Z. 43–68 und WeakAuras Companion, dann übliche Orte)."""
    roh = []
    try:
        import winreg
        for wurzel, pfad in ((winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft"),
                             (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft"),
                             (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft")):
            try:
                with winreg.OpenKey(wurzel, pfad) as k:
                    for wert in ("InstallPath", "InstallLocation"):
                        try:
                            roh.append(winreg.QueryValueEx(k, wert)[0])
                        except OSError:
                            pass
            except OSError:
                pass
    except ImportError:
        pass
    roh += [r"C:\Program Files (x86)\World of Warcraft", r"C:\Program Files\World of Warcraft", r"D:\World of Warcraft"]
    gefunden = []
    for r in roh:
        p = Path(r)
        for kand in (p, p / "_retail_", p.parent / "_retail_"):
            if (kand / "WTF").is_dir() and (kand / "Interface").exists() and kand.name.lower() == "_retail_" and kand not in gefunden:
                gefunden.append(kand)
    return gefunden


# Kampflogs liegen in Logs; hochgeladene verschiebt Warcraft Logs nach „warcraftlogsarchive“ (als „Archive-…“) und Raider.io
# nach „RaiderIOLogsArchive“ (Autor 09.12.2026). Dasselbe Log kann so an mehreren Stellen liegen: es zählt nur einmal.
ARCHIVE = ("warcraftlogsarchive", "RaiderIOLogsArchive")


def log_kennung(p: Path) -> str:
    """Name eines Logs ohne den Vorsatz „Archive-“: gleich für dasselbe Log in Logs und in den Archiven."""
    name = p.name
    return (name[len("Archive-"):] if name.lower().startswith("archive-") else name).lower()


def logdateien(retail: Path):
    logs = retail / "Logs"
    kandidaten = list(logs.glob("WoWCombatLog-*.txt"))
    for archiv in ARCHIVE:
        kandidaten += list((logs / archiv).glob("*WoWCombatLog-*.txt"))
    beste = {}
    for p in kandidaten:
        try:
            st = p.stat()
        except OSError:
            continue                                   # gerade verschoben
        k = log_kennung(p)
        # mehrfach vorhanden: die größte, bei gleicher Größe die jüngste Fassung
        if k not in beste or (st.st_size, st.st_mtime) > (beste[k][1].st_size, beste[k][1].st_mtime):
            beste[k] = (p, st)
    return [p for p, st in sorted(beste.values(), key=lambda e: e[1].st_mtime)]


def index_eintrag(index, log: Path):
    """Gemerkte Lesestelle eines Logs; wurde es nur verschoben (anderer Ordner, „Archive-“), gilt die alte Stelle weiter."""
    eintrag = index.get(str(log))
    if eintrag is not None:
        return eintrag
    k = log_kennung(log)
    for pfad, wert in index.items():
        if not pfad.startswith("_") and isinstance(wert, dict) and log_kennung(Path(pfad)) == k:
            return dict(wert)
    return {"sicher": 0}


def kombination(lauf):
    """Kennung einer unbenannten Kombination: Spec, Gegenstände (ID) und Talentknoten."""
    teile = [str(lauf.get("spec")), ",".join(str(lauf["ausruestung"][s]["id"]) for s in sorted(lauf.get("ausruestung", {}), key=int)),
             ",".join(lauf.get("knoten", []))]
    return hashlib.sha1("|".join(teile).encode()).hexdigest()[:10]


class Zustand:
    def __init__(self, ordner: Path):
        self.ordner = ordner
        self.index = self._lade("index.json", {})
        self.laeufe = self._lade("laeufe.json", [])

    def _lade(self, name, leer):
        p = self.ordner / name
        try:
            return json.loads(p.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return leer

    def speichere(self):
        for name, wert in (("index.json", self.index), ("laeufe.json", self.laeufe)):
            datendatei.schreibe_atomar(self.ordner / name, json.dumps(wert, ensure_ascii=False))


def interface_nummer(retail: Path):
    """Interface-Nummer aus AddOns\\SetManager\\SetManager.toc übernehmen (fremde Prüfung Punkt 12), sonst 120107."""
    try:
        for z in (retail / "Interface" / "AddOns" / "SetManager" / "SetManager.toc").read_text(encoding="utf-8").splitlines():
            if z.startswith("## Interface:"):
                return z.split(":", 1)[1].strip()
    except OSError:
        pass
    return "120107"


LESART = 2


def durchlauf(retail: Path, zustand: Zustand, jetzt=None, ruhe_s=RUHE_S):
    """Ein Durchgang. Liefert {neu, laeufe, datei (Pfad oder None), grund, warnungen, gelesen (Bytes)}.
    Unveränderte Logdateien werden übersprungen; gelesen wird ab der gemerkten Stelle (fremde Prüfung Punkt 2).
    Geschrieben wird nur, wenn sich etwas geändert hat (neue Läufe, Presets, Hinweise) oder die Datendatei fehlt."""
    jetzt = jetzt or time.time()
    konten = svlesen.lies_setmanager(retail)
    # Presets je Konto: Läufe eines Charakters nur mit den Presets seines Kontos vergleichen (fremde Prüfung Punkt 26)
    presets_von = {}
    for k in konten:
        for g in (k["spieler"] or {}):
            presets_von[g] = zuordnung.reihenfolge(k["presets"], g, k.get("specModus"), k.get("specSets"))
    if not presets_von:
        return {"neu": 0, "laeufe": len(zustand.laeufe), "datei": None, "grund": "kein_charakter", "warnungen": [], "gelesen": 0}
    if not (retail / "Logs").is_dir():
        protokoll("Logordner fehlt: " + str(retail / "Logs"), zustand.ordner)
        return {"neu": 0, "laeufe": len(zustand.laeufe), "datei": None, "grund": "kein_logordner", "warnungen": [], "gelesen": 0}
    neu, gelesen = 0, 0
    bekannte = {(l["guid"], l["beginn"]) for l in zustand.laeufe}
    index_vorher = json.dumps(zustand.index, sort_keys=True)
    # Lesart 2 (App 0.1.4): Bosskämpfe im Schlachtzug kommen dazu. Schon gelesene Logs einmal von vorn lesen; doppelte Läufe
    # verhindert der Abgleich über (GUID, Beginn) unten.
    if zustand.index.get("_lesart") != LESART:
        for k, v in zustand.index.items():
            if not k.startswith("_") and isinstance(v, dict):
                v["sicher"], v["groesse"] = 0, None
        zustand.index["_lesart"] = LESART
    mtimes = {}
    for log in logdateien(retail):
        st = log.stat()
        mtimes[str(log)] = st.st_mtime
        eintrag = index_eintrag(zustand.index, log)
        if str(log) not in zustand.index and eintrag.get("sicher"):
            zustand.index[str(log)] = eintrag            # verschobenes Log unter dem neuen Ort merken
        if st.st_size == eintrag.get("groesse") or st.st_size <= eintrag["sicher"] or jetzt - st.st_mtime < ruhe_s:
            continue                                   # unverändert, nichts Neues oder wächst noch
        laeufe, sicher, info = logauswertung.werte_datei_aus(log, set(presets_von), ab=eintrag["sicher"])
        gelesen += info["gelesen"]
        for l in laeufe:
            if (l["guid"], l["beginn"]) not in bekannte:
                zustand.laeufe.append(l)
                bekannte.add((l["guid"], l["beginn"]))
                neu += 1
        if info["ohne_erweitert"]:
            protokoll(f"{log.name}: {info['ohne_erweitert']} Schlüssel ohne erweiterte Kampfprotokollierung – nicht ausgewertet",
                      zustand.ordner)
        erweitert = info["erweitert"] if info["erweitert"] is not None else eintrag.get("erweitert")
        zustand.index[str(log)] = {"sicher": sicher, "groesse": st.st_size, "erweitert": erweitert}
    # Hinweis „erweitert_aus“ nach dem neuesten gelesenen Log: kommt eines mit erweiterter Protokollierung, verschwindet er wieder
    # (Nachprüfung 1, N1)
    warnungen = {}
    gelesene = [(mtimes.get(k, 0), v.get("erweitert")) for k, v in zustand.index.items()
                if not k.startswith("_") and isinstance(v, dict) and v.get("erweitert") is not None]
    if gelesene and max(gelesene)[1] is False:
        warnungen["erweitert_aus"] = int(jetzt)
    for l in zustand.laeufe:                           # Presets können sich geändert haben: immer neu zuordnen
        z = zuordnung.ordne_zu(l, presets_von.get(l["guid"], []))
        l["preset"], l["veraendert"] = z["preset"], z["veraendert"]
        l["talentVon"], l["talentDiff"] = z.get("talentVon"), z.get("talentDiff")
        l["kombination"] = kombination(l)
    signatur = hashlib.sha1(json.dumps([[l["guid"], l["beginn"], l["preset"], l["veraendert"], l.get("talentVon")]
                                        for l in zustand.laeufe] + [sorted(warnungen)], sort_keys=True).encode()).hexdigest()
    ziel = retail / "Interface" / "AddOns" / "SetManager_Daten" / "Daten.lua"
    zustand.index["_warnungen"] = {k: 0 for k in warnungen}      # nur die Art, kein Zeitstempel: sonst wäre jeder Durchlauf eine Änderung
    if signatur == zustand.index.get("_signatur") and ziel.exists() and neu == 0:
        # Zustand nur schreiben, wenn sich etwas geändert hat (Nachprüfung 1)
        if json.dumps(zustand.index, sort_keys=True) != index_vorher:
            zustand.speichere()
        return {"neu": 0, "laeufe": len(zustand.laeufe), "datei": None, "grund": "unveraendert",
                "warnungen": sorted(warnungen), "gelesen": gelesen}
    zustand.index["_signatur"] = signatur
    zustand.speichere()
    datei = datendatei.schreibe(retail / "Interface" / "AddOns", zustand.laeufe, APP_VERSION,
                                warnungen=sorted(warnungen), interface=interface_nummer(retail))
    return {"neu": neu, "laeufe": len(zustand.laeufe), "datei": str(datei), "grund": None, "warnungen": sorted(warnungen),
            "gelesen": gelesen}
