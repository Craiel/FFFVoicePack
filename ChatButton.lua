-- The button that opens the menu: in the main chat window's column of buttons, above the chat menu button,
-- drawn like the game's own chat buttons. It shows the speaker crossed out while the voice pack is off.
local addonName, ns = ...

local L, Voice, Menu = ns.L, ns.Voice, ns.Menu

local ChatButton = {}
ns.ChatButton = ChatButton

local button

function ChatButton.Update()
    local atlas = Voice.IsEnabled() and "chatframe-button-icon-speaker-on" or "chatframe-button-icon-speaker-off"
    button.Icon:SetAtlas(atlas)
end

function ChatButton.Start()
    button = CreateFrame("Button", "FFFVoicePackChatButton", ChatFrameMenuButton:GetParent())
    button:SetSize(27, 26)
    button:SetPoint("BOTTOM", ChatFrameMenuButton, "TOP", 0, 2)
    button:SetNormalAtlas("chatframe-button-up")
    button:SetPushedAtlas("chatframe-button-down")
    button:SetHighlightAtlas("chatframe-button-highlight", "ADD")
    button.Icon = button:CreateTexture(nil, "OVERLAY")
    button.Icon:SetSize(15, 15)
    button.Icon:SetPoint("CENTER")
    button:SetScript("OnMouseDown", function(self) self.Icon:SetPoint("CENTER", -1, -2) end)
    button:SetScript("OnMouseUp", function(self) self.Icon:SetPoint("CENTER") end)
    button:SetScript("OnClick", function() Menu.Toggle() end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(C_AddOns.GetAddOnMetadata(addonName, "Title"), 1, 1, 1)
        GameTooltip:AddLine(L["Voice pack and emotes"])
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    ChatButton.Update()
    Menu.SetAnchor(button)
end
