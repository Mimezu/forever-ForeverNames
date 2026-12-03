-- Your target's plate: swing mark (gold / red / grey) and target boost (border, size).
-- Run from the game folder: lua5.1 Interface/AddOns/ForeverNames/tests/Target.lua
local root = 'Interface/AddOns/ForeverNames/'
local passed = 0
local function check(ok, label) assert(ok, label); passed = passed + 1 end
local function equal(a, b, label) check(a == b, label .. ': ' .. tostring(a) .. ' ~= ' .. tostring(b)) end

local secret = setmetatable({}, {__tostring = function() return 'SECRET' end})
function issecretvalue(v) return v == secret end

local O = {}; O.__index = O
local function Obj() return setmetatable({shown = true, alpha = 1, events = {}, scripts = {}}, O) end
function O:Show() self.shown = true end
function O:Hide() self.shown = false end
function O:IsShown() return self.shown end
function O:SetAlpha(a) self.alpha = a end
function O:SetAllPoints(t) self.allPoints = t end
function O:SetPoint(...) self.point = {...} end
function O:GetPoint() if self.point then return unpack(self.point) end end
function O:GetAlpha() return self.alpha end
function O:GetLeft() return self.left end
function O:SetShown(v) self.shown = v and true or false end

function O:ClearAllPoints() self.point = nil end
function O:SetSize() end
function O:EnableMouse() end
function O:SetTexture() end
function O:SetAtlas(a) self.atlas = a end
function O:SetBlendMode() end
function O:SetVertexColor(r, g, b) self.color = {r, g, b} end
function O:RegisterEvent(e) self.events[e] = true end
function O:UnregisterEvent(e) self.events[e] = nil end
function O:SetScript(k, f) self.scripts[k] = f end
function O:IsForbidden() return false end
function O:CreateTexture() return Obj() end
local frames = {}
function CreateFrame() local f = Obj(); frames[#frames + 1] = f; return f end

-- The world: one enemy target on plate 1.
local selectedBorder = Obj()
local plate = Obj()
plate.UnitFrame = {HealthBarsContainer = Obj()}
plate.UnitFrame.HealthBarsContainer.healthBar = {selectedBorder = selectedBorder}
local badge = Obj() -- Blizzard's level badge, right of the bar on Forever
badge.left = 100
badge:SetPoint('LEFT', plate.UnitFrame.HealthBarsContainer, 'RIGHT')
badge:Hide()
plate.UnitFrame.PlayerLevelDiffFrame = badge
local hasTarget, attackable, combat, lockdown, now = true, true, false, false, 100
C_NamePlate = {GetNamePlateForUnit = function(u) if u == 'target' and hasTarget then return plate end end}
function UnitCanAttack() return attackable end
function UnitAffectingCombat() return combat end
function InCombatLockdown() return lockdown end
function GetTime() return now end
function IsCurrentSpell() return false end
local cvars = {nameplateSelectedScale = '1'}
function GetCVar(k) return cvars[k] end
function SetCVar(k, v) cvars[k] = tostring(v); return true end
function GetCVarDefault() return '1' end
local timers = {}
C_Timer = {After = function(_, f) timers[#timers + 1] = f end}
ERR_BADATTACKFACING = 'You are facing the wrong way!'
ERR_BADATTACKPOS = 'You are too far away!'

local A = {defaults = {}}
assert(loadfile(root .. 'Target.lua'))('ForeverNames', A)
A.db = {enabled = true}
for k, v in pairs(A.defaults) do A.db[k] = v end
local events, login = frames[1], frames[2]
local function fire(e, ...) events.scripts.OnEvent(events, e, ...) end

equal(A.db.swingMark, false, 'swing mark off by default')
A.db.swingMark = true
equal(A.db.targetBoost, true, 'target boost on by default')
login.scripts.OnEvent(login, 'PLAYER_LOGIN')
check(events.events.PLAYER_ENTER_COMBAT and events.events.UI_ERROR_MESSAGE, 'listens to auto-attack and errors')
equal(cvars.nameplateSelectedScale, '1.15', 'target plate a little bigger')

local mark = frames[3]
check(mark and mark.swords and mark.border, 'mark built on the target plate')
equal(mark.swords.shown, false, 'no swords before any swing')
equal(mark.border.shown, true, 'border boost shows with Blizzard border')
equal(mark.border.atlas, 'UI-HUD-Nameplates-Selected', 'same border art as Blizzard')
equal(mark.border.allPoints, selectedBorder, 'border boost on Blizzard border')

combat = true
fire('PLAYER_REGEN_DISABLED')
equal(mark.swords.shown, false, 'caster in combat: no swords')
fire('PLAYER_ENTER_COMBAT')
equal(mark.swords.shown, true, 'swords while swinging')
equal(mark.swords.color[1], 1.00, 'gold red channel'); equal(mark.swords.color[2], 0.82, 'gold while swinging')
equal(mark.swords.point[1], 'LEFT', 'swords right of the health bar')
equal(mark.swords.point[2], plate.UnitFrame.HealthBarsContainer, 'no badge: next to the bar')
equal(#mark.outline, 8, '1 px outline all round'); check(mark.outline[1].shown, 'outline shown with the swords')

badge:Show()
fire('PLAYER_TARGET_CHANGED')
equal(mark.swords.point[2], badge, 'level badge shown: after it')
badge.alpha = 0
fire('PLAYER_TARGET_CHANGED')
equal(mark.swords.point[2], plate.UnitFrame.HealthBarsContainer, 'badge hidden by alpha: next to the bar')
badge.alpha = 1
plate.UnitFrame.HealthBarsContainer.left = 120
fire('PLAYER_TARGET_CHANGED')
equal(mark.swords.point[2], plate.UnitFrame.HealthBarsContainer, 'badge left of the bar: next to the bar')
plate.UnitFrame.HealthBarsContainer.left = nil
timers[#timers]()
badge:Hide()

fire('UI_ERROR_MESSAGE', 51, 'You are facing the wrong way!')
equal(mark.swords.color[2], 0.34, 'red when facing wrong')
fire('UI_ERROR_MESSAGE', 51, 'Not enough mana')
equal(mark.swords.color[2], 0.34, 'other errors leave it red until the time is up')
now = now + 3
timers[#timers]()
equal(mark.swords.color[2], 0.82, 'gold again after the failed time')
fire('UI_ERROR_MESSAGE', 50, secret)
equal(mark.swords.color[2], 0.82, 'secret message ignored')

fire('PLAYER_LEAVE_COMBAT')
equal(mark.swords.shown, true, 'stopped mid-fight: still shown')
equal(mark.swords.color[1], 0.62, 'grey when not swinging mid-fight')
equal(mark.swords.alpha, 0.6, 'grey is dimmer')

combat = false
fire('PLAYER_REGEN_ENABLED')
equal(mark.swords.shown, false, 'out of combat, not swinging: hidden')
check(not mark.outline[1].shown, 'outline hidden with the swords')

attackable = false
fire('PLAYER_TARGET_CHANGED')
equal(mark.swords.shown, false, 'friendly target: nothing')
equal(mark.border.shown, false, 'friendly target: border cleared')
attackable = true
selectedBorder:Hide()
fire('PLAYER_TARGET_CHANGED')
equal(mark.border.shown, false, 'no Blizzard border (Classic style): no boost')
selectedBorder:Show()

attackable = secret
fire('PLAYER_TARGET_CHANGED')
equal(mark.border.shown, false, 'secret attackable: nothing')
attackable = true

-- Plates arriving: only your target's plate updates the marks.
local lookups, realGet = 0, C_NamePlate.GetNamePlateForUnit
C_NamePlate.GetNamePlateForUnit = function(u) lookups = lookups + 1; return realGet(u) end
function UnitIsUnit(a, b) return a == 'nameplate1' and b == 'target' end
timers = {}
fire('NAME_PLATE_UNIT_ADDED', 'nameplate7')
equal(lookups, 0, 'another plate arriving: no work'); equal(#timers, 0, 'and no second look')
fire('NAME_PLATE_UNIT_ADDED', 'nameplate1')
check(lookups > 0, 'target plate arriving: marks updated'); equal(#timers, 1, 'and looked at again next frame')
function UnitIsUnit() return secret end
lookups = 0; fire('NAME_PLATE_UNIT_ADDED', 'nameplate7')
check(lookups > 0, 'unknown whether it is the target: updated')
C_NamePlate.GetNamePlateForUnit, UnitIsUnit = realGet, nil

-- Turning the boost off in combat waits, then restores the default.
lockdown = true
A.db.targetBoost = false
A.UpdateTargetEvents()
equal(cvars.nameplateSelectedScale, '1.15', 'no CVar change in combat')
lockdown = false
fire('PLAYER_REGEN_ENABLED')
equal(cvars.nameplateSelectedScale, '1', 'default size after combat')
equal(mark.border.shown, false, 'boost off: no border')

-- A size the player set by hand is never reset.
cvars.nameplateSelectedScale = '1.3'
A.UpdateTargetEvents()
equal(cvars.nameplateSelectedScale, '1.3', 'own size kept when off')

A.db.swingMark = false
A.UpdateTargetEvents()
check(not events.events.PLAYER_ENTER_COMBAT, 'both off: events dropped')
check(events.events.PLAYER_REGEN_ENABLED, 'combat end still heard (pending size)')

print(passed .. ' checks passed')
