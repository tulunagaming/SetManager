-------------------------------------------------------------------------------
-- Optionsseite unter Optionen -> AddOns -> SetManager.
-- Vorlage: KeyBar (D:\Projekte\KeyBar\repo\Settings.lua), wow-addons.md Z. 19.
-- Gerüst: bisher nur der Schalter für das Minimap-Symbol.
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ...

local AUTHOR = "Tuluna-Antonidas"

local L = setmetatable({}, { __index = function(_, key) return key end })
if GetLocale() == "deDE" then
    L["Show minimap icon"] = "Minimap-Symbol anzeigen"
    L["Shows the SetManager icon at the minimap. SetManager stays reachable via the addon compartment at the minimap."] =
        "Zeigt das SetManager-Symbol an der Minimap. Über das Addon-Fach an der Minimap bleibt SetManager auch ohne Symbol erreichbar."
    L["Created by %s"] = "Erstellt von %s"
    L["Show damage values (needs the SetManager app)"] = "Schadenswerte anzeigen (benötigt die SetManager-App)"
    L["Values per combination come from the small SetManager app for Windows. Without it, SetManager is a plain gear manager."] =
        "Die Werte je Kombination liefert die kleine SetManager-App für Windows. Ohne sie ist SetManager ein reiner Ausrüstungsmanager."
    L["Size"] = "Größe"
    L["How large the SetManager window and the bar are drawn."] = "Wie groß das SetManager-Fenster und die Leiste gezeichnet werden."
    L["One set per spec (this character)"] = "Ein Set je Spec (dieser Charakter)"
    L["Instead of sets per dungeon, one set for each specialization. The dungeon sets stay saved and come back when you untick it."] =
        "Statt Sets je Instanz ein Set für jede Spezialisierung. Die Instanz-Sets bleiben gespeichert und kommen zurück, wenn du den Haken herausnimmst."
end

-- Spec-Modus gilt je Charakter (SetManagerDB.specModus[GUID]); die Optionsseite braucht eine einfache Tabelle, darum ein Stellvertreter,
-- den SetManager.lua beim Login und der Reiter beim Umschalten auf den Stand dieses Charakters bringt.
ns.SpecProxy = { an = false }

function ns.SetupOptions()
    if not (Settings and Settings.RegisterVerticalLayoutCategory
            and Settings.RegisterAddOnSetting and Settings.RegisterAddOnCategory) then
        return
    end
    local category, layout = Settings.RegisterVerticalLayoutCategory(ns.NAME)

    local function Meta(field)
        if C_AddOns and C_AddOns.GetAddOnMetadata then
            return C_AddOns.GetAddOnMetadata(ADDON_NAME, field)
        end
        return nil
    end

    -- Kleine Fußzeile wie in KeyBar (Kopfzeilen-Vorlage, Schrift verkleinert).
    local function AddFootnote(text)
        if not (layout and layout.AddInitializer and CreateSettingsListSectionHeaderInitializer) then
            return
        end
        local init = CreateSettingsListSectionHeaderInitializer(text)
        if init.AddInitializer then
            init:AddInitializer(function(frame)
                local function Shrink(parent, depth)
                    if not parent or depth > 3 then return end
                    if parent.GetRegions then
                        for _, region in ipairs({ parent:GetRegions() }) do
                            if region.GetObjectType and region:GetObjectType() == "FontString" then
                                region:SetFontObject(GameFontDisableSmall)
                            end
                        end
                    end
                    if parent.GetChildren then
                        for _, child in ipairs({ parent:GetChildren() }) do
                            Shrink(child, depth + 1)
                        end
                    end
                end
                Shrink(frame, 1)
                C_Timer.After(0, function() Shrink(frame, 1) end)
            end)
        end
        layout:AddInitializer(init)
    end

    -- --- Minimap-Symbol -----------------------------------------------------
    local showIcon = Settings.RegisterAddOnSetting(
        category, "SETMANAGER_SHOW_MINIMAP", "showMinimap", SetManagerDB,
        Settings.VarType.Boolean, L["Show minimap icon"], true)
    Settings.CreateCheckbox(category, showIcon,
        ns.MitNamen(L["Shows the SetManager icon at the minimap. SetManager stays reachable via the addon compartment at the minimap."]))
    Settings.SetOnValueChangedCallback("SETMANAGER_SHOW_MINIMAP", function()
        ns.SetMinimapButtonShown(SetManagerDB.showMinimap ~= false)
    end)

    -- --- Schadenswerte (Autor 05.12.2026: Voreinstellung an, abschaltbar für alle ohne App) ---------------
    local werte = Settings.RegisterAddOnSetting(
        category, "SETMANAGER_WERTE", "werteAn", SetManagerDB,
        Settings.VarType.Boolean, ns.MitNamen(L["Show damage values (needs the SetManager app)"]), true)
    Settings.CreateCheckbox(category, werte,
        ns.MitNamen(L["Values per combination come from the small SetManager app for Windows. Without it, SetManager is a plain gear manager."]))
    Settings.SetOnValueChangedCallback("SETMANAGER_WERTE", function()
        if ns.WerteGeaendert then ns.WerteGeaendert() end
    end)

    -- --- Ein Set je Spec (Entscheidung Nr. 4: Haken im Fenster und in den Optionen) -------------------------
    local specModus = Settings.RegisterAddOnSetting(
        category, "SETMANAGER_SPECMODUS", "an", ns.SpecProxy,
        Settings.VarType.Boolean, L["One set per spec (this character)"], false)
    Settings.CreateCheckbox(category, specModus,
        L["Instead of sets per dungeon, one set for each specialization. The dungeon sets stay saved and come back when you untick it."])
    Settings.SetOnValueChangedCallback("SETMANAGER_SPECMODUS", function()
        if ns.PresetsTab and ns.PresetsTab.SetzeSpecModus and ns.SpecProxy.an ~= ns.PresetsTab.SpecModus() then
            ns.PresetsTab.SetzeSpecModus(ns.SpecProxy.an)
        end
    end)

    -- --- Größe (wie KeyBar Settings.lua Z. 93–105; Spanne 0,7–1,5 laut PLAN 8b, entschieden CEO 05.12.2026) ----
    local scale = Settings.RegisterAddOnSetting(
        category, "SETMANAGER_SCALE", "scale", SetManagerDB,
        Settings.VarType.Number, L["Size"], 1.0)
    if Settings.CreateSliderOptions and Settings.CreateSlider then
        local opt = Settings.CreateSliderOptions(0.7, 1.5, 0.05)
        if MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label and opt.SetLabelFormatter then
            opt:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,
                function(value) return string.format("%.0f%%", value * 100) end)
        end
        Settings.CreateSlider(category, scale, opt, ns.MitNamen(L["How large the SetManager window and the bar are drawn."]))
    end
    Settings.SetOnValueChangedCallback("SETMANAGER_SCALE", function()
        if ns.GroesseGeaendert then ns.GroesseGeaendert() end
    end)

    AddFootnote(string.format(L["Created by %s"], AUTHOR))
    local version = Meta("Version")
    if version then
        AddFootnote("Vers. " .. version)
    end

    Settings.RegisterAddOnCategory(category)
    ns.settingsCategory = category
end
