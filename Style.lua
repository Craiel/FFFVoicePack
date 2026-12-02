-- The look: dark plates with the bronze rim of Forever's action buttons, tan at rest, gold on hover and for
-- the current choice, grey when unavailable.
local addonName, ns = ...

local Style = {}
ns.Style = Style

Style.GOLD = { 1, 0.82, 0 }
Style.TAN = { 0.83, 0.71, 0.52 }
Style.DIM = { 0.62, 0.58, 0.50 }
Style.OFF = { 0.42, 0.42, 0.42 }
Style.TEXT = { 1, 1, 1 }
Style.DIM_HEX = "9e9480"
Style.MEDIA = "Interface\\AddOns\\" .. addonName .. "\\media\\"

local PLATE = { 0.06, 0.06, 0.065, 0.92 }
local FIELD = { 0.03, 0.045, 0.05, 0.65 }
local GLOW = { 1, 0.75, 0.45, 0.6 }

-- A filled box with the rim on frame. Style.Glow(box, shown) lights its rim.
function Style.Box(frame, field)
    local box = { frame = frame }
    box.fill = frame:CreateTexture(nil, "BACKGROUND")
    box.fill:SetColorTexture(unpack(field and FIELD or PLATE))
    box.fill:SetPoint("TOPLEFT", ns.RIM_FILL, -ns.RIM_FILL)
    box.fill:SetPoint("BOTTOMRIGHT", -ns.RIM_FILL, ns.RIM_FILL)
    box.rim = ns.Rim(frame, "BORDER")
    return box
end

function Style.Glow(box, shown)
    if not box.glow then
        if not shown then
            return
        end
        box.glow = ns.Rim(box.frame, "ARTWORK", true)
        ns.RimColor(box.glow, unpack(GLOW))
    end
    ns.RimShown(box.glow, shown)
end

local function Color(plate)
    if plate.off then
        return Style.OFF
    elseif plate.lit or plate:IsMouseOver() then
        return Style.GOLD
    end
    return plate.idle or Style.TAN
end

-- Redraws a plate from its state: lit (the current choice), off (unavailable), idle (its colour at rest).
local function Paint(plate)
    Style.Glow(plate.box, (plate.lit or plate:IsMouseOver()) and not plate.off)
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
    plate:SetWidth(math.ceil(plate.Label:GetStringWidth()) + 18)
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
