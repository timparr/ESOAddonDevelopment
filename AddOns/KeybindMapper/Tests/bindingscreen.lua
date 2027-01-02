-- What the game's own binding screen needs around it: its Lua files run as they are (GameBindingScreen), on stand-ins for the parts below.
for name, text in pairs({ ALREADY_BOUND = "Already bound to <<1>> of <<2>>", WOULD_UNBIND = "This unbinds <<1>>", CANNOT_BIND_TO = "<<1>> is fixed", WOULD_EXCEED_SAVE_LIMIT = "Too many keys",
    PRESS_A_KEY_OR_CLICK = "Press a key for <<1>> of <<2>>", CURRENT_SAVED_BIND_COUNT = "<<1>>/<<2>>", PRIMARY = "Primary", SECONDARY = "Secondary", TERTIARY = "Tertiary", QUATERNARY = "Quaternary" }) do
    ZO_CreateStringId("SI_KEYBINDINGS_" .. name, text)
end
ZO_CreateStringId("SI_KEYBIND_CURRENT_KEYBOARD_LAYOUT", "<<1>>")
local Base = {}
Base.__index = Base
function Base.Subclass(parent) local class = setmetatable({}, parent); class.__index = class; return class end
function Base.New(class, ...) local object = setmetatable({}, class); object:Initialize(...); return object end
ZO_InitializingObject = Base:Subclass()
ZO_InitializingCallbackObject = Base:Subclass()
function ZO_InitializingCallbackObject:RegisterCallback(name, run) self.callbacks = self.callbacks or {}; self.callbacks[#self.callbacks + 1] = { name, run } end
function ZO_InitializingCallbackObject:FireCallbacks(name, ...) for _, item in ipairs(self.callbacks or {}) do if item[1] == name then item[2](...) end end end
ZO_EntryData = { New = function(_, data) return setmetatable({ GetDataSource = function() return data end }, { __index = data }) end }
ZO_SortFilterList = Base:Subclass()
function ZO_SortFilterList:Initialize(control) self.control, self.list = control, control:GetNamedChild("List") end
function ZO_SortFilterList.SetupRow() end
function ZO_SortFilterList:RefreshData()
    self:BuildMasterList(); self:FilterScrollList(); self:SortScrollList(); ZO_ScrollList_Commit(self.list)
end
ZO_Refresh = { New = function()
    local refresh = { groups = {} }
    function refresh:AddRefreshGroup(name, group) self.groups[name] = group end
    function refresh:RefreshAll(name) self.groups[name].isDirty = true end
    function refresh:UpdateRefreshGroups() for _, group in pairs(self.groups) do if group.isDirty and group.IsShown() then group.isDirty = false; group.RefreshAll() end end end
    return refresh
end }
local color = { Colorize = function(_, text) return text end, UnpackRGBA = function() return 1, 1, 1, 1 end }
ZO_NORMAL_TEXT, ZO_ERROR_COLOR, ZO_SELECTED_TEXT = color, color, color
BSTATE_NORMAL, BSTATE_DISABLED, KEYBIND_TEXT_OPTIONS_FULL_NAME, KEYBIND_TEXTURE_OPTIONS_EMBED_MARKUP = 0, 1, 1, 1
function PushActionLayerByName() end
function RemoveActionLayerByName() end
function BlockAutomaticInputModeChange() end
function ZO_Keybindings_DoesKeyMatchAnyModifiers(key, ...) for _, modifier in ipairs({ ... }) do if modifier == key then return true end end return false end
function ZO_Keybindings_ShouldUseIconKeyMarkup() return false end
local function KeyText(...) return KeybindMapper.Keys.FromGame(...) end
function ZO_Keybindings_GetBindingStringFromKeys(...) return KeyText(...) end
function ZO_Keybindings_GetBindingStringFromAction(name, _, _, slot)
    local l, c, a = GetActionIndicesFromName(name)
    return KeybindMapper and KeyText(GetActionBindingInfo(l, c, a, slot)) or ""
end
function ZO_ShallowTableCopy(source) local copy = {}; for key, value in pairs(source) do copy[key] = value end; return copy end
function IsKeyCodeChordKey() return false end
ZO_Dialogs_RegisterCustomDialog = function(name, info) Game.dialogs = { [name] = info } end
function ZO_Dialogs_ShowDialog(name, data) Game.dialogs[name].setup(nil, data) end

local function Plain(text) return setmetatable({ text = text or "" }, { __index = {
    SetText = function(self, value) self.text = value end, SetHidden = function(self, hidden) self.hidden = hidden end, SetEnabled = function(self, on) self.enabled = on end, SetFont = function() end } }) end
-- The row of the game's XML
Game.templates.ZO_KeybindingListRow = function(row)
    row.actionLabel = Game.CreateControl(nil, row, CT_LABEL)
    row.actionLabel:SetDimensions(260, 29); row.actionLabel:SetAnchor(TOPLEFT, row, TOPLEFT, 5, 0)
    row.bindingButtons = {}
    for slot = 1, 4 do
        local button = Game.CreateControl(nil, row, CT_LABEL)
        button:SetDimensions(300, 35); button:SetAnchor(TOPLEFT, row.bindingButtons[slot - 1] or row.actionLabel, TOPRIGHT, slot > 1 and 5 or 0, 0)
        rawset(button, "SetState", function() end)
        rawset(button, "GetNamedChild", function() return Plain() end)
        row.bindingButtons[slot] = button
    end
end
function Game.MakeBindingScreen()
    local screen = Game.CreateControl("ZO_Keybindings", GuiRoot, CT_CONTROL)
    screen:SetDimensions(1665, 750); screen:SetAnchor(LEFT, GuiRoot, LEFT, 230, 20)
    rawset(screen, "RegisterForEvent", function() end)
    screen.hidden = true
    for _, name in ipairs({ "PrimaryKeyHeader", "SecondaryKeyHeader", "TertiaryKeyHeader", "QuaternaryKeyHeader", "CurrentKeyboardLayout", "CurrentBindingsSaved" }) do
        local label = Game.CreateControl("ZO_Keybindings" .. name, screen, CT_LABEL)
        if not name:find("^Current") then label:SetAnchor(TOPLEFT, screen, TOPLEFT, 345, 38) end
        label:SetDimensions(306, 24); label:SetText(name:gsub("KeyHeader", "") .. "")
        if name:find("^Current") then label:SetAnchor(TOPLEFT, screen, TOPLEFT, 1400, 715) end
    end
    for index, name in ipairs({ "LoadKeyboardDefaults", "LoadGamepadDefaults" }) do
        local button = Game.CreateControl("ZO_Keybindings" .. name, screen, CT_LABEL)
        button:SetAnchor(TOPLEFT, screen, TOPLEFT, 80 + (index - 1) * 230, 712); button:SetDimensions(215, 28); button:SetText(name)
    end
    local list = WINDOW_MANAGER:CreateControlFromVirtual("ZO_KeybindingsList", screen, "ZO_ScrollList")
    list:SetAnchor(TOPLEFT, screen, TOPLEFT, 80, 70); list:SetAnchor(BOTTOMRIGHT, screen, BOTTOMRIGHT, -80, -50)
    for _, run in ipairs(GameBindingScreen) do run() end
    KEYBINDINGS_MANAGER:InitializeKeybindData()
    ZO_Keybindings_OnInitialize(screen)
    local dialog = { instructionsLabel = Plain(), overwriteWarning1 = Plain(), overwriteWarning2 = Plain(), currentBindLabel = Plain(), bindButton = Plain(), unbindButton = Plain(),
        setDefaultButton = Plain(), cancelButton = Plain() }
    ZO_BindKeyDialog_OnInitialized(dialog)
    BIND_KEY_DIALOG = dialog.owner
end
-- Opens the game's box for a slot of an action, as a click in its list does
function Game.OpenBox(name, slot)
    local l, c, a = GetActionIndicesFromName(name)
    for _, layer in ipairs(KEYBINDINGS_MANAGER:GetKeybindData()) do for _, category in ipairs(layer.categories) do for _, action in ipairs(category.actions) do
        if action.layerIndex == l and action.categoryIndex == c and action.actionIndex == a then
            local data = ZO_ShallowTableCopy(action:GetDataSource())
            data.bindingIndex = slot
            ZO_Dialogs_ShowDialog("BINDINGS", data)
            return BIND_KEY_DIALOG, BIND_KEY_DIALOG.control
        end
    end end end
    error("Not in the list: " .. name)
end
