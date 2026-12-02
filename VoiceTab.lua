-- The voice pack tab: where a click sends a line (yourself, say, party, raid or guild), the sound switch, and
-- every line, favourites first.
local _, ns = ...
-- luacheck: globals FFFVoicePackDB

local L, Voice = ns.L, ns.Voice
local format = string.format

local CHANNEL_LABEL = { SELF = L["Me"], SAY = SAY, PARTY = PARTY, RAID = RAID, GUILD = GUILD }
local STRIP_HEIGHT = 22
local STRIP_GAP = 4

local VoiceTab = {}
ns.VoiceTab = VoiceTab

local entries = {}
local channelButtons = {}
local list, soundButton
local query = ""

local function ShowError(message)
    if message then
        UIErrorsFrame:AddExternalErrorMessage(message)
    end
end

local function ChannelColor(channel)
    if Voice.ChannelClosed(channel) then
        return GRAY_FONT_COLOR
    end
    local info = ChatTypeInfo[channel]
    return info and CreateColor(info.r, info.g, info.b) or HIGHLIGHT_FONT_COLOR
end

local function UpdateChannels()
    for channel, button in pairs(channelButtons) do
        button.Text:SetTextColor(ChannelColor(channel):GetRGB())
        button.Selected:SetShown(channel == FFFVoicePackDB.channel)
    end
end

local function UpdateSound()
    local enabled = Voice.IsEnabled()
    soundButton:SetNormalAtlas(enabled and "chatframe-button-icon-speaker-on" or "chatframe-button-icon-speaker-off")
end

local function Search(text, keepScroll)
    query = text
    local favorites, rest = {}, {}
    for _, entry in ipairs(entries) do
        if query == "" or entry.search:find(query, 1, true) then
            local bucket = FFFVoicePackDB.favorites[entry.id] and favorites or rest
            bucket[#bucket + 1] = entry
        end
    end
    for _, entry in ipairs(rest) do
        favorites[#favorites + 1] = entry
    end
    list.SetEntries(favorites, keepScroll)
end

local function ChannelTooltip(button)
    local channel = button.channel
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:SetText(CHANNEL_LABEL[channel], 1, 1, 1)
    if channel == "SELF" then
        GameTooltip:AddLine(L["Play the line for yourself."], nil, nil, nil, true)
    else
        GameTooltip:AddLine(L["Send the line to %s chat. Everyone there with the addon hears it."]:format(
            CHANNEL_LABEL[channel]), nil, nil, nil, true)
    end
    local closed = Voice.ChannelClosed(channel)
    if closed then
        GameTooltip:AddLine(closed, RED_FONT_COLOR:GetRGB())
    end
    GameTooltip:Show()
end

local function BuildChannels(pane)
    local strip = CreateFrame("Frame", nil, pane)
    strip:SetPoint("TOPLEFT")
    strip:SetPoint("TOPRIGHT")
    strip:SetHeight(STRIP_HEIGHT)
    local count = #Voice.CHANNELS
    -- Equal shares of the strip's width, set once the strip knows its width.
    strip:SetScript("OnSizeChanged", function(_, width)
        local share = (width - STRIP_GAP * (count - 1)) / count
        for _, button in pairs(channelButtons) do
            button:SetWidth(share)
        end
    end)
    local previous
    for _, channel in ipairs(Voice.CHANNELS) do
        local button = CreateFrame("Button", nil, strip)
        button.channel = channel
        button:SetHeight(STRIP_HEIGHT)
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", STRIP_GAP, 0)
        else
            button:SetPoint("LEFT")
        end
        button.Selected = button:CreateTexture(nil, "BACKGROUND")
        button.Selected:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        button.Selected:SetBlendMode("ADD")
        button.Selected:SetAllPoints()
        button:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        button.Text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        button.Text:SetPoint("CENTER")
        button.Text:SetText(CHANNEL_LABEL[channel])
        button:SetScript("OnClick", function()
            FFFVoicePackDB.channel = channel
            UpdateChannels()
        end)
        button:SetScript("OnEnter", ChannelTooltip)
        button:SetScript("OnLeave", GameTooltip_Hide)
        channelButtons[channel] = button
        previous = button
    end
    return strip
end

local function BuildSoundButton(corner)
    soundButton = CreateFrame("Button", nil, corner)
    soundButton:SetSize(20, 20)
    soundButton:SetPoint("RIGHT")
    soundButton:SetHighlightAtlas("chatframe-button-highlight", "ADD")
    soundButton:SetScript("OnClick", function(self)
        Voice.SetEnabled(not Voice.IsEnabled())
        UpdateSound()
        ns.ChatButton.Update()
        self:GetScript("OnEnter")(self)
    end)
    soundButton:SetScript("OnEnter", function(self)
        local enabled = Voice.IsEnabled()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(enabled and L["Sound on"] or L["Sound off"], 1, 1, 1)
        GameTooltip:AddLine(enabled and L["Lines play and can be sent. Click to turn off."]
            or L["No line plays or is sent, including ones others send. Click to turn on."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    soundButton:SetScript("OnLeave", GameTooltip_Hide)
end

local handlers = {
    codeWidth = 26,
    action = {
        atlas = "common-icon-sound",
        tip = L["Listen for yourself"],
        click = function(entry)
            ShowError(Voice.Send(entry.id, "SELF"))
        end,
    },
    init = function(row, entry)
        row.Code:SetText(format("%03d", entry.id))
        row.Text:SetText(entry.text)
        row.Star:SetShown(FFFVoicePackDB.favorites[entry.id] ~= nil)
    end,
    click = function(entry, mouseButton)
        if mouseButton == "RightButton" then
            FFFVoicePackDB.favorites[entry.id] = not FFFVoicePackDB.favorites[entry.id] or nil
            Search(query, true)
        else
            ShowError(Voice.Send(entry.id, FFFVoicePackDB.channel))
        end
    end,
    tooltip = function(entry)
        local channel = FFFVoicePackDB.channel
        GameTooltip:SetText("#" .. Voice.Code(entry.id), NORMAL_FONT_COLOR:GetRGB())
        GameTooltip:AddLine(entry.text, 1, 1, 1, true)
        GameTooltip:AddLine(channel == "SELF" and L["Click: play for yourself"]
            or L["Click: send to %s"]:format(CHANNEL_LABEL[channel]), GREEN_FONT_COLOR:GetRGB())
        GameTooltip:AddLine(L["Right-click: favourite"], GREEN_FONT_COLOR:GetRGB())
    end,
}

function VoiceTab.Build(pane, corner)
    for id, text in pairs(ns.Lines) do
        entries[#entries + 1] = { id = id, text = text, search = format("%03d %s", id, text:lower()) }
    end
    table.sort(entries, function(a, b) return a.id < b.id end)

    BuildSoundButton(corner)
    local strip = BuildChannels(pane)
    list = ns.CreateList(pane, handlers)
    list:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, -6)
    list:SetPoint("BOTTOMRIGHT")

    -- Group and guild changes grey out or light up channels while the tab shows.
    pane:SetScript("OnShow", function()
        pane:RegisterEvent("GROUP_ROSTER_UPDATE")
        pane:RegisterEvent("PLAYER_GUILD_UPDATE")
        UpdateSound()
        UpdateChannels()
    end)
    pane:SetScript("OnHide", pane.UnregisterAllEvents)
    pane:SetScript("OnEvent", UpdateChannels)

    return { Search = Search, UseFirst = list.UseFirst }
end
