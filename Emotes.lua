local _, ns = ...

local UnitFactionGroup, UnitIsDeadOrGhost = UnitFactionGroup, UnitIsDeadOrGhost
local GetShapeshiftFormID = GetShapeshiftFormID

local Emotes = {}
ns.Emotes = Emotes

-- The faction emotes: each character only has its own faction's.
local FACTION_EMOTE = { FORTHEALLIANCE = "Alliance", FORTHEHORDE = "Horde" }

-- Commands the game knows that have no emote behind them in WoW Forever (its EmotesText table, build
-- 1.60.1.71309): performing one does nothing, so they are left out. MOUNTSPECIAL is not a text emote but works
-- while mounted, so it stays.
local NO_EMOTE = {
    UNUSED = true, READ = true, WINCE = true, HUZZAH = true, IMPRESSED = true, MAGNIFICENT = true,
    QUACK = true, LEAN = true, FORTHEALLIANCE = true, FORTHEHORDE = true,
}

-- Forms that swap the character's model for an animal's (GetShapeshiftFormID): the character does not speak
-- in them. Stances, auras, stealth and shadowform keep the model and the voice.
local MUTE_FORM = {
    [1] = true,     -- cat
    [2] = true,     -- tree of life
    [3] = true,     -- travel
    [4] = true,     -- aquatic
    [5] = true,     -- bear
    [8] = true,     -- dire bear
    [16] = true,    -- ghost wolf
    [27] = true,    -- swift flight
    [29] = true,    -- flight
    [31] = true,    -- moonkin
    [35] = true,    -- moonkin
    [36] = true,    -- treant
}

local list

-- Why the character cannot speak emotes now, or nil when it can: an animal form, or dead.
function Emotes.Mute()
    local form = GetShapeshiftFormID()
    if form and MUTE_FORM[form] then
        return ns.L["Your character does not speak in this form."]
    elseif UnitIsDeadOrGhost("player") then
        return ns.L["Your character does not speak while dead."]
    end
    return nil
end

-- Every emote the game has a command for, but those in NO_EMOTE, sorted by command. Built on first use, once
-- the faction is known.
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
        if token and command and not seen[token] and not NO_EMOTE[token]
            and (FACTION_EMOTE[token] or faction) == faction then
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
