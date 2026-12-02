local _, ns = ...
-- luacheck: globals SLASH_FFFVOICEPACK1 FFFVoicePack_OnAddonCompartmentClick

local Voice, Menu = ns.Voice, ns.Menu
local tonumber = tonumber

local SEND_COMMANDS = { play = "SELF", say = "SAY", party = "PARTY", raid = "RAID", guild = "GUILD" }

-- /vp opens the menu, /vp emotes its emotes tab; /vp play|say|party|raid|guild <id> plays or sends a line
-- directly (for macros).
SLASH_FFFVOICEPACK1 = "/vp"
SlashCmdList.FFFVOICEPACK = function(input)
    input = input:lower()
    local command, id = input:match("^(%a+)%s+(%d+)$")
    if SEND_COMMANDS[command] then
        local problem = Voice.Send(tonumber(id), SEND_COMMANDS[command])
        if problem then
            UIErrorsFrame:AddExternalErrorMessage(problem)
        end
    elseif input == "emotes" then
        Menu.Toggle("emotes")
    else
        Menu.Toggle("voice")
    end
end

function FFFVoicePack_OnAddonCompartmentClick()
    Menu.Toggle()
end
