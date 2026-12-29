local function Fixture()
    local f = { scenes = {}, updates = {}, events = {}, added = 0, removed = 0, refreshed = 0, view = false }
    InventoryCompanion = {
        Name = "InventoryCompanion_Test",
        accountWide = { ttcIntegration = { state = "enabled" } },
        TamrielTradeCentre = { IsReady = function() return f.ready end },
        GetAutoCategoryState = function() return { enabled = true } end,
    }
    f.ready = true
    InventoryCompanion.AutoCategoryIntegration = {
        IsAvailable = function() return true end,
        IsTTCViewEnabled = function() return f.view end,
        SetTTCViewEnabled = function(value) f.view = value end,
        Run = function(fn) return fn() end,
    }
    AutoCategory = { Inited = true, Enabled = true }
    SCENE_SHOWN, SCENE_HIDING = "shown", "hiding"
    KEYBIND_STRIP_ALIGN_LEFT, EVENT_PLAYER_DEACTIVATED, EVENT_PLAYER_ACTIVATED = 1, 2, 3
    function IsInGamepadPreferredMode() return false end
    function d(message) error(message) end
    SCENE_MANAGER = { GetScene = function(_, name)
        if not f.scenes[name] then
            f.scenes[name] = { RegisterCallback = function(_, _, callback) f.scenes[name].callback = callback end }
        end
        return f.scenes[name]
    end }
    f.fragmentVisible = true
    INVENTORY_FRAGMENT = {
        IsShowing = function() return f.fragmentVisible end,
        RegisterCallback = function(_, _, callback) f.fragmentCallback = callback end,
    }
    KEYBIND_STRIP = {
        AddKeybindButtonGroup = function(_, group) f.added = f.added + 1; f.group = group end,
        RemoveKeybindButtonGroup = function(_, group)
            assert(group == f.group); f.removed = f.removed + 1
        end,
        UpdateKeybindButtonGroup = function() f.refreshed = f.refreshed + 1 end,
    }
    EVENT_MANAGER = {
        RegisterForUpdate = function(_, name, _, callback) f.updates[name] = callback end,
        UnregisterForUpdate = function(_, name) f.updates[name] = nil end,
        RegisterForEvent = function(_, _, event, callback) f.events[event] = callback end,
    }
    assert(loadstring(TTCViewKeybindSource))()
    InventoryCompanion.TTCViewKeybind.Initialize()
    return f, InventoryCompanion.TTCViewKeybind
end

function GetTTCViewKeybindTests()
    return {
        {
            name = "TTC keybind follows scene and integration availability without duplicate registration",
            run = function()
                local f, keybind = Fixture()
                f.scenes.inventory.callback(nil, SCENE_SHOWN)
                assert(f.added == 1 and f.group[1].name() == "TTC Mode: Activate")
                keybind.Refresh()
                assert(f.added == 1)
                f.group[1].callback()
                assert(f.view and f.group[1].name() == "TTC Mode: Active")
                f.fragmentVisible = false
                f.scenes.inventory.callback(nil, SCENE_HIDING)
                assert(f.removed == 1 and f.view and next(f.updates))
                f.scenes.bank.callback(nil, SCENE_SHOWN)
                assert(f.added == 2 and f.view)
                f.ready = false
                keybind.Refresh()
                assert(not f.view and f.removed == 2)
                f.ready = true
                keybind.Refresh()
                assert(f.added == 3)
                keybind.Toggle()
                f.events[EVENT_PLAYER_DEACTIVATED]()
                assert(not f.view)
                f.events[EVENT_PLAYER_ACTIVATED]()
                assert(f.view)
                f.events[EVENT_PLAYER_DEACTIVATED]()
                f.ready = false
                f.events[EVENT_PLAYER_ACTIVATED]()
                assert(not f.view)
            end,
        },
        {
            name = "TTC keybind appears only on inventory lists within store and trade scenes",
            run = function()
                local f = Fixture()
                f.fragmentVisible = false
                f.scenes.store.callback(nil, SCENE_SHOWN)
                assert(f.added == 0)
                f.fragmentVisible = true
                f.fragmentCallback()
                assert(f.added == 1)
                f.fragmentVisible = false
                f.fragmentCallback()
                assert(f.removed == 1)
                f.scenes.store.callback(nil, SCENE_HIDING)
                f.scenes.trade.callback(nil, SCENE_SHOWN)
                assert(f.added == 1)
                f.fragmentVisible = true
                f.fragmentCallback()
                assert(f.added == 2)
            end,
        },
        {
            name = "TTC keybind does not poll while TTC integration is off",
            run = function()
                local f = Fixture()
                InventoryCompanion.accountWide.ttcIntegration.state = "off"
                f.scenes.inventory.callback(nil, SCENE_SHOWN)
                assert(f.added == 0 and next(f.updates) == nil)
                InventoryCompanion.accountWide.ttcIntegration.state = "enabled"
                f.fragmentCallback()
                assert(f.added == 1 and next(f.updates))
            end,
        },
        {
            name = "TTC keybind follows the shared inventory fragment in other scenes",
            run = function()
                local f, keybind = Fixture()
                f.fragmentCallback()
                assert(f.added == 1)
                keybind.Toggle()
                assert(f.view)
                f.fragmentVisible = false
                f.fragmentCallback()
                assert(f.removed == 1 and f.view and next(f.updates))
            end,
        },
    }
end
