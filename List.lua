-- The scrolling list both tabs show: one line per entry with an optional dim code, the text, an optional
-- icon or button, and a star for favourites. What a line holds and does comes from the tab.
local _, ns = ...

local Style = ns.Style

local ROW_HEIGHT = 22
local GLYPH = 11
local HOVER_ALPHA = 0.08

ns.LIST_ROW_HEIGHT = ROW_HEIGHT

local function TextColor(row)
    return row:IsMouseOver() and Style.GOLD or (row.favorite and Style.TAN or Style.TEXT)
end

local function OnRowClick(row, mouseButton)
    row.handlers.click(row:GetElementData(), mouseButton)
end

local function OnRowEnter(row)
    row.Hover:Show()
    row.Text:SetTextColor(unpack(Style.GOLD))
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    row.handlers.tooltip(row:GetElementData())
    GameTooltip:Show()
end

local function OnRowLeave(row)
    row.Hover:Hide()
    row.Text:SetTextColor(unpack(TextColor(row)))
    GameTooltip:Hide()
end

-- An action's glyph or tip: a value, or a function of the line's entry.
local function ForEntry(value, entry)
    if type(value) == "function" then
        return value(entry)
    end
    return value
end

local function ActionTooltip(button)
    local row = button:GetParent()
    Style.Tooltip(button, "ANCHOR_RIGHT", ForEntry(row.handlers.action.tip, row:GetElementData()))
end

local function OnActionClick(button)
    local row = button:GetParent()
    row.handlers.action.click(row:GetElementData())
    if button:IsMouseOver() then
        ActionTooltip(button)
    end
end

local function OnActionEnter(button)
    button:GetParent().Hover:Show()
    button.Glyph:SetVertexColor(unpack(Style.GOLD))
    ActionTooltip(button)
end

local function OnActionLeave(button)
    local row = button:GetParent()
    row.Hover:SetShown(row:IsMouseOver())
    button.Glyph:SetVertexColor(unpack(Style.DIM))
    GameTooltip:Hide()
end

local function Glyph(parent, file)
    local glyph = parent:CreateTexture(nil, "OVERLAY")
    glyph:SetTexture(Style.MEDIA .. file)
    glyph:SetSize(GLYPH, GLYPH)
    return glyph
end

local function BuildRow(row, handlers)
    row.handlers = handlers
    row:SetHeight(ROW_HEIGHT)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", OnRowClick)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", OnRowLeave)

    row.Hover = row:CreateTexture(nil, "BACKGROUND")
    row.Hover:SetAllPoints()
    row.Hover:SetColorTexture(1, 1, 1, HOVER_ALPHA)
    row.Hover:Hide()

    row.Star = Glyph(row, "star.png")
    row.Star:SetVertexColor(unpack(Style.GOLD))
    row.Star:SetPoint("RIGHT", -6, 0)

    -- A button on lines that have an action of their own, else an icon that only marks the line.
    if handlers.action then
        row.Action = CreateFrame("Button", nil, row)
        row.Action:SetSize(GLYPH + 8, GLYPH + 8)
        row.Action.Glyph = Glyph(row.Action, "play.png")
        row.Action.Glyph:SetPoint("CENTER")
        row.Action.Glyph:SetVertexColor(unpack(Style.DIM))
        row.Action:SetScript("OnClick", OnActionClick)
        row.Action:SetScript("OnEnter", OnActionEnter)
        row.Action:SetScript("OnLeave", OnActionLeave)
        row.Action:SetPoint("RIGHT", row.Star, "LEFT", -4, 0)
    else
        row.Action = Glyph(row, handlers.badge)
        row.Action:SetVertexColor(unpack(Style.TAN))
        row.Action:SetPoint("RIGHT", row.Star, "LEFT", -8, 0)
    end

    row.Code = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.Code:SetTextColor(unpack(Style.DIM))
    row.Code:SetPoint("LEFT", 8, 0)
    row.Code:SetWidth(handlers.codeWidth or 0.1)
    row.Code:SetJustifyH("LEFT")

    row.Text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.Text:SetPoint("LEFT", row.Code, "RIGHT", handlers.codeWidth and 6 or 0, 0)
    row.Text:SetPoint("RIGHT", row.Action, "LEFT", -6, 0)
    row.Text:SetJustifyH("LEFT")
    row.Text:SetWordWrap(false)
end

-- handlers: init(row, entry) fills a row and sets row.favorite; click(entry, mouseButton); tooltip(entry) fills
-- GameTooltip; codeWidth for a column of codes before the text; action = { glyph, tip, click(entry) } for a
-- button per line, glyph and tip each a value or a function of the entry; or badge = a glyph a line may show.
function ns.CreateList(parent, handlers)
    local list = CreateFrame("Frame", nil, parent)

    list.ScrollBox = CreateFrame("Frame", nil, list, "WowScrollBoxList")
    list.ScrollBox:SetPoint("TOPLEFT")
    list.ScrollBox:SetPoint("BOTTOMRIGHT", -12, 0)
    list.ScrollBar = CreateFrame("EventFrame", nil, list, "MinimalScrollBar")
    list.ScrollBar:SetPoint("TOPLEFT", list.ScrollBox, "TOPRIGHT", 2, -2)
    list.ScrollBar:SetPoint("BOTTOMLEFT", list.ScrollBox, "BOTTOMRIGHT", 2, 2)

    local function Fill(row, entry)
        handlers.init(row, entry)
        row.Star:SetShown(row.favorite)
        row.Text:SetTextColor(unpack(TextColor(row)))
        if handlers.action then
            row.Action.Glyph:SetTexture(Style.MEDIA .. ForEntry(handlers.action.glyph, entry))
            if GameTooltip:IsOwned(row.Action) then
                ActionTooltip(row.Action)
            end
        end
    end

    local view = CreateScrollBoxListLinearView()
    view:SetElementInitializer("Button", function(row, entry)
        if not row.Text then
            BuildRow(row, handlers)
        end
        Fill(row, entry)
    end)
    view:SetElementExtent(ROW_HEIGHT)
    ScrollUtil.InitScrollBoxListWithScrollBar(list.ScrollBox, list.ScrollBar, view)

    list.Empty = list:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    list.Empty:SetTextColor(unpack(Style.DIM))
    list.Empty:SetPoint("TOP", 0, -12)
    list.Empty:SetText(ns.L["No matches"])

    -- keepScroll keeps the list where it was: for a change to a line, not a new search.
    function list.SetEntries(entries, keepScroll)
        list.ScrollBox:SetDataProvider(CreateDataProvider(entries),
            keepScroll and ScrollBoxConstants.RetainScrollPosition or ScrollBoxConstants.DiscardScrollPosition)
        list.Empty:SetShown(#entries == 0)
    end

    -- Redraws the lines on show, for a change in what they show that leaves the list as it is.
    function list.Refresh()
        list.ScrollBox:ForEachFrame(function(row)
            Fill(row, row:GetElementData())
        end)
    end

    -- Uses the top line, as a left click would.
    function list.UseFirst()
        local first = list.ScrollBox:GetDataProvider():Find(1)
        if first then
            handlers.click(first, "LeftButton")
        end
    end

    return list
end
