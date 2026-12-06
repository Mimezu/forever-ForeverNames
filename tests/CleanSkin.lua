-- Run from the _forever_ folder: lua5.1 Interface/AddOns/ForeverNames/tests/CleanSkin.lua
-- Clean Forever (CleanSkin.lua): theme registered, picker entry, every role
-- paints, full restore under Legacy, slices pinned to edges, art files.
-- Real OptionsSkin / CleanSkin / OptionsModern / ColorPicker, mocked widgets.
local root = "Interface/AddOns/ForeverNames/"
local checks = 0
local function check(value, why) checks = checks + 1; assert(value, why) end
local function equal(a, b, why) check(a == b, why .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end

-- Widgets ----------------------------------------------------------------------
local M = {}; M.__index = M
local all = {}
local function Object(kind, parent)
    local o = setmetatable({ kind = kind, parent = parent, points = {}, scripts = {}, regions = {},
        width = 120, height = 22, alpha = 1, shown = true, enabled = true, ink = { 1, 0.82, 0, 1 } }, M)
    all[#all + 1] = o
    return o
end
function CreateFrame(kind, name, parent, template)
    local f = Object(kind, parent)
    f.template = template
    if template == "UIPanelButtonTemplate" or template == "UIPanelCloseButtonNoScripts" or template == "UICheckButtonTemplate" then
        f.fs = Object("FontString", f)
        f.normal, f.pushed, f.highlight, f.disabledTex = Object("Texture", f), Object("Texture", f), Object("Texture", f), Object("Texture", f)
        f.checkedTex, f.disabledCheckedTex = Object("Texture", f), Object("Texture", f)
        f.Text = f.fs
    end
    if name then _G[name] = f end
    return f
end
function M:CreateTexture(_, layer, _, sub)
    local t = Object("Texture", self); t.layer, t.sub = layer, sub
    self.regions[#self.regions + 1] = t
    return t
end
function M:CreateMaskTexture() return Object("Mask", self) end
function M:CreateFontString(_, layer, template) local f = Object("FontString", self); f.layer, f.template = layer, template; return f end
function M:SetPoint(...) self.points[#self.points + 1] = { ... } end
function M:ClearAllPoints() self.points = {} end
function M:SetAllPoints(owner) self.points = { { "ALL", owner } } end
function M:SetSize(w, h)
    self.sizeWrites = (self.sizeWrites or 0) + 1
    self.width, self.height = w, h
    self:Fire("OnSizeChanged")
end
function M:SetWidth(w) self.width = w end
function M:SetHeight(h) self.height = h; self:Fire("OnSizeChanged") end
function M:GetSize() return self.width, self.height end
function M:GetWidth() return self.width end
function M:GetHeight() return self.height end
function M:SetScale(v) self.scale = v end
function M:SetFrameLevel(v) self.level = v end
function M:GetFrameLevel() return self.level or 5 end
function M:SetFrameStrata() end
function M:EnableMouse() end
function M:SetMovable() end
function M:SetClampedToScreen() end
function M:RegisterForDrag() end
function M:SetHitRectInsets() end
function M:SetParent(p) self.parent = p end
function M:SetTexture(v) self.texture = v end
function M:SetAtlas(v) self.atlas = v end
function M:SetColorTexture(...) self.color = { ... } end
function M:SetVertexColor(...) self.tint = { ... } end
function M:SetTexCoord(...) self.coords = { ... } end
function M:SetBlendMode(v) self.blend = v end
function M:SetDesaturated() end
function M:AddMaskTexture(m) self.masks = self.masks or {}; self.masks[m] = true end
function M:RemoveMaskTexture(m) if self.masks then self.masks[m] = nil end end
function M:SetAlpha(v) self.alpha = v end
function M:GetAlpha() return self.alpha end
function M:Show() local was = self.shown; self.shown = true; if not was then self:Fire("OnShow") end end
function M:Hide() local was = self.shown; self.shown = false; if was then self:Fire("OnHide") end end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:IsShown() return self.shown end
function M:IsVisible() return self.shown end
function M:SetText(v) self.text = v end
function M:GetText() return self.text end
function M:SetFontObject(v) self.font = v end
function M:SetJustifyH() end
function M:SetWordWrap() end
function M:GetStringWidth() return #(self.text or "") * 7 end
function M:GetStringHeight() return 14 end
function M:SetTextColor(...) self.ink = { ... } end
function M:GetTextColor() return unpack(self.ink) end
function M:SetBackdrop() end
function M:SetBackdropColor() end
function M:GetFontString() return self.fs end
function M:GetNormalTexture() return self.normal end
function M:GetPushedTexture() return self.pushed end
function M:GetHighlightTexture() return self.highlight end
function M:GetDisabledTexture() return self.disabledTex end
function M:GetCheckedTexture() return self.checkedTex end
function M:GetDisabledCheckedTexture() return self.disabledCheckedTex end
function M:GetNormalFontObject() return { GetTextColor = function() return 1, 0.82, 0, 1 end } end
function M:GetDisabledFontObject() return { GetTextColor = function() return 0.5, 0.5, 0.5, 1 end } end
function M:SetChecked(v) self.checked = v and true or false end
function M:GetChecked() return self.checked end
function M:IsEnabled() return self.enabled end
function M:SetEnabled(v)
    local was = self.enabled
    self.enabled = v and true or false
    if was ~= self.enabled then self:Fire(self.enabled and "OnEnable" or "OnDisable") end
end
function M:SetScript(event, fn) self.scripts[event] = fn end
function M:GetScript(event) return self.scripts[event] end
function M:HookScript(event, fn)
    local prior = self.scripts[event]
    self.scripts[event] = function(...) if prior then prior(...) end; fn(...) end
end
function M:Fire(event, ...) local fn = self.scripts[event]; if fn then fn(self, ...) end end
function M:StartMoving() end
function M:SetMinMaxValues() end
function M:SetValueStep() end
function M:SetObeyStepOnDrag() end
function M:SetOrientation() end
function M:SetValue(v) self.value = v end
function M:GetValue() return self.value or 0 end
function M:SetThumbTexture() end
function M:StopMovingOrSizing() end
function hooksecurefunc(object, key, hook)
    local original = object[key]
    assert(type(original) == "function", "hooking a missing method " .. tostring(key))
    object[key] = function(...) local r = original(...); hook(...); return r end
end
C_Texture = { GetAtlasInfo = function()
    return { file = 123, width = 64, height = 32, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 }
end }
NineSliceUtil = { ApplyLayoutByName = function(frame) frame.nineSlice = true end }
UIParent = Object("Frame")
UISpecialFrames = {}

-- The addon ----------------------------------------------------------------------
local A = { db = { optionsTheme = "legacy", colors = {} } }
A.glyphs = { "star" }
function A.GlyphPath(g) return "glyph\\" .. g end
for _, file in ipairs({ "OptionsSkin.lua", "CleanSkin.lua", "OptionsModern.lua", "ColorPicker.lua" }) do
    assert(loadfile(root .. file))("ForeverNames", A)
end
local Clean, S = A.CleanSkin, A.OptionsSkin
check(Clean and Clean.ART and Clean.DIR, "CleanSkin registers on the addon")

local function Read(path)
    local file = assert(io.open(root .. path, "rb"), "missing " .. path)
    local text = file:read("*a"); file:close()
    return text
end

-- Theme registered, picker entry, TOC order, default ------------------------------
do
    local names = {}
    for _, choice in ipairs(Clean.themes) do names[choice[2]] = choice[1] end
    equal(names.legacy, "Legacy", "Legacy stays a choice")
    equal(names.clean, "Clean Forever", "Clean Forever is a choice")
    local toc = Read("ForeverNames.toc")
    local skin, clean, modern = toc:find("\nOptionsSkin.lua"), toc:find("\nCleanSkin.lua"), toc:find("\nOptionsModern.lua")
    check(skin and clean and modern and skin < clean and clean < modern, "TOC loads CleanSkin.lua after OptionsSkin, before OptionsModern")
    check(Read("Core.lua"):find('optionsTheme = "legacy"', 1, true), "Legacy is the default look")
    local window = Read("OptionsWindow.lua")
    check(window:find('look:Seg("Theme", A.CleanSkin and A.CleanSkin.themes', 1, true), "the Look card offers the themes")
    check(not Read("CleanSkin.lua"):find("button_gold", 1, true), "no bright gold primary art (BindCards 0.6.2)")
end

-- Art: every piece exists, with the size the slices are cut for ------------------
local function PNGSize(path)
    local file = assert(io.open(path, "rb"), "missing art " .. path)
    local head = file:read(24); file:close()
    equal(head:sub(2, 4), "PNG", path .. " is a PNG")
    local function U32(s) local a, b, c, d = s:byte(1, 4); return ((a * 256 + b) * 256 + c) * 256 + d end
    return U32(head:sub(17, 20)), U32(head:sub(21, 24))
end
do
    local tool = Read("tools/clean_art.py")
    for name, spec in pairs(Clean.ART) do
        local w, h = PNGSize(root .. "Media/Clean/" .. name .. ".png")
        equal(w, spec.size, name .. " width"); equal(h, spec.size, name .. " height")
        if spec.margin then
            local size, margin, outset = tool:match('"' .. name .. '": %((%d+), (%d+), (%d+)%)')
            equal(tonumber(size), spec.size, name .. " size matches the generator")
            equal(tonumber(margin), spec.margin, name .. " margin matches the generator")
            equal(tonumber(outset), spec.outset or 0, name .. " outset matches the generator")
        end
    end
    equal(Clean.DIR, "Interface\\AddOns\\ForeverNames\\Media\\Clean\\", "art folder")
end

-- Build every role (Legacy look) -----------------------------------------------
local window = CreateFrame("Frame", "TestWindow", UIParent, "BackdropTemplate")
window:SetSize(860, 600)
local heading = window:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
heading.ink = { 1, 0.82, 0, 1 }
S.Frame(window, heading)
local legacyBorder = window.legacyBorder
local legacyClose
for _, o in ipairs(all) do if o.template == "UIPanelCloseButtonNoScripts" then legacyClose = o end end
check(legacyClose, "Legacy close button exists")

local function Button(parent, text, width)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width or 90, 22); b:SetText(text); b.fs.ink = { 1, 0.82, 0, 1 }
    S.Button(b)
    return b
end
local plain = Button(window, "Close")
local primary = Button(window, "Done"); Clean:Primary(primary)
local picked = Button(window, "Class color")
picked.wash = picked:CreateTexture(nil, "ARTWORK"); picked.wash:Hide()
Clean:Watch(picked, picked.wash)

local updaters = {}
local kit = { On = function(fn) updaters[#updaters + 1] = fn end,
    Width = function(_, text) return #text * 7 end,
    Text = function(parent, text) local f = parent:CreateFontString(nil, "ARTWORK"); f:SetText(text); return f end,
    Button = function(parent, text, x, y, width) return Button(parent, text, width) end,
    Tooltip = function() end, colorModes = { { "Match name", "name" }, { "Class", "class" }, { "Custom", "custom" } } }
A.ModernKit(kit)
local view = CreateFrame("Frame", nil, window)
local column = kit.Column(view, 0, 400)
local card = column:Card("Look")
local value = "legacy"
local cells = card:Seg("Theme", Clean.themes, function() return value end, function(v) value = v end)
local on = true
local box = card:Check("Show level", function() return on end, function(v) on = v end)
local stepper = card:Step("Size", function() return "14" end, function() end, { auto = { reset = function() end, isAuto = function() return true end } })
card:End()
local viewIndex = 1
local tabs = kit.Tabs(view, 100, -6, { "Names", "Icons & health" }, function() return viewIndex end, function(i) viewIndex = i end)
-- Side tab and preview strip, the way OptionsWindow.lua registers them.
local side = CreateFrame("Button", nil, window)
side:SetSize(43, 50)
local sideBack = side:CreateTexture(nil, "BACKGROUND"); local sideIcon = side:CreateTexture(nil, "ARTWORK")
sideIcon:SetSize(50, 50)
local sideMask = side:CreateMaskTexture(); sideIcon:AddMaskTexture(sideMask)
side.selected = side:CreateTexture(nil, "OVERLAY"); local sideHover = side:CreateTexture(nil, "HIGHLIGHT")
Clean:Add(side, "sidetab", { textures = { sideBack, side.selected, sideHover }, inset = { 0, 3, 8, 3 },
    selected = function() return side.selected:IsShown() end, watch = { side.selected }, icon = sideIcon, mask = sideMask })
local strip = CreateFrame("Frame", nil, window); strip:SetSize(810, 80)
local leather = S.Leather(strip, 0.72)
Clean:Add(strip, "well", { textures = { leather } })
local pageTitle = window:CreateFontString(nil, "ARTWORK"); pageTitle.ink = { 1, 0.82, 0, 1 }
Clean:Text(pageTitle, "title")
local function RunUpdaters() for _, fn in ipairs(updaters) do fn() end end
RunUpdaters()

-- Color and icon popovers (their own windows).
A.PickColor(nil, 1, 0, 0, function() end, function() end, { current = "class", set = function() end })
local popover = ForeverNamesColorPopover
check(popover and Clean.items[popover] and Clean.items[popover].role == "window", "the color popover is a Clean window")
equal(Clean.items[popover.done].kind, "primary", "Done is the primary button")
A.PickGlyph(nil, "star", { 1, 1, 1 }, function() end, true)
check(Clean.items[ForeverNamesGlyphPopover], "the icon popover is a Clean window")
popover.wheel:Fire("OnClick")
check(ForeverNamesColorWheel and Clean.items[ForeverNamesColorWheel], "the color wheel is a Clean window")

local roles = {}
for _, item in pairs(Clean.items) do roles[item.role] = (roles[item.role] or 0) + 1 end
for _, role in ipairs({ "window", "button", "group", "cell", "card", "check", "tab", "sidetab", "well" }) do
    check(roles[role], "registered role " .. role)
end

-- Legacy: nothing of Clean is made or shown.
local function CleanPieces()
    local pieces = {}
    for _, o in ipairs(all) do
        if o.kind == "Texture" and type(o.texture) == "string" and o.texture:find("Media\\Clean\\", 1, true) then pieces[#pieces + 1] = o end
    end
    return pieces
end
-- Shown on screen: the texture and every parent shown, and not transparent.
local function Visible(t)
    if t.alpha <= 0 then return false end
    local o = t
    while o do if not o.shown then return false end; o = o.parent end
    return true
end
for _, t in ipairs(CleanPieces()) do check(not Visible(t), "Legacy shows no Clean piece") end
equal(legacyBorder.shown, true, "Legacy metal shown")
for _, item in pairs(Clean.items) do check(not item.covered, "Legacy covers nothing") end

-- Remember Legacy state to compare after the round trip.
local before = {}
for _, o in ipairs(all) do before[o] = { alpha = o.alpha, shown = o.shown, ink = o.ink and { unpack(o.ink) } } end

-- Clean Forever: every role paints -------------------------------------------------
A.SetOptionsTheme("clean")
equal(A.db.optionsTheme, "clean", "theme saved")
for frame, item in pairs(Clean.items) do check(item.covered, "painted: " .. item.role) end
for _, item in pairs(Clean.items) do
    if item.role ~= "cell" and item.role ~= "check" then
        check(item.visuals.fill and item.visuals.fill.visible, item.role .. " has its fill")
    end
end
-- Window: Legacy leather, metal and close are covered; the close glyph is HIDDEN.
equal(legacyBorder.shown, false, "Legacy metal hidden")
equal(legacyClose.shown, false, "Legacy close hidden, not only faded (BindCards 0.6.1)")
local item = Clean.items[window]
check(item.closeButton and item.closeButton.shown, "the smooth close shows")
equal(item.visuals.shadow.visible, true, "window drop shadow")
window:Show(); item.closeButton:Fire("OnClick")
equal(window.shown, false, "the smooth close closes the window"); window:Show()
local c = Clean.colors
equal(heading.ink[1], c.title[1], "title in Clean ink")
equal(pageTitle.ink[1], c.title[1], "page title in Clean ink")
-- Buttons: raised, pressed, disabled, primary, selected.
equal(Clean.items[plain].visuals.fill.name, "button", "plain button raised")
equal(plain.fs.ink[1], c.text[1], "button ink")
plain:Fire("OnMouseDown"); equal(Clean.items[plain].visuals.fill.name, "button_down", "pressed")
equal(Clean.items[plain].visuals.rim.tint[1], c.gold[1], "pressed rim gold")
plain:Fire("OnMouseUp"); equal(Clean.items[plain].visuals.fill.name, "button", "released")
plain:SetEnabled(false); equal(plain.fs.ink[1], c.faint[1], "disabled ink"); plain:SetEnabled(true)
equal(Clean.items[primary].visuals.fill.name, "tab_selected", "primary is bronze (BindCards 0.6.2)")
equal(Clean.items[primary].visuals.rim.tint[1], c.gold[1], "primary has a gold rim")
equal(primary.fs.ink[1], c.goldInk[1], "primary has gold ink")
picked.wash:Show()
equal(Clean.items[picked].visuals.fill.name, "tab_selected", "a picked choice turns bronze")
check(Clean.items[picked].visuals.glow.visible, "and glows")
equal(picked.wash.alpha, 0, "its Legacy wash is covered")
-- Cells: the picked one, then another.
local cleanCell = cells[2]
value = "clean"; RunUpdaters()
check(Clean.items[cleanCell].visuals.fill and Clean.items[cleanCell].visuals.fill.visible, "picked cell plate")
check(not (Clean.items[cells[1]].visuals.fill and Clean.items[cells[1]].visuals.fill.visible), "other cell has no plate")
equal(cleanCell.label.ink[1], c.goldInk[1], "picked cell gold ink")
check(Clean.items[cells[1]].visuals.hoverRim, "cells light up under the mouse")
equal(Clean.items[cells[1]].visuals.hoverRim.pieces[1].layer, "HIGHLIGHT", "hover lives in the HIGHLIGHT layer")
-- Stepper Auto (Paint(auto, true)) and its - / + cells.
check(Clean.items[stepper.minus] and Clean.items[stepper.plus], "stepper cells registered")
-- Checkbox: tick when checked, none when not; Legacy check art faded.
local boxItem = Clean.items[box]
check(boxItem.tick.shown and boxItem.tick.alpha == 1, "checked: gold tick")
equal(box.checkedTex.alpha, 0, "Legacy check art covered")
on = false; RunUpdaters()
check(not boxItem.tick.shown, "unchecked: no tick")
box:SetEnabled(false); equal(boxItem.visuals.rim.tint[4], 0.5, "disabled box dims"); box:SetEnabled(true)
-- Text tabs and side tabs.
check(Clean.items[tabs[1]].visuals.glow.visible, "selected tab glows")
equal(tabs[1].line.alpha, 0, "Legacy underline covered")
side.selected:Show()
equal(Clean.items[side].visuals.fill.name, "tab_selected", "picked side tab bronze")
side.selected:Hide()
equal(Clean.items[side].visuals.fill.name, "button", "other side tabs raised")
check(not (sideIcon.masks and sideIcon.masks[sideMask]), "side tab icon unmasked")
equal(sideIcon.width, 28, "side tab icon square inside the plate")

-- Slices: every piece pinned by two anchors to the edges, never sized --------------
local edges = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local pieces = CleanPieces()
check(#pieces > 100, "many slices made: " .. #pieces)
for _, t in ipairs(pieces) do
    if t.texture:find("close.png", 1, true) or t.texture:find("check.png", 1, true) then
        -- glyphs: a centred square (close) or pinned to the box (tick)
    else
        equal(#t.points, 2, "two anchors")
        equal(t.points[1][1], "TOPLEFT", "first anchor is TOPLEFT")
        equal(t.points[2][1], "BOTTOMRIGHT", "second anchor is BOTTOMRIGHT")
        for _, p in ipairs(t.points) do check(edges[p[3]], "anchored to an edge: " .. tostring(p[3])) end
        check(not t.sizeWrites, "slice never placed by SetSize")
    end
end
-- Resizing (a card growing) keeps pieces where their anchors are.
local cardItem = Clean.items[card.frame]
card.frame:SetHeight(300)
equal(#cardItem.visuals.fill.pieces[1].points, 2, "still two anchors after a resize")

-- Back to Legacy: everything restored ------------------------------------------------
A.SetOptionsTheme("legacy")
for _, t in ipairs(CleanPieces()) do check(not Visible(t), "Legacy hides every Clean piece: " .. t.texture) end
for _, entry in pairs(Clean.items) do check(not entry.covered, "given back: " .. entry.role) end
equal(legacyBorder.shown, true, "Legacy metal back")
equal(legacyClose.shown, true, "Legacy close back")
check(not item.closeButton.shown, "smooth close hidden")
equal(heading.ink[1], 1, "title ink back")
equal(pageTitle.ink[2], 0.82, "page title ink back")
equal(plain.fs.ink[2], 0.82, "button ink back")
check(sideIcon.masks[sideMask], "side tab icon masked again")
equal(sideIcon.width, 50, "side tab icon size back")
for o, saved in pairs(before) do
    if o.kind == "Texture" and not (type(o.texture) == "string" and o.texture:find("Media\\Clean\\", 1, true)) then
        if o ~= picked.wash and o ~= side.selected then -- toggled by the test itself
            equal(o.alpha, saved.alpha, "Legacy texture alpha restored")
        end
    end
end
for _, part in ipairs(Clean.items[plain].plates) do check(part.visible ~= false, "Legacy plate shown again") end

-- And Clean again: a second round trip paints the same way.
A.SetOptionsTheme("clean")
equal(legacyClose.shown, false, "second time: Legacy close hidden")
check(Clean.items[window].closeButton.shown, "second time: smooth close")
A.SetOptionsTheme("nonsense")
equal(A.db.optionsTheme, "legacy", "an unknown look falls back to Legacy")
equal(legacyBorder.shown, true, "and restores")

print("PASS: " .. checks .. " Clean Forever skin checks")
