-- The scrolling list both tabs show: one line per entry with an optional dim code, the text, an optional
-- icon or button, and a star for favourites. What a line holds and does comes from the tab.
local _, ns = ...

local ROW_HEIGHT = 20
local ICON_SIZE = 14
local CODE_GAP = 4

local function OnRowClick(row, mouseButton)
    row.handlers.click(row:GetElementData(), mouseButton)
end

local function OnRowEnter(row)
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    row.handlers.tooltip(row:GetElementData())
    GameTooltip:Show()
end

local function OnActionClick(button)
    local row = button:GetParent()
    row.handlers.action.click(row:GetElementData())
end

local function OnActionEnter(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(button:GetParent().handlers.action.tip, 1, 1, 1)
    GameTooltip:Show()
end

local function BuildRow(row, handlers)
    row.handlers = handlers
    row:SetHeight(ROW_HEIGHT)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", OnRowClick)
    row:SetScript("OnEnter", OnRowEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row.Star = row:CreateTexture(nil, "OVERLAY")
    row.Star:SetAtlas("auctionhouse-icon-favorite")
    row.Star:SetSize(ICON_SIZE, ICON_SIZE)
    row.Star:SetPoint("RIGHT", -4, 0)

    -- A button on lines that have an action of their own, else an icon that only marks the line.
    if handlers.action then
        row.Action = CreateFrame("Button", nil, row)
        row.Action:SetSize(ICON_SIZE + 4, ICON_SIZE + 4)
        row.Action:SetNormalAtlas(handlers.action.atlas)
        row.Action:SetHighlightAtlas(handlers.action.atlas, "ADD")
        row.Action:SetScript("OnClick", OnActionClick)
        row.Action:SetScript("OnEnter", OnActionEnter)
        row.Action:SetScript("OnLeave", GameTooltip_Hide)
        row.Action:SetPoint("RIGHT", row.Star, "LEFT", -4, 0)
    else
        row.Action = row:CreateTexture(nil, "OVERLAY")
        row.Action:SetSize(ICON_SIZE, ICON_SIZE)
        row.Action:SetPoint("RIGHT", row.Star, "LEFT", -6, 0)
    end

    row.Code = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.Code:SetPoint("LEFT", 6, 0)
    row.Code:SetWidth(handlers.codeWidth or 0.1)
    row.Code:SetJustifyH("LEFT")

    row.Text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.Text:SetPoint("LEFT", row.Code, "RIGHT", handlers.codeWidth and CODE_GAP or 0, 0)
    row.Text:SetPoint("RIGHT", row.Action, "LEFT", -4, 0)
    row.Text:SetJustifyH("LEFT")
    row.Text:SetWordWrap(false)
end

-- handlers: init(row, entry) fills a row; click(entry, mouseButton); tooltip(entry) adds GameTooltip lines;
-- codeWidth for a column of codes before the text; action = { atlas, tip, click(entry) } for a button per line.
function ns.CreateList(parent, handlers)
    local list = CreateFrame("Frame", nil, parent)

    list.ScrollBox = CreateFrame("Frame", nil, list, "WowScrollBoxList")
    list.ScrollBox:SetPoint("TOPLEFT")
    list.ScrollBox:SetPoint("BOTTOMRIGHT", -14, 0)
    list.ScrollBar = CreateFrame("EventFrame", nil, list, "MinimalScrollBar")
    list.ScrollBar:SetPoint("TOPLEFT", list.ScrollBox, "TOPRIGHT", 4, -2)
    list.ScrollBar:SetPoint("BOTTOMLEFT", list.ScrollBox, "BOTTOMRIGHT", 4, 2)

    local view = CreateScrollBoxListLinearView()
    view:SetElementInitializer("Button", function(row, entry)
        if not row.Text then
            BuildRow(row, handlers)
        end
        handlers.init(row, entry)
    end)
    view:SetElementExtent(ROW_HEIGHT)
    ScrollUtil.InitScrollBoxListWithScrollBar(list.ScrollBox, list.ScrollBar, view)

    list.Empty = list:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    list.Empty:SetPoint("TOP", 0, -12)
    list.Empty:SetText(ns.L["No matches"])

    -- keepScroll keeps the list where it was: for a change to a line, not a new search.
    function list.SetEntries(entries, keepScroll)
        list.ScrollBox:SetDataProvider(CreateDataProvider(entries),
            keepScroll and ScrollBoxConstants.RetainScrollPosition or ScrollBoxConstants.DiscardScrollPosition)
        list.Empty:SetShown(#entries == 0)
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
