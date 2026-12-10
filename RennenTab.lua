-------------------------------------------------------------------------------
-- SetManager – Reiter „DPS“ bzw. „HPS“ (intern „Rennen gegen sich selbst“, PLAN Abschnitt 4a; Name nach Autor 05.12.2026).
-- Oben ein eigenes Auswahlfeld für den Key (Autor 09.12.2026, Entscheidung Nr. 5: „… damit ich mir die Keys einzeln durchgucken kann,
-- ohne dass ich vorne … das Set wechseln muss“): voreingestellt der vorn im Reiter „Presets“ gewählte Key; eine Wahl hier ändert vorn
-- nichts. Wählt man vorn eine andere Instanz, folgt der Reiter wieder.
-- Die Auswahl enthält auch die Raid-Bosse der Saison (Entscheidung Nr. 6, 8); bei einem Boss stehen statt der Stufen die
-- Schwierigkeitsgrade untereinander (Mythisch, Heroisch, Normal, LFR – soweit Läufe da sind).
-- Darunter alle Stufen des Keys untereinander, die höchste oben, je mit kleiner Überschrift „Stufe 14“ und Strich (Autor 09.12.2026:
-- „Nimm das bitte raus mit der 13 … Stufe 13 Strich und dann die Werte … von mir aus zum Scrollen“). Je Stufe oben die Messlatte
-- (gewähltes Preset der Instanz), darunter die anderen Kombinationen mit Höchstwert, Unterschied und Anzahl der Läufe; verglichen wird
-- nur innerhalb derselben Stufe (Abnahme 7). Passt die Liste nicht, rollt sie mit dem Mausrad; das Fenster bleibt gleich groß (G2).
-- Ohne eigenen Lauf „Wert noch nicht vorhanden“ mit Weg zur Hilfe. Zahlen in Kurzform, voller Wert im Tooltip (Abnahme 18).
-------------------------------------------------------------------------------
local ADDON_NAME, ns = ...

local L = ns.L
ns.Englisch({
    ["Stufe "] = "Level ",
    ["Messlatte = gewähltes Preset der Instanz · nur gleiche Instanz und Stufe"] = "Benchmark = chosen preset of the dungeon · same dungeon and level only",
    ["So bekommst du Werte"] = "How to get values",
    ["Key wählen"] = "Choose a key", ["Mythisch+"] = "Mythic+", ["Schlachtzug: %s"] = "Raid: %s",
    ["HPS-Werte folgen später – die Heilungsrechnung aus dem Kampflog ist noch nicht gebaut."] =
        "HPS values come later – healing from the combat log is not evaluated yet.",
    ["Messlatte"] = "Benchmark", ["Wert noch nicht vorhanden"] = "No value yet",
    ["Neue SetManager-App verfügbar – die Daten sind zu alt (siehe Hilfe)."] = "New SetManager app available – the data is too old (see Help).",
    ["Wert noch nicht vorhanden – die SetManager-App ist noch nicht eingerichtet."] = "No value yet – the SetManager app is not set up.",
    ["Wert noch nicht vorhanden – für diese Instanz gibt es noch keinen ausgewerteten Lauf."] = "No value yet – no evaluated run for this dungeon.",
    ["Daten veraltet – läuft die SetManager-App?"] = "Data outdated – is the SetManager app running?",
})
local St, W = ns.Stil, ns.Werte

local R = {}
ns.RennenTab = R
R.ZEILE_H, R.KOPF_H = 26, 20
R.LISTE_H = 6 * R.ZEILE_H                 -- so hoch wie die sechs Zeilen bisher: Fenster bleibt 312 px (G2, Abnahme 5)
local BALKEN = 10                          -- Platz rechts für den Rollbalken

-- Key des Reiters: eigene Wahl, solange vorn dieselbe Instanz gewählt ist wie bei der Wahl. Wechselt vorn die Instanz,
-- wird die eigene Wahl verworfen (auch beim Zurückwechseln kommt sie nicht wieder) und der Reiter zeigt den Key von vorn.
function R.Karte()
    local db = ns.DB()
    local vorn = ns.PresetsTab.Karte()
    if db.rennenKarte and db.rennenVon ~= vorn then db.rennenKarte, db.rennenVon = nil, nil end
    return db.rennenKarte or vorn
end

local function BaueZeile(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(R.breite - BALKEN, R.ZEILE_H - 2)
    row.lock = row:CreateTexture(nil, "ARTWORK")
    row.lock:SetPoint("LEFT", 0, 0)
    St.Schloss(row.lock, true)
    row.name = St.Text(row, "GameFontHighlightSmall", "")
    row.name:SetPoint("LEFT", row.lock, "RIGHT", 6, 0)
    row.n = St.Text(row, "GameFontDisableSmall", "")
    row.n:SetPoint("RIGHT", 0, 0)
    row.diff = St.Text(row, "GameFontHighlightSmallOutline", "")
    row.diff:SetPoint("RIGHT", row.n, "LEFT", -8, 0)
    row.wert = St.Text(row, "GameFontHighlightSmall", "")
    row.wert:SetPoint("RIGHT", row.diff, "LEFT", -8, 0)
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        if not self.voll then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.name:GetText() or "")
        GameTooltip:AddLine(self.voll, 1, 1, 1)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

-- Überschrift einer Stufe: „Stufe 14“ in Gold, danach ein feiner Strich bis zum rechten Rand
local function BaueKopf(parent)
    local k = CreateFrame("Frame", nil, parent)
    k:SetSize(R.breite - BALKEN, R.KOPF_H)
    k.text = St.Text(k, "GameFontNormalSmall", "")
    k.text:SetPoint("LEFT", 0, 0)
    k.strich = k:CreateTexture(nil, "ARTWORK")
    k.strich:SetHeight(1)
    k.strich:SetPoint("LEFT", k.text, "RIGHT", 8, 0)
    k.strich:SetPoint("RIGHT", k, "RIGHT", 0, 0)
    k.strich:SetColorTexture(0.55, 0.55, 0.55, 0.6)
    return k
end

local function Zeile(i)
    R.zeilen[i] = R.zeilen[i] or BaueZeile(R.inhalt)
    return R.zeilen[i]
end

local function Kopf(i)
    R.koepfe[i] = R.koepfe[i] or BaueKopf(R.inhalt)
    return R.koepfe[i]
end

-- Rollen: Versatz zwischen 0 und (Inhalt − sichtbare Höhe); der Balken rechts zeigt Lage und Anteil
function R.Rolle(versatz)
    local max = math.max(0, (R.hoehe or 0) - R.LISTE_H)
    R.versatz = math.min(max, math.max(0, versatz or 0))
    R.scroll:SetVerticalScroll(R.versatz)
    R.balken:SetShown(max > 0); R.daumen:SetShown(max > 0)
    if max > 0 then
        local h = math.max(20, R.LISTE_H * R.LISTE_H / R.hoehe)
        R.daumen:SetHeight(h)
        R.daumen:ClearAllPoints()
        R.daumen:SetPoint("TOPRIGHT", R.balken, "TOPRIGHT", 0, -(R.LISTE_H - h) * R.versatz / max)
    end
end

function R.Baue(page, breite)
    R.page, R.breite = page, breite
    R.zeilen, R.koepfe = {}, {}
    R.inst = ns.PresetsTab.Feld(page, 230)
    R.inst:SetPoint("TOPLEFT", 0, 0)
    R.inst:SetScript("OnClick", function(self)
        -- gegliedert: „Mythisch+“ mit den Keys, darunter je Raid der Saison „Schlachtzug: …“ mit seinen Bossen (Entscheidung Nr. 6, 8)
        local function Eintrag(root, text, karte)
            root:CreateRadio(text, function() return R.Karte() == karte end, function()
                local db = ns.DB()
                db.rennenKarte, db.rennenVon = karte, ns.PresetsTab.Karte()   -- vorn bleibt, wie es ist
                R.versatz = 0
                R.Aktualisieren()
            end)
        end
        ns.Menue.Zeige(self, function(_, root)
            root:CreateTitle(L"Mythisch+")
            for _, e in ipairs(ns.Instanzen.Liste()) do Eintrag(root, ns.Instanzen.Name(e.karte) or e.name, e.karte) end
            for _, r in ipairs(ns.Raids.Saison()) do
                root:CreateTitle(string.format(L"Schlachtzug: %s", r.name))
                for j, b in ipairs(r.bosse) do Eintrag(root, b.name, ns.Raids.Schluessel(r, j)) end
            end
        end)
    end)
    R.sub = St.Text(page, "GameFontDisableSmall", L"Messlatte = gewähltes Preset der Instanz · nur gleiche Instanz und Stufe")
    R.sub:SetPoint("TOPLEFT", R.inst, "BOTTOMLEFT", 0, -6)
    -- rollbare Liste aller Stufen
    R.scroll = CreateFrame("ScrollFrame", nil, page)
    R.scroll:SetSize(breite, R.LISTE_H)
    R.scroll:SetPoint("TOPLEFT", R.sub, "BOTTOMLEFT", 0, -8)
    R.inhalt = CreateFrame("Frame", nil, R.scroll)
    R.inhalt:SetSize(breite - BALKEN, R.LISTE_H)
    R.scroll:SetScrollChild(R.inhalt)
    R.scroll:EnableMouseWheel(true)
    R.scroll:SetScript("OnMouseWheel", function(_, delta) R.Rolle((R.versatz or 0) - delta * R.ZEILE_H) end)
    R.balken = R.scroll:CreateTexture(nil, "BACKGROUND")
    R.balken:SetSize(4, R.LISTE_H)
    R.balken:SetPoint("TOPRIGHT", R.scroll, "TOPRIGHT", 0, 0)
    R.balken:SetColorTexture(0.55, 0.55, 0.55, 0.25)
    R.daumen = R.scroll:CreateTexture(nil, "ARTWORK")
    R.daumen:SetWidth(4)
    R.daumen:SetColorTexture(St.CYAN[1], St.CYAN[2], St.CYAN[3], 0.9)
    R.leer = St.Text(page, "GameFontHighlightSmall", "")
    R.leer:SetPoint("TOPLEFT", R.sub, "BOTTOMLEFT", 0, -10)
    R.leer:SetWidth(breite); R.leer:SetJustifyH("LEFT")
    R.hilfe = St.Knopf(page, L"So bekommst du Werte", 180)
    R.hilfe:SetPoint("TOPLEFT", R.leer, "BOTTOMLEFT", 0, -8)
    R.hilfe:SetScript("OnClick", function() if ns.ZeigeReiter then ns.ZeigeReiter("hilfe") end end)
    R.hinweis = St.Text(page, "GameFontNormalSmall", "", St.DARUEBER)
    R.hinweis:SetPoint("TOPLEFT", R.scroll, "BOTTOMLEFT", 0, -2)
    page.height = 22 + 6 + 12 + 8 + R.LISTE_H + 16
end

local function FuelleZeile(row, z)
    local p = z.preset and ns.Presets.Finde(z.preset)
    row.lock:SetShown(z.istMess and p and p.locked or false)
    row.name:SetText(W.Name(z))
    row.wert:SetText(z.dps and (St.KurzZahl(z.dps) .. " DPS") or "–")
    row.voll = z.dps and (St.VollZahl(z.dps) .. " DPS") or nil
    if z.istMess then
        row.diff:SetText(z.dps and L"Messlatte" or L"Wert noch nicht vorhanden")
        row.diff:SetTextColor(St.CYAN[1], St.CYAN[2], St.CYAN[3])
    elseif z.diff then
        row.diff:SetText((string.format("%+.1f %%", z.diff):gsub("%.", ",")))
        local c = z.diff >= 0 and St.OK or St.DARUNTER
        row.diff:SetTextColor(c[1], c[2], c[3])
    else
        row.diff:SetText("")
    end
    row.n:SetText(z.laeufe == 1 and L"1 Lauf" or (z.laeufe .. L" Läufe"))
end

function R.Aktualisieren()
    if not R.page then return end
    local karte = R.Karte()
    R.inst.text:SetText((karte and ns.Instanzen.Name(karte)) or L"Key wählen")
    for _, row in ipairs(R.zeilen) do row:Hide() end
    for _, k in ipairs(R.koepfe) do k:Hide() end
    local d = W.Daten()
    -- Heiler: die Heilungsrechnung (HPS) ist noch nicht gebaut – keine Schadenswerte als Ersatz zeigen
    if ns.Spiel.Rolle(ns.PresetsTab.AnsichtSpec()) == "HEALER" then
        R.hoehe = 0; R.Rolle(0); R.scroll:Hide()
        R.leer:Show(); R.hilfe:Hide()
        R.leer:SetText(L"HPS-Werte folgen später – die Heilungsrechnung aus dem Kampflog ist noch nicht gebaut.")
        R.hinweis:SetText("")
        return
    end
    local stufen = (karte and d.ok) and W.Stufen(karte) or {}
    local y, nz, nk = 0, 0, 0
    for _, s in ipairs(stufen) do
        local r = W.Rennen(karte, s)
        if #r.zeilen > 0 then
            nk = nk + 1
            local k = Kopf(nk)
            k.stufe = s
            k.text:SetText(W.StufeText(karte, s))
            k:ClearAllPoints(); k:SetPoint("TOPLEFT", R.inhalt, "TOPLEFT", 0, -y)
            k:Show()
            y = y + R.KOPF_H
            for _, z in ipairs(r.zeilen) do
                nz = nz + 1
                local row = Zeile(nz)
                row.stufe = s
                FuelleZeile(row, z)
                row:ClearAllPoints(); row:SetPoint("TOPLEFT", R.inhalt, "TOPLEFT", 0, -y)
                row:Show()
                y = y + R.ZEILE_H
            end
        end
    end
    R.hoehe = y
    R.inhalt:SetHeight(math.max(y, 1))
    R.scroll:SetShown(nz > 0)
    R.Rolle(R.versatz or 0)
    local leer
    if not d.ok then
        leer = d.grund == "format" and L"Neue SetManager-App verfügbar – die Daten sind zu alt (siehe Hilfe)."
            or L"Wert noch nicht vorhanden – die SetManager-App ist noch nicht eingerichtet."
    elseif nz == 0 then
        leer = L"Wert noch nicht vorhanden – für diese Instanz gibt es noch keinen ausgewerteten Lauf."
    end
    R.leer:SetShown(leer ~= nil); R.hilfe:SetShown(leer ~= nil)
    R.leer:SetText(leer or "")
    R.hinweis:SetText(W.Veraltet() and L"Daten veraltet – läuft die SetManager-App?" or "")
end
