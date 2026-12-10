"""Lizenztexte für den Download der Set Manager-App sammeln (fremde Prüfung Punkt 26, LIZENZEN.md).

Liest aus dem letzten PyInstaller-Bau (`build\\SetManager\\PKG-00.toc`, `PYZ-00.toc`), welche Fremdpakete wirklich in der SetManager.exe stecken,
und legt deren Lizenzdateien aus den installierten Paketen (dist-info) nach `lizenzen\\` als `<Paket>-<Datei>.txt`; dazu die
`LICENSE.txt` der Python-Laufzeit (deckt laut Datei auch die mitgebauten Teile wie bzip2, libffi und den Microsoft-Laufzeitcode ab).
Schreibt `lizenzen\\THIRD-PARTY-NOTICES.txt` (englisch und deutsch): Liste mit Version, Lizenz, Quelle; Hinweis zu pystray (LGPLv3).
Lädt nichts aus dem Netz, ändert den Bau nicht. Prüfung: dev\\lizenzen_pruefen.py.
Aufruf: python lizenzen_sammeln.py
"""
import importlib.metadata as md
import re
import shutil
import sys
from pathlib import Path

PC = Path(__file__).resolve().parent
BAU = PC / "build" / "SetManager"
ZIEL = PC / "lizenzen"
EIGEN = {"setmanager_app", "start_setmanager"}
# Teile der Python-Laufzeit, die nicht als Paket installiert sind (Tcl/Tk-Daten, numpy-DLL-Ordner gehört zu numpy)
LAUFZEIT = {"tcl8", "_tcl_data", "_tk_data", "base_library.zip"}
ORDNER_ZU_PAKET = {"numpy.libs": "numpy"}
QUELLE = {"pystray": "https://github.com/moses-palmer/pystray", "pillow": "https://github.com/python-pillow/Pillow",
          "six": "https://github.com/benjaminp/six", "numpy": "https://github.com/numpy/numpy", "pyyaml": "https://github.com/yaml/pyyaml",
          "charset-normalizer": "https://github.com/jawah/charset_normalizer", "psutil": "https://github.com/giampaolo/psutil",
          "typing_extensions": "https://github.com/python/typing_extensions"}
# Namen, die schon vor diesem Skript in lizenzen\ lagen (05.12.2026, LIZENZEN.md) – gleicher Inhalt, Name bleibt
FESTE_NAMEN = {("pystray", "COPYING"): "pystray-COPYING-GPL-3.0.txt", ("pystray", "COPYING.LGPL"): "pystray-COPYING-LGPL-3.0.txt"}


def gebaute_teile(bau=BAU):
    """Oberste Namen aus PKG (Dateien) und PYZ (Module) des Baus."""
    teile = set()
    pkg = (bau / "PKG-00.toc").read_text(encoding="utf-8")
    for name, art in re.findall(r"\('([^']+)',\s*'[^']*',\s*'(BINARY|EXTENSION|DATA)'", pkg):
        teile.add(name.replace("\\", "/").split("/")[0])
    pyz = (bau / "PYZ-00.toc").read_text(encoding="utf-8")
    for name in re.findall(r"\('([^']+)',\s*'[^']*',\s*'PYMODULE'", pyz):
        teile.add(name.split(".")[0])
    return teile


def fremdpakete(teile):
    """{Paketname (klein): Distribution} der Fremdpakete im Bau."""
    zuordnung = md.packages_distributions()
    erg = {}
    for t in teile:
        if t in EIGEN or t in LAUFZEIT or t.endswith(".dist-info"):
            continue
        namen = [ORDNER_ZU_PAKET[t]] if t in ORDNER_ZU_PAKET else zuordnung.get(t, [])
        for n in namen:
            d = md.distribution(n)
            erg[d.metadata["Name"].lower()] = d
    return erg


def lizenzdateien(dist):
    return [f for f in (dist.files or []) if ".dist-info" in str(f) and re.search(r"LICEN[CS]E|COPYING|NOTICE", f.name, re.I)]


def lizenz_text(dist):
    m = dist.metadata
    klass = next((c.split("::")[-1].strip() for c in m.get_all("Classifier") or [] if c.startswith("License ::")), None)
    return m.get("License-Expression") or klass or ((m.get("License") or "").splitlines() or ["siehe Lizenzdatei"])[0][:60]


def sammle():
    ZIEL.mkdir(exist_ok=True)
    pakete = fremdpakete(gebaute_teile())
    zeilen = []
    for name in sorted(pakete):
        d = pakete[name]
        dateien = []
        for f in lizenzdateien(d):
            ziel = ZIEL / FESTE_NAMEN.get((name, f.name), f"{name}-{f.name}{'' if f.name.lower().endswith(('.txt', '.md')) else '.txt'}")
            shutil.copyfile(d.locate_file(f), ziel)
            dateien.append(ziel.name)
        zeilen.append((name, d.version, lizenz_text(d), QUELLE.get(name, d.metadata.get("Home-page") or ""), dateien))
    py = Path(sys.base_prefix) / "LICENSE.txt"
    shutil.copyfile(py, ZIEL / "python-LICENSE.txt")
    v = sys.version.split()[0]
    text = ["Set Manager app – third-party notices / Fremdbausteine", "",
            "SetManager.exe is built with PyInstaller and contains the following third-party software. Each license text is in this folder.",
            "SetManager.exe wird mit PyInstaller gebaut und enthält folgende Fremdbausteine. Die Lizenztexte liegen in diesem Ordner.", ""]
    text.append(f"- Python {v} – PSF License (with bundled components, see python-LICENSE.txt) – https://www.python.org")
    for name, ver, liz, quelle, dateien in zeilen:
        text.append(f"- {name} {ver} – {liz} – {quelle} – {', '.join(dateien) or 'NO LICENSE FILE'}")
    text += ["", "pystray is licensed under the GNU LGPL v3 (pystray-COPYING-LGPL-3.0.txt; it builds on the GNU GPL v3, pystray-COPYING-GPL-3.0.txt).",
             "You may replace pystray with a modified version: the complete source code of the Set Manager app and the build file",
             "SetManager.spec are published with this release; rebuild with PyInstaller after replacing pystray.",
             "pystray steht unter der GNU LGPL v3 (baut auf der GNU GPL v3 auf). Du darfst pystray durch eine geänderte Fassung ersetzen:",
             "Der vollständige Quellcode der Set Manager-App und die Bauvorlage SetManager.spec liegen diesem Release bei; nach dem Austausch mit",
             "PyInstaller neu bauen. pystray source / Quellcode: https://github.com/moses-palmer/pystray", ""]
    (ZIEL / "THIRD-PARTY-NOTICES.txt").write_text("\n".join(text), encoding="utf-8")
    return zeilen


if __name__ == "__main__":
    for z in sammle():
        print(z[0], z[1], z[2], z[4])
