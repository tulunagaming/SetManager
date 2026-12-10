-------------------------------------------------------------------------------
-- Minimap-Symbol und Eintrag im Addon-Fach der Minimap.
--
-- Muster aus PlayerUnit (D:\Projekte\PlayerUnit\repo\Minimap.lua): LibDBIcon,
-- weil SexyMap und andere Minimap-Addons nur solche Knöpfe übernehmen
-- (wow-addons.md Z. 25). LibDBIcon trägt das Addon zusätzlich in Blizzards
-- Addon-Fach ein (AddButtonToCompartment) -- ohne globale Funktion.
--
-- Linksklick: Fenster öffnen/schließen, Rechtsklick: Optionsseite.
-- Ziehen: um die Minimap verschieben (Position speichert LibDBIcon in
-- SetManagerDB.minimap). Abschaltbar unter Optionen -> AddOns -> SetManager.
-------------------------------------------------------------------------------

local ADDON_NAME, ns = ...

-- Eigenes Symbol „KS“ (G12, Autor 05.12.2026), 64×64 TGA im Addon-Ordner (gebaut mit dev\symbol_bauen.py).
local ICON = "Interface\\AddOns\\SetManager\\Icon"

local L = setmetatable({}, { __index = function(_, key) return key end })
if GetLocale() == "deDE" then
    L["Left-click: open/close"]         = "Linksklick: öffnen/schließen"
    L["Right-click: options"]           = "Rechtsklick: Optionen"
    L["Drag: move around the minimap"]  = "Ziehen: um die Minimap verschieben"
end

local function Libs()
    if not LibStub then return end
    return LibStub("LibDataBroker-1.1", true), LibStub("LibDBIcon-1.0", true)
end

local function OpenOptions()
    if ns.settingsCategory and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(ns.settingsCategory:GetID())
    end
end

function ns.SetupMinimapButton()
    local ldb, icon = Libs()
    if not (ldb and icon) or icon:IsRegistered(ADDON_NAME) then return end

    local launcher = ldb:NewDataObject(ADDON_NAME, {
        type = "launcher",
        text = ns.NAME,
        icon = ICON,
        OnClick = function(_, button)
            -- über den Fehlerschutz (PLAN 8c): eigene Fehler landen im Fehlerbericht
            local function klick()
                if button == "RightButton" then OpenOptions() else ns.Toggle() end
            end
            if ns.Geschuetzt then ns.Geschuetzt(klick) else klick() end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine(ns.NAME, 1, 1, 1)
            tooltip:AddLine(L["Left-click: open/close"], 0.8, 0.8, 0.8)
            tooltip:AddLine(L["Right-click: options"], 0.8, 0.8, 0.8)
            tooltip:AddLine(L["Drag: move around the minimap"], 0.8, 0.8, 0.8)
        end,
    })
    icon:Register(ADDON_NAME, launcher, ns.DB().minimap)
    if icon.AddButtonToCompartment then
        icon:AddButtonToCompartment(ADDON_NAME)
    end
end

function ns.SetMinimapButtonShown(show)
    ns.DB().minimap.hide = not show
    local _, icon = Libs()
    if not icon then return end
    if show then icon:Show(ADDON_NAME) else icon:Hide(ADDON_NAME) end
end
