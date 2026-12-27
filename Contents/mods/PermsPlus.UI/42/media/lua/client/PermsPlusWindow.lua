require "ISUI/ISCollapsableWindow"
require "ISUI/ISScrollingListBox"
require "ISUI/ISComboBox"
require "ISUI/ISTextEntryBox"
require "ISUI/ISButton"
require "Chat/ISChat"

local MODULE = "PermsPlusUI"
local WIDTH, HEIGHT = 560, 420
local ROLE_WIDTH = 160
local PAD = 10
local ROW = 25

local PermsPlusWindow = ISCollapsableWindow:derive("PermsPlusWindow")
local window

local function send(command, args)
    sendClientCommand(getPlayer(), MODULE, command, args or {})
end

local function contains(list, wanted)
    for _, value in ipairs(list) do
        if value == wanted then return true end
    end
    return false
end

function PermsPlusWindow:createChildren()
    ISCollapsableWindow.createChildren(self)

    local top = self:titleBarHeight() + PAD
    local x = ROLE_WIDTH + PAD * 2
    local width = WIDTH - x - PAD

    self.roles = ISScrollingListBox:new(PAD, top, ROLE_WIDTH, HEIGHT - top - PAD)
    self.roles:initialise()
    self.roles:instantiate()
    self.roles.itemheight = ROW
    self.roles.drawBorder = true
    self.roles:setOnMouseDownFunction(self, self.selectRole)
    self:addChild(self.roles)

    self.tag = ISTextEntryBox:new("", x, top, width - 100, ROW)
    self.tag:initialise()
    self.tag:instantiate()
    self:addChild(self.tag)
    self:addButton(x + width - 90, top, 90, "Save tag", self.saveTag)

    self.available = ISComboBox:new(x, top + ROW + PAD, width - 100, ROW)
    self.available:initialise()
    self.available:instantiate()
    self.available:setEditable(true)
    self:addChild(self.available)
    self:addButton(x + width - 90, top + ROW + PAD, 90, "Add", self.addPermission)

    local listTop = top + (ROW + PAD) * 2
    self.granted = ISScrollingListBox:new(x, listTop, width, HEIGHT - listTop - ROW - PAD * 2)
    self.granted:initialise()
    self.granted:instantiate()
    self.granted.itemheight = ROW
    self.granted.drawBorder = true
    self:addChild(self.granted)
    self:addButton(x, HEIGHT - ROW - PAD, width, "Remove selected", self.removePermission)
end

function PermsPlusWindow:addButton(x, y, width, title, onClick)
    local button = ISButton:new(x, y, width, ROW, title, self, onClick)
    button:initialise()
    button:instantiate()
    self:addChild(button)
end

function PermsPlusWindow:update(state)
    if not state then
        return ISCollapsableWindow.update(self)
    end

    self.state = state
    self.roles:clear()
    local selected = 1
    for index, role in ipairs(state.roles) do
        self.roles:addItem(role, role)
        if role == self.role then
            selected = index
        end
    end
    self.roles.selected = selected
    self:selectRole(state.roles[selected])
end

function PermsPlusWindow:selectRole(role)
    self.role = role
    self.tag:setText(self.state.tags[role] or "")
    self.available:clear()
    self.granted:clear()

    for _, permission in ipairs(self.state.permissions) do
        local name = permission.group .. ": " .. permission.label
        local direct = contains(permission.roles, role)
        local inherited = role == "admin" or (role ~= "everyone" and contains(permission.roles, "everyone"))

        if inherited then
            local source = role == "admin" and " (always)" or " (everyone)"
            self.granted:addItem(name .. source, { id = permission.id, locked = true })
        elseif direct then
            self.granted:addItem(name, { id = permission.id })
        else
            self.available:addOptionWithData(name, permission.id)
        end
    end
    self.available.selected = 1
end

function PermsPlusWindow:addPermission()
    local id = self.available:getOptionData(self.available.selected)
    if self.role and id then
        send("grant", { role = self.role, permission = id })
    end
end

function PermsPlusWindow:removePermission()
    local entry = self.granted.items[self.granted.selected]
    if entry and not entry.item.locked then
        send("revoke", { role = self.role, permission = entry.item.id })
    end
end

function PermsPlusWindow:saveTag()
    if self.role and self.role ~= "everyone" then
        send("tag", { role = self.role, tag = self.tag:getText() })
    end
end

function PermsPlusWindow:close()
    self:removeFromUIManager()
    window = nil
end

local function onServerCommand(module, command, state)
    if module ~= MODULE or command ~= "state" then return end

    if not window then
        local x = (getCore():getScreenWidth() - WIDTH) / 2
        local y = (getCore():getScreenHeight() - HEIGHT) / 2
        window = PermsPlusWindow:new(x, y, WIDTH, HEIGHT)
        window.title = "Permissions+"
        window.resizable = false
        window:initialise()
        window:addToUIManager()
    end
    window:update(state)
end

-- Hooked at game start so this wraps the Commands module's /perms, whichever file loaded first
local function addChatCommand()
    local previousOnCommandEntered = ISChat.onCommandEntered

    function ISChat:onCommandEntered()
        local entry = ISChat.instance.textEntry
        if entry:getText():match("^/perms%s+ui%s*$") then
            entry:setText("")
            ISChat.instance:unfocus()
            send("open")
            return
        end
        return previousOnCommandEntered(self)
    end
end

Events.OnGameStart.Add(addChatCommand)
Events.OnServerCommand.Add(onServerCommand)
