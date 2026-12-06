local _, A = ...
-- Your target's enemy plate, on Blizzard's own plates (we only add to them):
--  * Swing mark: outlined crossed swords right of the health bar (after
--    the level badge when there is one) while you auto-attack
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
local SIZE = 16
local OUTLINE = {{-1, 0}, {1, 0}, {0, -1}, {0, 1}, {-1, -1}, {-1, 1}, {1, -1}, {1, 1}}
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
    mark.swords = mark:CreateTexture(nil, "OVERLAY", nil, 1)
    mark.swords:SetTexture(GLYPH)
    mark.swords:SetSize(SIZE, SIZE)
    mark.swords:Hide()
    -- 1 px dark outline: the glyph again in black, nudged 1 px each way, behind.
    mark.outline = {}
    for i, offset in ipairs(OUTLINE) do
        local copy = mark:CreateTexture(nil, "OVERLAY", nil, 0)
        copy:SetTexture(GLYPH)
        copy:SetVertexColor(0, 0, 0)
        copy:SetSize(SIZE, SIZE)
        copy:SetPoint("CENTER", mark.swords, "CENTER", offset[1], offset[2])
        copy:Hide()
        mark.outline[i] = copy
    end
    mark.border = mark:CreateTexture(nil, "OVERLAY")
    if not Call(mark.border.SetAtlas, mark.border, BORDER_ATLAS) then mark.border.noAtlas = true end
    mark.border:SetBlendMode("ADD")
    mark.border:Hide()
    marks[plate] = mark
    return mark
end

local function ShowSwords(mark, shown, alpha)
    mark.swords:SetShown(shown)
    for _, copy in ipairs(mark.outline) do
        copy:SetShown(shown)
        if alpha then copy:SetAlpha(alpha) end
    end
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

local function Number(ok, value)
    if ok and Public(value) and type(value) == "number" then return value end
end

-- Blizzard's level badge, when shown and right of the bar (Forever puts it
-- there; other clients put it on the left).
local function BadgeRightOf(badge, bars)
    local okShown, shown = Call(badge.IsShown, badge)
    if not okShown or shown ~= true then return false end
    local alpha = Number(Call(badge.GetAlpha, badge))
    if alpha and alpha <= 0 then return false end
    local left = Number(Call(badge.GetLeft, badge))
    local barLeft = Number(Call(bars.GetLeft, bars))
    if left and barLeft then return left > barLeft end
    return true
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
    if frame and frame.IsForbidden and frame:IsForbidden() then frame = nil end
    local bars = frame and frame.HealthBarsContainer
    local bar = bars and bars.healthBar
    local mark = Mark(plate)

    -- Swords: right of the health bar (the raid icon sits on the left).
    if Enabled("swingMark") and (swinging or (swungThisFight and InCombat())) then
        local color, alpha = GOLD, 1
        if swinging and Failing() then color = EMBER
        elseif not swinging then color, alpha = GREY, 0.6 end
        -- After Blizzard's level badge when it sits right of the bar.
        local after = bars
        local badge = frame and frame.PlayerLevelDiffFrame
        if badge and bars and BadgeRightOf(badge, bars) then after = badge end
        mark.swords:ClearAllPoints()
        if after then mark.swords:SetPoint("LEFT", after, "RIGHT", 4, 0)
        else mark.swords:SetPoint("CENTER", mark, "CENTER", 0, 0) end
        mark.swords:SetVertexColor(color[1], color[2], color[3])
        mark.swords:SetAlpha(alpha)
        ShowSwords(mark, true, alpha)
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
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        -- In a crowd most plates are not your target's: they change nothing.
        local ok, isTarget = Call(UnitIsUnit, a1, "target")
        if ok and Public(isTarget) and isTarget == false then return end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local ok, plate = Call(C_NamePlate.GetNamePlateForUnit, a1)
        if ok and plate and plate == shownOn then Clear(plate); shownOn = nil end
    end
    if registered then
        A.UpdateTargetMarks()
        -- Blizzard may show the level badge after us: look again next frame.
        if (event == "PLAYER_TARGET_CHANGED" or event == "NAME_PLATE_UNIT_ADDED") and C_Timer and C_Timer.After then
            C_Timer.After(0, A.UpdateTargetMarks)
        end
    end
end)
local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function() A.UpdateTargetEvents() end)
