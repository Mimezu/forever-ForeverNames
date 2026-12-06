local _, A = ...
-- Clean Forever: the smooth warm look of BindCards' Clean Forever theme, for
-- Forever Names' own windows (settings, color and icon pickers). Not the
-- nameplates. On only while A.db.optionsTheme == "clean"; switching away
-- hides every piece and gives the Legacy art back as it was.
--
-- Art: Media\Clean\*.png, made by tools\clean_art.py (tokens: docs\CLEAN-SKIN.md).
-- Each skinned surface registers here once, with its role and the Legacy
-- pieces it covers. Decorations only: no geometry, strata or click changes.
local Clean = { items = setmetatable({}, { __mode = "k" }), texts = setmetatable({}, { __mode = "k" }) }
A.CleanSkin = Clean

local DIR = "Interface\\AddOns\\ForeverNames\\Media\\Clean\\"
-- size / margin / outset in texels: must match SPEC in tools\clean_art.py.
local ART = {
    window = { size = 64, margin = 12 }, panel = { size = 64, margin = 8 },
    well = { size = 64, margin = 8 }, tile = { size = 64, margin = 6 },
    button = { size = 64, margin = 6 }, button_down = { size = 64, margin = 6 },
    tab = { size = 64, margin = 6 }, tab_selected = { size = 64, margin = 10 },
    rim8 = { size = 64, margin = 12 }, rim6 = { size = 64, margin = 8 },
    rim5 = { size = 64, margin = 6 }, rim3 = { size = 64, margin = 6 },
    glow = { size = 64, margin = 22, outset = 14 },
    shadow = { size = 128, margin = 48, outset = 24 },
    close = { size = 32 }, check = { size = 32 },
}
Clean.ART, Clean.DIR = ART, DIR
-- The window's smooth plate inside the frame: where the Legacy metal shows
-- (the side tabs meet its right edge, as they meet the metal).
Clean.WINDOW_INSET = { 6, 8, 4, 3 }

local function Hex(hex)
    return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, 1 }
end
-- Tokens (docs\CLEAN-SKIN.md), the same values as BindCards.
local C = {
    gold = Hex("F2CC6B"), line = Hex("4A3620"), border = Hex("5A4326"), lineStrong = Hex("7A5C2E"),
    hoverRim = { 0.780, 0.620, 0.300, 1 }, cross = Hex("D9C7A3"),
    panel = Hex("1C130C"), raised = Hex("2A1D11"), tabFill = Hex("150E09"), wellRim = Hex("3A2A18"),
    title = Hex("FFF3D6"), text = Hex("F0E2C4"), muted = Hex("B8A584"), faint = Hex("8F7D60"),
    goldInk = Hex("FFE7A6"),
}
Clean.colors = C

function Clean:On() return not self.suspended and A.db ~= nil and A.db.optionsTheme == "clean" end

-- Nine-slice ----------------------------------------------------------------
-- Fixed corners, stretched edges and centre, cut with SetTexCoord. "hollow"
-- pieces (rims, glows) have no centre. Glow and shadow reach past the edges.
-- Every piece is pinned by two anchors to the edges of `anchor` (never placed
-- by size): neighbours share one anchor and round to the same physical pixel,
-- so no seam opens at odd UI scales (BindCards 0.6.3).
local function Slice(owner, anchor, inset, name, layer, sub, hollow)
    local art = { pieces = {}, name = name }
    local l, t, r, b = inset[1], inset[2], inset[3], inset[4]
    function art:Update()
        local w, h = anchor:GetSize()
        if type(w) ~= "number" or type(h) ~= "number" then return end
        w, h = w - l - r, h - t - b
        if w <= 0 or h <= 0 then return end
        if self.w == w and self.h == h and self.drawn == self.name then return end
        self.w, self.h, self.drawn = w, h, self.name
        local spec = ART[self.name]
        local o = spec.outset or 0
        local m = math.min(spec.margin, (w + 2 * o) / 2, (h + 2 * o) / 2)
        local u = spec.margin / spec.size
        local e = m - o
        local file = DIR .. self.name .. ".png"
        local xs = { { "LEFT", l - o, "LEFT", l + e, 0, u }, { "LEFT", l + e, "RIGHT", -r - e, u, 1 - u },
            { "RIGHT", -r - e, "RIGHT", -r + o, 1 - u, 1 } }
        local ys = { { "TOP", -t + o, "TOP", -t - e, 0, u }, { "TOP", -t - e, "BOTTOM", b + e, u, 1 - u },
            { "BOTTOM", b + e, "BOTTOM", b - o, 1 - u, 1 } }
        local index = 0
        for row = 1, 3 do
            for col = 1, 3 do
                if not (hollow and row == 2 and col == 2) then
                    index = index + 1
                    local piece = self.pieces[index]
                    if not piece then
                        piece = owner:CreateTexture(nil, layer, nil, sub)
                        if self.blend and piece.SetBlendMode then piece:SetBlendMode(self.blend) end
                        if self.tint then piece:SetVertexColor(unpack(self.tint)) end
                        self.pieces[index] = piece
                    end
                    local x, y = xs[col], ys[row]
                    piece:SetTexture(file)
                    piece:SetTexCoord(x[5], x[6], y[5], y[6])
                    piece:ClearAllPoints()
                    piece:SetPoint("TOPLEFT", anchor, y[1] .. x[1], x[2], y[2])
                    piece:SetPoint("BOTTOMRIGHT", anchor, y[3] .. x[3], x[4], y[4])
                    piece:SetAlpha(self.visible and 1 or 0)
                    piece:SetShown(self.visible == true)
                end
            end
        end
    end
    function art:SetArt(newName) self.name = newName end
    function art:SetShown(show)
        self.visible = show and true or false
        if show then self:Update() end
        for _, piece in ipairs(self.pieces) do piece:SetAlpha(self.visible and 1 or 0); piece:SetShown(self.visible) end
    end
    function art:Tint(r, g, b, a)
        a = a or 1
        local tint = self.tint
        if tint and tint[1] == r and tint[2] == g and tint[3] == b and tint[4] == a then return end
        self.tint = { r, g, b, a }
        for _, piece in ipairs(self.pieces) do piece:SetVertexColor(r, g, b, a) end
    end
    return art
end
Clean.Slice = Slice

-- Neutral ramps are darker than white: lift the tint so the middle of the
-- piece shows the colour asked for, without clipping bright ones.
local function Lift(color, k, shade)
    local top = math.max(color[1], color[2], color[3], 0.001)
    k = math.min(k, 1 / top) * (shade or 1)
    return color[1] * k, color[2] * k, color[3] * k, color[4] or 1
end

-- One visual of an item, made on first use; each has its own slices.
local function Part(item, key, name, layer, sub, hollow, blend)
    local v = item.visuals
    local part = v[key]
    if not part then
        part = Slice(item.frame, item.anchor, item.inset, name, layer, sub, hollow)
        part.blend = blend
        v[key] = part
    end
    part:SetArt(name)
    return part
end

local function Watch(item, texture)
    if not texture or item.watched[texture] then return end
    item.watched[texture] = true
    if not hooksecurefunc then return end
    for _, method in ipairs({ "Show", "Hide", "SetShown" }) do
        if texture[method] then hooksecurefunc(texture, method, function() Clean:Paint(item.frame) end) end
    end
end

-- Registration ----------------------------------------------------------------
-- o: textures / plates / frames (Legacy pieces this covers), anchor, inset
-- {l, t, r, b}, selected (function), kind ("primary"), heading, chrome, onClose,
-- icon, mask (side tabs).
function Clean:Add(frame, role, o)
    if not frame or not frame.CreateTexture then return end
    o = o or {}
    local item = self.items[frame]
    if not item then
        item = { frame = frame, role = role, visuals = {}, saved = {}, watched = {}, textures = {}, plates = {}, frames = {} }
        self.items[frame] = item
        if frame.HookScript then
            frame:HookScript("OnSizeChanged", function() if Clean:On() then Clean:Paint(frame) end end)
            if role ~= "window" and role ~= "card" and role ~= "group" and role ~= "well" then
                frame:HookScript("OnMouseDown", function() item.pressed = true; Clean:Paint(frame) end)
                frame:HookScript("OnMouseUp", function() item.pressed = false; Clean:Paint(frame) end)
                frame:HookScript("OnHide", function() if item.pressed then item.pressed = false; Clean:Paint(frame) end end)
                frame:HookScript("OnEnable", function() Clean:Paint(frame) end)
                frame:HookScript("OnDisable", function() Clean:Paint(frame) end)
            end
            if role == "check" then frame:HookScript("OnClick", function() Clean:Paint(frame) end) end
        end
        if role == "check" and hooksecurefunc and frame.SetChecked then
            hooksecurefunc(frame, "SetChecked", function() Clean:Paint(frame) end)
        end
    end
    item.role = role
    item.anchor = o.anchor or item.anchor or frame
    item.inset = o.inset or item.inset or { 0, 0, 0, 0 }
    for _, key in ipairs({ "selected", "kind", "heading", "chrome", "onClose", "icon", "mask" }) do
        if o[key] ~= nil then item[key] = o[key] end
    end
    for _, key in ipairs({ "textures", "plates", "frames" }) do
        for _, piece in ipairs(o[key] or {}) do item[key][#item[key] + 1] = piece end
    end
    for _, texture in ipairs(o.watch or {}) do Watch(item, texture) end
    self:Paint(frame)
    return item
end

-- A Legacy texture that shows or hides a selection (a button's wash): it is
-- covered while Clean is on, and repaints the button when it changes.
function Clean:Watch(frame, texture)
    local item = self.items[frame]
    if not item or not texture then return end
    item.textures[#item.textures + 1] = texture
    item.selected = item.selected or function() return texture:IsShown() end
    Watch(item, texture)
    self:Paint(frame)
end

-- The main action of a window (Done): bronze with a gold rim and gold ink,
-- like a picked tab. Never a bright gold fill (BindCards 0.6.2).
function Clean:Primary(frame)
    local item = self.items[frame]
    if item then item.kind = "primary"; self:Paint(frame) end
end

-- Hide / give back the Legacy pieces ------------------------------------------
local function CoverLegacy(item)
    for _, texture in ipairs(item.textures) do
        if item.saved[texture] == nil then item.saved[texture] = texture:GetAlpha() end
        texture:SetAlpha(0)
    end
    for _, plate in ipairs(item.plates) do plate:SetShown(false) end
    for _, frame in ipairs(item.frames) do
        if item.saved[frame] == nil then item.saved[frame] = frame:IsShown() and true or false end
        frame:Hide()
    end
    if item.role == "check" and item.frame.GetNormalTexture then
        local f = item.frame
        for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture",
            "GetCheckedTexture", "GetDisabledCheckedTexture" }) do
            local texture = f[get] and f[get](f)
            if texture then
                if item.saved[texture] == nil then item.saved[texture] = texture:GetAlpha() end
                texture:SetAlpha(0)
            end
        end
    end
end

local function GiveBack(item)
    for _, visual in pairs(item.visuals) do visual:SetShown(false) end
    if item.closeButton then item.closeButton:Hide() end
    if item.tick then item.tick:SetAlpha(0); item.tick:Hide() end
    for _, plate in ipairs(item.plates) do plate:SetShown(true) end
    for object, saved in pairs(item.saved) do
        if type(saved) == "boolean" then
            if saved then object:Show() end
        else
            object:SetAlpha(saved)
        end
    end
    for k in pairs(item.saved) do item.saved[k] = nil end
    if item.headingInk then item.heading:SetTextColor(unpack(item.headingInk)); item.headingInk = nil end
    if item.ink then
        local fs, button = item.ink.fs, item.frame
        local font = button.IsEnabled and not button:IsEnabled() and button.GetDisabledFontObject and button:GetDisabledFontObject()
            or button.GetNormalFontObject and button:GetNormalFontObject()
        if font and font.GetTextColor then fs:SetTextColor(font:GetTextColor()) else fs:SetTextColor(unpack(item.ink.color)) end
        item.ink = nil
    end
    if item.iconShape then
        local icon, shape = item.icon, item.iconShape
        icon:SetSize(shape.w, shape.h)
        if icon.SetTexCoord then icon:SetTexCoord(unpack(shape.coords)) end
        if item.mask and icon.AddMaskTexture then icon:AddMaskTexture(item.mask) end
        item.iconShape = nil
    end
end

-- Painting -----------------------------------------------------------------------
local function SetInk(item, fs, color)
    if not fs or not fs.SetTextColor then return end
    if not item.ink then item.ink = { fs = fs, color = { fs:GetTextColor() } } end
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
end

local function Show(part, r, g, b, a)
    part:Tint(r, g, b, a)
    part:SetShown(true)
end
local function Off(v, ...)
    for _, key in ipairs({ ... }) do if v[key] then v[key]:SetShown(false) end end
end

local function CloseButton(item)
    if item.closeButton then return item.closeButton end
    local parent = item.chrome or item.frame
    local close = CreateFrame("Button", nil, parent)
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", item.anchor, "TOPRIGHT", -item.inset[3] - 6, -item.inset[2] - 8)
    close:SetScript("OnClick", function() if item.onClose then item.onClose() end end)
    if close.SetFrameLevel and parent.GetFrameLevel then close:SetFrameLevel((parent:GetFrameLevel() or 1) + 2) end
    -- The cross alone at rest; under the mouse a raised plate and a gold cross.
    close.cross = close:CreateTexture(nil, "OVERLAY", nil, 7)
    close.cross:SetTexture(DIR .. "close.png")
    close.cross:SetPoint("CENTER"); close.cross:SetSize(13, 13)
    close.cross:SetVertexColor(unpack(C.cross))
    close.plate = Slice(close, close, { 0, 0, 0, 0 }, "button", "HIGHLIGHT", 0)
    close.plate:Tint(Lift(C.raised, 1 / 0.70))
    close.rim = Slice(close, close, { 0, 0, 0, 0 }, "rim5", "HIGHLIGHT", 1, true)
    close.rim:Tint(unpack(C.border))
    close.hot = close:CreateTexture(nil, "HIGHLIGHT", nil, 7)
    close.hot:SetTexture(DIR .. "close.png")
    close.hot:SetPoint("CENTER"); close.hot:SetSize(13, 13)
    close.hot:SetVertexColor(unpack(C.gold))
    close.plate:SetShown(true); close.rim:SetShown(true)
    item.closeButton = close
    return close
end

-- Hover: an extra rim (and a soft warm lift) in the HIGHLIGHT layer, so it
-- follows the mouse without touching the addon's own OnEnter scripts.
local function Hover(item, rimColor, lift)
    local v = item.visuals
    Show(Part(item, "hoverRim", "rim5", "HIGHLIGHT", 1, true), unpack(rimColor or C.hoverRim))
    if lift then Show(Part(item, "hoverLift", "button", "HIGHLIGHT", 0, false, "ADD"), 0.16, 0.11, 0.05, 1)
    else Off(v, "hoverLift") end
end

function Clean:Paint(frame)
    local item = self.items[frame]
    if not item or item.painting then return end
    item.painting = true
    if not self:On() then
        if item.covered then GiveBack(item); item.covered = nil end
        item.painting = nil
        return
    end
    CoverLegacy(item)
    item.covered = true
    local v, role = item.visuals, item.role
    local disabled = frame.IsEnabled and not frame:IsEnabled() or false
    local pressed = item.pressed and not disabled or false
    local selected = item.selected and item.selected() and true or false
    local hoverable = not disabled

    if role == "window" then
        Show(Part(item, "shadow", "shadow", "BACKGROUND", -8), 1, 1, 1, 1)
        Show(Part(item, "fill", "window", "BACKGROUND", -3), 1, 1, 1, 1)
        Show(Part(item, "rim", "rim8", "BORDER", 1, true), unpack(C.lineStrong))
        if item.heading then
            if not item.headingInk then item.headingInk = { item.heading:GetTextColor() } end
            item.heading:SetTextColor(unpack(C.title))
        end
        CloseButton(item):Show()
    elseif role == "card" then
        Show(Part(item, "fill", "panel", "BACKGROUND", -3), Lift(C.panel, 1 / 0.84))
        Show(Part(item, "rim", "rim6", "BORDER", 1, true), unpack(C.line))
    elseif role == "well" then
        Show(Part(item, "fill", "well", "BACKGROUND", -3), 1, 1, 1, 1)
        Show(Part(item, "rim", "rim5", "BORDER", 1, true), unpack(C.wellRim))
    elseif role == "group" then
        -- A segmented control or stepper: an inset well; its cells light up.
        Show(Part(item, "fill", "well", "BACKGROUND", -3), 1, 1, 1, 1)
        Show(Part(item, "rim", "rim5", "BORDER", 1, true), unpack(C.line))
    elseif role == "cell" then
        if selected then
            Show(Part(item, "glow", "glow", "BACKGROUND", -7, true), C.gold[1], C.gold[2], C.gold[3], disabled and 0 or 0.45)
            Show(Part(item, "fill", "tab_selected", "BACKGROUND", -3), 1, 1, 1, 1)
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), C.gold[1], C.gold[2], C.gold[3], disabled and 0.5 or 1)
        elseif pressed then
            Off(v, "glow")
            Show(Part(item, "fill", "button_down", "BACKGROUND", -3), Lift(C.raised, 1 / 0.70))
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), unpack(C.gold))
        else
            Off(v, "glow", "fill", "rim")
        end
        if hoverable and not selected then Hover(item, nil, true) else Off(v, "hoverRim", "hoverLift") end
    elseif role == "tab" then
        if selected then
            Show(Part(item, "glow", "glow", "BACKGROUND", -7, true), C.gold[1], C.gold[2], C.gold[3], 0.6)
            Show(Part(item, "fill", "tab_selected", "BACKGROUND", -3), 1, 1, 1, 1)
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), unpack(C.gold))
            Off(v, "hoverRim", "hoverLift")
        else
            Off(v, "glow")
            Show(Part(item, "fill", "tab", "BACKGROUND", -3), Lift(C.tabFill, 1.12))
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), unpack(C.border))
            Hover(item, nil, true)
        end
    elseif role == "sidetab" then
        if selected then
            Show(Part(item, "glow", "glow", "BACKGROUND", -7, true), C.gold[1], C.gold[2], C.gold[3], 0.6)
            Show(Part(item, "fill", "tab_selected", "BACKGROUND", -3), 1, 1, 1, 1)
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), unpack(C.gold))
            Off(v, "hoverRim", "hoverLift")
        else
            Off(v, "glow")
            Show(Part(item, "fill", "button", "BACKGROUND", -3), Lift(C.raised, 1 / 0.70))
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), unpack(C.border))
            Hover(item, nil, true)
        end
        local icon = item.icon
        if icon and not item.iconShape then
            local w, h = icon:GetSize()
            item.iconShape = { w = w, h = h, coords = { 0.03125, 0.96875, 0.03125, 0.96875 } }
            if item.mask and icon.RemoveMaskTexture then icon:RemoveMaskTexture(item.mask) end
            icon:SetSize(28, 28)
            if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        end
    elseif role == "check" then
        local checked = frame.GetChecked and frame:GetChecked() and true or false
        Show(Part(item, "fill", "tile", "BACKGROUND", -3), 1, 1, 1, disabled and 0.6 or 1)
        local rim = checked and C.gold or C.border
        Show(Part(item, "rim", "rim3", "BORDER", 1, true), rim[1], rim[2], rim[3], disabled and 0.5 or 1)
        if hoverable and not checked then Hover(item, nil, false) else Off(v, "hoverRim", "hoverLift") end
        local tick = item.tick
        if not tick then
            tick = frame:CreateTexture(nil, "OVERLAY", nil, 7)
            tick:SetTexture(DIR .. "check.png")
            tick:SetPoint("TOPLEFT", item.anchor, "TOPLEFT", item.inset[1] - 2, -item.inset[2] + 2)
            tick:SetPoint("BOTTOMRIGHT", item.anchor, "BOTTOMRIGHT", -item.inset[3] + 2, item.inset[4] - 2)
            item.tick = tick
        end
        local shade = disabled and 0.55 or 1
        tick:SetVertexColor(C.gold[1] * shade, C.gold[2] * shade, C.gold[3] * shade, 1)
        tick:SetAlpha(checked and 1 or 0); tick:SetShown(checked)
    else -- button
        local ink
        if item.kind == "primary" then
            local shade = disabled and 0.55 or pressed and 0.80 or 1
            Show(Part(item, "fill", "tab_selected", "BACKGROUND", -3), shade, shade, shade, 1)
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), C.gold[1], C.gold[2], C.gold[3], disabled and 0.5 or 1)
            Off(v, "glow")
            if hoverable then
                Show(Part(item, "hoverGlow", "glow", "HIGHLIGHT", -1, true), C.gold[1], C.gold[2], C.gold[3], 0.35)
                Hover(item, C.gold, true)
            else
                Off(v, "hoverGlow", "hoverRim", "hoverLift")
            end
            ink = disabled and C.faint or C.goldInk
        elseif selected then
            Show(Part(item, "glow", "glow", "BACKGROUND", -7, true), C.gold[1], C.gold[2], C.gold[3], disabled and 0 or 0.6)
            Show(Part(item, "fill", "tab_selected", "BACKGROUND", -3), 1, 1, 1, 1)
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), unpack(C.gold))
            Off(v, "hoverRim", "hoverLift", "hoverGlow")
            ink = C.goldInk
        else
            Off(v, "glow", "hoverGlow")
            Show(Part(item, "fill", pressed and "button_down" or "button", "BACKGROUND", -3),
                Lift(C.raised, 1 / 0.70, disabled and 0.6 or 1))
            local rim = pressed and C.gold or C.border
            Show(Part(item, "rim", "rim5", "BORDER", 1, true), rim[1], rim[2], rim[3], disabled and 0.5 or 1)
            if hoverable then Hover(item, nil, true) else Off(v, "hoverRim", "hoverLift") end
            ink = disabled and C.faint or C.text
        end
        SetInk(item, frame.GetFontString and frame:GetFontString(), ink)
    end
    item.painting = nil
end

-- A heading that takes a Clean ink (key of Clean.colors) while Clean is on.
function Clean:Text(fs, key)
    if not fs or not fs.SetTextColor then return end
    self.texts[fs] = self.texts[fs] or {}
    self.texts[fs].key = key
    self:PaintText(fs)
end
function Clean:PaintText(fs)
    local text = self.texts[fs]
    if not text then return end
    if self:On() then
        if not text.saved then text.saved = { fs:GetTextColor() } end
        fs:SetTextColor(unpack(C[text.key]))
    elseif text.saved then
        fs:SetTextColor(unpack(text.saved))
        text.saved = nil
    end
end

function Clean:Refresh()
    for frame in pairs(self.items) do self:Paint(frame) end
    for fs in pairs(self.texts) do self:PaintText(fs) end
end

-- Give every surface back to the Legacy art untouched.
function Clean:Restore()
    self.suspended = true
    self:Refresh()
    self.suspended = nil
end

-- Inks for text the window colours itself (cells, text tabs).
function Clean:Ink(key)
    if self:On() then return C[key] end
end

-- The look of the addon's own windows: "legacy" or "clean".
Clean.themes = { { "Legacy", "legacy" }, { "Clean Forever", "clean" } }
function A.SetOptionsTheme(value)
    if value ~= "clean" then value = "legacy" end
    if not A.db or A.db.optionsTheme == value then return end
    A.db.optionsTheme = value
    Clean:Refresh()
    if A.RefreshOptions then A.RefreshOptions() end
end
