-- The menu the chat button opens: a tab for the voice pack and one for emotes, the shown tab's switch and match
-- count, a search over the shown tab, and its list. It opens next to the button, so it never covers the chat.
local _, ns = ...
-- luacheck: globals FFFVoicePackDB

local L, Style = ns.L, ns.Style

local WIDTH = 360
local ROWS = 14
local INSET = 8
-- Room above the tab row; the menu art covers about 5 of it, leaving GAP in view, as between tabs and search.
local TOP = 11
local BOTTOM = 12
local PLATE_HEIGHT = 20
local SEARCH_HEIGHT = 22
local GAP = 6
-- Room between the plates of the tab row.
local PLATE_GAP = 4
-- The game's menu art reaches past the frame on each side.
local ART_X, ART_Y = 10, 3
-- Room between the button and the menu.
local DISTANCE = 8

local Menu = {}
ns.Menu = Menu

local frame, anchor
local tabs = {}
local TAB_ORDER = { "voice", "emotes" }
local TAB_LABEL = { voice = L["Voice pack"], emotes = L["Emotes"] }
local TAB_MODULE = { voice = ns.VoiceTab, emotes = ns.EmoteTab }

local function ShownTab()
    return tabs[FFFVoicePackDB.tab]
end

local function Search()
    frame.Count:SetText(ShownTab().Search(frame.Search:GetText():lower()))
end

local function ShowTab(key)
    key = tabs[key] and key or "voice"
    FFFVoicePackDB.tab = key
    for tabKey, tab in pairs(tabs) do
        tab.plate.lit = tabKey == key
        tab.plate:Paint()
        tab.pane:SetShown(tabKey == key)
    end
    frame.Search:SetText("")
    Search()
end

-- Opens where it was shift-dragged to, if it was. Else above the button when that is in the lower half of the
-- screen, else below, lined up with the side of the button that faces the middle of the screen.
local function Place()
    frame:ClearAllPoints()
    local saved = FFFVoicePackDB.menuPosition
    if saved then
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", saved.x, saved.y)
        return
    end
    local x, y = anchor:GetCenter()
    local side = x > UIParent:GetWidth() / 2 and "RIGHT" or "LEFT"
    if y > UIParent:GetHeight() / 2 then
        frame:SetPoint("TOP" .. side, anchor, "BOTTOM" .. side, 0, -DISTANCE)
    else
        frame:SetPoint("BOTTOM" .. side, anchor, "TOP" .. side, 0, DISTANCE)
    end
end

-- Shift-drag moves the menu; it then opens where it was left until a shift-right-click puts it back by the button.
local function OnDragStart(self)
    if IsShiftKeyDown() then
        self.moving = true
        self:StartMoving()
    end
end

local function OnDragStop(self)
    if not self.moving then
        return
    end
    self.moving = nil
    self:StopMovingOrSizing()
    FFFVoicePackDB.menuPosition = { x = math.floor(self:GetLeft() + 0.5), y = math.floor(self:GetTop() + 0.5) }
    Place()
end

local function OnMouseUp(_, mouseButton)
    if mouseButton == "RightButton" and IsShiftKeyDown() then
        FFFVoicePackDB.menuPosition = nil
        Place()
    end
end

-- A click anywhere but the menu and the button that opened it closes the menu, unless it is pinned.
local function OnGlobalMouseDown()
    if not FFFVoicePackDB.pinned and not frame:IsMouseOver() and not anchor:IsMouseOver() then
        frame:Hide()
    end
end

local function BuildSearch()
    local field = CreateFrame("Frame", nil, frame)
    field:SetHeight(SEARCH_HEIGHT)
    field:SetPoint("TOPLEFT", INSET, -(TOP + PLATE_HEIGHT + GAP))
    field:SetPoint("TOPRIGHT", -INSET, -(TOP + PLATE_HEIGHT + GAP))
    field.box = Style.Box(field, true)
    frame.SearchField = field

    local search = CreateFrame("EditBox", nil, field)
    search:SetAllPoints()
    search:SetAutoFocus(false)
    search:SetFontObject("GameFontHighlight")
    search:SetTextInsets(8, 22, 0, 0)
    frame.Search = search

    local placeholder = field:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    placeholder:SetPoint("LEFT", 9, 0)
    placeholder:SetTextColor(unpack(Style.DIM))
    placeholder:SetText(SEARCH)

    -- An x that empties the field, drawn as two crossed lines.
    local clear = CreateFrame("Button", nil, field)
    clear:SetSize(16, 16)
    clear:SetPoint("RIGHT", -4, 0)
    clear:SetFrameLevel(search:GetFrameLevel() + 2)
    clear:Hide()
    local lines = {}
    for _, degrees in ipairs({ 45, -45 }) do
        local line = clear:CreateTexture(nil, "OVERLAY")
        line:SetColorTexture(1, 1, 1)
        line:SetSize(10, 1.5)
        line:SetPoint("CENTER")
        line:SetRotation(math.rad(degrees))
        lines[#lines + 1] = line
    end
    local function PaintClear(color)
        for _, line in ipairs(lines) do
            line:SetVertexColor(unpack(color))
        end
    end
    PaintClear(Style.DIM)
    clear:SetScript("OnEnter", function() PaintClear(Style.GOLD) end)
    clear:SetScript("OnLeave", function() PaintClear(Style.DIM) end)
    clear:SetScript("OnClick", function()
        search:SetText("")
        search:ClearFocus()
    end)

    search:SetScript("OnTextChanged", function(self)
        local empty = self:GetText() == ""
        placeholder:SetShown(empty)
        clear:SetShown(not empty)
        Search()
    end)
    search:SetScript("OnEditFocusGained", function() Style.Edge(field.box, true) end)
    search:SetScript("OnEditFocusLost", function() Style.Edge(field.box, false) end)
    -- Enter uses the top match: type "dance", press Enter.
    search:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        ShownTab().UseFirst()
    end)
    -- Escape empties the field first, then closes the menu.
    search:SetScript("OnEscapePressed", function(self)
        if self:GetText() ~= "" then
            self:SetText("")
        else
            self:ClearFocus()
            frame:Hide()
        end
    end)
end

local function PinTooltip(plate)
    Style.Tooltip(plate, "ANCHOR_RIGHT", FFFVoicePackDB.pinned and L["Pinned"] or L["Not pinned"],
        FFFVoicePackDB.pinned and L["The menu stays open when you click elsewhere. Click to unpin."]
        or L["A click elsewhere closes the menu. Click to keep it open."])
end

-- A pin at the right end of the tab row; a pinned menu stays open until closed with its button or Escape.
local function BuildPin()
    local pin = Style.Plate(frame, PLATE_HEIGHT)
    pin:SetPoint("TOPRIGHT", -INSET, -TOP)
    pin.idle = Style.DIM
    pin.lit = FFFVoicePackDB.pinned
    Style.Glyph(pin, "pin.png", 12)
    pin:SetScript("OnClick", function(self)
        FFFVoicePackDB.pinned = not FFFVoicePackDB.pinned
        self.lit = FFFVoicePackDB.pinned
        self:Paint()
        PinTooltip(self)
    end)
    pin:HookScript("OnEnter", PinTooltip)
    pin:HookScript("OnLeave", GameTooltip_Hide)
end

local function AddTab(key, previous)
    local plate = Style.Plate(frame, 10, PLATE_HEIGHT)
    Style.Label(plate, TAB_LABEL[key])
    if previous then
        plate:SetPoint("LEFT", previous, "RIGHT", PLATE_GAP, 0)
    else
        plate:SetPoint("TOPLEFT", INSET, -TOP)
    end
    plate:SetScript("OnClick", function() ShowTab(key) end)

    local pane = CreateFrame("Frame", nil, frame)
    pane:SetPoint("TOPLEFT", frame.SearchField, "BOTTOMLEFT", 0, -GAP)
    pane:SetPoint("BOTTOMRIGHT", -INSET, BOTTOM)
    -- The tab's own switch sits at the right end of the tab row, left of the pin.
    local corner = CreateFrame("Frame", nil, pane)
    corner:SetSize(1, PLATE_HEIGHT)
    corner:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -(INSET + PLATE_HEIGHT + PLATE_GAP), -TOP)

    local tab = TAB_MODULE[key].Build(pane, corner, Search)
    tab.plate, tab.pane = plate, pane
    tabs[key] = tab
    return plate
end

local function Build()
    frame = CreateFrame("Frame", "FFFVoicePackMenu", UIParent)
    -- Same layer as bags and the character window, so the world map and other full windows cover it; a click
    -- brings it in front of the windows on its layer.
    frame:SetFrameStrata("MEDIUM")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetDontSavePosition(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", OnDragStart)
    frame:SetScript("OnDragStop", OnDragStop)
    frame:SetScript("OnMouseUp", OnMouseUp)
    frame:Hide()
    table.insert(UISpecialFrames, frame:GetName())

    local art = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    art:SetAtlas("common-dropdown-bg")
    art:SetPoint("TOPLEFT", -ART_X, ART_Y)
    art:SetPoint("BOTTOMRIGHT", ART_X, -ART_Y)
    art:SetAlpha(0.925)

    BuildSearch()
    BuildPin()
    local previous
    for _, key in ipairs(TAB_ORDER) do
        previous = AddTab(key, previous)
    end

    -- Every tab gets the same height, so the menu does not jump when switching.
    local tallest = 0
    for _, tab in pairs(tabs) do
        tallest = math.max(tallest, tab.top)
    end
    frame:SetSize(WIDTH, TOP + PLATE_HEIGHT + GAP + SEARCH_HEIGHT + GAP + tallest
        + ROWS * ns.LIST_ROW_HEIGHT + BOTTOM)

    frame.Count = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.Count:SetTextColor(unpack(Style.DIM))
    frame.Count:SetPoint("RIGHT", frame, "TOPRIGHT", -(INSET + 2 * PLATE_HEIGHT + PLATE_GAP + GAP),
        -(TOP + PLATE_HEIGHT / 2))

    frame:SetScript("OnShow", function()
        frame:RegisterEvent("GLOBAL_MOUSE_DOWN")
        anchor.lit = true
        anchor:Paint()
        ShowTab(FFFVoicePackDB.tab)
    end)
    frame:SetScript("OnHide", function()
        frame:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        frame.Search:ClearFocus()
        anchor.lit = false
        anchor:Paint()
    end)
    frame:SetScript("OnEvent", OnGlobalMouseDown)
end

-- Shows the menu on the tab given (or the last one shown), or hides it when that tab is already showing.
function Menu.Toggle(key)
    if not frame then
        Build()
    end
    if frame:IsShown() and (not key or key == FFFVoicePackDB.tab) then
        frame:Hide()
        return
    end
    if key then
        FFFVoicePackDB.tab = key
    end
    if frame:IsShown() then
        ShowTab(key)
    else
        Place()
        frame:Show()
    end
end

-- The plate button the menu opens from; it stays lit while the menu is open.
function Menu.SetAnchor(button)
    anchor = button
end
