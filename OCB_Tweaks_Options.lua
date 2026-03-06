-- ============================================================
--  OCB_Tweaks — Options sub-panel
--
--  Registers a child panel under "Opulent Casting Bars" in the
--  WoW Settings screen.
--  • Per-school bar height overrides
--  • X/Y text nudges for spell-name and cast-timer
-- ============================================================

-- All OCB school keys, sorted for display.
local SCHOOL_KEYS = {
    { key = "neutral",   label = "Neutral" },
    { key = "neutral2",  label = "Neutral 2" },
    { key = "neutral3",  label = "Neutral 3" },
    { key = "arcane",    label = "Arcane" },
    { key = "bronze",    label = "Bronze" },
    { key = "chaos",     label = "Chaos" },
    { key = "earth",     label = "Earth" },
    { key = "felfire",   label = "Felfire" },
    { key = "fire",      label = "Fire" },
    { key = "fishing",   label = "Fishing" },
    { key = "frost",     label = "Frost" },
    { key = "frostfire", label = "Frostfire" },
    { key = "herbalism", label = "Herbalism" },
    { key = "holy",      label = "Holy" },
    { key = "horde",     label = "Horde" },
    { key = "lava",      label = "Lava" },
    { key = "mining",    label = "Mining" },
    { key = "moon",      label = "Moon" },
    { key = "nature",    label = "Nature" },
    { key = "shadow",    label = "Shadow" },
    { key = "thunder",   label = "Thunder" },
    { key = "void",      label = "Void" },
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

-- ============================================================
--  BUILD PANEL
-- ============================================================

local function BuildPanel()
    if not (SCB and SCB.Options and SCB.Options.category) then return end

    local DB = OCBTweaksDB

    local panel = CreateFrame("Frame")
    panel.name = "Tweaks"

    -- ── Title ────────────────────────────────────────────────────────────────

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("OCB - Tweaks")

    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText("Per-school bar height overrides and text position nudges")

    local yOf = -66

    -- ── Bar Height Per School ─────────────────────────────────────────────────

    MakeSectionLabel(panel, "-- Bar Height Per School --", yOf) ; yOf = yOf - 30

    -- Dropdown state
    local selectedSchool = "neutral"
    local selectedLabel  = "Neutral"

    local ddLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    ddLabel:SetPoint("TOPLEFT", 20, yOf)
    ddLabel:SetText("School:") ; yOf = yOf - 22

    -- Dropdown button (plain ASCII label, no unicode)
    local ddBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    ddBtn:SetPoint("TOPLEFT", 20, yOf)
    ddBtn:SetSize(190, 22)
    ddBtn:SetText(selectedLabel)

    -- Scrollable dropdown list
    local ROW_H    = 20
    local VISIBLE  = 10   -- rows visible at once; scroll for the rest
    local listH    = VISIBLE * ROW_H + 6

    -- Outer frame (backdrop + clip)
    local ddList = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    ddList:SetSize(190, listH)
    ddList:SetFrameStrata("TOOLTIP")
    ddList:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize = 8,
        insets   = { left=3, right=3, top=3, bottom=3 },
    })
    ddList:Hide()

    -- ScrollFrame inside ddList
    local sf = CreateFrame("ScrollFrame", nil, ddList)
    sf:SetPoint("TOPLEFT",     ddList, "TOPLEFT",     4,  -3)
    sf:SetPoint("BOTTOMRIGHT", ddList, "BOTTOMRIGHT", -4,  3)
    sf:EnableMouseWheel(true)

    -- Scroll child (tall enough for all rows)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(182, #SCHOOL_KEYS * ROW_H)
    sf:SetScrollChild(content)

    local maxScroll = math.max(0, #SCHOOL_KEYS * ROW_H - listH + 6)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        self:SetVerticalScroll(math.max(0, math.min(maxScroll, cur - delta * ROW_H * 2)))
    end)

    for i, entry in ipairs(SCHOOL_KEYS) do
        local row = CreateFrame("Button", nil, content)
        row:SetPoint("TOPLEFT", 0, -(i-1) * ROW_H)
        row:SetSize(182, ROW_H)
        local rowText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rowText:SetAllPoints(row)
        rowText:SetJustifyH("LEFT")
        rowText:SetText("  " .. entry.label)
        row:SetScript("OnEnter", function() rowText:SetTextColor(1, 0.82, 0) end)
        row:SetScript("OnLeave", function() rowText:SetTextColor(1,  1,   1) end)
        row:SetScript("OnClick", function()
            selectedSchool = entry.key
            selectedLabel  = entry.label
            ddBtn:SetText(selectedLabel)
            ddList:Hide()
            -- Sync height slider
            local h = DB.schoolBarHeights[selectedSchool]
            panel.heightSl:SetValue(h and h > 0 and h or (SCB.Config:Get("barHeight") or 200))
            panel:UpdateHeightIndicator()
            -- Sync text offset sliders
            local off = OCBTweaks.GetSchoolOffsets(selectedSchool)
            panel.nameXSl:SetValue(off.nameOffX)
            panel.nameYSl:SetValue(off.nameOffY)
            panel.timerXSl:SetValue(off.timerOffX)
            panel.timerYSl:SetValue(off.timerOffY)
        end)
    end

    ddBtn:SetScript("OnClick", function()
        if ddList:IsShown() then
            ddList:Hide()
        else
            ddList:ClearAllPoints()
            ddList:SetPoint("TOPLEFT", ddBtn, "BOTTOMLEFT", 0, -2)
            sf:SetVerticalScroll(0)
            ddList:Show()
        end
    end)

    yOf = yOf - 30

    local defaultH  = SCB.Config:Get("barHeight") or 200
    local heightSl  = MakeSlider(panel, "Height Override", 20, yOf, 40, 600, 5, defaultH, 260)
    heightSl:SetScript("OnMouseUp", function(self)
        local v = math.floor(self:GetValue() / 5 + 0.5) * 5
        DB.schoolBarHeights[selectedSchool] = v
        OCBTweaks.ApplySchoolHeight(selectedSchool)
        panel:UpdateHeightIndicator()
    end)
    panel.heightSl = heightSl ; yOf = yOf - 38

    -- Status line showing whether an override is active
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

    -- ── Spell Name Text Nudge ─────────────────────────────────────────────────

    MakeSectionLabel(panel, "-- Spell Name Text Nudge --", yOf) ; yOf = yOf - 26

    local nameXSl = MakeSlider(panel, "Name X Offset", 20, yOf, -30, 30, 1, 0, 220)
    nameXSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolOffsets(selectedSchool).nameOffX = self:GetValue()
        OCBTweaks.Apply()
    end)
    panel.nameXSl = nameXSl ; yOf = yOf - 50

    local nameYSl = MakeSlider(panel, "Name Y Offset", 20, yOf, -30, 30, 1, 0, 220)
    nameYSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolOffsets(selectedSchool).nameOffY = self:GetValue()
        OCBTweaks.Apply()
    end)
    panel.nameYSl = nameYSl ; yOf = yOf - 60

    -- ── Cast Timer Text Nudge ─────────────────────────────────────────────────

    MakeSectionLabel(panel, "-- Cast Timer Text Nudge --", yOf) ; yOf = yOf - 26

    local timerXSl = MakeSlider(panel, "Timer X Offset", 20, yOf, -30, 30, 1, 0, 220)
    timerXSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolOffsets(selectedSchool).timerOffX = self:GetValue()
        OCBTweaks.Apply()
    end)
    panel.timerXSl = timerXSl ; yOf = yOf - 50

    local timerYSl = MakeSlider(panel, "Timer Y Offset", 20, yOf, -30, 30, 1, 0, 220)
    timerYSl:SetScript("OnMouseUp", function(self)
        OCBTweaks.GetSchoolOffsets(selectedSchool).timerOffY = self:GetValue()
        OCBTweaks.Apply()
    end)
    panel.timerYSl = timerYSl

    -- ── Sync on open ─────────────────────────────────────────────────────────

    panel:SetScript("OnShow", function()
        local off = OCBTweaks.GetSchoolOffsets(selectedSchool)
        panel.nameXSl:SetValue(off.nameOffX)
        panel.nameYSl:SetValue(off.nameOffY)
        panel.timerXSl:SetValue(off.timerOffX)
        panel.timerYSl:SetValue(off.timerOffY)
        local h = DB.schoolBarHeights[selectedSchool]
        panel.heightSl:SetValue(h and h > 0 and h or (SCB.Config:Get("barHeight") or 200))
        panel:UpdateHeightIndicator()
    end)

    -- ── Bottom buttons ────────────────────────────────────────────────────────

    local rstBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    rstBtn:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 14, 4)
    rstBtn:SetSize(170, 24)
    rstBtn:SetText("Reset Text Offsets")
    rstBtn:SetScript("OnClick", function()
        OCBTweaks.ResetTextOffsets(selectedSchool)
        local off = OCBTweaks.GetSchoolOffsets(selectedSchool)
        panel.nameXSl:SetValue(off.nameOffX)
        panel.nameYSl:SetValue(off.nameOffY)
        panel.timerXSl:SetValue(off.timerOffX)
        panel.timerYSl:SetValue(off.timerOffY)
    end)

    local clearBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    clearBtn:SetPoint("BOTTOMLEFT", rstBtn, "BOTTOMRIGHT", 6, 0)
    clearBtn:SetSize(165, 24)
    clearBtn:SetText("Clear Height Override")
    clearBtn:SetScript("OnClick", function()
        OCBTweaks.ResetSchoolHeight(selectedSchool)
        panel.heightSl:SetValue(SCB.Config:Get("barHeight") or 200)
        panel:UpdateHeightIndicator()
    end)

    local testBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    testBtn:SetPoint("BOTTOMLEFT", clearBtn, "BOTTOMRIGHT", 6, 0)
    testBtn:SetSize(100, 24)
    testBtn:SetText("Test Cast")
    testBtn:SetScript("OnClick", function()
        if SCB and SCB.Bar then
            SCB.Bar:StartCast(selectedLabel .. " - Test", 3, selectedSchool, false, false)
        end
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