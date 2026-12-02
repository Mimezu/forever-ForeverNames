local _, A = ...
-- Your target's enemy plate, on Blizzard's own plates (we only add to them):
--  * Swing mark: crossed swords in a small framed tile right of the health
--    bar (after the level badge when there is one) while you auto-attack
--    it (warm gold), ember red when the game says the swing fails (facing,
--    range), grey when it stopped mid-fight (target died, switched). Gamepad players often
--    cannot tell whether melee is running.
--  * Target boost: Blizzard marks the target with a thin border
--    (UI-HUD-Nameplates-Selected) and a slightly darker bar on the others.
--    We lay the same border again, added on top (brighter, same shape), and
--    raise nameplateSelectedScale a little. No new style.
-- Event-driven, no OnUpdate.
A.defaults.swingMark = false
A.defaults.targetBoost = true

local GLYPH = "Interface\\AddOns\\ForeverNames\\Media\\Glyphs\\swords"
local BORDER_ATLAS = "UI-HUD-Nameplates-Selected"
local BOOST_SCALE = "1.15"
local FAIL_TIME = 2 -- seconds a failed swing keeps the mark red
local TILE = 18 -- swords tile size when no level badge sets it
local RIM = {0.42, 0.42, 0.42}
local GOLD, EMBER, GREY = {1.00, 0.82, 0.35}, {1.00, 0.34, 0.12}, {0.62, 0.62, 0.62}

local function Public(value) return not issecretvalue or not issecretvalue(value) end
local function Call(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end

local swinging = false   -- auto-attack on
local swungThisFight = false -- casters never see the grey mark
local failedAt = nil     -- last "facing wrong way" / "too far" while swinging
local marks = {}         -- plate -> our frame
local shownOn = nil      -- plate with our marks now

local function Enabled(key)
    local db = A.db
    return db and db.enabled and db[key] or false
end

local function Mark(plate)
    local mark = marks[plate]
    if mark then return mark end
    mark = CreateFrame("Frame", nil, plate)
    mark:EnableMouse(false)
    mark:SetAllPoints(plate)
    -- A small dark tile with a 1 px rim, like the level badge beside it.
    mark.rim = mark:CreateTexture(nil, "OVERLAY", nil, -2)
    mark.rim:SetColorTexture(RIM[1], RIM[2], RIM[3], 1)
    mark.fill = mark:CreateTexture(nil, "OVERLAY", nil, -1)
    mark.fill:SetColorTexture(0.03, 0.03, 0.03, 0.85)
    mark.fill:SetPoint("TOPLEFT", mark.rim, "TOPLEFT", 1, -1)
    mark.fill:SetPoint("BOTTOMRIGHT", mark.rim, "BOTTOMRIGHT", -1, 1)
    mark.swords = mark:CreateTexture(nil, "OVERLAY", nil, 1)
    mark.swords:SetTexture(GLYPH)
    mark.swords:SetPoint("TOPLEFT", mark.rim, "TOPLEFT", 2, -2)
    mark.swords:SetPoint("BOTTOMRIGHT", mark.rim, "BOTTOMRIGHT", -2, 2)
    mark.rim:Hide(); mark.fill:Hide(); mark.swords:Hide()
    mark.border = mark:CreateTexture(nil, "OVERLAY")
    if not Call(mark.border.SetAtlas, mark.border, BORDER_ATLAS) then mark.border.noAtlas = true end
    mark.border:SetBlendMode("ADD")
    mark.border:Hide()
    marks[plate] = mark
    return mark
end

local function ShowSwords(mark, shown)
    mark.rim:SetShown(shown); mark.fill:SetShown(shown); mark.swords:SetShown(shown)
end

local function Clear(plate)
    local mark = plate and marks[plate]
    if mark then ShowSwords(mark, false); mark.border:Hide() end
end

local function Failing()
    return failedAt ~= nil and GetTime and (GetTime() - failedAt) < FAIL_TIME
end

local function InCombat()
    local ok, yes = Call(UnitAffectingCombat, "player")
    return ok and Public(yes) and yes == true
end

-- The level badge is shown, visible and anchored to the bar's right side.
local function BadgeRightOf(badge, bars)
    local okShown, shown = Call(badge.IsShown, badge)
    if not okShown or shown ~= true then return false end
    local okAlpha, alpha = Call(badge.GetAlpha, badge)
    if okAlpha and Public(alpha) and type(alpha) == "number" and alpha <= 0 then return false end
    local okPoint, _, relativeTo, relativePoint = Call(badge.GetPoint, badge)
    return okPoint and relativeTo == bars and relativePoint == "RIGHT"
end

local function TargetPlate()
    local ok, plate = Call(C_NamePlate.GetNamePlateForUnit, "target")
    if not ok or not plate or (plate.IsForbidden and plate:IsForbidden()) then return nil end
    local okAttack, attack = Call(UnitCanAttack, "player", "target")
    if not okAttack or not Public(attack) or attack ~= true then return nil end
    return plate
end

function A.UpdateTargetMarks()
    local plate = TargetPlate()
    if shownOn and shownOn ~= plate then Clear(shownOn) end
    shownOn = plate
    if not plate then return end
    local frame = plate.UnitFrame
    local bars = frame and frame.HealthBarsContainer
    local bar = bars and bars.healthBar
    local mark = Mark(plate)

    -- Swords: right of the health bar (the raid icon sits on the left).
    if Enabled("swingMark") and (swinging or (swungThisFight and InCombat())) then
        local color, alpha = GOLD, 1
        if swinging and Failing() then color = EMBER
        elseif not swinging then color, alpha = GREY, 0.6 end
        -- After Blizzard's level badge when it sits right of the bar.
        local after, size = bars, TILE
        local badge = frame and frame.PlayerLevelDiffFrame
        if badge and bars and BadgeRightOf(badge, bars) then
            after = badge
            local okHeight, height = Call(badge.GetHeight, badge)
            if okHeight and Public(height) and type(height) == "number" and height >= 12 and height <= 32 then
                size = math.floor(height + 0.5)
            end
        end
        mark.rim:ClearAllPoints()
        mark.rim:SetSize(size, size)
        if after then mark.rim:SetPoint("LEFT", after, "RIGHT", 3, 0)
        else mark.rim:SetPoint("CENTER", mark, "CENTER", 0, 0) end
        mark.swords:SetVertexColor(color[1], color[2], color[3])
        mark.swords:SetAlpha(alpha)
        mark.fill:SetAlpha(alpha); mark.rim:SetAlpha(alpha)
        ShowSwords(mark, true)
    else
        ShowSwords(mark, false)
    end

    -- Border: only where Blizzard shows its own (the Classic style has none).
    local blizzard = bar and bar.selectedBorder
    local okShown, shown = false, false
    if blizzard then okShown, shown = Call(blizzard.IsShown, blizzard) end
    if Enabled("targetBoost") and not mark.border.noAtlas and okShown and shown == true then
        mark.border:ClearAllPoints()
        mark.border:SetAllPoints(blizzard)
        mark.border:SetVertexColor(1, 1, 1)
        mark.border:SetAlpha(0.85)
        mark.border:Show()
    else
        mark.border:Hide()
    end
end

-- Target size: Blizzard's own CVar, set out of combat only.
local scalePending = false
function A.ApplyTargetScale()
    if InCombatLockdown and InCombatLockdown() then scalePending = true; return end
    scalePending = false
    local okGet, now = Call(GetCVar, "nameplateSelectedScale")
    if not okGet or tonumber(now) == nil then return end
    if Enabled("targetBoost") then
        if tonumber(now) ~= tonumber(BOOST_SCALE) then Call(SetCVar, "nameplateSelectedScale", BOOST_SCALE) end
    elseif tonumber(now) == tonumber(BOOST_SCALE) then
        -- Off: back to Blizzard's default, only if the value is still ours.
        local okDefault, default = Call(GetCVarDefault, "nameplateSelectedScale")
        Call(SetCVar, "nameplateSelectedScale", okDefault and default or "1")
    end
end

local function IsSwingError(message)
    if type(message) ~= "string" or not Public(message) then return false end
    return message == (ERR_BADATTACKFACING or "You are facing the wrong way!")
        or message == (ERR_BADATTACKPOS or "You are too far away!")
end

local pendingClear = 0
local events = CreateFrame("Frame")
local LIVE = {"PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_ENTER_COMBAT",
    "PLAYER_LEAVE_COMBAT", "PLAYER_REGEN_DISABLED", "UI_ERROR_MESSAGE"}
local registered = false
-- Always on: a size change asked in combat waits for its end.
events:RegisterEvent("PLAYER_REGEN_ENABLED")
function A.UpdateTargetEvents()
    local want = Enabled("swingMark") or Enabled("targetBoost")
    if want ~= registered then
        registered = want
        for _, event in ipairs(LIVE) do
            if want then pcall(events.RegisterEvent, events, event) else pcall(events.UnregisterEvent, events, event) end
        end
    end
    A.ApplyTargetScale()
    if want then
        local ok, current = Call(IsCurrentSpell, 6603) -- Auto Attack
        swinging = ok and Public(current) and current == true or false
        A.UpdateTargetMarks()
    elseif shownOn then
        Clear(shownOn); shownOn = nil
    end
end
events:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "PLAYER_ENTER_COMBAT" then swinging = true; swungThisFight = true; failedAt = nil
    elseif event == "PLAYER_LEAVE_COMBAT" then swinging = false; failedAt = nil
    elseif event == "PLAYER_REGEN_ENABLED" then
        swungThisFight = swinging
        if scalePending then A.ApplyTargetScale() end
    elseif event == "UI_ERROR_MESSAGE" then
        -- (errorType, message) on this client; older ones send only the message.
        if not swinging or not (IsSwingError(a2) or IsSwingError(a1)) then return end
        failedAt = GetTime and GetTime() or nil
        pendingClear = pendingClear + 1
        local token = pendingClear
        if C_Timer and C_Timer.After then
            C_Timer.After(FAIL_TIME + 0.05, function() if token == pendingClear then A.UpdateTargetMarks() end end)
        end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local ok, plate = Call(C_NamePlate.GetNamePlateForUnit, a1)
        if ok and plate and plate == shownOn then Clear(plate); shownOn = nil end
    end
    if registered then A.UpdateTargetMarks() end
end)
local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function() A.UpdateTargetEvents() end)
