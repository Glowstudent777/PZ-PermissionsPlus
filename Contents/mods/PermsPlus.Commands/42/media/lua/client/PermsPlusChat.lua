require "Chat/ISChat"

local MODULE = "PermsPlus"
local vanillaOnCommandEntered = ISChat.onCommandEntered

function ISChat:onCommandEntered()
    local entry = ISChat.instance.textEntry
    local argument = entry:getText():match("^/perms%f[%W]%s*(.-)%s*$")
    if not argument then
        return vanillaOnCommandEntered(self)
    end

    entry:setText("")
    ISChat.instance:unfocus()
    local command, rest = argument:match("^(%S*)%s*(.*)$")
    if command == "" then
        command = "view"
    end
    sendClientCommand(getPlayer(), MODULE, command, { argument = rest })
end

-- ISChat only accepts Java chat messages from the server, so this mimics one
local function localMessage(text)
    local line = "<RGB:0.6,0.85,1> [Permissions+] " .. text
    return {
        getText = function() return text end,
        getTextWithPrefix = function() return line end,
        getAuthor = function() return "Permissions+" end,
        getDatetimeStr = function() return "" end,
        isServerAlert = function() return false end,
        isShowAuthor = function() return false end,
        isShowInChat = function() return true end,
        isOverHeadSpeech = function() return false end,
        setOverHeadSpeech = function() end,
    }
end

local function show(text)
    local shown = pcall(ISChat.addLineInChat, localMessage(text), 0)
    if not shown then
        getPlayer():setHaloNote(text)
    end
end

local function onServerCommand(module, command, args)
    if module == MODULE and command == "reply" then
        show(args.text)
    end
end

Events.OnServerCommand.Add(onServerCommand)
