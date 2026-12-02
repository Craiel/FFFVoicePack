-- The emotes tab: every emote of the game, favourites first, those the character speaks marked, and a switch
-- to show only those.
local _, ns = ...
-- luacheck: globals FFFVoicePackDB

local L, Emotes = ns.L, ns.Emotes

local EmoteTab = {}
ns.EmoteTab = EmoteTab

local list
local query = ""

local function Search(text, keepScroll)
    query = text
    local favorites, rest = {}, {}
    local speakingOnly = FFFVoicePackDB.speakingOnly
    for _, emote in ipairs(Emotes.List()) do
        if (query == "" or emote.search:find(query, 1, true)) and (emote.speaks or not speakingOnly) then
            local bucket = FFFVoicePackDB.emoteFavorites[emote.token] and favorites or rest
            bucket[#bucket + 1] = emote
        end
    end
    for _, emote in ipairs(rest) do
        favorites[#favorites + 1] = emote
    end
    list.SetEntries(favorites, keepScroll)
end

local function BuildFilter(corner)
    local filter = CreateFrame("CheckButton", nil, corner, "UICheckButtonTemplate")
    filter:SetSize(22, 22)
    filter.Text:SetFontObject("GameFontNormalSmall")
    filter.Text:SetText(L["Voice emotes only"])
    -- The label sits left of the box, so the pair ends at the menu's right edge.
    filter.Text:ClearAllPoints()
    filter.Text:SetPoint("RIGHT", filter, "LEFT", -2, 1)
    filter:SetPoint("RIGHT")
    filter:SetScript("OnShow", function(self) self:SetChecked(FFFVoicePackDB.speakingOnly) end)
    filter:SetScript("OnClick", function(self)
        FFFVoicePackDB.speakingOnly = self:GetChecked()
        Search(query)
    end)
    filter:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Show only emotes your character speaks."], 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    filter:SetScript("OnLeave", GameTooltip_Hide)
end

local handlers = {
    init = function(row, emote)
        row.Text:SetText(emote.command)
        row.Action:SetAtlas("common-icon-sound")
        row.Action:SetShown(emote.speaks == true)
        row.Star:SetShown(FFFVoicePackDB.emoteFavorites[emote.token] ~= nil)
    end,
    click = function(emote, mouseButton)
        if mouseButton == "RightButton" then
            FFFVoicePackDB.emoteFavorites[emote.token] = not FFFVoicePackDB.emoteFavorites[emote.token] or nil
            Search(query, true)
        else
            Emotes.Perform(emote)
        end
    end,
    tooltip = function(emote)
        GameTooltip:SetText(emote.command, NORMAL_FONT_COLOR:GetRGB())
        if emote.speaks then
            GameTooltip:AddLine(L["Speaks"], 1, 1, 1)
        end
        GameTooltip:AddLine(L["Click: perform"], GREEN_FONT_COLOR:GetRGB())
        GameTooltip:AddLine(L["Right-click: favourite"], GREEN_FONT_COLOR:GetRGB())
    end,
}

function EmoteTab.Build(pane, corner)
    BuildFilter(corner)
    list = ns.CreateList(pane, handlers)
    list:SetAllPoints()
    return { Search = Search, UseFirst = list.UseFirst }
end
