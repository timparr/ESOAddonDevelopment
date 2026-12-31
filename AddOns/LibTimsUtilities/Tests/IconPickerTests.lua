LibTimsUtilities = {}

local colorPickerCallback
local lastColorPickerColor
local scrollRefreshes = 0
local cameraUIMode = false

local function MakeControl(name)
    local control = { name = name, children = {}, handlers = {}, hidden = false }
    function control:GetNamedChild(childName)
        if not self.children[childName] then
            self.children[childName] = MakeControl(self.name .. childName)
        end
        return self.children[childName]
    end
    function control:SetHidden(hidden)
        local changed = self.hidden ~= hidden
        self.hidden = hidden
        if changed and hidden and self.handlers.OnHide then self.handlers.OnHide(self) end
    end
    function control:IsHidden() return self.hidden end
    function control:IsControlHidden() return self.hidden end
    function control:SetHandler(event, handler) self.handlers[event] = handler end
    function control:SetColor(r, g, b, a) self.color = { r, g, b, a } end
    function control:SetTexture(texture) self.texture = texture end
    function control:SetTextureCoords(...) self.textureCoords = { ... } end
    function control:SetText(text) self.text = text end
    function control:SetEnabled(enabled) self.enabled = enabled end
    function control:ClearAnchors() end
    function control:SetAnchor(...) self.anchor = { ... } end
    function control:SetWidth(width) self.width = width end
    function control:SetHeight(height) self.height = height end
    function control:SetDimensions(width, height) self.width, self.height = width, height end
    function control:GetLeft() return self.left or 0 end
    function control:GetTop() return self.top or 0 end
    function control:GetWidth() return self.width or 860 end
    function control:GetHeight() return self.height or 800 end
    function control:BringWindowToTop() self.broughtToTop = true end
    return control
end

LibTimsUtilities_IconPickerWindow = MakeControl("LibTimsUtilities_IconPickerWindow")
LibTimsUtilities_IconPickerCursorLock = MakeControl("LibTimsUtilities_IconPickerCursorLock")
LibTimsUtilities_IconPickerWindow.hidden = true
LibTimsUtilities_IconPickerCursorLock.hidden = true
LibTimsUtilities_GroupsWindow = MakeControl("LibTimsUtilities_GroupsWindow")
GuiRoot = MakeControl("GuiRoot")
TOPLEVEL_LOCKS_UI_MODE = true
SCENE_MANAGER = { registered = {}, shown = 0 }
function SCENE_MANAGER:RegisterTopLevel(control, locksUIMode)
    control.locksUIMode = locksUIMode
    self.registered[control] = true
end
function SCENE_MANAGER:ShowTopLevel(control)
    assert(self.registered[control])
    if control:IsControlHidden() then
        control:SetHidden(false)
        self.shown = self.shown + 1
        cameraUIMode = true
    end
end
function SCENE_MANAGER:HideTopLevel(control)
    assert(self.registered[control])
    if not control:IsControlHidden() then
        control:SetHidden(true)
        self.shown = self.shown - 1
        if self.shown == 0 then cameraUIMode = false end
    end
end
function SCENE_MANAGER:IsInUIMode() return cameraUIMode end
function SCENE_MANAGER:SetInUIMode(value) cameraUIMode = value end
function SCENE_MANAGER:ShowBaseScene() editorOpen = false end
-- The rules of the game's ingamescenemanager.lua for a lock, Escape and the cursor key.
function SCENE_MANAGER:IsLockedInUIMode()
    for control in pairs(self.registered) do
        if control.locksUIMode and not control:IsControlHidden() then return true end
    end
    return false
end
function SCENE_MANAGER:HideTopLevels()
    for control in pairs(self.registered) do self:HideTopLevel(control) end
end
function PressEscape(openDialog)
    if openDialog and not openDialog:IsControlHidden() then
        SCENE_MANAGER:HideTopLevel(openDialog)
        return
    end
    if SCENE_MANAGER:IsLockedInUIMode() then return end
    SCENE_MANAGER:HideTopLevels()
    SCENE_MANAGER:ShowBaseScene()
end
function PressCursorKey()
    if SCENE_MANAGER:IsLockedInUIMode() then return end
    cameraUIMode = false
    SCENE_MANAGER:HideTopLevels()
    SCENE_MANAGER:ShowBaseScene()
end
function CreateControlFromVirtual(prefix, parent, template, index)
    local control = MakeControl(prefix .. index)
    parent.children[prefix .. index] = control
    return control
end
function ZO_Scroll_UpdateScrollBar() scrollRefreshes = scrollRefreshes + 1 end
function ZO_Scroll_ResetToTop(control) control.resetCount = (control.resetCount or 0) + 1 end
COLOR_PICKER = {
    Show = function(self, callback, r, g, b, a, title)
        assert(self == COLOR_PICKER and type(callback) == "function")
        lastColorPickerColor = { r = r, g = g, b = b, a = a, title = title }
        colorPickerCallback = callback
    end,
}

loadstring(IconPickerCatalogSource, "Tracking\\IconPickerCatalog.lua")()
loadstring(IconTextureBoundsSource, "Tracking\\IconTextureBounds.lua")()
loadstring(IconPickerSource, "Tracking\\IconPicker.lua")()

function GetIconPickerTests()
    local tests = {}
    local function AddTest(name, run)
        tests[#tests + 1] = { name = name, run = run }
    end

    local function FindIcon(path)
        local child = LibTimsUtilities_IconPickerWindow:GetNamedChild("ScrollContainer"):GetNamedChild("ScrollChild")
        for _, button in pairs(child.children) do
            if button.iconPath and not button:IsHidden() and button.iconPath:lower() == path:lower() then
                return button
            end
        end
        error("Visible icon not found: " .. path)
    end
    local function SelectCategory(name)
        local container = LibTimsUtilities_IconPickerWindow:GetNamedChild("Categories")
        for _, button in pairs(container.children) do
            if button.text == name then
                button.handlers.OnClicked()
                return button
            end
        end
        error("Category not found: " .. name)
    end

    AddTest("icon picker catalog exposes unique paths without exposing its table", function()
        local icons = LibTimsUtilities.IconPicker.GetIcons()
        local unique = {}
        for _, path in ipairs(icons) do
            assert(not unique[path:lower()], "Duplicate icon path: " .. path)
            unique[path:lower()] = true
        end
        local first = icons[1]
        icons[1] = "changed"
        assert(LibTimsUtilities.IconPicker.GetIcons()[1] == first, "Callers must not mutate the catalog")
    end)

    AddTest("icon picker categories filter and preserve shared selections and colors", function()
        local picker = LibTimsUtilities.IconPicker
        local window = LibTimsUtilities_IconPickerWindow
        local selected
        local fishing = "esoui/art/fishing/bait_emptyslot.dds"
        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", fishing:upper(), { 0.1, 0.2, 0.3, 1 }, function(icon, color)
            selected = { icon, color }
        end)
        local categories = window:GetNamedChild("Categories")
        assert(categories.children.LibTimsUtilities_IconPickerCategory1.text == "All")
        assert(not categories.children.LibTimsUtilities_IconPickerCategory1:GetNamedChild("Selection"):IsHidden())
        local child = window:GetNamedChild("ScrollContainer"):GetNamedChild("ScrollChild")
        for index, category in ipairs(LibTimsUtilities.IconPickerCategories) do
            assert(categories.children["LibTimsUtilities_IconPickerCategory" .. (index + 1)].text == category.name)
            assert(child.children["LibTimsUtilities_IconPickerHeading" .. index].text == category.name)
            if index > 1 then
                assert(LibTimsUtilities.IconPickerCategories[index - 1].name < category.name)
            end
        end
        assert(not FindIcon(fishing):GetNamedChild("Selection"):IsHidden(), "Selection comparison ignores case")
        local selectedCopies = 0
        for _, button in pairs(child.children) do
            if button.iconPath == fishing and not button:IsHidden()
                and not button:GetNamedChild("Selection"):IsHidden() then
                selectedCopies = selectedCopies + 1
            end
        end
        assert(selectedCopies == 2, "All must show and highlight the icon in both of its categories")
        SelectCategory("Crafting")
        assert(not FindIcon(fishing):GetNamedChild("Selection"):IsHidden())
        assert(FindIcon(fishing):GetNamedChild("Icon").color[1] == 0.1)
        assert(child.children.LibTimsUtilities_IconPickerHeading1:IsHidden())
        assert(not pcall(function() FindIcon("esoui/art/bank/bank_tabicon_deposit_up.dds") end))
        SelectCategory("Services")
        FindIcon("esoui/art/bank/bank_tabicon_deposit_up.dds").handlers.OnClicked()
        SelectCategory("Currency and Trading")
        assert(not FindIcon("esoui/art/bank/bank_tabicon_deposit_up.dds"):GetNamedChild("Selection"):IsHidden())
        picker.Confirm()
        assert(selected[1] == "esoui/art/bank/bank_tabicon_deposit_up.dds" and selected[2][1] == 0.1)
        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", nil, nil, function() end)
        assert(not categories.children.LibTimsUtilities_IconPickerCategory1:GetNamedChild("Selection"):IsHidden())
        picker.Cancel()
    end)

    AddTest("icon picker retains a removed catalog icon during color-only editing", function()
        local picker = LibTimsUtilities.IconPicker
        local oldPath = "EsoUI/Art/Currency/currency_gold.dds"
        local selected
        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", oldPath, nil, function(icon, color) selected = { icon, color } end)
        SelectCategory("Crafting")
        LibTimsUtilities_IconPickerWindow:GetNamedChild("BtnColor").handlers.OnClicked()
        colorPickerCallback(0.2, 0.3, 0.4, 1)
        picker.Confirm()
        assert(selected[1] == oldPath and selected[2][1] == 0.2)
    end)

    AddTest("color dialog leaves cursor mode on until the picker closes", function()
        local picker = LibTimsUtilities.IconPicker
        local button = LibTimsUtilities_IconPickerWindow:GetNamedChild("BtnColor")
        local dialog = MakeControl("ColorDialog")
        dialog.hidden = true
        SCENE_MANAGER:RegisterTopLevel(dialog, TOPLEVEL_LOCKS_UI_MODE)
        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "First.dds", nil, function() end)
        assert(cameraUIMode and SCENE_MANAGER.shown == 1)
        button.handlers.OnClicked()
        SCENE_MANAGER:ShowTopLevel(dialog)
        colorPickerCallback(0.2, 0.3, 0.4, 1)
        SCENE_MANAGER:HideTopLevel(dialog)
        assert(cameraUIMode and SCENE_MANAGER.shown == 1)

        button.handlers.OnClicked()
        SCENE_MANAGER:ShowTopLevel(dialog)
        colorPickerCallback(0.2, 0.3, 0.4, 1)
        SCENE_MANAGER:HideTopLevel(dialog)
        assert(cameraUIMode and SCENE_MANAGER.shown == 1)

        button.handlers.OnClicked()
        local staleCallback = colorPickerCallback
        SCENE_MANAGER:ShowTopLevel(dialog)
        picker.Cancel()
        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "Second.dds", nil, function() end)
        staleCallback(0.2, 0.3, 0.4, 1)
        SCENE_MANAGER:HideTopLevel(dialog)
        assert(cameraUIMode and SCENE_MANAGER.shown == 1)
        picker.Cancel()
        assert(not cameraUIMode and SCENE_MANAGER.shown == 0)
        local cancelled = 0
        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "Third.dds", nil,
            function() end, function() cancelled = cancelled + 1 end)
        SCENE_MANAGER:HideTopLevel(LibTimsUtilities_IconPickerCursorLock)
        assert(not picker.IsOpen() and cancelled == 1 and SCENE_MANAGER.shown == 0)
    end)

    if HasSharedHelpers then
        for name, press in pairs({ Escape = PressEscape, ["the cursor key"] = PressCursorKey }) do
            AddTest(name .. " closes the icon picker and the editor, and cancels once", function()
                local picker = LibTimsUtilities.IconPicker
                local confirmed, cancelled = 0, 0
                editorOpen = true
                picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "First.dds", nil,
                    function() confirmed = confirmed + 1 end, function() cancelled = cancelled + 1 end)
                press()
                local closed = not picker.IsOpen() and LibTimsUtilities_IconPickerWindow:IsControlHidden()
                picker.Cancel()
                assert(closed, "The picker stayed open")
                assert(not editorOpen and cancelled == 1 and confirmed == 0 and SCENE_MANAGER.shown == 0)
            end)
        end

        AddTest("Escape in the colour window leaves the picker open with the cursor", function()
            local picker = LibTimsUtilities.IconPicker
            local dialog = MakeControl("ColorDialogEscape")
            dialog.hidden = true
            SCENE_MANAGER:RegisterTopLevel(dialog, TOPLEVEL_LOCKS_UI_MODE)
            editorOpen = true
            picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "First.dds", nil, function() end)
            LibTimsUtilities_IconPickerWindow:GetNamedChild("BtnColor").handlers.OnClicked()
            SCENE_MANAGER:ShowTopLevel(dialog)
            PressEscape(dialog)
            assert(picker.IsOpen() and editorOpen and cameraUIMode and SCENE_MANAGER.shown == 1)
            PressEscape(dialog)
            assert(not picker.IsOpen() and not editorOpen and SCENE_MANAGER.shown == 0)
        end)
    end

    AddTest("icon picker opens at Groups using screen-relative coordinates for dragging", function()
        local groups = LibTimsUtilities_GroupsWindow
        local oldLeft, oldTop = groups.left, groups.top
        groups.left, groups.top = 530, 140
        LibTimsUtilities.IconPicker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", nil, nil, function() end)
        local anchor = LibTimsUtilities_IconPickerWindow.anchor
        assert(anchor[2] == GuiRoot, "Dragging must not add the Groups window offset twice")
        assert(anchor[4] == 530 and anchor[5] == 140, "Opening must preserve the Groups position")
        LibTimsUtilities.IconPicker.Cancel()
        groups.left, groups.top = oldLeft, oldTop
    end)

    AddTest("resetting the draft color previews white and preserves cancellation", function()
        local picker = LibTimsUtilities.IconPicker
        local window = LibTimsUtilities_IconPickerWindow
        local result
        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "Selected.dds", { 0.1, 0.2, 0.3, 0.4 }, function(icon, color)
            result = { icon = icon, color = color }
        end)
        window:GetNamedChild("BtnResetColor").handlers.OnClicked()
        assert(window:GetNamedChild("PreviewIcon").color[1] == 1
            and window:GetNamedChild("PreviewIcon").color[4] == 1)
        picker.Confirm()
        assert(result.icon == "Selected.dds" and result.color == nil)
        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "Selected.dds", { 0.1, 0.2, 0.3, 0.4 }, function()
            error("A cancelled reset must not be confirmed")
        end)
        window:GetNamedChild("BtnResetColor").handlers.OnClicked()
        picker.Cancel()
    end)

    AddTest("FCO default marker textures can be selected without FCO ItemSaver", function()
        local selected
        LibTimsUtilities.IconPicker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", nil, nil, function(icon) selected = icon end)
        FindIcon("esoui/art/tradinghouse/tradinghouse_sell_tabicon_disabled.dds").handlers.OnClicked()
        LibTimsUtilities.IconPicker.Confirm()
        assert(selected:lower() == "esoui/art/tradinghouse/tradinghouse_sell_tabicon_disabled.dds")
    end)

    AddTest("icon picker selects coin bag and keeps its visible bounds in the preview", function()
        local selected
        LibTimsUtilities.IconPicker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", nil, nil, function(icon) selected = icon end)
        local window = LibTimsUtilities_IconPickerWindow
        FindIcon("esoui/art/icons/item_generic_coinbag.dds").handlers.OnClicked()
        local preview = window:GetNamedChild("PreviewIcon")
        assert(preview.texture:lower() == "esoui/art/icons/item_generic_coinbag.dds")
        local coords = preview.textureCoords
        assert(coords[1] <= 5 / 64 and coords[2] >= 56 / 64
            and coords[3] <= 3 / 64 and coords[4] >= 61 / 64)
        assert(coords[2] - coords[1] < 1 and coords[4] - coords[3] < 1)
        LibTimsUtilities.IconPicker.Confirm()
        assert(selected:lower() == "esoui/art/icons/item_generic_coinbag.dds")
    end)

    AddTest("summary texture normalization preserves bounds and resets reused controls", function()
        local control = MakeControl("icon")
        local picker = LibTimsUtilities.IconPicker
        picker.SetSummaryTexture(control, "EsoUI/Art/Armory/BuildIcons/buildIcon_1.dds")
        local coords = control.textureCoords
        assert(coords[1] <= 5 / 64 and coords[2] >= 55 / 64
            and coords[3] <= 5 / 64 and coords[4] >= 59 / 64)
        assert(coords[2] - coords[1] < 1 and coords[4] - coords[3] < 1)
        picker.SetSummaryTexture(control, "EsoUI/Art/Currency/currency_gold_64.dds")
        assert(control.textureCoords[2] - control.textureCoords[1] < 0.8)
        picker.SetSummaryTexture(control, "EsoUI/Art/Inventory/inventory_stolenitem_icon.dds")
        assert(control.textureCoords[1] == 2 / 64 and control.textureCoords[2] == 62 / 64,
            "Stolen artwork must touch both horizontal edges")
        picker.SetSummaryTexture(control, "OtherAddon/Custom.dds")
        assert(control.textureCoords[1] == 0 and control.textureCoords[2] == 1
            and control.textureCoords[3] == 0 and control.textureCoords[4] == 1)
    end)

    AddTest("bank gold visible size matches the stolen reference without clipping", function()
        local control = MakeControl("bankGold")
        LibTimsUtilities.IconPicker.SetSummaryTexture(control, "esoui/art/bank/bank_tabicon_gold_up.dds")
        local coords = control.textureCoords
        assert(coords[1] <= 8 / 64 and coords[2] >= 54 / 64
            and coords[3] <= 9 / 64 and coords[4] >= 56 / 64, "Visible bank gold must not be clipped")
        local visibleHeight = 20 * (56 - 9) / 64 / (coords[4] - coords[3])
        assert(math.abs(visibleHeight - 20) < 0.01, "Bank gold must touch both vertical edges")
    end)

    AddTest("Summary crops cover the catalog and touch opposite edges with measured visual exceptions", function()
        local picker = LibTimsUtilities.IconPicker
        local boundsByPath = LibTimsUtilities.IconTextureBounds
        local visualBounds = {
            ["buttons/unpinned_normal.dds"] = { 8, 8, 28, 36 },
            ["currency/currency_inspiration_64.dds"] = { 12, 4, 47, 59 },
            ["unitframes/groupicon_leader.dds"] = { 4, 8, 52, 52 },
            ["worldmap/selectedquesthighlight.dds"] = { 15, 18, 51, 50 },
        }
        local control = MakeControl("generatedBounds")
        for _, path in ipairs(picker.GetIcons()) do
            local relative = path:match("^esoui/art/(.+)$")
            assert(boundsByPath[relative], "Missing generated catalog bounds: " .. path)
        end
        for relative, measuredBounds in pairs(boundsByPath) do
            local bounds = visualBounds[relative] or measuredBounds
            picker.SetSummaryTexture(control, "/EsoUI/Art/" .. relative:upper())
            local coords = control.textureCoords
            assert(coords[1] >= 0 and coords[2] <= 1 and coords[3] >= 0 and coords[4] <= 1)
            assert(coords[1] <= bounds[1] / 64 + 0.000001
                and coords[2] >= bounds[3] / 64 - 0.000001
                and coords[3] <= bounds[2] / 64 + 0.000001
                and coords[4] >= bounds[4] / 64 - 0.000001,
                "Generated crop clips visible artwork: " .. relative)
            assert(math.abs((coords[2] - coords[1]) - (coords[4] - coords[3])) < 0.000001,
                "Cropping must preserve the original rendering proportions")
            local longest = math.max(bounds[3] - bounds[1], bounds[4] - bounds[2])
            local visibleSize = 20 * longest / 64 / (coords[2] - coords[1])
            assert(math.abs(visibleSize - 20) < 0.00001,
                "Generated crop must fill the control's longest dimension: " .. relative)
            local touchesX = math.abs(coords[1] - bounds[1] / 64) < 0.000001
                and math.abs(coords[2] - bounds[3] / 64) < 0.000001
            local touchesY = math.abs(coords[3] - bounds[2] / 64) < 0.000001
                and math.abs(coords[4] - bounds[4] / 64) < 0.000001
            assert(touchesX or touchesY, "Artwork must touch two opposite control edges: " .. relative)
        end
        picker.SetSummaryTexture(control, "OtherAddon/CustomIcon.dds")
        assert(control.textureCoords[1] == 0 and control.textureCoords[2] == 1
            and control.textureCoords[3] == 0 and control.textureCoords[4] == 1,
            "Unmeasured external textures must reset to their full UV range")
    end)

    AddTest("icon picker confirms selected icon and color without persisting", function()
        local savedGroup = {
            icon = "EsoUI/Art/Armory/BuildIcons/buildIcon_1.dds",
            iconColor = { 0.1, 0.2, 0.3, 1 },
        }
        local selectedIcon, selectedColor
        local callbacks = 0
        LibTimsUtilities.IconPicker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon",
            savedGroup.icon,
            savedGroup.iconColor,
            function(icon, color)
                callbacks = callbacks + 1
                selectedIcon, selectedColor = icon, color
            end,
            function() error("Confirm must not invoke cancellation") end
        )
        local window = LibTimsUtilities_IconPickerWindow
        local scroll = window:GetNamedChild("ScrollContainer")
        local button = FindIcon("EsoUI/Art/Armory/BuildIcons/buildIcon_1.dds")
        assert(window:IsHidden() == false and window.broughtToTop)
        assert(button:GetNamedChild("Icon").texture:lower() == "esoui/art/armory/buildicons/buildicon_1.dds")
        assert(button:GetNamedChild("Selection"):IsHidden() == false)
        assert(button:GetNamedChild("Icon").color[1] == 0.1)

        FindIcon("EsoUI/Art/Currency/currency_writvoucher_64.dds").handlers.OnClicked()
        assert(window:GetNamedChild("PreviewIcon").texture:lower()
            == "esoui/art/currency/currency_writvoucher_64.dds")
        assert(window:GetNamedChild("BtnConfirm").enabled)
        window:GetNamedChild("BtnColor").handlers.OnClicked()
        assert(lastColorPickerColor.r == 0.1 and lastColorPickerColor.g == 0.2
            and lastColorPickerColor.b == 0.3 and lastColorPickerColor.a == 1
            and lastColorPickerColor.title == "Select Icon Color")
        colorPickerCallback(0.7, 0.4, 0.2, 0.8)
        assert(button:GetNamedChild("Icon").color[1] == 0.7)
        assert(window:GetNamedChild("PreviewIcon").color[4] == 0.8)
        window:GetNamedChild("BtnConfirm").handlers.OnClicked()

        assert(callbacks == 1 and selectedIcon:lower() == "esoui/art/currency/currency_writvoucher_64.dds")
        assert(selectedColor[1] == 0.7 and selectedColor[4] == 0.8)
        assert(savedGroup.icon == "EsoUI/Art/Armory/BuildIcons/buildIcon_1.dds"
            and savedGroup.iconColor[1] == 0.1,
            "The picker must not write group settings")
        assert(window:IsHidden() and scrollRefreshes > 0)
    end)

    AddTest("icon picker preserves icon for color-only edits and cancels drafts", function()
        local selected
        local cancelCount = 0
        LibTimsUtilities.IconPicker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "Custom/external.dds", nil, function(icon, color)
            selected = { icon, color }
        end, function() cancelCount = cancelCount + 1 end)

        local window = LibTimsUtilities_IconPickerWindow
        assert(window:GetNamedChild("PreviewIcon").texture == "Custom/external.dds")
        window:GetNamedChild("BtnColor").handlers.OnClicked()
        colorPickerCallback(0.2, 0.3, 0.4, 1)
        window:GetNamedChild("BtnConfirm").handlers.OnClicked()
        assert(selected[1] == "Custom/external.dds" and selected[2][2] == 0.3)

        LibTimsUtilities.IconPicker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", nil, nil, function()
            error("Cancel must not invoke confirmation")
        end, function() cancelCount = cancelCount + 1 end)
        assert(not window:GetNamedChild("BtnConfirm").enabled)
        FindIcon("esoui/art/armory/buildicons/buildicon_2.dds").handlers.OnClicked()
        assert(window:GetNamedChild("BtnConfirm").enabled)
        window:SetHidden(true)
        assert(cancelCount == 1, "Closing the picker must cancel the draft once")
        assert(window:IsHidden())
        assert(SCENE_MANAGER.shown == 0, "Externally hiding the picker must release its UI-mode lock")
    end)

    AddTest("icon picker rejects malformed initial color and callback contracts", function()
        local picker = LibTimsUtilities.IconPicker
        assert(not pcall(function() picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", nil, { 1, 0, 0 }, function() end) end))
        assert(not pcall(function() picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", nil, { 1, 0, 0, math.huge }, function() end) end))
        assert(not pcall(function() picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", nil, nil, nil) end))
    end)

    AddTest("icon picker ignores late color callbacks after cancel or replacement", function()
        local picker = LibTimsUtilities.IconPicker
        local window = LibTimsUtilities_IconPickerWindow
        local colorButton = window:GetNamedChild("BtnColor")
        local preview = window:GetNamedChild("PreviewIcon")
        local confirmed

        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "First.dds", { 0.1, 0.2, 0.3, 1 }, function()
            error("Cancelled draft must not be confirmed")
        end)
        colorButton.handlers.OnClicked()
        local staleCallback = colorPickerCallback
        picker.Cancel()
        staleCallback(0.9, 0.8, 0.7, 1)

        picker.Open(LibTimsUtilities_GroupsWindow, "Select Group Icon", "Second.dds", { 0.4, 0.5, 0.6, 1 }, function(icon, color)
            confirmed = { icon, color }
        end)
        staleCallback(0.9, 0.8, 0.7, 1)
        assert(preview.color[1] == 0.4 and preview.color[2] == 0.5,
            "A callback from a cancelled draft must not change its replacement")
        colorButton.handlers.OnClicked()
        assert(lastColorPickerColor.r == 0.4 and lastColorPickerColor.g == 0.5)
        colorPickerCallback(0.6, 0.7, 0.8, 1)
        picker.Confirm()
        assert(confirmed[1] == "Second.dds" and confirmed[2][1] == 0.6
            and confirmed[2][2] == 0.7)
        colorPickerCallback(0.1, 0.1, 0.1, 1)
        assert(confirmed[2][1] == 0.6, "Late callbacks must not change a confirmed result")
    end)

    AddTest("shared picker validates anchors and supports sequential consumers", function()
        local picker = LibTimsUtilities.IconPicker
        local window = LibTimsUtilities_IconPickerWindow
        assert(not pcall(picker.Open, nil, "Title", nil, nil, function() end))
        assert(not pcall(picker.Open, {}, "Title", nil, nil, function() end))
        assert(not pcall(picker.Open, { GetLeft = function() return nil end, GetTop = function() return 0 end },
            "Title", nil, nil, function() end))
        assert(not picker.IsOpen())
        local anchor = MakeControl("ConsumerAnchor")
        anchor.left, anchor.top, anchor.hidden = 70, 90, true
        local cancelled = 0
        picker.Open(anchor, "First consumer", nil, nil, function() end, function() cancelled = cancelled + 1 end)
        assert(picker.IsOpen() and window:GetNamedChild("Title").text == "First consumer")
        assert(window.anchor[4] == 70 and window.anchor[5] == 90)
        assert(not pcall(picker.Open, anchor, "Other consumer", nil, nil, function() end))
        window:SetHidden(true)
        assert(not picker.IsOpen() and cancelled == 1)
        assert(SCENE_MANAGER.shown == 0)
        picker.Open(anchor, "Other consumer", nil, nil, function() end)
        assert(window:GetNamedChild("Title").text == "Other consumer")
        picker.Cancel()
    end)

    return tests
end
