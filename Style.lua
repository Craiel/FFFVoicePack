-- The look: dark rounded plates with a thin bronze outline and tan text at rest, gold on hover and for the
-- current choice, grey when unavailable. The plates are two white nine-slice textures (tools/rounded.mjs),
-- tinted here.
local addonName, ns = ...

local Style = {}
ns.Style = Style

Style.GOLD = { 1, 0.82, 0 }
Style.TAN = { 0.83, 0.71, 0.52 }
Style.DIM = { 0.62, 0.58, 0.50 }
Style.OFF = { 0.42, 0.42, 0.42 }
Style.TEXT = { 1, 1, 1 }
Style.MEDIA = "Interface\\AddOns\\" .. addonName .. "\\media\\"

-- The corners of round.png and ring.png, kept whole when a plate stretches.
local SLICE = 9

local FILL = { 0.07, 0.065, 0.06, 0.9 }
local FIELD_FILL = { 0.02, 0.02, 0.025, 0.75 }
local EDGE = { 0.55, 0.42, 0.26, 0.9 }
local EDGE_LIT = { 0.9, 0.7, 0.32, 1 }
local EDGE_OFF = { 0.3, 0.3, 0.3, 0.8 }

local function Sliced(frame, file, layer, color)
    local texture = frame:CreateTexture(nil, layer)
    texture:SetTexture(Style.MEDIA .. file)
    texture:SetTextureSliceMargins(SLICE, SLICE, SLICE, SLICE)
    texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    texture:SetAllPoints()
    texture:SetVertexColor(unpack(color))
    return texture
end

-- A rounded plate drawn on frame; field makes it the darker plate of a text field.
function Style.Box(frame, field)
    return {
        fill = Sliced(frame, "round.png", "BACKGROUND", field and FIELD_FILL or FILL),
        edge = Sliced(frame, "ring.png", "BORDER", EDGE),
    }
end

-- Colours a box's outline: lit (gold), off (grey), or at rest.
function Style.Edge(box, lit, off)
    box.edge:SetVertexColor(unpack(off and EDGE_OFF or lit and EDGE_LIT or EDGE))
end

-- How far a switch's colour at rest brightens toward white under the mouse.
local HOVER_LIGHTEN = 0.35

local function Color(plate)
    if plate.off then
        return Style.OFF
    elseif plate.lit then
        return Style.GOLD
    elseif plate:IsMouseOver() then
        -- A switch (a plate with idle) stays in its own colour, only brighter, so a click shows its new state at
        -- once; other plates light up gold.
        local idle = plate.idle
        if not idle then
            return Style.GOLD
        end
        return {
            idle[1] + (1 - idle[1]) * HOVER_LIGHTEN,
            idle[2] + (1 - idle[2]) * HOVER_LIGHTEN,
            idle[3] + (1 - idle[3]) * HOVER_LIGHTEN,
        }
    end
    return plate.idle or Style.TAN
end

-- Redraws a plate from its state: lit (the current choice, or a switch that is on), off (unavailable), idle (its
-- colour at rest; set it on switches).
local function Paint(plate)
    Style.Edge(plate.box, plate.lit or plate:IsMouseOver(), plate.off)
    local r, g, b = unpack(Color(plate))
    if plate.Glyph then
        plate.Glyph:SetVertexColor(r, g, b)
    end
    if plate.Label then
        plate.Label:SetTextColor(r, g, b)
    end
end

-- A button drawn as a plate. Set lit, off or idle, then call plate:Paint().
function Style.Plate(parent, width, height)
    local plate = CreateFrame("Button", nil, parent)
    plate:SetSize(width, height or width)
    plate.box = Style.Box(plate)
    plate.Paint = Paint
    plate:SetMotionScriptsWhileDisabled(true)
    plate:HookScript("OnEnter", Paint)
    plate:HookScript("OnLeave", Paint)
    return plate
end

-- A plate showing one of the addon's line icons.
function Style.Glyph(plate, file, size)
    plate.Glyph = plate:CreateTexture(nil, "OVERLAY")
    plate.Glyph:SetTexture(Style.MEDIA .. file)
    plate.Glyph:SetPoint("CENTER")
    plate.Glyph:SetSize(size, size)
    plate:Paint()
end

-- A plate with a word on it, as wide as the word needs unless the plate's width is set later.
function Style.Label(plate, text)
    plate.Label = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    plate.Label:SetPoint("CENTER")
    plate.Label:SetText(text)
    plate:SetWidth(math.ceil(plate.Label:GetStringWidth()) + 24)
    plate:Paint()
end

-- A tooltip with a gold title and white lines; a line given as { text, r, g, b } takes that colour.
function Style.Tooltip(owner, anchor, title, ...)
    GameTooltip:SetOwner(owner, anchor)
    GameTooltip:SetText(title, unpack(Style.GOLD))
    for i = 1, select("#", ...) do
        local line = select(i, ...)
        if type(line) == "table" then
            GameTooltip:AddLine(line[1], line[2], line[3], line[4], true)
        elseif line then
            GameTooltip:AddLine(line, 1, 1, 1, true)
        end
    end
    GameTooltip:Show()
end
