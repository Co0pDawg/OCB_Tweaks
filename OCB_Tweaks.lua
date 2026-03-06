-- OCB_Tweaks.lua
-- Hooks SCB.Bar to apply per-school bar height overrides and extra
-- X/Y text nudges on the main Opulent Casting Bars bar.

OCBTweaksDB = OCBTweaksDB or {}

OCBTweaks = {}
local DB

local DEFAULTS = {
    schoolBarHeights  = {},  -- [schoolKey] = height override
    schoolTextOffsets = {},  -- [schoolKey] = { nameOffX, nameOffY, timerOffX, timerOffY }
}

-- ---------------------------------------------------------------------------
-- Internal helpers
-- ---------------------------------------------------------------------------

local function InitDB()
    DB = OCBTweaksDB
    for k, v in pairs(DEFAULTS) do
        if DB[k] == nil then
            DB[k] = {}
        end
    end
end

-- Returns the text-offset sub-table for a school, creating it if needed.
local function GetOffsets(schoolKey)
    if not DB.schoolTextOffsets[schoolKey] then
        DB.schoolTextOffsets[schoolKey] = { nameOffX=0, nameOffY=0, timerOffX=0, timerOffY=0 }
    end
    return DB.schoolTextOffsets[schoolKey]
end

local function ShiftFontString(fs, dx, dy)
    if not fs then return end
    local point, relativeTo, relativePoint, x, y = fs:GetPoint(1)
    if point then
        fs:ClearAllPoints()
        fs:SetPoint(point, relativeTo, relativePoint, x + dx, y + dy)
    end
end

-- ---------------------------------------------------------------------------
-- Public API
-- ---------------------------------------------------------------------------

-- Re-apply text positions after changing DB offset values.
function OCBTweaks.Apply()
    if SCB and SCB.Bar and SCB.Bar.ApplyTextPrefs then
        SCB.Bar:ApplyTextPrefs()
    end
end

-- Return current offsets for schoolKey (read-only, all keys guaranteed present).
function OCBTweaks.GetSchoolOffsets(schoolKey)
    return GetOffsets(schoolKey)
end

-- Resize the bar to the override height for schoolKey, or the OCB global height.
function OCBTweaks.ApplySchoolHeight(schoolKey)
    if not (SCB and SCB.Bar and SCB.Bar.frame) then return end
    local h = DB.schoolBarHeights and DB.schoolBarHeights[schoolKey]
    local target = (h and h > 0) and h or (SCB.Config:Get("barHeight") or 200)
    local frame = SCB.Bar.frame

    -- Resize symmetrically around the visual center regardless of the
    -- saved drag anchor (which could be TOPLEFT, BOTTOM, etc.).
    local cx, cy = frame:GetCenter()
    if cx and cy then
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
    end
    frame:SetHeight(target)

    -- Keep the particle container in sync so effects don't clip.
    if SCB.Bar.particleContainer then
        local w = frame:GetWidth()
        SCB.Bar.particleContainer:SetSize(w + 120, target + 120)
    end

    -- Re-apply text prefs so positions are recalculated for the new height.
    if SCB.Bar.isActive or SCB.Bar.isFading then
        SCB.Bar:ApplyTextPrefs()
    end
end

-- Reset text offsets for a school to zero and re-apply.
function OCBTweaks.ResetTextOffsets(schoolKey)
    DB.schoolTextOffsets[schoolKey] = { nameOffX=0, nameOffY=0, timerOffX=0, timerOffY=0 }
    OCBTweaks.Apply()
end

-- Clear the height override for schoolKey (or all schools when nil).
function OCBTweaks.ResetSchoolHeight(schoolKey)
    if schoolKey then
        DB.schoolBarHeights[schoolKey] = nil
    else
        DB.schoolBarHeights = {}
    end
    -- Immediately restore the active bar if it matches.
    if SCB and SCB.Bar and SCB.Bar.currentSchoolKey then
        OCBTweaks.ApplySchoolHeight(SCB.Bar.currentSchoolKey)
    end
end

-- ---------------------------------------------------------------------------
-- Hook installation
-- ---------------------------------------------------------------------------

local function InstallHooks()
    -- Text offset nudge: runs after ApplyTextPrefs repositions everything.
    local origApply = SCB.Bar.ApplyTextPrefs
    SCB.Bar.ApplyTextPrefs = function(self)
        origApply(self)
        local sk  = self.currentSchoolKey or "neutral"
        local off = GetOffsets(sk)
        ShiftFontString(self.spellNameText, off.nameOffX,  off.nameOffY)
        ShiftFontString(self.castTimerText, off.timerOffX, off.timerOffY)
    end

    -- Bar height: resize the wrapper after StartCast sets up the school.
    local origStartCast = SCB.Bar.StartCast
    SCB.Bar.StartCast = function(self, spellName, duration, schoolKey, isChannel, isEmpower)
        origStartCast(self, spellName, duration, schoolKey, isChannel, isEmpower)
        OCBTweaks.ApplySchoolHeight(schoolKey or "neutral")
    end
end

-- ---------------------------------------------------------------------------
-- Initialisation
-- ---------------------------------------------------------------------------

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        InitDB()
        InstallHooks()
    end
end)
