-------------------------------------------------------------------------------
-- SetManager – Core: gespeicherte Daten (SetManagerDB) mit Vorgaben, Reparatur falscher Typen und Schalter „Werte“.
-- Plan: D:\Projekte\Ausruestungsmanager\PLAN.md (Abschnitte 2, 2a, 8a); Kernbau Teil (a), CEO-Freigabe 05.12.2026.
-- Einzige globale Variable ist die SavedVariable SetManagerDB.
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

ns.SCHEMA = 1

-- Anzeigename des Addons. Er steht an EINER Stelle: „## Title“ in SetManager.toc. Alle sichtbaren Texte schreiben im Quelltext
-- „SetManager“ und laufen durch ns.MitNamen; technische Namen (Ordner SetManager, SetManagerDB, SetManagerDaten, Texturpfade) bleiben.
do
    local titel = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Title")
    ns.NAME = (type(titel) == "string" and titel ~= "") and titel or "SetManager"
end
function ns.MitNamen(text)
    if ns.NAME == "SetManager" or type(text) ~= "string" then return text end
    -- nur der Name als Wort: Texturpfade (SetManager\\…) und Bezeichner (SetManagerDB, SetManager_Daten) bleiben
    return (text:gsub("SetManager%f[^%w_\\]", function() return ns.NAME end))
end

-- Sprache (fremde Prüfung Punkt 26: englische Texte für Presets, Leiste und DPS). Der Quelltext bleibt deutsch; außerhalb eines
-- deutschen Clients liefert ns.L den englischen Text aus ns.EN, fehlt einer, bleibt der deutsche stehen. Jede Datei trägt ihre
-- Übersetzungen selbst über ns.Englisch ein (dev\englisch_pruefen.py prüft, dass jeder L-Text eine hat).
ns.DE = not GetLocale or GetLocale() == "deDE"
ns.EN = {}
function ns.L(de)
    if de == nil then return de end
    if ns.DE then return ns.MitNamen(de) end
    return ns.MitNamen(ns.EN[de] or de)
end
function ns.Englisch(t)
    for de, en in pairs(t) do ns.EN[de] = en end
end

-- Vorgaben. Tabellen werden beim Ergänzen kopiert, nie geteilt.
local DEFAULTS = {
    schema = 1,
    showMinimap = true,
    minimap = { hide = false },
    scale = 1.0,
    werteAn = true,             -- Haken „Schadenswerte anzeigen (benötigt die SetManager-App)“, Voreinstellung an (Autor 05.12.2026)
    hinweisGezeigt = false,     -- einmaliger Hinweis beim ersten Start (G13)
    presets = {},               -- Liste der Presets (Presets.lua)
    naechsteId = 1,
    zuordnung = {},             -- [Schlüsselkarte] = presetId („je Instanz ein gewähltes Preset“, Instanzen.lua)
    fehler = {},                -- höchstens 10 eigene Fehler für „Fehlerbericht kopieren“ (8c)
    spieler = {},               -- [GUID] = { name, realm }: Charaktere für die SetManager-App (PLAN Abschnitt 3)
    specModus = {},             -- [GUID] = true: Haken „Ein Set je Spec“ (Entscheidung Nr. 2/4), je Charakter
    specSets = {},              -- [GUID] = { [SpecID] = presetId }: das eine Set je Spec dieses Charakters
}
ns.DEFAULTS = DEFAULTS

local function Kopie(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Kopie(x) end
    return t
end
ns.Kopie = Kopie

-- Fehlende Werte ergänzen; Werte mit falschem Typ (z. B. beschädigte Datei) durch die Vorgabe ersetzen.
local function Ergaenze(ziel, vorlage, pfad, repariert)
    for k, v in pairs(vorlage) do
        local ist = ziel[k]
        if ist == nil then
            ziel[k] = Kopie(v)
        elseif type(ist) ~= type(v) then
            ziel[k] = Kopie(v)
            repariert[#repariert + 1] = pfad .. tostring(k)
        elseif type(v) == "table" and next(v) ~= nil then
            Ergaenze(ist, v, pfad .. tostring(k) .. ".", repariert)
        end
    end
end

function ns.DB()
    if type(SetManagerDB) ~= "table" then SetManagerDB = {} end
    local repariert = {}
    Ergaenze(SetManagerDB, DEFAULTS, "", repariert)
    if #repariert > 0 then ns.repariert = repariert end
    return SetManagerDB
end

function ns.WerteAn()
    return ns.DB().werteAn ~= false
end

-- Eigene Fehler festhalten (höchstens 10), ohne den globalen Fehlerhandler anzufassen (PLAN 8c).
function ns.MerkeFehler(text)
    local f = ns.DB().fehler
    f[#f + 1] = { zeit = time and time() or 0, text = tostring(text) }
    while #f > 10 do table.remove(f, 1) end
end
