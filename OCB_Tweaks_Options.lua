-- ============================================================
--  OCB_Tweaks — Options sub-panel
--
--  Registers a child panel under "Opulent Casting Bars" in the
--  WoW Settings screen.
--  • Per-school bar height override
--  • Per-school full text settings (font, size, align, color,
--    outline, centered) — each individually enable/override-able
--  • Per-school X/Y text nudges
--  • Toggle test-cast button (live updates as settings change)
-- ============================================================

local COLOR_OPTS = {
    { key = "white",   label = "White" },
    { key = "yellow",  label = "Yellow" },
    { key = "orange",  label = "Orange" },
    { key = "school",  label = "School colour" },
    { key = "custom",  label = "Custom (hex)" },
}

local ALIGN_OPTS = {
    { key = "LEFT",   label = "Left" },
    { key = "CENTER", label = "Center" },
    { key = "RIGHT",  label = "Right" },
}

-- All OCB school keys, sorted for display.
local SCHOOL_KEYS = {
    { key = "neutral",    label = "Neutral" },
    { key = "neutral2",   label = "Neutral 2" },
    { key = "neutral3",   label = "Neutral 3" },
    { key = "alliance",   label = "Alliance" },
    { key = "arcane",     label = "Arcane" },
    { key = "bronze",     label = "Bronze" },
    { key = "chaos",      label = "Chaos" },
    { key = "earth",      label = "Earth" },
    { key = "felfire",    label = "Felfire" },
    { key = "fire",       label = "Fire" },
    { key = "fishing",    label = "Fishing" },
    { key = "frost",      label = "Frost" },
    { key = "frostfire",  label = "Frostfire" },
    { key = "herbalism",  label = "Herbalism" },
    { key = "holy",       label = "Holy" },
    { key = "horde",      label = "Horde" },
    { key = "lava",       label = "Lava" },
    { key = "metal",      label = "Metal" },
    { key = "metal_icon", label = "Metal Icon" },
    { key = "mining",     label = "Mining" },
    { key = "mistweaver", label = "Mistweaver" },
    { key = "moon",       label = "Moon" },
    { key = "nature",     label = "Nature" },
    { key = "shadow",     label = "Shadow" },
    { key = "skinning",   label = "Skinning" },
    { key = "thunder",    label = "Thunder" },
    { key = "viking",     label = "Viking" },
    { key = "void",       label = "Void" },
}

-- ============================================================
--  LOCAL HELPERS
-- ============================================================

local function MakeSectionLabel(parent, text, yOff)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    fs:SetPoint("TOPLEFT", 14, yOff)
    fs:SetText(text)
    return fs
end

local function MakeSlider(parent, label, xOff, yOff, min, max, step, value, width)
    local slider = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", xOff, yOff)
    slider:SetWidth(width or 200)
    slider:SetHeight(17)
    slider:SetMinMaxValues(min, max)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider:SetValue(value)
    slider.Text:SetText(label)
    slider.Low:SetText(tostring(min))
    slider.High:SetText(tostring(max))
    local valText = slider:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valText:SetPoint("TOP", slider, "BOTTOM", 0, -2)
    valText:SetText(tostring(value))
    slider.valText = valText
    slider:SetScript("OnValueChanged", function(self, val)
        val = math.floor(val / step + 0.5) * step
        self.valText:SetText(string.format(step < 1 and "%.2f" or "%d", val))
    end)
    return slider
end

-- Tiny checkbox: just box + label, no template baggage
local _cbIdx = 0
local function MakeCheck(parent, label, xOff, yOff, checked, onChange)
    _cbIdx = _cbIdx + 1
    local btn = CreateFrame("CheckButton", "OCBTweaksCB".._cbIdx, parent)
    btn:SetSize(18, 18)
    btn:SetPoint("TOPLEFT", xOff, yOff)
    local norm = btn:CreateTexture(nil, "BACKGROUND")
    norm:SetTexture("Interface\\Buttons\\UI-CheckBox-Up") ; norm:SetAllPoints()
    btn:SetNormalTexture(norm)
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
    hl:SetAllPoints() ; hl:SetBlendMode("ADD") ; btn:SetHighlightTexture(hl)
    local chk = btn:CreateTexture(nil, "ARTWORK")
    chk:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    chk:SetAllPoints() ; btn:SetCheckedTexture(chk)
    local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("LEFT", btn, "RIGHT", 4, 0) ; lbl:SetText(label)
    btn:SetChecked(checked)
    btn:SetScript("OnClick", function(self) onChange(self:GetChecked()) end)
    return btn
end

-- A small inline dropdown (no UIDropDownMenuTemplate to keep sizing predictable)
-- maxVisible: cap the visible rows and add a scrollframe (default = show all)
local ddListOpen = nil  -- only one open at a time
local _ddIdx = 0
local function MakeInlineDropdown(parent, opts, curKey, xOff, yOff, w, onChange, maxVisible)
    _ddIdx = _ddIdx + 1
    local ROW_H = 18
    local function LabelFor(k)
        for _, o in ipairs(opts) do if o.key == k then return o.label end end
        return k
    end
    local btn = CreateFrame("Button", "OCBTweaksDD".._ddIdx, parent, "UIPanelButtonTemplate")
    btn:SetPoint("TOPLEFT", xOff, yOff)
    btn:SetSize(w, 20)
    btn:SetText(LabelFor(curKey))
    btn._val = curKey

    local visible   = maxVisible or #opts
    local listH     = visible * ROW_H + 6
    local list = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    list:SetSize(w, listH)
    list:SetFrameStrata("TOOLTIP")
    list:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize = 8,
        insets   = { left=3, right=3, top=3, bottom=3 },
    })
    list:Hide()
    list:SetScript("OnHide", function() if ddListOpen == list then ddListOpen = nil end end)

    -- Scrollframe so the list never goes taller than maxVisible rows
    local sf = CreateFrame("ScrollFrame", nil, list)
    sf:SetPoint("TOPLEFT",     list, "TOPLEFT",      4, -3)
    sf:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT",  -4,  3)
    sf:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(w - 8, #opts * ROW_H)
    sf:SetScrollChild(content)

    local maxScroll = math.max(0, #opts * ROW_H - listH + 6)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        self:SetVerticalScroll(math.max(0, math.min(maxScroll, cur - delta * ROW_H * 3)))
    end)

    for i, opt in ipairs(opts) do
        local row = CreateFrame("Button", nil, content)
        row:SetPoint("TOPLEFT", 0, -(i-1)*ROW_H)
        row:SetSize(w - 8, ROW_H)
        local txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        txt:SetAllPoints() ; txt:SetJustifyH("LEFT") ; txt:SetText("  "..opt.label)
        row:SetScript("OnEnter", function() txt:SetTextColor(1, 0.82, 0) end)
        row:SetScript("OnLeave", function() txt:SetTextColor(1, 1, 1) end)
        local k = opt.key
        row:SetScript("OnClick", function()
            btn:SetText(opt.label) ; btn._val = k
            list:Hide()
            onChange(k)
        end)
    end

    btn:SetScript("OnClick", function()
        if list:IsShown() then
            list:Hide()
        else
            if ddListOpen then ddListOpen:Hide() end
            list:ClearAllPoints()
            list:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)
            sf:SetVerticalScroll(0)
            list:Show()
            ddListOpen = list
        end
    end)
    btn.SetVal = function(self, k)
        self._val = k ; self:SetText(LabelFor(k))
    end
    return btn
end

-- ============================================================
--  FONT LIST  (mirrors main Options.lua approach)
-- ============================================================
local function BuildFontList()
    local list = {
        { key = "DEFAULT",  label = "Kenyan Coffee (default)" },
        { key = "BLIZZARD", label = "Blizzard UI" },
    }
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    if LSM then
        local names = LSM:List(LSM.MediaType.FONT)
        if names then
            table.sort(names)
            for _, name in ipairs(names) do
                local isBuiltin = (name == "Kenyan Coffee" or name == "Blizzard UI"
                    or name == "Friz Quadrata TT")
                if not isBuiltin then
                    list[#list+1] = { key = name, label = name }
                end
            end
        end
    end
    return list
end

-- ============================================================
--  BUILD PANEL
-- ============================================================

local function BuildPanel()
    if not (SCB and SCB.Options and SCB.Options.category) then return end

    local DB = OCBTweaksDB
    local testActive = false

    local panel = CreateFrame("Frame")
    panel.name = "Tweaks"

    -- ── Title ────────────────────────────────────────────────────────────────

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("OCB - Tweaks")

    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText("Per-school bar height, text settings, and position nudges")

    local yOf = -66

    -- ── School selector ───────────────────────────────────────────────────────

    MakeSectionLabel(panel, "-- Select School --", yOf) ; yOf = yOf - 28

    local selectedSchool = "neutral"
    local selectedLabel  = "Neutral"

    local ddLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    ddLabel:SetPoint("TOPLEFT", 20, yOf)
    ddLabel:SetText("School:") ; yOf = yOf - 22

    local ddBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    ddBtn:SetPoint("TOPLEFT", 20, yOf)
    ddBtn:SetSize(190, 22)
    ddBtn:SetText(selectedLabel)

    local ROW_H   = 20
    local VISIBLE = 10
    local listH   = VISIBLE * ROW_H + 6

    local ddList = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    ddList:SetSize(190, listH)
    ddList:SetFrameStrata("TOOLTIP")
    ddList:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize = 8, insets = { left=3, right=3, top=3, bottom=3 },
    })
    ddList:Hide()

    local sf = CreateFrame("ScrollFrame", nil, ddList)
    sf:SetPoint("TOPLEFT",     ddList, "TOPLEFT",      4, -3)
    sf:SetPoint("BOTTOMRIGHT", ddList, "BOTTOMRIGHT", -4,  3)
    sf:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(182, #SCHOOL_KEYS * ROW_H)
    sf:SetScrollChild(content)

    local maxScroll = math.max(0, #SCHOOL_KEYS * ROW_H - listH + 6)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        self:SetVerticalScroll(math.max(0, math.min(maxScroll, cur - delta * ROW_H * 2)))
    end)

    -- Forward-declare so school rows can call them
    local SyncAllToSchool, LiveApply

    for i, entry in ipairs(SCHOOL_KEYS) do
        local row = CreateFrame("Button", nil, content)
        row:SetPoint("TOPLEFT", 0, -(i-1) * ROW_H)
        row:SetSize(182, ROW_H)
        local rowText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rowText:SetAllPoints(row) ; rowText:SetJustifyH("LEFT")
        rowText:SetText("  " .. entry.label)
        row:SetScript("OnEnter", function() rowText:SetTextColor(1, 0.82, 0) end)
        row:SetScript("OnLeave", function() rowText:SetTextColor(1,  1,   1) end)
        row:SetScript("OnClick", function()
            selectedSchool = entry.key
            selectedLabel  = entry.label
            ddBtn:SetText(selectedLabel)
            ddList:Hide()
            SyncAllToSchool(selectedSchool)
            if testActive then StartTest() end
        end)
    end

    ddBtn:SetScript("OnClick", function()
        if ddList:IsShown() then ddList:Hide()
        else
            ddList:ClearAllPoints()
            ddList:SetPoint("TOPLEFT", ddBtn, "BOTTOMLEFT", 0, -2)
            sf:SetVerticalScroll(0)
            ddList:Show()
        end
    end)

    yOf = yOf - 30

    -- ── Bar Height ────────────────────────────────────────────────────────────

    MakeSectionLabel(panel, "-- Bar Height --", yOf) ; yOf = yOf - 28

    local defaultH = SCB.Config:Get("barHeight") or 200
    local heightSl = MakeSlider(panel, "Height Override", 20, yOf, 40, 600, 5, defaultH, 260)
    heightSl:SetScript("OnMouseUp", function(self)
        local v = math.floor(self:GetValue() / 5 + 0.5) * 5
        DB.schoolBarHeights[selectedSchool] = v
        OCBTweaks.ApplySchoolHeight(selectedSchool)
        panel:UpdateHeightIndicator()
        if testActive then LiveApply() end
    end)
    panel.heightSl = heightSl ; yOf = yOf - 38

    local heightIndicator = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    heightIndicator:SetPoint("TOPLEFT", 22, yOf)
    panel.heightIndicator = heightIndicator ; yOf = yOf - 26

    function panel:UpdateHeightIndicator()
        local h   = DB.schoolBarHeights[selectedSchool]
        local def = SCB.Config:Get("barHeight") or 200
        if h and h > 0 then
            self.heightIndicator:SetText(string.format(
                "|cff00FF80Override active: %d px|r  (OCB default: %d px)", h, def))
        else
            self.heightIndicator:SetText(string.format(
                "|cffAAAAAA No override — using OCB default (%d px)|r", def))
        end
    end
    panel:UpdateHeightIndicator()

    -- ── Per-school Text Settings ──────────────────────────────────────────────

    MakeSectionLabel(panel, "-- Text Settings --", yOf) ; yOf = yOf - 24

    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 20, yOf)
    hint:SetText("|cffAAAAFF Check to override for this school.|r  Unchecked = use OCB global.")
    yOf = yOf - 22

    local function GlobalVal(key) return SCB.Config:Get(key) end

    panel.textWidgets = {}
    local tw = panel.textWidgets
    local FONT_LIST = BuildFontList()
    local COL1, COL2 = 20, 320
    local rowH = 28
    local BOOL_OPTS = { { key="yes", label="Enabled" }, { key="no", label="Disabled" } }

    -- ── Font face ─────────────────────────────────────────────

    tw.cbFont = MakeCheck(panel, "Font:", COL1, yOf, false, function(on)
        tw.fontDrop:SetEnabled(on) ; tw.fontDrop:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.fontFace = on and tw.fontDrop._val or nil
        if testActive then LiveApply() end
    end)
    tw.fontDrop = MakeInlineDropdown(panel, FONT_LIST,
        GlobalVal("fontFace") or "DEFAULT", COL1 + 56, yOf, 230,
        function(k)
            OCBTweaks.GetSchoolSettings(selectedSchool).fontFace = k
            if testActive then LiveApply() end
        end, 10)
    tw.fontDrop:SetEnabled(false) ; tw.fontDrop:SetAlpha(0.4)
    yOf = yOf - rowH

    -- ── Outline  +  Centered ──────────────────────────────────

    tw.cbOutline = MakeCheck(panel, "Outline:", COL1, yOf, false, function(on)
        tw.outlineDrop:SetEnabled(on) ; tw.outlineDrop:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.textOutline = on and (tw.outlineDrop._val == "yes") or nil
        if testActive then LiveApply() end
    end)
    tw.outlineDrop = MakeInlineDropdown(panel, BOOL_OPTS,
        (GlobalVal("textOutline") and "yes" or "no"), COL1 + 70, yOf, 120,
        function(k)
            OCBTweaks.GetSchoolSettings(selectedSchool).textOutline = (k == "yes")
            if testActive then LiveApply() end
        end)
    tw.outlineDrop:SetEnabled(false) ; tw.outlineDrop:SetAlpha(0.4)

    tw.cbCentered = MakeCheck(panel, "Centered layout:", COL2, yOf, false, function(on)
        tw.centeredDrop:SetEnabled(on) ; tw.centeredDrop:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.textCentered = on and (tw.centeredDrop._val == "yes") or nil
        if testActive then LiveApply() end
    end)
    tw.centeredDrop = MakeInlineDropdown(panel, BOOL_OPTS,
        (GlobalVal("textCentered") and "yes" or "no"), COL2 + 118, yOf, 120,
        function(k)
            OCBTweaks.GetSchoolSettings(selectedSchool).textCentered = (k == "yes")
            if testActive then LiveApply() end
        end)
    tw.centeredDrop:SetEnabled(false) ; tw.centeredDrop:SetAlpha(0.4)
    yOf = yOf - rowH

    -- ── Name size  +  Name align ──────────────────────────────

    tw.cbNameSize = MakeCheck(panel, "Name size:", COL1, yOf, false, function(on)
        tw.nameSizeSl:SetEnabled(on) ; tw.nameSizeSl:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.textNameSize = on and math.floor(tw.nameSizeSl:GetValue()) or nil
        if testActive then LiveApply() end
    end)
    tw.nameSizeSl = MakeSlider(panel, "", COL1 + 82, yOf, 8, 32, 1,
        GlobalVal("textNameSize") or 13, 140)
    tw.nameSizeSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolSettings(selectedSchool).textNameSize = math.floor(self:GetValue())
        if testActive then LiveApply() end
    end)
    tw.nameSizeSl:SetEnabled(false) ; tw.nameSizeSl:SetAlpha(0.4)

    tw.cbNameAlign = MakeCheck(panel, "Name align:", COL2, yOf, false, function(on)
        tw.nameAlignDrop:SetEnabled(on) ; tw.nameAlignDrop:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.textNameAlign = on and tw.nameAlignDrop._val or nil
        if testActive then LiveApply() end
    end)
    tw.nameAlignDrop = MakeInlineDropdown(panel, ALIGN_OPTS,
        GlobalVal("textNameAlign") or "LEFT", COL2 + 86, yOf, 100,
        function(k)
            OCBTweaks.GetSchoolSettings(selectedSchool).textNameAlign = k
            if testActive then LiveApply() end
        end)
    tw.nameAlignDrop:SetEnabled(false) ; tw.nameAlignDrop:SetAlpha(0.4)
    yOf = yOf - rowH

    -- ── Timer size  +  Timer align ────────────────────────────

    tw.cbTimerSize = MakeCheck(panel, "Timer size:", COL1, yOf, false, function(on)
        tw.timerSizeSl:SetEnabled(on) ; tw.timerSizeSl:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.textTimerSize = on and math.floor(tw.timerSizeSl:GetValue()) or nil
        if testActive then LiveApply() end
    end)
    tw.timerSizeSl = MakeSlider(panel, "", COL1 + 82, yOf, 8, 32, 1,
        GlobalVal("textTimerSize") or 13, 140)
    tw.timerSizeSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolSettings(selectedSchool).textTimerSize = math.floor(self:GetValue())
        if testActive then LiveApply() end
    end)
    tw.timerSizeSl:SetEnabled(false) ; tw.timerSizeSl:SetAlpha(0.4)

    tw.cbTimerAlign = MakeCheck(panel, "Timer align:", COL2, yOf, false, function(on)
        tw.timerAlignDrop:SetEnabled(on) ; tw.timerAlignDrop:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.textTimerAlign = on and tw.timerAlignDrop._val or nil
        if testActive then LiveApply() end
    end)
    tw.timerAlignDrop = MakeInlineDropdown(panel, ALIGN_OPTS,
        GlobalVal("textTimerAlign") or "RIGHT", COL2 + 90, yOf, 100,
        function(k)
            OCBTweaks.GetSchoolSettings(selectedSchool).textTimerAlign = k
            if testActive then LiveApply() end
        end)
    tw.timerAlignDrop:SetEnabled(false) ; tw.timerAlignDrop:SetAlpha(0.4)
    yOf = yOf - rowH

    -- ── Name colour  +  Timer colour ─────────────────────────

    tw.cbNameColor = MakeCheck(panel, "Name color:", COL1, yOf, false, function(on)
        tw.nameColorDrop:SetEnabled(on) ; tw.nameColorDrop:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.textNameColor = on and tw.nameColorDrop._val or nil
        if testActive then LiveApply() end
    end)
    tw.nameColorDrop = MakeInlineDropdown(panel, COLOR_OPTS,
        GlobalVal("textNameColor") or "white", COL1 + 86, yOf, 140,
        function(k)
            OCBTweaks.GetSchoolSettings(selectedSchool).textNameColor = k
            if testActive then LiveApply() end
        end)
    tw.nameColorDrop:SetEnabled(false) ; tw.nameColorDrop:SetAlpha(0.4)

    tw.cbTimerColor = MakeCheck(panel, "Timer color:", COL2, yOf, false, function(on)
        tw.timerColorDrop:SetEnabled(on) ; tw.timerColorDrop:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        s.textTimerColor = on and tw.timerColorDrop._val or nil
        if testActive then LiveApply() end
    end)
    tw.timerColorDrop = MakeInlineDropdown(panel, COLOR_OPTS,
        GlobalVal("textTimerColor") or "white", COL2 + 90, yOf, 140,
        function(k)
            OCBTweaks.GetSchoolSettings(selectedSchool).textTimerColor = k
            if testActive then LiveApply() end
        end)
    tw.timerColorDrop:SetEnabled(false) ; tw.timerColorDrop:SetAlpha(0.4)
    yOf = yOf - rowH

    -- ── Custom colour hex ─────────────────────────────────────

    tw.cbCustomColor = MakeCheck(panel, "Custom color (hex):", COL1, yOf, false, function(on)
        tw.hexBox:SetEnabled(on) ; tw.hexBox:SetAlpha(on and 1 or 0.4)
        tw.hexPreview:SetAlpha(on and 1 or 0.4)
        local s = OCBTweaks.GetSchoolSettings(selectedSchool)
        if on then
            s.textCustomColor = { r=tw.hexBox._r or 1, g=tw.hexBox._g or 1, b=tw.hexBox._b or 1 }
        else
            s.textCustomColor = nil
        end
        if testActive then LiveApply() end
    end)

    local hexBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    hexBox:SetPoint("TOPLEFT", COL1 + 148, yOf + 2)
    hexBox:SetSize(80, 18)
    hexBox:SetAutoFocus(false) ; hexBox:SetMaxLetters(7) ; hexBox:SetText("#FFFFFF")
    hexBox._r, hexBox._g, hexBox._b = 1, 1, 1
    hexBox:SetEnabled(false) ; hexBox:SetAlpha(0.4)
    tw.hexBox = hexBox

    local hexPreview = panel:CreateTexture(nil, "OVERLAY")
    hexPreview:SetPoint("LEFT", hexBox, "RIGHT", 6, 0)
    hexPreview:SetSize(16, 16)
    hexPreview:SetTexture("Interface\\Buttons\\WHITE8X8")
    hexPreview:SetVertexColor(1, 1, 1) ; hexPreview:SetAlpha(0.4)
    tw.hexPreview = hexPreview

    local function HexToRGB(hex)
        hex = hex:gsub("^#", "")
        if #hex == 6 then
            local r = tonumber(hex:sub(1,2), 16)
            local g = tonumber(hex:sub(3,4), 16)
            local b = tonumber(hex:sub(5,6), 16)
            if r and g and b then return r/255, g/255, b/255 end
        end
    end

    local function CommitHex(self)
        self:ClearFocus()
        local r, g, b = HexToRGB(self:GetText())
        if r then
            self._r, self._g, self._b = r, g, b
            hexPreview:SetVertexColor(r, g, b)
            OCBTweaks.GetSchoolSettings(selectedSchool).textCustomColor = {r=r, g=g, b=b}
            if testActive then LiveApply() end
        end
    end
    hexBox:SetScript("OnEnterPressed", CommitHex)
    hexBox:SetScript("OnTabPressed",   CommitHex)
    yOf = yOf - rowH

    -- ── Text Position Nudges ──────────────────────────────────────────────────

    MakeSectionLabel(panel, "-- Text Position Nudge --", yOf) ; yOf = yOf - 26

    local nameXSl = MakeSlider(panel, "Name X", COL1,       yOf, -50, 50, 1, 0, 200)
    local nameYSl = MakeSlider(panel, "Name Y", COL1 + 220, yOf, -50, 50, 1, 0, 200)
    nameXSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolOffsets(selectedSchool).nameOffX = math.floor(self:GetValue() + 0.5)
        if testActive then LiveApply() end
    end)
    nameYSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolOffsets(selectedSchool).nameOffY = math.floor(self:GetValue() + 0.5)
        if testActive then LiveApply() end
    end)
    panel.nameXSl = nameXSl ; panel.nameYSl = nameYSl ; yOf = yOf - 52

    local timerXSl = MakeSlider(panel, "Timer X", COL1,       yOf, -50, 50, 1, 0, 200)
    local timerYSl = MakeSlider(panel, "Timer Y", COL1 + 220, yOf, -50, 50, 1, 0, 200)
    timerXSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolOffsets(selectedSchool).timerOffX = math.floor(self:GetValue() + 0.5)
        if testActive then LiveApply() end
    end)
    timerYSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolOffsets(selectedSchool).timerOffY = math.floor(self:GetValue() + 0.5)
        if testActive then LiveApply() end
    end)
    panel.timerXSl = timerXSl ; panel.timerYSl = timerYSl

    -- ── Live-apply and sync helpers ───────────────────────────────────────────

    LiveApply = function()
        if SCB and SCB.Bar then OCBTweaks.Apply() end
    end

    SyncAllToSchool = function(sk)
        -- Height
        local h = DB.schoolBarHeights[sk]
        panel.heightSl:SetValue(h and h > 0 and h or (SCB.Config:Get("barHeight") or 200))
        panel:UpdateHeightIndicator()

        -- Nudges
        local off = OCBTweaks.GetSchoolOffsets(sk)
        panel.nameXSl:SetValue(off.nameOffX)
        panel.nameYSl:SetValue(off.nameOffY)
        panel.timerXSl:SetValue(off.timerOffX)
        panel.timerYSl:SetValue(off.timerOffY)

        -- Text setting overrides (nil = unchecked/use global)
        local s = OCBTweaks.GetSchoolSettings(sk)

        local function Sync(cb, widget, key, fallback, boolMode)
            local on = s[key] ~= nil
            cb:SetChecked(on)
            local val = s[key] ~= nil and s[key] or (GlobalVal(key) ~= nil and GlobalVal(key) or fallback)
            if boolMode then
                widget:SetVal(val and "yes" or "no")
            elseif widget.SetVal then
                widget:SetVal(val)
            elseif widget.SetValue then
                widget:SetValue(val)
            end
            widget:SetEnabled(on) ; widget:SetAlpha(on and 1 or 0.4)
        end

        Sync(tw.cbFont,       tw.fontDrop,       "fontFace",      "DEFAULT")
        Sync(tw.cbOutline,    tw.outlineDrop,    "textOutline",   false,  true)
        Sync(tw.cbCentered,   tw.centeredDrop,   "textCentered",  false,  true)
        Sync(tw.cbNameSize,   tw.nameSizeSl,     "textNameSize",  13)
        Sync(tw.cbNameAlign,  tw.nameAlignDrop,  "textNameAlign", "LEFT")
        Sync(tw.cbTimerSize,  tw.timerSizeSl,    "textTimerSize", 13)
        Sync(tw.cbTimerAlign, tw.timerAlignDrop, "textTimerAlign","RIGHT")
        Sync(tw.cbNameColor,  tw.nameColorDrop,  "textNameColor", "white")
        Sync(tw.cbTimerColor, tw.timerColorDrop, "textTimerColor","white")

        -- Custom color (table value, special handling)
        local custOn = s.textCustomColor ~= nil
        tw.cbCustomColor:SetChecked(custOn)
        tw.hexBox:SetEnabled(custOn) ; tw.hexBox:SetAlpha(custOn and 1 or 0.4)
        tw.hexPreview:SetAlpha(custOn and 1 or 0.4)
        local col = s.textCustomColor or GlobalVal("textCustomColor") or {r=1,g=1,b=1}
        tw.hexBox._r, tw.hexBox._g, tw.hexBox._b = col.r, col.g, col.b
        tw.hexBox:SetText(string.format("#%02X%02X%02X",
            math.floor(col.r*255+0.5), math.floor(col.g*255+0.5), math.floor(col.b*255+0.5)))
        tw.hexPreview:SetVertexColor(col.r, col.g, col.b)
    end

    -- ── Sync on panel open ────────────────────────────────────────────────────

    panel:SetScript("OnShow", function()
        SyncAllToSchool(selectedSchool)
    end)

    -- ── Bottom buttons ────────────────────────────────────────────────────────

    local testBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    testBtn:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -14, 4)
    testBtn:SetSize(130, 24)
    testBtn:SetText("Start Test Cast")

    local testLoopTicker = nil   -- C_Timer ticker handle

    local function StopTest()
        testActive = false
        testBtn:SetText("Start Test Cast")
        if testLoopTicker then testLoopTicker:Cancel() ; testLoopTicker = nil end
        if SCB and SCB.Bar then SCB.Bar:StopCast(true) end
    end
    local function StartTest()
        testActive = true
        testBtn:SetText("Stop Test Cast")
        if SCB and SCB.Bar then
            SCB.Bar:StartCast(selectedLabel .. " - Test", 5, selectedSchool, false, false)
        end
        -- Poll every ~0.2 s; restart as soon as the bar goes idle
        if testLoopTicker then testLoopTicker:Cancel() end
        testLoopTicker = C_Timer.NewTicker(0.2, function()
            if not testActive then return end
            if SCB and SCB.Bar and not SCB.Bar.isActive then
                SCB.Bar:StartCast(selectedLabel .. " - Test", 5, selectedSchool, false, false)
            end
        end)
    end
    testBtn:SetScript("OnClick", function()
        if testActive then StopTest() else StartTest() end
    end)
    panel:HookScript("OnHide", function()
        if testActive then StopTest() end
    end)

    local rstBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    rstBtn:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 14, 4)
    rstBtn:SetSize(150, 24)
    rstBtn:SetText("Reset Text Offsets")
    rstBtn:SetScript("OnClick", function()
        OCBTweaks.ResetTextOffsets(selectedSchool)
        SyncAllToSchool(selectedSchool)
        if testActive then LiveApply() end
    end)

    local clearSettBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    clearSettBtn:SetPoint("BOTTOMLEFT", rstBtn, "BOTTOMRIGHT", 6, 0)
    clearSettBtn:SetSize(160, 24)
    clearSettBtn:SetText("Clear Text Settings")
    clearSettBtn:SetScript("OnClick", function()
        OCBTweaks.ResetTextSettings(selectedSchool)
        SyncAllToSchool(selectedSchool)
        if testActive then LiveApply() end
    end)

    local clearHBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    clearHBtn:SetPoint("BOTTOMLEFT", clearSettBtn, "BOTTOMRIGHT", 6, 0)
    clearHBtn:SetSize(150, 24)
    clearHBtn:SetText("Clear Height Override")
    clearHBtn:SetScript("OnClick", function()
        OCBTweaks.ResetSchoolHeight(selectedSchool)
        panel.heightSl:SetValue(SCB.Config:Get("barHeight") or 200)
        panel:UpdateHeightIndicator()
        if testActive then LiveApply() end
    end)

    -- ── Register as sub-panel under the main OCB category ────────────────────

    if Settings and Settings.RegisterCanvasLayoutSubcategory then
        local subcat = Settings.RegisterCanvasLayoutSubcategory(
            SCB.Options.category, panel, panel.name)
        Settings.RegisterAddOnCategory(subcat)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

-- ============================================================
--  INIT — defer until PLAYER_LOGIN so SCB.Options.category exists
-- ============================================================

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        BuildPanel()
    end
end)