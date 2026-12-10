-------------------------------------------------------------------------------
-- SetManager – Presets: Datenmodell und Regeln, ohne Oberfläche und ohne Blizzard-Aufrufe (testbar in der Attrappe).
-- Plan: PLAN.md Abschnitte 2 (Ausrüstung/Talentbild gleich), 2a (Zuordnen, Schloss, Warnung), 7 (Abweichung, G5, Itemlevel-Regel),
-- G4 (Übernehmen einzeln abwählbar). Kernbau Teil (a), CEO-Freigabe 05.12.2026.
--
-- Ein Preset:
--   { id, name, spec (SpecID oder nil), karte (Schlüsselkarte der Instanz oder nil = alt, überall sichtbar),
--     slots = { [slotID] = itemLink }, talent = { configID, name, knoten = { "n:e:r", ... } } oder nil,
--     locked = bool, sperrStand = { slots = {...}, knoten = {...}, spec } oder nil, erstellt = Zeit }
-- Rückgabe der ändernden Funktionen: true bzw. Ergebnis, oder nil, Fehlerschlüssel (für die Oberfläche):
--   "unbekannt", "gesperrt", "name_leer", "name_lang", "platz_ungueltig", "kein_link", "nichts_gewaehlt"
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local P = {}
ns.Presets = P

-- Die 16 Plätze (Hemd 4 und Wappenrock 19 gehören nicht dazu, G2).
P.PLAETZE = { 1, 2, 3, 15, 5, 9, 16, 17, 10, 6, 7, 8, 11, 12, 13, 14 }
local GUELTIG = {}
for _, s in ipairs(P.PLAETZE) do GUELTIG[s] = true end
-- Ringe und Schmuck werden als Paar verglichen (wow-addons.md Z. 66).
local PAAR = { [11] = { 11, 12 }, [12] = { 11, 12 }, [13] = { 13, 14 }, [14] = { 13, 14 } }
P.NAME_MAX = 40

local function Jetzt() return time and time() or 0 end

local function Finde(id)
    for i, p in ipairs(ns.DB().presets) do
        if p.id == id then return p, i end
    end
end
P.Finde = Finde

function P.Alle()
    return ns.DB().presets
end

local function NameOk(name)
    if type(name) ~= "string" then return nil, "name_leer" end
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil, "name_leer" end
    -- Länge in Zeichen, nicht in Bytes (Umlaute)
    local zeichen = select(2, name:gsub("[^\128-\191]", ""))
    if zeichen > P.NAME_MAX then return nil, "name_lang" end
    return name
end

-- „Ohne Instanz“: ältere Presets ohne Schlüsselkarte stehen nur unter diesem Eintrag und werden dort gezählt (CEO 05.12.2026,
-- nach des Autors Rückmeldung „wo (1)?“). In der Zuordnung steht dafür die Karte 0; im Preset selbst bleibt karte = nil.
P.OHNE = 0
local function KarteVon(p) return p.karte or P.OHNE end
P.KarteVon = KarteVon

-- Anlegen ---------------------------------------------------------------------
function P.Neu(name, spec, karte)
    if karte == P.OHNE then karte = nil end
    local db = ns.DB()
    if name == nil then name = "Preset " .. db.naechsteId end
    local ok, fehler = NameOk(name)
    if not ok then return nil, fehler end
    local p = { id = db.naechsteId, name = ok, spec = spec, karte = karte, slots = {}, talent = nil, locked = false, erstellt = Jetzt() }
    db.naechsteId = db.naechsteId + 1
    db.presets[#db.presets + 1] = p
    return p
end

function P.Umbenennen(id, name)
    local p = Finde(id)
    if not p then return nil, "unbekannt" end
    local ok, fehler = NameOk(name)
    if not ok then return nil, fehler end
    p.name = ok                       -- auch gesperrt erlaubt: der Name gehört nicht zur Kombination
    return true
end

function P.Loeschen(id)
    local p, i = Finde(id)
    if not p then return nil, "unbekannt" end
    if p.locked then return nil, "gesperrt" end
    local db = ns.DB()
    table.remove(db.presets, i)
    for _, sets in pairs(db.specSets) do
        for spec, pid in pairs(sets) do if pid == id then sets[spec] = nil end end
    end
    for inst, z in pairs(db.zuordnung) do
        if z == id then
            db.zuordnung[inst] = nil
        elseif type(z) == "table" then
            for spec, pid in pairs(z) do if pid == id then z[spec] = nil end end
            if next(z) == nil then db.zuordnung[inst] = nil end
        end
    end
    return true
end

-- Inhalt ändern (nie bei gesperrtem Preset, PLAN 2a) ---------------------------
local function Aenderbar(id)
    local p = Finde(id)
    if not p then return nil, "unbekannt" end
    if p.locked then return nil, "gesperrt" end
    return p
end

function P.SetzePlatz(id, slot, link)
    local p, fehler = Aenderbar(id)
    if not p then return nil, fehler end
    if not GUELTIG[slot] then return nil, "platz_ungueltig" end
    if type(link) ~= "string" or not link:find("item:%d+") then return nil, "kein_link" end
    p.slots[slot] = link
    return true
end

function P.LeerePlatz(id, slot)
    local p, fehler = Aenderbar(id)
    if not p then return nil, fehler end
    if not GUELTIG[slot] then return nil, "platz_ungueltig" end
    p.slots[slot] = nil
    return true
end

-- talent = { configID, name, knoten } oder nil (Zuordnung aufheben)
function P.SetzeTalent(id, talent)
    local p, fehler = Aenderbar(id)
    if not p then return nil, fehler end
    if talent ~= nil then
        talent = { configID = talent.configID, name = talent.name, knoten = ns.Kopie(talent.knoten or {}) }
    end
    p.talent = talent
    return true
end

function P.SetzeSpec(id, spec)
    local p, fehler = Aenderbar(id)
    if not p then return nil, fehler end
    p.spec = spec
    return true
end

-- „Angelegtes übernehmen“ (G4: Ausrüstung, Spec, Talentbild einzeln abwählbar).
-- ist = { slots = { [slot] = link }, spec = SpecID, talent = { configID, name, knoten } }
-- wahl = { ausruestung = bool, spec = bool, talent = bool }
function P.Uebernehmen(id, ist, wahl)
    local p, fehler = Aenderbar(id)
    if not p then return nil, fehler end
    wahl = wahl or { ausruestung = true, spec = true, talent = true }
    if not (wahl.ausruestung or wahl.spec or wahl.talent) then return nil, "nichts_gewaehlt" end
    if wahl.ausruestung then
        p.slots = {}
        for _, s in ipairs(P.PLAETZE) do
            local link = ist.slots and ist.slots[s]
            if type(link) == "string" and link:find("item:%d+") then p.slots[s] = link end
        end
    end
    if wahl.spec then p.spec = ist.spec end
    if wahl.talent then
        p.talent = ist.talent and { configID = ist.talent.configID, name = ist.talent.name, knoten = ns.Kopie(ist.talent.knoten or {}) } or nil
    end
    return true
end

-- Ausführung eines Gegenstands -------------------------------------------------
-- Item-Link: item:itemID:enchant:gem1:gem2:gem3:gem4:suffix:unique:linkLevel:specID:modifiersMask:itemContext:numBonus:bonus...
-- Verglichen werden Item-ID, Verzauberung, Edelsteine und Bonus-IDs (sortiert). Stufe, Spec im Link und Kontext ändern sich ohne
-- dass sich der Gegenstand ändert und zählen deshalb nicht (PLAN 2: „dieselbe Ausführung“).
function P.Ausfuehrung(link)
    if type(link) ~= "string" then return nil end
    local roh = link:match("item:([%-%d:]+)")
    if not roh then return nil end
    local f = {}
    for teil in (roh .. ":"):gmatch("([^:]*):") do f[#f + 1] = teil end
    local id = tonumber(f[1])
    if not id then return nil end
    local function n(i) return tonumber(f[i] or "") or 0 end
    local anzahl = n(13)
    local bonus = {}
    for i = 1, anzahl do
        local b = tonumber(f[13 + i] or "")
        if b then bonus[#bonus + 1] = b end
    end
    table.sort(bonus)
    return { id = id, verz = n(2), steine = { n(3), n(4), n(5), n(6) }, bonus = bonus,
             schluessel = table.concat({ id, n(2), n(3), n(4), n(5), n(6), table.concat(bonus, ".") }, ":") }
end

local function ItemID(link)
    local a = P.Ausfuehrung(link)
    return a and a.id
end

local function Merkmal(link, genau)
    local a = P.Ausfuehrung(link)
    if not a then return nil end
    return genau and a.schluessel or tostring(a.id)
end

-- Vergleich zweier Plätze bzw. Paare; liefert die abweichenden Plätze (Soll = Preset).
local function VergleicheSlots(soll, ist, genau)
    local abw, erledigt = {}, {}
    for _, s in ipairs(P.PLAETZE) do
        if soll[s] and not erledigt[s] then
            local gruppe = PAAR[s] or { s }
            for _, g in ipairs(gruppe) do erledigt[g] = true end
            -- Mehrfachmenge der Merkmale im Soll gegen Ist (Paar in beliebiger Reihenfolge)
            local zaehl = {}
            for _, g in ipairs(gruppe) do
                local m = Merkmal(soll[g], genau)
                if m then zaehl[m] = (zaehl[m] or 0) + 1 end
            end
            for _, g in ipairs(gruppe) do
                local m = Merkmal(ist[g], genau)
                if m and zaehl[m] and zaehl[m] > 0 then zaehl[m] = zaehl[m] - 1 end
            end
            local offen = 0
            for _, v in pairs(zaehl) do offen = offen + v end
            if offen > 0 then
                for _, g in ipairs(gruppe) do
                    if soll[g] then abw[#abw + 1] = { art = "platz", slot = g, soll = soll[g], ist = ist[g] } end
                end
            end
        end
    end
    return abw
end

local function Menge(liste)
    local m = {}
    for _, v in ipairs(liste or {}) do m[v] = true end
    return m
end

function P.KnotenGleich(a, b)
    a, b = a or {}, b or {}
    if #a ~= #b then return false end
    local m = Menge(a)
    for _, v in ipairs(b) do if not m[v] then return false end end
    return true
end

-- Abweichung beim Betreten (G5, PLAN 7): anderes Item auf einem belegten Platz (Paare beachtet), anderes Talentbild
-- (Knotenliste), anderer Spec. genau = true nur für gesperrte Presets (dann auch Ausführung inkl. Itemlevel).
-- ist = { slots, spec, knoten } (knoten = aktive Knotenliste)
function P.Abweichung(p, ist, genau)
    local abw = VergleicheSlots(p.slots or {}, ist.slots or {}, genau)
    if p.talent and p.talent.knoten and #p.talent.knoten > 0 and not P.KnotenGleich(p.talent.knoten, ist.knoten) then
        abw[#abw + 1] = { art = "talent", soll = p.talent.name }
    end
    if p.spec and ist.spec and p.spec ~= ist.spec then
        abw[#abw + 1] = { art = "spec", soll = p.spec, ist = ist.spec }
    end
    return abw
end

-- Schloss -----------------------------------------------------------------------
function P.Sperren(id)
    local p = Finde(id)
    if not p then return nil, "unbekannt" end
    p.locked = true
    p.sperrStand = { slots = ns.Kopie(p.slots), knoten = ns.Kopie(p.talent and p.talent.knoten or {}), spec = p.spec,
                     zeit = Jetzt() }
    return true
end

-- Entsperren nur mit eigenem Klick und Rückfrage (die Rückfrage stellt die Oberfläche; hier nur der Zustand).
function P.Entsperren(id)
    local p = Finde(id)
    if not p then return nil, "unbekannt" end
    p.locked = false
    p.sperrStand = nil
    return true
end

-- Warnung „Preset passt nicht mehr – neu festlegen?“ (PLAN 2a; nie still entsperren).
-- vorhanden = Liste aller Item-Links, die der Spieler hat (angelegt und Taschen); knotenJetzt = aktuelle Knotenliste des
-- zugeordneten Talentbilds (nil, wenn nicht lesbar). Ergebnis: { } wenn alles passt, sonst Gründe:
--   { art = "veraendert", slot, soll, neu }  gleiche Item-ID in anderer Ausführung vorhanden
--   { art = "fehlt", slot, soll }           Gegenstand nicht mehr vorhanden
--   { art = "talent" }                       Knotenliste des Talentbilds geändert
--   { art = "talent_fehlt" }                 zugeordnetes Talentbild gibt es nicht mehr (knotenJetzt == false)
function P.SchlossPruefen(p, vorhanden, knotenJetzt)
    if not (p and p.locked and p.sperrStand) then return {} end
    local gruende = {}
    local genau, nachId = {}, {}
    for _, link in ipairs(vorhanden or {}) do
        local a = P.Ausfuehrung(link)
        if a then
            genau[a.schluessel] = (genau[a.schluessel] or 0) + 1
            nachId[a.id] = nachId[a.id] or link
        end
    end
    for _, s in ipairs(P.PLAETZE) do
        local soll = p.sperrStand.slots[s]
        if soll then
            local a = P.Ausfuehrung(soll)
            if a and genau[a.schluessel] and genau[a.schluessel] > 0 then
                genau[a.schluessel] = genau[a.schluessel] - 1   -- zwei gleiche Ringe brauchen zwei Stück
            elseif a and nachId[a.id] then
                gruende[#gruende + 1] = { art = "veraendert", slot = s, soll = soll, neu = nachId[a.id] }
            else
                gruende[#gruende + 1] = { art = "fehlt", slot = s, soll = soll }
            end
        end
    end
    if knotenJetzt == false and #p.sperrStand.knoten > 0 then
        gruende[#gruende + 1] = { art = "talent_fehlt" }
    elseif knotenJetzt and #p.sperrStand.knoten > 0 and not P.KnotenGleich(p.sperrStand.knoten, knotenJetzt) then
        gruende[#gruende + 1] = { art = "talent" }
    end
    return gruende
end

-- „Neu festlegen“: neue Ausführung übernehmen und wieder sperren.
function P.NeuFestlegen(id, gruende, knotenJetzt)
    local p = Finde(id)
    if not p then return nil, "unbekannt" end
    for _, g in ipairs(gruende or {}) do
        if g.art == "veraendert" then p.slots[g.slot] = g.neu
        elseif g.art == "fehlt" then p.slots[g.slot] = nil
        elseif g.art == "talent" and p.talent and knotenJetzt then p.talent.knoten = ns.Kopie(knotenJetzt)
        elseif g.art == "talent_fehlt" then p.talent = nil end
    end
    return P.Sperren(id)
end

-- Spec-Modus (Entscheidung Nr. 2/4, Autor 09.12.2026: „…für jeden Spec nur ein Set…“, Variante A): je Charakter und Spec
-- genau ein Set. Ein Spec-Set ist ein normales Preset mit specSet = true (ohne Instanz); es steht nie in der Instanzansicht, und die
-- Instanz-Presets bleiben unverändert gespeichert („ruhen“), solange der Haken an ist.
function P.IstSpecSet(p) return p ~= nil and p.specSet == true end

function P.SpecModus(guid)
    return guid ~= nil and ns.DB().specModus[guid] == true
end

function P.SetzeSpecModus(guid, an)
    if not guid then return nil, "unbekannt" end
    ns.DB().specModus[guid] = an and true or nil
    return true
end

function P.SpecSet(guid, spec)
    if not (guid and spec) then return nil end
    local sets = ns.DB().specSets[guid]
    local id = sets and sets[spec]
    if not id then return nil end
    local p = Finde(id)
    if not p then sets[spec] = nil; return nil end          -- verwaist (gelöscht): aufräumen
    return p
end

-- neues Spec-Set; quelle = Preset oder { slots, talent } zum Vorbelegen (Kopie, das Original bleibt unberührt)
function P.NeuesSpecSet(guid, spec, name, quelle)
    if not (guid and spec) then return nil, "unbekannt" end
    local p, fehler = P.Neu(name, spec, nil)
    if not p then return nil, fehler end
    p.specSet = true
    if quelle then
        for _, s in ipairs(P.PLAETZE) do
            local link = quelle.slots and quelle.slots[s]
            if type(link) == "string" and link:find("item:%d+") then p.slots[s] = link end
        end
        if quelle.talent then
            p.talent = { configID = quelle.talent.configID, name = quelle.talent.name, knoten = ns.Kopie(quelle.talent.knoten or {}) }
        end
    end
    local db = ns.DB()
    db.specSets[guid] = db.specSets[guid] or {}
    db.specSets[guid][spec] = p.id
    return p
end

-- Instanz-Presets, die im Spec-Modus ruhen: alle Nicht-Spec-Sets der genannten Specs (und ältere ohne Spec)
function P.Ruhend(specs)
    local gilt = {}
    for _, s in ipairs(specs or {}) do gilt[s] = true end
    local n = 0
    for _, p in ipairs(ns.DB().presets) do
        if not p.specSet and (p.spec == nil or gilt[p.spec]) then n = n + 1 end
    end
    return n
end

-- Instanz-Zuordnung: je Schlüsselkarte und Spec ein gewähltes Preset („je Instanz ein gewähltes Preset“; je Spec getrennt,
-- entschieden Autor 05.12.2026: Presets für andere Specs vorbereiten). Gespeichert als zuordnung[karte] = { [spec oder 0] = id };
-- ältere Stände mit zuordnung[karte] = id werden weiter gelesen.
local function SpecSchluessel(spec) return spec or 0 end

function P.Zuordnen(karte, id)
    if type(karte) ~= "number" then return nil, "unbekannt" end
    local db = ns.DB()
    if id == nil then db.zuordnung[karte] = nil; return true end
    local p = Finde(id)
    if not p or p.specSet then return nil, "unbekannt" end      -- Spec-Sets gehören zu keiner Instanz
    local z = db.zuordnung[karte]
    if type(z) ~= "table" then
        local alt = z and Finde(z)
        z = {}
        if alt and alt.id ~= id then z[SpecSchluessel(alt.spec)] = alt.id end
        db.zuordnung[karte] = z
    end
    z[SpecSchluessel(p.spec)] = id
    return true
end

-- gewähltes Preset einer Instanz für einen Spec (ohne Spec: das ohne Spec bzw. das erste)
function P.FuerInstanz(karte, spec)
    local db = ns.DB()
    local z = db.zuordnung[karte]
    if z == nil then return nil end
    if type(z) ~= "table" then
        local p = Finde(z)
        if not p then db.zuordnung[karte] = nil; return nil end     -- verwaiste Zuordnung aufräumen
        if spec and p.spec and p.spec ~= spec then return nil end
        if p.karte ~= nil and p.karte ~= karte then return nil end                 -- gehört ausdrücklich zu einer anderen Instanz (Zuordnung bleibt stehen)
        return p
    end
    local id = spec and (z[spec] or z[0]) or z[0]
    if not spec and id == nil then for _, v in pairs(z) do id = v; break end end
    if id == nil then return nil end
    local p = Finde(id)
    if not p then
        for k, v in pairs(z) do if v == id then z[k] = nil end end
        if next(z) == nil then db.zuordnung[karte] = nil end
        return nil
    end
    if p.karte ~= nil and p.karte ~= karte then return nil end                     -- gehört ausdrücklich zu einer anderen Instanz (Zuordnung bleibt stehen)
    return p
end

-- gewählte Presets einer Instanz für andere Specs als spec (Leiste, Punkt 9)
function P.AndereSpecs(karte, spec)
    local z, erg = ns.DB().zuordnung[karte], {}
    if type(z) == "table" then
        for k, id in pairs(z) do
            local p = Finde(id)
            if p and k ~= 0 and k ~= spec and (p.karte == nil or p.karte == karte) then erg[#erg + 1] = p end
        end
    elseif z ~= nil then
        local p = Finde(z)
        if p and p.spec and p.spec ~= spec and (p.karte == nil or p.karte == karte) then erg[#erg + 1] = p end
    end
    table.sort(erg, function(a, b) return a.id < b.id end)
    return erg
end

-- Presets für das Klappmenü: zur Instanz und zum Spec der Ansicht (Presets ohne Spec bei jedem Spec; ohne Instanz nur unter P.OHNE)
function P.FuerAnsicht(karte, spec)
    local erg = {}
    for _, p in ipairs(ns.DB().presets) do
        if not p.specSet and KarteVon(p) == karte and (p.spec == nil or spec == nil or p.spec == spec) then erg[#erg + 1] = p end
    end
    return erg
end

-- Klappmenü „Preset“: immer alle Presets des Specs, nach Instanz gruppiert (Reihenfolge der Dungeonliste, „ohne Instanz“ zuletzt),
-- innerhalb der Instanz nach Anlage. Autor 06.12.2026: „Unten in der Filterliste, also unten in dem Pulldown, sollen immer alle
-- Presets angezeigt werden.“ reihenfolge = { [karte] = Platz }
function P.AlleDesSpecs(spec, reihenfolge)
    local erg = {}
    for _, p in ipairs(ns.DB().presets) do
        if not p.specSet and (p.spec == nil or spec == nil or p.spec == spec) then erg[#erg + 1] = p end
    end
    local function platz(p)
        if p.karte == nil then return math.huge end
        return (reihenfolge and reihenfolge[p.karte]) or (100000 + p.karte)
    end
    table.sort(erg, function(a, b)
        local pa, pb = platz(a), platz(b)
        if pa ~= pb then return pa < pb end
        return a.id < b.id
    end)
    return erg
end

-- Zahl in Klammern (Instanzmenü und geschlossenes Feld): die Presets dieser Instanz für den Spec der Ansicht
function P.Zahl(karte, spec) return #P.FuerAnsicht(karte, spec) end

-- Einmalig: ältere Presets ohne Instanz der Instanz zuordnen, deren Kürzel vorn im Namen steht, z. B. „MR …“ -> Mördergasse
-- (CEO 05.12.2026). Erst gleiches Kürzel, sonst ein Kürzel, das mit dem Wort beginnt („RL“ -> „RLP“), jeweils nur bei genau
-- einem Treffer; sonst bleibt das Preset unter „Ohne Instanz“. Läuft erst, wenn das Spiel die Dungeonliste liefert.
function P.InstanzAusNamen(liste)
    local db = ns.DB()
    if db.instanzAusNamen or type(liste) ~= "table" or #liste == 0 then return 0 end
    local n = 0
    for _, p in ipairs(db.presets) do
        local wort = p.karte == nil and not p.specSet and tostring(p.name or ""):match("^%s*(%a+)")
        if wort and #wort >= 2 then
            wort = wort:upper()
            local gleich, beginnt = {}, {}
            for _, e in ipairs(liste) do
                local k = tostring(e.kurz or ""):upper()
                if k == wort then gleich[#gleich + 1] = e.karte
                elseif k:sub(1, #wort) == wort then beginnt[#beginnt + 1] = e.karte end
            end
            local karte = (#gleich == 1 and gleich[1]) or (#gleich == 0 and #beginnt == 1 and beginnt[1]) or nil
            if karte then p.karte = karte; n = n + 1 end
        end
    end
    db.instanzAusNamen = true
    return n
end

-- Gleiche Talentbilder (Abnahme 17): alle Namen mit derselben Knotenliste.
-- bilder = { { configID, name, knoten }, ... }
function P.GleicheTalentbilder(bilder, knoten)
    local namen = {}
    for _, b in ipairs(bilder or {}) do
        if P.KnotenGleich(b.knoten, knoten) then namen[#namen + 1] = b.name end
    end
    return namen
end

P.ItemID = ItemID
