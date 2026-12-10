# Fremdbausteine der SetManager-App und ihre Lizenzen

Stand 05.12.2026. Geladen nur von PyPI. Freigabe des Autors: „Ja, laden“.

| Baustein | Version | Lizenz | Wofür | Herkunft |
|---|---|---|---|---|
| pystray | 0.19.5 | LGPLv3 (Lizenztexte in `lizenzen\`) | Symbol im Infobereich der Taskleiste | PyPI, `pip install pystray` am 05.12.2026, 49 kB |
| Pillow | 12.3.0 | MIT-CMU | Bild für das Symbol (Abhängigkeit von pystray) | war schon installiert |
| six | 1.17.0 | MIT | Abhängigkeit von pystray | war schon installiert |
| Python | 3.14.2 | PSF License | Laufzeit in der .exe (PyInstaller) | vorhanden |
| PyInstaller | 6.22.2 | GPLv2 mit Ausnahme für gebaute Programme | Bau der .exe | vorhanden |

## Was LGPLv3 für die gebündelte SetManager.exe bedeutet

Das ist eine Einschätzung der Abteilung, keine juristische Prüfung:
- Die LGPL erlaubt, pystray in ein Programm unter anderer Lizenz einzubinden. Der Nutzer muss pystray aber durch eine eigene,
  geänderte Fassung ersetzen können (LGPLv3 Abschnitt 4).
- Bei einer einzigen .exe (PyInstaller onefile) geht das nur, indem man die App neu baut. Das ist erfüllt, wenn der vollständige
  Quellcode der App samt Bauanleitung öffentlich ist. Geplant ist genau das (PLAN V3: Quellcode offen auf GitHub, die .exe wird aus
  genau diesem Code gebaut, Bauvorlage `SetManager.spec`).
- Zusätzlich gehören neben die .exe in den Download (GitHub-Release):
  - der Lizenztext der LGPLv3 und, weil die LGPLv3 darauf aufbaut, der GPLv3 (beide in `lizenzen\`);
  - ein Hinweis, dass SetManager pystray verwendet und wo dessen Quellcode liegt (https://github.com/moses-palmer/pystray).
- Vor dem ersten öffentlichen Release: Diese Punkte in `/release` als Prüfschritt aufnehmen. Wer die Prüfung juristisch absichern
  will, entscheidet der Autor.

## Nachtrag 09.12.2026: alle Fremdbausteine der gebauten SetManager.exe

Laut Bau vom 05.12.2026 (`build\SetManager\PKG-00.toc`, `PYZ-00.toc`) stecken in der .exe nicht nur pystray, Pillow und six, sondern acht
Fremdpakete: charset-normalizer 3.4.4 (MIT), numpy 2.3.5 (BSD, mit eigenen Fremdteilen wie OpenBLAS), Pillow 12.3.0 (MIT-CMU),
psutil 7.2.1 (BSD-3-Clause), pystray 0.19.5 (LGPLv3), PyYAML 6.0.3 (MIT), six 1.17.0 (MIT), typing_extensions 4.15.0 (PSF-2.0), dazu die
Python-Laufzeit (PSF, samt bzip2, libffi, OpenSSL, Tcl/Tk und Microsoft-Laufzeit laut `python-LICENSE.txt`). numpy, PyYAML,
charset-normalizer und psutil braucht die App nicht selbst (kein Import in `setmanager_app`); PyInstaller nimmt sie mit, weil sie auf dem
Bau-Rechner installiert sind.

- `lizenzen_sammeln.py` liest den Bau, legt die Lizenzdateien aus den installierten Paketen nach `lizenzen\` und schreibt
  `lizenzen\THIRD-PARTY-NOTICES.txt` (englisch/deutsch, mit dem pystray-Hinweis zum Austausch nach LGPLv3 §4).
- Prüfung: `dev\lizenzen_pruefen.py` (Bau passt zur .exe, jede Lizenzdatei inhaltsgleich vorhanden, Hinweisdatei vollständig; eingebaute Gegenprobe).
- Für den Download (GitHub-Release, später mit `/release`): `SetManager.exe` zusammen mit dem ganzen Ordner `lizenzen\` ausliefern.
- (überholt durch den Nachtrag unten) Vorschlag an den CEO: in `SetManager.spec` `excludes=['numpy', 'yaml', 'charset_normalizer', 'psutil']` setzen. Die .exe
  würde kleiner und brauchte vier Lizenzen weniger; danach neu bauen, `lizenzen_sammeln.py` und alle App-Prüfungen laufen lassen.

## Nachtrag 2, 09.12.2026: unbenutzte Pakete ausgeschlossen (CEO 09.12.2026: „Ja, die vier unbenutzten Pakete … beim Bau ausschließen.“)

- `SetManager.spec`: `excludes=['numpy', 'yaml', 'charset_normalizer', 'psutil']`; neu gebaut 09.12.2026 00:33, 18,2 MB statt 30,6 MB.
  Die alte .exe liegt in `..\_alt\SetManager_0.1.1_bau_20261205.exe`, das Bauprotokoll in `..\_alt\bau_0912.log`.
- In der .exe stecken jetzt nur noch drei Fremdpakete: Pillow 12.3.0 (MIT-CMU), pystray 0.19.5 (LGPLv3) und six 1.17.0 (MIT), dazu die
  Python-Laufzeit. Auch typing_extensions ist herausgefallen. Die Lizenzdateien der fünf entfallenen Pakete liegen in
  `..\_alt\lizenzen_0512_bau\`.
- `lizenzen_pruefen.py` meldet jetzt auch überzählige Lizenzdateien.
- Rauchtest der neuen .exe gegen einen leeren Übungsordner: `--einmal` liefert „kein_charakter“; der normale Start schreibt
  „Start: Symbol im Infobereich“ (pystray und Pillow laden ohne numpy), läuft nach 12 s noch und ist danach beendet. Im Infobereich angesehen
  wurde das Symbol nicht.
