-- The bronze rim of Forever's action buttons ("UI-HUD-ActionBar-Frame"), cut into four corners and four edges
-- so it fits a box of any size.
local _, ns = ...

local ATLAS = "UI-HUD-ActionBar-Frame"
-- The art is 55 units a side. The line starts 3 units in, corners are 12 units, edges 6 deep. Each edge is
-- stretched from a stretch of it without scratches or notches.
local SIDE, INSET, CORNER, DEPTH = 55, 3, 12, 6
local RUN = { top = { 16, 39 }, bottom = { 16, 40 }, left = { 19, 43 }, right = { 12, 36 } }

-- How far inside the rim's outer edge a fill starts.
ns.RIM_FILL = 2.75

local info

local function SetShownParts(rim)
    local on = rim.on and rim.sized
    for n = 1, 4 do
        rim[n]:SetShown(on)
    end
    rim[5]:SetShown(on and rim.roomX)
    rim[6]:SetShown(on and rim.roomX)
    rim[7]:SetShown(on and rim.roomY)
    rim[8]:SetShown(on and rim.roomY)
end

-- Parts: 1-4 corners (top left, top right, bottom left, bottom right), 5 top, 6 bottom, 7 left, 8 right.
local function Layout(holder, width, height)
    local rim = holder.rim
    local left, top = info.leftTexCoord, info.topTexCoord
    local spanX, spanY = info.rightTexCoord - left, info.bottomTexCoord - top
    local function U(x) return left + spanX * x / SIDE end
    local function V(y) return top + spanY * y / SIDE end

    -- In small boxes (18 px high buttons) the corners shrink to meet in the middle.
    local cornerX, cornerY = math.min(CORNER, width / 2), math.min(CORNER, height / 2)
    rim[1]:SetSize(cornerX, cornerY)
    rim[1]:SetTexCoord(U(0), U(cornerX), V(0), V(cornerY))
    rim[2]:SetSize(cornerX, cornerY)
    rim[2]:SetTexCoord(U(SIDE - cornerX), U(SIDE), V(0), V(cornerY))
    rim[3]:SetSize(cornerX, cornerY)
    rim[3]:SetTexCoord(U(0), U(cornerX), V(SIDE - cornerY), V(SIDE))
    rim[4]:SetSize(cornerX, cornerY)
    rim[4]:SetTexCoord(U(SIDE - cornerX), U(SIDE), V(SIDE - cornerY), V(SIDE))

    rim[5]:SetTexCoord(U(RUN.top[1]), U(RUN.top[2]), V(0), V(DEPTH))
    rim[6]:SetTexCoord(U(RUN.bottom[1]), U(RUN.bottom[2]), V(SIDE - DEPTH), V(SIDE))
    rim[7]:SetTexCoord(U(0), U(DEPTH), V(RUN.left[1]), V(RUN.left[2]))
    rim[8]:SetTexCoord(U(SIDE - DEPTH), U(SIDE), V(RUN.right[1]), V(RUN.right[2]))
    rim.roomX, rim.roomY = width - 2 * CORNER > 0.01, height - 2 * CORNER > 0.01
    rim.sized = true
    SetShownParts(rim)
end

local POINTS = {
    { "TOPLEFT" }, { "TOPRIGHT" }, { "BOTTOMLEFT" }, { "BOTTOMRIGHT" },
    { "TOPLEFT", CORNER, 0, "TOPRIGHT", -CORNER, 0 },
    { "BOTTOMLEFT", CORNER, 0, "BOTTOMRIGHT", -CORNER, 0 },
    { "TOPLEFT", 0, -CORNER, "BOTTOMLEFT", 0, CORNER },
    { "TOPRIGHT", 0, -CORNER, "BOTTOMRIGHT", 0, CORNER },
}

-- A rim on frame, its outer edge on the frame's edge. additive: a glow drawn over the rim (hover, lit).
function ns.Rim(frame, layer, additive)
    info = info or C_Texture.GetAtlasInfo(ATLAS)
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetPoint("TOPLEFT", -INSET, INSET)
    holder:SetPoint("BOTTOMRIGHT", INSET, -INSET)
    local rim = { on = true }
    for n, point in ipairs(POINTS) do
        local part = frame:CreateTexture(nil, layer)
        part:SetTexture(info.file or info.filename)
        if additive then
            part:SetBlendMode("ADD")
        end
        part:SetPoint(point[1], holder, point[1], point[2] or 0, point[3] or 0)
        if point[4] then
            part:SetPoint(point[4], holder, point[4], point[5], point[6])
            if n <= 6 then
                part:SetHeight(DEPTH)
            else
                part:SetWidth(DEPTH)
            end
        end
        part:Hide()
        rim[n] = part
    end
    holder.rim = rim
    holder:SetScript("OnSizeChanged", Layout)
    local width, height = holder:GetSize()
    if width > 0 and height > 0 then
        Layout(holder, width, height)
    end
    return rim
end

function ns.RimShown(rim, shown)
    rim.on = shown
    SetShownParts(rim)
end

function ns.RimColor(rim, r, g, b, a)
    for n = 1, 8 do
        rim[n]:SetVertexColor(r, g, b, a)
    end
end
