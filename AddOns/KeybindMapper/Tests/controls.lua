-- A stand-in for the game's controls: where each one is and what it shows, so that the window can be tested and drawn as a picture.
-- A function that the game's documentation doesn't name for that kind of control raises an error.
CT_CONTROL, CT_LABEL, CT_BACKDROP, CT_TEXTURE, CT_BUTTON, CT_EDITBOX = 0, 1, 2, 3, 4, 5
TOPLEFT, TOP, TOPRIGHT, LEFT, CENTER, RIGHT, BOTTOMLEFT, BOTTOM, BOTTOMRIGHT = 3, 1, 9, 2, 128, 8, 6, 4, 12
TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP, TEXT_ALIGN_BOTTOM = 0, 1, 2, 3, 4
TEXT_WRAP_MODE_ELLIPSIS, DL_CONTROLS, DL_BACKGROUND = 1, 1, 0
MOUSE_BUTTON_INDEX_LEFT, MOUSE_BUTTON_INDEX_RIGHT, MOUSE_BUTTON_INDEX_MIDDLE, MOUSE_BUTTON_INDEX_4, MOUSE_BUTTON_INDEX_5 = 1, 2, 3, 4, 5
function ConvertMouseButtonToKeyCode(button) return ({ KEY_MOUSE_LEFT, KEY_MOUSE_RIGHT, KEY_MOUSE_MIDDLE, KEY_MOUSE_4, KEY_MOUSE_5 })[button] end
Game.heldKeys = {}
function IsShiftKeyDown() return Game.heldKeys.S == true end
function IsControlKeyDown() return Game.heldKeys.C == true end
function IsAltKeyDown() return Game.heldKeys.A == true end
ZO_Object = {}
ZO_Object.__index = ZO_Object
function ZO_Object.New(class) return setmetatable({}, class) end
function ZO_Object.Subclass(parent) local class = setmetatable({}, parent); class.__index = class; return class end

local KIND_NAMES = { [CT_CONTROL] = "Control", [CT_LABEL] = "LabelControl", [CT_BACKDROP] = "BackdropControl", [CT_TEXTURE] = "TextureControl", [CT_BUTTON] = "ButtonControl", [CT_EDITBOX] = "EditControl" }
local PX = { [TOPLEFT] = 0, [LEFT] = 0, [BOTTOMLEFT] = 0, [TOP] = .5, [CENTER] = .5, [BOTTOM] = .5, [TOPRIGHT] = 1, [RIGHT] = 1, [BOTTOMRIGHT] = 1 }
local PY = { [TOPLEFT] = 0, [TOP] = 0, [TOPRIGHT] = 0, [LEFT] = .5, [CENTER] = .5, [RIGHT] = .5, [BOTTOMLEFT] = 1, [BOTTOM] = 1, [BOTTOMRIGHT] = 1 }
local methods = {}
local focus
Game.controls = {}
local function IsAllowed(control, name)
    return not GameControlFunctions or GameControlFunctions[KIND_NAMES[control.kind] .. "." .. name] or GameControlFunctions["Control." .. name]
end
local meta = { __index = function(control, name)
    local method = methods[name]
    if not method then
        if type(name) == "string" and name:find("^%u%l") then error("The stand-in has no " .. name, 2) end
        return nil
    end
    if not IsAllowed(control, name) then error("The game has no " .. name .. " for a " .. KIND_NAMES[control.kind], 2) end
    return method
end }
function Game.Create(...) return Game.CreateControl(...) end
local function Create(name, parent, kind)
    assert(not name or _G[name] == nil or Game.replaceControls, tostring(name) .. " is there already")
    local control = setmetatable({ kind = kind, name = name, parent = parent, children = {}, handlers = {}, anchors = {}, width = 0, height = 0, alpha = 1, scale = 1, level = 0 }, meta)
    if parent then parent.children[#parent.children + 1] = control end
    if name then _G[name] = control; Game.controls[#Game.controls + 1] = name end
    return control
end
for _, field in ipairs({ "Text", "Font", "Alpha", "Scale", "DrawLevel", "DrawLayer", "WrapMode", "MaxLineCount", "HorizontalAlignment", "VerticalAlignment", "MouseEnabled",
    "Texture", "DefaultText", "MaxInputChars", "ResizeToFitDescendents", "Width", "Height" }) do
    local key = field:sub(1, 1):lower() .. field:sub(2)
    methods["Set" .. field] = function(control, value) control[key] = value end
end
function methods:SetText(text)
    assert(type(text) == "string", "SetText wants a text, and got a " .. type(text))
    local isNew = self.text ~= text
    self.text = text
    if self.kind == CT_EDITBOX and isNew and self.handlers.OnTextChanged then self.handlers.OnTextChanged(self) end
end
function methods:GetText() return self.text or "" end
function methods:SetColor(...) self.color = { ... } end
function methods:SetCenterColor(...) self.center = { ... } end
function methods:SetEdgeColor(...) self.edgeColor = { ... } end
function methods:SetEdgeTexture(_, width, height, thickness) self.thickness = thickness end
function methods:SetHidden(isHidden) self.hidden = isHidden end
function methods:IsHidden() return self.hidden == true or (self.parent ~= nil and self.parent:IsHidden()) end
function methods:SetDimensions(width, height) self.width, self.height = width, height end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetScale() return self.scale end
function methods:ClearAnchors() self.anchors = {} end
function methods:SetAnchor(point, relativeTo, relativePoint, x, y)
    assert(#self.anchors < 2, "A third anchor")
    self.anchors[#self.anchors + 1] = { point, relativeTo or self.parent, relativePoint or point, x or 0, y or 0 }
end
function methods:SetHandler(name, run) self.handlers[name] = run end
function methods:GetNamedChild(suffix) return _G[self.name .. suffix] end
function methods:TakeFocus() focus = self; if self.handlers.OnFocusGained then self.handlers.OnFocusGained(self) end end
function methods:LoseFocus() if focus == self then focus = nil end end
function methods:HasFocus() return focus == self end
local function GetSize(control) return tonumber((control.font or ""):match("|(%d+)|")) or 18 end
-- About the width of the game's font
function methods:GetTextWidth() return math.ceil(MeasureText(self.text or "", GetSize(self))) end
function methods:GetTextHeight()
    local lines, line = 0, 0
    for word in (self.text or ""):gmatch("%S+") do
        local width = MeasureText(word .. " ", GetSize(self))
        if line > 0 and line + width > self.width then lines, line = lines + 1, 0 end
        line = line + width
    end
    return math.min(self.maxLineCount or 99, lines + 1) * math.ceil(GetSize(self) * 1.25)
end
function MeasureText(text, size) return #text:gsub("[\128-\191]", "") * size * .46 end

Game.CreateControl = Create
GuiRoot = Create("GuiRoot", nil, CT_CONTROL)
GuiRoot.width, GuiRoot.height = 1920, 1080
InformationTooltip = {}
function InitializeTooltip() end
function SetTooltipText(_, text) assert(type(text) == "string"); Game.tooltip = text end
function ClearTooltip() Game.tooltip = nil end
WINDOW_MANAGER = {
    CreateControl = function(_, name, parent, kind) return Create(name, parent, kind) end,
    CreateControlFromVirtual = function(_, name, parent, template)
        if template == "ZO_DefaultEditForBackdrop" then
            local edit = Create(name, parent, CT_EDITBOX)
            edit:SetAnchor(TOPLEFT, parent, TOPLEFT, 8, 4)
            edit:SetAnchor(BOTTOMRIGHT, parent, BOTTOMRIGHT, -8, -4)
            return edit
        elseif template == "ZO_ScrollContainer" then
            local container = Create(name, parent, CT_CONTROL)
            container.isClipped = true
            local child = Create(name .. "ScrollChild", container, CT_CONTROL)
            child:SetAnchor(TOPLEFT, container, TOPLEFT, 0, 0)
            return container
        elseif template == "ZO_ScrollList" then
            local list = Create(name, parent, CT_CONTROL)
            list.isClipped, list.types, list.data, list.rows, list.offset = true, {}, {}, {}, 0
            return list
        end
        return Create(name, parent, CT_CONTROL)
    end,
    GetFocusControl = function() return focus end,
}

-- The game's list: only the rows in view have a control.
Game.templates = {}
function ZO_ScrollList_AddDataType(list, typeId, template, height, setup) list.types[typeId] = { template = template, height = height, setupCallback = setup, rows = {} } end
function ZO_ScrollList_GetDataTypeTable(list, typeId) return list.types[typeId] end
function ZO_ScrollList_Clear(list) for index = #list.data, 1, -1 do list.data[index] = nil end end
function ZO_ScrollList_GetDataList(list) return list.data end
function ZO_ScrollList_CreateDataEntry(typeId, data) return { typeId = typeId, data = data } end
local function Lay(list)
    local size = Game.GetRect(list)
    for _, row in ipairs(list.rows) do row.hidden = true end
    local y, used = -list.offset, {}
    for _, entry in ipairs(list.data) do
        local kind = list.types[entry.typeId]
        if y + kind.height > 0 and y < size.height then
            used[kind] = (used[kind] or 0) + 1
            local row = kind.rows[used[kind]]
            if not row then
                row = Create(nil, list, kind.template:find("Header") and CT_LABEL or CT_CONTROL)
                row.width, row.height = size.width - 16, kind.height
                if Game.templates[kind.template] then Game.templates[kind.template](row) end
                kind.rows[used[kind]], list.rows[#list.rows + 1] = row, row
            end
            row.hidden, row.anchors = false, { { TOPLEFT, list, TOPLEFT, 0, y } }
            kind.setupCallback(row, entry.data)
        end
        y = y + kind.height
    end
    list.total = y + list.offset
    return size.height
end
function ZO_ScrollList_Commit(list)
    local height = Lay(list)
    local last = math.max(0, list.total - height)
    if list.offset > last then list.offset = last; Lay(list) end
end
function ZO_ScrollList_ResetToTop(list) list.offset = 0; Lay(list) end
function ZO_ScrollList_RefreshVisible(list) Lay(list) end
function ZO_ScrollList_ScrollDataToCenter(list, index)
    local y = 0
    for other = 1, index - 1 do y = y + list.types[list.data[other].typeId].height end
    local height = Game.GetRect(list).height
    list.offset = math.max(0, math.min(y - height / 2, list.total - height))
    Lay(list)
end

-- scenes
SCENE_SHOWING, SCENE_SHOWN, SCENE_HIDDEN, SCENE_FRAGMENT_SHOWING, SCENE_FRAGMENT_HIDDEN = "showing", "shown", "hidden", "showing", "hidden"
FRAGMENT_GROUP = { MOUSE_DRIVEN_UI_WINDOW = {} }
ZO_FadeSceneFragment = { New = function(_, control)
    local fragment = { control = control, callbacks = {} }
    function fragment:RegisterCallback(_, run) self.callbacks[#self.callbacks + 1] = run end
    function fragment:IsShowing() return self.isShowing == true end
    -- Only for a fragment that is shown by itself, as the game's binding screen is
    function fragment:Show(isShown)
        self.isShowing, self.control.hidden = isShown, not isShown
        for _, run in ipairs(self.callbacks) do run(nil, isShown and SCENE_FRAGMENT_SHOWING or SCENE_FRAGMENT_HIDDEN) end
    end
    return fragment
end }
local scenes = {}
ZO_Scene = { New = function(_, name)
    local scene = { name = name, fragments = {}, callbacks = {} }
    function scene:AddFragmentGroup() end
    function scene:AddFragment(fragment) self.fragments[#self.fragments + 1] = fragment; fragment.control.hidden = true end
    function scene:RegisterCallback(_, run) self.callbacks[#self.callbacks + 1] = run end
    scenes[name] = scene
    return scene
end }
SCENE_MANAGER = { IsShowing = function(self, name) return self.current == name end }
function SCENE_MANAGER:Toggle(name)
    local scene, isShown = scenes[name], self.current == name
    self.current = not isShown and name or nil
    for _, fragment in ipairs(scene.fragments) do fragment.control.hidden = isShown end
    for _, state in ipairs(isShown and { SCENE_HIDDEN } or { SCENE_SHOWING, SCENE_SHOWN }) do
        for _, run in ipairs(scene.callbacks) do run(nil, state) end
    end
end

-- At a reload all controls of addons go. Those that the addon's XML names are made before its code runs.
local reload = Game.Reload
function Game.Reload(...)
    for index = #Game.controls, 1, -1 do
        local name = Game.controls[index]
        if name ~= "GuiRoot" then _G[name] = nil; table.remove(Game.controls, index) end
    end
    GuiRoot.children, focus, SCENE_MANAGER.current, Game.heldKeys = {}, nil, nil, {}
    for _, name in ipairs(AddonTopLevels) do
        local control = Create(name, GuiRoot, CT_CONTROL)
        if name ~= "KeybindMapper_KeyCatcher" then control:SetAnchor(CENTER, GuiRoot, CENTER, 0, 0) end
        control.hidden = true
    end
    Game.BeforeAddons = Game.MakeBindingScreen
    return reload(...)
end

-- For the tests
local function Walk(control, run)
    if control.hidden then return end
    run(control)
    for _, child in ipairs(control.children) do Walk(child, run) end
end
-- The panel that is drawn under the text and can be clicked. near: only within this control
function Game.FindButton(text, near)
    local found
    Walk(near or GuiRoot, function(control)
        if control.kind == CT_LABEL and control.text == text then
            local rect, best = Game.GetRect(control), nil
            for _, other in ipairs(control.parent.children) do
                if other.kind == CT_BACKDROP and not other.hidden and other.onClick then
                    local box = Game.GetRect(other)
                    if box.x <= rect.x and box.y <= rect.y + 1 and box.x + box.width >= rect.x + 1 and box.y + box.height >= rect.y + rect.height - 1
                        and (not best or other.level >= best.level) then best = other end
                end
            end
            found = found or best
        end
    end)
    return found
end
function Game.Click(text, near, button)
    local control = Game.FindButton(text, near)
    if not control then error("No button: " .. text, 2) end
    control.handlers.OnMouseUp(control, button or MOUSE_BUTTON_INDEX_LEFT, true)
end
function Game.Shows(text, near)
    local isFound = false
    Walk(near or GuiRoot, function(control) if control.kind == CT_LABEL and control.text and control.text:find(text, 1, true) then isFound = true end end)
    return isFound
end
function methods:SetDrawLevel(level) self.level = level end
function Game.GetRect(control)
    if control == GuiRoot then return { x = 0, y = 0, width = GuiRoot.width, height = GuiRoot.height } end
    local anchor, second = control.anchors[1], control.anchors[2]
    assert(anchor, "A control without an anchor: " .. tostring(control.name or control.text))
    local function Point(item)
        local rect = Game.GetRect(item[2])
        return rect.x + PX[item[3]] * rect.width + item[4], rect.y + PY[item[3]] * rect.height + item[5]
    end
    local x, y = Point(anchor)
    if second then
        local right, bottom = Point(second)
        return { x = x, y = y, width = right - x, height = bottom - y }
    end
    return { x = x - PX[anchor[1]] * control.width, y = y - PY[anchor[1]] * control.height, width = control.width, height = control.height }
end
-- Everything that is to be seen, in the order of drawing: run(kind, x, y, width, height, control, clip)
function Game.Draw(run)
    local items = {}
    local function Collect(control, clip)
        if control.hidden then return end
        local rect = Game.GetRect(control)
        if control.kind ~= CT_CONTROL then items[#items + 1] = { control = control, rect = rect, clip = clip, order = #items } end
        for _, child in ipairs(control.children) do Collect(child, control.isClipped and rect or clip) end
    end
    Collect(GuiRoot)
    table.sort(items, function(a, b) if a.control.level ~= b.control.level then return a.control.level < b.control.level end return a.order < b.order end)
    for _, item in ipairs(items) do run(KIND_NAMES[item.control.kind], item.rect, item.control, item.clip, GetSize(item.control)) end
end
