-- The order of the lines in an item's right-click menu, when other addons add theirs after IC's.
-- A small stand-in for the game's menu keeps the lines, their numbers and what each hangs from.
local ADDED_LATE = "Late addon: "

local function NewControl(name)
    local control = { name = name, anchors = {}, writes = 0 }
    function control:ClearAnchors()
        self.anchors = {}
        self.writes = self.writes + 1
    end
    function control:SetAnchor(...)
        self.anchors[#self.anchors + 1] = { ... }
        self.writes = self.writes + 1
    end
    return control
end

local function CreateMenu(bag, options)
    options = options or {}
    TOPLEFT, TOPRIGHT, BOTTOMLEFT = "topleft", "topright", "bottomleft"
    MENU_ADD_OPTION_LABEL, MENU_ADD_OPTION_CHECKBOX = 1, 2
    BAG_BACKPACK, BAG_VIRTUAL, BAG_FURNITURE_VAULT, BAG_BANK = 1, 5, 6, 2
    BAG_SUBSCRIBER_BANK, BAG_GUILDBANK, BAG_HOUSE_BANK_ONE = 3, 4, 7
    GAMEPAD_DIALOGS = { BASIC = 1 }
    EVENT_PLAYER_ACTIVATED = 589824
    local menu = { clicked = {}, shown = 0, calls = {} }

    ZO_Menu = NewControl("menu")
    local selected
    function ClearMenu()
        ZO_Menu.items, ZO_Menu.nextAnchor, ZO_Menu.currentIndex = {}, ZO_Menu, 1
        ZO_Menu.spacing, ZO_Menu.menuPad = options.spacing or 0, 8
        ZO_Menu.hidden, selected = true, nil
    end
    function AddMenuItem(label, callback, itemType, pad)
        local index = ZO_Menu.currentIndex
        local item = NewControl(label)
        item.OnSelect, item.menuIndex = callback, index
        local checkbox
        if itemType == MENU_ADD_OPTION_CHECKBOX then
            checkbox = NewControl(label .. " checkbox")
            checkbox.menuIndex = index
            item:SetAnchor(TOPLEFT, checkbox, TOPRIGHT, 0, 0)
        end
        pad = pad or 0
        local control = checkbox or item
        if ZO_Menu.nextAnchor == ZO_Menu then
            control:SetAnchor(TOPLEFT, ZO_Menu, TOPLEFT, ZO_Menu.menuPad, ZO_Menu.menuPad + pad)
        else
            control:SetAnchor(TOPLEFT, ZO_Menu.nextAnchor, BOTTOMLEFT, 0, ZO_Menu.spacing + pad)
        end
        ZO_Menu.nextAnchor, ZO_Menu.currentIndex = control, index + 1
        table.insert(ZO_Menu.items, { item = item, checkbox = checkbox, itemYPad = pad })
        return index
    end
    function AddCustomMenuItem(label, callback) return AddMenuItem(label, callback) end
    function ShowMenu(owner)
        if next(ZO_Menu.items) == nil then return false end
        menu.shown, ZO_Menu.owner, ZO_Menu.hidden = menu.shown + 1, owner, false
        return true
    end
    function ZO_Menu_EnterItem(control) selected = control.menuIndex end
    function ZO_Menu_ExitItem(control)
        if selected == control.menuIndex then selected = nil end
    end
    function menu.selected() return selected end
    function ZO_PreHook(name, hook)
        local original = _G[name]
        _G[name] = function(...)
            if not hook(...) then return original(...) end
        end
    end

    local later, activated, addLines
    EVENT_MANAGER = {
        RegisterForEvent = function(_, _, _, callback) activated = callback end,
        UnregisterForEvent = function() end,
    }
    function zo_callLater(callback) later = callback end
    LibCustomMenu = { CATEGORY_LATE = 6, RegisterContextMenu = function(_, callback) addLines = callback end }
    function ZO_Dialogs_RegisterCustomDialog() end
    function ZO_Inventory_GetBagAndIndex() return bag, 27 end
    function GetItemId() return 1001 end
    function GetItemLink() return "link" end
    function GetItemLinkIcon() return "icon" end
    function GetItemInfo() return nil, 6 end
    function IsBankOpen() return bag == BAG_HOUSE_BANK_ONE end
    function IsGuildBankOpen() return false end
    function IsHouseBankBag(value) return value == BAG_HOUSE_BANK_ONE end
    function HasCraftBagAccess() return true end
    function CanItemBeVirtual() return true end
    function IsItemStolen() return false end
    SHARED_INVENTORY = { GenerateSingleSlotData = function() return {} end }
    local function Note(kind)
        return function(...) menu.calls[#menu.calls + 1] = { kind, ... } end
    end
    InventoryCompanion = {
        Name = "InventoryCompanion",
        GetActiveTrackedItems = function() return {} end,
        TransferContextItem = Note("transfer"), StowContextItem = Note("stow"),
    }
    ClearMenu()
    assert(loadstring(ContextMenusSource, "Core\\ContextMenus.lua"))()
    InventoryCompanion.InitContextMenus()
    activated()
    later()

    function menu.add(label, itemType, pad)
        return AddMenuItem(label, function() menu.clicked[#menu.clicked + 1] = label end, itemType, pad)
    end
    -- What a right-click does: the game's lines, the other addons', IC's, and then the menu shows.
    function menu.open(withoutGameLines)
        ClearMenu()
        if not withoutGameLines then
            menu.add("Use")
            menu.add("Destroy")
            menu.add("Early addon")
        end
        addLines({})
        ShowMenu("slot")
    end
    function menu.late(...)
        for _, label in ipairs({ ... }) do menu.add(ADDED_LATE .. label) end
        ShowMenu("late")
    end
    function menu.labels()
        local labels = {}
        for index, line in ipairs(ZO_Menu.items) do labels[index] = line.item.name end
        return labels
    end
    function menu.check(expected, message)
        local labels = menu.labels()
        assert(table.concat(labels, "|") == table.concat(expected, "|"),
            (message or "Wrong order") .. ": " .. table.concat(labels, "|"))
        local above = ZO_Menu
        for index, line in ipairs(ZO_Menu.items) do
            assert(line.item.menuIndex == index and (not line.checkbox or line.checkbox.menuIndex == index),
                line.item.name .. " has the wrong number")
            local control = line.checkbox or line.item
            assert(#control.anchors == 1, line.item.name .. " hangs from several places")
            local point, from, fromPoint, x, y = unpack(control.anchors[1])
            local isFirst = index == 1
            assert(point == TOPLEFT and from == above and fromPoint == (isFirst and TOPLEFT or BOTTOMLEFT)
                and x == (isFirst and ZO_Menu.menuPad or 0)
                and y == (isFirst and ZO_Menu.menuPad or ZO_Menu.spacing) + line.itemYPad,
                line.item.name .. " hangs from the wrong line")
            if line.checkbox then
                assert(#line.item.anchors == 1 and line.item.anchors[1][2] == line.checkbox, "A label left its checkbox")
            end
            above = control
        end
        assert(ZO_Menu.nextAnchor == above, "The next line would hang from the wrong one")
        assert(ZO_Menu.currentIndex == #labels + 1)
    end
    return menu
end

local function Joined(...)
    local all = {}
    for _, list in ipairs({ ... }) do
        for _, label in ipairs(list) do all[#all + 1] = label end
    end
    return all
end

local GAME = { "Use", "Destroy", "Early addon" }
local TRACK = "Add to Tracked Items"
local OWN = {
    backpack = { TRACK, "Stow 1 (of 6)", "Stow 5 (of 6)", "Stow 6 (of 6)" },
    craftBag = { TRACK, "Withdraw 1 (of 6)", "Withdraw 5 (of 6)" },
    chest = { TRACK, "Withdraw 1 (of 6)", "Withdraw 5 (of 6)" },
}
local BAGS = { backpack = 1, craftBag = 5, chest = 7 }

-- The anchors and numbers of every line, to see whether anything was written.
local function Writes()
    local writes = {}
    for index, line in ipairs(ZO_Menu.items) do
        writes[index] = line.item.writes + (line.checkbox and line.checkbox.writes or 0)
    end
    return table.concat(writes, ",")
end

function GetItemMenuOrderTests()
    return {
        {
            name = "Item menu order: nothing is changed when IC's lines are last already",
            run = function()
                for place, bag in pairs(BAGS) do
                    local menu = CreateMenu(bag)
                    menu.open()
                    menu.check(Joined(GAME, OWN[place]), place)
                    local items, writes = ZO_Menu.items, Writes()
                    ShowMenu("again")
                    assert(ZO_Menu.items == items and Writes() == writes and menu.shown == 2, place .. " was written to")
                end
            end,
        },
        {
            name = "Item menu order: lines added after the menu has opened come above IC's, in every bag",
            run = function()
                for place, bag in pairs(BAGS) do
                    local menu = CreateMenu(bag, { spacing = 3 })
                    menu.open()
                    local gameLines = {}
                    for index = 1, #GAME do
                        local item = ZO_Menu.items[index].item
                        gameLines[index] = { line = ZO_Menu.items[index], item = item, writes = item.writes }
                        setmetatable(item, { __newindex = function() error("A line above IC's was written to") end })
                    end
                    menu.late("Popup", "Stats to chat")
                    menu.check(Joined(GAME, { ADDED_LATE .. "Popup", ADDED_LATE .. "Stats to chat" }, OWN[place]), place)
                    for index, before in ipairs(gameLines) do
                        assert(ZO_Menu.items[index] == before.line and before.item.writes == before.writes,
                            "A line above IC's was touched")
                    end
                    assert(menu.shown == 2 and ZO_Menu.owner == "late", "The other addon's ShowMenu must go on as it was")
                end
            end,
        },
        {
            name = "Item menu order: a second addon that adds late, and a menu that is shown twice, keep IC's lines last",
            run = function()
                local menu = CreateMenu(BAGS.backpack)
                menu.open()
                menu.late("One", "Two")
                menu.late("Three")
                local expected = Joined(GAME, { ADDED_LATE .. "One", ADDED_LATE .. "Two", ADDED_LATE .. "Three" }, OWN.backpack)
                menu.check(expected, "Two late addons")
                local writes = Writes()
                ShowMenu("again")
                ShowMenu("again")
                menu.check(expected, "Shown again")
                assert(Writes() == writes, "Showing the same menu again changed it")
            end,
        },
        {
            name = "Item menu order: each line still does its own action, also one with a checkbox",
            run = function()
                local menu = CreateMenu(BAGS.craftBag, { spacing = 2 })
                menu.open()
                menu.add("Late checkbox", MENU_ADD_OPTION_CHECKBOX, 4)
                menu.add("Late label", nil, 5)
                ShowMenu("late")
                menu.check(Joined(GAME, { "Late checkbox", "Late label" }, OWN.craftBag))
                for _, line in ipairs(ZO_Menu.items) do
                    if line.item.name ~= TRACK then line.item.OnSelect() end
                end
                assert(table.concat(menu.clicked, "|") == "Use|Destroy|Early addon|Late checkbox|Late label")
                assert(#menu.calls == 2 and menu.calls[1][4] == 1 and menu.calls[2][4] == 5, "IC's lines do something else")
            end,
        },
        {
            name = "Item menu order: the line under the mouse is let go of only if it moves",
            run = function()
                local menu = CreateMenu(BAGS.backpack)
                menu.open()
                ZO_Menu_EnterItem(ZO_Menu.items[#ZO_Menu.items].item)
                menu.late("One")
                assert(menu.selected() == nil, "The game would take another line for the one under the mouse")
                menu.open()
                ZO_Menu_EnterItem(ZO_Menu.items[1].item)
                menu.late("One")
                assert(menu.selected() == 1, "A line that stays lost its highlight")
            end,
        },
        {
            name = "Item menu order: a menu that was closed, and the next one, are left alone",
            run = function()
                local menu = CreateMenu(BAGS.backpack)
                -- The menu closes before the other addon adds its lines: only those are in the new one.
                menu.open()
                ClearMenu()
                menu.late("One", "Two")
                menu.check({ ADDED_LATE .. "One", ADDED_LATE .. "Two" }, "Closed before the late lines")
                -- It closes between the late lines and ShowMenu: nothing is left to show.
                menu.open()
                menu.add("Gone")
                ClearMenu()
                local shown = menu.shown
                assert(ShowMenu("late") == false and menu.shown == shown and ZO_Menu.hidden)
                -- Another menu, as long as or longer than the one before, such as a dropdown list.
                menu.open()
                ClearMenu()
                local other = {}
                for index = 1, 12 do other[index] = "Choice " .. index; menu.add(other[index]) end
                local writes = Writes()
                ShowMenu("other")
                menu.check(other, "Another menu")
                assert(Writes() == writes, "Another menu was written to")
                -- And the next item menu works again.
                menu.open()
                menu.late("One")
                menu.check(Joined(GAME, { ADDED_LATE .. "One" }, OWN.backpack), "The next item menu")
            end,
        },
        {
            name = "Item menu order: IC's lines move down too when they are the first in the menu",
            run = function()
                local menu = CreateMenu(BAGS.chest)
                menu.open(true)
                menu.late("One")
                menu.check(Joined({ ADDED_LATE .. "One" }, OWN.chest))
            end,
        },
    }
end
