"""SetManager-App: Läufe den Presets zuordnen (PLAN Abschnitt 2).

* Ausrüstung gleich: alle belegten Plätze des Presets tragen denselben Gegenstand in derselben Ausführung (Item-ID, Verzauberung,
  Edelsteine, Bonus-IDs); Ringe (11/12) und Schmuck (13/14) als Paar. Weicht nur die Ausführung ab (gleiche Item-ID), heißt der Lauf
  „Kombination X, Teil verändert“ (eigener Versuch im Rennen, nicht dem Preset zugeschlagen).
* Talentbild gleich: Die im Spiel gespeicherte Liste (gekaufte Ränge) steckt vollständig in COMBATANT_INFO, das höchstens ZUSATZ_MAX
  weitere Knoten trägt (P3: in jeder Zeile dieselben 6 aktiven, nicht gekauften Knoten; 22/22 erkannt).
* Spec muss gleich sein.
"""
import re

PAAR = {11: (11, 12), 12: (11, 12), 13: (13, 14), 14: (13, 14)}
PLAETZE = (1, 2, 3, 15, 5, 9, 16, 17, 10, 6, 7, 8, 11, 12, 13, 14)
ZUSATZ_MAX = 8


def ausfuehrung_aus_link(link):
    """Item-Link -> {id, verz, steine, bonus} wie in COMBATANT_INFO (Felder: PLAN Abschnitt 2; Presets.lua P.Ausfuehrung)."""
    m = re.search(r"item:([-\d:]+)", link or "")
    if not m:
        return None
    f = m.group(1).split(":")

    def n(i):
        try:
            return int(f[i - 1]) if i - 1 < len(f) and f[i - 1] else 0
        except ValueError:
            return 0
    anzahl = n(13)
    bonus = sorted(n(13 + k) for k in range(1, anzahl + 1) if n(13 + k))
    return {"id": n(1), "verz": n(2), "steine": sorted(x for x in (n(3), n(4), n(5), n(6)) if x), "bonus": bonus}


def _schluessel(a, genau):
    if not a:
        return None
    if not genau:
        return (a["id"],)
    return (a["id"], a["verz"], tuple(a["steine"]), tuple(a["bonus"]))


def vergleiche_ausruestung(preset_slots, lauf_ausruestung):
    """'gleich', 'veraendert' (nur Ausführung anders) oder 'anders'."""
    erledigt, veraendert = set(), False
    for s in PLAETZE:
        if s not in preset_slots or s in erledigt:
            continue
        gruppe = PAAR.get(s, (s,))
        erledigt.update(gruppe)
        soll = [ausfuehrung_aus_link(preset_slots[g]) for g in gruppe if g in preset_slots]
        ist = [lauf_ausruestung.get(g) for g in gruppe]
        for genau in (True, False):
            rest = [_schluessel(a, genau) for a in ist if a]
            ok = True
            for a in soll:
                k = _schluessel(a, genau)
                if k in rest:
                    rest.remove(k)
                else:
                    ok = False
            if ok:
                if not genau:
                    veraendert = True
                break
        else:
            return "anders"
    return "veraendert" if veraendert else "gleich"


def talent_passt(preset_knoten, lauf_knoten):
    p, l = set(preset_knoten or []), set(lauf_knoten or [])
    return bool(p) and p <= l and len(l - p) <= ZUSATZ_MAX


def reihenfolge(presets, guid, spec_modus, spec_sets):
    """Vergleichsreihenfolge je Charakter (Spec-Modus, Entscheidung Nr. 4): Ein vorbelegtes Spec-Set ist eine Kopie seines Instanz-Sets;
    ordne_zu nimmt den ersten Treffer. Mit Haken zuerst die Spec-Sets dieses Charakters, sonst alle Spec-Sets zuletzt – ohne Spec-Sets
    bleibt die Reihenfolge wie bisher."""
    eigene = set()
    sets = (spec_sets or {}).get(guid) or {}
    for v in (sets.values() if isinstance(sets, dict) else sets):
        eigene.add(v)
    an = bool((spec_modus or {}).get(guid))
    vorn = [p for p in presets if isinstance(p, dict) and an and p.get("specSet") and p.get("id") in eigene]
    mitte = [p for p in presets if isinstance(p, dict) and not p.get("specSet")]
    hinten = [p for p in presets if isinstance(p, dict) and p.get("specSet") and p not in vorn]
    return vorn + mitte + hinten


def ordne_zu(lauf, presets):
    """Liefert {preset: id oder None, veraendert: bool, talentVon, talentDiff}. Ohne Treffer: unbenannte Kombination (PLAN Abschnitt 2).
    Gleiche Ausrüstung, aber anderes Talentbild: talentVon = Preset, talentDiff = Zahl der Unterschiede
    („Talentbild verändert (n Unterschiede zu X)“, PLAN Abschnitt 2, fremde Prüfung Punkt 22)."""
    beste, talent_anders = None, None
    for p in presets:
        if not isinstance(p, dict):
            continue
        if p.get("spec") and lauf.get("spec") and p["spec"] != lauf["spec"]:
            continue
        slots = {int(k): v for k, v in (p.get("slots") or {}).items()}
        if not slots:
            continue
        talent = p.get("talent") or {}
        knoten = [talent["knoten"][k] for k in sorted(talent.get("knoten", {}))] if isinstance(talent.get("knoten"), dict) else talent.get("knoten")
        a = vergleiche_ausruestung(slots, {int(k): v for k, v in lauf.get("ausruestung", {}).items()})
        if knoten and not talent_passt(knoten, lauf.get("knoten")):
            if a == "gleich" and talent_anders is None:
                p_, l_ = set(knoten), set(lauf.get("knoten") or [])
                talent_anders = {"preset": None, "veraendert": False, "talentVon": p.get("id"),
                                 "talentDiff": max(len(p_ - l_), len(l_ - p_) - ZUSATZ_MAX, 1)}
            continue
        if a == "gleich":
            return {"preset": p.get("id"), "veraendert": False}
        if a == "veraendert" and beste is None:
            beste = {"preset": p.get("id"), "veraendert": True}
    return beste or talent_anders or {"preset": None, "veraendert": False}
