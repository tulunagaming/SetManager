-------------------------------------------------------------------------------
-- SetManager – Raids: Schlachtzüge und Bosse der aktuellen Saison (Entscheidung Nr. 3, 6, 7, 8; Autor 09.12.2026:
-- „die Bosse einzupflegen aus dem aktuellen Content. Also die Raid-Bosse.“ · „Ja, natürlich dann auch die Raid-Bosse, ne?“ ·
-- „Und denk bitte dran, dass es mehr als den giftigen Abgrund gibt …“).
--
-- Quelle zur Laufzeit ist der Abenteuerführer des Spiels (EJ_…), wie die Dungeonliste aus C_ChallengeMode.GetMapTable kommt:
-- Er liefert je Boss die dungeonEncounterID, die das Kampflog bei ENCOUNTER_START schreibt, und die Namen in der Spielsprache.
-- Fehlt ein Raid der Saison im Abenteuerführer (oder ist der Abenteuerführer nicht lesbar), steht der belegte Rückfall unten.
--
-- Belegter Stand 09.12.2026, Midnight Saison 2 (drei Schlachtzüge laut Autor):
--   1. „The Venomous Abyss“ / „Der Giftige Abgrund“, 8 Bosse, Patch 12.1 (Blizzard news/24294062, Bossreihenfolge dort; deutsche Namen
--      wowhead.com/de/zone=16915; Reihenfolge passt zu des Autors Talentbildern „4. Boss Raid Entdecker“, „5. Boss Raid Sszorak“, „8. Boss Raid Ulatek“).
--   2. „The Unbinding of Kith'ix“, ein Boss (Kith'ix), Patch 12.1.5 – Wowhead-Raidguide
--      wowhead.com/guide/midnight/raids/the-unbinding-of-kithix-boss-strategy-abilities-rewards; deutscher Name „Befreiung von Kith'ix“
--      nur aus wow.gg/guides/the-unbinding-of-kithix (nicht amtlich; im Spiel gilt der Name aus dem Abenteuerführer).
--   3. „The Tidebound Grotto“, ein Boss (Nymrissa Wavecaller), „Lair“ aus Patch 12.1, Eingang unter Wasser – Wowhead-Guide
--      wowhead.com/guide/midnight/nymrissa-wavecaller-tidebound-grotto-lair-boss-strategy-rewards; deutscher Name nicht belegt.
--   Boss-IDs (dungeonEncounterID) belegt aus des Autors Kampflogs (ENCOUNTER_START, Raid-Instanz 3004): 3429 „Der Gewundene Altar“,
--   3492 „Ula'tek“. Die übrigen IDs kommen nur aus dem Abenteuerführer.
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local R = {}
ns.Raids = R

R.SAISON = {
    { name = { de = "Der Giftige Abgrund", en = "The Venomous Abyss" },
      bosse = {
        { de = "Nek'zali die Seelenwinderin", en = "Nek'zali the Soulcoiler" },
        { de = "Eingeschlossene Wächter", en = "Entombed Sentinels" },
        { de = "Vashnik der Bösartige", en = "Vashnik the Malignant" },
        { de = "Die verirrten Entdecker", en = "The Lost Explorers" },
        { de = "Sszorak", en = "Sszorak" },
        { de = "Die Zwillingsfänge", en = "The Twin Fangs" },
        { de = "Der Gewundene Altar", en = "The Coiled Altar", encounter = 3429 },
        { de = "Ula'tek", en = "Ula'tek", encounter = 3492 },
      } },
    { name = { de = "Befreiung von Kith'ix", en = "The Unbinding of Kith'ix" },
      bosse = { { de = "Kith'ix", en = "Kith'ix" } } },
    { name = { de = "The Tidebound Grotto", en = "The Tidebound Grotto" },
      bosse = { { de = "Nymrissa Wavecaller", en = "Nymrissa Wavecaller" } } },
}
R.AKTUELL = R.SAISON[1]          -- älterer Name, bleibt für bestehende Aufrufer

local function Sicher(f, ...) return ns.Spiel.Sicher(f, ...) end

local function Sprache()
    local l = GetLocale and GetLocale() or "deDE"
    return l == "deDE" and "de" or "en"
end

-- Index des Saison-Raids zu einem Namen (deutsch oder englisch), sonst nil
local function SaisonIndex(name)
    for i, s in ipairs(R.SAISON) do
        if name == s.name.de or name == s.name.en then return i end
    end
    return nil
end

local function IstAktuell(name) return SaisonIndex(name) ~= nil end

-- Raids der neuesten Stufe des Abenteuerführers. Die zuvor gewählte Stufe wird wiederhergestellt (der Abenteuerführer des
-- Spielers springt sonst um). Ergebnis: { { instanz = journalInstanceID, name, aktuell = bool,
--   bosse = { { encounter = dungeonEncounterID, journal = journalEncounterID, name } } } }
local function AusDemSpiel()
    local liste = {}
    if type(EJ_GetNumTiers) ~= "function" or type(EJ_SelectTier) ~= "function" then return liste end
    local stufen = Sicher(EJ_GetNumTiers)
    if type(stufen) ~= "number" or stufen < 1 then return liste end
    local vorher = Sicher(EJ_GetCurrentTier)
    Sicher(EJ_SelectTier, stufen)
    for i = 1, 30 do
        local instanz, name = Sicher(EJ_GetInstanceByIndex, i, true)
        if not instanz then break end
        local raid = { instanz = instanz, name = name or ("Raid " .. instanz), aktuell = IstAktuell(name), bosse = {} }
        for j = 1, 30 do
            local bname, _, journal, _, _, _, encounter = Sicher(EJ_GetEncounterInfoByIndex, j, instanz)
            if not bname then break end
            raid.bosse[#raid.bosse + 1] = { encounter = encounter, journal = journal, name = bname }
        end
        if #raid.bosse > 0 then liste[#liste + 1] = raid end
    end
    if type(vorher) == "number" and vorher ~= stufen then Sicher(EJ_SelectTier, vorher) end
    return liste
end

-- Rückfall eines Saison-Raids aus der belegten Liste (Namen in der Spielsprache, belegte IDs)
local function RueckfallRaid(i)
    local s, quelle = Sprache(), R.SAISON[i]
    local raid = { name = quelle.name[s], aktuell = true, rueckfall = true, bosse = {} }
    for _, b in ipairs(quelle.bosse) do raid.bosse[#raid.bosse + 1] = { name = b[s], encounter = b.encounter } end
    return raid
end

local zwischen
-- Liste einmal je Sitzung lesen (der Abenteuerführer ändert sich nur mit einem Patch); R.Leeren() liest neu.
-- Reihenfolge: die Raids der Saison in der Reihenfolge von R.SAISON (aus dem Abenteuerführer, sonst Rückfall), danach weitere Raids
-- der neuesten Stufe des Abenteuerführers. Ein Rückfall wird nicht gemerkt, solange der Abenteuerführer gar nichts liefert.
function R.Liste()
    if zwischen then return zwischen end
    local ej = AusDemSpiel()
    local erg, gefunden = {}, {}
    for _, r in ipairs(ej) do
        local i = SaisonIndex(r.name)
        if i and not gefunden[i] then gefunden[i] = r end
    end
    for i = 1, #R.SAISON do
        local r = gefunden[i] or RueckfallRaid(i)
        r.saison = i
        erg[#erg + 1] = r
    end
    for _, r in ipairs(ej) do if not r.saison then erg[#erg + 1] = r end end
    if #ej > 0 then zwischen = erg end
    return erg
end

function R.Leeren() zwischen = nil end

-- Nur die Raids der Saison (für die Auswahlmenüs)
function R.Saison()
    local erg = {}
    for _, r in ipairs(R.Liste()) do if r.saison then erg[#erg + 1] = r end end
    return erg
end

-- Boss zur dungeonEncounterID aus ENCOUNTER_START: raid, boss oder nil
function R.BossZu(encounterID)
    if not encounterID then return nil end
    for _, r in ipairs(R.Liste()) do
        for _, b in ipairs(r.bosse) do
            if b.encounter == encounterID then return r, b end
        end
    end
    return nil
end

-- Schlüssel eines Bosses für Presets und Werte: die negative dungeonEncounterID (Schlüsselkarten der Dungeons sind positiv, „Ohne
-- Instanz“ ist 0). Die SetManager-App schreibt Bosskämpfe mit karte = −dungeonEncounterID. Ohne belegte ID (Rückfall) ein fester
-- Ersatzschlüssel aus Raid- und Bossnummer: Sets lassen sich anlegen, Werte kann es dafür nicht geben.
function R.Schluessel(raid, bossIndex)
    local b = raid.bosse[bossIndex]
    if b and b.encounter then return -b.encounter end
    return -(900000 + (raid.saison or 0) * 100 + bossIndex)
end

function R.IstBoss(karte) return type(karte) == "number" and karte < 0 end

-- Allgemeines Ziel ohne Boss (Entscheidung Nr. 10, Autor 10.12.2026: „Ein Eintrag Allgemein“; Presets darunter frei benannt, z. B. für Trash):
-- einmal für alle Schlachtzüge, feste Schlüssel außerhalb der Boss-IDs und der Ersatzschlüssel (−900000…). Kein Kampf im Log
-- trägt diese Schlüssel, deshalb gibt es dafür keine Werte.
R.ALLGEMEIN = {
    { karte = -800001, de = "Allgemein", en = "General" },
}
function R.Allgemein()
    local s, erg = Sprache(), {}
    for _, a in ipairs(R.ALLGEMEIN) do erg[#erg + 1] = { karte = a.karte, name = a[s] } end
    return erg
end
function R.IstAllgemein(karte)
    for _, a in ipairs(R.ALLGEMEIN) do if a.karte == karte then return a[Sprache()] end end
    return nil
end

-- raid, boss zu einem Schlüssel (nur Raids der Saison und weitere aus R.Liste)
function R.ZuSchluessel(karte)
    if not R.IstBoss(karte) then return nil end
    for _, r in ipairs(R.Liste()) do
        for j in ipairs(r.bosse) do
            if R.Schluessel(r, j) == karte then return r, r.bosse[j] end
        end
    end
    return nil
end

-- Anzeigename „Bossname (Raid)“ bzw. Kurzform „Bossname“
function R.Name(karte)
    local allgemein = R.IstAllgemein(karte)
    if allgemein then return allgemein .. " (" .. (Sprache() == "de" and "Schlachtzug" or "Raid") .. ")" end
    local r, b = R.ZuSchluessel(karte)
    if not b then return nil end
    return b.name .. " (" .. r.name .. ")"
end

function R.Kurz(karte)
    local allgemein = R.IstAllgemein(karte)
    if allgemein then return allgemein end
    local _, b = R.ZuSchluessel(karte)
    return b and b.name or nil
end

-- Schwierigkeitsgrade eines Bosses (difficultyID aus ENCOUNTER_START): Rangfolge für die Anzeige (Mythisch oben) und Namen
-- wie in des Autors Auftrag (LFR, Normal, Heroisch, Mythisch); andere Grade mit dem Namen aus dem Spiel.
R.RANG = { [16] = 4, [15] = 3, [14] = 2, [17] = 1 }
local GRAD = { de = { [17] = "LFR", [14] = "Normal", [15] = "Heroisch", [16] = "Mythisch" },
               en = { [17] = "LFR", [14] = "Normal", [15] = "Heroic", [16] = "Mythic" } }
function R.Schwierigkeit(id)
    local n = GRAD[Sprache()][id]
    if n then return n end
    local name = type(GetDifficultyInfo) == "function" and Sicher(GetDifficultyInfo, id) or nil
    return name or ((Sprache() == "de" and "Schwierigkeit " or "Difficulty ") .. tostring(id))
end
