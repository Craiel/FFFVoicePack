-- The button that opens the menu, docked to the right edge of the main chat window at its top, so it moves and
-- hides with the chat. It is grey while the voice pack is off.
local addonName, ns = ...

local L, Voice, Menu, Style = ns.L, ns.Voice, ns.Menu, ns.Style

local SIZE = 30
-- The chat's border is drawn 4 px outside its background; the button keeps 8 px clear of it and lines up
-- with its top.
local OFFSET_X, OFFSET_Y = 12, 4

local ChatButton = {}
ns.ChatButton = ChatButton

local button

function ChatButton.Update()
    button.idle = not Voice.IsEnabled() and Style.OFF or nil
    button:Paint()
end

function ChatButton.Start()
    button = Style.Plate(DEFAULT_CHAT_FRAME, SIZE)
    button:SetPoint("TOPLEFT", DEFAULT_CHAT_FRAME.Background, "TOPRIGHT", OFFSET_X, OFFSET_Y)
    button:SetFrameLevel(DEFAULT_CHAT_FRAME:GetFrameLevel() + 10)
    Style.Glyph(button, "emote.png", SIZE - 12)
    button:SetScript("OnClick", function() Menu.Toggle() end)
    button:HookScript("OnEnter", function(self)
        Style.Tooltip(self, "ANCHOR_RIGHT", C_AddOns.GetAddOnMetadata(addonName, "Title"), L["Voice pack and emotes"])
    end)
    button:HookScript("OnLeave", GameTooltip_Hide)
    Menu.SetAnchor(button)
    ChatButton.Update()
end
