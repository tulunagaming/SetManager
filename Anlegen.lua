-------------------------------------------------------------------------------
-- SetManager – Anlegen: Spec, Talentbild und Ausrüstung eines Presets herstellen (Kernbau Teil c, CEO-Freigabe 05.12.2026).
-- Regeln:
--  * Wechsel nur über Blizzards Helfer C_ClassTalents.SwitchTo… (P1 bestanden, auch bei geschlossenem Talentfenster),
--    jeder Aufruf direkt aus dem Klick. Muss der Spec wechseln, wechselt der erste Klick nur den Spec; Talentbild und
--    Ausrüstung folgen mit dem nächsten Klick (ob SwitchTo… aus einem Zeitgeber erlaubt ist, ist nicht geprüft).
--  * Doppelte Talentbild-Namen: ByIndex statt ByName (ClassTalentsDocumentation.lua Z. 355–360: ByName nimmt den ersten).
--  * Erfolg am Zustand messen, nicht am Ereignis: aktive Knotenliste bzw. Spec, bis 20 s (PLAN Abschnitt 5).
--  * Ausrüstung wie RealStats Optimizer.lua Z. 486–527: nacheinander mit 0,3 s Pause, einmal nachfassen, danach je Platz
--    per GetInventoryItemLink prüfen und Fehlendes mit Platz und Gegenstand melden (Abnahme 1, wow-addons.md Z. 68).
--  * Nie im Kampf, nie im laufenden Schlüssel.
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local A = {}
ns.Anlegen = A
A.PRUEF_SEKUNDEN = 20
A.PAUSE = 0.3

local P, S = ns.Presets, ns.Spiel
local laeuft = false

local function Nach(sek, f)
    if C_Timer and C_Timer.After then C_Timer.After(sek, f) end
end

local function GetTimeSicher() return (GetTime and GetTime()) or 0 end

function A.Laeuft() return laeuft end

-- Index des Specs (Reihenfolge im Spec-Reiter, ab 1) zur SpecID
function A.SpecIndex(specID)
    local n = (GetNumSpecializations and S.Sicher(GetNumSpecializations)) or 0
    for i = 1, n do
        local f = GetSpecializationInfo or (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo)
        local id = S.Sicher(f, i)
        if id == specID then return i end
    end
    return nil
end

-- Was ist zu tun? Rein rechnend (testbar). bilder = Talentbilder des aktuellen Specs, vorhanden = Links in den Taschen.
-- Ergebnis: { spec = SpecID oder nil, talent = { name, index, perIndex } oder nil, talentFehlt = bool,
--             gleichAngewendet = bool, schritte = { { slot, link, ausfuehrungAnders } }, fehlt = { { slot, link } } }
function A.Plan(p, ist, bilder, tasche)
    local plan = { schritte = {}, fehlt = {} }
    if p.spec and ist.spec and p.spec ~= ist.spec then
        plan.spec = p.spec
        return plan                                   -- erst den Spec, der Rest beim nächsten Klick
    end
    if p.talent and p.talent.knoten and #p.talent.knoten > 0 then
        if P.KnotenGleich(p.talent.knoten, ist.knoten) then
            plan.gleichAngewendet = true
        else
            local index, namenGleich
            for i, b in ipairs(bilder or {}) do
                if b.configID == p.talent.configID then index = i end
            end
            if not index then
                -- Talentbild gelöscht? Ein anderes mit denselben Talenten genügt (Abnahme 17).
                for i, b in ipairs(bilder or {}) do
                    if P.KnotenGleich(b.knoten, p.talent.knoten) then index = i; break end
                end
            end
            if index then
                -- Blizzard vergleicht Namen ohne Groß-/Kleinschreibung (Blizzard_ClassTalentsFrame.lua Z. 1926, strcmputf8i)
                namenGleich = 0
                local klein = string.lower(tostring(bilder[index].name))
                for _, b in ipairs(bilder) do if string.lower(tostring(b.name)) == klein then namenGleich = namenGleich + 1 end end
                plan.talent = { name = bilder[index].name, index = bilder[index].index or index, perIndex = namenGleich > 1,
                                knoten = bilder[index].knoten }
            else
                plan.talentFehlt = true
            end
        end
    end
    -- Ausrüstung: abweichende Plätze (Paare beachtet; Ausführung nur bei gesperrtem Preset)
    local abw = P.Abweichung(p, { slots = ist.slots, spec = ist.spec, knoten = ist.knoten }, p.locked)
    -- Kandidaten einmal: Taschen und angelegt (z. B. Ring auf dem anderen Ringplatz); jedes Stück nur einmal vergeben
    local kandidaten, benutzt = {}, {}
    for _, l in ipairs(tasche or {}) do kandidaten[#kandidaten + 1] = l end
    for _, s in ipairs(P.PLAETZE) do
        if ist.slots and ist.slots[s] then kandidaten[#kandidaten + 1] = ist.slots[s] end
    end
    for _, a in ipairs(abw) do
        if a.art == "platz" then
            local soll = P.Ausfuehrung(a.soll)
            local treffer, anders
            -- erst genau dieselbe Ausführung, dann gleiche Item-ID
            for runde = 1, 2 do
                for i, l in ipairs(kandidaten) do
                    if not treffer and not benutzt[i] then
                        local k = P.Ausfuehrung(l)
                        if k and soll and ((runde == 1 and k.schluessel == soll.schluessel) or (runde == 2 and k.id == soll.id)) then
                            treffer, anders = l, runde == 2
                            benutzt[i] = true
                        end
                    end
                end
            end
            if treffer then
                plan.schritte[#plan.schritte + 1] = { slot = a.slot, link = treffer, ausfuehrungAnders = anders }
            else
                plan.fehlt[#plan.fehlt + 1] = { slot = a.slot, link = a.soll }
            end
        end
    end
    return plan
end

-- Reihenfolge nach Tragegrenzen (Befund im Spiel 05.12.2026: „Ihr könnt in der Kategorie 'Verziert' nur 2 Gegenstände ausrüsten.“):
-- erst die Plätze, die eine begrenzte Kategorie frei machen, dann die neuen begrenzten Teile. Simuliert wird mit der aktuellen Ausrüstung.
-- schritte = { { slot, link } }, angelegt = { [slot] = link }, grenzen(link) -> { { kat, max } }.
-- Ergebnis: geordnete Schritte; Schritte, die auch am Ende die Grenze sprengen würden, tragen grenze = { kat, max }.
function A.Ordne(schritte, angelegt, grenzen)
    local stand = {}
    for slot, link in pairs(angelegt or {}) do stand[slot] = link end
    local function Zaehle()
        local n, max = {}, {}
        for _, link in pairs(stand) do
            for _, g in ipairs(grenzen(link)) do n[g.kat] = (n[g.kat] or 0) + 1; max[g.kat] = g.max end
        end
        return n, max
    end
    local function Moeglich(s)
        local n = Zaehle()
        local alt = stand[s.slot]
        for _, g in ipairs(alt and grenzen(alt) or {}) do n[g.kat] = (n[g.kat] or 0) - 1 end
        -- Tausch innerhalb der Ausrüstung: das Teil verlässt seinen alten Platz, das alte Teil kommt dorthin (Zahl bleibt)
        for slot, link in pairs(stand) do
            if link == s.link and slot ~= s.slot then
                for _, g in ipairs(grenzen(link)) do n[g.kat] = (n[g.kat] or 0) - 1 end
                for _, g in ipairs(alt and grenzen(alt) or {}) do n[g.kat] = (n[g.kat] or 0) + 1 end
                break
            end
        end
        for _, g in ipairs(grenzen(s.link)) do
            if (n[g.kat] or 0) + 1 > g.max then return false, g end
        end
        return true
    end
    local offen, erg = {}, {}
    for _, s in ipairs(schritte) do offen[#offen + 1] = s end
    while #offen > 0 do
        local gewaehlt
        -- zuerst Schritte, die keine begrenzte Kategorie hinzufügen (sie machen höchstens Platz), dann die übrigen möglichen
        for runde = 1, 2 do
            for i, s in ipairs(offen) do
                if not gewaehlt then
                    local ok = Moeglich(s)
                    if ok and (runde == 2 or #grenzen(s.link) == 0) then gewaehlt = i end
                end
            end
        end
        if not gewaehlt then
            -- nichts mehr möglich: Rest unverändert anhängen und den Grund vermerken
            for _, s in ipairs(offen) do
                local _, g = Moeglich(s)
                s.grenze = g
                erg[#erg + 1] = s
            end
            break
        end
        local s = table.remove(offen, gewaehlt)
        -- liegt das Teil schon auf einem anderen Platz, tauscht WoW die beiden Plätze
        for slot, link in pairs(stand) do
            if link == s.link and slot ~= s.slot then stand[slot] = stand[s.slot]; break end
        end
        stand[s.slot] = s.link
        erg[#erg + 1] = s
    end
    return erg
end

-- Ausrüstung nacheinander anlegen, einmal nachfassen (RealStats). fertig(fehlgeschlagen)
local function LegeAn(schritte, fertig, genau)
    local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    local index, nachgefasst, liste = 0, false, schritte
    -- gesperrtes Preset: genaue Ausführung prüfen, außer der Schritt legt bewusst eine andere Ausführung an (fremde Prüfung Punkt 15)
    local function Sitzt(s)
        local ist = S.Sicher(GetInventoryItemLink, "player", s.slot)
        if genau and not s.ausfuehrungAnders then
            local a, b = P.Ausfuehrung(ist), P.Ausfuehrung(s.link)
            return a and b and a.schluessel == b.schluessel
        end
        return P.ItemID(ist) == P.ItemID(s.link)
    end
    local function Pruefe()
        local fehl = {}
        for _, s in ipairs(schritte) do
            if not Sitzt(s) then fehl[#fehl + 1] = s end
        end
        return fehl
    end
    local function Schritt()
        if S.ImKampf() then fertig(Pruefe(), "kampf"); return end
        index = index + 1
        local s = liste[index]
        if not s then
            local fehl = Pruefe()
            if #fehl > 0 and not nachgefasst then
                nachgefasst, liste, index = true, fehl, 0
                Nach(0.6, Schritt)
                return
            end
            fertig(fehl)
            return
        end
        S.Sicher(equip, s.link, s.slot)
        Nach(A.PAUSE, Schritt)
    end
    Schritt()
end

local L = ns.L
ns.Englisch({
    ["Erst ein Preset wählen."] = "Pick a preset first.",
    ["Anlegen läuft noch."] = "Equipping is still running.",
    ["Der Spec des Presets gehört nicht zu dieser Klasse."] = "The preset's spec does not belong to this class.",
    ["Spec-Wechsel ließ sich nicht starten."] = "Could not start the spec change.",
    ["Spec wird gewechselt, bitte warten."] = "Changing spec, please wait.",
    ["Spec gewechselt. Für Talentbild und Ausrüstung noch einmal „Anlegen“ klicken."] =
        "Spec changed. Click \"Equip\" once more for talent loadout and gear.",
    ["Spec nicht gewechselt (%s s ohne Änderung)."] = "Spec not changed (%s s without change).",
    ["Talentbild „%s“ gibt es nicht mehr."] = "Talent loadout \"%s\" no longer exists.",
    ["Talentbild-Wechsel ließ sich nicht starten."] = "Could not start the talent loadout change.",
    ["%s: %s nicht angelegt – Grenze %d Teile der Kategorie „%s“"] = "%s: %s not equipped – limit of %d items in category \"%s\"",
    ["Verziert"] = "Embellished",
    ["%s: %s fehlt"] = "%s: %s missing",
    [": andere Ausführung angelegt (z. B. aufgewertet)"] = ": other version equipped (e.g. upgraded)",
    ["Angelegt."] = "Equipped.",
    ["Angelegt. Talentbild bereits angewendet."] = "Equipped. Talent loadout already active.",
    ["Talentbild bereits angewendet.\n"] = "Talent loadout already active.\n",
    ["Talentbild nicht angewendet (%s s ohne Änderung)."] = "Talent loadout not applied (%s s without change).",
    ["Im Kampf abgebrochen."] = "Stopped in combat.",
})
local PLATZ = { [1] = "Kopf", [2] = "Hals", [3] = "Schultern", [15] = "Rücken", [5] = "Brust", [9] = "Handgelenke",
    [16] = "Waffenhand", [17] = "Nebenhand", [10] = "Hände", [6] = "Taille", [7] = "Beine", [8] = "Füße",
    [11] = "Finger 1", [12] = "Finger 2", [13] = "Schmuck 1", [14] = "Schmuck 2" }
A.PLATZ = PLATZ

-- Am Zustand nachsehen, bis bedingung() wahr ist oder die Frist abläuft. fertig(ok, sekunden)
local function Warte(bedingung, fertig)
    local start = GetTimeSicher()
    local function Sieh()
        if bedingung() then fertig(true, GetTimeSicher() - start); return end
        if GetTimeSicher() - start >= A.PRUEF_SEKUNDEN then fertig(false, GetTimeSicher() - start); return end
        Nach(0.5, Sieh)
    end
    Sieh()
end

-- Start aus dem Klick auf „Anlegen“. fertig({ ok, meldung, fehlt })
function A.Start(p, fertig)
    fertig = fertig or function() end
    if not p then fertig({ ok = false, meldung = L"Erst ein Preset wählen." }); return end
    local grund = S.Gesperrt()
    if grund == "kampf" then fertig({ ok = false, meldung = L"Im Kampf gesperrt." }); return end
    if grund == "schluessel" then fertig({ ok = false, meldung = L"Im laufenden Schlüssel gesperrt." }); return end
    if laeuft then fertig({ ok = false, meldung = L"Anlegen läuft noch." }); return end

    local ist = S.Ist()
    local tasche = {}
    local angelegt = {}
    for _, l in pairs(ist.slots) do angelegt[l] = (angelegt[l] or 0) + 1 end
    for _, l in ipairs(S.Vorhanden()) do
        if angelegt[l] and angelegt[l] > 0 then angelegt[l] = angelegt[l] - 1 else tasche[#tasche + 1] = l end
    end
    local plan = A.Plan(p, ist, S.Talentbilder(ist.spec), tasche)

    -- 1. Spec (nur dieser Schritt beim ersten Klick)
    if plan.spec then
        local idx = A.SpecIndex(plan.spec)
        if not idx then fertig({ ok = false, meldung = L"Der Spec des Presets gehört nicht zu dieser Klasse." }); return end
        laeuft = true
        local ok = pcall(C_ClassTalents.SwitchToSpecializationByIndex, idx)
        if not ok then laeuft = false; fertig({ ok = false, meldung = L"Spec-Wechsel ließ sich nicht starten." }); return end
        fertig({ ok = true, laeuft = true, meldung = L"Spec wird gewechselt, bitte warten." })
        Warte(function() return S.Spec() == plan.spec end, function(gelungen)
            laeuft = false
            if gelungen then
                fertig({ ok = true, specGewechselt = true, meldung = L"Spec gewechselt. Für Talentbild und Ausrüstung noch einmal „Anlegen“ klicken." })
            else
                fertig({ ok = false, meldung = string.format(L"Spec nicht gewechselt (%s s ohne Änderung).", A.PRUEF_SEKUNDEN) })
            end
        end)
        return
    end

    -- 2. Talentbild (direkt aus dem Klick) und 3. Ausrüstung
    laeuft = true
    local meldungen = {}
    if plan.talentFehlt then meldungen[#meldungen + 1] = string.format(L"Talentbild „%s“ gibt es nicht mehr.", tostring(p.talent.name)) end
    local talentOffen = false
    if plan.talent then
        local ok
        if plan.talent.perIndex then
            ok = pcall(C_ClassTalents.SwitchToLoadoutByIndex, plan.talent.index)
        else
            ok = pcall(C_ClassTalents.SwitchToLoadoutByName, plan.talent.name)
        end
        if ok then talentOffen = true else meldungen[#meldungen + 1] = L"Talentbild-Wechsel ließ sich nicht starten." end
    end
    local zielKnoten = plan.talent and plan.talent.knoten
    local ausruestungFertig, talentFertig = false, not talentOffen
    local fehlGeraet = {}

    local function Abschluss()
        if not (ausruestungFertig and talentFertig) then return end
        laeuft = false
        local fehlt = {}
        for _, f in ipairs(plan.fehlt) do fehlt[#fehlt + 1] = f end
        for _, f in ipairs(fehlGeraet) do fehlt[#fehlt + 1] = { slot = f.slot, link = f.link, grenze = f.grenze, ausGeraet = true } end
        for _, f in ipairs(fehlt) do
            -- Grund nur nennen, wenn die Grenze wirklich greift: laut Ordnung, oder die Kategorie ist am Ende voll (fremde Prüfung Punkt 16)
            local g = f.grenze
            if not g and f.ausGeraet then
                for _, kg in ipairs(S.Grenzen(f.link)) do
                    local n = 0
                    for _, slot in ipairs(P.PLAETZE) do
                        local l = S.Sicher(GetInventoryItemLink, "player", slot)
                        for _, x in ipairs(l and S.Grenzen(l) or {}) do if x.kat == kg.kat then n = n + 1 end end
                    end
                    if n >= kg.max then g = kg end
                end
            end
            if g then
                meldungen[#meldungen + 1] = string.format(L"%s: %s nicht angelegt – Grenze %d Teile der Kategorie „%s“",
                    L(PLATZ[f.slot]) or f.slot, tostring(f.link), g.max, L(g.kat))
            else
                meldungen[#meldungen + 1] = string.format(L"%s: %s fehlt", L(PLATZ[f.slot]) or f.slot, tostring(f.link))
            end
        end
        for _, s in ipairs(plan.schritte) do
            if s.ausfuehrungAnders then
                meldungen[#meldungen + 1] = (L(PLATZ[s.slot]) or s.slot) .. L": andere Ausführung angelegt (z. B. aufgewertet)"
            end
        end
        local ok = #fehlt == 0 and not plan.talentFehlt and #meldungen == 0
        local text = ok and L"Angelegt." or table.concat(meldungen, " · ")     -- einzeilig, Feld hat begrenzte Zeilen (Punkt 19)
        -- Abnahme 17: gleiches Talentbild schon aktiv -> kein SwitchTo, kein Warten, ausdrücklich gemeldet
        if plan.gleichAngewendet then
            text = ok and L"Angelegt. Talentbild bereits angewendet." or (L"Talentbild bereits angewendet.\n" .. text)
        end
        fertig({ ok = ok, meldung = text, fehlt = fehlt })
    end

    if talentOffen then
        Warte(function() return P.KnotenGleich(S.AktiveKnoten(), zielKnoten) end, function(gelungen, sek)
            talentFertig = true
            if not gelungen then meldungen[#meldungen + 1] = string.format(L"Talentbild nicht angewendet (%s s ohne Änderung).", A.PRUEF_SEKUNDEN) end
            Abschluss()
        end)
    end
    if #plan.schritte > 0 then
        plan.schritte = A.Ordne(plan.schritte, ist.slots, S.Grenzen)
        LegeAn(plan.schritte, function(fehl, abbruch)
            fehlGeraet = fehl
            if abbruch == "kampf" then meldungen[#meldungen + 1] = L"Im Kampf abgebrochen." end
            ausruestungFertig = true
            Abschluss()
        end, p.locked)
    else
        ausruestungFertig = true
        Abschluss()
    end
end
