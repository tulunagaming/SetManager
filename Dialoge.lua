-------------------------------------------------------------------------------
-- SetManager – eigene Klappmenüs und Rückfragen im Stil von RealStats/KeyBar (Rahmen grau, dunkler Grund, UIPanelButtonTemplate),
-- statt Blizzards MenuUtil und StaticPopup (Autor 05.12.2026: „… sollte das Kontextmenü hier ja auch den Stil von meinem Add-on
-- haben und nicht von Blizzard.“). Eigene Frames berühren keine Blizzard-Tabellen außer dem Eintrag in UISpecialFrames (Esc).
-- Menü-Schnittstelle wie MenuUtil: aufbau(owner, root) mit root:CreateRadio(text, ist, setze), root:CreateCheckbox(text, ist, setze),
-- root:CreateButton(text, f); jeder Eintrag kennt :SetEnabled(bool) und :SetTooltip(function(tip) … end) wie MenuUtil.
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...
local St = ns.Stil

local ZEILE_H, MAX_ZEILEN = 20, 15
local CHECK = "Interface\\Buttons\\UI-CheckBox-Check"

local function EscSchliessbar(name)
    if type(UISpecialFrames) == "table" then
        for _, n in ipairs(UISpecialFrames) do if n == name then return end end
        table.insert(UISpecialFrames, name)
    end
end

-- Klappmenü ----------------------------------------------------------------------------
local M = {}
ns.Menue = M
local menue, faenger, zeilen = nil, nil, {}
local mess                                   -- unsichtbarer Text zum Ausmessen der Eintragsbreite (M.Zeige)
local eintraege, oben = {}, 1

local function Schliesse()
    if menue then menue:Hide() end
    if faenger then faenger:Hide() end
end
M.Schliesse = Schliesse

local function Baue()
    -- Fänger: ein Klick neben das Menü schließt es
    faenger = St.Schuetze(CreateFrame("Button", nil, UIParent))
    faenger:SetAllPoints(UIParent)
    faenger:SetFrameStrata("FULLSCREEN_DIALOG")
    faenger:SetScript("OnClick", Schliesse)
    faenger:Hide()
    menue = CreateFrame("Frame", "SetManagerMenue", UIParent, "BackdropTemplate")
    menue:SetFrameStrata("FULLSCREEN_DIALOG")
    menue:SetFrameLevel((tonumber(faenger:GetFrameLevel()) or 1) + 10)
    menue:SetClampedToScreen(true)
    St.Rahmen(menue, 0.92)
    menue:EnableMouseWheel(true)
    menue:SetScript("OnMouseWheel", function(_, delta) oben = oben - delta; M.Zeichne() end)
    menue:SetScript("OnHide", function() if faenger then faenger:Hide() end end)
    menue:Hide()
    EscSchliessbar("SetManagerMenue")
end

local function Zeile(i)
    if zeilen[i] then return zeilen[i] end
    local z = St.Schuetze(CreateFrame("Button", nil, menue))
    z:SetHeight(ZEILE_H)
    z:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ZEILE_H)
    z:SetPoint("RIGHT", menue, "RIGHT", -4, 0)
    local hl = z:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
    z.haken = z:CreateTexture(nil, "ARTWORK")
    z.haken:SetSize(16, 16)
    z.haken:SetPoint("LEFT", 2, 0)
    z.haken:SetTexture(CHECK)
    z.text = St.Text(z, "GameFontHighlightSmall", "")
    z.text:SetPoint("LEFT", 22, 0)
    z.text:SetPoint("RIGHT", -4, 0)
    z.text:SetJustifyH("LEFT")
    zeilen[i] = z
    return z
end

function M.Zeichne()
    local n = #eintraege
    local sichtbar = math.min(n, MAX_ZEILEN)
    oben = math.max(1, math.min(oben, math.max(1, n - MAX_ZEILEN + 1)))
    for i = 1, math.max(#zeilen, sichtbar) do
        local z = (i <= sichtbar) and Zeile(i) or zeilen[i]
        local e = eintraege[oben + i - 1]
        if z then
            z:SetShown(i <= sichtbar and e ~= nil)
            if e and i <= sichtbar then
                z.text:SetText(e.text)
                local an = e.enabled ~= false
                if e.art == "titel" then z.text:SetTextColor(St.GOLD[1], St.GOLD[2], St.GOLD[3])
                elseif an then z.text:SetTextColor(1, 1, 1) else z.text:SetTextColor(0.5, 0.5, 0.5) end
                z.haken:SetShown((e.art == "radio" or e.art == "check") and e.ist and e.ist() or false)
                -- Tooltip des Eintrags (z. B. Namen gleicher Talentbilder, PresetsTab), sonst keiner
                z:SetScript("OnEnter", function(self)
                    if not e.tooltip or not GameTooltip then return end
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    e.tooltip(GameTooltip)
                    GameTooltip:Show()
                end)
                z:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
                z:SetScript("OnClick", function()
                    if e.enabled == false then return end
                    if e.setze then e.setze() end
                    if e.art == "check" then M.Zeichne() else Schliesse() end
                end)
            end
        end
    end
    menue:SetHeight(sichtbar * ZEILE_H + 8)
end

-- wie MenuUtil.CreateContextMenu(owner, aufbau)
function M.Zeige(anker, aufbau)
    if not menue then Baue() end
    eintraege, oben = {}, 1
    local function Neu(e)
        e.enabled = true
        function e:SetEnabled(v) self.enabled = v and true or false end
        function e:SetTooltip(f) self.tooltip = f end
        eintraege[#eintraege + 1] = e
        return e
    end
    local root = {}
    function root:CreateRadio(text, ist, setze) return Neu({ art = "radio", text = text, ist = ist, setze = setze }) end
    function root:CreateCheckbox(text, ist, setze) return Neu({ art = "check", text = text, ist = ist, setze = setze }) end
    function root:CreateButton(text, f) return Neu({ art = "knopf", text = text, setze = f }) end
    -- Überschrift einer Gruppe (z. B. „Mythisch+“, „Schlachtzug: …“): gold, nicht anklickbar
    function root:CreateTitle(text) local e = Neu({ art = "titel", text = text }); e.enabled = false; return e end
    aufbau(anker, root)
    M.letzte = eintraege
    local breite = math.max(anker and anker.GetWidth and anker:GetWidth() or 0, 220)
    -- so breit wie der längste Eintrag, damit keine Zeile umbricht (Autor 11.12.2026: „bitte breiter damit kein umbruch passiert“);
    -- 40 = Ränder links/rechts (4 + 4), Haken (22), Textabstand rechts (4) und etwas Luft; nie breiter als der Bildschirm
    if not mess then
        mess = St.Text(menue, "GameFontHighlightSmall", "")
        if mess.Hide then mess:Hide() end
    end
    for _, e in ipairs(eintraege) do
        mess:SetText(e.text or "")
        local w = (mess.GetUnboundedStringWidth and mess:GetUnboundedStringWidth()) or (mess.GetStringWidth and mess:GetStringWidth()) or 0
        if type(w) == "number" and w + 40 > breite then breite = math.ceil(w) + 40 end
    end
    local schirm = type(UIParent) == "table" and UIParent.GetWidth and tonumber(UIParent:GetWidth()) or nil
    if schirm and schirm > 260 and breite > schirm - 40 then breite = schirm - 40 end
    menue:SetWidth(breite)
    menue:ClearAllPoints()
    if anker then menue:SetPoint("TOPLEFT", anker, "BOTTOMLEFT", 0, -2) else menue:SetPoint("CENTER") end
    M.Zeichne()
    faenger:Show()
    menue:Show()
end

-- Rückfrage ----------------------------------------------------------------------------------
-- D.Zeige{ name, text, ja, nein, eingabe = { text, markiert } oder nil, beiJa = function(eingabe) end, beiNein = function() end }
local D = {}
ns.Dialog = D
local dialog, aktuell

local function BaueDialog()
    dialog = CreateFrame("Frame", "SetManagerDialog", UIParent, "BackdropTemplate")
    dialog:SetSize(340, 120)
    dialog:SetPoint("CENTER", 0, 120)
    dialog:SetFrameStrata("FULLSCREEN_DIALOG")
    dialog:SetClampedToScreen(true)
    dialog:EnableMouse(true)
    St.Rahmen(dialog, 0.92)
    dialog.text = St.Text(dialog, "GameFontHighlight", "")
    dialog.text:SetPoint("TOPLEFT", 12, -12)
    dialog.text:SetWidth(316); dialog.text:SetJustifyH("LEFT")
    dialog.box = St.Schuetze(CreateFrame("EditBox", nil, dialog, "BackdropTemplate"))   -- Enter läuft über den Fehlerschutz
    dialog.box:SetSize(316, 22)
    St.Rahmen(dialog.box, 0.8)
    dialog.box:SetFontObject(GameFontHighlightSmall)
    dialog.box:SetTextInsets(6, 6, 0, 0)
    dialog.box:SetAutoFocus(false)
    dialog.box:SetMaxLetters(40)
    dialog.box:SetScript("OnEnterPressed", function() D.Ja() end)
    dialog.box:SetScript("OnEscapePressed", function() D.Nein() end)
    dialog.ja = St.Knopf(dialog, "", 150)
    dialog.ja:SetPoint("BOTTOMLEFT", 12, 10)
    dialog.ja:SetScript("OnClick", function() D.Ja() end)
    dialog.nein = St.Knopf(dialog, "", 150)
    dialog.nein:SetPoint("BOTTOMRIGHT", -12, 10)
    dialog.nein:SetScript("OnClick", function() D.Nein() end)
    dialog:SetScript("OnHide", function()
        -- Esc (UISpecialFrames) schließt ohne Knopf: wie „Abbrechen“
        local a = aktuell
        aktuell = nil
        if a and a.beiNein then a.beiNein() end
    end)
    dialog:Hide()
    EscSchliessbar("SetManagerDialog")
end

function D.Zeige(def)
    if not dialog then BaueDialog() end
    if dialog:IsShown() then aktuell = nil; dialog:Hide() end
    aktuell = def
    D.letzter = def
    dialog.text:SetText(def.text or "")
    dialog.ja:SetText(def.ja or "OK")
    dialog.nein:SetText(def.nein or ns.L("Abbrechen"))
    local h = tonumber(dialog.text.GetStringHeight and dialog.text:GetStringHeight()) or 14
    dialog.box:ClearAllPoints()
    dialog.box:SetPoint("TOPLEFT", dialog.text, "BOTTOMLEFT", 0, -10)
    dialog.box:SetMaxLetters(def.maxZeichen or 40)
    if def.eingabe then
        dialog.box:Show()
        dialog.box:SetText(def.eingabe.text or "")
        dialog:SetHeight(12 + h + 10 + 22 + 12 + 22 + 10)
    else
        dialog.box:Hide()
        dialog:SetHeight(12 + h + 12 + 22 + 10)
    end
    dialog:Show()
    if def.eingabe then
        dialog.box:SetFocus()
        if def.eingabe.markiert then dialog.box:HighlightText() end
    end
end

-- text: nur für Prüfungen, sonst der Inhalt des Eingabefelds
function D.Ja(text)
    local a = aktuell
    if not a then return end
    local eingabe = text or (a.eingabe and dialog.box:GetText()) or nil
    aktuell = nil
    dialog:Hide()
    if a.beiJa then a.beiJa(eingabe) end
end

function D.Nein()
    local a = aktuell
    if not a then return end
    aktuell = nil        -- OnHide (Esc) ruft beiNein dann nicht ein zweites Mal
    dialog:Hide()
    if a.beiNein then a.beiNein() end
end

function D.Frame() return dialog end
