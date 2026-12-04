local addonName, ns = ...
-- luacheck: globals FFFVoicePackDB

local DEFAULTS = {
    enabled = true,
    channel = "SELF",       -- where a click on a line goes: SELF or a chat type
    tab = "voice",          -- the menu's last tab: voice or emotes
    speakingOnly = false,   -- the emotes tab shows only emotes the character speaks
    pinned = false,         -- the menu stays open on a click elsewhere
}

local function LoadSaved()
    -- Data saved by the Ace3 versions of the addon has no "enabled" field and is dropped.
    if type(FFFVoicePackDB) ~= "table" or FFFVoicePackDB.enabled == nil then
        FFFVoicePackDB = {}
    end
    for key, value in pairs(DEFAULTS) do
        if FFFVoicePackDB[key] == nil then
            FFFVoicePackDB[key] = value
        end
    end
    FFFVoicePackDB.favorites = FFFVoicePackDB.favorites or {}             -- [line id] = true
    FFFVoicePackDB.emoteFavorites = FFFVoicePackDB.emoteFavorites or {}   -- [emote token] = true
end

EventUtil.ContinueOnAddOnLoaded(addonName, function()
    LoadSaved()
    ns.Voice.Start()
    ns.ChatButton.Start()
end)
