local addonName, ns = ...
-- luacheck: globals FFFVoicePackDB

local GetTime, PlaySoundFile, StopSound, issecretvalue = GetTime, PlaySoundFile, StopSound, issecretvalue
local IsInGroup, IsInRaid, IsInGuild = IsInGroup, IsInRaid, IsInGuild
local format, tonumber, next, pairs = string.format, tonumber, next, pairs

local L = ns.L

-- Chat format other players' copies listen for: "#fff001: <text>". Keep it stable.
local CHAT_PATTERN = "^#fff(%d%d%d)"
-- Addon message that stops a line for everyone on a channel: "stop:001", under PREFIX. Keep both stable.
local PREFIX = "FFFVoicePack"
local STOP_FORMAT = "stop:%03d"
local STOP_PATTERN = "^stop:(%d%d%d)$"
local SOUND_PATH = "Interface\\AddOns\\" .. addonName .. "\\sounds\\%s.mp3"
local PLAY_DELAY = 2
local SEND_DELAY = 2
-- The channel a line came on, by the chat event that brought it; a stop goes back there.
local EVENT_CHANNEL = {
    CHAT_MSG_SAY = "SAY", CHAT_MSG_YELL = "YELL", CHAT_MSG_GUILD = "GUILD",
    CHAT_MSG_PARTY = "PARTY", CHAT_MSG_PARTY_LEADER = "PARTY", CHAT_MSG_RAID = "RAID", CHAT_MSG_RAID_LEADER = "RAID",
}
-- How often to look whether playing lines have ended, and how long a line has to start before it is looked at.
local WATCH_EVERY = 0.2
local WATCH_AFTER = 0.5
-- Without C_Sound.IsPlaying a line counts as playing this long, unless stopped.
local LONGEST = 15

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
-- The line the player last picked to hear.
local ownId
-- Lines playing now: id -> { handles = { sound handle, ... }, channel = where it came from, nil for the player's
-- own, started = GetTime() }.
local playing = {}
local watcher

-- Called with no arguments when a line starts or stops playing.
Voice.OnChange = nil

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

local function Changed()
    if Voice.OnChange then
        Voice.OnChange()
    end
end

local function StillPlaying(entry, now)
    if now - entry.started < WATCH_AFTER then
        return true
    end
    if not (C_Sound and C_Sound.IsPlaying) then
        return now - entry.started < LONGEST
    end
    for _, handle in pairs(entry.handles) do
        if C_Sound.IsPlaying(handle) then
            return true
        end
    end
    return false
end

-- Drops lines that have ended; stops looking once none plays.
local function Watch(self, elapsed)
    self.wait = (self.wait or 0) - elapsed
    if self.wait > 0 then
        return
    end
    self.wait = WATCH_EVERY
    local now, ended = GetTime(), false
    for id, entry in pairs(playing) do
        if not StillPlaying(entry, now) then
            playing[id] = nil
            ended = true
        end
    end
    if not next(playing) then
        self:Hide()
    end
    if ended then
        Changed()
    end
end

local function Start(id, channel)
    local willPlay, handle = PlaySoundFile(format(SOUND_PATH, Voice.Code(id)))
    if not willPlay or not handle then
        return
    end
    local entry = playing[id]
    if entry then
        entry.handles[#entry.handles + 1] = handle
        entry.channel = entry.channel or channel
    else
        entry = { handles = { handle } }
        entry.channel = channel
        playing[id] = entry
    end
    entry.started = GetTime()
    watcher:Show()
    Changed()
end

-- Silences a line here. Returns where it came from, nil for the player's own.
local function Silence(id)
    local entry = playing[id]
    for _, handle in pairs(entry.handles) do
        StopSound(handle)
    end
    playing[id] = nil
    Changed()
    return entry.channel
end

-- Nil when the line is not playing; else the channel it came on, SELF for the player's own.
function Voice.Playing(id)
    local entry = playing[id]
    return entry and (entry.channel or "SELF") or nil
end

-- A line someone sent on channel, the player's own included: at most one every PLAY_DELAY seconds.
function Voice.Play(id, channel)
    if not ns.Lines[id] or not FFFVoicePackDB.enabled then
        return
    end
    local now = GetTime()
    if now - lastPlay < PLAY_DELAY then
        return
    end
    lastPlay = now
    Start(id, channel)
end

-- A line the player picked to hear: plays at once, cutting off the one they picked before.
function Voice.Listen(id)
    if not ns.Lines[id] or not FFFVoicePackDB.enabled then
        return
    end
    local own = ownId and playing[ownId]
    if own and not own.channel then
        Silence(ownId)
    end
    ownId = id
    Start(id, nil)
end

-- Stops a playing line. One that came on a channel stops for everyone there with the addon too.
-- Returns why it could not reach them, or nil.
function Voice.Stop(id)
    if not playing[id] then
        return nil
    end
    local channel = Silence(id)
    if not channel then
        return nil
    end
    if C_ChatInfo.InChatMessagingLockdown() then
        return L["The game is blocking addon chat right now."]
    end
    C_ChatInfo.SendAddonMessage(PREFIX, format(STOP_FORMAT, id), channel)
    return nil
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

-- A stop from someone on a channel ends that line here, if it came from a channel; the player's own listening
-- is theirs to stop.
local function OnAddonMessage(prefix, message)
    if issecretvalue(prefix) or issecretvalue(message) or prefix ~= PREFIX then
        return
    end
    local code = message:match(STOP_PATTERN)
    local id = code and tonumber(code)
    local entry = id and playing[id]
    if entry and entry.channel then
        Silence(id)
    end
end

local function OnEvent(_, event, message, ...)
    -- Chat text can be secret during encounters; it cannot be read then.
    if issecretvalue(message) then
        return
    end
    if event == "CHAT_MSG_ADDON" then
        OnAddonMessage(message, ...)
        return
    end
    local id = message:match(CHAT_PATTERN)
    if id then
        Voice.Play(tonumber(id), EVENT_CHANNEL[event])
    end
end

function Voice.Start()
    watcher = CreateFrame("Frame")
    watcher:Hide()
    watcher:SetScript("OnUpdate", Watch)

    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    local listener = CreateFrame("Frame")
    for event in pairs(EVENT_CHANNEL) do
        listener:RegisterEvent(event)
    end
    listener:RegisterEvent("CHAT_MSG_ADDON")
    listener:SetScript("OnEvent", OnEvent)
end
