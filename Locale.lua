local _, ns = ...

local GetLocale = GetLocale

-- English text is the key; a missing translation falls back to it.
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

if GetLocale() == "deDE" then
    L["Voice pack"] = "Voice Pack"
    L["Emotes"] = "Emotes"
    L["Me"] = "Ich"
    L["Play the line for yourself."] = "Spielt die Zeile nur für dich ab."
    L["Send the line to %s chat. Everyone there with the addon hears it."] =
        "Sendet die Zeile in den Chat „%s“. Alle dort mit dem Addon hören sie."
    L["Sound on"] = "Ton an"
    L["Sound off"] = "Ton aus"
    L["Lines play and can be sent. Click to turn off."] =
        "Zeilen werden abgespielt und können gesendet werden. Klick: aus."
    L["No line plays or is sent, including ones others send. Click to turn on."] =
        "Keine Zeile wird abgespielt oder gesendet, auch keine von anderen. Klick: an."
    -- The game's channel names (Sagen, Gruppe, ...) do not fit into a German sentence, so they stand in quotes.
    L["Click: send to %s"] = "Klick: in „%s“ senden"
    L["Click: play for yourself"] = "Klick: für dich abspielen"
    L["Right-click: favourite"] = "Rechtsklick: Favorit"
    L["Listen for yourself"] = "Für dich anhören"
    L["Stop"] = "Stoppen"
    L["Stop for everyone"] = "Für alle stoppen"
    L["Click: perform"] = "Klick: ausführen"
    L["Voice emotes only"] = "Nur Sprach-Emotes"
    L["Show only emotes your character speaks."] = "Zeigt nur Emotes, die deine Figur spricht."
    L["Speaks"] = "Spricht"
    L["Your character does not speak in this form."] = "In dieser Gestalt spricht deine Figur nicht."
    L["Your character does not speak while dead."] = "Tot spricht deine Figur nicht."
    L["Voice pack and emotes"] = "Voice Pack und Emotes"
    L["Shift-drag: move"] = "Shift-Ziehen: verschieben"
    L["Shift-right-click: back to the chat"] = "Shift-Rechtsklick: zurück an den Chat"
    L["The voice pack is off."] = "Das Voice Pack ist aus."
    L["One line every 2 seconds at most."] = "Höchstens eine Zeile alle 2 Sekunden."
    L["You are not in a group."] = "Du bist in keiner Gruppe."
    L["You are not in a raid."] = "Du bist in keinem Schlachtzug."
    L["You are not in a guild."] = "Du bist in keiner Gilde."
    L["The game is blocking addon chat right now."] = "Das Spiel blockiert gerade Addon-Nachrichten."
    L["No matches"] = "Keine Treffer"
    L["Pinned"] = "Angeheftet"
    L["Not pinned"] = "Nicht angeheftet"
    L["The menu stays open when you click elsewhere. Click to unpin."] =
        "Das Menü bleibt offen, wenn du woanders klickst. Klick: lösen."
    L["A click elsewhere closes the menu. Click to keep it open."] =
        "Ein Klick woanders schließt das Menü. Klick: offen halten."
end
