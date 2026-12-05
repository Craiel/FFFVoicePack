-- The emotes tab: every emote of the game, favourites first, those the character speaks marked, and a switch
-- to show only those.
local _, ns = ...
-- luacheck: globals FFFVoicePackDB

local L, Emotes, Style = ns.L, ns.Emotes, ns.Style

local PLATE_HEIGHT = 20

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
        -- The speaker greys out while the character cannot speak.
        row.Action:SetVertexColor(unpack(Emotes.Mute() and Style.OFF or Style.TAN))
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
            local mute = Emotes.Mute()
            if mute then
                GameTooltip:AddLine(mute, unpack(Style.OFF))
            else
                GameTooltip:AddLine(L["Speaks"], 1, 1, 1)
            end
        end
        GameTooltip:AddLine(L["Click: perform"], unpack(Style.TAN))
        GameTooltip:AddLine(L["Right-click: favourite"], unpack(Style.DIM))
    end,
}

-- Builds the tab into pane (under the search box), its switch into corner (right end of the tab row); research
-- runs the menu's search again. Returns the tab: Search, UseFirst and top, the height above its list.
function EmoteTab.Build(pane, corner, research)
    BuildFilter(corner, research)
    list = ns.CreateList(pane, handlers)
    list:SetAllPoints()
    -- Taking a form, leaving it, dying or coming back greys the speakers out or lights them up while the tab shows.
    pane:SetScript("OnShow", function()
        pane:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
        pane:RegisterEvent("PLAYER_DEAD")
        pane:RegisterEvent("PLAYER_ALIVE")
        pane:RegisterEvent("PLAYER_UNGHOST")
        UpdateFilter()
        list.Refresh()
    end)
    pane:SetScript("OnHide", pane.UnregisterAllEvents)
    pane:SetScript("OnEvent", list.Refresh)
    return { Search = Search, UseFirst = list.UseFirst, top = 0 }
end
