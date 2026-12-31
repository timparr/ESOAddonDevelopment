local GetActivePlace = LibTimsUtilities.Interactions.GetActive

local function Load()
    InventoryCompanion = {
        SettingsVersion = 16, state = {}, Utils = {}, accountWide = { hideAllPanels = false }, SetVisibilityTickerNeeded = function() end,
        StartTrackerMarkerPolling = function() end,
    }
    IsShiftKeyDown = function() return true end
    assert(loadstring(PanelLayoutSource))()
    return InventoryCompanion, InventoryCompanion.PanelLayout
end

local function Control(x, y, width, height)
    local control = { x = x, y = y, width = width, height = height, hidden = false, writes = 0, handlers = {} }
    function control:GetLeft() return self.x end
    function control:GetTop() return self.y end
    function control:GetWidth() return self.width end
    function control:GetHeight() return self.height end
    function control:IsHidden() return self.hidden end
    function control:SetHidden(value) self.hidden = value end
    function control:ClearAnchors() end
    function control:SetAnchor(_, _, _, left, top) self.x, self.y = left, top; self.writes = self.writes + 1 end
    function control:SetHandler(key, handler) self.handlers[key] = handler end
    function control:StopMoving() self.handlers.OnMoveStop() end
    return control
end

local function Fixture(scene)
    local addon, layout = Load()
    TOPLEFT = 1
    GuiRoot = Control(0, 0, 1000, 700)
    ZO_CompassFrame = Control(0, 0, 1, 1)
    ZO_CompassFrame.hidden = true
    for _, name in ipairs({ "ZO_PlayerInventory", "ZO_PlayerBank", "ZO_PlayerBankMenu",
        "ZO_HouseBank", "ZO_HouseBankMenu", "ZO_GuildBank", "ZO_GuildBankMenu",
        "ZO_FurnitureVault", "ZO_FurnitureVaultMenu", "ZO_GameMenu_InGame",
        "ZO_OptionsWindow", "ZO_AddOns", "LAMAddonSettingsWindow", "ZO_StoreWindow", "ZO_BuyBack",
        "ZO_RepairWindow", "ZO_StoreWindowMenu", "ZO_StorePanelTabContainer",
        "ZO_Character", "ZO_CharacterWindowStats", "ZO_PlayerProgress", "ZO_MainMenuCategoryBar",
        "ZO_SharedRightPanelBackground", "ZO_SharedRightPanelBackgroundLeft", "ZO_KeybindStripControl",
        "ZO_KeybindStripMungeBackground", "ZO_KeybindStripMungeBackgroundTexture" }) do
        _G[name] = nil
    end
    local state = { scene = scene, currencyVisible = false, saves = 0, transferSaves = 0, transferPositions = {} }
    state.profile = {
        Tracker = { showTrackedItemsPanel = true, Layout_NoScene = { offsetX = 50, offsetY = 50 } },
        Currency = { Layout_NoScene = { offsetX = 700, offsetY = 100 } },
    }
    SCENE_MANAGER = { IsShowing = function(_, name) return name == state.scene end }
    IsInGamepadPreferredMode = function() return false end
    GetCurrentCharacterId = function() return "character" end
    addon.GetSettingsProfile = function() return state.profile end
    addon.GetItemTransferContext = function()
        if state.scene == "bank" or state.scene == "houseBank" then return { key = state.scene } end
    end
    addon.GetItemTransfersPanelPosition = function(key) return state.transferPositions[key] end
    addon.SaveItemTransfersPanelPosition = function(key, x, y)
        state.transferSaves = state.transferSaves + 1
        state.transferPositions[key] = { offsetX = x, offsetY = y }
    end
    addon.GetPanelSettings = function(key) return state.profile[key] end
    addon.GetPanelLayout = function(key, name, character)
        local panel = state.profile[key]
        if name == "Layout_NoScene" then return panel[name] end
        return panel[name] and panel[name][character]
    end
    addon.SavePanelLayout = function(key, name, character, x, y)
        state.saves = state.saves + 1
        local panel = state.profile[key]
        if name == "Layout_NoScene" then panel[name] = { offsetX = x, offsetY = y }
        else
            panel[name] = panel[name] or {}
            panel[name][character] = { offsetX = x, offsetY = y }
        end
    end
    addon.ResetPanelLayouts = function(key)
        state.profile[key].Layout_NoScene = { offsetX = 50, offsetY = 50 }
    end
    addon.IsEditorWindowOpen = function() return false end
    LibTimsUtilities.Interactions.GetActive = function()
        state.placeAsked = (state.placeAsked or 0) + 1
        return state.place
    end
    -- For the addon as it was before the move onto LibTimsUtilities.
    if addon.Utils then addon.Utils.IsItemInteractionActive = function() return false end end
    addon.GetProgressBarResources = function() return {} end
    addon.HasVisibleCurrencyResources = function() return state.currencyVisible end
    addon.HasVisibleCapacityResources = function() return false end
    state.tracker, state.currency = Control(0, 0, 100, 100), Control(0, 0, 120, 80)
    layout.Initialize()
    layout.RegisterPanel("Tracker", state.tracker)
    layout.RegisterPanel("Currency", state.currency)
    return addon, layout, state
end

-- With a gamepad, on a screen of 1920 by 1080 unless the test says otherwise. The free middle is 1006 to 1394 there.
local function GamepadFixture(screenWidth, trackerWidth)
    local addon, layout, state = Fixture(nil)
    -- From the game's zo_gamepadlayoutconstants.lua.
    ZO_GAMEPAD_QUADRANT_2_RIGHT_OFFSET, ZO_GAMEPAD_QUADRANT_4_LEFT_OFFSET = 1006, -526
    ZO_GAMEPAD_QUADRANT_BOTTOM_OFFSET = -125
    GuiRoot.width, GuiRoot.height = screenWidth or 1920, 1080
    state.tracker.width = trackerWidth or 340
    state.profile.Tracker.Layout_NoScene = { offsetX = 242, offsetY = 71 }
    IsInGamepadPreferredMode = function() return true end
    layout.CompleteInitialization()
    return addon, layout, state
end

local function AssertAt(control, x, y, message)
    assert(not control.hidden and control.x == x and control.y == y, string.format("%s: %s at %s,%s instead of %s,%s",
        message, control.hidden and "hidden" or "shown", control.x, control.y, x, y))
end

local function AssertNothingSaved(state)
    local saved = state.profile.Tracker.Layout_NoScene
    assert(state.saves == 0 and saved.offsetX == 242 and saved.offsetY == 71, "No saved position may change")
end

function GetPanelLayoutTests()
    return {
        {
            name = "Summary group alone keeps the panel visible through layout updates",
            run = function()
                local addon, layout, state = Fixture(nil)
                addon.SettingsVersion = 17
                ZO_CompassFrame.hidden = false
                local groupVisible, updates = true, 0
                addon.HasVisibleSummaryGroups = function() return groupVisible end
                addon.TrackingSnapshot = { UpdateConsumers = function() updates = updates + 1 end }
                layout.CompleteInitialization()
                assert(not state.currency.hidden and updates > 0)
                groupVisible = false
                layout.UpdateVisibility()
                assert(state.currency.hidden)
                groupVisible = true
                addon.accountWide.hideAllPanels = true
                layout.UpdateVisibility()
                assert(state.currency.hidden)
            end,
        },
        {
            name = "With a gamepad the tracker stays visible at the four places, and only there",
            run = function()
                if OldUtils() then return "Skipped: this is the addon before the move." end
                local addon, layout, state = GamepadFixture()
                state.currencyVisible, state.placeAsked = true, nil
                IsInGamepadPreferredMode = function() return false end
                layout.UpdateContext()
                assert(state.tracker.hidden and state.placeAsked == nil, "With the keyboard the library isn't asked")
                IsInGamepadPreferredMode = function() return true end
                local places = LibTimsUtilities.Interactions
                for _, place in ipairs({ places.Bank, places.Store, places.Fence, places.Inventory }) do
                    state.place = place
                    layout.UpdateContext()
                    assert(not state.tracker.hidden and state.currency.hidden, place)
                end
                for _, place in ipairs({ "a place that the library may add", false }) do
                    state.place = place or nil
                    layout.UpdateContext()
                    assert(state.tracker.hidden, tostring(place))
                end
            end,
        },
        {
            name = "With a gamepad the tracker follows the library's own answer",
            run = function()
                if OldUtils() then return "Skipped: this is the addon before the move." end
                local addon, layout, state = GamepadFixture()
                local bank, guildBank, interaction = false, false, 0
                INTERACTION_VENDOR, INTERACTION_STABLE = 15, 25
                IsBankOpen = function() return bank end
                IsGuildBankOpen = function() return guildBank end
                GetInteractionType = function() return interaction end
                LibTimsUtilities.Interactions.GetActive = GetActivePlace
                for _, case in ipairs({
                    { "nothing", nil, false },
                    { "the inventory", "gamepad_inventory_root", true },
                    { "a store", "gamepad_store", true, INTERACTION_VENDOR },
                    { "a stable", "gamepad_store", false, INTERACTION_STABLE },
                    { "a house preview", nil, false, INTERACTION_VENDOR },
                    { "a bank", nil, true, 0, true },
                    { "a guild bank", nil, false, 0, false, true },
                }) do
                    state.scene, interaction, bank, guildBank = case[2], case[4] or 0, case[5] == true, case[6] == true
                    layout.UpdateContext()
                    assert(state.tracker.hidden == not case[3], case[1])
                end
            end,
        },
        {
            name = "With a gamepad the tracker stands in the free middle at the four places, and goes back on closing",
            run = function()
                if OldUtils() then return "Skipped: this is the addon before the move." end
                local addon, layout, state = GamepadFixture()
                local places = LibTimsUtilities.Interactions
                for _, place in ipairs({ places.Bank, places.Store, places.Fence, places.Inventory }) do
                    state.place = place
                    -- A refresh can come before the layout has noticed the place. The tracker mustn't show on the list then.
                    layout.UpdateVisibility()
                    assert(state.tracker.hidden, place)
                    local writes = state.tracker.writes
                    layout.UpdateContext()
                    AssertAt(state.tracker, 1030, 71, place)
                    assert(not layout.IsNormalContext(), "The tracker's own redraw must leave the position to the layout")
                    for _ = 1, 5 do layout.UpdateContext() end
                    assert(state.tracker.writes == writes + 1, "It is placed once, and stays put")
                    state.place, ZO_CompassFrame.hidden = nil, false
                    layout.UpdateContext()
                    AssertAt(state.tracker, 242, 71, "closed " .. place)
                    ZO_CompassFrame.hidden = true
                end
                AssertNothingSaved(state)
            end,
        },
        {
            name = "With a gamepad the tracker is hidden where the free middle is too small, also with the compass on",
            run = function()
                if OldUtils() then return "Skipped: this is the addon before the move." end
                for _, case in ipairs({
                    { 1920, 378, 1011 }, { 1920, 379 }, { 1728, 186, 1011 }, { 1728, 187 }, { 1500, 10 }, { 2560, 340, 1350 },
                }) do
                    local addon, layout, state = GamepadFixture(case[1], case[2])
                    local needed
                    addon.SetVisibilityTickerNeeded = function(value) needed = value end
                    state.place = LibTimsUtilities.Interactions.Inventory
                    for _, compassHidden in ipairs({ true, false }) do
                        ZO_CompassFrame.hidden = compassHidden
                        layout.UpdateContext()
                        if case[3] then AssertAt(state.tracker, case[3], 71, case[1] .. " wide")
                        else assert(state.tracker.hidden, case[1] .. " wide, tracker " .. case[2]) end
                        assert(needed == true, "Without the updates, a hidden tracker would never come back")
                    end
                    state.place = nil
                    layout.UpdateContext()
                    AssertAt(state.tracker, 242, 71, "closed")
                    AssertNothingSaved(state)
                end
            end,
        },
        {
            name = "With a gamepad a tracker that grows or shrinks, or a new screen size, is placed again at once",
            run = function()
                if OldUtils() then return "Skipped: this is the addon before the move." end
                local _, layout, state = GamepadFixture()
                state.place = LibTimsUtilities.Interactions.Bank
                layout.UpdateContext()
                local tracker = state.tracker
                -- The tracker's own refresh ends in UpdateVisibility.
                tracker.width = 300
                layout.UpdateVisibility()
                AssertAt(tracker, 1050, 71, "narrower")
                tracker.height = 900
                layout.UpdateVisibility()
                AssertAt(tracker, 1050, 55, "moved up for the keybind strip")
                tracker.height = 956
                layout.UpdateVisibility()
                assert(tracker.hidden, "Too high")
                tracker.height = 100
                layout.UpdateVisibility()
                AssertAt(tracker, 1050, 71, "its own height again")
                tracker.width = 400
                layout.UpdateVisibility()
                assert(tracker.hidden, "Too wide")
                GuiRoot.width = 2560
                layout.UpdateContext()
                AssertAt(tracker, 1320, 71, "a wider screen")
                AssertNothingSaved(state)
            end,
        },
        {
            name = "With a gamepad a drag of the tracker ends in the free middle and saves nothing, also when the window closes",
            run = function()
                if OldUtils() then return "Skipped: this is the addon before the move." end
                local _, layout, state = GamepadFixture()
                local tracker = state.tracker
                local function Drag()
                    state.place = LibTimsUtilities.Interactions.Store
                    layout.UpdateContext()
                    layout.OnMoveStart("Tracker")
                    tracker.x, tracker.y = 300, 400
                    layout.UpdateContext()
                    AssertAt(tracker, 300, 400, "while it is dragged")
                end
                Drag()
                layout.OnMoveStop("Tracker")
                AssertAt(tracker, 1030, 71, "dropped")
                layout.OnMoveStart("Tracker")
                layout.OnMoveStop("Tracker")
                -- The window closes during the drag, and the layout notices first, or the drop comes first.
                Drag()
                state.place, ZO_CompassFrame.hidden = nil, false
                layout.UpdateContext()
                AssertAt(tracker, 242, 71, "closed during a drag")
                layout.OnMoveStop("Tracker")
                Drag()
                state.place = nil
                layout.OnMoveStop("Tracker")
                layout.UpdateContext()
                AssertAt(tracker, 242, 71, "dropped after closing")
                AssertNothingSaved(state)
            end,
        },
        {
            name = "Changing the input mode or reloading at a gamepad place moves the tracker and saves nothing",
            run = function()
                if OldUtils() then return "Skipped: this is the addon before the move." end
                local addon, layout, state = GamepadFixture()
                local gamepad = true
                IsInGamepadPreferredMode = function() return gamepad end
                state.place, ZO_CompassFrame.hidden = LibTimsUtilities.Interactions.Inventory, false
                layout.UpdateContext()
                AssertAt(state.tracker, 1030, 71, "gamepad")
                gamepad = false
                layout.UpdateContext()
                AssertAt(state.tracker, 242, 71, "keyboard")
                gamepad = true
                layout.UpdateContext()
                AssertAt(state.tracker, 1030, 71, "gamepad again")
                -- /reloadui, and another profile with its own position.
                layout.Initialize()
                layout.RegisterPanel("Tracker", state.tracker)
                layout.RegisterPanel("Currency", state.currency)
                layout.CompleteInitialization()
                AssertAt(state.tracker, 1030, 71, "after a reload")
                AssertNothingSaved(state)
                state.profile = { Tracker = { showTrackedItemsPanel = true, Layout_NoScene = { offsetX = 20, offsetY = 300 } },
                    Currency = state.profile.Currency }
                layout.OnProfileChanged()
                AssertAt(state.tracker, 1030, 300, "another profile")
                -- With the group editor open, the editor's own layout applies.
                addon.IsEditorWindowOpen = function() return true, Control(900, 0, 600, 1080) end
                layout.UpdateContext()
                AssertAt(state.tracker, 20, 300, "beside the editor")
                assert(state.saves == 0)
            end,
        },
        {
            name = "At a gamepad place the other panels show, move and save as without one",
            run = function()
                if OldUtils() then return "Skipped: this is the addon before the move." end
                local addon, layout, state = GamepadFixture()
                state.currencyVisible, state.place = true, LibTimsUtilities.Interactions.Bank
                layout.UpdateContext()
                assert(state.currency.hidden and not state.tracker.hidden)
                addon.state.isCurrencySettingsOpen = true
                layout.UpdateContext()
                AssertAt(state.currency, 700, 100, "the preview")
                layout.OnMoveStart("Currency")
                state.currency.x, state.currency.y = 600, 500
                layout.OnMoveStop("Currency")
                local saved = state.profile.Currency.Layout_NoScene
                assert(state.saves == 1 and saved.offsetX == 600 and saved.offsetY == 500, "It saves its normal position")
                layout.ResetPanelPosition("Currency")
                AssertAt(state.currency, 50, 50, "reset")
                -- Between a change to the keyboard and the next update, nothing shows that wouldn't there.
                IsInGamepadPreferredMode = function() return false end
                layout.UpdateVisibility()
                assert(state.currency.hidden)
            end,
        },
        {
            name = "Quick Transfers snaps next to another panel at a bank, and stays when nothing is near",
            run = function()
                local _, layout, state = Fixture("bank")
                ZO_PlayerBank = Control(800, 0, 200, 650)
                local transfer = Control(0, 0, 200, 200)
                layout.RegisterItemTransfersPanel(transfer)
                layout.CompleteInitialization()
                IsShiftKeyDown = function() return false end
                local function Drop(x, y)
                    transfer.handlers.OnMoveStart()
                    transfer.x, transfer.y = x, y
                    local writes = transfer.writes
                    transfer.handlers.OnMoveStop()
                    return transfer.writes - writes
                end
                assert(state.tracker.x == 50 and not state.tracker.hidden)
                -- Entering the bank's layout again after a drop places it once. A panel that snaps is placed once more, before that.
                assert(Drop(158, 50) == 2 and transfer.x == 155 and transfer.y == 50, "It must snap beside the tracker")
                assert(state.transferPositions.bank.offsetX == 155)
                assert(Drop(400, 300) == 1, "A panel that stays where it was dropped isn't placed again by the drop")
                assert(transfer.x == 400 and transfer.y == 300 and state.transferSaves == 2)
            end,
        },
        {
            name = "A panel that is dropped where it can stay isn't placed again",
            run = function()
                local _, layout, state = Fixture(nil)
                state.currencyVisible = true
                ZO_CompassFrame.hidden = false
                layout.CompleteInitialization()
                IsShiftKeyDown = function() return false end
                layout.OnMoveStart("Tracker")
                state.tracker.x, state.tracker.y = 300, 400
                local writes = state.tracker.writes
                layout.OnMoveStop("Tracker")
                assert(state.tracker.writes == writes and state.saves == 1 and state.tracker.x == 300)
                layout.OnMoveStart("Tracker")
                state.tracker.x, state.tracker.y = 592, 100
                layout.OnMoveStop("Tracker")
                assert(state.tracker.writes == writes + 1 and state.tracker.x == 595 and state.tracker.y == 100)
            end,
        },
        {
            name = "Global hide overrides preview without changing individual panel settings",
            run = function()
                local addon, layout, state = Fixture("gameMenuInGame")
                ZO_CompassFrame.hidden = false
                IsInGamepadPreferredMode = function() return true end
                addon.state.isCurrencySettingsOpen = true
                state.profile.Currency.showCurrencyPanel = true
                state.profile["capacity:bag"] = { Layout_NoScene = { offsetX = 0, offsetY = 200 } }
                addon.GetProgressBarResources = function() return { { key = "capacity:bag" } } end
                addon.GetProgressBarSettings = function() return { showBar = true } end
                addon.GetProgressBarResourceValues = function() return {} end
                local bar = Control(0, 0, 100, 20)
                layout.RegisterPanel("capacity:bag", bar)
                layout.CompleteInitialization()
                assert(not state.tracker.hidden and not state.currency.hidden and not bar.hidden)
                addon.accountWide.hideAllPanels = true
                layout.UpdateVisibility()
                assert(state.tracker.hidden and state.currency.hidden and bar.hidden)
                assert(state.profile.Tracker.showTrackedItemsPanel and state.profile.Currency.showCurrencyPanel)
                addon.accountWide.hideAllPanels = false
                state.profile.Currency.showCurrencyPanel = false
                layout.UpdateVisibility()
                assert(not state.tracker.hidden and state.currency.hidden and not bar.hidden)
            end,
        },
        {
            name = "Transfer layout shares snapping and Shift drops and restores separate bank chest positions",
            run = function()
                local _, layout, state = Fixture("bank")
                ZO_PlayerBank = Control(800, 0, 200, 650)
                ZO_HouseBank = Control(800, 0, 200, 650)
                state.currencyVisible = true
                state.profile.Currency.Layout_NoScene = { offsetX = 200, offsetY = 100 }
                local transfer = Control(0, 0, 100, 100)
                layout.RegisterItemTransfersPanel(transfer)
                layout.CompleteInitialization()
                IsShiftKeyDown = function() return false end
                transfer.handlers.OnMoveStart()
                transfer.x, transfer.y = 204, 189
                transfer.handlers.OnMoveStop()
                assert(transfer.x == 200 and transfer.y == 185, "Transfer drops must use shared docking")
                assert(state.transferPositions.bank.offsetX == 200 and state.transferSaves == 1)
                IsShiftKeyDown = function() return true end
                transfer.handlers.OnMoveStart()
                transfer.x, transfer.y = 204, 189
                transfer.handlers.OnMoveStop()
                assert(transfer.x == 204 and transfer.y == 189 and state.transferSaves == 2)
                layout.Initialize()
                layout.RegisterPanel("Tracker", state.tracker)
                layout.RegisterPanel("Currency", state.currency)
                layout.RegisterItemTransfersPanel(transfer)
                layout.CompleteInitialization()
                assert(transfer.x == 204 and transfer.y == 189 and state.transferSaves == 2,
                    "Reconstructed layout state must restore saved coordinates without saving")
                IsShiftKeyDown = function() return false end
                layout.OnMoveStart("Tracker")
                state.tracker.x, state.tracker.y = 208, 298
                layout.OnMoveStop("Tracker")
                assert(state.tracker.x == 204 and state.tracker.y == 294,
                    "Other panels must also snap to the transfer panel")
                state.scene = "houseBank"
                layout.UpdateContext()
                assert(transfer.x == 695 and transfer.y == 550 and state.transferPositions.houseBank == nil)
                IsShiftKeyDown = function() return true end
                transfer.handlers.OnMoveStart()
                transfer.x, transfer.y = 400, 300
                transfer.handlers.OnMoveStop()
                state.scene = "bank"
                layout.UpdateContext()
                assert(transfer.x == 204 and transfer.y == 189)
                state.scene = "houseBank"
                layout.UpdateContext()
                assert(transfer.x == 400 and transfer.y == 300 and state.transferSaves == 3)
            end,
        },
        {
            name = "Transfer drags canceled by storage or profile changes never save",
            run = function()
                local _, layout, state = Fixture("bank")
                ZO_PlayerBank = Control(800, 0, 200, 650)
                local transfer = Control(0, 0, 100, 100)
                layout.RegisterItemTransfersPanel(transfer)
                layout.CompleteInitialization()
                transfer.handlers.OnMoveStart()
                transfer.x, transfer.y = 300, 300
                state.scene = nil
                transfer.handlers.OnMoveStop()
                assert(state.transferSaves == 0 and state.transferPositions.bank == nil)
                state.scene = "bank"
                layout.UpdateContext()
                transfer.handlers.OnMoveStart()
                transfer.x, transfer.y = 300, 300
                state.profile = { Tracker = state.profile.Tracker, Currency = state.profile.Currency }
                transfer.handlers.OnMoveStop()
                assert(state.transferSaves == 0 and state.transferPositions.bank == nil)
            end,
        },
        {
            name = "Transfer saved coordinates survive temporary bank avoidance without automatic writes",
            run = function()
                local _, layout, state = Fixture("bank")
                ZO_PlayerBank = Control(800, 0, 200, 650)
                state.transferPositions.bank = { offsetX = 600, offsetY = 200 }
                local transfer = Control(0, 0, 200, 200)
                layout.RegisterItemTransfersPanel(transfer)
                layout.CompleteInitialization()
                assert(transfer.x == 600 and transfer.y == 200,
                    "Saved edge contact must not be displaced just for padding")
                ZO_PlayerBank.x = 750
                layout.UpdateContext()
                assert(transfer.x + transfer.width <= 750)
                assert(state.transferPositions.bank.offsetX == 600 and state.transferPositions.bank.offsetY == 200
                    and state.transferSaves == 0)
                ZO_PlayerBank.x = 800
                layout.UpdateContext()
                assert(transfer.x == 600 and transfer.y == 200 and state.transferSaves == 0)
            end,
        },
        {
            name = "Transfer layout anchors bank and chest bottom-left before displacing HUD panels without saving",
            run = function()
                for _, context in ipairs({ { "bank", "ZO_PlayerBank" }, { "houseBank", "ZO_HouseBank" } }) do
                    local _, layout, state = Fixture(context[1])
                    _G[context[2]] = Control(700, 50, 300, 600)
                    state.profile.Tracker.Layout_NoScene = { offsetX = 500, offsetY = 300 }
                    state.profile.Currency.Layout_NoScene = { offsetX = 480, offsetY = 450 }
                    state.currencyVisible = true
                    local transfer = Control(0, 0, 260, 400)
                    layout.RegisterItemTransfersPanel(transfer)
                    layout.CompleteInitialization()
                    assert(transfer.x == 435 and transfer.y == 250)
                    for _, hud in ipairs({ state.tracker, state.currency }) do
                        assert(hud.x + hud.width <= transfer.x or hud.x >= transfer.x + transfer.width
                            or hud.y + hud.height <= transfer.y or hud.y >= transfer.y + transfer.height,
                            "HUD panels must yield the transfer rectangle")
                    end
                    local writes = transfer.writes
                    for _ = 1, 20 do layout.UpdateContext() end
                    assert(transfer.writes == writes and state.saves == 0)
                    transfer.handlers.OnMoveStart()
                    transfer.x, transfer.y = 15, 20
                    layout.UpdateContext()
                    transfer.handlers.OnMoveStop()
                    assert(transfer.x == 15 and transfer.y == 20, "Unchanged geometry must preserve a manual move")
                    _G[context[2]].height = 550
                    layout.UpdateContext()
                    assert(transfer.x == 15 and transfer.y == 20 and state.transferSaves == 1,
                        "Bank geometry changes must prefer the user's saved position")
                    assert(state.saves == 0 and state.profile.Tracker.Layout_NoScene.offsetX == 500)
                end
            end,
        },
        {
            name = "Transfer layout respects backdrop and footer and follows geometry with HUD panels disabled",
            run = function()
                local addon, layout, state = Fixture("bank")
                state.profile.Tracker.showTrackedItemsPanel = false
                ZO_PlayerBank = Control(800, 80, 200, 650)
                ZO_SharedRightPanelBackground = Control(760, 0, 240, 700)
                ZO_SharedRightPanelBackgroundLeft = Control(760, 0, 240, 700)
                ZO_KeybindStripControl = Control(0, 550, 1000, 150)
                local transfer, needed = Control(0, 0, 200, 250)
                addon.SetVisibilityTickerNeeded = function(value) needed = value end
                layout.RegisterItemTransfersPanel(transfer)
                layout.CompleteInitialization()
                assert(transfer.x == 555 and transfer.y + transfer.height == 545 and needed)
                ZO_SharedRightPanelBackgroundLeft.x = 740
                ZO_KeybindStripControl.y = 520
                layout.UpdateContext()
                assert(transfer.x == 535 and transfer.y + transfer.height == 515)
                transfer:SetHidden(true)
                layout.UpdateContext()
                assert(needed == false and state.saves == 0)
            end,
        },
        {
            name = "Transfer layout uses existing placement fallback when the bank has no left-side space",
            run = function()
                local _, layout = Fixture("bank")
                ZO_PlayerBank = Control(100, 200, 650, 300)
                local transfer = Control(0, 0, 200, 200)
                layout.RegisterItemTransfersPanel(transfer)
                layout.CompleteInitialization()
                assert(transfer.x == 755 and transfer.y == 200,
                    "Fallback must clear the bank rather than clamp into it")
            end,
        },
        {
            name = "Panel layout requests the visibility ticker only while a HUD consumer needs it",
            run = function()
                local addon, layout, state = Fixture(nil)
                local needed
                addon.SetVisibilityTickerNeeded = function(value) needed = value end
                state.profile.Tracker.showTrackedItemsPanel = false
                layout.CompleteInitialization()
                assert(needed == false)

                state.profile.Tracker.showTrackedItemsPanel = true
                layout.UpdateVisibility()
                assert(needed and state.tracker:IsHidden(), "A hidden compass must not stop observation")
                state.currencyVisible = true
                state.profile.Tracker.showTrackedItemsPanel = false
                layout.UpdateVisibility()
                assert(needed, "The currency panel still needs observation")
                state.currencyVisible = false

                local key = "capacity:bag"
                local barSettings = { showBar = true, Layout_NoScene = { offsetX = 300, offsetY = 100 } }
                state.profile[key] = barSettings
                addon.GetProgressBarSettings = function() return barSettings end
                addon.GetProgressBarResources = function() return { { key = key } } end
                addon.GetProgressBarResourceValues = function() return { amount = 5, cap = 10 } end
                layout.RegisterPanel(key, Control(0, 0, 200, 30))
                layout.UpdateVisibility()
                assert(needed, "A standalone bar independently needs observation")
                barSettings.showBar = false
                layout.UpdateVisibility()
                assert(needed == false)

                addon.state.isCurrencySettingsOpen = true
                layout.UpdateContext()
                assert(needed and state.currency:IsHidden(), "Observe input mode changes even in keyboard mode")
                IsInGamepadPreferredMode = function() return true end
                layout.UpdateContext()
                assert(needed and not state.currency:IsHidden())
                addon.state.isCurrencySettingsOpen = false
                layout.UpdateContext()
                assert(needed == false and state.currency:IsHidden())
            end,
        },
        {
            name = "Panel layout default drop docks and aligns while Shift preserves the exact scene drop",
            run = function()
                local _, layout, state = Fixture("inventory")
                ZO_PlayerInventory = Control(800, 0, 200, 700)
                state.currencyVisible = true
                state.profile.Currency.Layout_NoScene = { offsetX = 200, offsetY = 100 }
                layout.CompleteInitialization()
                local shift = false
                IsShiftKeyDown = function() return shift end
                layout.OnMoveStart("Tracker")
                state.tracker.x, state.tracker.y = 204, 189
                shift = true
                layout.OnMoveStop("Tracker")
                assert(state.tracker.x == 204 and state.tracker.y == 189)
                layout.OnMoveStart("Tracker")
                shift = false
                layout.OnMoveStop("Tracker")
                assert(state.tracker.x == 200 and state.tracker.y == 185)
                assert(state.currency.x == 200 and state.currency.y == 100)
                local saved = state.profile.Tracker.Layout_InventoryScene.character
                assert(saved.offsetX == 200 and saved.offsetY == 185 and state.saves == 2)
                state.scene = nil; layout.UpdateContext()
                assert(state.tracker.x == 50 and state.tracker.y == 50)
                state.scene = "inventory"; layout.UpdateContext()
                assert(state.tracker.x == 200 and state.tracker.y == 185)
                layout.OnMoveStart("Tracker")
                state.scene = nil; layout.UpdateContext()
                assert(state.saves == 2, "Canceling a drag must not save")
            end,
        },
        {
            name = "Panel layout snapping ignores hidden and distant targets and rejects ZOS overlap",
            run = function()
                local _, layout, state = Fixture("inventory")
                ZO_PlayerInventory = Control(200, 185, 600, 515)
                state.profile.Currency.Layout_NoScene = { offsetX = 200, offsetY = 100 }
                layout.CompleteInitialization()
                IsShiftKeyDown = function() return false end
                local function Drop(x, y)
                    layout.OnMoveStart("Tracker")
                    state.tracker.x, state.tracker.y = x, y
                    layout.OnMoveStop("Tracker")
                    assert(state.tracker.x == x and state.tracker.y == y)
                end
                Drop(204, 189) -- hidden target
                state.currencyVisible = true
                layout.UpdateVisibility()
                Drop(204, 189) -- docking here would overlap ZOS UI
                Drop(204, 400) -- aligned edge, but target is far away
                state.scene = nil
                ZO_CompassFrame.hidden = false
                layout.UpdateContext()
                layout.OnMoveStart("Tracker")
                state.tracker.x, state.tracker.y = 204, 189
                layout.OnMoveStop("Tracker")
                local saved = state.profile.Tracker.Layout_NoScene
                assert(saved.offsetX == 200 and saved.offsetY == 185, "Normal drops must save only the normal layout")
            end,
        },
        {
            name = "Panel layout full-width bars dock side by side or clear overlap beyond the usual range",
            run = function()
                local addon, layout, state = Fixture("inventory")
                ZO_PlayerInventory = Control(800, 0, 200, 700)
                state.profile["capacity:bag"] = { Layout_NoScene = { offsetX = 200, offsetY = 100 } }
                state.profile["capacity:bank"] = { Layout_NoScene = { offsetX = 500, offsetY = 100 } }
                addon.GetProgressBarResources = function()
                    return { { key = "capacity:bag" }, { key = "capacity:bank" } }
                end
                addon.GetProgressBarSettings = function() return { showBar = true } end
                addon.GetProgressBarResourceValues = function() return 1 end
                local target = Control(0, 0, 234, 22)
                local bar = Control(0, 0, 234, 22)
                layout.RegisterPanel("capacity:bag", target)
                layout.RegisterPanel("capacity:bank", bar)
                layout.CompleteInitialization()
                local shift = false
                IsShiftKeyDown = function() return shift end
                local function Drop(x, y)
                    layout.OnMoveStart("capacity:bank")
                    bar.x, bar.y = x, y
                    layout.OnMoveStop("capacity:bank")
                end
                Drop(440, 101)
                assert(bar.x == target.x + target.width + 5 and bar.y == target.y)
                Drop(400, 102)
                assert(bar.x == 400 and bar.y == 127, "Choose the shortest clear move, even beyond 12 px")
                ZO_PlayerInventory = Control(0, 123, 800, 577)
                Drop(400, 102)
                assert(bar.x == 400 and bar.y == 73, "Use the next clear edge if ESO UI blocks the nearest")
                shift = true
                Drop(400, 102)
                assert(bar.x == 400 and bar.y == 102, "Shift preserves an intentional overlap")
                assert(target.x == 200 and target.y == 100)
            end,
        },
        {
            name = "Panel layout resource registration preserves scene anchors across bar refresh and setting changes",
            run = function()
                local profile = { PanelSettings = {}, progressBarAlertColors = {} }
                local registered = {}
                InventoryCompanion = {
                    GetSettingsProfile = function() return profile end,
                    GetCappedCurrencyList = function() return {} end,
                    GetPanelLayout = function(key) return profile.PanelSettings[key].Layout_NoScene end,
                    SavePanelLayout = function(key, _, _, x, y)
                        profile.PanelSettings[key].Layout_NoScene = { offsetX = x, offsetY = y }
                    end,
                    PanelLayout = {
                        RegisterPanel = function(key, control) registered[key] = control end,
                        UpdateVisibility = function() end,
                    },
                }
                local addon = InventoryCompanion
                local function Visual()
                    local c = Control(0, 0, 300, 30)
                    for _, method in ipairs({ "SetTexture", "SetDrawLayer", "SetDrawLevel", "SetTextureCoords",
                        "SetBarAlignment", "SetMinMax", "SetValue", "SetText" }) do c[method] = function() end end
                    return c
                end
                ZO_ColorDef = { New = function() return {} end }
                ZO_XP_BAR_GRADIENT_COLORS = {}
                ZO_StatusBar_SetGradientColor = function() end
                CreateControlFromVirtual = Visual
                GetControl = Visual
                GetNumBagUsedSlots = function() return 1 end
                GetBagSize = function() return 100 end
                GetBagUseableSize = function() return 100 end
                assert(loadstring(ProgressBarSource))()
                assert(loadstring(ResourceBarSource))()
                addon.InitializeProgressBarResources()
                assert(addon.GetProgressBarSettings("capacity:bag").offsetY == 90)
                addon.InitResourceProgressBars()
                local bag = assert(registered["capacity:bag"])
                bag.x, bag.y = 700, 400
                addon.RefreshResourceProgressBars()
                assert(bag.x == 700 and bag.y == 400, "Refresh must not restore normal anchors")
                addon.SetProgressBarSetting("capacity:bag", "showBar", false)
                assert(profile.PanelSettings["capacity:bag"].Layout_NoScene.offsetY == 90)
                addon.SetProgressBarSetting("capacity:bag", "showBar", true)
                assert(profile.PanelSettings["capacity:bag"].Layout_NoScene.offsetY == 90,
                    "Pruning a default preference must retain its layouts")
            end,
        },
        {
            name = "Panel layout deterministic side stacks, spacing and rollback",
            run = function()
                local _, layout = Load()
                local window = { x = 200, y = 0, width = 300, height = 400 }
                local panels = { { key = "a", width = 100, height = 80 }, { key = "b", width = 150, height = 60 } }
                local result = layout.PlaceDisplaced(panels, window, { window }, {}, 1000, 500)
                assert(result.a.offsetX == 505 and result.a.offsetY == 0)
                assert(result.b.offsetX == 505 and result.b.offsetY == 85)
                local blocker = { x = 505, y = 0, width = 150, height = 450 }
                result = layout.PlaceDisplaced(panels, window, { window, blocker }, {}, 1000, 500)
                assert(result.a.offsetX == 95 and result.b.offsetX == 45, "Retry must discard right-side partial results")
                local retained = { x = 505, y = 0, width = 100, height = 10 }
                result = layout.PlaceDisplaced(panels, window, { window }, { retained }, 1000, 500)
                assert(result.a.offsetY == 15 and result.b.offsetY == 100)
            end,
        },
        {
            name = "Panel layout fallback reserves retained panels without sacrificing ZOS avoidance",
            run = function()
                local _, layout = Load()
                local panels = { { key = "a", width = 100, height = 100 } }
                local window = { x = 300, y = 0, width = 400, height = 100 }
                local retained = {
                    { x = 195, y = 0, width = 100, height = 700 },
                    { x = 705, y = 0, width = 100, height = 700 },
                }
                local result = layout.PlaceDisplaced(panels, window, { window }, retained, 1000, 700)
                assert(result.a.offsetX == 900 and result.a.offsetY == 0,
                    "Fallback must skip retained panels when a clear candidate exists")
                window = { x = 800, y = 0, width = 200, height = 700 }
                retained = { { x = 0, y = 0, width = 800, height = 700 } }
                result = layout.PlaceDisplaced(panels, window, { window }, retained, 1000, 700)
                assert(result.a.offsetX == 695,
                    "When all candidates overlap IC, retain a ZOS-clear candidate rather than the first fallback")
            end,
        },
        {
            name = "Panel layout constrained fallback staggers 20 pixels and clamps oversized panels",
            run = function()
                local _, layout = Load()
                local window = { x = 0, y = 0, width = 500, height = 300 }
                local panels = { { key = "a", width = 100, height = 80 }, { key = "b", width = 100, height = 80 } }
                local result = layout.PlaceDisplaced(panels, window, { window }, {}, 500, 300)
                assert(result.b.offsetX - result.a.offsetX == 20 and result.b.offsetY - result.a.offsetY == 20)
                panels[1].width, panels[1].height = 600, 400
                result = layout.PlaceDisplaced(panels, window, { window }, {}, 500, 300)
                assert(result.a.offsetX == 0 and result.a.offsetY == 0)
            end,
        },
        {
            name = "Panel layout startup placeholder visibility drag and normal restoration",
            run = function()
                local addon, layout = Load()
                TOPLEFT = 1
                GuiRoot = Control(0, 0, 1000, 700)
                ZO_PlayerBank = Control(0, 0, 400, 500)
                ZO_PlayerInventory = nil
                ZO_CompassFrame = Control(0, 0, 1, 1)
                local scene, character = "bank", "character-one"
                SCENE_MANAGER = { IsShowing = function(_, name) return scene == name end }
                IsInGamepadPreferredMode = function() return false end
                GetCurrentCharacterId = function() return character end
                local profile = { Tracker = { showTrackedItemsPanel = true,
                    Layout_NoScene = { offsetX = 50, offsetY = 50 } },
                    Currency = { Layout_NoScene = { offsetX = 20, offsetY = 200 } } }
                addon.GetSettingsProfile = function() return profile end
                addon.GetPanelSettings = function(key) return assert(profile[key]) end
                addon.GetPanelLayout = function(key, name, id)
                    local panel = profile[key]
                    if name == "Layout_NoScene" then return panel[name] end
                    return panel[name] and panel[name][id]
                end
                addon.SavePanelLayout = function(key, name, id, x, y)
                    if name == "Layout_NoScene" then profile[key][name] = { offsetX = x, offsetY = y }
                    else
                        profile[key][name] = profile[key][name] or {}
                        profile[key][name][id] = { offsetX = x, offsetY = y }
                    end
                end
                addon.IsEditorWindowOpen = function() return false end
                addon.GetProgressBarResources = function() return {} end
                addon.HasVisibleCurrencyResources = function() return false end
                addon.HasVisibleCapacityResources = function() return false end
                local tracker = Control(0, 0, 100, 100)
                layout.Initialize()
                layout.RegisterPanel("Tracker", tracker)
                assert(tracker.x == 50)
                layout.UpdateContext()
                assert(tracker.x == 50, "Startup callbacks cannot enter scenes")
                layout.CompleteInitialization()
                assert(tracker.x == 405 and not tracker.hidden)
                local writes = tracker.writes
                tracker.width = 200
                for _ = 1, 20 do layout.UpdateContext() end
                assert(tracker.writes == writes, "Unobstructed growth must not force anchors")
                layout.OnMoveStart("Tracker")
                tracker.x, tracker.y = 650, 200
                layout.OnMoveStop("Tracker")
                assert(profile.Tracker.Layout_BankScene[character].offsetX == 650)
                assert(profile.Tracker.Layout_NoScene.offsetX == 50)
                scene = nil; layout.UpdateContext()
                assert(tracker.x == 50 and tracker.y == 50)
                scene = "bank"; layout.UpdateContext()
                assert(tracker.x == 650 and tracker.y == 200)
                layout.OnMoveStart("Tracker"); tracker.x = 700
                scene = nil; layout.UpdateContext()
                assert(tracker.x == 50 and profile.Tracker.Layout_BankScene[character].offsetX == 650)
                profile.Tracker.showTrackedItemsPanel = false
                layout.UpdateContext()
                assert(tracker.hidden)
                profile.Tracker.showTrackedItemsPanel = true
                ZO_PlayerInventory = Control(0, 0, 400, 500)
                ZO_HouseBank = Control(0, 0, 400, 500)
                ZO_GuildBank = Control(0, 0, 400, 500)
                ZO_GameMenu_InGame = Control(0, 0, 400, 500)
                for _, mapping in ipairs({
                    { "inventory", "Layout_InventoryScene" }, { "houseBank", "Layout_HouseBankScene" },
                    { "guildBank", "Layout_GuildBankScene" }, { "store", "Layout_MerchantScene" },
                    { "store_keyboard", "Layout_MerchantScene" }, { "fence_keyboard", "Layout_FenceScene" },
                    { "gameMenuInGame", "Layout_SettingsScene" },
                }) do
                    scene = mapping[1]
                    addon.state.isCurrencySettingsOpen = scene == "gameMenuInGame"
                    layout.UpdateContext()
                    assert(not tracker.hidden)
                    layout.OnMoveStart("Tracker")
                    tracker.x, tracker.y = 700, 300
                    layout.OnMoveStop("Tracker")
                    assert(profile.Tracker[mapping[2]][character].offsetX == 700, mapping[1])
                    scene = nil
                    addon.state.isCurrencySettingsOpen = false
                    layout.UpdateContext()
                    assert(tracker.x == 50)
                end
                local merchantSaved = profile.Tracker.Layout_MerchantScene
                profile.Tracker.Layout_MerchantScene = nil
                ZO_PlayerInventory.hidden = true
                for _, name in ipairs({ "ZO_StoreWindow", "ZO_BuyBack", "ZO_RepairWindow" }) do
                    _G[name] = Control(0, 0, 400, 500)
                    scene = "store"; layout.UpdateContext()
                    assert(not layout.IsNormalContext() and tracker.x == 405,
                        name .. " must establish merchant context when inventory is hidden")
                    _G[name].width = 450
                    layout.UpdateContext()
                    assert(tracker.x == 455, "Merchant growth must correct newly obstructed positions")
                    scene = nil; layout.UpdateContext()
                    _G[name] = nil
                end
                ZO_PlayerInventory.hidden = false
                profile.Tracker.Layout_MerchantScene = merchantSaved
                for _, mapping in ipairs({
                    { "store", "ZO_StoreWindow" },
                    { "store", "ZO_BuyBack" },
                    { "store", "ZO_RepairWindow" },
                    { "store", "ZO_StoreWindowMenu" },
                    { "store", "ZO_StorePanelTabContainer" },
                    { "fence_keyboard", "ZO_Fence_Keyboard_WindowMenu" },
                }) do
                    local savedKey = mapping[1] == "store" and "Layout_MerchantScene" or "Layout_FenceScene"
                    local saved = profile.Tracker[savedKey]
                    profile.Tracker[savedKey] = nil
                    _G[mapping[2]] = Control(405, 0, 150, 500)
                    scene = mapping[1]; layout.UpdateContext()
                    assert(tracker.y >= 505,
                        mapping[2] .. " must block automatic placement alongside inventory")
                    scene = nil; layout.UpdateContext()
                    _G[mapping[2]] = nil
                    profile.Tracker[savedKey] = saved
                end
                local editor = Control(0, 0, 400, 500)
                addon.IsEditorWindowOpen = function() return true, editor end
                layout.UpdateContext()
                editor = Control(0, 0, 450, 550)
                layout.UpdateContext()
                assert(tracker.x == 455, "Editor geometry changes must correct overlap within its shared layout")
                layout.OnMoveStart("Tracker"); tracker.x, tracker.y = 700, 200
                layout.OnMoveStop("Tracker")
                assert(profile.Tracker.Layout_EditorScene[character].offsetY == 200)
                addon.IsEditorWindowOpen = function() return false end
                layout.UpdateContext()
                layout.OnMoveStart("Tracker"); tracker.x, tracker.y = 75, 85
                layout.OnMoveStop("Tracker")
                assert(profile.Tracker.Layout_NoScene.offsetX == 75)
                assert(profile.Tracker.Layout_EditorScene[character].offsetX == 700)
                character = "character-two"
                scene = "bank"; layout.UpdateContext()
                assert(tracker.x == 405, "Another character must not inherit saved scene coordinates")
                layout.OnMoveStart("Tracker"); tracker.x, tracker.y = 800, 250
                layout.OnMoveStop("Tracker")
                assert(profile.Tracker.Layout_BankScene["character-one"].offsetX == 650)
                assert(profile.Tracker.Layout_BankScene["character-two"].offsetX == 800)
            end,
        },
        {
            name = "Panel layout bank and vault deposit withdrawal share visibility and saved positions",
            run = function()
                for _, mapping in ipairs({
                    { "bank", "ZO_PlayerBank", "ZO_PlayerBankMenu", "Layout_BankScene" },
                    { "houseBank", "ZO_HouseBank", "ZO_HouseBankMenu", "Layout_HouseBankScene" },
                    { "guildBank", "ZO_GuildBank", "ZO_GuildBankMenu", "Layout_GuildBankScene" },
                    { "furnitureVault", "ZO_FurnitureVault", "ZO_FurnitureVaultMenu", "Layout_FurnitureVaultScene" },
                }) do
                    local _, layout, state = Fixture(mapping[1])
                    local withdrawal = Control(0, 0, 400, 500)
                    withdrawal.hidden = true
                    _G[mapping[2]] = withdrawal
                    _G[mapping[3]] = Control(0, 0, 400, 30)
                    ZO_PlayerInventory = Control(0, 0, 400, 500)
                    layout.CompleteInitialization()
                    assert(not state.tracker.hidden and state.tracker.x == 405, mapping[1] .. " deposit")
                    layout.OnMoveStart("Tracker")
                    state.tracker.x, state.tracker.y = 650, 200
                    layout.OnMoveStop("Tracker")
                    assert(state.profile.Tracker[mapping[4]].character.offsetX == 650)
                    withdrawal.hidden, ZO_PlayerInventory.hidden = false, true
                    layout.UpdateContext()
                    assert(not state.tracker.hidden and state.tracker.x == 650, mapping[1] .. " withdrawal")
                    withdrawal.hidden, ZO_PlayerInventory.hidden = true, false
                    layout.UpdateContext()
                    assert(not state.tracker.hidden and state.tracker.x == 650)
                    assert(state.saves == 1, "Tab changes must not persist automatic coordinates")
                    state.scene = nil; layout.UpdateContext()
                    assert(state.tracker.x == 50 and state.tracker.hidden)
                    state.scene = mapping[1]; layout.UpdateContext()
                    assert(state.tracker.x == 650, "Re-entry must restore the shared saved tab position")
                end
            end,
        },
        {
            name = "Panel layout hides the HUD in other settings and restores it after closing the menu",
            run = function()
                local addon, layout, state = Fixture("gameMenuInGame")
                ZO_CompassFrame.hidden = false
                ZO_OptionsWindow = Control(0, 0, 400, 500)
                LAMAddonSettingsWindow = Control(0, 0, 400, 500)
                ZO_MainMenuCategoryBar = Control(0, 0, 1000, 100)
                layout.CompleteInitialization()
                assert(state.tracker.hidden and state.tracker.x == 50)

                state.profile.Currency.Layout_SettingsScene = { character = { offsetX = 700, offsetY = 615 } }
                addon.state.isCurrencySettingsOpen = true
                layout.UpdateContext()
                assert(not state.tracker.hidden and state.tracker.x == 413 and state.tracker.y == 0,
                    "Settings must leave a gap beside the page without reserving the inventory header")
                assert(state.currency.hidden, "Empty currency panel stays hidden")

                state.currencyVisible = true
                ZO_KeybindStripControl = Control(0, 645, 1000, 55)
                ZO_KeybindStripMungeBackground = Control(0, 645, 1000, 55)
                ZO_KeybindStripMungeBackgroundTexture = Control(0, 575, 1000, 128)
                layout.UpdateContext()
                assert(not state.currency.hidden and state.currency.x == 700 and state.currency.y == 615,
                    "Settings must not reserve a scene footer")

                addon.state.isCurrencySettingsOpen = false
                layout.UpdateContext()
                assert(state.tracker.hidden and state.tracker.x == 50 and state.saves == 0)
                state.scene = nil
                layout.UpdateContext()
                assert(not state.tracker.hidden and state.tracker.x == 50)
            end,
        },
        {
            name = "Panel layout inventory avoids equipment, stats, and the top header as well as the backpack",
            run = function()
                local _, layout, state = Fixture("inventory")
                state.currencyVisible = true
                state.profile.Currency.Layout_NoScene = { offsetX = 880, offsetY = 100 }
                ZO_PlayerInventory = Control(750, 0, 250, 600)
                ZO_Character = Control(0, 100, 160, 400)
                ZO_CharacterWindowStats = Control(160, 170, 240, 330)
                ZO_PlayerProgress = Control(0, 0, 250, 60)
                ZO_MainMenuCategoryBar = Control(300, 0, 445, 60)
                layout.CompleteInitialization()
                assert(state.tracker.x == 645 and state.tracker.y == 65, "Header must not obscure the displaced tracker")
                assert(state.currency.x == 625 and state.currency.y == 170, "Backpack overlap must join the stack")
                ZO_CharacterWindowStats.width = 585
                layout.UpdateContext()
                assert(state.tracker.x == 645 and state.tracker.y == 65, "A panel still clear of stats stays put")
                assert(state.currency.x == 625 and state.currency.y == 505, "Growing stats must displace an overlapping panel")
                assert(state.saves == 0)

                state.scene = nil
                layout.UpdateContext()
                assert(state.tracker.x == 50 and state.tracker.y == 50)
                assert(state.currency.x == 880 and state.currency.y == 100)
            end,
        },
        {
            name = "Panel layout leaves a gap to the shared right backdrop throughout inventory interactions",
            run = function()
                for _, mapping in ipairs({
                    { "inventory", "Layout_InventoryScene" },
                    { "bank", "Layout_BankScene", "ZO_PlayerBank" },
                    { "houseBank", "Layout_HouseBankScene", "ZO_HouseBank" },
                    { "guildBank", "Layout_GuildBankScene", "ZO_GuildBank" },
                    { "furnitureVault", "Layout_FurnitureVaultScene", "ZO_FurnitureVault" },
                    { "store", "Layout_MerchantScene" },
                    { "store_keyboard", "Layout_MerchantScene" },
                    { "fence_keyboard", "Layout_FenceScene" },
                }) do
                    local scene, layoutKey, withdrawalWindow = unpack(mapping)
                    for _, controlName in ipairs(withdrawalWindow and { "ZO_PlayerInventory", withdrawalWindow }
                        or { "ZO_PlayerInventory" }) do
                        local _, layout, state = Fixture(scene)
                        local label = scene .. ": " .. controlName
                        state.profile.Tracker[layoutKey] = { character = { offsetX = 640, offsetY = 100 } }
                        _G[controlName] = Control(750, 100, 250, 500)
                        ZO_SharedRightPanelBackground = Control(750, 100, 250, 500)
                        ZO_SharedRightPanelBackground.hidden = true
                        ZO_SharedRightPanelBackgroundLeft = Control(685, 25, 1024, 1024)
                        layout.CompleteInitialization()
                        assert(state.tracker.x == 640, label .. " moved for a hidden backdrop")

                        ZO_SharedRightPanelBackground.hidden = false
                        layout.UpdateContext()
                        assert(state.tracker.x + state.tracker.width == ZO_SharedRightPanelBackgroundLeft.x - 5, label)
                        assert(state.tracker.y == 100, label .. " changed vertical alignment")
                        assert(state.profile.Tracker[layoutKey].character.offsetX == 640 and state.saves == 0, label)
                    end
                end
            end,
        },
        {
            name = "Panel layout lifts resource bars clear of the visible keybind footer",
            run = function()
                local addon, layout, state = Fixture("inventory")
                ZO_PlayerInventory = Control(750, 100, 250, 500)
                ZO_KeybindStripControl = Control(0, 645, 1000, 55)
                ZO_KeybindStripControl.hidden = true
                ZO_KeybindStripMungeBackground = Control(0, 645, 1000, 55)
                ZO_KeybindStripMungeBackground.hidden = true
                ZO_KeybindStripMungeBackgroundTexture = Control(0, 575, 1000, 128)
                local resources, bars = {}, {}
                for index, key in ipairs({ "capacity:bag", "capacity:bank", "capacity:transmute" }) do
                    resources[index] = { key = key }
                    state.profile[key] = { showBar = true, Layout_NoScene = { offsetX = (index - 1) * 200, offsetY = 665 } }
                    bars[index] = Control(0, 0, 180, 25)
                    layout.RegisterPanel(key, bars[index])
                end
                addon.GetProgressBarResources = function() return resources end
                addon.GetProgressBarSettings = function(key) return state.profile[key] end
                addon.GetProgressBarResourceValues = function() return { amount = 5, cap = 10 } end
                layout.CompleteInitialization()
                for _, bar in ipairs(bars) do assert(bar.y == 665, "Hidden strip should not move the bar") end

                ZO_KeybindStripControl.hidden = false
                layout.UpdateContext()
                for index, bar in ipairs(bars) do
                    assert(bar.x == (index - 1) * 200, "Footer correction should preserve the bar's column")
                    assert(bar.y + bar.height == ZO_KeybindStripControl.y - 5)
                end

                ZO_KeybindStripMungeBackground.hidden = false
                layout.UpdateContext()
                for index, bar in ipairs(bars) do
                    assert(bar.x == (index - 1) * 200, "Backdrop correction should preserve the bar's column")
                    assert(bar.y + bar.height == ZO_KeybindStripMungeBackgroundTexture.y - 5,
                        "A bar above the labels but inside the visible background still needs to move")
                end

                state.scene = nil
                layout.UpdateContext()
                for _, bar in ipairs(bars) do assert(bar.y == 665, "Closing inventory should restore HUD positions") end
                assert(state.saves == 0)
            end,
        },
        {
            name = "Panel layout settings geometry corrects saved positions without writes or drag interruption",
            run = function()
                local addon, layout, state = Fixture("gameMenuInGame")
                addon.state.isCurrencySettingsOpen = true
                local tracker = state.tracker
                state.profile.Tracker.Layout_SettingsScene = { character = { offsetX = 450, offsetY = 50 } }
                ZO_GameMenu_InGame = Control(0, 0, 400, 500)
                layout.CompleteInitialization()
                assert(tracker.x == 450 and not tracker.hidden)
                local writes = tracker.writes
                for _ = 1, 20 do layout.UpdateContext() end
                assert(tracker.writes == writes)
                ZO_AddOns = Control(0, 0, 600, 500)
                layout.UpdateContext()
                assert(tracker.x == 605, "The wider ZOS addon manager must trigger overlap correction")
                assert(state.profile.Tracker.Layout_SettingsScene.character.offsetX == 450 and state.saves == 0)
                ZO_AddOns.hidden = true
                layout.UpdateContext()
                assert(tracker.x == 605, "Narrowing must leave an unobstructed correction alone")
                LAMAddonSettingsWindow = Control(0, 0, 600, 500)
                writes = tracker.writes
                layout.OnMoveStart("Tracker")
                tracker.x = 700
                LAMAddonSettingsWindow.hidden = false
                LAMAddonSettingsWindow.width = 800
                for _ = 1, 5 do layout.UpdateContext() end
                assert(tracker.x == 700 and tracker.writes == writes, "Geometry updates must not interrupt dragging")
                layout.OnMoveStop("Tracker")
                layout.UpdateContext()
                assert(tracker.x == 813 and state.saves == 1, "Deferred correction must leave room beside settings")
                assert(state.profile.Tracker.Layout_SettingsScene.character.offsetX == 700)
                writes = tracker.writes
                for _ = 1, 20 do layout.UpdateContext() end
                assert(tracker.writes == writes, "Corrected geometry must settle")
                state.scene = nil; layout.UpdateContext()
                assert(tracker.x == 50 and state.profile.Tracker.Layout_NoScene.offsetX == 50)
                state.scene = "gameMenuInGame"; LAMAddonSettingsWindow.hidden = true
                layout.UpdateContext()
                assert(tracker.x == 700, "A new visit starts from saved rather than temporary coordinates")
                LAMAddonSettingsWindow.hidden = false
                layout.ResetPanelPosition("Tracker")
                assert(tracker.x == 813, "Position reset must also leave room beside settings")
            end,
        },
        {
            name = "Panel layout panel growth preserves IC overlap and corrects screen edges only during scenes",
            run = function()
                local _, layout, state = Fixture("bank")
                ZO_PlayerBank = Control(0, 0, 400, 500)
                state.currencyVisible = true
                layout.CompleteInitialization()
                assert(state.tracker.x == 405 and state.currency.x == 700)
                state.tracker.width = 350
                layout.UpdateContext()
                assert(state.currency.x == 700 and state.currency.y == 100,
                    "Growing tracker must not disturb another panel solely because they overlap")
                state.currency.width = 650
                layout.UpdateContext()
                assert(state.currency.x >= 0 and state.currency.x + state.currency.width <= 1000,
                    "Panel growth past the screen edge must be corrected")
                assert(state.saves == 0)
                state.scene = nil; layout.UpdateContext()
                local writes = state.currency.writes
                state.currency.width = 900
                layout.UpdateContext()
                assert(state.currency.x == 700 and state.currency.writes == writes,
                    "Normal-context resizing must not invoke scene correction")
            end,
        },
        {
            name = "Panel layout saved overlapping bars survive reentry and IC size changes",
            run = function()
                local addon, layout, state = Fixture("inventory")
                ZO_PlayerInventory = Control(400, 0, 600, 700)
                state.currencyVisible = true
                local bar = Control(0, 0, 120, 30)
                state.profile["capacity:bag"] = { Layout_NoScene = { offsetX = 50, offsetY = 300 } }
                addon.GetProgressBarResources = function() return { { key = "capacity:bag" } } end
                addon.GetProgressBarSettings = function() return { showBar = true } end
                addon.GetProgressBarResourceValues = function() return 1 end
                layout.RegisterPanel("capacity:bag", bar)
                for index, key in ipairs({ "Tracker", "Currency", "capacity:bag" }) do
                    state.profile[key].Layout_InventoryScene = {
                        character = { offsetX = 280, offsetY = 80 + index * 20 },
                    }
                end
                local function AssertStack()
                    assert(state.tracker.x == 280 and state.tracker.y == 100)
                    assert(state.currency.x == 280 and state.currency.y == 120)
                    assert(bar.x == 280 and bar.y == 140)
                end
                layout.CompleteInitialization()
                AssertStack()
                state.scene = nil; layout.UpdateContext()
                state.scene = "inventory"; layout.UpdateContext()
                AssertStack()
                state.currency.height = 150
                local writes = state.currency.writes + state.tracker.writes + bar.writes
                for _ = 1, 10 do layout.UpdateContext() end
                AssertStack()
                assert(writes == state.currency.writes + state.tracker.writes + bar.writes)
                state.currency.width = 121
                layout.UpdateContext()
                assert(state.currency.x + state.currency.width <= 400,
                    "Growth into actual ZOS UI must still be corrected")
                assert(state.tracker.x == 280 and state.tracker.y == 100 and bar.x == 280 and bar.y == 140,
                    "Correction must not dismantle the remaining stack")
                assert(state.saves == 0
                    and state.profile.Currency.Layout_InventoryScene.character.offsetX == 280)
            end,
        },
        {
            name = "Panel layout ZOS edge contact and small gaps do not trigger padding correction",
            run = function()
                for _, x in ipairs({ 300, 297 }) do
                    local addon, layout, state = Fixture("gameMenuInGame")
                    addon.state.isCurrencySettingsOpen = true
                    ZO_GameMenu_InGame = Control(400, 0, 600, 700)
                    state.profile.Tracker.Layout_SettingsScene = {
                        character = { offsetX = x, offsetY = 100 },
                    }
                    layout.CompleteInitialization()
                    assert(state.tracker.x == x and state.tracker.y == 100,
                        "A saved position touching or within five pixels of ZOS must remain unchanged")
                    local writes = state.tracker.writes
                    ZO_GameMenu_InGame.height = 650
                    layout.UpdateContext()
                    assert(state.tracker.writes == writes)
                    ZO_AddOns = Control(x + 99, 0, 1000 - x - 99, 700)
                    layout.UpdateContext()
                    assert(state.tracker.x + state.tracker.width <= ZO_AddOns.x,
                        "Even one pixel of actual new ZOS overlap must trigger correction")
                    assert(state.profile.Tracker.Layout_SettingsScene.character.offsetX == x and state.saves == 0)
                end
            end,
        },
    }
end
