require "PermsPlus"

local MODULE = "PermsPlus"

PermsPlus.register("permsplus.view", {
    label = "See your own permissions",
    group = "Permissions+",
    default = { "everyone" },
})

PermsPlus.register("permsplus.reload", {
    label = "Reload the permissions file",
    group = "Permissions+",
    default = {},
})

local function reply(player, text)
    print("[PermsPlus] " .. player:getUsername() .. ": " .. text)
    sendServerCommand(player, MODULE, "reply", { text = text })
end

local function manage(player, command, args)
    if not PermsPlus.has(player, "permsplus.manage") then
        reply(player, "You don't have permission to change permissions")
        return
    end

    local first, rest = args.argument:match("^(%S+)%s+(.-)%s*$")
    if not first then
        reply(player, "Usage: /perms grant|revoke <permission> <role>, or /perms tag <role> <text>")
    elseif command == "tag" then
        PermsPlus.setTag(first, rest)
        reply(player, "Tag for " .. first .. " is now " .. rest)
    elseif not PermsPlus.exists(first) then
        reply(player, "No permission called " .. first)
    else
        PermsPlus[command](first, rest)
        reply(player, "Saved " .. command .. " of " .. first .. " for " .. rest)
    end
end

local function onClientCommand(module, command, player, args)
    if module ~= MODULE then return end

    if command == "grant" or command == "revoke" or command == "tag" then
        manage(player, command, args)
    elseif command == "reload" then
        if not PermsPlus.has(player, "permsplus.reload") then
            reply(player, "You don't have permission to reload")
            return
        end
        PermsPlus.load()
        reply(player, "Permissions reloaded")
    elseif command == "view" and PermsPlus.has(player, "permsplus.view") then
        reply(player, "Role: " .. player:getRole():getName() .. ". Allowed: <LINE> " .. table.concat(PermsPlus.list(player), " <LINE> "))
    end
end

Events.OnClientCommand.Add(onClientCommand)
