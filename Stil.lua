-------------------------------------------------------------------------------
-- SetManager – Stil: Farben, Rahmen, Schrift, Schloss und Zahlenformat an einer Stelle.
-- Vorgaben aus RealStats.lua (Z. 199–212, 256–264, 1200–1208) und KeyBar.lua (Z. 839–846), PLAN „Stilvorgabe“:
-- Rahmen grau, Cyan nur als Akzent. Schloss 22 px, gesperrt gold, offen blass (G10, Autor 05.12.2026).
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local St = {}
ns.Stil = St

St.PAD      = 12
St.TAB_H    = 18
St.CYAN     = { 0.16, 0.83, 0.94 }
St.NEUTRAL  = { 0.80, 0.80, 0.82 }
St.OK       = { 0.25, 0.73, 0.31 }
St.DARUEBER = { 0.82, 0.60, 0.13 }
St.DARUNTER = { 0.90, 0.33, 0.29 }
St.GOLD     = { 1.0, 0.82, 0.0 }

local LOCK_ZU    = "Interface\\AddOns\\SetManager\\Lock_zu"
local LOCK_OFFEN = "Interface\\AddOns\\SetManager\\Lock_offen"
St.LOCK_GROESSE  = 22

function St.Rahmen(f, alpha)
    f:SetBackdrop({
        bgFile   = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0, 0, 0, alpha or 0.6)
    f:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.8)
end

function St.Text(parent, font, text, farbe)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetText(text or "")
    if farbe then fs:SetTextColor(farbe[1], farbe[2], farbe[3]) end
    return fs
end

function St.Schloss(tex, gesperrt)
    tex:SetSize(St.LOCK_GROESSE, St.LOCK_GROESSE)
    if gesperrt then
        tex:SetTexture(LOCK_ZU)
        tex:SetVertexColor(St.GOLD[1], St.GOLD[2], St.GOLD[3], 1)
    else
        tex:SetTexture(LOCK_OFFEN)
        tex:SetVertexColor(0.85, 0.85, 0.85, 0.45)
    end
end

-- Klick-Handler laufen über ns.Geschuetzt (xpcall): eigene Fehler landen im Fehlerbericht (PLAN 8c, fremde Prüfung Punkt 23)
local SCHUETZEN = { OnClick = true, OnReceiveDrag = true, OnEnterPressed = true, OnMouseUp = true }
function St.Schuetze(f)
    local orig = f.SetScript
    f.SetScript = function(self, name, fn)
        if SCHUETZEN[name] and type(fn) == "function" then
            local roh = fn
            fn = function(...)
                if ns.Geschuetzt then return ns.Geschuetzt(roh, ...) end
                return roh(...)
            end
        end
        return orig(self, name, fn)
    end
    return f
end

function St.Knopf(parent, text, breite)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(breite or 120, 22)
    b:SetText(text)
    return St.Schuetze(b)
end

-- Zahlenformat (Autor 05.12.2026: „812 K.“): Kurzform 812 K / 1,2 M, voller Wert mit Tausenderpunkten im Tooltip.
function St.VollZahl(v)
    local s = tostring(math.floor(v + 0.5)):reverse():gsub("(%d%d%d)", "%1."):reverse()
    return (s:gsub("^%.", ""))
end

function St.KurzZahl(v)
    if v >= 999500 then return (string.format("%.1f M", v / 1e6):gsub("%.", ",")) end
    if v >= 1000 then return string.format("%d K", math.floor(v / 1000 + 0.5)) end
    return tostring(math.floor(v + 0.5))
end

-- Abnahme 19: Beschriftung darf nicht breiter als ihr Platz sein; zu breite Texte werden verkleinert, nie abgeschnitten.
function St.PasseEin(fs, breite)
    local w = fs.GetStringWidth and fs:GetStringWidth() or 0
    if w and w > breite and fs.SetTextScale then fs:SetTextScale(math.max(0.7, breite / w)) end
end
