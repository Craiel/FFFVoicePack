local addonName, ns = ...
-- luacheck: globals FFFVoicePackDB

local GetTime, PlaySoundFile, StopSound, issecretvalue = GetTime, PlaySoundFile, StopSound, issecretvalue
local IsInGroup, IsInRaid, IsInGuild = IsInGroup, IsInRaid, IsInGuild
local format, tonumber = string.format, tonumber

local L = ns.L

-- Chat format other players' copies listen for: "#fff001: <text>". Keep it stable.
local CHAT_PATTERN = "^#fff(%d%d%d)"
local SOUND_PATH = "Interface\\AddOns\\" .. addonName .. "\\sounds\\%s.mp3"
local PLAY_DELAY = 2
local SEND_DELAY = 2
local CHAT_EVENTS = {
    "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD",
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
}

local Voice = {}
ns.Voice = Voice

-- Where a click on a line goes. SELF plays it for the player only; the rest are chat types.
Voice.CHANNELS = { "SELF", "SAY", "PARTY", "RAID", "GUILD" }

-- Why a channel cannot be used now, or nil when it can.
local CLOSED = {
    PARTY = function() return not IsInGroup() and L["You are not in a group."] end,
    RAID = function() return not IsInRaid() and L["You are not in a raid."] end,
    GUILD = function() return not IsInGuild() and L["You are not in a guild."] end,
}

local lastPlay, lastSend = 0, 0
local ownHandle

function Voice.Code(id)
    return format("fff%03d", id)
end

function Voice.IsEnabled()
    return FFFVoicePackDB.enabled
end

function Voice.SetEnabled(enabled)
    FFFVoicePackDB.enabled = enabled
end

function Voice.ChannelClosed(channel)
    local closed = CLOSED[channel]
    return closed and closed() or nil
end

-- A line someone sent, the player's own included: at most one every PLAY_DELAY seconds.
function Voice.Play(id)
    if not ns.Lines[id] or not FFFVoicePackDB.enabled then
        return
    end
    local now = GetTime()
    if now - lastPlay < PLAY_DELAY then
        return
    end
    lastPlay = now
    PlaySoundFile(format(SOUND_PATH, Voice.Code(id)))
end

-- A line the player picked to hear: plays at once, cutting off the one they picked before.
function Voice.Listen(id)
    if not ns.Lines[id] or not FFFVoicePackDB.enabled then
        return
    end
    if ownHandle then
        StopSound(ownHandle)
    end
    local _, handle = PlaySoundFile(format(SOUND_PATH, Voice.Code(id)))
    ownHandle = handle
end

-- Plays or sends a line on a channel. Returns why it did not, or nil.
-- The sender hears a sent line too: the game echoes the message back as a chat event.
function Voice.Send(id, channel)
    local text = ns.Lines[id]
    if not text then
        return nil
    end
    if not FFFVoicePackDB.enabled then
        return L["The voice pack is off."]
    end
    if channel == "SELF" then
        Voice.Listen(id)
        return nil
    end
    local closed = Voice.ChannelClosed(channel)
    if closed then
        return closed
    end
    if C_ChatInfo.InChatMessagingLockdown() then
        return L["The game is blocking addon chat right now."]
    end
    local now = GetTime()
    if now - lastSend < SEND_DELAY then
        return L["One line every 2 seconds at most."]
    end
    lastSend = now
    C_ChatInfo.SendChatMessage("#" .. Voice.Code(id) .. ": " .. text, channel)
    return nil
end

local function OnChatMessage(_, _, message)
    -- Chat text can be secret during encounters; it cannot be read then.
    if issecretvalue(message) then
        return
    end
    local id = message:match(CHAT_PATTERN)
    if id then
        Voice.Play(tonumber(id))
    end
end

function Voice.Start()
    local listener = CreateFrame("Frame")
    for _, event in ipairs(CHAT_EVENTS) do
        listener:RegisterEvent(event)
    end
    listener:SetScript("OnEvent", OnChatMessage)
end
