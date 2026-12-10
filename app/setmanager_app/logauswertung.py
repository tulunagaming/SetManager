"""SetManager-App: Kampflog auswerten (nur lesen).

Je Mythisch+-Schlüssel eines bekannten Charakters (GUID aus der Addon-Speicherdatei) eine Zusammenfassung: Instanz, Schlüsselkarte,
Stufe, Affixe, Beginn, Dauer, Erfolg, Spec, Talentknoten und Ausrüstung aus COMBATANT_INFO, Schaden, DPS und Schaden je 10 s.
Rechenregeln aus Probe P5 (22/22 Kämpfe gleich Warcraft Logs, proben\\P5-ERGEBNIS.md, dev\\p5_dps_abgleich.py):
  * Quelle = der Charakter selbst oder ein eigener Begleiter (SPELL_SUMMON mit Flag „mine“, oder Zeilen, deren erweiterter Block die
    Quelle beschreibt und deren Besitzer der Charakter ist). Nie „Zeile enthält GUID“.
  * Ziel aus der eigenen Gruppe (Zielflags & 0x7) zählt nicht; das Reaktionsbit 0x10 ist dafür ungeeignet.
  * Schaden = Betrag − Overkill + absorbiert (*_DAMAGE) plus absorbierte Menge aus *_MISSED mit ABSORB; SPELL_ABSORBED nicht zusätzlich,
    SWING_DAMAGE_LANDED nicht (Doppel zu SWING_DAMAGE).
  * Dauer = Zeitstempel CHALLENGE_MODE_END − START (nicht die Spieluhr im END-Eintrag).
  * Ein END mit Erfolg 0 ist ein Abbruch und zählt nicht (WoW schreibt ein solches END auch direkt vor jedem Schlüsselstart);
    ein neuer START bei offenem Schlüssel verwirft den alten (fremde Prüfung Punkt 3).
  * Logkopf COMBAT_LOG_VERSION: Ist ADVANCED_LOG_ENABLED 0, fehlen die Angaben für die Rechnung – solche Läufe werden nicht
    geschrieben, sondern als Hinweis „erweitert_aus“ gemeldet (PLAN Abschnitt 1, fremde Prüfung Punkt 1).
Bosskämpfe im Schlachtzug (Autor 09.12.2026, Entscheidung Nr. 6/7): ENCOUNTER_START/END außerhalb eines Schlüssels ergeben je Charakter einen
Datensatz art = "boss" mit karte = −dungeonEncounterID und stufe = difficultyID; so laufen Zuordnung und Vergleich wie bei Schlüsseln.
Nur Siege zählen (ENCOUNTER_END mit Erfolg 1, wie bei Warcraft Logs); Dauer = Zeitstempel END − START; Ausrüstung und Talente aus dem
COMBATANT_INFO, das WoW beim ENCOUNTER_START schreibt. Bosse innerhalb eines Schlüssels gehören zum Schlüssel und ergeben keinen Datensatz.
"""
import csv
import re
from datetime import datetime

SPELL_DMG = {"SPELL_DAMAGE", "SPELL_PERIODIC_DAMAGE", "RANGE_DAMAGE", "DAMAGE_SPLIT", "SPELL_BUILDING_DAMAGE", "DAMAGE_SHIELD"}
SWING_DMG = {"SWING_DAMAGE"}
SPELL_MISS = {"SPELL_MISSED", "SPELL_PERIODIC_MISSED", "RANGE_MISSED", "DAMAGE_SHIELD_MISSED"}
SWING_MISS = {"SWING_MISSED"}
ABSCHNITT_S = 10


def zeit(ts):
    """'12/4/2026 20:21:52.7871' -> Sekunden seit der Epoche (Ortszeit)."""
    return datetime.strptime(ts, "%m/%d/%Y %H:%M:%S.%f").timestamp()


def num(x):
    try:
        return int(x)
    except (ValueError, TypeError):
        return 0


# --- verschachtelte Listen aus COMBATANT_INFO: (…) und […] -> Python-Listen ---------------------------
def _klammern(s, i):
    """Liest ab s[i] ('(' oder '[') bis zur passenden Klammer; liefert (Liste, Index danach)."""
    zu = ")" if s[i] == "(" else "]"
    i += 1
    erg, wort = [], ""
    while i < len(s):
        c = s[i]
        if c in "([":
            sub, i = _klammern(s, i)
            erg.append(sub)
            wort = None
            continue
        if c == zu or c == ",":
            if wort not in (None, ""):
                erg.append(int(wort) if re.fullmatch(r"-?\d+", wort) else wort)
            wort = ""
            i += 1
            if c == zu:
                return erg, i
            continue
        if wort is None:
            wort = ""
        wort += c
        i += 1
    return erg, i


def combatant_info(args):
    """args = Text nach 'COMBATANT_INFO,'. Liefert {guid, spec, knoten [..], ausruestung {slot: {...}}}."""
    vor, _, _ = args.partition("[")
    f = vor.rstrip(",").split(",")
    guid, spec = f[0], num(f[24]) if len(f) > 24 else 0
    rest = args[len(vor):]
    talente, i = _klammern(rest, 0)
    knoten = sorted(f"{t[0]}:{t[1]}:{t[2]}" for t in talente if isinstance(t, list) and len(t) >= 3)
    ausruestung = {}
    # nach den Talenten: PvP-Talente (…), dann die Ausrüstung […]
    j = rest.find("[", i)
    if j >= 0:
        gear, _ = _klammern(rest, j)
        for slot, e in enumerate(gear, 1):
            if not isinstance(e, list) or len(e) < 5 or not e[0]:
                continue
            verz = [x for x in (e[2] if isinstance(e[2], list) else []) if x]
            steine = e[4] if isinstance(e[4], list) else []
            ausruestung[slot] = {"id": e[0], "ilvl": e[1], "verz": verz[0] if verz else 0,
                                 "bonus": sorted(x for x in (e[3] if isinstance(e[3], list) else []) if isinstance(x, int)),
                                 "steine": sorted(x for x in steine[0::2] if isinstance(x, int) and x)}
    return {"guid": guid, "spec": spec, "knoten": knoten, "ausruestung": ausruestung}


class Auswerter:
    """Zeilenweise füttern (zeile()), fertige Läufe in self.laeufe."""

    def __init__(self, guids, erweitert=None):
        self.guids = set(guids)
        self.begleiter = {}            # GUID des Begleiters -> GUID des Besitzers
        self.offen = None              # laufender Schlüssel
        self.boss = None               # laufender Bosskampf außerhalb eines Schlüssels
        self.laeufe = []
        self.erweitert = erweitert     # ADVANCED_LOG_ENABLED aus dem Logkopf (None = unbekannt)
        self.ohne_erweitert = 0        # verworfene Läufe ohne erweiterte Protokollierung
        self.abbrueche = 0

    def _eigen(self, src):
        if src in self.guids:
            return src
        return self.begleiter.get(src)

    def zeile(self, line):
        tsr, _, rest = line.partition("  ")
        ev, _, args = rest.partition(",")
        args = args.rstrip("\r\n")
        if ev == "COMBAT_LOG_VERSION":
            self.erweitert = kopf_erweitert(args)
            return
        if ev == "CHALLENGE_MODE_START":
            if self.offen is not None:
                self.abbrueche += 1            # neuer Start bei offenem Schlüssel: der alte wurde abgebrochen
            self.boss = None
            f = next(csv.reader([args]))
            aff = re.search(r"\[([\d,]*)\]", args)
            self.offen = {"art": "schluessel", "name": f[0], "instanz": num(f[1]), "karte": num(f[2]), "stufe": num(f[3]),
                          "affixe": [int(x) for x in aff.group(1).split(",") if x] if aff else [],
                          "beginn": zeit(tsr), "spieler": {}, "erweitert": self.erweitert}
            return
        if ev == "CHALLENGE_MODE_END":
            o = self.offen
            self.offen = None
            if not o:
                return
            f = args.split(",")
            if len(f) < 2 or num(f[1]) == 0:
                self.abbrueche += 1            # Abbruch: zählt nicht
                return
            if o["erweitert"] is False:
                self.ohne_erweitert += 1       # ohne erweiterte Protokollierung wäre der Wert falsch
                return
            ende = zeit(tsr)
            dauer = max(ende - o["beginn"], 0.001)
            for guid, d in o["spieler"].items():
                self.laeufe.append({
                    "art": "schluessel", "guid": guid, "name": o["name"], "instanz": o["instanz"], "karte": o["karte"],
                    "stufe": o["stufe"], "affixe": o["affixe"], "beginn": round(o["beginn"]), "dauer": round(dauer, 1),
                    "erfolg": num(f[1]) if len(f) > 1 else 0, "spec": d.get("spec"), "knoten": d.get("knoten", []),
                    "ausruestung": d.get("ausruestung", {}), "schaden": d["schaden"], "dps": round(d["schaden"] / dauer),
                    "abschnitte": d["abschnitte"]})
            return
        if ev == "ENCOUNTER_START":
            if self.offen is None:             # Bosse im Schlüssel gehören zum Schlüssel
                f = next(csv.reader([args]))
                self.boss = {"art": "boss", "encounter": num(f[0]), "name": f[1] if len(f) > 1 else "",
                             "stufe": num(f[2]) if len(f) > 2 else 0, "instanz": num(f[4]) if len(f) > 4 else 0,
                             "beginn": zeit(tsr), "spieler": {}, "erweitert": self.erweitert}
            return
        if ev == "ENCOUNTER_END":
            b = self.boss
            self.boss = None
            if not b or self.offen is not None:
                return
            f = next(csv.reader([args]))
            if len(f) < 5 or num(f[0]) != b["encounter"] or num(f[4]) != 1:
                return                         # anderer Boss oder kein Sieg: zählt nicht
            if b["erweitert"] is False:
                self.ohne_erweitert += 1
                return
            dauer = max(zeit(tsr) - b["beginn"], 0.001)
            for guid, d in b["spieler"].items():
                if "knoten" not in d:
                    continue                   # ohne COMBATANT_INFO keine Zuordnung möglich
                self.laeufe.append({
                    "art": "boss", "guid": guid, "name": b["name"], "encounter": b["encounter"], "instanz": b["instanz"],
                    "karte": -b["encounter"], "stufe": b["stufe"], "affixe": [], "beginn": round(b["beginn"]), "dauer": round(dauer, 1),
                    "erfolg": 1, "spec": d.get("spec"), "knoten": d.get("knoten", []), "ausruestung": d.get("ausruestung", {}),
                    "schaden": d["schaden"], "dps": round(d["schaden"] / dauer), "abschnitte": d["abschnitte"]})
            return
        if ev == "COMBATANT_INFO":
            guid = args.split(",", 1)[0]
            akt = self.offen if self.offen is not None else self.boss
            if akt is not None and guid in self.guids:
                d = akt["spieler"].setdefault(guid, {"schaden": 0, "abschnitte": []})
                if "knoten" not in d:          # erste Angabe nach dem Schlüssel- bzw. Bossstart zählt
                    d.update(combatant_info(args))
            return
        if ev == "SPELL_SUMMON":
            f = next(csv.reader([args]))
            besitzer = self._eigen(f[0])
            if besitzer and len(f) > 6 and f[6].startswith("0x") and int(f[6], 16) & 0x1:
                self.begleiter[f[4]] = besitzer
            return
        akt = self.offen if self.offen is not None else self.boss
        if akt is None:
            return
        src = args.split(",", 1)[0]
        wer = self._eigen(src)
        istschaden = ev in SPELL_DMG or ev in SWING_DMG or ev in SPELL_MISS or ev in SWING_MISS
        if not istschaden:
            # Begleiter über den erweiterten Block erkennen (infoGUID == Quelle, Besitzer bekannt, Flag „mine“)
            if not wer:
                f = args.split(",")
                if len(f) > 12 and f[11] == src and f[12] in self.guids and f[2].startswith("0x") and int(f[2], 16) & 0x1:
                    self.begleiter[src] = f[12]
            return
        f = next(csv.reader([args]))
        if not wer and ev in SWING_DMG and len(f) > 9 and f[8] == src and f[9] in self.guids and f[2].startswith("0x") and int(f[2], 16) & 0x1:
            self.begleiter[src] = f[9]
            wer = f[9]
        if not wer:
            return
        if len(f) > 6 and f[6].startswith("0x") and int(f[6], 16) & 0x7:
            return                                           # Ziel aus der eigenen Gruppe
        menge = 0
        if ev in SPELL_DMG or ev in SWING_DMG:
            base = 30 if ev in SPELL_DMG else 27
            if len(f) < base + 7:
                return
            menge = num(f[base]) - max(num(f[base + 2]), 0) + num(f[base + 6])
        else:
            i = 11 if ev in SPELL_MISS else 8
            if len(f) > i + 2 and f[i] == "ABSORB":
                menge = num(f[i + 2])
        if menge == 0:
            return
        d = akt["spieler"].setdefault(wer, {"schaden": 0, "abschnitte": []})
        d["schaden"] += menge
        k = int((zeit(tsr) - akt["beginn"]) // ABSCHNITT_S)
        ab = d["abschnitte"]
        while len(ab) <= k:
            ab.append(0)
        ab[k] += menge


def kopf_erweitert(args):
    """'22,ADVANCED_LOG_ENABLED,1,BUILD_VERSION,…' -> True/False (None, wenn das Feld fehlt)."""
    f = args.split(",")
    for i, x in enumerate(f[:-1]):
        if x == "ADVANCED_LOG_ENABLED":
            return f[i + 1].strip() == "1"
    return None


def kopf_lesen(fh, zeilen=50):
    """Erweiterte Protokollierung laut Logkopf am Dateianfang (für das Weiterlesen ab einer gemerkten Stelle)."""
    fh.seek(0)
    for _ in range(zeilen):
        roh = fh.readline()
        if not roh:
            break
        line = roh.decode("utf-8", "replace")
        if "  COMBAT_LOG_VERSION," in line:
            return kopf_erweitert(line.split("  COMBAT_LOG_VERSION,", 1)[1])
    return None


def werte_datei_aus(pfad, guids, ab=0):
    """Datei ab Byte ab auswerten.
    Liefert (Läufe, sicher, info): sicher = Stelle, ab der beim nächsten Mal weitergelesen wird – Ende der letzten vollständigen
    Zeile, oder der Beginn eines noch offenen Schlüssels (fremde Prüfung Punkt 2: sonst würde alles nach dem letzten Schlüssel
    bei jedem Durchlauf erneut gelesen). info = {ohne_erweitert, abbrueche, erweitert, gelesen}."""
    with open(pfad, "rb") as fh:
        erweitert = kopf_lesen(fh) if ab > 0 else None
        a = Auswerter(guids, erweitert)
        fh.seek(ab)
        pos, sicher, start_pos = ab, ab, None
        for roh in fh:
            if not roh.endswith(b"\n"):
                break                          # unvollständige letzte Zeile: beim nächsten Mal
            zeile_start = pos
            pos += len(roh)
            line = roh.decode("utf-8", "replace")
            a.zeile(line)
            if "  CHALLENGE_MODE_START," in line or ("  ENCOUNTER_START," in line and a.offen is None and a.boss is not None):
                start_pos = zeile_start
            elif a.offen is None and a.boss is None:
                start_pos = None
            laeuft = a.offen is not None or a.boss is not None
            sicher = start_pos if (laeuft and start_pos is not None) else pos
    return a.laeufe, sicher, {"ohne_erweitert": a.ohne_erweitert, "abbrueche": a.abbrueche, "erweitert": a.erweitert,
                              "gelesen": pos - ab}
