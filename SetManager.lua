-------------------------------------------------------------------------------
-- SetManager – Fenster: Querformat 620 px (G2), Reiter „Presets“ (PresetsTab.lua) und „Rennen“, freies verschiebbares
-- Fenster (G1 c; die Leiste beim Betreten folgt in Teil d). Öffnen über das Minimap-Symbol und das Addon-Fach
-- (kein Slash-Befehl, Autor 05.12.2026). Plan: D:\Projekte\Ausruestungsmanager\PLAN.md. Kernbau Teil (b).
-- Reiter „Rennen“: RennenTab.lua (Teil f), „Hilfe“: Hilfe.lua (Teil d).
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...
ns.Englisch({ ["Hilfe"] = "Help", ["Fehlerbericht kopieren"] = "Copy error report" })
local St = ns.Stil

local BREITE = 620
local PAD, TAB_H = St.PAD, St.TAB_H
ns.KurzZahl, ns.VollZahl = St.KurzZahl, St.VollZahl

local frame

-- Fenster -----------------------------------------------------------------------
-- Spec-Klappmenü oben rechts (entschieden, Autor 05.12.2026): alle Specs der Klasse, voreingestellt auf den aktiven Spec;
-- ein anderer Spec zeigt dessen Presets und Talentbilder, ohne den Spec zu wechseln.
local function UntertitelSetzen()
    if not frame then return end
    local spec = ns.PresetsTab.AnsichtSpec()
    local aktiv = ns.Spiel.Spec()
    local name = ns.Spiel.SpecName(spec) or ""
    frame.subtitle.text:SetText(spec ~= aktiv and (name .. " (vorbereiten)") or name)
    -- Reiter heißt nach der Rolle „DPS“ oder „HPS“ (Autor 05.12.2026: „Da sollte stehen, DPS. Oder HPS beim Healer.“)
    if frame.werteReiter then
        frame.werteReiter.text:SetText(ns.Spiel.Rolle(spec) == "HEALER" and "HPS" or "DPS")
        frame.werteReiter:SetWidth(math.ceil(frame.werteReiter.text:GetStringWidth() or 30) + 12)
    end
end

local function BaueFenster()
    frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")     -- ohne globalen Namen (fremde Prüfung Punkt 13)
    frame:SetSize(BREITE, 340)
    frame:SetPoint("CENTER", 0, 60)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("DIALOG")
    St.Rahmen(frame)
    if ns.DB().scale and frame.SetScale then frame:SetScale(ns.DB().scale) end

    frame.title = St.Text(frame, "GameFontNormalLarge", ns.NAME)
    frame.title:SetPoint("TOPLEFT", PAD, -10)
    frame.subtitle = ns.PresetsTab.Feld(frame, 170)
    frame.subtitle:SetPoint("TOPRIGHT", -PAD - 22, -8)
    frame.subtitle:SetScript("OnClick", function(self)
        ns.Menue.Zeige(self, function(_, root)
            for _, sp in ipairs(ns.Spiel.Specs()) do
                root:CreateRadio(sp.name, function() return ns.PresetsTab.AnsichtSpec() == sp.id end, function()
                    ns.DB().ansichtSpec = sp.id
                    UntertitelSetzen()
                    frame.Waehle(frame.Aktuell())
                end)
            end
        end)
    end)
    local close = St.Schuetze(CreateFrame("Button", nil, frame, "UIPanelCloseButton"))
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() frame:Hide() end)

    local innen = BREITE - PAD * 2
    frame.bericht = St.Knopf(frame, ns.L("Fehlerbericht kopieren"), 170)
    frame.bericht:SetPoint("BOTTOMRIGHT", -PAD, 6)
    frame.bericht:SetScript("OnClick", function() ns.Hilfe.ZeigeBericht() end)
    local pages, tabs = {}, {}
    -- Reiter „Rennen“ und „Hilfe“ gehören zu den Werten und verschwinden mit dem Haken (Abnahme 8)
    local WERTE_REITER = { race = true, hilfe = true }
    local aktuell = "presets"
    local function Sichtbar(key) return not WERTE_REITER[key] or ns.WerteAn() end
    local function Ordne()
        local vorher
        for _, tab in ipairs(tabs) do
            tab:SetShown(Sichtbar(tab.key))
            if tab:IsShown() then
                tab:ClearAllPoints()
                if vorher then tab:SetPoint("LEFT", vorher, "RIGHT", 8, 0) else tab:SetPoint("TOPLEFT", PAD - 6, -34) end
                vorher = tab
            end
        end
    end
    local function Waehle(key)
        if not Sichtbar(key) then key = "presets" end
        aktuell = key
        Ordne()
        for k, page in pairs(pages) do page:SetShown(k == key) end
        for _, tab in ipairs(tabs) do tab.line:SetShown(tab.key == key) end
        frame:SetHeight(34 + TAB_H + 10 + pages[key].height + 30)
        -- „Fehlerbericht kopieren“ auch bei ausgeschaltetem Haken (dann ohne Reiter „Hilfe“, PLAN 8c, fremde Prüfung Punkt 5)
        frame.bericht:SetShown(not ns.WerteAn())
        if key == "presets" then ns.PresetsTab.Aktualisieren() end
        if key == "hilfe" then ns.Hilfe.Aktualisieren() end
        if key == "race" then ns.RennenTab.Aktualisieren() end
    end
    frame.Waehle = Waehle
    frame.Aktuell = function() return aktuell end
    local previous
    for _, info in ipairs({ { key = "presets", label = "Presets" }, { key = "race", label = "DPS" }, { key = "hilfe", label = ns.L("Hilfe") } }) do
        local tab = St.Schuetze(CreateFrame("Button", nil, frame))
        tab.key = info.key
        tab.text = St.Text(tab, "GameFontNormalSmall", info.label)
        tab.text:SetPoint("CENTER")
        tab:SetSize(math.ceil(tab.text:GetStringWidth() or 40) + 12, TAB_H)
        tab.line = tab:CreateTexture(nil, "OVERLAY")
        tab.line:SetPoint("BOTTOMLEFT"); tab.line:SetPoint("BOTTOMRIGHT"); tab.line:SetHeight(2)
        tab.line:SetColorTexture(St.CYAN[1], St.CYAN[2], St.CYAN[3], 0.9)
        local hl = tab:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
        tab:SetScript("OnClick", function(self) Waehle(self.key) end)
        if previous then tab:SetPoint("LEFT", previous, "RIGHT", 8, 0) else tab:SetPoint("TOPLEFT", PAD - 6, -34) end
        tabs[#tabs + 1] = tab
        if info.key == "race" then frame.werteReiter = tab end
        previous = tab
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", PAD, -(34 + TAB_H + 10))
        page:SetSize(innen, 1)
        pages[info.key] = page
    end
    ns.PresetsTab.Baue(pages.presets, innen)
    ns.RennenTab.Baue(pages.race, innen)
    ns.Hilfe.Baue(pages.hilfe, innen)
    frame:SetScript("OnShow", function() ns.Spiel.TalentCacheLeeren(); UntertitelSetzen(); Waehle("presets"); ns.PresetsTab.PruefeSchloss() end)
    -- Neue Frames sind in WoW sofort sichtbar; ein späteres Show() löst dann kein OnShow aus.
    frame:Hide()
end

-- Öffnen/Schließen: über das Minimap-Symbol und das Addon-Fach (kein Slash-Befehl, Autor 05.12.2026)
function ns.Toggle()
    if InCombatLockdown() then return end
    if not frame then BaueFenster() end
    frame:SetShown(not frame:IsShown())
    -- Hinweis beim allerersten Öffnen (G13), nur bei eingeschalteten Werten sinnvoll
    if frame:IsShown() and ns.WerteAn() then ns.Hilfe.Willkommen() end
end

function ns.Fenster() return frame end

-- Fenster öffnen und einen Reiter zeigen (z. B. „hilfe“ aus dem Hinweis beim ersten Start)
function ns.ZeigeReiter(key)
    if InCombatLockdown() then return end
    if not frame then BaueFenster() end
    frame:Show()
    frame.Waehle(key)
end

-- Haken „Schadenswerte“ geändert: Werte-Reiter ein- oder ausblenden (Abnahme 8)
function ns.WerteGeaendert()
    if frame then frame.Waehle(frame.Aktuell()) end
end

-- Größenregler (PLAN 8b): Fenster und Leiste
function ns.GroesseGeaendert()
    local s = ns.DB().scale or 1
    if frame and frame.SetScale then frame:SetScale(s) end
    local l = ns.Leiste and ns.Leiste.Frame()
    if l and l.SetScale then l:SetScale(s) end
end

-- Eigene Fehler festhalten (für „Fehlerbericht kopieren“) und an den normalen Fehlerhandler weiterreichen (BugSack);
-- der globale Fehlerhandler wird nie ersetzt (PLAN 8c, Abnahme 13).
local function Melde(fehler)
    ns.MerkeFehler(fehler)
    local h = geterrorhandler and geterrorhandler()
    if h then h(fehler) end
    return fehler
end
function ns.Geschuetzt(f, ...)
    return xpcall(f, Melde, ...)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
        local db = ns.DB()
        db.minimap.hide = db.showMinimap == false
        if ns.SetupOptions then ns.SetupOptions() end
        if ns.SetupMinimapButton then ns.SetupMinimapButton() end
        for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "TRAIT_CONFIG_UPDATED", "TRAIT_CONFIG_LIST_UPDATED",
                "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA",
                "CHALLENGE_MODE_START", "CHALLENGE_MODE_COMPLETED", "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED",
                "ACTIVE_COMBAT_CONFIG_CHANGED" }) do
            pcall(self.RegisterEvent, self, e)
        end
        return
    end
    -- Spec-Wechsel nur des eigenen Charakters (Einheitenereignis, fremde Prüfung Punkt 18)
    if event == "PLAYER_SPECIALIZATION_CHANGED" and name ~= nil and name ~= "player" then return end
    -- gemerkte Knotenlisten der Talentbilder verwerfen, sobald sich Talente, Talentbilder oder der Spec ändern (Spiel.lua)
    if event == "TRAIT_CONFIG_UPDATED" or event == "TRAIT_CONFIG_LIST_UPDATED" or event == "PLAYER_SPECIALIZATION_CHANGED"
            or event == "ACTIVE_COMBAT_CONFIG_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        ns.Spiel.TalentCacheLeeren()
    end
    -- Knopfsperren beim Kampfbeginn/-ende und beim Schlüssel (fremde Prüfung Punkt 4); nur Knöpfe, keine Aktualisierung im Kampf
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" or event == "CHALLENGE_MODE_START" or event == "CHALLENGE_MODE_COMPLETED" then
        -- Kampfmerker zuerst: im Handler von PLAYER_REGEN_DISABLED meldet InCombatLockdown() noch keinen Kampf (Nachprüfung 1)
        if event == "PLAYER_REGEN_DISABLED" then ns.Spiel.kampfMerker = true end
        if event == "PLAYER_REGEN_ENABLED" then ns.Spiel.kampfMerker = false end
        if ns.PresetsTab.Sperre then ns.PresetsTab.Sperre() end
        if ns.Hilfe.Sperre then ns.Hilfe.Sperre() end
        if ns.Leiste.Sperre then ns.Leiste.Sperre() end
        if event == "PLAYER_REGEN_DISABLED" then return end
    end
    ns.Geschuetzt(function()
        -- Charakter für die SetManager-App festhalten (PLAN Abschnitt 3: Zuordnung der Läufe über die GUID)
        if event == "PLAYER_LOGIN" or event == "PLAYER_SPECIALIZATION_CHANGED" then
            ns.DB().ansichtSpec = ns.Spiel.Spec()        -- Ansicht auf den aktiven Spec zurück
        end
        -- Spec-Modus: Haken in den Optionen auf den Stand dieses Charakters; Leiste nach einem Spec-Wechsel (Variante A)
        if event == "PLAYER_LOGIN" then
            if ns.SpecProxy then ns.SpecProxy.an = ns.PresetsTab.SpecModus() end
            ns.Leiste.SpecMerken()
        end
        if event == "PLAYER_SPECIALIZATION_CHANGED" then ns.Leiste.SpecGewechselt() end
        if event == "PLAYER_LOGIN" then
            local guid = UnitGUID and UnitGUID("player")
            if guid then
                local name, realm = UnitFullName and UnitFullName("player")
                local db = ns.DB()
                db.spieler = db.spieler or {}
                db.spieler[guid] = { name = name, realm = realm or (GetRealmName and GetRealmName()) }
            end
            return
        end
        -- Ende eines Schlüssels merken: Erkennung „Daten veraltet“ (V7, Teil f)
        if event == "CHALLENGE_MODE_COMPLETED" then ns.Werte.MerkeSchluesselEnde(); return end
        -- ältere Presets ohne Instanz einmalig nach dem Kürzel im Namen zuordnen (sobald die Dungeonliste da ist)
        if event == "PLAYER_ENTERING_WORLD" then ns.Presets.InstanzAusNamen(ns.Instanzen.Liste()) end
        -- Leiste beim Betreten (Teil d)
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" or event == "CHALLENGE_MODE_START"
                or event == "PLAYER_REGEN_ENABLED" then
            ns.Leiste.Ereignis(event)
        end
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" or event == "CHALLENGE_MODE_START" then return end
        -- Ausrüstung, Talente, Spec geändert oder Kampf vorbei: offenes Fenster aktualisieren, Schloss prüfen (nie im Kampf)
        if frame and frame:IsShown() and not InCombatLockdown() then
            UntertitelSetzen()
            ns.PresetsTab.Aktualisieren()
            ns.PresetsTab.PruefeSchloss()
        end
    end)
end)
