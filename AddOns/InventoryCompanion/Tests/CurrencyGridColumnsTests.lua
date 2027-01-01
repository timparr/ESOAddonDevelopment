local function Load()
    InventoryCompanion = { SettingsVersion = 17, PanelLayout = { UpdateVisibility = function() end },
    }
    LibTimsUtilities.Text.FormatBigNumber = tostring
    LibTimsUtilities.IconPicker = { SetSummaryTexture = function(control, texture)
        control:SetTexture(texture)
        control:SetTextureCoords(0.1, 0.9, 0.1, 0.9)
    end }
    AddChanges(InventoryCompanion)
    assert(loadstring(CurrencyGridSource))()
    local addon = InventoryCompanion
    local settings = { currencyGridColumns = 3, showEmptyCurrencies = true,
        currencyPreferences = {}, capacityPreferences = {}, summaryOrder = {} }
    addon.GetPanelSettings = function() return settings end
    addon.GetRuntimeRules = function() return {} end
    local entries = {}
    local getResourceEntries = addon.GetCurrencyPanelResourceEntries
    addon.GetCurrencyPanelResourceEntries = function()
        for index, entry in ipairs(entries) do entry.order, entry.discoveryIndex = index, index end
        return entries
    end
    addon.TrackingSnapshot = { UpdateConsumers = function() end }
    return addon, settings, entries, getResourceEntries
end

local function Control(name)
    local control = { name = name, x = 70, y = 90, handlers = {} }
    function control:SetDimensions(w, h) self.width, self.height = w, h end
    function control:SetWidth(w) self.width = w end
    function control:SetHeight(h) self.height = h end
    function control:SetText(text) self.text = text end
    function control:GetTextWidth() return #self.text * 7 end
    function control:SetHandler(key, handler) self.handlers[key] = handler end
    function control:SetAnchor(_, _, _, x, y) self.x, self.y = x, y end
    function control:ClearAnchors() end
    function control:SetHidden(value) self.hidden = value end
    function control:IsHidden() return self.hidden == true end
    function control:SetEnabled(value) self.enabled = value end
    function control:SetAlpha(value) self.alpha = value end
    function control:GetTop() return self.y end
    function control:GetHeight() return self.height or 0 end
    function control:GetParent() return self.parent end
    function control:SetTexture(texture) self.texture = texture end
    function control:SetTextureCoords(...) self.textureCoords = { ... } end
    function control:SetMouseEnabled() end
    function control:SetDrawLayer() end
    function control:SetDrawLevel() end
    function control:SetDrawTier() end
    function control:SetFont() end
    function control:SetColor(...) self.color = { ... } end
    function control:SetVerticalAlignment() end
    function control:SetHorizontalAlignment() end
    function control:SetWrapMode() end
    return control
end

local function ComboBox(control)
    if not control.combo then
        local combo = { items = {} }
        function combo:SetSortsItems() end
        function combo:ClearItems() self.items = {} end
        function combo:CreateItemEntry(name, callback) return { name = name, callback = callback } end
        function combo:AddItem(entry) self.items[#self.items + 1] = entry end
        function combo:SetSelectedItem(name) self.selected = name end
        control.combo = combo
    end
    return control.combo
end

local function ResourcePreferenceDiagnosticTest()
    return {
        name = "In-game currency resource diagnostic uses the Summary order and restores settings",
        run = function()
            local names = { "CURRENCY_LOCATION_CHARACTER", "CURRENCY_LOCATION_BANK", "CURRENCY_LOCATION_ACCOUNT",
                "BAG_BACKPACK", "BAG_BANK", "BAG_SUBSCRIBER_BANK",
                "GetNumBagUsedSlots", "GetBagSize", "GetBagUseableSize" }
            local previous = {}
            for _, name in ipairs(names) do previous[name] = _G[name] end
            local ok, err = pcall(function()
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = 1, 2, 3
                BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK = 1, 2, 3
                GetNumBagUsedSlots = function() return 0 end
                GetBagSize = function() return 100 end
                GetBagUseableSize = function() return 0 end
                local addon, settings, _, getResourceEntries = Load()
                addon.GetCurrencyPanelResourceEntries = getResourceEntries
                addon.GetCurrencyList = function() return { 10 } end
                addon.GetInfo = function() return { isAccountWide = false, canBeStoredInBank = true } end
                addon.GetInfoAtLocation = function()
                    return { name = "Gold", locationName = "location", amount = 0, keyboardTexture = "" }
                end
                local currencies, capacities, order =
                    settings.currencyPreferences, settings.capacityPreferences, settings.summaryOrder
                local marker = assert(CurrencyInGameTestSource:find(
                    'name = "Currency panel resource preferences"', 1, true))
                local first = assert(CurrencyInGameTestSource:find("run = function()", marker, true))
                    + #"run = function()"
                local last = assert(CurrencyInGameTestSource:find("                end,\n            },", first, true))
                local run = assert(loadstring("local this = InventoryCompanion\n"
                    .. "return function(Check, CheckEqual)\n"
                    .. CurrencyInGameTestSource:sub(first, last - 1) .. "\nend"))()
                run(assert, function(actual, expected, message) assert(actual == expected, message) end)
                assert(settings.currencyPreferences == currencies and settings.capacityPreferences == capacities,
                    "The diagnostic must restore the original preference tables")
                assert(settings.summaryOrder == order, "The diagnostic must restore its caller's Summary order")
            end)
            for _, name in ipairs(names) do _G[name] = previous[name] end
            assert(ok, err)
        end,
    }
end

function GetCurrencyGridColumnsTests()
    return {
        ResourcePreferenceDiagnosticTest(),
        {
            name = "Summary resource order preserves hidden and group slots while discovering currencies",
            run = function()
                local addon, settings = Load()
                addon.SettingsVersion = 17
                addon.GetRuntimeRules = function()
                    return { example = { display = { isHidden = false }, displayName = "Example" } }
                end
                settings.summaryOrder = { "currency:10", "group:example", "currency:20", "capacity:bag", "capacity:bank" }
                settings.currencyPreferences[20] = { showCompact = false, notifyChat = true, notifyHud = false }
                local oldCharacter, oldBank, oldAccount = CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT
                local oldBackpack, oldBankBag, oldSubscriber = BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK
                local oldUsed, oldSize, oldUsable = GetNumBagUsedSlots, GetBagSize, GetBagUseableSize
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = 1, 2, 3
                BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK = 1, 2, 3
                GetNumBagUsedSlots = function() return 0 end
                GetBagSize = function() return 100 end
                GetBagUseableSize = function() return 0 end
                local ok, err = pcall(function()
                    addon.GetCurrencyList = function() return { 10, 20, 30 } end
                    addon.GetInfo = function() return { isAccountWide = true } end
                    addon.GetInfoAtLocation = function(id)
                        return { name = tostring(id), locationName = "location", amount = 0, keyboardTexture = "" }
                    end
                    addon.RefreshCurrencyPanel = function() end
                    addon.UpdateEventRegistry = function() end
                    local rows = {}
                    for _, row in ipairs(addon.GetCurrencyEditorRows()) do rows[row.key] = row end
                    assert(settings.summaryOrder[6] == "currency:30")
                    addon.SaveCurrencyEditorOrder({ rows["currency:20"], rows["currency:10"] })
                    assert(table.concat(settings.summaryOrder, ",") ==
                        "currency:20,group:example,currency:10,capacity:bag,capacity:bank,currency:30")
                    assert(settings.currencyPreferences[20].notifyChat and settings.currencyPreferences[20].order == nil)
                    local before = table.concat(settings.summaryOrder, ",")
                    assert(not pcall(addon.SaveCurrencyEditorOrder, { rows["currency:10"], { key = "group:missing" } }))
                    assert(table.concat(settings.summaryOrder, ",") == before)
                end)
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = oldCharacter, oldBank, oldAccount
                BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK = oldBackpack, oldBankBag, oldSubscriber
                GetNumBagUsedSlots, GetBagSize, GetBagUseableSize = oldUsed, oldSize, oldUsable
                assert(ok, err)
            end,
        },
        {
            name = "Currency editor keeps visit groups stable while Show and Notify change",
            run = function()
                local names = {
                    "GetControl", "CreateControlFromVirtual", "WINDOW_MANAGER", "SCENE_MANAGER", "ZO_Scene",
                    "ZO_FadeSceneFragment", "ZO_PreHookHandler", "ZO_ComboBox_ObjectFromContainer",
                    "EVENT_MANAGER", "GuiRoot", "InventoryCompanion_CurrenciesWindow",
                    "InventoryCompanion_CurrencyRowOptions", "CURRENCY_LOCATION_ACCOUNT", "MOUSE_BUTTON_INDEX_LEFT",
                    "TOPLEFT", "TOPRIGHT", "BOTTOMRIGHT", "RIGHT", "DT_HIGH", "CT_LABEL", "EVENT_GLOBAL_MOUSE_DOWN",
                    "IsShiftKeyDown", "SetGameCameraUIMode",
                }
                local previous = {}
                for _, name in ipairs(names) do previous[name] = _G[name] end
                local ok, err = pcall(function()
                    local addon = Load()
                    addon.Name = "CurrencyEditorTest"
                    assert(loadstring(CurrencyEditorDatabaseSource))()
                    local profile, displayed, controls = { PanelSettings = { Currency = { summaryOrder = {} } } }, {}, {}
                    local model = {
                        { key = "currency:1", kind = "currency", currencyType = 1, name = "Gold",
                            show = "both", hasCharacter = true, hasBank = true, entries = { { location = 1 } } },
                        { key = "capacity:bag", kind = "capacity", resourceKey = "bag", name = "Bag",
                            show = "yes", entries = { {} } },
                        { key = "currency:2", kind = "currency", currencyType = 2, name = "Account",
                            show = "none", entries = { { location = 3 } } },
                    }
                    local destinations = { [1] = { false, false }, [2] = { false, false }, bag = { false, false } }
                    addon.GetSettingsProfile = function() return profile end
                    addon.GetCurrencyEditorRows = function() return model end
                    addon.GetRuntimeRules = function() return {} end
                    addon.SetCurrencyEditorShow = function(row, value) row.show = value end
                    addon.GetCurrencyNotificationDestinations = function(id) return unpack(destinations[id]) end
                    addon.GetCapacityNotificationDestinations = function(id) return unpack(destinations[id]) end
                    addon.SetCurrencyNotificationDestinations = function(id, chat, hud) destinations[id] = { chat, hud } end
                    addon.SetCapacityNotificationDestinations = function(id, chat, hud) destinations[id] = { chat, hud } end
                    addon.UpdateEventRegistry = function() end
                    addon.SaveCurrencyEditorOrder = function() end
                    addon.RefreshEditorChrome = function() end
                    addon.ConfigureFlatEditorButton = function() end
                    addon.UpdateEditorLayout = function() end
                    addon.EndEditorVisit = function() end
                    local function Child(parent, name)
                        parent.children = parent.children or {}
                        if not parent.children[name] then parent.children[name] = Control(name) end
                        return parent.children[name]
                    end
                    GetControl = Child
                    InventoryCompanion_CurrenciesWindow = Control("window")
                    InventoryCompanion_CurrencyRowOptions = Control("popup")
                    GuiRoot = Control("root")
                    GuiRoot.height = 1000
                    Child(InventoryCompanion_CurrenciesWindow, "List").scroll = {}
                    WINDOW_MANAGER = { CreateControl = function() return Control("heading") end }
                    CreateControlFromVirtual = function(_, _, _, index)
                        local row = Control("row" .. index)
                        displayed[index] = row
                        return row
                    end
                    ZO_ComboBox_ObjectFromContainer = ComboBox
                    EVENT_MANAGER = { RegisterForEvent = function() end, UnregisterForEvent = function() end }
                    ZO_PreHookHandler = function() end
                    ZO_Scene = { New = function() return { AddFragment = function() end } end }
                    ZO_FadeSceneFragment = { New = function() return {} end }
                    SCENE_MANAGER = {}
                    SetGameCameraUIMode = function() end
                    local shiftHeld = false
                    IsShiftKeyDown = function() return shiftHeld end
                    CURRENCY_LOCATION_ACCOUNT, MOUSE_BUTTON_INDEX_LEFT = 3, 1
                    TOPLEFT, TOPRIGHT, BOTTOMRIGHT, RIGHT, DT_HIGH, CT_LABEL, EVENT_GLOBAL_MOUSE_DOWN = 1, 2, 3, 4, 5, 6, 7
                    assert(loadstring(CurrencyEditorSource))()
                    addon.RefreshCurrenciesEditor()
                    assert(displayed[1].currencyKey == "currency:1" and displayed[3].currencyKey == "currency:2")
                    displayed[1].handlers.OnMouseUp(nil, MOUSE_BUTTON_INDEX_LEFT)
                    shiftHeld = true
                    displayed[2].handlers.OnMouseUp(nil, MOUSE_BUTTON_INDEX_LEFT)
                    assert(Child(displayed[1], "BG").alpha == 0.8 and Child(displayed[2], "BG").alpha == 0.8)
                    displayed[1].handlers.OnMouseUp(nil, MOUSE_BUTTON_INDEX_LEFT)
                    assert(Child(displayed[1], "BG").alpha == 0 and Child(displayed[2], "BG").alpha == 0.8)
                    shiftHeld = false
                    local popup = InventoryCompanion_CurrencyRowOptions
                    assert(Child(Child(displayed[1], "Show"), "Detail").text == "Both")
                    local function Choose(rowIndex, kind, index, label)
                        Child(displayed[rowIndex], kind).handlers.OnClicked()
                        local option = Child(popup, "Option" .. index)
                        assert(not option.hidden and option.text == label)
                        option.handlers.OnClicked()
                        assert(popup.hidden)
                    end
                    for index, choice in ipairs({
                        { "Character", "character" }, { "Bank", "bank" }, { "Both", "both" }, { "None", "none" },
                    }) do
                        Choose(1, "Show", index, choice[1])
                        assert(model[1].show == choice[2])
                    end
                    assert(model[1].show == "none" and displayed[1].currencyKey == "currency:1")
                    model[1].hasBank = false
                    Child(displayed[1], "Show").handlers.OnClicked()
                    assert(Child(popup, "Option1").text == "Character" and Child(popup, "Option2").text == "None")
                    assert(Child(popup, "Option3").hidden and Child(popup, "Option4").hidden)
                    Child(popup, "Option1").handlers.OnClicked()
                    assert(model[1].show == "character" and popup.hidden)
                    model[1].hasCharacter, model[1].hasBank = false, true
                    Child(displayed[1], "Show").handlers.OnClicked()
                    assert(Child(popup, "Option1").text == "Bank" and Child(popup, "Option2").text == "None")
                    assert(Child(popup, "Option3").hidden and Child(popup, "Option4").hidden)
                    Child(popup, "Option1").handlers.OnClicked()
                    assert(model[1].show == "bank" and popup.hidden)
                    model[1].hasCharacter = true
                    model[1].hasBank = true
                    Choose(1, "Show", 4, "None")
                    assert(not Child(displayed[1], "MoveGroup").hidden)
                    Child(displayed[1], "MoveGroup").handlers.OnClicked()
                    assert(displayed[3].currencyKey == "currency:1")
                    Child(displayed[2], "Show").handlers.OnClicked()
                    assert(model[3].show == "account" and displayed[2].currencyKey == "currency:2")
                    Child(displayed[2], "MoveGroup").handlers.OnClicked()
                    assert(displayed[2].currencyKey == "currency:2")
                    for index, choice in ipairs({
                        { "HUD", false, true }, { "Chat", true, false },
                        { "Both", true, true }, { "None", false, false },
                    }) do
                        Choose(2, "Notify", index, choice[1])
                        assert(destinations[2][1] == choice[2] and destinations[2][2] == choice[3])
                    end
                    assert(displayed[2].currencyKey == "currency:2")
                    Child(displayed[2], "Notify").handlers.OnClicked()
                    local staleChoice = Child(popup, "Option1").handlers.OnClicked
                    profile = { PanelSettings = { Currency = { summaryOrder = {} } } }
                    addon.RefreshCurrenciesEditor()
                    assert(popup.hidden)
                    assert(not pcall(staleChoice))
                end)
                for _, name in ipairs(names) do _G[name] = previous[name] end
                assert(ok, err)
            end,
        },
        {
            name = "Summary editor adds, removes, restores and forgets group rows",
            run = function()
                local names = {
                    "GetControl", "CreateControlFromVirtual", "WINDOW_MANAGER", "SCENE_MANAGER", "ZO_Scene",
                    "ZO_FadeSceneFragment", "ZO_PreHookHandler", "ZO_ComboBox_ObjectFromContainer",
                    "EVENT_MANAGER", "GuiRoot", "InventoryCompanion_CurrenciesWindow", "InventoryCompanion_CurrencyRowOptions",
                    "CURRENCY_LOCATION_ACCOUNT", "MOUSE_BUTTON_INDEX_LEFT", "TOPLEFT", "TOPRIGHT", "BOTTOMRIGHT",
                    "RIGHT", "DT_HIGH", "CT_LABEL", "EVENT_GLOBAL_MOUSE_DOWN", "IsShiftKeyDown", "SetGameCameraUIMode",
                }
                local previous = {}
                for _, name in ipairs(names) do previous[name] = _G[name] end
                local ok, err = pcall(function()
                    local addon = Load()
                    addon.Name, addon.SettingsVersion = "SummaryEditorTest", 17
                    assert(loadstring(CurrencyEditorDatabaseSource))()
                    local profile = { PanelSettings = { Currency = { summaryOrder = { "currency:1" } } }, trackedRules = {} }
                    local rules = {
                        alpha = { displayName = "Alpha", display = {} },
                        beta = { displayName = "Beta", display = {} },
                    }
                    local displayed = {}
                    addon.GetSettingsProfile = function() return profile end
                    addon.GetRuntimeRules = function() return rules end
                    addon.GetCurrencyEditorRows = function()
                        local result = { { key = "currency:1", kind = "currency", currencyType = 1,
                            name = "Gold", show = "account", entries = { { location = 3 } } } }
                        for _, reference in ipairs(profile.PanelSettings.Currency.summaryOrder) do
                            local key = reference:match("^group:(.+)$")
                            if key then
                                result[#result + 1] = { key = reference, kind = "group", groupKey = key,
                                    name = rules[key].displayName,
                                    show = rules[key].summary and rules[key].summary.show or "none", entries = { {} } }
                            end
                        end
                        return result
                    end
                    addon.SetCurrencyEditorShow = function(row, value)
                        local key, order = row.groupKey, profile.PanelSettings.Currency.summaryOrder
                        local wasShown = rules[key].summary ~= nil
                        rules[key].summary = value ~= "none" and { show = value } or nil
                        profile.trackedRules[key] = rules[key].summary and { summary = rules[key].summary } or nil
                        if value ~= "none" and not wasShown then
                            for index = #order, 1, -1 do
                                if order[index] == row.key then table.remove(order, index) end
                            end
                            order[#order + 1] = row.key
                        end
                    end
                    addon.GetCurrencyNotificationDestinations = function() return false, false end
                    addon.UpdateEventRegistry, addon.SaveCurrencyEditorOrder = function() end, function() end
                    addon.RefreshEditorChrome, addon.ConfigureFlatEditorButton = function() end, function() end
                    addon.UpdateEditorLayout, addon.EndEditorVisit = function() end, function() end
                    local function Child(parent, name)
                        parent.children = parent.children or {}
                        if not parent.children[name] then parent.children[name] = Control(name) end
                        return parent.children[name]
                    end
                    GetControl = Child
                    InventoryCompanion_CurrenciesWindow = Control("window")
                    InventoryCompanion_CurrencyRowOptions = Control("popup")
                    GuiRoot = Control("root")
                    GuiRoot.height = 1000
                    Child(InventoryCompanion_CurrenciesWindow, "List").scroll = {}
                    WINDOW_MANAGER = { CreateControl = function() return Control("heading") end }
                    CreateControlFromVirtual = function(_, _, _, index)
                        local row = Control("row" .. index); displayed[index] = row; return row
                    end
                    ZO_ComboBox_ObjectFromContainer = ComboBox
                    EVENT_MANAGER = { RegisterForEvent = function() end, UnregisterForEvent = function() end }
                    ZO_PreHookHandler = function() end
                    ZO_Scene = { New = function() return { AddFragment = function() end } end }
                    ZO_FadeSceneFragment = { New = function() return {} end }
                    SCENE_MANAGER, IsShiftKeyDown, SetGameCameraUIMode = {}, function() return false end, function() end
                    CURRENCY_LOCATION_ACCOUNT, MOUSE_BUTTON_INDEX_LEFT = 3, 1
                    TOPLEFT, TOPRIGHT, BOTTOMRIGHT, RIGHT, DT_HIGH, CT_LABEL, EVENT_GLOBAL_MOUSE_DOWN = 1, 2, 3, 4, 5, 6, 7
                    assert(loadstring(CurrencyEditorSource))()
                    addon.RefreshCurrenciesEditor()
                    local bar = Child(InventoryCompanion_CurrenciesWindow, "AddGroup")
                    local combo = Child(bar, "Choice").combo
                    assert(#combo.items == 2 and combo.items[1].name == "Alpha")
                    local first = combo.items[1]
                    first.callback(nil, first.name, first, true)
                    Child(bar, "Show").handlers.OnClicked()
                    local popup = InventoryCompanion_CurrencyRowOptions
                    assert(Child(popup, "Option1").text == "Bag" and Child(popup, "Option3").text == "Both")
                    assert(Child(popup, "Option4").hidden)
                    Child(popup, "Option1").handlers.OnClicked()
                    assert(rules.alpha.summary.show == "bag" and displayed[2].currencyKey == "group:alpha")
                    assert(Child(displayed[2], "Notify").hidden)
                    local second = combo.items[1]
                    second.callback(nil, second.name, second, true)
                    Child(bar, "Show").handlers.OnClicked()
                    Child(popup, "Option1").handlers.OnClicked()
                    Child(displayed[2], "Show").handlers.OnClicked()
                    Child(popup, "Option2").handlers.OnClicked()
                    assert(rules.alpha.summary.show == "bank" and displayed[2].currencyKey == "group:alpha"
                        and displayed[3].currencyKey == "group:beta",
                        "Changing a shown group's location must preserve its position")
                    Child(displayed[2], "Show").handlers.OnClicked()
                    Child(popup, "Option4").handlers.OnClicked()
                    assert(rules.alpha.summary == nil and displayed[3].currencyKey == "group:alpha")
                    first = combo.items[1]
                    first.callback(nil, first.name, first, true)
                    Child(bar, "Show").handlers.OnClicked()
                    Child(popup, "Option3").handlers.OnClicked()
                    assert(rules.alpha.summary.show == "both" and #profile.PanelSettings.Currency.summaryOrder == 3)
                    Child(displayed[3], "Show").handlers.OnClicked()
                    Child(popup, "Option4").handlers.OnClicked()
                    InventoryCompanion_CurrenciesWindow.handlers.OnEffectivelyHidden()
                    assert(#profile.PanelSettings.Currency.summaryOrder == 2, "Closed visit must forget the removed group")
                end)
                for _, name in ipairs(names) do _G[name] = previous[name] end
                assert(ok, err)
            end,
        },
        {
            name = "Currency editor Show maps legacy locations without losing hidden selections",
            run = function()
                local addon, settings = Load()
                local oldCharacter, oldBank, oldAccount = CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT
                local oldBackpack, oldBankBag, oldSubscriber = BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK
                local oldUsed, oldSize, oldUsable = GetNumBagUsedSlots, GetBagSize, GetBagUseableSize
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = 1, 2, 3
                BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK = 1, 2, 3
                GetNumBagUsedSlots = function() return 0 end
                GetBagSize = function() return 100 end
                GetBagUseableSize = function() return 0 end
                local ok, err = pcall(function()
                    addon.GetCurrencyList = function() return { 10, 20 } end
                    addon.GetInfo = function(id)
                        return { isAccountWide = id == 20, canBeStoredInBank = id == 10 }
                    end
                    addon.GetInfoAtLocation = function(id)
                        return { name = tostring(id), locationName = "location", amount = 0, keyboardTexture = "" }
                    end
                    addon.RefreshCurrencyPanel = function() end
                    addon.UpdateEventRegistry = function() end
                    settings.currencyPreferences[10] = { showCompact = false, notifyChat = true, notifyHud = false,
                        locations = { [1] = { hidden = true }, [2] = {} } }
                    settings.currencyPreferences[20] = { notifyChat = false, notifyHud = false }
                    local function ByKey()
                        local result = {}
                        for _, row in ipairs(addon.GetCurrencyEditorRows()) do result[row.key] = row end
                        return result
                    end
                    local rows = ByKey()
                    assert(rows["currency:10"].show == "none" and rows["currency:20"].show == "account")
                    addon.SetCurrencyEditorShow(rows["currency:10"], "none")
                    assert(settings.currencyPreferences[10].locations[1].hidden
                        and settings.currencyPreferences[10].locations[2].hidden == nil)
                    addon.SetCurrencyEditorShow(rows["currency:10"], "character")
                    rows = ByKey()
                    assert(rows["currency:10"].show == "character")
                    assert(settings.currencyPreferences[10].locations[2].hidden)
                    addon.SetCurrencyEditorShow(rows["currency:10"], "both")
                    rows = ByKey()
                    assert(rows["currency:10"].show == "both")
                    addon.SetCurrencyEditorShow(rows["currency:20"], "none")
                    assert(ByKey()["currency:20"].show == "none")
                    settings.currencyPreferences[20].order = 42
                    settings.capacityPreferences.bank = { showCompact = false, order = 43 }
                    addon.SaveCurrencyEditorOrder({ ByKey()["currency:10"] })
                    assert(settings.currencyPreferences[20].order == 42)
                    assert(settings.capacityPreferences.bank.order == 43)
                    addon.SetCurrencyPanelEnabled(false)
                    assert(not addon.IsCurrencyResourceVisible(10, 1)
                        and addon.IsCurrencyNotificationEnabled(10))
                end)
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = oldCharacter, oldBank, oldAccount
                BAG_BACKPACK, BAG_BANK, BAG_SUBSCRIBER_BANK = oldBackpack, oldBankBag, oldSubscriber
                GetNumBagUsedSlots, GetBagSize, GetBagUseableSize = oldUsed, oldSize, oldUsable
                assert(ok, err)
            end,
        },
        {
            name = "Currency notification destinations send only the selected outputs",
            run = function()
                local addon, settings = Load()
                local oldLater, oldRemove = zo_callLater, zo_removeCallLater
                local oldLocation, oldStored, oldCapped = CURRENCY_LOCATION_ACCOUNT, GetCurrencyPlayerStoredLocation, IsCurrencyCapped
                local oldName, oldIcon = GetCurrencyName, GetCurrencyKeyboardIcon
                zo_callLater = function() return 1 end
                zo_removeCallLater = function() end
                CURRENCY_LOCATION_ACCOUNT = 3
                GetCurrencyPlayerStoredLocation = function() return 3 end
                IsCurrencyCapped = function() return false end
                GetCurrencyName = function() return "Test" end
                GetCurrencyKeyboardIcon = function() return "" end
                local messages = {}
                LibTimsUtilities.Messages.UserWarning = function(_, chat, hud, restricted)
                    assert(restricted)
                    messages[#messages + 1] = { chat = chat, hud = hud }
                end
                addon.SeedCurrencyNotificationBaselines = function() end
                local ok, err = pcall(function()
                    addon.SetCurrencyNotificationDestinations(10, true, false)
                    assert(settings.currencyPreferences[10].notify)
                    addon.SetCurrencyNotificationBaseline(10, 3, 100)
                    assert(addon.NotifyCurrencyChange(10, 3, 110, nil, 100000))
                    assert(addon.FlushCurrencyNotifications())
                    assert(#messages == 1 and messages[1].chat and messages[1].hud == nil)
                    addon.SetCurrencyNotificationDestinations(10, false, true)
                    assert(addon.NotifyCurrencyChange(10, 3, 120, nil, 100000))
                    assert(addon.FlushCurrencyNotifications())
                    assert(#messages == 2 and messages[2].chat == nil and messages[2].hud)
                    addon.SetCurrencyNotificationDestinations(10, false, false)
                    assert(not addon.IsCurrencyNotificationEnabled(10))
                    assert(not addon.NotifyCurrencyChange(10, 3, 130, nil, 100000))
                    assert(#messages == 2)
                end)
                zo_callLater, zo_removeCallLater = oldLater, oldRemove
                CURRENCY_LOCATION_ACCOUNT, GetCurrencyPlayerStoredLocation, IsCurrencyCapped = oldLocation, oldStored, oldCapped
                GetCurrencyName, GetCurrencyKeyboardIcon = oldName, oldIcon
                assert(ok, err)
            end,
        },
        {
            name = "Capacity destinations route transfers to the union and respect standalone changes",
            run = function()
                local addon, settings = Load()
                settings.capacityPreferences.bag = { notifyChat = true, notifyHud = false }
                settings.capacityPreferences.bank = { notifyChat = false, notifyHud = true }
                local messages = {}
                local oldLater, oldRemove, oldFloor = zo_callLater, zo_removeCallLater, zo_floor
                zo_callLater = function() return 1 end
                zo_removeCallLater = function() end
                zo_floor = math.floor
                addon.IsItemTransferNotificationSuppressed = function() return false end
                addon.GetProgressBarColorForPercent = function() return nil end
                LibTimsUtilities.Messages.UserWarning = function(_, chat, hud, restricted)
                    assert(restricted)
                    messages[#messages + 1] = { chat = chat, hud = hud }
                end
                local ok, err = pcall(function()
                    addon.SetCapacityNotificationBaseline("bag", 50)
                    addon.SetCapacityNotificationBaseline("bank", 40)
                    assert(addon.NotifyCapacityChange("bag", 51, 100, 100000, true, 1))
                    assert(addon.NotifyCapacityChange("bank", 39, 100, 100000, true, -1))
                    assert(addon.FlushCurrencyNotifications())
                    assert(#messages == 1 and messages[1].chat and messages[1].hud)

                    settings.capacityPreferences.bag.notifyChat = false
                    assert(addon.NotifyCapacityChange("bag", 52, 100, 100000, true, 1))
                    assert(addon.NotifyCapacityChange("bank", 38, 100, 100000, true, -1))
                    assert(addon.FlushCurrencyNotifications())
                    assert(#messages == 2 and messages[2].chat == nil and messages[2].hud)

                    assert(addon.NotifyCapacityChange("bank", 37, 100, 100000, false))
                    assert(not addon.FlushCurrencyNotifications())
                    assert(#messages == 2, "Bank changes away from the bank must remain silent")
                    settings.capacityPreferences.bag.notifyChat = true
                    assert(addon.NotifyCapacityChange("bag", 53, 100, 100000, false))
                    assert(addon.FlushCurrencyNotifications())
                    assert(#messages == 3 and messages[3].chat and messages[3].hud == nil
                        and messages[3].chat:find("Bag Space", 1, true))

                    assert(addon.NotifyCapacityChange("bank", 36, 100, 100000, false))
                    assert(addon.NotifyCapacityChange("bag", 54, 100, 100000, false))
                    assert(addon.FlushCurrencyNotifications())
                    assert(#messages == 4 and messages[4].chat and messages[4].hud == nil
                        and messages[4].chat:find("Used an additional 1 Bag Space", 1, true),
                        "Opposite changes without a bank visit must not become a transfer")
                end)
                zo_callLater, zo_removeCallLater, zo_floor = oldLater, oldRemove, oldFloor
                assert(ok, err)
            end,
        },
        {
            name = "Capacity transfer quieting cancels delayed output and preserves notification baselines",
            run = function()
                local addon, settings = Load()
                settings.capacityPreferences.bag = { notifyChat = true, notifyHud = true }
                settings.capacityPreferences.bank = { notifyChat = true, notifyHud = true }
                local quiet, messages, timers, nextTimer, removed = false, {}, {}, 0, {}
                local oldLater, oldRemove, oldFloor = zo_callLater, zo_removeCallLater, zo_floor
                zo_floor = math.floor
                zo_callLater = function(callback)
                    nextTimer = nextTimer + 1
                    timers[nextTimer] = callback
                    return nextTimer
                end
                zo_removeCallLater = function(id) removed[id] = true; timers[id] = nil end
                addon.IsItemTransferNotificationSuppressed = function() return quiet end
                addon.GetProgressBarColorForPercent = function() return nil end
                LibTimsUtilities.Messages.UserWarning = function(_, chat, hud)
                    assert(chat == hud)
                    messages[#messages + 1] = chat
                end
                local ok, err = pcall(function()
                    addon.SetCapacityNotificationBaseline("bag", 50)
                    addon.SetCapacityNotificationBaseline("bank", 40)
                    assert(addon.NotifyCapacityChange("bag", 51, 100, 100000))
                    local delayed = timers[1]
                    quiet = true
                    addon.ClearPendingCapacityNotifications()
                    assert(removed[1] and timers[1] == nil)
                    assert(not addon.NotifyCapacityChange("bag", 52, 100, 100000, true, 5))
                    assert(not addon.NotifyCapacityChange("bank", 39, 100, 100000, true, -5))
                    assert(nextTimer == 1 and #messages == 0)
                    quiet = false
                    delayed()
                    assert(not addon.FlushCurrencyNotifications() and #messages == 0)
                    assert(addon.NotifyCapacityChange("bag", 53, 100, 100000))
                    timers[2]()
                    assert(#messages == 1 and messages[1]:find("Used an additional 1 Bag Space", 1, true))
                    assert(addon.NotifyCapacityChange("bag", 54, 100, 100000, true, 2))
                    assert(addon.NotifyCapacityChange("bank", 38, 100, 100000, true, -2))
                    assert(addon.FlushCurrencyNotifications())
                    assert(#messages == 2 and messages[2]:find("You just moved 2 items", 1, true))
                end)
                zo_callLater, zo_removeCallLater, zo_floor = oldLater, oldRemove, oldFloor
                assert(ok, err)
            end,
        },
        {
            name = "Currency grid columns startup maximum groups locations and retains above-cap selection",
            run = function()
                local addon, settings, entries = Load()
                entries[1] = { kind = "currency", currencyType = 1, location = 0 }
                entries[2] = { kind = "currency", currencyType = 1, location = 1 }
                entries[3] = { kind = "currency", currencyType = 2 }
                entries[4] = { kind = "capacity" }
                entries[5] = { kind = "capacity" }
                addon.InitializeCurrencyGridColumns()
                assert(addon.GetCurrencyGridColumnLimit() == 4)
                settings.currencyGridColumns = 8
                assert(addon.GetEffectiveCurrencyGridColumns() == 4 and settings.currencyGridColumns == 8)
                entries[6] = { kind = "currency", currencyType = 3 }
                assert(addon.GetCurrencyGridColumnLimit() == 4, "No live rediscovery")
            end,
        },
        {
            name = "Currency grid columns settings slider definition validates and writes active panel",
            run = function()
                local addon, settings = Load()
                addon.InitializeCurrencyGridColumns()
                local refreshes = 0
                addon.RefreshCurrencyPanel = function() refreshes = refreshes + 1 end
                addon.defaultsAccount = { PanelSettings = { Currency = { showEmptyCurrencies = true } } }
                local controls = addon.GetCurrencyPanelSettingsControls()
                local slider
                for _, control in ipairs(controls) do
                    if control.name == "Grid Columns" then slider = control end
                end
                assert(slider.type == "slider" and slider.name == "Grid Columns")
                assert(slider.min == 1 and slider.max == 3 and slider.step == 1 and slider.default == 3)
                slider.setFunc(1)
                assert(slider.getFunc() == 1 and refreshes == 1)
                for _, bad in ipairs({ 0, 4, 1.5, "2", math.huge }) do
                    assert(not pcall(slider.setFunc, bad))
                end
                assert(settings.currencyGridColumns == 1)
            end,
        },
        {
            name = "Summary grid slider tracks changing group limits without overwriting the saved choice",
            run = function()
                local addon, settings, entries = Load()
                addon.defaultsAccount = { PanelSettings = { Currency = { showEmptyCurrencies = true } } }
                addon.InitializeCurrencyGridColumns()
                local data = addon.GetCurrencyPanelSettingsControls()[3]
                local previous = InventoryCompanion_CurrencyGridColumnsSlider
                local changed, displayed, updates
                InventoryCompanion_CurrencyGridColumnsSlider = {
                    slider = { SetMinMax = function(_, min, max) changed = { min, max } end },
                    maxText = { SetText = function(_, value) displayed = value end },
                    UpdateValue = function() updates = (updates or 0) + 1 end,
                }
                local ok, failure = pcall(function()
                    settings.currencyGridColumns = 6
                    for index = 1, 5 do entries[index] = { kind = "group", isVisible = true } end
                    addon.InitializeCurrencyGridColumns()
                    assert(data.max == 5 and changed[1] == 1 and changed[2] == 5 and displayed == 5)
                    assert(settings.currencyGridColumns == 6 and addon.GetEffectiveCurrencyGridColumns() == 5)
                    entries[5] = nil
                    addon.InitializeCurrencyGridColumns()
                    assert(data.max == 4 and displayed == 4 and updates == 2 and settings.currencyGridColumns == 6)
                end)
                InventoryCompanion_CurrencyGridColumnsSlider = previous
                assert(ok, failure)
            end,
        },
        {
            name = "Summary group cells use current shared counts, icons, and independent locations",
            run = function()
                local addon, settings = Load()
                addon.SettingsVersion = 17
                settings.summaryOrder = { "group:a", "group:b", "group:c" }
                local rules = {
                    a = { displayName = "Combined", display = {}, summary = { show = "both" },
                        icon = "manual", iconColor = { 0.2, 0.4, 0.6, 1 } },
                    b = { displayName = "Bank only", display = {}, summary = { show = "bank" },
                        icon = "retained", iconColor = { 0.1, 0.2, 0.3, 1 }, iconAutomatic = true },
                    c = { displayName = "Bag only", display = {}, summary = { show = "bag" } },
                }
                local group = { bagCount = 5, bankCount = 12, items = {} }
                local snapshot = { groups = { a = group, b = group, c = group } }
                local current
                addon.GetRuntimeRules = function() return rules end
                addon.TrackingSnapshot = {
                    GetSnapshot = function() return current end,
                    GetGroupIcon = function(_, key) return "automatic:" .. key end,
                }
                addon.GetCurrencyPanelResourceEntries = function() return {} end
                TOPLEFT, TOPRIGHT = 1, 2
                local created = {}
                WINDOW_MANAGER = { CreateControl = function(_, name)
                    local control = Control(name); created[name] = control; return control
                end }
                InventoryCompanion_CurrencyFloat = Control("panel")
                InventoryCompanion_CurrencyFloatContainer = Control("container")
                addon.InitializeCurrencyGridColumns()
                addon.RefreshCurrencyPanel()
                assert(InventoryCompanion_CurrencyFloat.hidden, "A pending snapshot must not render stale groups")
                current = snapshot
                addon.RefreshCurrencyPanel()
                local a = created.InventoryCompanion_CurrencyFloatCell1
                local b = created.InventoryCompanion_CurrencyFloatCell2
                local c = created.InventoryCompanion_CurrencyFloatCell3
                local bank = "|t16:16:EsoUI/Art/Tooltips/icon_bank.dds|t "
                local bag = "|t16:16:EsoUI/Art/Tooltips/icon_bag.dds|t "
                assert(a.label.text == bank .. "7  " .. bag .. "5"
                    and b.label.text == bank .. "7" and c.label.text == bag .. "5")
                assert(a.icon.texture == "manual" and a.icon.color[1] == 0.2)
                assert(b.icon.texture == "automatic:b" and b.icon.color[1] == 1)
                local oldTooltip, oldInit, oldFormat = InformationTooltip, InitializeTooltip, FormatIntegerWithDigitGrouping
                local lines = {}
                InformationTooltip = { AddLine = function(_, text) lines[#lines + 1] = text end }
                InitializeTooltip = function() lines = {} end
                FormatIntegerWithDigitGrouping = tostring
                local ok, err = pcall(function()
                    a.handlers.OnMouseEnter(a)
                    assert(lines[1] == "Combined" and lines[2] == "12")
                    b.handlers.OnMouseEnter(b)
                    assert(lines[1] == "Bank only" and lines[2] == "7")
                end)
                InformationTooltip, InitializeTooltip, FormatIntegerWithDigitGrouping = oldTooltip, oldInit, oldFormat
                assert(ok, err)
                assert(not addon.HasVisibleCapacityResources(), "Group cells are not capacity resources")
                assert(addon.HasVisibleSummaryGroups(), "Group-only Summary must remain visible")
                group.bagCount, group.bankCount = 8, 11
                addon.RefreshCurrencyPanel()
                assert(a.label.text == bank .. "3  " .. bag .. "8" and b.label.text == bank .. "3")
                assert(a.resourceEntry.amount == 11 and b.resourceEntry.amount == 3,
                    "Full tooltip counts must retain the selected locations")
                rules.b.iconAutomatic = false
                addon.RefreshCurrencyPanel()
                assert(b.icon.texture == "retained" and b.icon.color[1] == 0.1,
                    "Switching back to manual must restore the retained icon and color")
                group.bagCount, group.bankCount = 8, 8
                settings.showEmptyCurrencies = false
                addon.RefreshCurrencyPanel()
                assert(a.label.text == bank .. "0  " .. bag .. "8" and b.label.text == bag .. "8"
                    and c.hidden, "Only the empty selected bank-only group should disappear")
                settings.showEmptyCurrencies = true
                rules.b.isInactive = true
                addon.RefreshCurrencyPanel()
                assert(created.InventoryCompanion_CurrencyFloatCell2.label.text == bag .. "8")
                assert(created.InventoryCompanion_CurrencyFloatCell3.hidden)
                group.bagCount, group.bankCount = 0, 0
                settings.showEmptyCurrencies = false
                addon.RefreshCurrencyPanel()
                assert(InventoryCompanion_CurrencyFloat.hidden)
                settings.showEmptyCurrencies = true
                addon.RefreshCurrencyPanel()
                assert(a.label.text == bank .. "0  " .. bag .. "0")
            end,
        },
        {
            name = "Summary currency cells identify visible locations without marking account currencies",
            run = function()
                local addon, settings, entries = Load()
                local oldCharacter, oldBank, oldAccount = CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT
                local oldTooltip, oldInit, oldString, oldFormat = InformationTooltip, InitializeTooltip, GetString, FormatIntegerWithDigitGrouping
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = 1, 2, 3
                local lines = {}
                InformationTooltip = { AddLine = function(_, text) lines[#lines + 1] = text end }
                InitializeTooltip = function() lines = {} end
                GetString = function(_, location) return ({ "Bag", "Bank", "Account" })[location] end
                FormatIntegerWithDigitGrouping = tostring
                local ok, err = pcall(function()
                    TOPLEFT, TOPRIGHT = 1, 2
                    local created = {}
                    WINDOW_MANAGER = { CreateControl = function(_, name)
                        local control = Control(name); created[name] = control; return control
                    end }
                    InventoryCompanion_CurrencyFloat = Control("panel")
                    InventoryCompanion_CurrencyFloatContainer = Control("container")
                    entries[1] = { kind = "currency", currencyType = 1, location = 1, isVisible = true,
                        name = "Gold", texture = "gold", amount = 5 }
                    entries[2] = { kind = "currency", currencyType = 1, location = 2, isVisible = true,
                        name = "Gold", texture = "gold", amount = 7 }
                    entries[3] = { kind = "currency", currencyType = 2, location = 1, isVisible = true,
                        name = "Capped", texture = "capped", amount = 25, cap = 100 }
                    entries[4] = { kind = "currency", currencyType = 3, location = 3, isVisible = true,
                        name = "Account", texture = "account", amount = 50, cap = 100 }
                    addon.InitializeCurrencyGridColumns()
                    addon.RefreshCurrencyPanel()
                    local gold = created.InventoryCompanion_CurrencyFloatCell1
                    local capped = created.InventoryCompanion_CurrencyFloatCell2
                    local account = created.InventoryCompanion_CurrencyFloatCell3
                    local bank = "|t16:16:EsoUI/Art/Tooltips/icon_bank.dds|t "
                    local bag = "|t16:16:EsoUI/Art/Tooltips/icon_bag.dds|t "
                    assert(gold.label.text == bank .. "7 · " .. bag .. "5")
                    assert(capped.label.text == bag .. "25 (25%)")
                    assert(account.label.text == "50 (50%)")
                    assert(gold.width == gold.label:GetTextWidth() + 26,
                        "Grid columns must measure the rendered location labels")
                    gold.handlers.OnMouseEnter(gold)
                    assert(lines[1] == "Gold" and lines[2] == "Bank: 7" and lines[3] == "Bag: 5")
                    capped.handlers.OnMouseEnter(capped)
                    assert(lines[2] == "Bag: 25 / 100 (25%)")
                    entries[2].isVisible = false
                    entries[1].amount = 9
                    addon.RefreshCurrencyPanel()
                    assert(gold.label.text == bag .. "9")
                    entries[1].isVisible, entries[2].isVisible = false, true
                    addon.RefreshCurrencyPanel()
                    assert(gold.label.text == bank .. "7")
                    entries[2].amount = 0
                    settings.showEmptyCurrencies = false
                    addon.RefreshCurrencyPanel()
                    assert(created.InventoryCompanion_CurrencyFloatCell1.label.text == bag .. "25 (25%)")
                    settings.showEmptyCurrencies = true
                    addon.RefreshCurrencyPanel()
                    assert(gold.label.text == bank .. "0")
                    assert(gold.icon.textureCoords[1] == 0.1)
                    entries[1] = { kind = "capacity", resourceKey = "bag", isVisible = true,
                        texture = "bag", amount = 5, cap = 10 }
                    entries[2], entries[3], entries[4] = nil, nil, nil
                    addon.RefreshCurrencyPanel()
                    assert(gold.icon.texture == "bag" and gold.icon.textureCoords[1] == 0
                        and gold.icon.textureCoords[2] == 1 and gold.icon.textureCoords[3] == 0
                        and gold.icon.textureCoords[4] == 1,
                        "A capacity reusing a normalized cell must use the full texture")
                end)
                CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = oldCharacter, oldBank, oldAccount
                InformationTooltip, InitializeTooltip, GetString, FormatIntegerWithDigitGrouping = oldTooltip, oldInit, oldString, oldFormat
                assert(ok, err)
            end,
        },
        {
            name = "Currency grid columns rendering preserves anchor and lays out occupied variable-width columns",
            run = function()
                local addon, settings, entries = Load()
                TOPLEFT, TOPRIGHT = 1, 2
                local created = {}
                WINDOW_MANAGER = { CreateControl = function(_, name)
                    local control = Control(name); created[name] = control; return control
                end }
                InventoryCompanion_CurrencyFloat = Control("panel")
                InventoryCompanion_CurrencyFloatContainer = Control("container")
                for index = 1, 5 do
                    entries[index] = { kind = "capacity", resourceKey = "test" .. index, isVisible = true,
                        amount = index == 1 and 10000 or index, cap = 100000 }
                end
                addon.InitializeCurrencyGridColumns()
                settings.currencyGridColumns = 2
                addon.RefreshCurrencyPanel()
                local first = created.InventoryCompanion_CurrencyFloatCell1
                local second = created.InventoryCompanion_CurrencyFloatCell2
                local third = created.InventoryCompanion_CurrencyFloatCell3
                assert(first.x == 0 and first.y == 0)
                assert(second.x == first.width + 8 and second.y == 0)
                assert(third.x == 0 and third.y == 28)
                assert(InventoryCompanion_CurrencyFloat.x == 70 and InventoryCompanion_CurrencyFloat.y == 90)
                settings.currencyGridColumns = 5
                for index = 5, 2, -1 do entries[index] = nil end
                addon.RefreshCurrencyPanel()
                assert(InventoryCompanion_CurrencyFloatContainer.width == first.width)
                assert(second.hidden)
                entries[1] = nil
                addon.RefreshCurrencyPanel()
                assert(InventoryCompanion_CurrencyFloat.hidden)
            end,
        },
    }
end
