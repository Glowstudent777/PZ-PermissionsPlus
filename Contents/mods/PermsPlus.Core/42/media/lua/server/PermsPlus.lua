PermsPlus = { API_VERSION = 1 }

local FILE = "PermsPlusPermissions.txt"
local EVERYONE = "everyone"
local ALWAYS_ALLOWED = "admin"
local CHECK_INTERVAL_MS = 5000

local permissions = {}
local order = {}

local lines = {}
local sections = { permissions = {}, tags = {} }
local loadedText
local nextCheck = 0

local function trim(text)
    return (text:match("^%s*(.-)%s*$"))
end

local function splitRoles(text)
    local roles = {}
    for entry in text:gmatch("[^,]+") do
        local role = trim(entry):lower()
        if role ~= "" then
            table.insert(roles, role)
        end
    end
    return roles
end

local function contains(list, wanted)
    for _, value in ipairs(list) do
        if value == wanted then return true end
    end
    return false
end

local function readLines()
    local found = {}
    local reader = getFileReader(FILE, true)
    local line = reader:readLine()
    while line do
        table.insert(found, line)
        line = reader:readLine()
    end
    reader:close()
    return found
end

-- The first entry for a key wins. Lines above any header count as permissions.
local function parse()
    sections = { permissions = {}, tags = {} }
    local current = "permissions"

    for index, line in ipairs(lines) do
        local header = line:match("^%s*%[(%w+)%]%s*$")
        local key, value = line:match("^%s*([^#=%[][^=]*)=(.*)$")
        if header then
            current = header:lower()
        elseif key and sections[current] then
            key = trim(key):lower()
            sections[current][key] = sections[current][key] or { value = trim(value), line = index }
        end
    end
end

local function save()
    local writer = getFileWriter(FILE, true, false)
    for _, line in ipairs(lines) do
        writer:write(line .. "\r\n")
    end
    writer:close()
    loadedText = table.concat(lines, "\n")
end

local function sectionEnd(name)
    local current = "permissions"
    local last
    for index, line in ipairs(lines) do
        local header = line:match("^%s*%[(%w+)%]%s*$")
        current = header and header:lower() or current
        if current == name and trim(line) ~= "" then
            last = index
        end
    end
    return last
end

local function setValue(section, key, value)
    local text = key .. " = " .. value
    local existing = sections[section][key:lower()]
    if existing then
        lines[existing.line] = text
    else
        local after = sectionEnd(section)
        if after then
            table.insert(lines, after + 1, text)
        else
            table.insert(lines, "[" .. section .. "]")
            table.insert(lines, text)
        end
    end
    parse()
end

local function rolesFor(id)
    local override = sections.permissions[id:lower()]
    if override then
        return splitRoles(override.value)
    end
    return splitRoles(table.concat(permissions[id].default, ","))
end

-- definition: { label = string, group = string, default = { role names or "everyone" } }
function PermsPlus.register(id, definition)
    assert(id:match("^[%w_%-]+%.[%w_%.%-]+$"), "Permission ids look like modid.action: " .. id)

    if not permissions[id] then
        table.insert(order, id)
    end
    permissions[id] = {
        label = definition.label or id,
        group = definition.group or id:match("^[^%.]+"),
        default = definition.default or {},
    }
end

function PermsPlus.exists(id)
    return permissions[id] ~= nil
end

function PermsPlus.has(player, id)
    if not permissions[id] then return false end

    local role = player:getRole():getName():lower()
    if role == ALWAYS_ALLOWED then return true end

    local roles = rolesFor(id)
    return contains(roles, EVERYONE) or contains(roles, role)
end

function PermsPlus.list(player)
    local ids = {}
    for _, id in ipairs(order) do
        if PermsPlus.has(player, id) then
            table.insert(ids, id)
        end
    end
    return ids
end

-- Every registered permission with the roles that currently hold it
function PermsPlus.describe()
    local result = {}
    for _, id in ipairs(order) do
        local permission = permissions[id]
        table.insert(result, { id = id, label = permission.label, group = permission.group, roles = rolesFor(id) })
    end
    return result
end

function PermsPlus.load()
    lines = readLines()
    parse()
    loadedText = table.concat(lines, "\n")

    local changed = false
    for _, id in ipairs(order) do
        if not sections.permissions[id:lower()] then
            setValue("permissions", id, table.concat(permissions[id].default, ", "))
            changed = true
        end
    end
    if not sectionEnd("tags") then
        table.insert(lines, "[tags]")
        parse()
        changed = true
    end
    if changed then
        save()
    end
end

function PermsPlus.grant(id, role)
    PermsPlus.load()
    local roles = rolesFor(id)
    role = role:lower()
    if not contains(roles, role) then
        table.insert(roles, role)
        setValue("permissions", id, table.concat(roles, ", "))
        save()
    end
end

function PermsPlus.revoke(id, role)
    PermsPlus.load()
    local remaining = {}
    for _, existing in ipairs(rolesFor(id)) do
        if existing ~= role:lower() then
            table.insert(remaining, existing)
        end
    end
    setValue("permissions", id, table.concat(remaining, ", "))
    save()
end

function PermsPlus.setTag(role, tag)
    PermsPlus.load()
    setValue("tags", role:lower(), tag)
    save()
end

function PermsPlus.getTag(role)
    local entry = sections.tags[role:lower()]
    return entry and entry.value or ""
end

PermsPlus.register("permsplus.manage", {
    label = "Change permissions and tags",
    group = "Permissions+",
    default = {},
})

local function reloadIfEdited()
    local now = getTimestampMs()
    if now < nextCheck then return end
    nextCheck = now + CHECK_INTERVAL_MS

    if not loadedText then
        PermsPlus.load()
        print("[PermsPlus] Loaded " .. FILE)
        return
    end

    local text = table.concat(readLines(), "\n")
    -- An empty read usually means an editor is halfway through saving
    if text ~= "" and text ~= loadedText then
        PermsPlus.load()
        print("[PermsPlus] Reloaded " .. FILE)
    end
end

Events.OnServerStarted.Add(PermsPlus.load)
Events.OnTick.Add(reloadIfEdited)
