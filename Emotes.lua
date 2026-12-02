local _, ns = ...

local UnitFactionGroup = UnitFactionGroup

local Emotes = {}
ns.Emotes = Emotes

-- The faction emotes: each character only has its own faction's.
local FACTION_EMOTE = { FORTHEALLIANCE = "Alliance", FORTHEHORDE = "Horde" }

local list

-- Every emote the game has a command for, sorted by command. Built on first use, once the faction is known.
function Emotes.List()
    if list then
        return list
    end
    local speaks = {}
    for _, token in ipairs(TextEmoteSpeechList) do
        speaks[token] = true
    end
    for token in pairs(FACTION_EMOTE) do
        speaks[token] = true
    end
    local faction = UnitFactionGroup("player")
    list = {}
    local seen = {}
    for i = 1, MAXEMOTEINDEX do
        local token, command = _G["EMOTE" .. i .. "_TOKEN"], _G["EMOTE" .. i .. "_CMD1"]
        if token and command and not seen[token] and (FACTION_EMOTE[token] or faction) == faction then
            seen[token] = true
            list[#list + 1] = { token = token, command = command, speaks = speaks[token], search = command:lower() }
        end
    end
    table.sort(list, function(a, b) return a.search < b.search end)
    return list
end

function Emotes.Perform(emote)
    C_ChatInfo.PerformEmote(emote.token)
end
