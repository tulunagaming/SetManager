-------------------------------------------------------------------------------
-- SetManager – Werte: Datendatei der SetManager-App lesen und auswerten (Kernbau Teil f, CEO-Freigabe 05.12.2026).
-- Regeln aus dem Plan:
--  * Vergleichbar ist nur dieselbe Instanz (Schlüsselkarte) auf derselben Stufe (Abschnitt 4a, Abnahme 7).
--  * „Bester Schaden“ = Höchstwert je Kombination, Anzahl der Läufe daneben (G6, CEO 05.12.2026).
--  * Messlatte = das gewählte Preset der Instanz (vorrangig gesperrt); andere Kombinationen mit Unterschied in Prozent.
--  * Läufe ohne passendes Preset bleiben als „unbenannte Kombination“; „Teil verändert“ ist ein eigener Versuch (Abschnitt 2).
--  * Veraltet: letzter beendeter Schlüssel mehr als 15 Minuten nach dem neuesten Lauf in den Daten (V7, Abnahme 11).
-- Nur Läufe des eigenen Charakters (GUID).
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local W = {}
ns.Werte = W
W.FORMAT = 1

local L = ns.L
ns.Englisch({
    ["Preset %s (gelöscht)"] = "Preset %s (deleted)", [" (Teil verändert)"] = " (item changed)",
    ["Talentbild verändert (%d %s zu %s)"] = "Talent loadout changed (%d %s to %s)", ["Unterschied"] = "difference", ["Unterschiede"] = "differences",
    ["Preset "] = "Preset ", ["Unbenannte Kombination"] = "Unnamed combination", [" vom "] = " from ", ["%d.%m."] = "%m/%d",
})
W.VERALTET_S = 15 * 60

-- Datendatei: { ok = true, daten } oder { ok = false, grund = "fehlt" | "format" }
function W.Daten()
    local d = rawget(_G, "SetManagerDaten")
    if type(d) ~= "table" or not d.zeit then return { ok = false, grund = "fehlt" } end
    if (tonumber(d.format) or 0) < W.FORMAT then return { ok = false, grund = "format", daten = d } end
    return { ok = true, daten = d }
end

local function Ich()
    return UnitGUID and UnitGUID("player") or nil
end

function W.Laeufe()
    local d = W.Daten()
    if not d.ok or type(d.daten.laeufe) ~= "table" then return {} end
    local ich, erg = Ich(), {}
    for _, l in ipairs(d.daten.laeufe) do
        if type(l) == "table" and (not ich or l.guid == ich) then erg[#erg + 1] = l end
    end
    return erg
end

-- Stufen mit Läufen für eine Schlüsselkarte, absteigend
local function AnsichtSpec()
    return (ns.PresetsTab and ns.PresetsTab.AnsichtSpec and ns.PresetsTab.AnsichtSpec()) or ns.Spiel.Spec()
end

local function SpecPasst(l, spec)
    return not spec or not l.spec or l.spec == spec
end

function W.Stufen(karte, spec)
    spec = spec or AnsichtSpec()
    local gesehen, liste = {}, {}
    for _, l in ipairs(W.Laeufe()) do
        if l.karte == karte and l.stufe and SpecPasst(l, spec) and not gesehen[l.stufe] then gesehen[l.stufe] = true; liste[#liste + 1] = l.stufe end
    end
    -- Raid-Boss (karte < 0, stufe = difficultyID): Mythisch, Heroisch, Normal, LFR; Schlüssel: höchste Stufe oben
    if ns.Raids and ns.Raids.IstBoss(karte) then
        local rang = ns.Raids.RANG
        table.sort(liste, function(a, b)
            local ra, rb = rang[a] or 0, rang[b] or 0
            if ra ~= rb then return ra > rb end
            return a > b
        end)
    else
        table.sort(liste, function(a, b) return a > b end)
    end
    return liste
end

-- Überschrift einer Stufe im DPS-Reiter: „Stufe 14“ bzw. beim Raid-Boss der Schwierigkeitsgrad
function W.StufeText(karte, stufe)
    if ns.Raids and ns.Raids.IstBoss(karte) then return ns.Raids.Schwierigkeit(stufe) end
    return L"Stufe " .. stufe
end

local function Gruppe(l)
    if l.preset then return "p" .. l.preset .. (l.veraendert and "v" or "") end
    if l.talentVon then return "t" .. l.talentVon .. ":" .. tostring(l.kombination) end
    return "k" .. tostring(l.kombination)
end

-- Rennen gegen sich selbst für Karte und Stufe.
-- Ergebnis: { mess = Zeile oder nil, zeilen = { … } } mit Zeile = { schluessel, preset, veraendert, kombination, dps, laeufe, diff, best }
function W.Rennen(karte, stufe, spec)
    spec = spec or AnsichtSpec()
    local gruppen, reihe = {}, {}
    for _, l in ipairs(W.Laeufe()) do
        if l.karte == karte and l.stufe == stufe and l.dps and SpecPasst(l, spec) then
            local k = Gruppe(l)
            local g = gruppen[k]
            if not g then
                g = { schluessel = k, preset = l.preset, veraendert = l.veraendert and true or false, kombination = l.kombination,
                      talentVon = l.talentVon, talentDiff = l.talentDiff, dps = 0, laeufe = 0 }
                gruppen[k] = g
                reihe[#reihe + 1] = g
            end
            g.laeufe = g.laeufe + 1
            if l.dps > g.dps then g.dps = l.dps; g.best = l end
        end
    end
    local gewaehlt = ns.Presets.FuerInstanz(karte, spec)
    local mess
    if gewaehlt then
        mess = gruppen["p" .. gewaehlt.id] or { schluessel = "p" .. gewaehlt.id, preset = gewaehlt.id, veraendert = false, dps = nil, laeufe = 0 }
        mess.istMess = true
    end
    local zeilen = {}
    if mess then zeilen[1] = mess end
    table.sort(reihe, function(a, b) return a.dps > b.dps end)
    for _, g in ipairs(reihe) do
        if g ~= mess then
            if mess and mess.dps and mess.dps > 0 then g.diff = (g.dps - mess.dps) / mess.dps * 100 end
            zeilen[#zeilen + 1] = g
        end
    end
    return { mess = mess, zeilen = zeilen }
end

-- Wert des gewählten Presets einer Instanz (Abnahme 2): höchste Stufe mit Läufen dieses Presets.
-- Ergebnis: { stufe, dps, laeufe } oder nil („Wert noch nicht vorhanden“)
function W.WertDesPresets(karte, presetId)
    if not presetId then return nil end
    local beste
    -- Raid-Boss: stufe ist die Kennzahl des Schwierigkeitsgrads (LFR 17 > Mythisch 16), deshalb nach Rang vergleichen wie W.Stufen
    local rang = ns.Raids and ns.Raids.IstBoss(karte) and ns.Raids.RANG or nil
    local function Hoeher(a, b)
        if rang then
            local ra, rb = rang[a] or 0, rang[b] or 0
            if ra ~= rb then return ra > rb end
        end
        return a > b
    end
    for _, l in ipairs(W.Laeufe()) do
        if l.karte == karte and l.preset == presetId and not l.veraendert and l.dps then
            if not beste or Hoeher(l.stufe, beste.stufe) then beste = { stufe = l.stufe, dps = l.dps, laeufe = 0 } end
        end
    end
    if not beste then return nil end
    for _, l in ipairs(W.Laeufe()) do
        if l.karte == karte and l.preset == presetId and not l.veraendert and l.stufe == beste.stufe then
            beste.laeufe = beste.laeufe + 1
            if l.dps > beste.dps then beste.dps = l.dps end
        end
    end
    return beste
end

-- Wert eines Spec-Sets (Spec-Modus, Variante A: „Bestwert … aus allen Instanzen“): höchster DPS aller Läufe mit diesem Set,
-- unverändert, über alle Instanzen und Stufen; Zahl der Läufe daneben. Ergebnis: { dps, laeufe } oder nil
function W.WertDesSets(presetId)
    if not presetId then return nil end
    local beste
    for _, l in ipairs(W.Laeufe()) do
        if l.preset == presetId and not l.veraendert and l.dps and l.art ~= "boss" then   -- Bestwert aus Schlüsseln, nicht aus Bosskämpfen
            beste = beste or { dps = 0, laeufe = 0 }
            beste.laeufe = beste.laeufe + 1
            if l.dps > beste.dps then beste.dps = l.dps end
        end
    end
    return beste
end

-- Führt auf der höchsten gespielten Stufe eine andere Kombination als das gewählte Preset? (Leiste: „Bester Wert hier“)
function W.BesserHier(karte, spec)
    spec = spec or ns.Spiel.Spec()
    local stufen = W.Stufen(karte, spec)
    if not stufen[1] then return nil end
    local r = W.Rennen(karte, stufen[1], spec)
    local fuehrend
    for _, z in ipairs(r.zeilen) do
        if z.dps and (not fuehrend or z.dps > fuehrend.dps) then fuehrend = z end
    end
    if not fuehrend or fuehrend.istMess then return nil end
    return { zeile = fuehrend, stufe = stufen[1] }
end

-- Name einer Zeile für die Anzeige
function W.Name(z)
    if z.preset then
        local p = ns.Presets.Finde(z.preset)
        local name = p and p.name or string.format(L"Preset %s (gelöscht)", z.preset)
        return z.veraendert and (name .. L" (Teil verändert)") or name
    end
    if z.talentVon then
        -- gleiche Ausrüstung wie ein Preset, aber anderes Talentbild (PLAN Abschnitt 2, fremde Prüfung Punkt 22)
        local p = ns.Presets.Finde(z.talentVon)
        local n = tonumber(z.talentDiff) or 1
        return string.format(L"Talentbild verändert (%d %s zu %s)", n, n == 1 and L"Unterschied" or L"Unterschiede",
            p and p.name or (L"Preset " .. z.talentVon))
    end
    local wann = z.best and z.best.beginn and date and date(L"%d.%m.", z.best.beginn) or ""
    return L"Unbenannte Kombination" .. (wann ~= "" and (L" vom " .. wann) or "")
end

-- Letzten beendeten Schlüssel merken (V7)
function W.MerkeSchluesselEnde()
    local jetzt = (GetServerTime and GetServerTime()) or (time and time()) or 0
    ns.DB().letzterSchluessel = jetzt
end

-- Daten veraltet? true, wenn der letzte beendete Schlüssel mehr als 15 min jünger ist als der neueste Lauf in den Daten
function W.Veraltet()
    local d = W.Daten()
    local letzter = ns.DB().letzterSchluessel
    if not (d.ok and letzter) then return false end
    return letzter - (tonumber(d.daten.neuesterLauf) or 0) > W.VERALTET_S
end
