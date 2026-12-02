-- The emotes tab: every emote of the game, favourites first, those the character speaks marked, and a switch
-- to show only those.
local _, ns = ...
-- luacheck: globals FFFVoicePackDB

local L, Emotes, Style = ns.L, ns.Emotes, ns.Style

local PLATE_HEIGHT = 18

local EmoteTab = {}
ns.EmoteTab = EmoteTab

local list, filterPlate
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
    return #favorites
end

local function UpdateFilter()
    filterPlate.lit = FFFVoicePackDB.speakingOnly
    filterPlate:Paint()
end

local function FilterTooltip(plate)
    Style.Tooltip(plate, "ANCHOR_RIGHT", L["Voice emotes only"], L["Show only emotes your character speaks."])
end

local function BuildFilter(corner, research)
    filterPlate = Style.Plate(corner, PLATE_HEIGHT)
    filterPlate:SetPoint("RIGHT")
    filterPlate.idle = Style.DIM
    Style.Glyph(filterPlate, "filter.png", 10)
    filterPlate:SetScript("OnClick", function(self)
        FFFVoicePackDB.speakingOnly = not FFFVoicePackDB.speakingOnly
        UpdateFilter()
        research()
        FilterTooltip(self)
    end)
    filterPlate:HookScript("OnEnter", FilterTooltip)
    filterPlate:HookScript("OnLeave", GameTooltip_Hide)
end

local handlers = {
    badge = "voice.png",
    init = function(row, emote)
        row.Text:SetText(emote.command)
        row.Action:SetShown(emote.speaks == true)
        row.favorite = FFFVoicePackDB.emoteFavorites[emote.token] == true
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
        GameTooltip:SetText(emote.command, unpack(Style.GOLD))
        if emote.speaks then
            GameTooltip:AddLine(L["Speaks"], 1, 1, 1)
        end
        GameTooltip:AddLine(L["Click: perform"], unpack(Style.TAN))
        GameTooltip:AddLine(L["Right-click: favourite"], unpack(Style.DIM))
    end,
}

-- Builds the tab into pane, its switch into corner (right end of the tab row). The list starts under the
-- search box; research runs the menu's search again.
function EmoteTab.Build(pane, corner, search, research)
    BuildFilter(corner, research)
    list = ns.CreateList(pane, handlers)
    list:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -6)
    list:SetPoint("BOTTOMRIGHT")
    pane:SetScript("OnShow", UpdateFilter)
    return { Search = Search, UseFirst = list.UseFirst, top = 0 }
end
