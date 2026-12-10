-------------------------------------------------------------------------------
-- SetManager – Reiter „Hilfe“ (G14 „reiter“, Autor 05.12.2026) und Hinweis beim ersten Start (G13 „fenster“, Autor 05.12.2026).
-- Inhalt nach PLAN 8a: was die App macht (liest nur den Logordner, schreibt nur den Datenordner, sendet nichts), Schritte,
-- offener Quellcode, Windows-Warnung (G15: unsigniert), Link nur zum Kopieren (LaunchURL ist geschützt, V7),
-- „Daten nachladen“ (ReloadUI aus dem Klick, P4 bestanden) mit Stand der Daten, „Fehlerbericht kopieren“ (8c, nichts wird gesendet).
-- Deutsch und Englisch (PLAN 8a). Erscheint nur bei eingeschaltetem Haken „Schadenswerte“. Kernbau Teil (d).
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...
local St, S = ns.Stil, ns.Spiel

local H = {}
ns.Hilfe = H
H.LINK = "https://optimastudios.de/setmanager"   -- G17 entschieden; die Seite gibt es noch nicht (vor /release anlegen)

local DE = (GetLocale and GetLocale() == "deDE")
local T = DE and {
    titelApp = "Was die SetManager-App macht",
    app = { "· liest nur den Ordner mit dem Kampflog", "· schreibt nur in den SetManager-Datenordner", "· sendet keine Daten" },
    titelSchritte = "So geht's",
    schritte = { "1. Link kopieren, im Browser öffnen, App laden", "2. App starten, WoW-Ordner bestätigen",
                 "3. Nach dem ersten Start der App WoW einmal ganz neu starten", "4. Kampflog mit erweiterter Protokollierung mitschreiben, Schlüssel laufen",
                 "5. Hier „Daten nachladen“ klicken" },
    warnung = "Windows warnt beim ersten Start, weil die App nicht signiert ist. Der Quellcode liegt offen auf GitHub, die App wird aus genau diesem Code gebaut.",
    link = "Link (markiert, mit Strg+C kopieren)",
    nachladen = "Daten nachladen",
    stand = "Stand der Daten: %s",
    keineDaten = "Stand der Daten: noch keine (SetManager-App noch nicht eingerichtet)",
    veraltet = "Daten veraltet – läuft die SetManager-App?", aktuell = "aktuell", neueApp = "neue SetManager-App verfügbar",
    erweitertAus = "Erweiterte Kampfprotokollierung ist aus – Läufe werden nicht ausgewertet",
    bericht = "Fehlerbericht kopieren",
    berichtHinweis = "Fehlerbericht markiert – mit Strg+C kopieren. Es wird nichts gesendet.",
    kampf = "Im Kampf gesperrt.", schluessel = "Im laufenden Schlüssel gesperrt.",
    willkommen = "Willkommen bei SetManager",
    w1 = "SetManager merkt sich deine Kombinationen aus Ausrüstung, Talentbild und Spec und legt sie mit einem Klick an.",
    w2 = "Die Schadenswerte je Kombination liefert die kleine SetManager-App für Windows. Ohne App funktioniert SetManager als reiner Ausrüstungsmanager.",
    wJa = "So bekommst du Werte", wNein = "Ohne Werte nutzen",
    wFuss = "Dieser Hinweis erscheint nur einmal. Umstellen jederzeit unter Optionen > AddOns > SetManager.",
} or {
    titelApp = "What the SetManager app does",
    app = { "· reads only the combat log folder", "· writes only to the SetManager data folder", "· sends no data" },
    titelSchritte = "How to",
    schritte = { "1. Copy the link, open it in your browser, download the app", "2. Start the app, confirm your WoW folder",
                 "3. After the app's first start, restart WoW once", "4. Log combat with advanced combat logging, run a key",
                 "5. Click 'Reload data' here" },
    warnung = "Windows warns on first start because the app is not signed. The source code is public on GitHub and the app is built from exactly that code.",
    link = "Link (selected, copy with Ctrl+C)",
    nachladen = "Reload data",
    stand = "Data as of: %s",
    keineDaten = "Data as of: none yet (SetManager app not set up)",
    veraltet = "Data outdated – is the SetManager app running?", aktuell = "up to date", neueApp = "new SetManager app available",
    erweitertAus = "Advanced combat logging is off – runs are not evaluated",
    bericht = "Copy error report",
    berichtHinweis = "Error report selected – copy with Ctrl+C. Nothing is sent.",
    kampf = "Locked in combat.", schluessel = "Locked during a running key.",
    willkommen = "Welcome to SetManager",
    w1 = "SetManager remembers your combinations of gear, talent loadout and spec and equips them with one click.",
    w2 = "Damage values per combination come from the small SetManager app for Windows. Without the app SetManager works as a plain gear manager.",
    wJa = "How to get values", wNein = "Use without values",
    wFuss = "This notice appears only once. Change it any time under Options > AddOns > SetManager.",
}
-- Anzeigename einsetzen (Core.lua, ns.MitNamen)
for k, v in pairs(T) do
    if type(v) == "string" then T[k] = ns.MitNamen(v)
    elseif type(v) == "table" then for i, z in pairs(v) do v[i] = ns.MitNamen(z) end end
end
H.T = T

-- Kopierfeld: zeigt festen Text, markiert ihn beim Anklicken, Änderungen werden zurückgesetzt
local function Kopierfeld(parent, breite)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(breite, 22)
    St.Rahmen(box, 0.8)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetTextInsets(6, 6, 0, 0)
    box:SetAutoFocus(false)
    box.fest = ""
    box:SetScript("OnTextChanged", function(self, vomNutzer) if vomNutzer then self:SetText(self.fest); self:HighlightText() end end)
    box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    function box:Setze(text) self.fest = text; self:SetText(text); self:SetCursorPosition(0) end
    return box
end

function H.Stand()
    local d = rawget(_G, "SetManagerDaten")
    if type(d) ~= "table" or not d.zeit then return nil end
    return d
end

function H.Nachladen()
    local grund = S.Gesperrt()
    if grund then if H.meldung then H.meldung:SetText(T[grund]) end; return false end
    S.Sicher(ReloadUI)
    return true
end

function H.Fehlerbericht()
    local db = ns.DB()
    local version = C_AddOns and S.Sicher(C_AddOns.GetAddOnMetadata, ADDON_NAME, "Version") or "?"
    local _, build = S.Sicher(GetBuildInfo)
    local teile = { ns.NAME .. " " .. tostring(version), "WoW " .. tostring(build or "?"), tostring(GetLocale and GetLocale() or "?"),
                    "Werte " .. (db.werteAn ~= false and "an" or "aus"), string.format("Größe %d %%", math.floor((db.scale or 1) * 100 + 0.5)) }
    local f = db.fehler or {}
    if #f == 0 then teile[#teile + 1] = "keine Fehler" end
    for i = math.max(1, #f - 9), #f do teile[#teile + 1] = "Fehler: " .. tostring(f[i].text):gsub("[\r\n]+", " ") end
    return table.concat(teile, " | ")
end

function H.Baue(page, breite)
    H.page = page
    local links = CreateFrame("Frame", nil, page)
    links:SetPoint("TOPLEFT", 0, 0)
    links:SetSize(math.floor(breite * 0.55), 220)
    local y = links
    local function Zeile(text, font, farbe, abstand)
        local fs = St.Text(links, font or "GameFontHighlightSmall", text, farbe)
        if y == links then fs:SetPoint("TOPLEFT", 0, 0) else fs:SetPoint("TOPLEFT", y, "BOTTOMLEFT", 0, -(abstand or 2)) end
        fs:SetWidth(links:GetWidth()); fs:SetJustifyH("LEFT")
        y = fs
        return fs
    end
    Zeile(T.titelApp, "GameFontNormal")
    for _, z in ipairs(T.app) do Zeile(z) end
    Zeile(T.titelSchritte, "GameFontNormal", nil, 8)
    for _, z in ipairs(T.schritte) do Zeile(z) end
    Zeile(T.warnung, "GameFontDisableSmall", nil, 8)

    local rechts = CreateFrame("Frame", nil, page)
    rechts:SetPoint("TOPLEFT", links, "TOPRIGHT", 16, 0)
    local rb = breite - links:GetWidth() - 16
    rechts:SetSize(rb, 220)
    local lbl = St.Text(rechts, "GameFontDisableSmall", T.link)
    lbl:SetPoint("TOPLEFT", 0, 0)
    H.linkFeld = Kopierfeld(rechts, rb)
    H.linkFeld:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -2)
    H.linkFeld:Setze(H.LINK)
    H.nachladen = St.Knopf(rechts, T.nachladen, rb)
    H.nachladen:SetPoint("TOPLEFT", H.linkFeld, "BOTTOMLEFT", 0, -10)
    H.nachladen:SetScript("OnClick", H.Nachladen)
    H.stand = St.Text(rechts, "GameFontDisableSmall", "")
    H.stand:SetPoint("TOPLEFT", H.nachladen, "BOTTOMLEFT", 0, -4)
    H.bericht = St.Knopf(rechts, T.bericht, rb)
    H.bericht:SetPoint("TOPLEFT", H.stand, "BOTTOMLEFT", 0, -12)
    H.berichtFeld = Kopierfeld(rechts, rb)
    H.berichtFeld:SetPoint("TOPLEFT", H.bericht, "BOTTOMLEFT", 0, -4)
    H.berichtFeld:Hide()
    H.bericht:SetScript("OnClick", function()
        H.berichtFeld:Setze(H.Fehlerbericht())
        H.berichtFeld:Show()
        H.berichtFeld:SetFocus()
        H.berichtFeld:HighlightText()
        H.meldung:SetText(T.berichtHinweis)
    end)
    H.meldung = St.Text(page, "GameFontHighlightSmall", "")
    H.meldung:SetPoint("TOPLEFT", links, "BOTTOMLEFT", 0, -6)
    H.meldung:SetWidth(breite); H.meldung:SetJustifyH("LEFT")
    page.height = 220 + 6 + 28
end

-- Knopfsperre im Kampf und im Schlüssel (Sperre in Knopf und Funktion, fremde Prüfung Punkt 4)
function H.Sperre()
    if H.nachladen then H.nachladen:SetEnabled(S.Gesperrt() == nil) end
end

-- Fehlerbericht als markierbarer Text in einer eigenen Rückfrage (auch bei ausgeschaltetem Haken erreichbar, PLAN 8c)
function H.ZeigeBericht()
    ns.Dialog.Zeige({ name = "SETMANAGER_BERICHT", text = T.berichtHinweis, ja = "Schließen", nein = "Schließen",
        eingabe = { text = H.Fehlerbericht(), markiert = true }, maxZeichen = 0 })
end

function H.Aktualisieren()
    if not H.page then return end
    local d = H.Stand()
    local text = d and string.format(T.stand, date and date("%d.%m. %H:%M", d.zeit) or tostring(d.zeit)) or T.keineDaten
    local w = ns.Werte.Daten()
    if w.grund == "format" then text = text .. " · " .. T.neueApp
    elseif ns.Werte.Veraltet() then text = text .. " · " .. T.veraltet
    elseif d then text = text .. " · " .. T.aktuell end
    for _, warn in ipairs(type(d) == "table" and type(d.warnungen) == "table" and d.warnungen or {}) do
        if warn == "erweitert_aus" then text = text .. "\n" .. T.erweitertAus end
    end
    H.stand:SetText(text)
    H.Sperre()
end

-- Hinweis beim ersten Start (G13 „fenster“): kleines Fenster in der Mitte, zwei Knöpfe, schließt sich mit jedem Knopf, nur einmal.
function H.Willkommen()
    local db = ns.DB()
    if db.hinweisGezeigt then return false end
    db.hinweisGezeigt = true
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")    -- ohne globalen Namen (Punkt 13)
    f:SetSize(420, 170)
    f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("DIALOG")
    St.Rahmen(f, 0.85)
    local t = St.Text(f, "GameFontNormalLarge", T.willkommen)
    t:SetPoint("TOPLEFT", 12, -10)
    local a = St.Text(f, "GameFontHighlightSmall", T.w1)
    a:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8); a:SetWidth(396); a:SetJustifyH("LEFT")
    local b = St.Text(f, "GameFontHighlightSmall", T.w2)
    b:SetPoint("TOPLEFT", a, "BOTTOMLEFT", 0, -6); b:SetWidth(396); b:SetJustifyH("LEFT")
    local ja = St.Knopf(f, T.wJa, 194)
    ja:SetPoint("BOTTOMLEFT", 12, 30)
    local nein = St.Knopf(f, T.wNein, 194)
    nein:SetPoint("BOTTOMRIGHT", -12, 30)
    local fuss = St.Text(f, "GameFontDisableSmall", T.wFuss)
    fuss:SetPoint("BOTTOMLEFT", 12, 10)
    ja:SetScript("OnClick", function()
        f:Hide()
        if ns.ZeigeReiter then ns.ZeigeReiter("hilfe") end
    end)
    nein:SetScript("OnClick", function()
        f:Hide()
        ns.DB().werteAn = false
        if ns.WerteGeaendert then ns.WerteGeaendert() end
        if ns.settingsCategory and Settings and Settings.OpenToCategory then
            S.Sicher(Settings.OpenToCategory, ns.settingsCategory:GetID())
        end
    end)
    H.willkommenFenster = f
    return true
end
