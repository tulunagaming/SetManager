"""SetManager-App: Start, erster Start, Autostart, Hintergrundschleife, Symbol im Infobereich (PLAN V6).

* Erster Start: kleines Fenster – WoW-Ordner bestätigen, „Mit Windows starten“ ja/nein (Autostart nach dem ersten Start aus).
* Autostart nur auf Wunsch über den Run-Schlüssel des Benutzers (HKCU\\...\\CurrentVersion\\Run), abschaltbar.
* Hintergrund: alle INTERVALL_S Sekunden ein Durchlauf (kern.durchlauf); Fehler nur ins Protokoll %APPDATA%\\SetManager\\protokoll.txt.
* Sichtbar über ein Symbol im Infobereich (entschieden, CEO 05.12.2026): Status „läuft / letzter Lauf ausgewertet um …“,
  „Logordner öffnen“, „Beenden“. Ohne pystray: kleines Statusfenster mit denselben Knöpfen (die App läuft nie unsichtbar).
Aufruf: SetManager.exe  |  python -m setmanager_app.app [--einmal] [--wow <_retail_-Ordner>]
"""
import argparse
import json
import os
import sys
import threading
import time
from pathlib import Path

from . import kern

INTERVALL_S = 15
RUN_SCHLUESSEL = r"Software\Microsoft\Windows\CurrentVersion\Run"
RUN_NAME = "SetManager"


# --- Einstellungen ------------------------------------------------------------------------------
def einstellungen_datei(ordner=None):
    return (ordner or kern.appdaten()) / "einstellungen.json"


def lade_einstellungen(ordner=None):
    try:
        return json.loads(einstellungen_datei(ordner).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def speichere_einstellungen(e, ordner=None):
    from .datendatei import schreibe_atomar
    schreibe_atomar(einstellungen_datei(ordner), json.dumps(e, ensure_ascii=False, indent=1))


def ordner_gueltig(p):
    p = Path(p)
    return p.name.lower() == "_retail_" and (p / "WTF").is_dir() and (p / "Interface").exists()


# --- Autostart ----------------------------------------------------------------------------------------
def startbefehl():
    if getattr(sys, "frozen", False):
        return f'"{sys.executable}"'
    return f'"{sys.executable}" -m setmanager_app.app'


def setze_autostart(an, winreg_modul=None):
    winreg = winreg_modul
    if winreg is None:
        import winreg
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, RUN_SCHLUESSEL, 0, winreg.KEY_SET_VALUE) as k:
        if an:
            winreg.SetValueEx(k, RUN_NAME, 0, winreg.REG_SZ, startbefehl())
        else:
            try:
                winreg.DeleteValue(k, RUN_NAME)
            except FileNotFoundError:
                pass


# --- Hintergrund -------------------------------------------------------------------------------------------
class Dienst:
    def __init__(self, retail: Path):
        self.retail = Path(retail)
        self.zustand = kern.Zustand(kern.appdaten())
        self.status = "läuft – noch kein Lauf ausgewertet"
        self.halt = threading.Event()

    def einmal(self):
        try:
            e = kern.durchlauf(self.retail, self.zustand)
            if e["grund"] == "kein_charakter":
                self.status = f"läuft – {kern.NAME} im Spiel einmal einloggen, dann geht es los"
            elif e["grund"] == "kein_logordner":
                self.status = "Logordner fehlt – im Spiel das Kampflog einschalten"
            elif "erweitert_aus" in e.get("warnungen", []):
                self.status = "Erweiterte Kampfprotokollierung ist aus – Läufe nicht ausgewertet"
            elif self.status.startswith("Erweiterte Kampfprotokollierung"):
                self.status = "läuft – erweiterte Kampfprotokollierung wieder an"
            if e["neu"]:
                kern.protokoll(f"{e['neu']} neue Läufe ausgewertet, {e['laeufe']} gesamt")
                if not e.get("warnungen"):
                    self.status = f"läuft – letzter Lauf ausgewertet um {time.strftime('%H:%M')}"
            return e
        except Exception as fehler:                      # nie abstürzen: ins Protokoll, weiter beobachten
            self.status = "Fehler – siehe protokoll.txt"
            kern.protokoll(f"Fehler: {type(fehler).__name__}: {fehler}")
            return None

    def schleife(self):
        while not self.halt.is_set():
            self.einmal()
            self.halt.wait(INTERVALL_S)


# --- Oberfläche --------------------------------------------------------------------------------------------
def erster_start(vorschlag):
    """Fenster: WoW-Ordner bestätigen, Autostart ja/nein. Liefert (ordner, autostart) oder None bei Abbruch."""
    import tkinter as tk
    from tkinter import filedialog, messagebox
    erg = {}
    w = tk.Tk()
    w.title(f"{kern.NAME} – erster Start")
    w.resizable(False, False)
    tk.Label(w, text=f"{kern.NAME} liest nur deinen Kampflog-Ordner und schreibt nur in den {kern.NAME}-Datenordner.\nEs sendet keine Daten.",
             justify="left").grid(row=0, column=0, columnspan=3, padx=12, pady=(12, 8), sticky="w")
    tk.Label(w, text="WoW-Ordner (_retail_):").grid(row=1, column=0, padx=12, sticky="w")
    pfad = tk.StringVar(value=str(vorschlag or ""))
    tk.Entry(w, textvariable=pfad, width=56).grid(row=1, column=1, padx=4)
    tk.Button(w, text="Ändern …", command=lambda: pfad.set(filedialog.askdirectory() or pfad.get())).grid(row=1, column=2, padx=12)
    auto = tk.BooleanVar(value=False)
    tk.Checkbutton(w, text="Mit Windows starten", variable=auto).grid(row=2, column=0, columnspan=3, padx=12, pady=6, sticky="w")

    def los():
        if not ordner_gueltig(pfad.get()):
            messagebox.showerror(kern.NAME, "Das ist kein _retail_-Ordner von World of Warcraft (WTF und Interface fehlen).")
            return
        erg["ordner"], erg["auto"] = pfad.get(), auto.get()
        w.destroy()
    tk.Button(w, text="Starten", width=14, command=los).grid(row=3, column=2, padx=12, pady=(4, 12), sticky="e")
    w.mainloop()
    return (erg["ordner"], erg["auto"]) if erg else None


def logordner_oeffnen(retail):
    os.startfile(str(Path(retail) / "Logs"))                 # nur lokaler Explorer


def menue_eintraege(dienst):
    """Einträge des Menüs im Infobereich (entschieden, CEO 05.12.2026): Status, „Logordner öffnen“, „Beenden“ – sonst nichts."""
    return [(lambda _: dienst.status, None, False),
            ("Logordner öffnen", lambda: logordner_oeffnen(dienst.retail), True),
            ("Beenden", lambda icon: (dienst.halt.set(), icon.stop()), True)]


def symbol(dienst):
    """Symbol im Infobereich (pystray) oder ersatzweise ein kleines Statusfenster."""
    try:
        import pystray
        from PIL import Image
    except ImportError:
        pystray = None
    kern.protokoll("Start: Symbol im Infobereich" if pystray else "Start: Statusfenster (pystray fehlt)")
    if pystray:
        bild = Image.open(Path(__file__).with_name("setmanager.ico")) if Path(__file__).with_name("setmanager.ico").exists() else Image.new("RGB", (64, 64), (41, 212, 240))
        menue = pystray.Menu(*[pystray.MenuItem(t, f, enabled=an) for t, f, an in menue_eintraege(dienst)])
        pystray.Icon("SetManager", bild, kern.NAME, menue).run()
        return
    import tkinter as tk
    w = tk.Tk()
    w.title(kern.NAME)
    w.resizable(False, False)
    text = tk.StringVar(value=dienst.status)
    tk.Label(w, textvariable=text, width=52, anchor="w").pack(padx=12, pady=(10, 6))
    leiste = tk.Frame(w); leiste.pack(padx=12, pady=(0, 10), fill="x")
    tk.Button(leiste, text="Logordner öffnen", command=lambda: logordner_oeffnen(dienst.retail)).pack(side="left")
    tk.Button(leiste, text="Beenden", command=lambda: (dienst.halt.set(), w.destroy())).pack(side="right")
    w.protocol("WM_DELETE_WINDOW", w.iconify)                 # Schließen verkleinert nur; Beenden beendet
    def neu():
        text.set(dienst.status)
        if not dienst.halt.is_set():
            w.after(2000, neu)
    neu()
    w.mainloop()
    dienst.halt.set()


def main(argv=None):
    ap = argparse.ArgumentParser(prog="SetManager")
    ap.add_argument("--einmal", action="store_true", help="einen Durchlauf machen und beenden")
    ap.add_argument("--wow", help="_retail_-Ordner")
    a = ap.parse_args(argv)
    e = lade_einstellungen()
    retail = a.wow or e.get("retail")
    if a.einmal:
        retail = retail or next(iter(kern.wow_retail_kandidaten()), None)
        if not retail:
            print("Kein WoW-Ordner gefunden – mit --wow angeben."); return 2
        print(json.dumps(Dienst(retail).einmal(), ensure_ascii=False))
        return 0
    if not retail or not ordner_gueltig(retail):
        wahl = erster_start(next(iter(kern.wow_retail_kandidaten()), ""))
        if not wahl:
            return 1
        retail, auto = wahl
        e.update(retail=retail, autostart=auto)
        speichere_einstellungen(e)
        try:
            setze_autostart(auto)
        except OSError as fehler:
            kern.protokoll(f"Autostart nicht gesetzt: {fehler}")
    dienst = Dienst(retail)
    threading.Thread(target=dienst.schleife, daemon=True).start()
    symbol(dienst)
    return 0


if __name__ == "__main__":
    sys.exit(main())
