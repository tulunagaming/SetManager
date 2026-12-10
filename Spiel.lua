-------------------------------------------------------------------------------
-- SetManager – Spiel: alle Leseaufrufe an Blizzard an einer Stelle, jeder mit pcall (ein geänderter Aufruf darf keinen
-- Lua-Fehler werfen, PLAN Leitsatz „schlank“). Nur lesen und den Mauszeiger leeren; kein Anlegen, kein Wechsel (Teil c).
-- Kernbau Teil (b), CEO-Freigabe 05.12.2026.
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local S = {}
ns.Spiel = S

-- Alle Rückgaben durchreichen, auch nach einem nil (über eine Tabelle mit Lücken gingen sie verloren).
local function Weiter(ok, ...)
    if not ok then return nil end
    return ...
end
local function Sicher(f, ...)
    if type(f) ~= "function" then return nil end
    return Weiter(pcall(f, ...))
end
S.Sicher = Sicher

-- Kampfmerker aus PLAYER_REGEN_DISABLED/ENABLED: Beim Ereignis selbst liefert InCombatLockdown() noch false („Combat lockdown
-- begins after the PLAYER_REGEN_DISABLED event fires“, warcraft.wiki.gg API_InCombatLockdown). Muster wie RealStats.lua Z. 1415–1416.
S.kampfMerker = false
function S.ImKampf()
    return S.kampfMerker or (InCombatLockdown and InCombatLockdown()) or false
end

function S.SchluesselLaeuft()
    return C_ChallengeMode and Sicher(C_ChallengeMode.IsChallengeModeActive) and true or false
end

-- Grund, warum gerade nichts geändert werden darf, oder nil.
function S.Gesperrt()
    if S.ImKampf() then return "kampf" end
    if S.SchluesselLaeuft() then return "schluessel" end
    return nil
end

-- Spec ------------------------------------------------------------------------
function S.Spec()
    local idx = C_SpecializationInfo and Sicher(C_SpecializationInfo.GetSpecialization)
    if not idx then idx = Sicher(GetSpecialization) end
    if not idx then return nil end
    local f = GetSpecializationInfo or (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo)
    local id, name = Sicher(f, idx)
    return id, name
end

function S.Specs()
    local liste = {}
    local n = Sicher(GetNumSpecializations) or 0
    local f = GetSpecializationInfo or (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo)
    for i = 1, n do
        local id, name, _, icon = Sicher(f, i)
        if id then liste[#liste + 1] = { index = i, id = id, name = name, icon = icon } end
    end
    return liste
end

-- Rolle eines Specs: "HEALER", "TANK" oder "DAMAGER"
function S.Rolle(specID)
    if not specID then return nil end
    return Sicher(GetSpecializationRoleByID, specID)
end

function S.SpecName(specID)
    if not specID then return nil end
    local _, name = Sicher(GetSpecializationInfoByID, specID)
    return name
end

-- Ausrüstung ------------------------------------------------------------------
function S.Angelegt()
    local slots = {}
    for _, s in ipairs(ns.Presets.PLAETZE) do
        local link = Sicher(GetInventoryItemLink, "player", s)
        if type(link) == "string" then slots[s] = link end
    end
    return slots
end

-- Alles, was der Spieler bei sich hat: angelegt und Taschen 0–4 (Bank zählt nicht).
function S.Vorhanden()
    local links = {}
    for _, link in pairs(S.Angelegt()) do links[#links + 1] = link end
    if C_Container then
        for bag = 0, 4 do
            local n = Sicher(C_Container.GetContainerNumSlots, bag) or 0
            for slot = 1, n do
                local link = Sicher(C_Container.GetContainerItemLink, bag, slot)
                if type(link) == "string" then links[#links + 1] = link end
            end
        end
    end
    return links
end

function S.Icon(link)
    local id = ns.Presets.ItemID(link)
    if not id then return nil end
    return C_Item and Sicher(C_Item.GetItemIconByID, id)
end

-- Tragegrenzen eines Gegenstands aus dem Tooltip: { { kat = "Verziert", max = 2 }, … }.
-- Zeile „Einzigartig anlegbar: <Kategorie> (<Anzahl>)“ / „Unique-Equipped: <Kategorie> (<Anzahl>)“; verzierte Teile erkennt
-- RealStats bewährt am Wort „Verziert“/„Embellished“ (RealStats Optimizer.lua Z. 113–117), Grenze 2.
local grenzenCache = {}
function S.Grenzen(link)
    if type(link) ~= "string" then return {} end
    if grenzenCache[link] then return grenzenCache[link] end
    local erg, gesehen = {}, {}
    local daten = C_TooltipInfo and S.Sicher(C_TooltipInfo.GetHyperlink, link)
    for _, zeile in ipairs(daten and daten.lines or {}) do
        local t = zeile.leftText
        if type(t) == "string" then
            local kat, max = t:match("^Einzigartig anlegbar: (.+) %((%d+)%)$")
            if not kat then kat, max = t:match("^Unique%-Equipped: (.+) %((%d+)%)$") end
            if kat then
                if kat == "Embellished" then kat = "Verziert" end
                if not gesehen[kat] then gesehen[kat] = true; erg[#erg + 1] = { kat = kat, max = tonumber(max) } end
            elseif (t:find("Verziert", 1, true) or t:find("Embellished", 1, true)) and not gesehen.Verziert then
                gesehen.Verziert = true
                erg[#erg + 1] = { kat = "Verziert", max = 2 }
            end
        end
    end
    if daten then grenzenCache[link] = erg end       -- leerer Tooltip (noch nicht geladen) nicht merken
    return erg
end

function S.PlatzInfo(slotName)
    local f = (C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo) or GetInventorySlotInfo
    local id, tex = Sicher(f, slotName)
    return id, tex
end

-- Mauszeiger (P2: GetCursorInfo, CursorCanGoInSlot, ClearCursor) ------------------
function S.ItemAmZeiger()
    local typ, itemID, link = Sicher(GetCursorInfo)
    if typ == "item" and type(link) == "string" then return link, itemID end
    return nil, nil, typ
end

function S.PasstInPlatz(slot)
    return C_PaperDollInfo and Sicher(C_PaperDollInfo.CursorCanGoInSlot, slot) and true or false
end

function S.ZeigerLeeren()
    Sicher(ClearCursor)
end

-- Talente -----------------------------------------------------------------------
-- Knotenliste "Knoten:Eintrag:Rang" aus den GEKAUFTEN Rängen (ranksPurchased). Belegt in P1: aktive Konfiguration und
-- gespeicherte Talentbilder stimmen so überein. Mit activeRank trug die aktive Konfiguration zusätzliche geschenkte Knoten,
-- die gespeicherten nicht – nichts passte mehr (Befund im Spiel 05.12.2026, SetManager 0.3.0). Für den Abgleich mit dem Kampflog
-- (COMBATANT_INFO hat 6 Zusatzknoten, P3) rechnet die App mit „gespeicherte Liste plus feste Zusatzknoten“.
function S.Knoten(configID, treeIDs)
    local knoten = {}
    if not (configID and C_Traits) then return knoten end
    if not treeIDs then
        local info = Sicher(C_Traits.GetConfigInfo, configID)
        treeIDs = info and info.treeIDs or {}
    end
    for _, treeID in ipairs(treeIDs) do
        local nodes = Sicher(C_Traits.GetTreeNodes, treeID)
        if type(nodes) == "table" then
            for _, nodeID in ipairs(nodes) do
                local ni = Sicher(C_Traits.GetNodeInfo, configID, nodeID)
                local rang = ni and ni.ranksPurchased or 0
                if ni and rang > 0 and ni.activeEntry then
                    knoten[#knoten + 1] = string.format("%d:%d:%d", nodeID, ni.activeEntry.entryID, ni.activeEntry.rank or rang)
                end
            end
        end
    end
    table.sort(knoten)
    return knoten
end

-- Knotenlisten der gespeicherten Talentbilder merken: Jeder Durchlauf fragt alle Knoten aller Bilder ab (bei 20 Bildern
-- tausende GetNodeInfo-Aufrufe), und Fensteraktualisierung, Anlegen und jedes PLAYER_EQUIPMENT_CHANGED taten das erneut –
-- das Haken beim Anlegen (Autor 09.12.2026, Messung dev\anlegen_last_pruefen.py). Geleert bei jeder Talent-/Spec-Änderung
-- (SetManager.lua) und beim Öffnen des Fensters; Name und Reihenfolge werden weiter jedes Mal frisch gelesen.
local knotenCache = {}
function S.TalentCacheLeeren() knotenCache = {} end

function S.Talentbilder(specID)
    local liste = {}
    if not (specID and C_ClassTalents) then return liste end
    local ids = Sicher(C_ClassTalents.GetConfigIDsBySpecID, specID)
    if type(ids) ~= "table" then return liste end
    local aktiv = Sicher(C_ClassTalents.GetActiveConfigID)
    for i, configID in ipairs(ids) do
        local info = Sicher(C_Traits.GetConfigInfo, configID)
        if info then
            local knoten = knotenCache[configID]
            if not knoten then
                knoten = S.Knoten(configID, info.treeIDs)
                -- die aktive Konfiguration nie merken (sie ändert sich beim Wechsel, Warte() prüft sie frisch)
                if configID ~= aktiv and #knoten > 0 then knotenCache[configID] = knoten end
            end
            -- index = Stelle in Blizzards Liste (für SwitchToLoadoutByIndex), auch wenn ein Eintrag davor nicht lesbar war
            liste[#liste + 1] = { configID = configID, name = info.name, index = i, knoten = knoten }
        end
    end
    return liste
end

function S.AktiveKnoten()
    local id = C_ClassTalents and Sicher(C_ClassTalents.GetActiveConfigID)
    return S.Knoten(id)
end

-- Was gerade angelegt ist: Ausrüstung, Spec, aktive Knoten und das passende gespeicherte Talentbild (alle gleichen Namen).
function S.Ist()
    local spec = S.Spec()
    local knoten = S.AktiveKnoten()
    local bilder = S.Talentbilder(spec)
    local talent
    for _, b in ipairs(bilder) do
        if ns.Presets.KnotenGleich(b.knoten, knoten) then
            talent = talent or { configID = b.configID, name = b.name, knoten = b.knoten }
        end
    end
    return { slots = S.Angelegt(), spec = spec, knoten = knoten, talent = talent,
             talentNamen = ns.Presets.GleicheTalentbilder(bilder, knoten) }
end
