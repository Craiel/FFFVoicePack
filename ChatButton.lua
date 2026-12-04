-- The button that opens the menu, docked to the right edge of the main chat window at its top, so it moves and
-- hides with the chat. It is grey while the voice pack is off. Shift-drag moves it; it stays where it was put,
-- relative to the chat, until a shift-right-click docks it again.
local addonName, ns = ...

local L, Voice, Menu, Style = ns.L, ns.Voice, ns.Menu, ns.Style

local SIZE = 30
-- The chat's border is drawn 4 px outside its background; the button keeps 8 px clear of it and lines up
-- with its top.
local OFFSET_X, OFFSET_Y = 12, 4

local ChatButton = {}
ns.ChatButton = ChatButton

local button

-- Puts the button at its saved offset from the chat's top right corner, or docks it.
local function Place()
    local offset = FFFVoicePackDB.buttonOffset
    button:ClearAllPoints()
    if offset then
        button:SetPoint("TOPLEFT", DEFAULT_CHAT_FRAME.Background, "TOPRIGHT", offset.x, offset.y)
    else
        button:SetPoint("TOPLEFT", DEFAULT_CHAT_FRAME.Background, "TOPRIGHT", OFFSET_X, OFFSET_Y)
    end
end

local function OnDragStart(self)
    if IsShiftKeyDown() then
        self.moving = true
        self:StartMoving()
    end
end

-- Saves where the button was dropped as an offset from the chat, so it keeps moving with the chat.
local function OnDragStop(self)
    if not self.moving then
        return
    end
    self.moving = nil
    self:StopMovingOrSizing()
    local background = DEFAULT_CHAT_FRAME.Background
    local scale = self:GetEffectiveScale() / background:GetEffectiveScale()
    FFFVoicePackDB.buttonOffset = {
        x = math.floor(self:GetLeft() * scale - background:GetRight() + 0.5),
        y = math.floor(self:GetTop() * scale - background:GetTop() + 0.5),
    }
    Place()
end

local function OnClick(_, mouseButton)
    if IsShiftKeyDown() then
        if mouseButton == "RightButton" then
            FFFVoicePackDB.buttonOffset = nil
            Place()
        end
        return
    end
    if mouseButton == "LeftButton" then
        Menu.Toggle()
    end
end

function ChatButton.Update()
    button.idle = not Voice.IsEnabled() and Style.OFF or nil
    button:Paint()
end

function ChatButton.Start()
    button = Style.Plate(DEFAULT_CHAT_FRAME, SIZE)
    button:SetFrameLevel(DEFAULT_CHAT_FRAME:GetFrameLevel() + 10)
    button:SetMovable(true)
    button:SetClampedToScreen(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    Place()
    Style.Glyph(button, "emote.png", SIZE - 12)
    button:SetScript("OnClick", OnClick)
    button:SetScript("OnDragStart", OnDragStart)
    button:SetScript("OnDragStop", OnDragStop)
    button:HookScript("OnEnter", function(self)
        Style.Tooltip(self, "ANCHOR_RIGHT", C_AddOns.GetAddOnMetadata(addonName, "Title"), L["Voice pack and emotes"],
            { L["Shift-drag: move"], unpack(Style.DIM) }, { L["Shift-right-click: back to the chat"], unpack(Style.DIM) })
    end)
    button:HookScript("OnLeave", GameTooltip_Hide)
    Menu.SetAnchor(button)
    ChatButton.Update()
end
