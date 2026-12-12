-------------------------------------------------------------------------------
-- SetManager – Instanzen: Liste der Schlüssel-Dungeons für das Auswahlmenü (G2 „menue“) und Kürzel.
-- Schlüssel der Zuordnung ist die Schlüsselkarte (ChallengeMode-Map-ID, z. B. 587 Mördergasse).
-- Kürzel übernommen aus KeyBar (D:\Projekte\KeyBar\repo\KeyBar.lua Z. 91–108, bewährt), ohne Abhängigkeit zu KeyBar (G11).
-- Paare Schlüsselkarte -> Instanz-ID aus des Autors Log vom 04.12.2026 (CHALLENGE_MODE_START), für den Hinweis beim Betreten (Teil d).
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local I = {}
ns.Instanzen = I

local KURZ = {
    [161] = "SR", [239] = "SEAT", [249] = "KR", [250] = "TOS", [399] = "RLP", [402] = "AA", [556] = "POS", [557] = "WS",
    [558] = "MT", [559] = "NPX", [560] = "MC", [584] = "BV", [585] = "VSA", [586] = "DON", [587] = "MR", [588] = "AOF",
}
-- belegt im Log WoWCombatLog-120426_194137.txt (PLAN Abschnitt 5, P6)
local INSTANZ_ZU_KARTE = { [2859] = 584, [2825] = 586, [2923] = 585, [2521] = 399, [2813] = 587 }

local function Kurzform(karte, name)
    if KURZ[karte] then return KURZ[karte] end
    local buchstaben = {}
    for wort in tostring(name or ""):gmatch("[A-Za-z]+") do buchstaben[#buchstaben + 1] = wort:sub(1, 1):upper() end
    if #buchstaben >= 2 then return table.concat(buchstaben, "", 1, math.min(#buchstaben, 4)) end
    return tostring(name or "?"):gsub("[^A-Za-z]", ""):sub(1, 3):upper()
end
I.Kurzform = Kurzform

-- Allgemeines Ziel ohne Dungeon (Entscheidung Nr. 22, Autor 11.12.2026: „bitte auch algemein für m+ einmal anlegen“), gebaut wie
-- R.ALLGEMEIN beim Schlachtzug: ein fester positiver Schlüssel weit über den Schlüsselkarten des Spiels (dreistellig). Positiv,
-- damit er als „Schlüssel“ gilt (Raids.IstBoss: karte < 0). Kein Lauf im Log trägt ihn, deshalb gibt es dafür keine Werte. Er
-- steht bewusst nicht in I.Liste(): DPS-Reiter, Leiste und die Zuordnung nach Kürzel (Presets.InstanzAusNamen) kennen ihn nicht.
I.ALLGEMEIN = {
    { karte = 800001, de = "Allgemein", en = "General" },
}
local function Sprache()
    local l = GetLocale and GetLocale() or "deDE"
    return l == "deDE" and "de" or "en"
end
function I.Allgemein()
    local s, erg = Sprache(), {}
    for _, a in ipairs(I.ALLGEMEIN) do erg[#erg + 1] = { karte = a.karte, name = a[s] } end
    return erg
end
function I.IstAllgemein(karte)
    for _, a in ipairs(I.ALLGEMEIN) do if a.karte == karte then return a[Sprache()] end end
    return nil
end

-- { { karte, name, kurz }, ... } sortiert nach Namen; leer, solange das Spiel die Liste noch nicht liefert.
function I.Liste()
    local liste = {}
    local karten = C_ChallengeMode and ns.Spiel.Sicher(C_ChallengeMode.GetMapTable)
    if type(karten) ~= "table" then return liste end
    for _, karte in ipairs(karten) do
        local name = ns.Spiel.Sicher(C_ChallengeMode.GetMapUIInfo, karte)
        liste[#liste + 1] = { karte = karte, name = name or ("Dungeon " .. karte), kurz = Kurzform(karte, name) }
    end
    table.sort(liste, function(a, b) return a.name < b.name end)
    return liste
end

-- Kürzel einer Schlüsselkarte für Beschriftungen (auch außerhalb der aktuellen Dungeonliste)
function I.Kurz(karte)
    if ns.Raids and ns.Raids.IstBoss(karte) then return ns.Raids.Kurz(karte) or ("#" .. tostring(karte)) end
    local allgemein = I.IstAllgemein(karte)
    if allgemein then return allgemein end
    for _, e in ipairs(I.Liste()) do
        if e.karte == karte then return e.kurz end
    end
    return KURZ[karte] or ("#" .. tostring(karte))
end

function I.Name(karte)
    if ns.Raids and ns.Raids.IstBoss(karte) then return ns.Raids.Name(karte) end   -- Raid-Boss (Raids.lua, Entscheidung Nr. 6/7)
    local allgemein = I.IstAllgemein(karte)
    if allgemein then return allgemein .. " (" .. (Sprache() == "de" and "Schlüssel" or "Key") .. ")" end
    for _, e in ipairs(I.Liste()) do
        if e.karte == karte then return e.kurz .. " · " .. e.name end
    end
    return nil
end

-- Instanz-ID (GetInstanceInfo) -> Schlüsselkarte: bekannte Paare, sonst die sechste Rückgabe von GetMapUIInfo
-- (laut Wiki die Karten-ID; im Spiel noch zu bestätigen).
function I.KarteFuerInstanz(instanzID)
    if INSTANZ_ZU_KARTE[instanzID] then return INSTANZ_ZU_KARTE[instanzID] end
    local karten = C_ChallengeMode and ns.Spiel.Sicher(C_ChallengeMode.GetMapTable)
    for _, karte in ipairs(type(karten) == "table" and karten or {}) do
        local _, _, _, _, _, mapID = ns.Spiel.Sicher(C_ChallengeMode.GetMapUIInfo, karte)
        if mapID == instanzID then return karte end
    end
    return nil
end
