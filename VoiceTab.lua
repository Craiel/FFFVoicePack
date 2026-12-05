-- The voice pack tab: where a click sends a line (yourself, say, party, raid or guild), the sound switch, and
-- every line, favourites first.
local _, ns = ...
-- luacheck: globals FFFVoicePackDB

local L, Voice, Style = ns.L, ns.Voice, ns.Style
local format = string.format

local CHANNEL_LABEL = { SELF = L["Me"], SAY = SAY, PARTY = PARTY, RAID = RAID, GUILD = GUILD }
local PLATE_HEIGHT = 20
local GAP = 4
-- The slash over the speaker while the sound is off, in the rim's colours at rest and lit.
local STRIKE = { 106 / 255, 88 / 255, 69 / 255 }
local STRIKE_LIT = { 170 / 255, 128 / 255, 88 / 255 }

local VoiceTab = {}
ns.VoiceTab = VoiceTab

local entries = {}
local channelPlates = {}
local list, soundPlate
local query = ""

local function ShowError(message)
    if message then
        UIErrorsFrame:AddExternalErrorMessage(message)
    end
end

local function UpdateChannels()
    for channel, plate in pairs(channelPlates) do
        plate.lit = channel == FFFVoicePackDB.channel
        plate.off = Voice.ChannelClosed(channel) ~= nil
        plate:Paint()
    end
end

local function UpdateSound()
    local enabled = Voice.IsEnabled()
    soundPlate.lit = enabled
    soundPlate.idle = Style.OFF
    soundPlate.Strike:SetShown(not enabled)
    soundPlate:Paint()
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
    return #favorites
end

local function ChannelTooltip(plate)
    local channel = plate.channel
    local what = channel == "SELF" and L["Play the line for yourself."]
        or L["Send the line to %s chat. Everyone there with the addon hears it."]:format(CHANNEL_LABEL[channel])
    local closed = Voice.ChannelClosed(channel)
    Style.Tooltip(plate, "ANCHOR_TOP", CHANNEL_LABEL[channel], what, closed and { closed, Style.OFF[1],
        Style.OFF[2], Style.OFF[3] })
end

local function BuildChannels(pane)
    local strip = CreateFrame("Frame", nil, pane)
    strip:SetPoint("TOPLEFT")
    strip:SetPoint("TOPRIGHT")
    strip:SetHeight(PLATE_HEIGHT)
    local count = #Voice.CHANNELS
    -- Equal shares of the strip's width, set once the strip knows its width.
    strip:SetScript("OnSizeChanged", function(_, width)
        local share = math.floor((width - GAP * (count - 1)) / count)
        for _, plate in pairs(channelPlates) do
            plate:SetWidth(share)
        end
    end)
    local previous
    for _, channel in ipairs(Voice.CHANNELS) do
        local plate = Style.Plate(strip, 10, PLATE_HEIGHT)
        plate.channel = channel
        Style.Label(plate, CHANNEL_LABEL[channel])
        if previous then
            plate:SetPoint("LEFT", previous, "RIGHT", GAP, 0)
        else
            plate:SetPoint("LEFT")
        end
        plate:SetScript("OnClick", function()
            FFFVoicePackDB.channel = channel
            UpdateChannels()
        end)
        plate:HookScript("OnEnter", ChannelTooltip)
        plate:HookScript("OnLeave", GameTooltip_Hide)
        channelPlates[channel] = plate
        previous = plate
    end
    return strip
end

local function SoundTooltip(plate)
    local enabled = Voice.IsEnabled()
    Style.Tooltip(plate, "ANCHOR_RIGHT", enabled and L["Sound on"] or L["Sound off"],
        enabled and L["Lines play and can be sent. Click to turn off."]
        or L["No line plays or is sent, including ones others send. Click to turn on."])
end

local function BuildSoundPlate(corner)
    soundPlate = Style.Plate(corner, PLATE_HEIGHT)
    soundPlate:SetPoint("RIGHT")
    Style.Glyph(soundPlate, "voice.png", 11)
    soundPlate.Strike = soundPlate:CreateTexture(nil, "OVERLAY", nil, 2)
    soundPlate.Strike:SetColorTexture(1, 1, 1)
    soundPlate.Strike:SetVertexColor(unpack(STRIKE))
    soundPlate.Strike:SetSize(15, 2)
    soundPlate.Strike:SetPoint("CENTER")
    soundPlate.Strike:SetRotation(math.rad(-45))
    soundPlate:SetScript("OnClick", function(self)
        Voice.SetEnabled(not Voice.IsEnabled())
        UpdateSound()
        ns.ChatButton.Update()
        SoundTooltip(self)
    end)
    soundPlate:HookScript("OnEnter", function(self)
        self.Strike:SetVertexColor(unpack(STRIKE_LIT))
        SoundTooltip(self)
    end)
    soundPlate:HookScript("OnLeave", function(self)
        self.Strike:SetVertexColor(unpack(STRIKE))
        GameTooltip:Hide()
    end)
end

local handlers = {
    codeWidth = 28,
    -- Play while the line is quiet, stop while it plays, with sound bars moving beside it.
    action = {
        busy = function(entry)
            return Voice.Playing(entry.id) ~= nil
        end,
        glyph = function(entry)
            return Voice.Playing(entry.id) and "stop.png" or "play.png"
        end,
        tip = function(entry)
            local playing = Voice.Playing(entry.id)
            if not playing then
                return L["Listen for yourself"]
            end
            return playing == "SELF" and L["Stop"] or L["Stop for everyone"]
        end,
        click = function(entry)
            if Voice.Playing(entry.id) then
                ShowError(Voice.Stop(entry.id))
            else
                ShowError(Voice.Send(entry.id, "SELF"))
            end
        end,
    },
    init = function(row, entry)
        row.Code:SetText(format("%03d", entry.id))
        row.Text:SetText(entry.text)
        row.favorite = FFFVoicePackDB.favorites[entry.id] == true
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
        GameTooltip:SetText("#" .. Voice.Code(entry.id), unpack(Style.GOLD))
        GameTooltip:AddLine(entry.text, 1, 1, 1, true)
        GameTooltip:AddLine(channel == "SELF" and L["Click: play for yourself"]
            or L["Click: send to %s"]:format(CHANNEL_LABEL[channel]), unpack(Style.TAN))
        GameTooltip:AddLine(L["Right-click: favourite"], unpack(Style.DIM))
    end,
}

-- Builds the tab into pane (under the search box), its switch into corner (right end of the tab row). Returns
-- the tab: Search, UseFirst and top, the height above its list.
function VoiceTab.Build(pane, corner)
    for id, text in pairs(ns.Lines) do
        entries[#entries + 1] = { id = id, text = text, search = format("%03d %s", id, text:lower()) }
    end
    table.sort(entries, function(a, b) return a.id < b.id end)

    BuildSoundPlate(corner)
    local strip = BuildChannels(pane)
    list = ns.CreateList(pane, handlers)
    list:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, -6)
    list:SetPoint("BOTTOMRIGHT")
    -- A line that starts or stops playing swaps its play and stop sign.
    Voice.OnChange = function()
        if list:IsVisible() then
            list.Refresh()
        end
    end

    -- Group and guild changes grey out or light up channels while the tab shows.
    pane:SetScript("OnShow", function()
        pane:RegisterEvent("GROUP_ROSTER_UPDATE")
        pane:RegisterEvent("PLAYER_GUILD_UPDATE")
        UpdateSound()
        UpdateChannels()
        list.Refresh()
    end)
    pane:SetScript("OnHide", pane.UnregisterAllEvents)
    pane:SetScript("OnEvent", UpdateChannels)

    return { Search = Search, UseFirst = list.UseFirst, top = PLATE_HEIGHT + 6 }
end
