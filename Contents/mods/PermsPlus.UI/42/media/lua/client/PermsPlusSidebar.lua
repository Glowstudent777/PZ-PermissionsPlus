require "ISUI/ISEquippedItem"
require "ISUI/ISButton"
require "PZAPI/ModOptions"

local MODULE = "PermsPlus.UI"
local SIZE = 40
local GAP = 5
local REFRESH_MS = 500
local ACCESS_CHECK_MS = 5000

local options = PZAPI.ModOptions:create(MODULE, "Permissions+")
local showButton = options:addTickBox("sidebarButton", "Show sidebar button", true)

local button
local canManage = false
local nextRefresh = 0
local nextAccessCheck = 0

local function openMenu()
    sendClientCommand(getPlayer(), "PermsPlusUI", "open", {})
end

local function createButton(sidebar)
    local icon = getTexture("media/ui/PermsPlus_sidebar.png")
    button = ISButton:new(0, 0, SIZE, SIZE, icon and "" or "P+", sidebar, openMenu)
    button:initialise()
    button:instantiate()
    button.tooltip = "Permissions+"
    if icon then
        button:setImage(icon)
    end
    sidebar:addChild(button)
end

local function bottomOfOtherButtons(sidebar)
    local bottom = 0
    for _, child in pairs(sidebar:getChildren()) do
        if child ~= button and child:getIsVisible() then
            bottom = math.max(bottom, child:getY() + child:getHeight())
        end
    end
    return bottom
end

-- The Client and Admin buttons come and go with the role, so the position is re-read
local function refresh()
    local sidebar = ISEquippedItem.instance
    local now = getTimestampMs()
    if not sidebar or not getPlayer() or now < nextRefresh then return end
    nextRefresh = now + REFRESH_MS

    if now >= nextAccessCheck then
        nextAccessCheck = now + ACCESS_CHECK_MS
        sendClientCommand(getPlayer(), "PermsPlusUI", "access", {})
    end

    if not button or button.target ~= sidebar then
        createButton(sidebar)
    end

    local visible = canManage and showButton:getValue()
    button:setVisible(visible)
    if visible then
        button:setY(bottomOfOtherButtons(sidebar) + GAP)
        sidebar:setHeight(math.max(sidebar:getHeight(), button:getY() + SIZE))
    end
end

local function onServerCommand(module, command, args)
    if module == "PermsPlusUI" and command == "access" then
        canManage = args.canManage
    end
end

Events.OnTick.Add(refresh)
Events.OnServerCommand.Add(onServerCommand)
