require "PermsPlus"

local MODULE = "PermsPlusUI"

local function sendState(player)
    local roles = { "everyone" }
    local tags = {}
    local gameRoles = getRoles()
    for i = 0, gameRoles:size() - 1 do
        local name = gameRoles:get(i):getName():lower()
        table.insert(roles, name)
        tags[name] = PermsPlus.getTag(name)
    end
    sendServerCommand(player, MODULE, "state", { roles = roles, tags = tags, permissions = PermsPlus.describe() })
end

local actions = {
    open = function() end,
    grant = function(args)
        if PermsPlus.exists(args.permission) then
            PermsPlus.grant(args.permission, args.role)
        end
    end,
    revoke = function(args)
        if PermsPlus.exists(args.permission) then
            PermsPlus.revoke(args.permission, args.role)
        end
    end,
    tag = function(args)
        PermsPlus.setTag(args.role, (args.tag:gsub("[\r\n]", "")))
    end,
}

local function onClientCommand(module, command, player, args)
    if module ~= MODULE then return end

    local canManage = PermsPlus.has(player, "permsplus.manage")
    if command == "access" then
        sendServerCommand(player, MODULE, "access", { canManage = canManage })
        return
    end
    if not canManage or not actions[command] then return end

    actions[command](args)
    sendState(player)
end

Events.OnClientCommand.Add(onClientCommand)
