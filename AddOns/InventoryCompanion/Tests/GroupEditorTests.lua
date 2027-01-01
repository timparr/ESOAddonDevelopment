-- Loaded only by the headless runner, in a separate Lua state from ESO.
local this = InventoryCompanion
local controls, dialogs = {}, {}
local hudRefreshes, groupRefreshes = 0, 0

local function Control(name)
    local control = { name = name, children = {}, handlers = {}, text = "", hidden = false, moves = 0 }
    function control:SetHidden(value)
        local hiding = value and not self.hidden
        self.hidden = value
        if hiding and self.handlers.OnHide then self.handlers.OnHide(self) end
    end
    function control:IsHidden() return self.hidden end
    function control:IsControlHidden() return self.hidden end
    function control:GetNamedChild(child) return GetControl(self, child) end
    function control:GetLeft() return self.left or 0 end
    function control:GetTop() return self.top or 0 end
    function control:SetDimensions(width, height) self.width, self.height = width, height end
    function control:SetTextureCoords(...) self.textureCoords = { ... } end
    function control:BringWindowToTop() self.broughtToTop = true end
    function control:SetHandler(event, handler) self.handlers[event] = handler end
    function control:SetText(text) self.text = text end
    function control:GetText() return self.text end
    function control:ClearAnchors() self.moves = self.moves + 1 end
    function control:SetAnchor(point, relative, relativePoint, x, y)
        self.moves = self.moves + 1
        self.anchor = { point = point, relative = relative, relativePoint = relativePoint, x = x, y = y }
    end
    function control:SetFont() end
    function control:SetWidth(width) self.width = width end
    function control:SetHeight(height) self.height = height end
    function control:GetTextHeight() return math.max(1, math.ceil(#self.text / 60)) * 20 end
    function control:SetEnabled(enabled) self.enabled = enabled end
    function control:SetColor(r, g, b, a) self.color = { r, g, b, a } end
    function control:SetTexture(texture) self.texture = texture end
    function control:SetNormalTexture(texture) self.normalTexture = texture end
    function control:SetPressedTexture(texture) self.pressedTexture = texture end
    function control:SetMouseOverTexture(texture) self.mouseOverTexture = texture end
    function control:SetDisabledTexture(texture) self.disabledTexture = texture end
    function control:SetAlpha() end
    function control:TakeFocus() self.focused = true end
    function control:SelectAll() self.selectedAll = true end
    function control:LoseFocus()
        self.focused = false
        if self.handlers.OnFocusLost then self.handlers.OnFocusLost(self) end
    end
    controls[name] = control
    return control
end

function GetControl(parent, name)
    if not parent.children[name] then parent.children[name] = Control(parent.name .. name) end
    return parent.children[name]
end

function CreateControlFromVirtual(prefix, parent, template, index)
    return Control(prefix .. index)
end
function ZO_CheckButton_SetCheckState(control, checked) control.checked = checked end
function ZO_CheckButton_SetToggleFunction(control, callback) control.toggle = callback end

function ZO_ComboBox_ObjectFromContainer(control)
    if not control.combo then
        local combo = { items = {} }
        function combo:SetSortsItems() end
        function combo:ClearItems() self.items = {} end
        function combo:CreateItemEntry(name, callback, enabled)
            return { name = name, callback = callback, enabled = enabled ~= false }
        end
        function combo:AddItem(entry) self.items[#self.items + 1] = entry end
        function combo:SetSelectedItem(name) self.selected = name end
        control.combo = combo
    end
    return control.combo
end

TOPLEFT, TOPRIGHT = "TOPLEFT", "TOPRIGHT"
TOP = "TOP"
SI_UNIT_NAME = 1
function zo_strformat(format, name)
    assert(format == SI_UNIT_NAME)
    return (name:gsub("%^[MF]x$", ""))
end
SCENE_SHOWING, SCENE_HIDDEN = "showing", "hidden"
SCENE_MANAGER = {}
ZO_Scene = { New = function()
    return { AddFragment = function() end, RegisterCallback = function() end }
end }
ZO_FadeSceneFragment = { New = function() return {} end }
GAMEPAD_DIALOGS = { BASIC = 1 }
SI_DIALOG_CANCEL = "Cancel"
InformationTooltip = {
    lines = {},
    AddLine = function(self, text) table.insert(self.lines, text) end,
    GetOwner = function(self) return self.control end,
}
function InitializeTooltip(tooltip, control)
    tooltip.control = control
    tooltip.lines = {}
end
function ClearTooltip(tooltip) tooltip.cleared = true; tooltip.control = nil end
function ZO_Scroll_UpdateScrollBar(control) control.scrollUpdated = true end
InventoryCompanion_GroupsWindow = Control("window")
InventoryCompanion_GroupsWindowLeftPane = Control("left")
InventoryCompanion_GroupsWindowRightPane = Control("right")
function ZO_Dialogs_RegisterCustomDialog(name, data) dialogs[name] = data end
function ZO_Dialogs_ShowDialog(name, data) dialogs[name].buttons[1].callback({ data = data }) end
function zo_callLater(callback) callback() end
function SetGameCameraUIMode() end
this.RefreshItemTrackerPanel = function() hudRefreshes = hudRefreshes + 1 end
this.RefreshItemTransfersPanel = function() end
this.PanelLayout = { UpdateContext = function() end }
this.UpdateEventRegistry = function() end
this.TrackingSnapshot.UpdateConsumers = function() end
this.InitializeCurrencyGridColumns = function() end
this.RefreshCurrencyPanel = function() end
LibTimsUtilities.Messages.UserWarning = function(_, message) error(message) end
LibTimsUtilities.Messages.UserMessage = function() end
LibTimsUtilities.Messages.UserError = function(_, message) this.groupEditorError = message end

local function Click(control)
    local handler = control.handlers.OnClicked or control.handlers.OnMouseDown
    assert(handler, "Control has no click handler: " .. control.name)
    handler(control)
end

local function Right(name) return GetControl(InventoryCompanion_GroupsWindowRightPane, name) end
local function Action(name) return GetControl(Right("ActionBar"), name) end
local function Pattern(index) return GetControl(controls["InventoryCompanion_PatternEditRow_" .. index], "Edit") end
local function PatternKind(index) return GetControl(controls["InventoryCompanion_PatternEditRow_" .. index], "LblKind") end
local function PatternKindButton(index) return GetControl(controls["InventoryCompanion_PatternEditRow_" .. index], "BtnKind") end
local function MarkerRow(index) return controls["InventoryCompanion_MarkerEditRow_" .. index] end
local function MarkerCombo(index) return GetControl(MarkerRow(index), "Marker").combo end
local function FilterRow(index) return controls["InventoryCompanion_FilterEditRow_" .. index] end
local function SelectFilter(index, filterId)
    local combo = GetControl(FilterRow(index), "Filter").combo
    for _, item in ipairs(combo.items) do
        if item.filterId == filterId then item.callback(nil, item.name, item, true); return end
    end
    error("Filter is not offered: " .. filterId)
end
local function SelectFilterCharacter(index, name)
    local combo = GetControl(FilterRow(index), "Character").combo
    for _, item in ipairs(combo.items) do
        if item.characterName == name then item.callback(nil, item.name, item, true); return end
    end
    error("Character is not offered: " .. name)
end
local function SelectMarker(index, markerId)
    for _, item in ipairs(MarkerCombo(index).items) do
        if item.markerId == markerId then item.callback(nil, item.name, item, true); return end
    end
    error("Marker is not offered: " .. markerId)
end
local function Equal(actual, expected, message) assert(actual == expected, message) end

function this.GetGroupEditorTests()
    local refresh = this.RefreshGroupsEditor
    this.RefreshGroupsEditor = function()
        groupRefreshes = groupRefreshes + 1
        refresh()
    end
    local tests = {}
    local function Add(name, run)
        table.insert(tests, { name = name, run = function()
            this.accountWide = { trackedRules = {}, fcoIntegrationState = "off", ttcIntegration = { state = "off" } }
            this.character = { trackedRules = {}, useCharacterItemList = false }
            GetNumCharacters = function() return 2 end
            GetCharacterInfo = function(index) return ({ "Crafter", "Other" })[index] end
            this.FCOItemSaver.IsReady = function() return true end
            this.FCOItemSaver.IsMarkerIdAvailable = function(id) return id >= 1 and id <= 3 end
            this.FCOItemSaver.GetConditionsInactiveReason = function() return nil end
            this.FCOItemSaver.GetAvailableMarkerChoices = function()
                return {
                    { id = 2, name = "Alpha", label = "icon Alpha" },
                    { id = 1, name = "Beta", label = "icon Beta" },
                    { id = 3, name = "Gamma", label = "icon Gamma" },
                }
            end
            this.preLoadedRulesets = {
                default = {
                    displayName = "Default", patterns = { "a", "b", "c" },
                    display = { show = true, notify = false, bank = false, group = true, isExpanded = true, isHidden = false },
                },
            }
            this.InvalidateRuleCache()
            this.ValidateSavedRuleProfiles()
            local find = GetControl(GetControl(InventoryCompanion_GroupsWindow, "TopActionBar"), "FindBox")
            find:SetText("")
            if find.handlers.OnTextChanged then find.handlers.OnTextChanged(find) end
            InventoryCompanion_GroupsWindow.handlers.OnEffectivelyShown()
            this.RefreshGroupsEditor()
            run()
        end })
    end

    Add("Group transfer toggle saves sparse profile-owned state and participates in undo", function()
        this.RefreshTrackedItemsEditor, this.RefreshAutoCategoryEditor = function() end, function() end
        this.EndEditorVisit(InventoryCompanion_GroupsWindow)
        this.RefreshGroupsEditor()
        local heading = GetControl(GetControl(InventoryCompanion_GroupsWindow, "GroupHeaders"), "Transfer")
        heading.handlers.OnMouseEnter(heading)
        assert(InformationTooltip.control == heading and InformationTooltip.lines[1] ==
            "Groups switched On appear in the Quick Transfers panel, which you can open at a bank or house chest. Move eligible matching items between your backpack and storage.")
        heading.handlers.OnEffectivelyHidden(heading)
        assert(InformationTooltip.control == nil)
        local other = {}
        InitializeTooltip(InformationTooltip, other)
        heading.handlers.OnMouseExit(heading)
        assert(InformationTooltip.control == other, "Other controls' tooltips must not be cleared")
        ClearTooltip(InformationTooltip)
        local row = controls["InventoryCompanion_GroupRow_1"]
        Click(GetControl(row, "Transfer"))
        assert(this.accountWide.trackedRules.default.transferEnabled == true)
        assert(this.accountWide.trackedRules.default.display == nil)
        assert(this.GetActiveTrackedRules(true).default.transferEnabled)
        Click(GetControl(InventoryCompanion_GroupsWindow, "BtnUndo"))
        assert(this.accountWide.trackedRules.default == nil)
        assert(not this.GetRuntimeRules().default.transferEnabled)
        Click(GetControl(controls["InventoryCompanion_GroupRow_1"], "Transfer"))
        Click(GetControl(controls["InventoryCompanion_GroupRow_1"], "Transfer"))
        assert(this.accountWide.trackedRules.default == nil)
    end)

    local function AddIconTest(name, run)
        Add(name, function()
            local previous = {
                version = this.SettingsVersion,
                libraryPicker = LibTimsUtilities.IconPicker,
                snapshot = this.TrackingSnapshot,
                currency = this.RefreshCurrencyPanel,
                events = this.UpdateEventRegistry,
                items = this.RefreshTrackedItemsEditor,
                autoCategory = this.RefreshAutoCategoryEditor,
                grid = this.InitializeCurrencyGridColumns,
            }
            local picker = { cancellations = 0 }
            local refreshes = { snapshot = 0, currency = 0, events = 0, requested = 0 }
            function picker.Open(icon, color, confirm, cancel)
                assert(not picker.draft, "Picker already open")
                picker.draft = { icon = icon, color = color, confirm = confirm, cancel = cancel }
            end
            function picker.Cancel()
                picker.cancellations = picker.cancellations + 1
                local draft = picker.draft
                picker.draft = nil
                if draft then draft.cancel() end
            end
            function picker.Confirm(icon, color)
                local draft = assert(picker.draft, "No active picker draft")
                picker.draft = nil
                draft.confirm(icon, color)
            end
            this.SettingsVersion = 17
            LibTimsUtilities.IconPicker = { Cancel = picker.Cancel, Open = function(anchor, title, ...)
                assert(anchor == InventoryCompanion_GroupsWindow and title == "Select Group Icon")
                picker.Open(...)
            end }
            this.TrackingSnapshot = {
                UpdateConsumers = function() refreshes.snapshot = refreshes.snapshot + 1 end,
                GetSnapshot = function() return picker.snapshot end,
                RequestRefresh = function() refreshes.requested = refreshes.requested + 1 end,
            }
            this.RefreshCurrencyPanel = function() refreshes.currency = refreshes.currency + 1 end
            this.InitializeCurrencyGridColumns = function() end
            this.UpdateEventRegistry = function() refreshes.events = refreshes.events + 1 end
            this.RefreshTrackedItemsEditor, this.RefreshAutoCategoryEditor = function() end, function() end
            this.accountWide.PanelSettings = { Currency = { summaryOrder = {} } }
            this.character.PanelSettings = { Currency = { summaryOrder = {} } }
            this.EndEditorVisit(InventoryCompanion_GroupsWindow)
            local ok, err = pcall(function() run(picker, refreshes) end)
            picker.Cancel()
            this.EndEditorVisit(InventoryCompanion_GroupsWindow)
            this.SettingsVersion = previous.version
            LibTimsUtilities.IconPicker = previous.libraryPicker
            this.TrackingSnapshot = previous.snapshot
            this.RefreshCurrencyPanel = previous.currency
            this.InitializeCurrencyGridColumns = previous.grid
            this.UpdateEventRegistry = previous.events
            this.RefreshTrackedItemsEditor = previous.items
            this.RefreshAutoCategoryEditor = previous.autoCategory
            if not ok then error(err) end
        end)
    end

    local function IconControl(name)
        return GetControl(Right("IconSettings"), name)
    end

    local function SetAutomatic(value)
        local control = IconControl("Automatic")
        control.toggle(control, value)
    end

    AddIconTest("Group editor icon picker saves icon and color and refreshes consumers", function(picker, refreshes)
        this.RefreshGroupsEditor()
        assert(IconControl("Preview").hidden)
        assert(IconControl("Automatic").checked and not IconControl("Choose").enabled)
        SetAutomatic(false)
        assert(not IconControl("Automatic").checked and IconControl("Choose").enabled)
        assert(this.accountWide.trackedRules.default == nil, "A pending choice must not be saved")
        Click(IconControl("Choose"))
        assert(picker.draft and picker.draft.icon == nil and picker.draft.color == nil)
        local color = { 0.2, 0.3, 0.4, 1 }
        local events = refreshes.events
        local trackerRefreshes = hudRefreshes
        picker.Confirm("Custom/icon.dds", color)
        local saved = this.accountWide.trackedRules.default
        assert(saved.icon == "Custom/icon.dds" and LibTimsUtilities.ValuesEqual(saved.iconColor, color))
        color[1] = 0.9
        assert(saved.iconColor[1] == 0.2, "Saved color must not alias the picker draft")
        assert(refreshes.snapshot == 1 and refreshes.currency == 1 and refreshes.events > events)
        assert(hudRefreshes == trackerRefreshes + 1 and refreshes.requested == 1,
            "A pending snapshot must be replaced and the tracker refreshed")
        assert(not IconControl("Preview").hidden and IconControl("Preview").texture == saved.icon)
        assert(IconControl("Preview").color[2] == 0.3)
        Click(IconControl("Choose"))
        assert(picker.draft.icon == saved.icon and LibTimsUtilities.ValuesEqual(picker.draft.color, saved.iconColor),
            "Reopening must use the current saved selection")
    end)

    AddIconTest("Group editor icon automatic mode retains and restores manual selection", function(picker, refreshes)
        this.SetRuleIcon("default", "Custom/icon.dds", { 0.2, 0.4, 0.6, 1 })
        this.UpdateRuleFlag("default", "notify", true)
        this.RefreshGroupsEditor()
        SetAutomatic(true)
        local saved = this.accountWide.trackedRules.default
        assert(saved.iconAutomatic == true and saved.icon == "Custom/icon.dds"
            and saved.iconColor[2] == 0.4 and saved.display.notify == true)
        assert(IconControl("Automatic").checked and not IconControl("Choose").enabled and IconControl("Preview").hidden)
        assert(refreshes.snapshot == 1 and refreshes.currency == 1)
        this.InvalidateRuleCache()
        this.ValidateSavedRuleProfiles()
        this.RefreshGroupsEditor()
        assert(this.GetActiveTrackedRules(true).default.iconAutomatic and IconControl("Automatic").checked)
        SetAutomatic(false)
        assert(saved.iconAutomatic == nil and saved.icon == "Custom/icon.dds" and saved.iconColor[2] == 0.4)
        assert(not IconControl("Automatic").checked and IconControl("Choose").enabled)
        assert(not IconControl("Preview").hidden and IconControl("Preview").texture == saved.icon)
        Click(IconControl("Choose"))
        picker.Cancel()
        assert(not IconControl("Automatic").checked and saved.icon == "Custom/icon.dds")
    end)

    AddIconTest("Group editor cancels a first icon choice without saving manual mode", function(picker)
        this.RefreshGroupsEditor()
        SetAutomatic(false)
        this.RefreshGroupsEditor()
        assert(not IconControl("Automatic").checked and IconControl("Choose").enabled)
        Click(IconControl("Choose"))
        picker.Cancel()
        assert(IconControl("Automatic").checked and not IconControl("Choose").enabled)
        assert(this.accountWide.trackedRules.default == nil)
        SetAutomatic(false)
        SetAutomatic(true)
        assert(IconControl("Automatic").checked and this.accountWide.trackedRules.default == nil)
        SetAutomatic(false)
        InventoryCompanion_GroupsWindow.handlers.OnEffectivelyHidden()
        InventoryCompanion_GroupsWindow.handlers.OnEffectivelyShown()
        assert(IconControl("Automatic").checked and not IconControl("Choose").enabled
            and this.accountWide.trackedRules.default == nil)
    end)

    AddIconTest("Group editor icon picker cancels stale group profile and close", function(picker)
        this.CreateCustomRule("other", "Other")
        this.RefreshGroupsEditor()
        SetAutomatic(false)
        Click(IconControl("Choose"))
        local staleAction = IconControl("Automatic").toggle
        Click(controls["InventoryCompanion_GroupRow_2"])
        assert(picker.draft == nil and picker.cancellations == 1)
        assert(not pcall(staleAction, nil, true), "Old group action must reject the new selection")
        assert(this.accountWide.trackedRules.default == nil and this.accountWide.trackedRules.other.icon == nil)

        SetAutomatic(false)
        Click(IconControl("Choose"))
        this.character.useCharacterItemList = true
        this.RefreshGroupsEditor()
        assert(picker.draft == nil and picker.cancellations == 2, "Changing profile must cancel the picker")
        this.character.useCharacterItemList = false
        this.RefreshGroupsEditor()
        SetAutomatic(false)
        Click(IconControl("Choose"))
        InventoryCompanion_GroupsWindow.handlers.OnEffectivelyHidden()
        assert(picker.draft == nil and picker.cancellations == 3, "Closing must cancel the picker")
        assert(this.accountWide.trackedRules.other.icon == nil)
    end)

    if LibraryPickerSource then
        AddIconTest("Group editor chooses, resets and cancels in the library's real icon picker", function()
            local shown = 0
            SCENE_MANAGER.RegisterTopLevel = function() end
            SCENE_MANAGER.ShowTopLevel = function(_, control)
                if control:IsControlHidden() then control:SetHidden(false); shown = shown + 1 end
            end
            SCENE_MANAGER.HideTopLevel = function(_, control)
                if not control:IsControlHidden() then shown = shown - 1; control:SetHidden(true) end
            end
            GuiRoot = Control("GuiRoot")
            function ZO_Scroll_ResetToTop() end
            local chooseColor
            COLOR_PICKER = { Show = function(_, callback) chooseColor = callback end }
            local window = Control("LibTimsUtilities_IconPickerWindow")
            local lock = Control("LibTimsUtilities_IconPickerCursorLock")
            LibTimsUtilities_IconPickerWindow, LibTimsUtilities_IconPickerCursorLock = window, lock
            window.hidden, lock.hidden = true, true
            assert(loadstring(LibraryPickerSource, "LibTimsUtilities icon picker"))()
            local picker = LibTimsUtilities.IconPicker
            local function Button(name) Click(GetControl(window, name)) end
            local function ChooseIcon(index) Click(controls["LibTimsUtilities_IconPickerIcon" .. index]) end
            local function Saved() return this.accountWide.trackedRules.default end
            InventoryCompanion_GroupsWindow.left, InventoryCompanion_GroupsWindow.top = 530, 140

            this.RefreshGroupsEditor()
            SetAutomatic(false)
            Click(IconControl("Choose"))
            assert(picker.IsOpen() and not window.hidden and shown == 1)
            assert(GetControl(window, "Title").text == "Select Group Icon")
            assert(window.anchor.relative == GuiRoot and window.anchor.x == 530 and window.anchor.y == 140)
            ChooseIcon(1)
            Button("BtnColor")
            chooseColor(0.2, 0.3, 0.4, 1)
            Button("BtnConfirm")
            local icon = picker.GetIcons()[1]
            assert(not picker.IsOpen() and window.hidden and shown == 0)
            assert(Saved().icon == icon and LibTimsUtilities.ValuesEqual(Saved().iconColor, { 0.2, 0.3, 0.4, 1 }))

            Click(IconControl("Choose"))
            Button("BtnResetColor")
            Button("BtnCancel")
            assert(Saved().icon == icon and Saved().iconColor[1] == 0.2, "Cancel must keep the saved icon and color")
            Click(IconControl("Choose"))
            Button("BtnResetColor")
            Button("BtnConfirm")
            assert(Saved().icon == icon and Saved().iconColor == nil, "Reset must remove the saved color")

            Click(IconControl("Choose"))
            ChooseIcon(2)
            InventoryCompanion_GroupsWindow.handlers.OnEffectivelyHidden()
            assert(not picker.IsOpen() and window.hidden and shown == 0 and Saved().icon == icon,
                "Closing the editor must cancel the picker")
            InventoryCompanion_GroupsWindow.handlers.OnEffectivelyShown()
            Click(IconControl("Choose"))
            assert(picker.IsOpen(), "The picker must open again afterwards")
            picker.Cancel()

            this.CreateCustomRule("other", "Other")
            this.RefreshGroupsEditor()
            picker.Open(GuiRoot, "Another addon", nil, nil, function() end)
            assert(not pcall(Click, IconControl("Choose")), "The shared picker opens once at a time")
            Click(controls["InventoryCompanion_GroupRow_2"])
            assert(picker.IsOpen(), "Choosing another group must leave another addon's picker open")
            InventoryCompanion_GroupsWindow.handlers.OnEffectivelyHidden()
            assert(picker.IsOpen(), "Closing the editor must leave another addon's picker open")
            picker.Cancel()
        end)
    end

    AddIconTest("Group editor icon undo restores opening state without losing summary order", function(picker, refreshes)
        this.SetRuleIcon("default", "Custom/original.dds", { 0.1, 0.2, 0.3, 1 })
        this.SetRuleSummaryShow("default", "bag")
        this.accountWide.PanelSettings.Currency.summaryOrder = { "group:default" }
        this.RefreshGroupsEditor()
        Click(IconControl("Choose"))
        picker.Confirm("Custom/changed.dds", { 0.7, 0.8, 0.9, 1 })
        assert(not GetControl(InventoryCompanion_GroupsWindow, "BtnUndo").hidden)
        Click(GetControl(InventoryCompanion_GroupsWindow, "BtnUndo"))
        local saved = this.accountWide.trackedRules.default
        assert(saved.icon == "Custom/original.dds" and saved.iconColor[1] == 0.1)
        assert(saved.summary.show == "bag" and this.accountWide.PanelSettings.Currency.summaryOrder[1] == "group:default")
        assert(IconControl("Preview").texture == "Custom/original.dds")
        assert(refreshes.currency >= 2)
    end)

    Add("Group transfer filters remove the selected row and details without selecting a replacement", function()
        this.CreateCustomRule("other", "Other")
        this.SetRuleTransferEnabled("default", true)
        this.SetRuleTransferEnabled("other", true)
        this.RefreshGroupsEditor()
        local bar = GetControl(InventoryCompanion_GroupsWindow, "TopActionBar")
        local disabled = GetControl(bar, "FilterTransferDisabled")
        disabled.toggle(disabled, false)
        Click(GetControl(controls["InventoryCompanion_GroupRow_1"], "Transfer"))
        assert(InventoryCompanion_GroupsWindowRightPane.hidden)
        assert(not controls["InventoryCompanion_GroupRow_1"].hidden)
        assert(GetControl(controls["InventoryCompanion_GroupRow_1"], "Name").text == "Other")
        assert(controls["InventoryCompanion_GroupRow_2"].hidden)
        disabled.toggle(disabled, true)
        assert(not controls["InventoryCompanion_GroupRow_2"].hidden)
        assert(InventoryCompanion_GroupsWindowRightPane.hidden)
        Click(controls["InventoryCompanion_GroupRow_1"])
        assert(not InventoryCompanion_GroupsWindowRightPane.hidden)
    end)

    Add("Group editor marker draft survives redraw and is discarded on leaving", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.RefreshGroupsEditor()
        assert(not Right("BtnAddMarker").hidden and Right("BtnAddMarker").enabled)
        Click(Right("BtnAddMarker"))
        assert(MarkerCombo(1).selected:find("Select a marker", 1, true))
        assert(GetControl(MarkerRow(1), "BtnDelete").handlers.OnMouseEnter == nil)
        local markerToggle = GetControl(MarkerRow(1), "BtnKind")
        markerToggle.handlers.OnMouseEnter(markerToggle)
        assert(#InformationTooltip.lines == 1 and InformationTooltip.lines[1] == "Make this an Exclude rule")
        assert(this.accountWide.trackedRules.default == nil)
        this.RefreshGroupsEditor()
        assert(not MarkerRow(1).hidden and this.accountWide.trackedRules.default == nil)
        Click(GetControl(MarkerRow(1), "BtnKind"))
        assert(GetControl(MarkerRow(1), "LblKind").color[1] == 1)
        Click(GetControl(MarkerRow(1), "BtnDelete"))
        assert(MarkerRow(1).hidden and this.accountWide.trackedRules.default == nil)
        Click(Right("BtnAddMarker"))
        this.CreateCustomRule("other", "Other")
        this.RefreshGroupsEditor()
        Click(controls["InventoryCompanion_GroupRow_2"])
        Click(controls["InventoryCompanion_GroupRow_1"])
        assert(MarkerRow(1).hidden and this.accountWide.trackedRules.default == nil)
        Click(Right("BtnAddMarker"))
        local updateLayout = this.UpdateEditorLayout
        this.UpdateEditorLayout = function() end
        InventoryCompanion_GroupsWindow.handlers.OnEffectivelyHidden()
        this.UpdateEditorLayout = updateLayout
        this.RefreshGroupsEditor()
        assert(MarkerRow(1).hidden and this.accountWide.trackedRules.default == nil)
    end)

    Add("Group editor filter drafts preserve other edits and save only complete conditions", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.RefreshGroupsEditor()
        local edit = Pattern(1)
        edit:SetText("unsaved")
        edit.handlers.OnTextChanged(edit)
        Click(Right("BtnAddMarker"))
        Click(Right("BtnAddFilter"))
        assert(this.accountWide.trackedRules.default == nil and not MarkerRow(1).hidden)
        assert(GetControl(FilterRow(1), "BtnDelete").handlers.OnMouseEnter == nil)
        local filterToggle = GetControl(FilterRow(1), "BtnKind")
        filterToggle.handlers.OnMouseEnter(filterToggle)
        assert(#InformationTooltip.lines == 1 and InformationTooltip.lines[1] == "Make this an Exclude rule")
        SelectFilter(1, "stolen")
        assert(this.accountWide.trackedRules.default.itemFilters.include[1].id == "stolen")
        assert(Pattern(1):GetText() == "unsaved" and not MarkerRow(1).hidden)
        assert(FilterRow(1).anchor.y < MarkerRow(1).anchor.y, "Filters precede markers within each section")
        Click(GetControl(FilterRow(1), "BtnKind"))
        assert(this.accountWide.trackedRules.default.itemFilters.exclude[1].id == "stolen")
        Click(GetControl(FilterRow(1), "BtnDelete"))
        assert(this.accountWide.trackedRules.default == nil)
        Click(Right("BtnAddFilter"))
        this.CreateCustomRule("other", "Other")
        this.RefreshGroupsEditor()
        Click(controls["InventoryCompanion_GroupRow_2"])
        Click(controls["InventoryCompanion_GroupRow_1"])
        assert(FilterRow(1).hidden, "Leaving the group clears unsaved filter rows")
    end)

    Add("Group editor explains and disables unavailable TTC filter choices", function()
        local previousPrice = TamrielTradeCentrePrice
        Click(Right("BtnAddFilter"))
        local function FindChoice()
            for _, item in ipairs(GetControl(FilterRow(1), "Filter").combo.items) do
                if item.filterId == "ttcTrash" then return item end
            end
            error("TTC filter is not offered")
        end
        local item = FindChoice()
        assert(not item.enabled and item.name:find("TTC integration is off", 1, true))
        item.callback(nil, item.name, item, true)
        assert(this.accountWide.trackedRules.default == nil)
        this.accountWide.ttcIntegration.state = "suspended"
        this.RefreshGroupsEditor()
        item = FindChoice()
        assert(not item.enabled and item.name:find("TTC suspended", 1, true))
        this.accountWide.ttcIntegration.state = "enabled"
        TamrielTradeCentrePrice = { PriceTable = { Data = {} }, GetPriceInfo = function() end }
        this.RefreshGroupsEditor()
        item = FindChoice()
        assert(item.enabled)
        item.callback(nil, item.name, item, true)
        assert(this.accountWide.trackedRules.default.itemFilters.include[1].id == "ttcTrash")
        TamrielTradeCentrePrice = previousPrice
    end)

    Add("Group editor selected character stays active until replacement and marks unavailable names", function()
        local roster = { "Crafter", "Other" }
        GetNumCharacters = function() return #roster end
        GetCharacterInfo = function(index) return roster[index] end
        Click(Right("BtnAddFilter"))
        SelectFilter(1, "craftedByCharacter")
        assert(this.accountWide.trackedRules.default == nil, "Incomplete character filter must stay unsaved")
        SelectFilterCharacter(1, "Crafter")
        local saved = this.accountWide.trackedRules.default
        assert(saved.itemFilters.include[1].characterName == "Crafter")
        local summary = GetControl(FilterRow(1), "Summary")
        assert(not summary.hidden and GetControl(summary, "Text").text == "Crafted by Crafter")
        summary.handlers.OnMouseUp(summary)
        assert(saved.itemFilters.include[1].characterName == "Crafter", "Editing retains the active selection")
        SelectFilterCharacter(1, "Other")
        assert(saved.itemFilters.include[1].characterName == "Other")
        roster = { "Crafter" }
        this.RefreshGroupsEditor()
        summary = GetControl(FilterRow(1), "Summary")
        local text = GetControl(summary, "Text")
        assert(text.text == "Crafted by Other (unavailable)" and text.color[2] == 0.3)
        assert(saved.itemFilters.include[1].characterName == "Other", "Unavailable selection must not retarget")
    end)

    Add("Group editor formats selected character names without changing stored identity", function()
        local roster = { "Crafter^Fx", "Other^Mx" }
        GetNumCharacters = function() return #roster end
        GetCharacterInfo = function(index) return roster[index] end
        Click(Right("BtnAddFilter"))
        SelectFilter(1, "craftedByCharacter")
        local characters = GetControl(FilterRow(1), "Character").combo
        assert(characters.items[1].name == "Crafter" and characters.items[2].name == "Other")
        SelectFilterCharacter(1, "Crafter^Fx")
        local saved = this.accountWide.trackedRules.default.itemFilters.include[1]
        assert(saved.characterName == "Crafter^Fx", "Formatting must not alter saved identity")
        local summary = GetControl(FilterRow(1), "Summary")
        assert(GetControl(summary, "Text").text == "Crafted by Crafter")
        summary.handlers.OnMouseUp(summary)
        assert(GetControl(FilterRow(1), "Character").combo.selected == "Crafter")
        roster = { "Other^Mx" }
        this.RefreshGroupsEditor()
        Click(GetControl(FilterRow(1), "BtnKind"))
        summary = GetControl(FilterRow(1), "Summary")
        assert(GetControl(summary, "Text").text == "Crafted by Crafter (unavailable)")
        summary.handlers.OnMouseUp(summary)
        assert(GetControl(FilterRow(1), "Character").combo.selected == "Crafter")
        assert(saved.characterName == "Crafter^Fx")
    end)

    Add("Group editor rejects stale filter actions and supports undo", function()
        this.RefreshTrackedItemsEditor, this.RefreshAutoCategoryEditor = function() end, function() end
        this.EndEditorVisit(InventoryCompanion_GroupsWindow)
        this.RefreshGroupsEditor()
        Click(Right("BtnAddFilter"))
        local oldEntry
        for _, entry in ipairs(GetControl(FilterRow(1), "Filter").combo.items) do
            if entry.filterId == "junk" then oldEntry = entry end
        end
        assert(oldEntry)
        this.RefreshGroupsEditor()
        oldEntry.callback(nil, oldEntry.name, oldEntry, true)
        assert(this.accountWide.trackedRules.default == nil
            and this.groupEditorError:find("group changed", 1, true))
        local oldRules, hud = this.GetRuntimeRules(), hudRefreshes
        SelectFilter(1, "junk")
        assert(this.GetRuntimeRules() ~= oldRules and hudRefreshes == hud + 1)
        local undo = GetControl(InventoryCompanion_GroupsWindow, "BtnUndo")
        assert(not undo.hidden)
        Click(undo)
        assert(this.accountWide.trackedRules.default == nil)
    end)

    Add("Replacing a filter with selected character retains the original until selection", function()
        GetNumCharacters = function() return 1 end
        GetCharacterInfo = function() return "Crafter" end
        this.UpdateRuleItemFilters("default", { include = { { id = "stolen" } }, exclude = {} })
        this.RefreshGroupsEditor()
        SelectFilter(1, "craftedByCharacter")
        local saved = this.accountWide.trackedRules.default
        assert(saved.itemFilters.include[1].id == "stolen")
        SelectFilterCharacter(1, "Crafter")
        assert(saved.itemFilters.include[1].id == "craftedByCharacter"
            and saved.itemFilters.include[1].characterName == "Crafter")
    end)

    Add("Filter choices omit existing conditions but allow unused characters", function()
        local roster = { "Crafter", "Other" }
        GetNumCharacters = function() return #roster end
        GetCharacterInfo = function(index) return roster[index] end
        this.UpdateRuleItemFilters("default", {
            include = { { id = "stolen" }, { id = "craftedByCharacter", characterName = "Crafter" } },
            exclude = { { id = "junk" } },
        })
        this.RefreshGroupsEditor()
        Click(Right("BtnAddFilter"))
        local function offered(index, id)
            for _, item in ipairs(GetControl(FilterRow(index), "Filter").combo.items) do
                if item.filterId == id then return true end
            end
            return false
        end
        assert(not offered(3, "stolen") and not offered(3, "junk"),
            "Filters in either section are unavailable")
        assert(offered(3, "craftedByCharacter"), "Unused roster character keeps the filter available")
        SelectFilter(3, "craftedByCharacter")
        local characters = GetControl(FilterRow(3), "Character").combo.items
        assert(#characters == 1 and characters[1].characterName == "Other")
        SelectFilterCharacter(3, "Other")
        Click(Right("BtnAddFilter"))
        assert(not offered(4, "craftedByCharacter"), "No unused characters hides the filter")
        local summary = GetControl(FilterRow(1), "Summary")
        summary.handlers.OnMouseUp(summary)
        characters = GetControl(FilterRow(1), "Character").combo.items
        assert(#characters == 1 and characters[1].characterName == "Crafter",
            "Editing retains its own character but excludes other rows' selections")
    end)

    Add("Group editor marker selection moves and replaces without duplicating markers", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.RefreshGroupsEditor()
        Click(Right("BtnAddMarker"))
        SelectMarker(1, 1)
        local saved = this.accountWide.trackedRules.default
        assert(saved.markerConditions.include[1] == 1 and #saved.markerConditions.exclude == 0)
        assert(MarkerCombo(1).selected == "icon Beta" and #MarkerCombo(1).items == 2)
        Click(Right("BtnAddMarker"))
        SelectMarker(2, 2)
        assert(MarkerCombo(1).selected == "icon Alpha" and MarkerCombo(2).selected == "icon Beta")
        Click(GetControl(MarkerRow(1), "BtnKind"))
        assert(saved.markerConditions.include[1] == 1 and saved.markerConditions.exclude[1] == 2)
        SelectMarker(1, 2)
        assert(#saved.markerConditions.include == 1 and saved.markerConditions.include[1] == 2
            and #saved.markerConditions.exclude == 0)
        assert(this.GetRuntimeRules().default.patterns[1] == "a")
        Click(GetControl(MarkerRow(1), "BtnDelete"))
        assert(this.accountWide.trackedRules.default == nil)
    end)

    Add("Group editor marker rows preserve cross-side duplicates and section order", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.UpdateRulePatterns("default", { "a", "z" .. this.constants.RULE_PATTERN_EXCLUSION_SUFFIX })
        this.UpdateRuleMarkerConditions("default", { include = { 1, 2 }, exclude = { 1 } })
        this.RefreshGroupsEditor()
        assert(MarkerCombo(1).selected == "icon Alpha" and MarkerCombo(2).selected == "icon Beta"
            and MarkerCombo(3).selected == "icon Beta")
        assert(controls["InventoryCompanion_PatternEditRow_1"].anchor.y < MarkerRow(1).anchor.y
            and MarkerRow(2).anchor.y < controls["InventoryCompanion_PatternEditRow_2"].anchor.y
            and controls["InventoryCompanion_PatternEditRow_2"].anchor.y < MarkerRow(3).anchor.y)
        Click(GetControl(MarkerRow(3), "BtnKind"))
        local conditions = this.accountWide.trackedRules.default.markerConditions
        assert(#conditions.include == 2 and #conditions.exclude == 0)
    end)

    Add("Group editor marker availability and marker-only reset", function()
        assert(Right("BtnAddMarker").hidden)
        this.accountWide.fcoIntegrationState = "suspended"
        this.RefreshGroupsEditor()
        assert(not Right("BtnAddMarker").hidden and not Right("BtnAddMarker").enabled)
        this.accountWide.fcoIntegrationState = "enabled"
        this.FCOItemSaver.IsReady = function() return false end
        this.RefreshGroupsEditor()
        assert(not Right("BtnAddMarker").hidden and not Right("BtnAddMarker").enabled)
        this.FCOItemSaver.IsReady = function() return true end
        this.UpdateRuleMarkerConditions("default", { include = { 1 }, exclude = {} })
        this.SetRuleFlag("default", "notify", true)
        this.RefreshGroupsEditor()
        assert(not Action("BtnReset").hidden)
        Click(Action("BtnReset"))
        assert(this.accountWide.trackedRules.default.markerConditions == nil
            and this.accountWide.trackedRules.default.display.notify == true)
    end)

    Add("Group editor keeps saved marker identity when dropdown metadata is unavailable", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.UpdateRuleMarkerConditions("default", { include = { 1 }, exclude = {} })
        this.FCOItemSaver.GetAvailableMarkerChoices = function()
            return nil, "FCO marker metadata unavailable"
        end
        this.RefreshGroupsEditor()
        assert(MarkerCombo(1).selected == "FCO marker 1 (name unavailable)"
            and #MarkerCombo(1).items == 0)
        assert(not Right("BtnAddMarker").enabled and this.groupEditorError == "FCO marker metadata unavailable")
        assert(this.accountWide.trackedRules.default.markerConditions.include[1] == 1)
    end)

    Add("Group editor marker edits refresh matching and support undo and profile isolation", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.RefreshTrackedItemsEditor, this.RefreshAutoCategoryEditor = function() end, function() end
        this.EndEditorVisit(InventoryCompanion_GroupsWindow)
        this.RefreshGroupsEditor()
        local mutation = this.AutoCategoryIntegration.OnRuleMutation
        local notifications, polls = {}, 0
        this.AutoCategoryIntegration.OnRuleMutation = function(kind, key)
            notifications[#notifications + 1] = { kind, key }
            mutation(kind, key)
        end
        local poll = this.StartTrackerMarkerPolling
        this.StartTrackerMarkerPolling = function() polls = polls + 1 end
        local oldRules, hud = this.GetRuntimeRules(), hudRefreshes
        Click(Right("BtnAddMarker"))
        SelectMarker(1, 1)
        assert(this.GetRuntimeRules() ~= oldRules and hudRefreshes == hud + 1 and polls > 0)
        assert(#notifications == 1 and notifications[1][1] == "patterns" and notifications[1][2] == "default")
        local undo = GetControl(InventoryCompanion_GroupsWindow, "BtnUndo")
        assert(not undo.hidden)
        Click(undo)
        assert(this.accountWide.trackedRules.default == nil)
        Click(Right("BtnAddMarker"))
        this.character.useCharacterItemList = true
        this.InvalidateRuleCache()
        this.RefreshGroupsEditor()
        assert(MarkerRow(1).hidden and this.character.trackedRules.default == nil)
        this.AutoCategoryIntegration.OnRuleMutation = mutation
        this.StartTrackerMarkerPolling = poll
    end)

    Add("Group editor rejects unavailable marker selection without saving", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.RefreshGroupsEditor()
        Click(Right("BtnAddMarker"))
        this.FCOItemSaver.IsMarkerIdAvailable = function() return false end
        SelectMarker(1, 1)
        assert(this.groupEditorError:find("no longer available", 1, true))
        assert(this.accountWide.trackedRules.default == nil and not MarkerRow(1).hidden)
    end)

    Add("Group editor preserves unsaved pattern text across marker redraws and undo discards it", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.RefreshTrackedItemsEditor, this.RefreshAutoCategoryEditor = function() end, function() end
        this.EndEditorVisit(InventoryCompanion_GroupsWindow)
        this.RefreshGroupsEditor()
        local edit = Pattern(1)
        edit:SetText("unsaved")
        edit.handlers.OnTextChanged(edit)
        this.RefreshGroupsEditor()
        assert(Pattern(1):GetText() == "unsaved" and this.accountWide.trackedRules.default == nil)
        Click(Right("BtnAddMarker"))
        Click(GetControl(MarkerRow(1), "BtnKind"))
        assert(Pattern(1):GetText() == "unsaved" and this.accountWide.trackedRules.default == nil)
        SelectMarker(1, 1)
        assert(Pattern(1):GetText() == "unsaved"
            and this.GetRuntimeRules().default.patterns[1] == "a")
        Click(GetControl(InventoryCompanion_GroupsWindow, "BtnUndo"))
        assert(Pattern(1):GetText() == "a" and this.accountWide.trackedRules.default == nil)

        edit = Pattern(1)
        edit:SetText("saved after redraw")
        edit.handlers.OnTextChanged(edit)
        this.RefreshGroupsEditor()
        Pattern(1):LoseFocus()
        assert(this.accountWide.trackedRules.default.addedPatterns[1] == "saved after redraw")
    end)

    Add("Group editor undo updates on focus-loss without rebuilding rows and resets its visit", function()
        this.RefreshTrackedItemsEditor, this.RefreshAutoCategoryEditor = function() end, function() end
        this.UpdateEventRegistry = function() end
        local undo = GetControl(InventoryCompanion_GroupsWindow, "BtnUndo")
        assert(undo.hidden)
        local edit = Pattern(1)
        edit:SetText("a1")
        edit:LoseFocus()
        assert(not undo.hidden)
        edit:SetText("a")
        edit:LoseFocus()
        assert(undo.hidden, "Manual pattern reversal must hide undo without rebuilding rows")
        edit:SetText("a1")
        edit:LoseFocus()
        undo.handlers.OnClicked()
        assert(undo.hidden and this.GetRuntimeRules().default.patterns[1] == "a")
        this.UpdateRuleProperty("default", "displayName", "New opening state")
        this.EndEditorVisit(InventoryCompanion_GroupsWindow)
        this.RefreshGroupsEditor()
        assert(undo.hidden)
    end)
    Add("Group filter searches trimmed left-pane names rather than patterns", function()
        this.CreateCustomRule("needle", "Needle group")
        this.UpdateRulePatterns("default", { "needle pattern" })
        this.RefreshGroupsEditor()
        local find = GetControl(GetControl(InventoryCompanion_GroupsWindow, "TopActionBar"), "FindBox")
        find:SetText("  NEEDLE  ")
        find.handlers.OnTextChanged(find)
        local first = controls["InventoryCompanion_GroupRow_1"]
        assert(not first.hidden and GetControl(first, "Name").text == "Needle group")
        assert(controls["InventoryCompanion_GroupRow_2"].hidden)
        find:SetText("")
        find.handlers.OnTextChanged(find)
        assert(not controls["InventoryCompanion_GroupRow_2"].hidden)
    end)
    Add("Group editor hides inactive selection and restores it without changing settings", function()
        this.accountWide.trackedRules.default = { displayName = "Kept", display = { notify = true } }
        this.InvalidateRuleCache()
        this.RefreshGroupsEditor()
        local runtime = this.GetRuntimeRules()
        local saved = this.accountWide.trackedRules.default
        assert(not InventoryCompanion_GroupsWindowRightPane.hidden)
        local find = GetControl(GetControl(InventoryCompanion_GroupsWindow, "TopActionBar"), "FindBox")
        find:SetText("no match")
        find.handlers.OnTextChanged(find)
        assert(not InventoryCompanion_GroupsWindowRightPane.hidden,
            "Search alone must not clear an active selection")
        runtime.default.isInactive = true
        this.RefreshGroupsEditor()
        assert(InventoryCompanion_GroupsWindowRightPane.hidden, "Inactive selection must not remain editable")
        assert(controls["InventoryCompanion_GroupRow_1"].hidden)
        runtime.default.isInactive = false
        find:SetText("")
        find.handlers.OnTextChanged(find)
        assert(not InventoryCompanion_GroupsWindowRightPane.hidden)
        assert(GetControl(controls["InventoryCompanion_GroupRow_1"], "Name").text == "Kept")
        assert(this.accountWide.trackedRules.default == saved and saved.display.notify == true)
    end)
    Add("Group editor selects a visible group when selected group becomes inactive", function()
        this.CreateCustomRule("other", "Other")
        this.RefreshGroupsEditor()
        Click(controls["InventoryCompanion_GroupRow_1"])
        assert(Right("GroupTitleLabel").text:find("Default", 1, true))
        this.GetRuntimeRules().default.isInactive = true
        this.RefreshGroupsEditor()
        assert(not InventoryCompanion_GroupsWindowRightPane.hidden)
        assert(Right("GroupTitleLabel").text:find("Other", 1, true))
        assert(GetControl(controls["InventoryCompanion_GroupRow_1"], "Name").text == "Other")
    end)
    Add("Group editor rename writes only the name and pattern editing preserves it", function()
        Click(Right("BtnEditGroupName"))
        Right("GroupEditBox"):SetText("Renamed")
        Right("GroupEditBox"):LoseFocus()
        local saved = this.accountWide.trackedRules.default
        Equal(saved.displayName, "Renamed", "Name should be saved")
        Equal(saved.patterns, nil, "Rename must not copy patterns")
        Equal(saved.display, nil, "Rename must not copy flags")
        local edit = Pattern(1)
        edit:SetText("a1")
        edit:LoseFocus()
        Equal(saved.displayName, "Renamed", "Pattern edit must not reset name")
        Equal(saved.addedPatterns[1], "a1", "Changed pattern should be added")
        Equal(saved.removedPatterns[1], "a", "Old pattern should be removed")
    end)

    Add("A typed group name is cleaned, and its pipe can't change the game's formatting", function()
        Click(Right("BtnEditGroupName"))
        Right("GroupEditBox"):SetText("  Two|cFF0000words  ")
        Right("GroupEditBox"):LoseFocus()
        Equal(this.accountWide.trackedRules.default.displayName, "Two||cFF0000words", "Cleaned and escaped name")
    end)

    Add("Every button of the delete and reset windows brings the cursor back", function()
        this.CreateCustomRule("custom", "Custom")
        local originalLater, originalMode = zo_callLater, SetGameCameraUIMode
        for _, case in ipairs({ { "DELETE", 2 }, { "DELETE", 1 }, { "RESET", 2 }, { "RESET", 1 } }) do
            local later, cursor = {}, false
            zo_callLater = function(callback, delay)
                assert(delay == 50, "The cursor comes back once the window has closed")
                later[#later + 1] = callback
            end
            SetGameCameraUIMode = function(enabled) cursor = enabled end
            dialogs["InventoryCompanion_CONFIRM_" .. case[1] .. "_GROUP_DIALOG"].buttons[case[2]].callback({
                data = { groupId = case[1] == "DELETE" and "custom" or "default", groupName = "Name" },
            })
            for _, callback in ipairs(later) do callback() end
            zo_callLater, SetGameCameraUIMode = originalLater, originalMode
            assert(cursor == true, case[1] .. " button " .. case[2] .. " must bring the cursor back")
            assert((this.accountWide.trackedRules.custom == nil) == (case[1] == "RESET" or case[2] == 1),
                "Only Delete deletes the group")
        end
    end)

    Add("Pattern focus-loss preserves rows while refreshing HUD and Reset", function()
        local edit = Pattern(1)
        local row = controls["InventoryCompanion_PatternEditRow_1"]
        local moves, refreshes, hud = row.moves, groupRefreshes, hudRefreshes
        edit:SetText("a1")
        edit.handlers.OnTextChanged(edit)
        edit:LoseFocus()
        Equal(groupRefreshes, refreshes, "Focus-loss must not rebuild group rows")
        Equal(row.moves, moves, "Focus-loss must not reanchor rows")
        Equal(Pattern(1), edit, "Edit control must be preserved")
        Equal(edit:GetText(), "a1", "Edit text must be preserved")
        Equal(hudRefreshes, hud + 1, "Focus-loss should refresh HUD")
        Equal(Action("BtnReset").hidden, false, "Pattern override should offer Reset immediately")
        edit:SetText("a")
        edit:LoseFocus()
        Equal(this.accountWide.trackedRules.default, nil, "Reversion clears saved override")
        Equal(Action("BtnReset").hidden, true, "Reversion hides Reset without rebuilding rows")
    end)

    Add("Pattern kind toggle persists encoded exclusion and retains row text", function()
        local suffix = this.constants.RULE_PATTERN_EXCLUSION_SUFFIX
        local edit = Pattern(1)
        local kind = PatternKind(1)
        Equal(edit:GetText(), "a", "Initial pattern is shown without encoding")
        Equal(kind.color[1], 0.2, "Include label is green")
        Equal(kind.color[2], 0.8, "Include label is green")
        Equal(kind.texture, "EsoUI/Art/Bank/bank_tabicon_deposit_up.dds", "Include indicator uses deposit icon")
        kind.handlers.OnMouseEnter(kind)
        Equal(InformationTooltip.lines[1], "Include rule", "Status dot tooltip identifies the current kind")
        assert(InformationTooltip.lines[2]:find("adds an item to this group", 1, true),
            "Status dot tooltip explains include behavior")
        assert(PatternKindButton(1).handlers.OnClicked, "Swap icon hit area changes the row kind")
        local button = PatternKindButton(1)
        Equal(button.normalTexture, "EsoUI/Art/CharacterWindow/swap_button_up.dds",
            "Swap button receives its normal texture through the button API")
        Equal(button.pressedTexture, "EsoUI/Art/CharacterWindow/swap_button_down.dds",
            "Swap button receives its pressed texture")
        Equal(button.mouseOverTexture, "EsoUI/Art/CharacterWindow/swap_button_over.dds",
            "Swap button receives its hover texture")
        Equal(button.disabledTexture, "EsoUI/Art/CharacterWindow/swap_button_disabled.dds",
            "Swap button receives its disabled texture")
        PatternKindButton(1).handlers.OnMouseEnter(PatternKindButton(1))
        Equal(InformationTooltip.lines[1], "Make this an Exclude rule", "Toggle tooltip names its action")
        assert(#InformationTooltip.lines == 1, "Toggle tooltip contains only the action")

        Click(PatternKindButton(1))
        Equal(Pattern(3):GetText(), "a", "Toggled pattern moves to the exclusion section")
        Equal(PatternKind(3).color[1], 1.0, "Exclude label is red")
        Equal(PatternKind(3).color[2], 0.3, "Exclude label is red")
        Equal(PatternKind(3).texture, "EsoUI/Art/Bank/bank_tabicon_withdraw_up.dds",
            "Moved exclusion indicator uses withdraw icon")
        Equal(Pattern(1):GetText(), "b", "Remaining includes move up")
        PatternKindButton(3).handlers.OnMouseEnter(PatternKindButton(3))
        Equal(InformationTooltip.lines[1], "Make this an Include rule", "Exclude toggle tooltip names inverse action")
        assert(#InformationTooltip.lines == 1, "Include action tooltip contains only the action")
        Click(PatternKindButton(3))
        Equal(Pattern(1):GetText(), "a", "Rule returns to the include section")
        Equal(PatternKind(1).texture, "EsoUI/Art/Bank/bank_tabicon_deposit_up.dds",
            "Returning to Include restores the deposit icon on the rebound control")
        Click(PatternKindButton(1))
        local saved = this.accountWide.trackedRules.default
        Equal(saved.removedPatterns[1], "a", "Toggling removes the baseline include")
        Equal(saved.addedPatterns[1], "a" .. suffix, "Toggling adds the encoded exclusion")

        edit = Pattern(3)
        edit:SetText("a-new")
        edit:LoseFocus()
        Equal(saved.addedPatterns[1], "a-new" .. suffix, "Editing preserves exclusion kind")
        Equal(Pattern(3):GetText(), "a-new", "Suffix is hidden from the edit field")

        local delete = GetControl(controls["InventoryCompanion_PatternEditRow_3"], "BtnDelete")
        assert(delete.handlers.OnMouseEnter == nil, "Delete button has no tooltip")
        Click(delete)
        Equal(this.GetRuntimeRules().default.patterns[1], "b", "Deleting the exclusion preserves remaining includes")
        Equal(this.accountWide.trackedRules.default.removedPatterns[1], "a", "Deleted baseline include remains removed")
        Equal(this.accountWide.trackedRules.default.addedPatterns, nil, "Deleted custom exclusion is pruned")
    end)

    Add("Empty pattern rows retain their kind but compile to no match", function()
        Click(Right("BtnAddRule"))
        Equal(Pattern(1):GetText(), "", "New empty pattern is visible")
        Click(PatternKindButton(1))
        Equal(PatternKind(4).color[1], 1.0, "Empty row can be an exclusion")
        Equal(this.accountWide.trackedRules.default.addedPatterns[1],
            this.constants.RULE_PATTERN_EXCLUSION_SUFFIX, "Empty exclusion is stored with its kind")
        Equal(#this.GetRuntimeRules().default.compiledExcludedPatterns, 0,
            "Empty exclusion compiles to no matcher")
        Click(GetControl(controls["InventoryCompanion_PatternEditRow_4"], "BtnDelete"))
        Equal(this.accountWide.trackedRules.default, nil, "Deleting the empty exclusion restores defaults")
    end)

    Add("Group rule sections show headings and empty states across include and exclude changes", function()
        local suffix = this.constants.RULE_PATTERN_EXCLUSION_SUFFIX
        local include = controls["InventoryCompanion_GroupRuleSection_1"]
        local exclude = controls["InventoryCompanion_GroupRuleSection_2"]
        assert(not include.hidden and not exclude.hidden)
        Equal(GetControl(include, "Title"):GetText(), "Inclusions")
        Equal(GetControl(exclude, "Title"):GetText(), "Exclusions")
        Equal(GetControl(include, "Explanation"):GetText(),
            "Any item matching ANY rule below can be included in this group, unless an exclusion rule applies.")
        Equal(GetControl(exclude, "Explanation"):GetText(),
            "Any item matching ANY rule below will not be included in this group.")
        assert(GetControl(include, "None").hidden and not GetControl(exclude, "None").hidden)

        this.UpdateRulePatterns("default", { "a" .. suffix, "b", "c" })
        this.RefreshGroupsEditor()

        Equal(Pattern(1):GetText(), "b", "First include appears at the top")
        Equal(Pattern(2):GetText(), "c", "Second include appears before exclusions")
        assert(PatternKind(1).color[2] == 0.8, "Top row is an include")
        Equal(Pattern(3):GetText(), "a", "Excluded pattern appears at the bottom")
        Equal(PatternKind(3).color[1], 1.0, "Bottom row is an exclusion")

        assert(GetControl(include, "None").hidden and GetControl(exclude, "None").hidden)
        Equal(exclude.anchor.y, include.height + 72, "Exclusion heading follows the include rows")
        Equal(controls["InventoryCompanion_PatternEditRow_3"].anchor.y, exclude.anchor.y + exclude.height,
            "Exclude row follows the heading")

        Click(PatternKindButton(1))
        Equal(Pattern(1):GetText(), "c", "Toggled row moves below the remaining include")
        Equal(PatternKind(1).color[2], 0.8, "First row remains an include")
        Equal(Pattern(3):GetText(), "b", "Toggled pattern moves to the exclusion section")
        Equal(PatternKind(3).color[1], 1.0, "Moved row shows its new kind")
        Equal(exclude.anchor.y, include.height + 36, "Heading moves with the include/exclude boundary")
        Equal(controls["InventoryCompanion_PatternEditRow_2"].anchor.y, exclude.anchor.y + exclude.height,
            "Exclusions are repositioned immediately after the heading")

        Click(PatternKindButton(1))
        assert(not GetControl(include, "None").hidden and not exclude.hidden,
            "Empty inclusions and the exclusions heading remain visible")
        this.UpdateRulePatterns("default", {})
        this.RefreshGroupsEditor()
        assert(not GetControl(include, "None").hidden and not GetControl(exclude, "None").hidden,
            "Both empty sections show None")
        Equal(exclude.anchor.y, include.height, "Empty exclusion section follows empty inclusion section")
        local scroll = Right("PatternScrollContainer")
        Equal(GetControl(scroll, "ScrollChild").height, include.height + exclude.height,
            "Scroll content includes both empty sections")
        assert(scroll.scrollUpdated, "Scroll bar is updated after layout changes")
        Click(Right("BtnAddFilter"))
        assert(GetControl(include, "None").hidden, "A filter draft occupies the inclusion section")
        Click(GetControl(FilterRow(1), "BtnKind"))
        assert(not GetControl(include, "None").hidden and GetControl(exclude, "None").hidden,
            "An exclusion filter draft occupies the exclusion section")
    end)

    Add("Group editor pattern add and delete reconcile deltas", function()
        Click(Right("BtnAddRule"))
        local edit = Pattern(1)
        Equal(edit:GetText(), "", "Added blank sorts first after explicit list rebuild")
        edit:SetText("d")
        edit:LoseFocus()
        Equal(this.accountWide.trackedRules.default.addedPatterns[1], "d", "Added pattern saved")
        Click(GetControl(controls["InventoryCompanion_PatternEditRow_2"], "BtnDelete"))
        Equal(this.accountWide.trackedRules.default.removedPatterns[1], "a", "Deleting baseline records removal")
    end)

    Add("Group editor reset preserves display settings and hidden state", function()
        local original = this.GetRuntimeRules()
        Click(Action("BtnHide"))
        Equal(this.GetActiveTrackedRules().default, nil, "Hide excludes group")
        assert(this.GetRuntimeRules() ~= original, "Hide invalidates")
        Equal(Action("BtnHide"):GetText(), "Unhide Group", "Hidden group offers Unhide")
        Click(Action("BtnHide"))
        assert(this.GetActiveTrackedRules().default, "Unhide restores group")
        Equal(this.accountWide.trackedRules.default, nil, "Default unhidden state pruned")
        this.UpdateRuleFlag("default", "notify", true)
        this.UpdateRuleFlag("default", "isHidden", true)
        this.RefreshGroupsEditor()
        Equal(Action("BtnReset").hidden, true, "Display-only overrides do not offer Reset")
        this.UpdateRuleProperty("default", "displayName", "Renamed")
        this.UpdateRulePatterns("default", {})
        this.RefreshGroupsEditor()
        Click(Action("BtnReset"))
        Equal(this.accountWide.trackedRules.default.displayName, nil, "Reset clears custom name")
        Equal(this.GetRuntimeRules().default.display.notify, true, "Reset preserves notify flag")
        Equal(this.GetRuntimeRules().default.display.isHidden, true, "Reset preserves hidden state")
        Equal(#this.GetRuntimeRules().default.patterns, 3, "Reset restores patterns")
        Equal(Action("BtnReset").hidden, true, "Reset hides once only display overrides remain")
        Equal(Action("BtnHide"):GetText(), "Unhide Group", "Hidden group stays hidden after reset")
    end)

    Add("Group editor creates and deletes sparse custom groups", function()
        local originalClock = GetGameTimeMilliseconds
        GetGameTimeMilliseconds = function() return 100 end
        local bar = GetControl(InventoryCompanion_GroupsWindow, "TopActionBar")
        local disabled, find = GetControl(bar, "FilterTransferDisabled"), GetControl(bar, "FindBox")
        disabled.toggle(disabled, false)
        find:SetText("does not match")
        find.handlers.OnTextChanged(find)
        Click(GetControl(bar, "BtnNewGroup"))
        local saved = this.accountWide.trackedRules.custom_100
        assert(saved, "New group is saved")
        assert(find.text == "" and not InventoryCompanion_GroupsWindowRightPane.hidden,
            "New OFF group must remain visible and editable when filters excluded it")
        Equal(saved.displayName, "New Group", "New group gets a name")
        Equal(saved.patterns, nil, "New group does not persist an empty pattern list")
        Equal(saved.display, nil, "New group does not persist default flags")
        assert(this.GetRuntimeRules().custom_100, "New group is cached")
        Click(Action("BtnHide"))
        Equal(this.GetActiveTrackedRules().custom_100, nil, "Custom hide invalidates")
        Click(Action("BtnHide"))
        assert(this.GetActiveTrackedRules().custom_100, "Custom unhide invalidates")
        Click(Action("BtnDelete"))
        Equal(this.accountWide.trackedRules.custom_100, nil, "Delete removes saved group")
        Equal(this.GetRuntimeRules().custom_100, nil, "Delete removes cached group")
        GetGameTimeMilliseconds = originalClock
    end)

    Add("Group editor hides all rules for the special group, and shows them again after it", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.preLoadedRulesets.miscellaneous = {
            displayName = "Miscellaneous", patterns = {},
            display = { show = true, notify = false, bank = false, group = true, isExpanded = true, isHidden = false },
        }
        this.InvalidateRuleCache()
        this.UpdateRuleMarkerConditions("default", { include = { 1 }, exclude = {} })
        this.RefreshGroupsEditor()
        local function Select(name)
            for _, control in pairs(controls) do
                if control.handlers.OnMouseDown and control.children.Name and control.children.Name.text == name then
                    return control.handlers.OnMouseDown(control)
                end
            end
            error("Group is not in the list: " .. name)
        end
        local function CheckHidden(hidden)
            for _, name in ipairs({ "PatternScrollContainer", "BtnAddRule", "BtnAddMarker", "BtnAddFilter" }) do
                Equal(Right(name).hidden, hidden, name)
            end
            Equal(controls.InventoryCompanion_PatternEditRow_1.hidden, hidden, "Pattern row")
            Equal(MarkerRow(1).hidden, hidden, "Marker row")
            Equal(controls.InventoryCompanion_GroupRuleSection_1.hidden, hidden, "Heading")
            Equal(Right("DescriptionLabel").hidden, not hidden, "Description")
        end
        Select("Default")
        CheckHidden(false)
        Select("Miscellaneous")
        CheckHidden(true)
        Equal(Right("GroupTitleLabel").text, "Group Name: Miscellaneous (Special Group)", "Title of the special group")
        Select("Default")
        CheckHidden(false)
    end)

    Add("Group editor title counts patterns, markers and filters, with those not saved yet", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.UpdateRuleMarkerConditions("default", { include = { 1 }, exclude = { 2 } })
        this.RefreshGroupsEditor()
        Equal(Right("GroupTitleLabel").text, "Group Name: Default (5 patterns/rules)", "Patterns and markers")
        Click(Right("BtnAddMarker"))
        Click(Right("BtnAddFilter"))
        Equal(Right("GroupTitleLabel").text, "Group Name: Default (7 patterns/rules)", "With drafts")
    end)

    Add("Group editor tells once that marker names are missing, until they have been there again", function()
        this.accountWide.fcoIntegrationState = "enabled"
        local getChoices, userError, messages = this.FCOItemSaver.GetAvailableMarkerChoices, LibTimsUtilities.Messages.UserError, 0
        LibTimsUtilities.Messages.UserError = function() messages = messages + 1 end
        local ok, err = pcall(function()
            this.RefreshGroupsEditor()
            for round = 1, 2 do
                this.FCOItemSaver.GetAvailableMarkerChoices = function() return nil, "synthetic reason" end
                this.RefreshGroupsEditor()
                this.RefreshGroupsEditor()
                Equal(messages, round, "Messages in round " .. round)
                this.FCOItemSaver.GetAvailableMarkerChoices = getChoices
                this.RefreshGroupsEditor()
            end
        end)
        LibTimsUtilities.Messages.UserError = userError
        assert(ok, err)
    end)

    -- Two groups, with what the boxes of the first one do after the player has clicked the second.
    local function LeaveDefaultGroup()
        this.CreateCustomRule("other", "Other")
        this.UpdateRulePatterns("other", { "x" })
        this.RefreshGroupsEditor()
        Click(controls["InventoryCompanion_GroupRow_1"])
        Equal(Pattern(1):GetText(), "a", "The first group is shown")
        local handlers = Pattern(1).handlers
        local textChanged, focusLost = handlers.OnTextChanged, handlers.OnFocusLost
        Click(controls["InventoryCompanion_GroupRow_2"])
        Equal(Pattern(1):GetText(), "x", "The second group is shown")
        return { text = "typed", GetText = function(self) return self.text end }, textChanged, focusLost
    end

    Add("Text typed in a group isn't saved when its box loses the focus after another group was selected", function()
        local box, _, focusLost = LeaveDefaultGroup()
        focusLost(box)
        Equal(this.accountWide.trackedRules.default, nil, "The group that was left stays as it was")
        Equal(this.GetRuntimeRules().other.patterns[1], "x", "So does the selected one")
    end)

    Add("Text typed in a group that is no longer selected isn't kept, and leaves the selected group's text alone", function()
        local box, textChanged = LeaveDefaultGroup()
        local edit = Pattern(1)
        edit:SetText("unsaved")
        edit.handlers.OnTextChanged(edit)
        textChanged(box)
        this.RefreshGroupsEditor()
        Equal(Pattern(1):GetText(), "unsaved", "The selected group keeps its own text")
        textChanged(box)
        Click(controls["InventoryCompanion_GroupRow_1"])
        Equal(Pattern(1):GetText(), "a", "The group that was left shows what is saved")
    end)

    Add("Unsaved pattern text in the account's list doesn't show up in the character's list", function()
        local edit = Pattern(1)
        edit:SetText("unsaved")
        edit.handlers.OnTextChanged(edit)
        this.character.useCharacterItemList = true
        this.InvalidateRuleCache()
        this.RefreshGroupsEditor()
        Equal(Pattern(1):GetText(), "a", "The character's list shows its own pattern")
    end)

    Add("An unfinished filter goes when the player undoes the changes", function()
        this.accountWide.fcoIntegrationState = "enabled"
        this.RefreshTrackedItemsEditor, this.RefreshAutoCategoryEditor = function() end, function() end
        this.EndEditorVisit(InventoryCompanion_GroupsWindow)
        this.RefreshGroupsEditor()
        local edit = Pattern(1)
        edit:SetText("changed")
        edit:LoseFocus()
        Click(Right("BtnAddFilter"))
        Equal(FilterRow(1).hidden, false, "The unfinished filter is shown")
        Click(GetControl(InventoryCompanion_GroupsWindow, "BtnUndo"))
        Equal(this.GetRuntimeRules().default.patterns[1], "a", "The change is undone")
        Equal(FilterRow(1).hidden, true, "The unfinished filter is gone")
    end)

    Add("Unsaved pattern text is gone when the groups window opens again", function()
        local edit = Pattern(1)
        edit:SetText("unsaved")
        edit.handlers.OnTextChanged(edit)
        local updateLayout = this.UpdateEditorLayout
        this.UpdateEditorLayout = function() end
        InventoryCompanion_GroupsWindow.handlers.OnEffectivelyHidden()
        InventoryCompanion_GroupsWindow.handlers.OnEffectivelyShown()
        this.UpdateEditorLayout = updateLayout
        Equal(Pattern(1):GetText(), "a", "The window shows what is saved")
    end)

    Add("Missing maintained editor functions and controls fail at their use", function()
        local refresh = this.RefreshItemTrackerPanel
        this.RefreshItemTrackerPanel = nil
        local ok, err = pcall(function() Click(Action("BtnHide")) end)
        this.RefreshItemTrackerPanel = refresh
        assert(not ok and tostring(err):find("RefreshItemTrackerPanel", 1, true), "Missing required refresh must throw")
        local getControl = GetControl
        GetControl = function(parent, name)
            if parent == InventoryCompanion_GroupsWindowLeftPane and name == "ScrollChild" then return nil end
            return getControl(parent, name)
        end
        ok, err = pcall(this.RefreshGroupsEditor)
        GetControl = getControl
        assert(not ok and tostring(err):find("ScrollChild", 1, true), "Missing required scroll child must throw")
        ok, err = pcall(dialogs.InventoryCompanion_CONFIRM_RESET_GROUP_DIALOG.buttons[1].callback, { data = {} })
        assert(not ok and tostring(err):find("requires a group ID", 1, true), "Missing internal dialog payload must throw")
    end)

    return tests
end
