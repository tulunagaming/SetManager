-------------------------------------------------------------------------------
-- SetManager – Reiter „Presets“ im Querformat (G2 „menue“, Autor 05.12.2026): oben zwei Auswahlmenüs (Schlüssel, Instanz),
-- darunter das Klappmenü „Preset“ mit Schloss vorn (G10) und „Neu“ (entschieden, Autor 05.12.2026: „Nicht als Listenfeld, sondern
-- als Dropdown.“), dann 16 Plätze in zwei Reihen à 8 und rechts Talentbild, „Anlegen“, „Angelegtes übernehmen“ (G4) sowie
-- „Umbenennen“ und „Löschen“ für das gewählte Preset (entschieden, Autor 05.12.2026: „Oben sollte dann ja nur für Neuanlage sein.“). Das gewählte Preset ist das der Instanz für den Spec der Ansicht (Spec-Klappmenü oben rechts,
-- entschieden, Autor 05.12.2026). Kernbau Teil (b)/(c).
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local St, P, S = ns.Stil, ns.Presets, ns.Spiel
local L = ns.L
ns.Englisch({
    ["Kopf"] = "Head", ["Hals"] = "Neck", ["Schult."] = "Should.", ["Schultern"] = "Shoulders", ["Rücken"] = "Back", ["Brust"] = "Chest",
    ["Handg."] = "Wrist", ["Handgelenke"] = "Wrist", ["Waffe"] = "Weapon", ["Waffenhand"] = "Main hand", ["Neben."] = "Off h.",
    ["Nebenhand"] = "Off hand", ["Hände"] = "Hands", ["Taille"] = "Waist", ["Beine"] = "Legs", ["Füße"] = "Feet",
    ["Ring 1"] = "Ring 1", ["Ring 2"] = "Ring 2", ["Finger 1"] = "Finger 1", ["Finger 2"] = "Finger 2",
    ["Schm. 1"] = "Trink. 1", ["Schm. 2"] = "Trink. 2", ["Schmuck 1"] = "Trinket 1", ["Schmuck 2"] = "Trinket 2",
    ["Das Preset ist gesperrt. Erst entsperren (Schloss anklicken)."] = "The preset is locked. Unlock it first (click the lock).",
    ["Dieses Preset gibt es nicht mehr."] = "This preset no longer exists.",
    ["Bitte einen Namen eingeben."] = "Please enter a name.",
    ["Der Name ist zu lang (höchstens 40 Zeichen)."] = "The name is too long (40 characters at most).",
    ["Dieser Platz gehört nicht zu den 16 Plätzen."] = "This slot is not one of the 16 slots.",
    ["Das ist kein Gegenstand."] = "That is not an item.",
    ["Nichts zum Übernehmen gewählt."] = "Nothing selected to copy.",
    ["Im Kampf gesperrt."] = "Locked in combat.",
    ["Im laufenden Schlüssel gesperrt."] = "Locked during a running key.",
    ["Ohne Instanz"] = "No dungeon", ["ohne"] = "none",
    ["Preset „%s“ entsperren? Danach lässt es sich wieder ändern."] = "Unlock preset \"%s\"? It can be changed again afterwards.",
    ["Entsperren"] = "Unlock", ["Abbrechen"] = "Cancel",
    ["Preset „%s“ löschen? Das lässt sich nicht rückgängig machen."] = "Delete preset \"%s\"? This cannot be undone.",
    ["Löschen"] = "Delete",
    ["Neuer Name für „%s“:"] = "New name for \"%s\":", ["Umbenennen"] = "Rename",
    ["Preset passt nicht mehr – neu festlegen?\n\n%s"] = "Preset no longer matches – set it again?\n\n%s",
    ["Neu festlegen"] = "Set again", ["Später"] = "Later",
    ["Neu festgelegt und wieder gesperrt."] = "Set again and locked.",
    [": Gegenstand verändert (z. B. aufgewertet)"] = ": item changed (e.g. upgraded)",
    [": Gegenstand nicht mehr vorhanden"] = ": item no longer present",
    ["Talentbild wurde geändert"] = "Talent loadout was changed",
    ["Allgemein: keine Werte (gehört zu keinem Boss)"] = "General: no values (not tied to a boss)",
    ["Allgemein: keine Werte (gehört zu keinem Dungeon)"] = "General: no values (not tied to a dungeon)",
    ["Talentbild gibt es nicht mehr"] = "Talent loadout no longer exists",
    ["„%s“:\n"] = "\"%s\":\n",
    [" Für einen anderen Spec vorbereitet: Talentbild „keins – Talente nicht ändern“; „Anlegen“ wechselt den Spec."] =
        " Prepared for another spec: talent loadout \"none – keep talents\"; \"Equip\" switches the spec.",
    [" Kein Talentbild eingetragen: Die aktiven Talente entsprechen keinem gespeicherten Talentbild (im Talentfenster speichern oder unter „Talentbild“ wählen)."] =
        " No talent loadout set: the active talents match no saved loadout (save it in the talent window or pick one under \"Talent loadout\").",
    ["„%s“ angelegt. Ziehe Gegenstände auf die Plätze oder übernimm das Angelegte."] =
        "\"%s\" created. Drag items onto the slots or copy what you have equipped.",
    ["„%s“ gesperrt: Diese Kombination ist deine Entscheidung."] = "\"%s\" locked: this combination is your choice.",
    ["Erst ein Preset wählen oder mit „Neu“ anlegen."] = "Pick a preset first or create one with \"New\".",
    ["%s passt nicht auf %s."] = "%s does not fit %s.",
    ["%s: %s übernommen."] = "%s: %s copied.",
    [" Preset gehört zu einem anderen Spec: nur die Ausrüstung übernommen."] = " Preset belongs to another spec: only the gear was copied.",
    [" Talentbild NICHT übernommen: Die aktiven Talente entsprechen keinem gespeicherten Talentbild (im Talentfenster speichern oder unter „Talentbild“ wählen)."] =
        " Talent loadout NOT copied: the active talents match no saved loadout (save it in the talent window or pick one under \"Talent loadout\").",
    ["Angelegtes übernommen."] = "Equipped gear copied.",
    ["Schlüssel"] = "Key", ["Schlachtzug"] = "Raid", ["Boss wählen"] = "Choose a boss",
    ["Noch kein Preset – „Neu“ legt eines an"] = "No preset yet – \"New\" creates one",
    ["Talentbild „%s“"] = "Talent loadout \"%s\"", ["keins – Talente nicht ändern"] = "none – keep talents",
    ["Neu"] = "New", ["Talentbild"] = "Talent loadout",
    ["Keine Talentbilder für diesen Spec lesbar"] = "No talent loadouts readable for this spec",
    ["  (gleiche Talente: %d weitere)"] = "  (same talents: %d more)", ["Gleiche Talente wie"] = "Same talents as",
    ["Anlegen"] = "Equip", ["Angelegtes übernehmen"] = "Copy equipped",
    ["Ausrüstung"] = "Gear", ["Spec"] = "Spec", ["Übernehmen"] = "Copy",
    ["Instanz wählen"] = "Choose dungeon", ["Preset wählen (%d)"] = "Choose preset (%d)", ["Noch kein Preset – „Neu“"] = "No preset yet – \"New\"",
    ["Für diese Instanz ist noch kein Preset gewählt – im Klappmenü „Preset“ wählen."] =
        "No preset chosen for this dungeon yet – pick one in the \"Preset\" menu.",
    ["keins (Talente weichen ab)"] = "none (talents differ)", ["Talentbild · angewendet: "] = "Talent loadout · active: ",
    ["Diese Instanz: %s · Bestwert %s DPS (%s)"] = "This dungeon: %s · best %s DPS (%s)",
    ["1 Lauf"] = "1 run", [" Läufe"] = " runs",
    ["Diese Instanz: Wert noch nicht vorhanden – so bekommst du Werte"] = "This dungeon: no value yet – how to get values",
    ["Ein Set je Spec"] = "One set per spec", ["(leer)"] = "(empty)", ["Set für %s"] = "Set for %s",
    ["%s: Bestwert %s DPS (%s, aus allen Instanzen)"] = "%s: best %s DPS (%s, from all dungeons)",
    ["%s: Wert noch nicht vorhanden – so bekommst du Werte"] = "%s: no value yet – how to get values",
    ["%d Instanz-Sets ruhen – Haken heraus holt sie zurück."] = "%d dungeon sets are resting – untick to bring them back.",
    ["1 Instanz-Set ruht – Haken heraus holt es zurück."] = "1 dungeon set is resting – untick to bring it back.",
    ["Kein Set für %s – Klick auf den Spec legt es an."] = "No set for %s – click the spec to create it.",
    ["Ein Set je Spec ist an. Vorbelegt: %s."] = "One set per spec is on. Prefilled: %s.",
    ["%s aus „%s“"] = "%s from \"%s\"", ["%s aus dem Angelegten"] = "%s from equipped gear", ["%s leer"] = "%s empty",
    ["Ein Set je Spec ist aus: Die Instanz-Sets sind wieder da, die Spec-Sets bleiben gespeichert."] =
        "One set per spec is off: the dungeon sets are back, the spec sets stay saved.",
    ["„%s“ angelegt (%s)."] = "\"%s\" created (%s).",
})
local SLOT, SLOT_ABSTAND, REIHE_H = 34, 6, 50

-- Reihenfolge wie im Charakterfenster (G2): obere Reihe linke Spalte + Waffen, untere Reihe rechte Spalte.
local PLATZ_INFO = {
    { 1, "HEADSLOT", "Kopf", "Kopf" }, { 2, "NECKSLOT", "Hals", "Hals" }, { 3, "SHOULDERSLOT", "Schult.", "Schultern" },
    { 15, "BACKSLOT", "Rücken", "Rücken" }, { 5, "CHESTSLOT", "Brust", "Brust" }, { 9, "WRISTSLOT", "Handg.", "Handgelenke" },
    { 16, "MAINHANDSLOT", "Waffe", "Waffenhand" }, { 17, "SECONDARYHANDSLOT", "Neben.", "Nebenhand" },
    { 10, "HANDSSLOT", "Hände", "Hände" }, { 6, "WAISTSLOT", "Taille", "Taille" }, { 7, "LEGSSLOT", "Beine", "Beine" },
    { 8, "FEETSLOT", "Füße", "Füße" }, { 11, "FINGER0SLOT", "Ring 1", "Finger 1" }, { 12, "FINGER1SLOT", "Ring 2", "Finger 2" },
    { 13, "TRINKET0SLOT", "Schm. 1", "Schmuck 1" }, { 14, "TRINKET1SLOT", "Schm. 2", "Schmuck 2" },
}
local PLATZ_NAME = {}
for _, e in ipairs(PLATZ_INFO) do PLATZ_NAME[e[1]] = L(e[4]) end

local FEHLERTEXT = {
    gesperrt = "Das Preset ist gesperrt. Erst entsperren (Schloss anklicken).",
    unbekannt = "Dieses Preset gibt es nicht mehr.",
    name_leer = "Bitte einen Namen eingeben.",
    name_lang = "Der Name ist zu lang (höchstens 40 Zeichen).",
    platz_ungueltig = "Dieser Platz gehört nicht zu den 16 Plätzen.",
    kein_link = "Das ist kein Gegenstand.",
    nichts_gewaehlt = "Nichts zum Übernehmen gewählt.",
    kampf = "Im Kampf gesperrt.",
    schluessel = "Im laufenden Schlüssel gesperrt.",
}

local T = {}          -- Elemente des Reiters
ns.PresetsTab = T
local spaeterSignatur  -- „Später“ bei der Schlosswarnung: gleiche Gründe nicht erneut melden

local function Meldung(text)
    T.meldungText = text or ""
    if T.status then T.status:SetText(text or "") end
end
T.Meldung = Meldung

local function Fehler(schluessel)
    Meldung(L(FEHLERTEXT[schluessel]) or tostring(schluessel))
end

local function DB() return ns.DB() end

-- gewählte Instanz (Schlüsselkarte) und deren Preset --------------------------------
local function Karte()
    local db = DB()
    if not db.karte then
        local liste = ns.Instanzen.Liste()
        if liste[1] then db.karte = liste[1].karte end
    end
    return db.karte
end
T.Karte = Karte

-- Spec der Ansicht (Klappmenü oben rechts): voreingestellt auf den aktiven Spec
local function AnsichtSpec()
    local db = DB()
    if not db.ansichtSpec then db.ansichtSpec = S.Spec() end
    return db.ansichtSpec
end
T.AnsichtSpec = AnsichtSpec

-- Beschriftung einer Instanz mit der Zahl ihrer Presets für den Spec der Ansicht, bei 0 ohne Zahl (Autor 05.12.2026, „wo (1)?“)
local function InstanzText(k)
    -- Raid-Boss: nur der Bossname (der Raid steht im Menü als Überschrift)
    -- „Allgemein“ (Schlüssel, Instanzen.lua I.ALLGEMEIN): nur das Wort, die Art steht im Feld daneben
    local name = (k == P.OHNE and L"Ohne Instanz") or (ns.Raids.IstBoss(k) and ns.Raids.Kurz(k)) or ns.Instanzen.IstAllgemein(k)
        or ns.Instanzen.Name(k) or ("Dungeon " .. k)
    local n = P.Zahl(k, AnsichtSpec())
    return name .. (n > 0 and (" (" .. n .. ")") or "")
end
T.InstanzText = InstanzText

-- alle Presets des Specs der Ansicht, gruppiert nach der Reihenfolge des Instanzmenüs
local function AllePresets()
    local reihenfolge = {}
    for i, e in ipairs(ns.Instanzen.Liste()) do reihenfolge[e.karte] = i end
    for _, a in ipairs(ns.Instanzen.Allgemein()) do reihenfolge[a.karte] = 0 end     -- wie im Dungeonmenü: vor den Dungeons
    return P.AlleDesSpecs(AnsichtSpec(), reihenfolge)
end
T.AllePresets = AllePresets

-- Spec-Modus (Entscheidung Nr. 4, Variante A aus gestaltung\spec_modus.html): je Charakter, Haken im Reiter und in den Optionen
local function Ich() return UnitGUID and UnitGUID("player") or nil end
local function SpecModus() return P.SpecModus(Ich()) end
T.SpecModus = SpecModus

local function Gewaehlt()
    if SpecModus() then return P.SpecSet(Ich(), AnsichtSpec()) end
    local k = Karte()
    return k and P.FuerInstanz(k, AnsichtSpec()) or nil
end
T.Gewaehlt = Gewaehlt

-- Auswahlmenü-Knopf im Stil eines Felds mit Pfeil
local function Feld(parent, breite)
    local b = St.Schuetze(CreateFrame("Button", nil, parent, "BackdropTemplate"))
    b:SetSize(breite, 22)
    St.Rahmen(b, 0.8)
    b.text = St.Text(b, "GameFontHighlightSmall", "")
    b.text:SetPoint("LEFT", 6, 0)
    b.text:SetPoint("RIGHT", -20, 0)
    b.text:SetJustifyH("LEFT")
    local pfeil = b:CreateTexture(nil, "ARTWORK")
    pfeil:SetSize(16, 16)
    pfeil:SetPoint("RIGHT", -3, 0)
    pfeil:SetTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up")
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
    return b
end

T.Feld = Feld

-- Schloss als Textsymbol für Menüeinträge (gesperrt gold, offen blass), wie das Schloss vorn an der Zeile
local function SchlossZeichen(gesperrt)
    if gesperrt then return "|TInterface\\AddOns\\SetManager\\Lock_zu:14:14:0:0:64:64:0:64:0:64:255:209:0|t" end
    return "|TInterface\\AddOns\\SetManager\\Lock_offen:14:14:0:0:64:64:0:64:0:64:150:150:150|t"
end
T.SchlossZeichen = SchlossZeichen

local function Menue(anker, aufbau)
    ns.Menue.Zeige(anker, aufbau)               -- eigenes Klappmenü im SetManager-Stil (Dialoge.lua)
end

-- Rückfragen im SetManager-Stil (Dialoge.lua) statt StaticPopup (Autor 05.12.2026) ---------------------
local DIALOGE = {
    SETMANAGER_ENTSPERREN = { text = "Preset „%s“ entsperren? Danach lässt es sich wieder ändern.", ja = "Entsperren", nein = "Abbrechen",
        beiJa = function(id) P.Entsperren(id); T.Aktualisieren() end },
    SETMANAGER_LOESCHEN = { text = "Preset „%s“ löschen? Das lässt sich nicht rückgängig machen.", ja = "Löschen", nein = "Abbrechen",
        beiJa = function(id)
            local ok, f = P.Loeschen(id)
            if not ok then Fehler(f) end
            T.Aktualisieren()
        end },
    SETMANAGER_UMBENENNEN = { text = "Neuer Name für „%s“:", ja = "Umbenennen", nein = "Abbrechen", eingabe = true,
        beiJa = function(id, name)
            local ok, f = P.Umbenennen(id, name or "")
            if not ok then Fehler(f) end
            T.Aktualisieren()
        end },
    SETMANAGER_PASST_NICHT = { text = "Preset passt nicht mehr – neu festlegen?\n\n%s", ja = "Neu festlegen", nein = "Später",
        beiJa = function(daten)
            P.NeuFestlegen(daten.id, daten.gruende, daten.knoten)
            spaeterSignatur = nil
            Meldung(L"Neu festgelegt und wieder gesperrt.")
            T.Aktualisieren()
        end,
        beiNein = function(daten) spaeterSignatur = daten.signatur end },
}

-- vorbelegung: Text im Eingabefeld (markiert), z. B. der bisherige eigene Name beim Umbenennen
local function ZeigeRueckfrage(name, textArg, daten, vorbelegung)
    local d = DIALOGE[name]
    ns.Dialog.Zeige({
        name = name, text = string.format(L(d.text), textArg or ""), ja = L(d.ja), nein = L(d.nein),
        eingabe = d.eingabe and { text = vorbelegung or "", markiert = vorbelegung ~= nil } or nil,
        beiJa = function(eingabe) d.beiJa(daten, eingabe) end,
        beiNein = d.beiNein and function() d.beiNein(daten) end or nil,
    })
end

-- Schlosswarnung (PLAN 2a): beim Öffnen, bei Auswahl, nach Ausrüstungs- und Talentänderung; nie im Kampf ----------
-- Knotenliste des zugeordneten Talentbilds; false, wenn es das Talentbild nicht mehr gibt (Schlosswarnung, fremde Prüfung Punkt 14)
local function KnotenDesTalentbilds(p)
    if not (p.talent and p.talent.configID) then return nil end
    local bilder = S.Talentbilder(p.spec or S.Spec())
    if #bilder == 0 then return nil end                 -- nicht lesbar (z. B. anderer Spec): nichts behaupten
    for _, b in ipairs(bilder) do
        if b.configID == p.talent.configID then return b.knoten end
    end
    return false
end
T.KnotenDesTalentbilds = KnotenDesTalentbilds

local function GruendeText(gruende)
    local zeilen = {}
    for _, g in ipairs(gruende) do
        if g.art == "veraendert" then zeilen[#zeilen + 1] = (PLATZ_NAME[g.slot] or g.slot) .. L": Gegenstand verändert (z. B. aufgewertet)"
        elseif g.art == "fehlt" then zeilen[#zeilen + 1] = (PLATZ_NAME[g.slot] or g.slot) .. L": Gegenstand nicht mehr vorhanden"
        elseif g.art == "talent" then zeilen[#zeilen + 1] = L"Talentbild wurde geändert"
        elseif g.art == "talent_fehlt" then zeilen[#zeilen + 1] = L"Talentbild gibt es nicht mehr" end
    end
    return table.concat(zeilen, "\n")
end
T.GruendeText = GruendeText

-- p: zu prüfendes Preset (Leiste beim Betreten); ohne Angabe das gewählte Preset im Fenster
function T.PruefeSchloss(p)
    if S.ImKampf() then return end
    p = p or Gewaehlt()
    if not (p and p.locked) then return end
    local knoten = KnotenDesTalentbilds(p)
    local gruende = P.SchlossPruefen(p, S.Vorhanden(), knoten)
    if #gruende == 0 then return end
    -- Kennung mit den Item-Links: eine weitere Aufwertung desselben Teils wird nach „Später“ wieder gemeldet
    local teile = { tostring(p.id) }
    for _, g in ipairs(gruende) do teile[#teile + 1] = g.art .. ":" .. tostring(g.slot) .. ":" .. tostring(g.neu or g.soll) end
    local signatur = table.concat(teile, "|")
    if signatur == spaeterSignatur then return end
    ZeigeRueckfrage("SETMANAGER_PASST_NICHT", string.format(L"„%s“:\n", p.name) .. GruendeText(gruende),
        { id = p.id, gruende = gruende, knoten = knoten, signatur = signatur })
end

-- Aktionen ---------------------------------------------------------------------------
-- „Neu“ belegt Spec und das angewendete Talentbild vor; die Ausrüstung bleibt leer (entschieden, Autor 05.12.2026:
-- „Ja, ja, soll's tun.“). Passen die aktiven Talente zu keinem gespeicherten Bild, wird das ausdrücklich gemeldet.
local function Neu()
    local ist = S.Ist()
    local spec = AnsichtSpec()
    local p, f = P.Neu(nil, spec, Karte())
    if not p then Fehler(f); return end
    local hinweis = ""
    if spec ~= ist.spec then
        hinweis = L" Für einen anderen Spec vorbereitet: Talentbild „keins – Talente nicht ändern“; „Anlegen“ wechselt den Spec."
    elseif ist.talent then
        P.SetzeTalent(p.id, ist.talent)
    else
        hinweis = L" Kein Talentbild eingetragen: Die aktiven Talente entsprechen keinem gespeicherten Talentbild (im Talentfenster speichern oder unter „Talentbild“ wählen)."
    end
    local k = Karte()
    if k then P.Zuordnen(k, p.id) end
    Meldung(string.format(L"„%s“ angelegt. Ziehe Gegenstände auf die Plätze oder übernimm das Angelegte.", p.name) .. hinweis)
    T.Aktualisieren()
end

-- Set eines Specs anlegen und klug vorbelegen (Entwurf, „Für alle drei Varianten gleich“): das gesperrte Instanz-Set dieses
-- Specs, sonst das mit dem besten DPS-Wert, sonst die getragene Ausrüstung (nur im aktiven Spec), sonst leer. Kopie, das Original ruht.
-- Rückgabe: Preset, Herkunft für die Meldung
local function SpecSetAnlegen(spec)
    local kandidaten, gesperrt = {}, {}
    for _, p in ipairs(P.Alle()) do
        if not p.specSet and p.spec == spec then
            kandidaten[#kandidaten + 1] = p
            if p.locked then gesperrt[#gesperrt + 1] = p end
        end
    end
    local function Wert(p) local w = ns.Werte.WertDesSets(p.id); return w and w.dps or 0 end
    local function Bester(liste)
        local b
        for _, p in ipairs(liste) do if not b or Wert(p) > Wert(b) then b = p end end
        return b
    end
    local quelle = Bester(gesperrt)
    if not quelle then
        local b = Bester(kandidaten)
        if b and Wert(b) > 0 then quelle = b end
    end
    local name = string.format(L"Set für %s", S.SpecName(spec) or tostring(spec))
    local herkunft
    if quelle then
        herkunft = string.format(L"%s aus „%s“", S.SpecName(spec) or spec, quelle.name)
    elseif S.Spec() == spec then
        local ist = S.Ist()
        quelle = { slots = ist.slots, talent = ist.talent }
        herkunft = string.format(L"%s aus dem Angelegten", S.SpecName(spec) or spec)
    else
        herkunft = string.format(L"%s leer", S.SpecName(spec) or spec)
    end
    local p = P.NeuesSpecSet(Ich(), spec, name, quelle)
    return p, herkunft
end
T.SpecSetAnlegen = SpecSetAnlegen

-- Haken „Ein Set je Spec“: an legt fehlende Spec-Sets vorbelegt an; aus lässt alles gespeichert (nichts geht verloren)
function T.SetzeSpecModus(an)
    local ich = Ich()
    if not ich then return end
    P.SetzeSpecModus(ich, an)
    if ns.SpecProxy then ns.SpecProxy.an = an and true or false end
    if an then
        local teile = {}
        for _, sp in ipairs(S.Specs()) do
            if not P.SpecSet(ich, sp.id) then
                local _, herkunft = SpecSetAnlegen(sp.id)
                teile[#teile + 1] = herkunft
            end
        end
        DB().ansichtSpec = S.Spec() or DB().ansichtSpec
        Meldung(#teile > 0 and string.format(L"Ein Set je Spec ist an. Vorbelegt: %s.", table.concat(teile, ", ")) or "")
    else
        Meldung(L"Ein Set je Spec ist aus: Die Instanz-Sets sind wieder da, die Spec-Sets bleiben gespeichert.")
    end
    if ns.Leiste and ns.Leiste.Verbergen then ns.Leiste.Verbergen() end
    T.Aktualisieren()
end

-- Klick auf einen Spec-Knopf: Ansicht auf diesen Spec; fehlt sein Set (gelöscht), wird es vorbelegt angelegt
local function SpecKlick(spec)
    DB().ansichtSpec = spec
    if not P.SpecSet(Ich(), spec) then
        local p, herkunft = SpecSetAnlegen(spec)
        Meldung(p and string.format(L"„%s“ angelegt (%s).", p.name, herkunft) or "")
    else
        Meldung("")
    end
    local f = ns.Fenster and ns.Fenster()
    if f and f.Waehle then f.Waehle("presets") else T.Aktualisieren() end
    T.PruefeSchloss()
end

-- Auswahl im Klappmenü „Preset“: Das Instanzfeld springt auf die Instanz des Presets, damit Anzeige, Werte und Leiste
-- zusammenpassen (Vorschlag CEO 06.12.2026). Das Instanzfeld bestimmt sonst nur, für welche Instanz „Neu“ anlegt.
local function Waehle(p)
    local k = P.KarteVon(p)
    DB().karte = k
    P.Zuordnen(k, p.id)
    T.Aktualisieren()
    T.PruefeSchloss()
end

local function SchlossKlick(p)
    if p.locked then
        ZeigeRueckfrage("SETMANAGER_ENTSPERREN", p.name, p.id)
    else
        P.Sperren(p.id)
        Meldung(string.format(L"„%s“ gesperrt: Diese Kombination ist deine Entscheidung.", p.name))
        T.Aktualisieren()
    end
end

local function Ablegen(slot)
    local p = Gewaehlt()
    local link = S.ItemAmZeiger()
    if not link then return end
    if not p then Meldung(L"Erst ein Preset wählen oder mit „Neu“ anlegen."); return end
    local grund = S.ImKampf() and "kampf" or nil
    if grund then Fehler(grund); return end
    if p.locked then Fehler("gesperrt"); return end
    if not S.PasstInPlatz(slot) then
        Meldung(string.format(L"%s passt nicht auf %s.", link, PLATZ_NAME[slot] or slot))
        return
    end
    local ok, f = P.SetzePlatz(p.id, slot, link)
    if not ok then Fehler(f); return end
    S.ZeigerLeeren()
    Meldung(string.format(L"%s: %s übernommen.", PLATZ_NAME[slot] or slot, link))
    T.Aktualisieren()
end

local function Leeren(slot)
    local p = Gewaehlt()
    if not (p and p.slots[slot]) then return end
    local ok, f = P.LeerePlatz(p.id, slot)
    if not ok then Fehler(f); return end
    T.Aktualisieren()
end

local function Uebernehmen(wahl)
    local p = Gewaehlt()
    if not p then Meldung(L"Erst ein Preset wählen oder mit „Neu“ anlegen."); return end
    local grund = S.Gesperrt()                         -- Kampf und laufender Schlüssel (Nachprüfung 1)
    if grund then Fehler(grund); return end
    local ist = S.Ist()
    local w = { ausruestung = wahl.ausruestung, spec = wahl.spec, talent = wahl.talent }
    local hinweis = ""
    if p.spec and ist.spec and p.spec ~= ist.spec then
        -- Preset für einen anderen Spec: Spec und Talentbild bleiben, nur die Ausrüstung wird übernommen
        w.spec, w.talent = false, false
        hinweis = L" Preset gehört zu einem anderen Spec: nur die Ausrüstung übernommen."
    end
    if w.talent and not ist.talent then
        w.talent = false
        hinweis = L" Talentbild NICHT übernommen: Die aktiven Talente entsprechen keinem gespeicherten Talentbild (im Talentfenster speichern oder unter „Talentbild“ wählen)."
    end
    local ok, f = P.Uebernehmen(p.id, ist, w)
    if not ok then
        if f == "nichts_gewaehlt" and hinweis ~= "" then Meldung(hinweis) else Fehler(f) end
        return
    end
    Meldung(L"Angelegtes übernommen." .. hinweis)
    T.Aktualisieren()
end

-- Aufbau -----------------------------------------------------------------------------
local function BaueFeld(parent, i, e)
    local b = St.Schuetze(CreateFrame("Button", nil, parent))
    b:SetSize(SLOT, SLOT)
    local spalte, reihe = (i - 1) % 8, math.floor((i - 1) / 8)
    b:SetPoint("TOPLEFT", spalte * (SLOT + SLOT_ABSTAND), -reihe * REIHE_H)
    b.slot = e[1]
    local _, leer = S.PlatzInfo(e[2])
    b.leer = leer or "Interface\\Icons\\INV_Misc_QuestionMark"
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.15)
    b.lbl = St.Text(b, "GameFontDisableSmall", L(e[3]))
    b.lbl:SetPoint("TOP", b, "BOTTOM", 0, -1)
    St.PasseEin(b.lbl, SLOT + SLOT_ABSTAND - 2)
    if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    b:SetScript("OnReceiveDrag", function() Ablegen(e[1]) end)
    b:SetScript("OnClick", function(_, taste)
        if taste == "RightButton" then Leeren(e[1]) else Ablegen(e[1]) end
    end)
    b:SetScript("OnEnter", function(self)
        local p = Gewaehlt()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local link = p and p.slots[e[1]]
        if link then GameTooltip:SetHyperlink(link) else GameTooltip:SetText(L(e[4])) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

function T.Baue(page, breite)
    T.page = page
    -- Zeile 1: Auswahlmenüs und Knöpfe
    -- Art: Schlüssel oder Schlachtzug (Entscheidung Nr. 7, Autor 09.12.2026: „die Raid-Bosse fehlen ja auch noch in der Anlage auf Seite 1“).
    -- Die Art folgt aus der gewählten Karte: Raid-Bosse haben negative Schlüssel (Raids.lua). Ein Wechsel springt auf den ersten
    -- Eintrag der anderen Art; Presets bleiben ihrer Instanz bzw. ihrem Boss zugeordnet.
    T.art = Feld(page, 150)
    T.art:SetPoint("TOPLEFT", 0, 0)
    T.art.text:SetText(L"Schlüssel")
    local function Wechsle(karte)
        if karte == nil then return end
        DB().karte = karte
        T.Aktualisieren()
        T.PruefeSchloss()
    end
    T.art:SetScript("OnClick", function(self)
        Menue(self, function(_, root)
            root:CreateRadio(L"Schlüssel", function() return not ns.Raids.IstBoss(Karte()) end, function()
                if ns.Raids.IstBoss(Karte()) then local e = ns.Instanzen.Liste()[1]; Wechsle(e and e.karte or P.OHNE) end
            end)
            root:CreateRadio(L"Schlachtzug", function() return ns.Raids.IstBoss(Karte()) end, function()
                if not ns.Raids.IstBoss(Karte()) then
                    local r = ns.Raids.Saison()[1]
                    if r and r.bosse[1] then Wechsle(ns.Raids.Schluessel(r, 1)) end
                end
            end)
        end)
    end)
    T.inst = Feld(page, 230)
    T.inst:SetPoint("LEFT", T.art, "RIGHT", 8, 0)
    T.inst:SetScript("OnClick", function(self)
        Menue(self, function(_, root)
            if ns.Raids.IstBoss(Karte()) then
                -- Schlachtzug: je Raid der Saison eine Überschrift, darunter seine Bosse (Entscheidung Nr. 7, 8)
                -- ein Eintrag „Allgemein“ über den Schlachtzügen, an keinen Boss gebunden (Raids.lua, R.ALLGEMEIN)
                for _, a in ipairs(ns.Raids.Allgemein()) do
                    local k = a.karte
                    root:CreateRadio(InstanzText(k), function() return DB().karte == k end, function()
                        DB().karte = k
                        T.Aktualisieren()
                        T.PruefeSchloss()
                    end)
                end
                for _, r in ipairs(ns.Raids.Saison()) do
                    root:CreateTitle(r.name)
                    for j in ipairs(r.bosse) do
                        local k = ns.Raids.Schluessel(r, j)
                        root:CreateRadio(InstanzText(k), function() return DB().karte == k end, function()
                            DB().karte = k
                            T.Aktualisieren()
                            T.PruefeSchloss()
                        end)
                    end
                end
                return
            end
            -- Schlüssel: ein Eintrag „Allgemein“ über den Dungeons, an keinen Dungeon gebunden (Instanzen.lua, I.ALLGEMEIN, Nr. 22)
            for _, a in ipairs(ns.Instanzen.Allgemein()) do
                local k = a.karte
                root:CreateRadio(InstanzText(k), function() return DB().karte == k end, function()
                    DB().karte = k
                    T.Aktualisieren()
                    T.PruefeSchloss()
                end)
            end
            local eintraege = ns.Instanzen.Liste()
            -- „Ohne Instanz“ nur, wenn es dort Presets gibt oder es gerade gewählt ist
            if P.Zahl(P.OHNE, AnsichtSpec()) > 0 or DB().karte == P.OHNE then eintraege[#eintraege + 1] = { karte = P.OHNE } end
            for _, e in ipairs(eintraege) do
                root:CreateRadio(InstanzText(e.karte), function() return DB().karte == e.karte end, function()
                    DB().karte = e.karte
                    T.Aktualisieren()
                    T.PruefeSchloss()
                end)
            end
        end)
    end)
    -- Zeile 2: Schloss, Klappmenü „Preset“ (alle Presets der Instanz für den Spec der Ansicht), Neu, Umbenennen, Löschen
    T.lock = St.Schuetze(CreateFrame("Button", nil, page))
    T.lock:SetSize(St.LOCK_GROESSE + 2, St.LOCK_GROESSE + 2)
    T.lock:SetPoint("TOPLEFT", T.art, "BOTTOMLEFT", 0, -6)
    T.lockTex = T.lock:CreateTexture(nil, "ARTWORK")
    T.lockTex:SetPoint("CENTER")
    T.lock:SetScript("OnClick", function() local p = Gewaehlt(); if p then SchlossKlick(p) end end)
    T.preset = Feld(page, 420)
    T.preset:SetPoint("LEFT", T.lock, "RIGHT", 4, 0)
    T.preset:SetScript("OnClick", function(self)
        local liste = AllePresets()
        Menue(self, function(_, root)
            if #liste == 0 then
                local r = root:CreateButton(L"Noch kein Preset – „Neu“ legt eines an", function() end)
                if r and r.SetEnabled then r:SetEnabled(false) end
            end
            for _, pr in ipairs(liste) do
                local unter = pr.talent and string.format(L"Talentbild „%s“", tostring(pr.talent.name)) or L"keins – Talente nicht ändern"
                local kurz = pr.karte == nil and L"ohne" or ns.Instanzen.Kurz(pr.karte)
                local text = SchlossZeichen(pr.locked) .. " " .. kurz .. " · " .. pr.name .. "  |cff999999" .. unter .. "|r"
                root:CreateRadio(text, function() local g = Gewaehlt(); return g ~= nil and g.id == pr.id end, function() Waehle(pr) end)
            end
        end)
    end)
    T.setFeld = St.Schuetze(CreateFrame("Frame", nil, page, "BackdropTemplate"))
    T.setFeld:SetSize(420, 22)
    St.Rahmen(T.setFeld, 0.8)
    T.setFeld:SetPoint("LEFT", T.lock, "RIGHT", 4, 0)
    T.setFeld.text = St.Text(T.setFeld, "GameFontHighlightSmall", "")
    T.setFeld.text:SetPoint("LEFT", 6, 0)
    T.setFeld:Hide()
    T.neu = St.Knopf(page, L"Neu", 60)
    T.neu:SetPoint("LEFT", T.inst, "RIGHT", 8, 0)        -- obere Reihe neben Schlüssel und Instanz (Autor 05.12.2026: „bitte in obere reihe“)
    T.neu:SetScript("OnClick", Neu)

    -- Haken „Ein Set je Spec“ rechts in der oberen Reihe, in beiden Ansichten an derselben Stelle (Entwurf Variante A)
    T.specHaken = St.Schuetze(CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate"))
    T.specHaken:SetSize(22, 22)
    T.specHakenText = St.Text(page, "GameFontHighlightSmall", L"Ein Set je Spec")
    T.specHakenText:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -5)
    T.specHaken:SetPoint("RIGHT", T.specHakenText, "LEFT", -2, 0)
    T.specHaken:SetScript("OnClick", function() T.SetzeSpecModus(not SpecModus()) end)
    -- Spec-Knöpfe statt „Schlüssel“/„Instanz“/„Neu“: einer je Spec der Klasse (Zahl aus dem Spiel), der gezeigte mit Cyan-Linie
    T.specKnoepfe = {}
    for i = 1, 4 do
        local b = St.Schuetze(CreateFrame("Button", nil, page, "BackdropTemplate"))
        b:SetSize(110, 26)
        St.Rahmen(b, 0.45)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(20, 20)
        b.icon:SetPoint("LEFT", 3, 0)
        b.text = St.Text(b, "GameFontHighlightSmall", "")
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
        b.line = b:CreateTexture(nil, "OVERLAY")
        b.line:SetPoint("BOTTOMLEFT", 1, 1); b.line:SetPoint("BOTTOMRIGHT", -1, 1); b.line:SetHeight(2)
        b.line:SetColorTexture(St.CYAN[1], St.CYAN[2], St.CYAN[3], 0.9)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
        b:SetScript("OnClick", function(self) if self.spec then SpecKlick(self.spec) end end)
        b:Hide()
        T.specKnoepfe[i] = b
    end

    -- Zeile 3: Plätze links, rechts Talentbild und Knöpfe
    T.raster = CreateFrame("Frame", nil, page)
    T.raster:SetSize(8 * (SLOT + SLOT_ABSTAND), 2 * REIHE_H)
    T.raster:SetPoint("TOPLEFT", T.lock, "BOTTOMLEFT", 0, -10)
    T.felder = {}
    for i, e in ipairs(PLATZ_INFO) do T.felder[i] = BaueFeld(T.raster, i, e) end

    local rechts = CreateFrame("Frame", nil, page)
    rechts:SetPoint("TOPLEFT", T.raster, "TOPRIGHT", 12, 0)
    rechts:SetSize(breite - T.raster:GetWidth() - 12, 2 * REIHE_H + 16)
    -- Beschriftung mit dem angewendeten Talentbild, gleiche Bilder als „A = B“ (Abnahme 15 und 17, fremde Prüfung Punkte 6, 7)
    local lbl = St.Text(rechts, "GameFontDisableSmall", L"Talentbild")
    lbl:SetPoint("TOPLEFT", 0, 0)
    lbl:SetWidth(rechts:GetWidth()); lbl:SetJustifyH("LEFT")
    if lbl.SetMaxLines then lbl:SetMaxLines(1) end
    T.talentLbl = lbl
    T.talent = Feld(rechts, rechts:GetWidth())
    T.talent:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -2)
    T.talent:SetScript("OnClick", function(self)
        local p = Gewaehlt(); if not p then return end
        if p.locked then Fehler("gesperrt"); return end
        local bilder = S.Talentbilder(p.spec or S.Spec())
        Menue(self, function(_, root)
            if #bilder == 0 then
                local r = root:CreateButton(L"Keine Talentbilder für diesen Spec lesbar", function() end)
                if r and r.SetEnabled then r:SetEnabled(false) end
            end
            for _, b in ipairs(bilder) do
                local gleich = P.GleicheTalentbilder(bilder, b.knoten)
                -- Eine Zeile je Eintrag: die lange „A = B = C“-Liste brach um und überlagerte die Nachbarzeilen
                -- (Autor 06.12.2026, Bildschirmfoto). Die Namen stehen jetzt im Tooltip, im Eintrag nur ihre Zahl.
                local text, andere = b.name, {}
                if #gleich > 1 then
                    for _, n in ipairs(gleich) do if n ~= b.name then andere[#andere + 1] = n end end
                    text = text .. string.format(L"  (gleiche Talente: %d weitere)", #andere)
                end
                local eintrag = root:CreateRadio(text, function() return p.talent and p.talent.configID == b.configID end, function()
                    local ok, f = P.SetzeTalent(p.id, b); if not ok then Fehler(f) end
                    T.Aktualisieren()
                end)
                if #andere > 0 and eintrag and eintrag.SetTooltip then
                    eintrag:SetTooltip(function(tip)
                        tip:AddLine(L"Gleiche Talente wie", 1, 0.82, 0)
                        for _, n in ipairs(andere) do tip:AddLine(n, 1, 1, 1) end
                    end)
                end
            end
            root:CreateRadio(L"keins – Talente nicht ändern", function() return p.talent == nil end, function()
                local ok, f = P.SetzeTalent(p.id, nil); if not ok then Fehler(f) end
                T.Aktualisieren()
            end)
        end)
    end)
    T.anlegen = St.Knopf(rechts, L"Anlegen", rechts:GetWidth())
    T.anlegen:SetPoint("TOPLEFT", T.talent, "BOTTOMLEFT", 0, -8)
    T.anlegen:SetScript("OnClick", function()
        local p = Gewaehlt()
        if not p then Meldung(L"Erst ein Preset wählen oder mit „Neu“ anlegen."); return end
        ns.Anlegen.Start(p, function(e)
            Meldung(e.meldung)
            T.Aktualisieren()
        end)
        T.Aktualisieren()
    end)
    T.uebernehmen = St.Knopf(rechts, L"Angelegtes übernehmen", rechts:GetWidth())
    T.uebernehmen:SetPoint("TOPLEFT", T.anlegen, "BOTTOMLEFT", 0, -4)
    -- Umbenennen und Löschen beziehen sich auf das gewählte Preset und stehen deshalb hier (Autor 05.12.2026); gesperrt ausgegraut
    local halb = math.floor((rechts:GetWidth() - 4) / 2)
    T.umbenennen = St.Knopf(rechts, L"Umbenennen", halb)
    T.umbenennen:SetPoint("TOPLEFT", T.uebernehmen, "BOTTOMLEFT", 0, -4)
    T.loeschen = St.Knopf(rechts, L"Löschen", halb)
    T.loeschen:SetPoint("LEFT", T.umbenennen, "RIGHT", 4, 0)
    T.umbenennen:SetScript("OnClick", function()
        local p = Gewaehlt(); if not p then return end
        if p.locked then Fehler("gesperrt"); return end
        -- eigener Name steht markiert im Feld (Rechtschreibkorrektur), Standardname „Preset N“ nicht (Autor 05.12.2026)
        local eigen = not tostring(p.name):match("^Preset %d+$")
        ZeigeRueckfrage("SETMANAGER_UMBENENNEN", p.name, p.id, eigen and p.name or nil)
    end)
    T.loeschen:SetScript("OnClick", function()
        local p = Gewaehlt(); if not p then return end
        if p.locked then Fehler("gesperrt"); return end
        ZeigeRueckfrage("SETMANAGER_LOESCHEN", p.name, p.id)
    end)
    T.uebernehmen:SetScript("OnClick", function(self)
        local db = DB()
        db.uebernehmenWahl = db.uebernehmenWahl or { ausruestung = true, spec = true, talent = true }
        local w = db.uebernehmenWahl
        Menue(self, function(_, root)
            for _, e in ipairs({ { "ausruestung", "Ausrüstung" }, { "spec", "Spec" }, { "talent", "Talentbild" } }) do
                root:CreateCheckbox(L(e[2]), function() return w[e[1]] end, function() w[e[1]] = not w[e[1]] end)
            end
            root:CreateButton(L"Übernehmen", function() Uebernehmen(w) end)
        end)
    end)

    -- „Diese Instanz: … · Bestwert …“ (Abnahme 2), nur mit eingeschaltetem Haken „Schadenswerte“ (Abnahme 8)
    T.wert = St.Text(page, "GameFontHighlightSmall", "")
    T.wert:SetPoint("TOPLEFT", T.raster, "BOTTOMLEFT", 0, -20)
    T.wert:SetWidth(breite); T.wert:SetJustifyH("LEFT")
    -- Tooltip mit vollem Wert (Abnahme 18); ohne Wert führt ein Klick zur Hilfe (Abnahme 8, fremde Prüfung Punkte 20, 24)
    T.wertKnopf = St.Schuetze(CreateFrame("Button", nil, page))
    T.wertKnopf:SetPoint("TOPLEFT", T.wert, "TOPLEFT")
    T.wertKnopf:SetSize(breite, 14)
    T.wertKnopf:SetScript("OnEnter", function(self)
        if not self.voll then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.voll); GameTooltip:Show()
    end)
    T.wertKnopf:SetScript("OnLeave", function() GameTooltip:Hide() end)
    T.wertKnopf:SetScript("OnClick", function(self) if self.zurHilfe and ns.ZeigeReiter then ns.ZeigeReiter("hilfe") end end)
    T.status = St.Text(page, "GameFontHighlightSmall", "")
    T.status:SetPoint("TOPLEFT", T.wert, "BOTTOMLEFT", 0, -4)
    T.status:SetWidth(breite)
    if T.status.SetMaxLines then T.status:SetMaxLines(2) end         -- nie über den Fensterrand (fremde Prüfung Punkt 19)
    T.status:SetJustifyH("LEFT")
    page.height = 22 + 6 + 24 + 10 + T.raster:GetHeight() + 20 + 14 + 4 + 26
end

-- Knopfsperre im Kampf und im Schlüssel (Sperre in Knopf und Funktion, fremde Prüfung Punkt 4)
function T.Sperre()
    if not T.page then return end
    local p = Gewaehlt()
    local frei = S.Gesperrt() == nil
    T.uebernehmen:SetEnabled(p ~= nil and not p.locked and frei)
    T.anlegen:SetEnabled(p ~= nil and not ns.Anlegen.Laeuft() and frei)
end

-- Anzeige ----------------------------------------------------------------------------
function T.Aktualisieren()
    if not T.page then return end
    local db = DB()
    P.InstanzAusNamen(ns.Instanzen.Liste())
    local k = Karte()
    local boss = ns.Raids.IstBoss(k)
    T.art.text:SetText(boss and L"Schlachtzug" or L"Schlüssel")
    T.inst.text:SetText(k and InstanzText(k) or (boss and L"Boss wählen") or L"Instanz wählen")
    local gewaehlt = Gewaehlt()
    local alle = AllePresets()
    local specModus = SpecModus()
    if T.specHaken.SetChecked then T.specHaken:SetChecked(specModus) end
    for _, f in ipairs({ T.art, T.inst, T.neu, T.preset }) do f:SetShown(not specModus) end
    T.setFeld:SetShown(specModus)
    local specs = specModus and S.Specs() or {}
    local x = 0
    for i, b in ipairs(T.specKnoepfe) do
        local sp = specs[i]
        b:SetShown(sp ~= nil)
        if sp then
            local set = P.SpecSet(Ich(), sp.id)
            local leer = not set or next(set.slots) == nil
            b.spec = sp.id
            b.icon:SetTexture(sp.icon)
            b.text:SetText(tostring(sp.name) .. (leer and (" |cff8c8c8c" .. L"(leer)" .. "|r") or ""))
            local w = math.ceil(b.text:GetStringWidth() or 60) + 38
            b:SetWidth(w)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", x, 2)
            x = x + w + 6
            b.line:SetShown(sp.id == AnsichtSpec())
        end
    end
    if specModus then
        T.setFeld.text:SetText(gewaehlt and gewaehlt.name or string.format(L"Kein Set für %s – Klick auf den Spec legt es an.", S.SpecName(AnsichtSpec()) or "?"))
    end
    T.lock:SetShown(gewaehlt ~= nil)
    if gewaehlt then St.Schloss(T.lockTex, gewaehlt.locked) end
    if gewaehlt then
        T.preset.text:SetText(gewaehlt.name)
    elseif #alle > 0 then
        T.preset.text:SetText(string.format(L"Preset wählen (%d)", #alle))
    else
        T.preset.text:SetText(L"Noch kein Preset – „Neu“")
    end
    for _, b in ipairs(T.felder) do
        local link = gewaehlt and gewaehlt.slots[b.slot]
        b.icon:SetTexture(link and S.Icon(link) or b.leer)
        b.icon:SetDesaturated(not link)
    end
    T.talent.text:SetText(gewaehlt and (gewaehlt.talent and tostring(gewaehlt.talent.name) or L"keins – Talente nicht ändern") or "–")
    local an = gewaehlt ~= nil
    T.umbenennen:SetEnabled(an and not gewaehlt.locked); T.loeschen:SetEnabled(an and not gewaehlt.locked)
    T.Sperre()
    if not specModus and not an and #alle > 0 then Meldung(L"Für diese Instanz ist noch kein Preset gewählt – im Klappmenü „Preset“ wählen.") end
    if specModus and (T.meldungText or "") == "" then
        local ids = {}
        for _, sp in ipairs(S.Specs()) do ids[#ids + 1] = sp.id end
        local n = P.Ruhend(ids)
        T.status:SetText(n == 1 and L"1 Instanz-Set ruht – Haken heraus holt es zurück." or
            (n > 1 and string.format(L"%d Instanz-Sets ruhen – Haken heraus holt sie zurück.", n) or ""))
    end
    -- angewendetes Talentbild (Abnahme 15/17)
    local ist = S.Ist()
    local angewendet = #ist.talentNamen > 0 and table.concat(ist.talentNamen, " = ") or L"keins (Talente weichen ab)"
    T.talentLbl:SetText(AnsichtSpec() == ist.spec and (L"Talentbild · angewendet: " .. angewendet) or L"Talentbild")
    -- Wertzeile: nur mit Haken „Schadenswerte“ und nicht beim Heiler (DPS, fremde Prüfung Punkt 21)
    local zeigen = ns.WerteAn() and S.Rolle(AnsichtSpec()) ~= "HEALER"
    T.wert:SetShown(zeigen); T.wertKnopf:SetShown(zeigen)
    T.wertKnopf.voll, T.wertKnopf.zurHilfe = nil, false
    if zeigen then
        local text = ""
        if specModus and gewaehlt then
            local w = ns.Werte.WertDesSets(gewaehlt.id)
            local spName = S.SpecName(AnsichtSpec()) or ""
            if w then
                text = string.format(L"%s: Bestwert %s DPS (%s, aus allen Instanzen)", spName, ns.Stil.KurzZahl(w.dps),
                    w.laeufe == 1 and L"1 Lauf" or (w.laeufe .. L" Läufe"))
                T.wertKnopf.voll = ns.Stil.VollZahl(w.dps) .. " DPS"
            else
                text = string.format(L"%s: Wert noch nicht vorhanden – so bekommst du Werte", spName)
                T.wertKnopf.zurHilfe = true
            end
        elseif gewaehlt and k and ns.Raids.IstAllgemein(k) then
            text = L"Allgemein: keine Werte (gehört zu keinem Boss)"
        elseif gewaehlt and k and ns.Instanzen.IstAllgemein(k) then
            text = L"Allgemein: keine Werte (gehört zu keinem Dungeon)"
        elseif gewaehlt and k then
            local w = ns.Werte.WertDesPresets(k, gewaehlt.id)
            if w then
                -- Raid-Boss: Schwierigkeitsgrad beim Namen („Heroisch“) statt seiner Kennzahl („Stufe 15“), wie im DPS-Reiter
                text = string.format(L"Diese Instanz: %s · Bestwert %s DPS (%s)", ns.Werte.StufeText(k, w.stufe), ns.Stil.KurzZahl(w.dps),
                    w.laeufe == 1 and L"1 Lauf" or (w.laeufe .. L" Läufe"))
                T.wertKnopf.voll = ns.Stil.VollZahl(w.dps) .. " DPS"
            else
                text = L"Diese Instanz: Wert noch nicht vorhanden – so bekommst du Werte"
                T.wertKnopf.zurHilfe = true
            end
        end
        T.wert:SetText(text)
    end
end
