-------------------------------------------------------------------------------
-- SetManager – Leiste beim Betreten einer Instanz (G1 c, Autor 05.12.2026; PLAN Abschnitt 7).
--  * Erkennen: PLAYER_ENTERING_WORLD / ZONE_CHANGED_NEW_AREA -> GetInstanceInfo (Instanz-ID) -> Schlüsselkarte -> gewähltes Preset.
--  * Nie im Kampf (nachgeholt, wenn der Kampf endet), nie im laufenden Schlüssel; beim Schlüsselstart schließt sie sich.
--  * Abweichung nach G5: anderes Item (Paare), anderes Talentbild, anderer Spec. Gesperrtes Preset: genaue Ausführung, und passt das
--    Schloss nicht mehr, kommt NUR die Schloss-Warnung, keine zweite Meldung (Planprüfung Punkt 4, Abnahme 6).
--  * Ein Klick „Anlegen“ (Teil c), „Später“ schließt. Breite 300 px wie im Entwurf.
-- Zeile „Bester Wert hier“ aus Werte.lua (Teil f). Kernbau Teil (d).
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...
local St, P, S = ns.Stil, ns.Presets, ns.Spiel

local Le = {}
ns.Leiste = Le
local leiste
local nachholen = false

local L = ns.L
ns.Englisch({
    ["weicht ab: "] = "differs: ", ["Klick: dieses Preset anlegen"] = "Click: equip this preset",
    ["Bester Wert hier: %s, %s DPS, %s"] = "Best value here: %s, %s DPS, %s",
    ["anderer Spec: %s – Anlegen wechselt den Spec"] = "other spec: %s – Equip switches the spec",
    ["Kein Preset für diese Instanz gewählt"] = "No preset chosen for this dungeon",
    ["Spec gewechselt: %s"] = "Spec changed: %s", ["Set für %s anlegen? "] = "Equip set for %s? ",
    ["1 Platz weicht ab."] = "1 slot differs.", ["%d Plätze weichen ab."] = "%d slots differ.", ["Talentbild weicht ab."] = "Talent loadout differs.",
})
local ART = { talent = "Talentbild", spec = "Spec" }

-- Text der Abweichungen, z. B. „weicht ab: Talentbild, Kopf, Finger 1“
function Le.AbweichungText(abw)
    local teile, gesehen = {}, {}
    for _, a in ipairs(abw) do
        local t = a.art == "platz" and (L(ns.Anlegen.PLATZ[a.slot]) or tostring(a.slot)) or L(ART[a.art])
        if t and not gesehen[t] then teile[#teile + 1] = t; gesehen[t] = true end
    end
    return L"weicht ab: " .. table.concat(teile, ", ")
end

local function Baue()
    leiste = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")     -- ohne globalen Namen (fremde Prüfung Punkt 13)
    leiste:SetSize(300, 106)
    local pos = ns.DB().leistePos
    if pos then leiste:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3]) else leiste:SetPoint("TOP", UIParent, "TOP", 430, -300) end
    leiste:SetClampedToScreen(true)
    leiste:SetMovable(true)
    leiste:EnableMouse(true)
    leiste:RegisterForDrag("LeftButton")
    leiste:SetScript("OnDragStart", leiste.StartMoving)
    leiste:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local punkt, _, _, x, y = self:GetPoint()
        ns.DB().leistePos = { punkt or "TOP", x or 0, y or 0 }
    end)
    leiste:SetFrameStrata("MEDIUM")
    St.Rahmen(leiste, 0.75)
    if leiste.SetScale then leiste:SetScale(ns.DB().scale or 1) end
    leiste.titel = St.Text(leiste, "GameFontNormal", "")
    leiste.titel:SetPoint("TOPLEFT", 10, -8)
    leiste.lock = leiste:CreateTexture(nil, "ARTWORK")
    leiste.lock:SetPoint("TOPLEFT", leiste.titel, "BOTTOMLEFT", 0, -4)
    leiste.name = St.Text(leiste, "GameFontHighlightSmall", "")
    leiste.name:SetPoint("TOPLEFT", leiste.lock, "TOPRIGHT", 6, 0)
    leiste.info = St.Text(leiste, "GameFontDisableSmall", "")
    leiste.info:SetPoint("TOPLEFT", leiste.name, "BOTTOMLEFT", 0, -2)
    leiste.info:SetWidth(240); leiste.info:SetJustifyH("LEFT")
    if leiste.info.SetMaxLines then leiste.info:SetMaxLines(2) end      -- nie über den Rand (fremde Prüfung Punkt 19)
    leiste.besser = St.Text(leiste, "GameFontDisableSmall", "")
    leiste.besser:SetPoint("TOPLEFT", leiste.info, "BOTTOMLEFT", 0, -2)
    leiste.besser:SetWidth(270); leiste.besser:SetJustifyH("LEFT")
    -- „Bester Wert hier“ anklickbar (eigener Knopf, PLAN 7): legt diese Kombination an, wenn sie ein Preset ist; Tooltip mit vollem Wert
    leiste.besserKnopf = St.Schuetze(CreateFrame("Button", nil, leiste))
    leiste.besserKnopf:SetAllPoints(leiste.besser)
    leiste.besserKnopf:SetScript("OnEnter", function(self)
        if not self.voll then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.voll)
        if self.preset then GameTooltip:AddLine(L"Klick: dieses Preset anlegen", 1, 1, 1) end
        GameTooltip:Show()
    end)
    leiste.besserKnopf:SetScript("OnLeave", function() GameTooltip:Hide() end)
    leiste.anlegen = St.Knopf(leiste, L"Anlegen", 136)
    leiste.anlegen:SetPoint("BOTTOMLEFT", 10, 8)
    leiste.spaeter = St.Knopf(leiste, L"Später", 136)
    leiste.spaeter:SetPoint("BOTTOMRIGHT", -10, 8)
    leiste.spaeter:SetScript("OnClick", function() leiste:Hide() end)
    leiste:Hide()
end

function Le.Frame() return leiste end

function Le.Verbergen()
    if leiste then leiste:Hide() end
end

-- Anlegen aus der Leiste; nach einem Spec-Wechsel bleibt die Leiste offen und prüft neu (fremde Prüfung Punkt 9)
local function LegeAn(p)
    if S.Gesperrt() then return end
    leiste.anlegen:SetEnabled(false)
    ns.Anlegen.Start(p, function(e)
        leiste.info:SetText(e.meldung or "")
        if e.laeuft then return end
        if e.specGewechselt then Le.Pruefen(); return end
        if e.ok then leiste:Hide() else leiste.anlegen:SetEnabled(not S.Gesperrt()) end
    end)
end

local function BesserZeile(karte)
    -- „Bester Wert hier“ (PLAN 7), nur mit Haken „Schadenswerte“ (Abnahme 8) und nicht beim Heiler (DPS, fremde Prüfung Punkt 21)
    local b = ns.WerteAn() and S.Rolle(S.Spec()) ~= "HEALER" and ns.Werte.BesserHier(karte, S.Spec())
    leiste.besser:SetText(b and string.format(L"Bester Wert hier: %s, %s DPS, %s", ns.Werte.Name(b.zeile), St.KurzZahl(b.zeile.dps),
        b.zeile.laeufe == 1 and L"1 Lauf" or (b.zeile.laeufe .. L" Läufe")) or "")
    leiste.besserKnopf.voll = b and (St.VollZahl(b.zeile.dps) .. " DPS") or nil
    local bp = b and b.zeile.preset and not b.zeile.veraendert and P.Finde(b.zeile.preset)
    leiste.besserKnopf.preset = bp or nil
    leiste.besserKnopf:SetScript("OnClick", function() if bp then LegeAn(bp) end end)
    return b
end

-- Prüfen und ggf. zeigen. Rückgabe: "leiste", "besser", "schloss", "passt", "kein_preset", "keine_instanz", "kampf", "schluessel"
function Le.Pruefen()
    -- Spec-Modus (Variante A): keine Leiste beim Betreten, sie kommt nach dem Spec-Wechsel (Le.SpecGewechselt)
    if ns.PresetsTab.SpecModus() then return "spec_modus" end
    if S.SchluesselLaeuft() then Le.Verbergen(); return "schluessel" end
    if S.ImKampf() then nachholen = true; return "kampf" end
    nachholen = false
    local name, typ, _, _, _, _, _, instanzID = S.Sicher(GetInstanceInfo)
    if typ ~= "party" or not instanzID then Le.Verbergen(); return "keine_instanz" end
    local karte = ns.Instanzen.KarteFuerInstanz(instanzID)
    local p = karte and P.FuerInstanz(karte, S.Spec())
    if not p and karte then
        -- kein Preset für den aktiven Spec: das gewählte Preset eines anderen Specs anbieten (entschieden, CEO 05.12.2026, Punkt 9);
        -- bei mehreren das gesperrte, sonst das mit dem besten Wert
        local kandidaten = P.AndereSpecs(karte, S.Spec())
        local bester, besterWert
        for _, k in ipairs(kandidaten) do
            local w = ns.Werte.WertDesPresets(karte, k.id)
            local wert = (k.locked and 1e12 or 0) + (w and w.dps or 0)
            if not bester or wert > besterWert then bester, besterWert = k, wert end
        end
        if bester then
            if not leiste then Baue() end
            leiste.titel:SetText(ns.Instanzen.Name(karte) or name or "")
            leiste.lock:Show()
            St.Schloss(leiste.lock, bester.locked)
            leiste.name:SetText(bester.name)
            leiste.info:SetText(string.format(L"anderer Spec: %s – Anlegen wechselt den Spec", S.SpecName(bester.spec) or "?"))
            BesserZeile(karte)
            leiste.anlegen:SetEnabled(not S.Gesperrt())
            leiste.anlegen:SetScript("OnClick", function() LegeAn(bester) end)
            leiste:Show()
            return "anderer_spec"
        end
    end
    if not p then
        -- kein Preset gewählt: die beste Kombination anbieten, sobald es Läufe gibt (PLAN 7)
        if not karte then Le.Verbergen(); return "kein_preset" end
        if not leiste then Baue() end
        local b = BesserZeile(karte)
        if not b then Le.Verbergen(); return "kein_preset" end
        leiste.titel:SetText(ns.Instanzen.Name(karte) or name or "")
        leiste.lock:Hide()
        leiste.name:SetText(L"Kein Preset für diese Instanz gewählt")
        leiste.info:SetText("")
        local bp = leiste.besserKnopf.preset
        leiste.anlegen:SetEnabled(bp ~= nil and not S.Gesperrt())
        leiste.anlegen:SetScript("OnClick", function() if bp then LegeAn(bp) end end)
        leiste:Show()
        return "besser"
    end
    if p.locked then
        local knoten = ns.PresetsTab.KnotenDesTalentbilds(p)
        if #P.SchlossPruefen(p, S.Vorhanden(), knoten) > 0 then
            Le.Verbergen()
            if ns.PresetsTab and ns.PresetsTab.PruefeSchloss then ns.PresetsTab.PruefeSchloss(p) end
            return "schloss"
        end
    end
    local ist = S.Ist()
    local abw = P.Abweichung(p, { slots = ist.slots, spec = ist.spec, knoten = ist.knoten }, p.locked)
    if #abw == 0 then Le.Verbergen(); return "passt" end
    if not leiste then Baue() end
    leiste.titel:SetText((karte and ns.Instanzen.Name(karte)) or name or "")
    leiste.lock:Show()
    St.Schloss(leiste.lock, p.locked)
    leiste.name:SetText(p.name)
    leiste.info:SetText(Le.AbweichungText(abw))
    BesserZeile(karte)
    leiste.anlegen:SetEnabled(not S.Gesperrt())
    leiste.anlegen:SetScript("OnClick", function() LegeAn(p) end)
    leiste:Show()
    return "leiste"
end

-- Spec-Modus (Entscheidung Nr. 4, Variante A): nach einem Spec-Wechsel „Spec gewechselt: Schutz – Set für Schutz anlegen?“
-- mit „Anlegen“/„Später“. Nur wenn sich der Spec wirklich geändert hat, das Set etwas enthält und abweicht; nie im Kampf oder Schlüssel.
local letzterSpec
function Le.SpecMerken() letzterSpec = S.Spec() end
function Le.SpecGewechselt()
    local spec = S.Spec()
    if not spec or spec == letzterSpec then return "gleich" end
    local vorher = letzterSpec
    letzterSpec = spec
    if vorher == nil then return "erst" end           -- erster bekannter Spec nach dem Login: nur merken
    if not ns.PresetsTab.SpecModus() then return "aus" end
    if S.Gesperrt() then return "sperre" end
    local p = P.SpecSet(UnitGUID and UnitGUID("player"), spec)
    if not p or (next(p.slots) == nil and not p.talent) then Le.Verbergen(); return "kein_set" end
    if p.locked then
        local knoten = ns.PresetsTab.KnotenDesTalentbilds(p)
        if #P.SchlossPruefen(p, S.Vorhanden(), knoten) > 0 then
            Le.Verbergen()
            ns.PresetsTab.PruefeSchloss(p)
            return "schloss"
        end
    end
    local ist = S.Ist()
    local abw = P.Abweichung(p, { slots = ist.slots, spec = ist.spec, knoten = ist.knoten }, p.locked)
    if #abw == 0 then Le.Verbergen(); return "passt" end
    local plaetze, talent = 0, false
    for _, a in ipairs(abw) do
        if a.art == "platz" then plaetze = plaetze + 1 elseif a.art == "talent" then talent = true end
    end
    if not leiste then Baue() end
    local name = S.SpecName(spec) or ""
    leiste.titel:SetText(string.format(L"Spec gewechselt: %s", name))
    leiste.lock:Show()
    St.Schloss(leiste.lock, p.locked)
    leiste.name:SetText(p.name)
    leiste.info:SetText(string.format(L"Set für %s anlegen? ", name) .. (plaetze == 1 and L"1 Platz weicht ab." or
        (plaetze > 1 and string.format(L"%d Plätze weichen ab.", plaetze) or (talent and L"Talentbild weicht ab." or ""))))
    leiste.besser:SetText("")
    leiste.besserKnopf.voll, leiste.besserKnopf.preset = nil, nil
    leiste.anlegen:SetEnabled(true)
    leiste.anlegen:SetScript("OnClick", function() LegeAn(p) end)
    leiste:Show()
    return "leiste"
end

-- Knopfsperre im Kampf und im Schlüssel (Sperre in Knopf und Funktion, fremde Prüfung Punkt 4)
function Le.Sperre()
    if leiste and leiste:IsShown() then leiste.anlegen:SetEnabled(not S.Gesperrt()) end
end

function Le.Ereignis(event)
    if event == "CHALLENGE_MODE_START" then Le.Verbergen(); return end
    if event == "PLAYER_REGEN_ENABLED" then
        if nachholen then Le.Pruefen() end
        return
    end
    Le.Pruefen()
end
