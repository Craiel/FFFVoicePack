-- The pop-up beside the chat: a tab for the voice pack and one for emotes, a search over the shown tab, and its
-- list. It is drawn like the game's own chat menu, so it reads as part of the chat.
local _, ns = ...
-- luacheck: globals FFFVoicePackDB

local L = ns.L

local WIDTH, HEIGHT = 380, 460
-- The game's menu art reaches past the frame on each side.
local ART_X, ART_Y = 10, 3
local INSET = 8
local GAP = 12

local Menu = {}
ns.Menu = Menu

local frame, anchor
local tabs = {}
local TAB_ORDER = { "voice", "emotes" }
local TAB_LABEL = { voice = L["Voice pack"], emotes = L["Emotes"] }
local TAB_MODULE = { voice = ns.VoiceTab, emotes = ns.EmoteTab }

local function ShownTab()
    return tabs[FFFVoicePackDB.tab] or tabs.voice
end

local function Search()
    ShownTab().Search(frame.Search:GetText():lower())
end

local function ShowTab(key)
    key = tabs[key] and key or "voice"
    FFFVoicePackDB.tab = key
    for tabKey, tab in pairs(tabs) do
        tab.button:SetSelected(tabKey == key)
        tab.pane:SetShown(tabKey == key)
    end
    frame.Search:SetText("")
    Search()
end

-- Opens beside the button, over the chat, and grows away from the screen edge the button is nearer.
local function Place()
    frame:ClearAllPoints()
    local x, y = anchor:GetCenter()
    local right = x and x > UIParent:GetWidth() / 2
    local top = y and y > UIParent:GetHeight() / 2
    local vertical = top and "TOP" or "BOTTOM"
    if right then
        frame:SetPoint(vertical .. "RIGHT", anchor, vertical .. "LEFT", -GAP, 0)
    else
        frame:SetPoint(vertical .. "LEFT", anchor, vertical .. "RIGHT", GAP, 0)
    end
end

-- A click anywhere but the menu and the button that opened it closes the menu.
local function OnGlobalMouseDown()
    if not frame:IsMouseOver() and not anchor:IsMouseOver() then
        frame:Hide()
    end
end

local function AddTab(key, previous)
    local button = CreateFrame("Button", nil, frame, "MinimalTabTemplate")
    button.Text:SetText(TAB_LABEL[key])
    button:SetWidth(button.Text:GetStringWidth() + 40)
    if previous then
        button:SetPoint("LEFT", previous, "RIGHT", 2, 0)
    else
        button:SetPoint("TOPLEFT", INSET, 0)
    end
    button:SetScript("OnClick", function() ShowTab(key) end)

    local pane = CreateFrame("Frame", nil, frame)
    pane:SetPoint("TOPLEFT", frame.Search, "BOTTOMLEFT", -6, -6)
    pane:SetPoint("BOTTOMRIGHT", -INSET, INSET)
    -- The tab's own switch sits at the right end of the tab row.
    local corner = CreateFrame("Frame", nil, pane)
    corner:SetSize(1, 1)
    corner:SetPoint("RIGHT", frame, "TOPRIGHT", -INSET, -button:GetHeight() / 2)

    local tab = TAB_MODULE[key].Build(pane, corner)
    tab.button, tab.pane = button, pane
    tabs[key] = tab
    return button
end

local function Build()
    frame = CreateFrame("Frame", "FFFVoicePackMenu", UIParent)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()
    table.insert(UISpecialFrames, frame:GetName())

    local art = frame:CreateTexture(nil, "BACKGROUND")
    art:SetAtlas("common-dropdown-bg")
    art:SetPoint("TOPLEFT", -ART_X, ART_Y)
    art:SetPoint("BOTTOMRIGHT", ART_X, -ART_Y)
    art:SetAlpha(0.925)

    frame.Search = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
    frame.Search:SetHeight(20)
    frame.Search:SetPoint("TOPLEFT", INSET + 6, -44)
    frame.Search:SetPoint("TOPRIGHT", -INSET, -44)
    frame.Search:HookScript("OnTextChanged", Search)
    -- Enter uses the top match: type "dance", press Enter.
    frame.Search:HookScript("OnEnterPressed", function() ShownTab().UseFirst() end)

    local previous
    for _, key in ipairs(TAB_ORDER) do
        previous = AddTab(key, previous)
    end

    frame:SetScript("OnShow", function()
        frame:RegisterEvent("GLOBAL_MOUSE_DOWN")
        ShowTab(FFFVoicePackDB.tab)
    end)
    frame:SetScript("OnHide", function()
        frame:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        frame.Search:ClearFocus()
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

-- The button the menu opens beside.
function Menu.SetAnchor(button)
    anchor = button
end
