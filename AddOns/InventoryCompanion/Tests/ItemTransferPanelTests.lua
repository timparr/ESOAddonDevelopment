local function Setup()
    local env = setmetatable({}, { __index = _G })
    local f = { controls = {}, cards = {}, events = {}, registrations = {}, bagFilters = {}, timers = {}, scenes = {},
        counts = {}, candidates = {}, itemLinks = {}, icons = {}, qualities = {}, markerIcons = {},
        queue = {}, warnings = {}, cancels = 0,
        adds = 0, removes = 0, deposits = 0, withdrawals = 0,
        colourReads = 0, instructionHeight = 22 }
    local this = { character = { itemTransfersPanelOpen = {} } }
    env.InventoryCompanion = this
    AddChanges(this)
    env.TOPLEFT, env.TOP, env.MOUSE_BUTTON_INDEX_LEFT = 1, 2, 1
    f.colours = { ["capacity:bag"] = { r = 0.2, g = 0.7, b = 0.4, a = 1 },
        ["capacity:bank"] = { r = 0.9, g = 0.5, b = 0.1, a = 0.8 } }
    this.GetProgressBarNormalColor = function(key)
        f.colourReads = f.colourReads + 1
        return assert(f.colours[key])
    end
    env.ZO_ColorDef = { New = function(_, r, g, b)
        return { Colorize = function(_, text)
            return string.format("|c%02X%02X%02X%s|r",
                math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5), text)
        end }
    end }
    env.InformationTooltip = { AddLine = function(_, text) f.tooltipText = text end }
    env.InitializeTooltip = function(_, control) f.tooltipOwner = control end
    env.ClearTooltip = function()
        f.tooltipOwner, f.tooltipText = nil, nil
        f.tooltipClears = (f.tooltipClears or 0) + 1
    end
    env.SCENE_SHOWN, env.SCENE_HIDING = "shown", "hiding"
    env.BAG_BACKPACK, env.BAG_BANK, env.BAG_SUBSCRIBER_BANK = 1, 2, 3
    env.EVENT_CLOSE_BANK, env.EVENT_INVENTORY_SINGLE_SLOT_UPDATE = 10, 11
    env.EVENT_INVENTORY_FULL_UPDATE = 12
    env.REGISTER_FILTER_BAG_ID = 20
    for index, name in ipairs({ "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN" }) do
        env["BAG_HOUSE_BANK_" .. name] = 100 + index
    end
    env.KEYBIND_STRIP_ALIGN_LEFT = 1
    env.SLASH_COMMANDS = {}
    env.d = function() end
    env.GetItemLink = function(bag, slot) return f.itemLinks[bag .. ":" .. slot] or "" end
    env.GetItemLinkIcon = function(link) return f.icons[link] end
    env.GetItemLinkQuality = function(link) return f.qualities[link] or 0 end
    env.zo_iconFormat = function(icon, width, height)
        return string.format("|t%d:%d:%s|t", width, height, icon)
    end
    env.zo_iconFormatInheritColor = function(icon, width, height)
        return string.format("|t%d:%d:%s:inheritcolor|t", width, height, icon)
    end
    this.FCOItemSaver = { GetMarkerIcon = function(id)
        f.lastMarker = id
        return f.markerIcons[id], "Marker icon unavailable"
    end }
    this.PanelLayout = {
        RegisterItemTransfersPanel = function(control) f.registeredPanel = control end,
        UpdateContext = function() f.layoutUpdates = (f.layoutUpdates or 0) + 1 end,
    }
    local function Control(name)
        local c = { name = name, hidden = false, handlers = {} }
        f.controls[name] = c
        function c:SetHidden(v) self.hidden = v end
        function c:IsHidden() return self.hidden end
        function c:SetHandler(k, v) self.handlers[k] = v end
        function c:SetText(v) self.text = v end
        function c:SetAlpha(v) self.alpha = v end
        function c:SetColor(r, g, b, a) self.colour = { r = r, g = g, b = b, a = a } end
        function c:SetHeight(v) self.height = v end
        function c:SetMaxLineCount(v) self.maxLineCount = v end
        function c:SetWidth(v) self.width = v end
        function c:GetTextWidth() return #self.text * 8 end
        function c:GetTextHeight() return f.instructionHeight end
        function c:ClearAnchors() end
        function c:SetAnchor(_, _, _, x, y)
            self.x, self.y = x, y
            self.anchorCount = (self.anchorCount or 0) + 1
        end
        function c:SetDrawLevel() f.raises = (f.raises or 0) + 1 end
        return c
    end
    local panel = Control("panel")
    panel.hidden = true
    env.InventoryCompanion_ItemTransfersPanel = panel
    for _, name in ipairs({ "Manage", "Close", "Status", "Instruction", "Result", "ResultDetails",
        "Rows", "RowsScroll", "RowsScrollChild" }) do
        Control("panel" .. name)
    end
    for _, name in ipairs({ "Status", "Instruction" }) do
        f.controls["panel" .. name]:SetAnchor(env.TOPLEFT, panel, env.TOPLEFT, 16, 44)
        f.controls["panel" .. name]:SetHeight(22)
    end
    f.controls.panelRows:SetAnchor(env.TOPLEFT, panel, env.TOPLEFT, 16, 88)
    f.controls.panelRows:SetHeight(370)
    env.GetControl = function(parent, suffix) return assert(f.controls[parent.name .. suffix], suffix) end
    env.ZO_Scroll_UpdateScrollBar = function() end
    env.CreateControlFromVirtual = function(_, _, _, index)
        local card = Control("card" .. index)
        f.cards[index] = card
        for _, suffix in ipairs({ "Icon", "Name", "Reason", "Deposit", "DepositBG", "DepositFill", "DepositText", "DepositIcon",
            "DepositTargetIcon", "DepositArrow", "Withdraw", "WithdrawBG", "WithdrawFill", "WithdrawText", "WithdrawIcon",
            "WithdrawTargetIcon", "WithdrawArrow" }) do Control(card.name .. suffix) end
        return card
    end
    env.zo_callLater = function(callback, delay)
        assert(delay == 100)
        f.timers[#f.timers + 1] = callback
    end
    env.EVENT_MANAGER = {
        RegisterForEvent = function(_, name, event, callback)
            f.events[event] = callback
            f.registrations[name .. "/" .. event] = true
        end,
        AddFilterForEvent = function(_, name, event, filterType, value)
            assert(f.registrations[name .. "/" .. event], "A filter needs its registration first")
            assert(filterType == env.REGISTER_FILTER_BAG_ID)
            f.bagFilters[#f.bagFilters + 1] = value
        end,
        RegisterForUpdate = function(_, _, _, callback) f.update = callback end,
    }
    env.KEYBIND_STRIP = {
        AddKeybindButtonGroup = function(_, group) f.adds = f.adds + 1; f.strip = group end,
        RemoveKeybindButtonGroup = function(_, group) assert(group == f.strip); f.removes = f.removes + 1 end,
    }
    for _, key in ipairs({ "bank", "houseBank" }) do
        f.scenes[key] = { RegisterCallback = function(self, _, callback) self.callback = callback end }
    end
    env.SCENE_MANAGER = { GetScene = function(_, key) return f.scenes[key] end }
    f.profile, f.rules = {}, {}
    this.GetSettingsProfile = function() return f.profile end
    this.GetRuntimeRules = function() return f.rules end
    this.GetItemTransferContext = function() return f.context end
    this.CollectGroupTransferCandidates = function(profile, key, direction, context)
        assert(profile == f.profile and context == f.context)
        f.scans = (f.scans or 0) + 1
        return f.candidates[key] and f.candidates[key][direction] or {}, f.counts[key][direction]
    end
    this.GetGroupTransferSlotCandidate = function(_, key, direction, _, item)
        if item.matches[key] and item.direction == direction then
            return { sourceBag = item.bagId, sourceSlot = item.slotIndex, count = item.count }
        end
    end
    this.QueueGroupItemTransfers = function(profile, key, direction, context)
        f.queue[#f.queue + 1] = { profile = profile, key = key, direction = direction, context = context }
    end
    this.IsGroupItemTransferRunning = function() return f.running == true end
    this.IsSharedTransferWorkRunning = function() return f.shared == true end
    this.GetSharedItemTransferProgress = function()
        return f.shared and (f.sharedProgress or { attemptedCount = 0, totalCount = 0 }) or nil
    end
    this.GetGroupItemTransferProgress = function() return f.progress end
    this.GetLastItemTransferResult = function() return f.result end
    this.NoteItemTransferInventoryUpdate = function(bag) f.lastInventoryBag = bag or "full" end
    this.CancelGroupItemTransfers = function()
        f.cancels = f.cancels + 1
        if f.running then this.RefreshItemTransfersPanel() end
        f.running = false
    end
    this.CancelSharedTransferWork = function() f.sharedCancels = (f.sharedCancels or 0) + 1 end
    LibTimsUtilities.Messages.UserWarning = function(_, message) f.warnings[#f.warnings + 1] = message end
    this.OpenEditGroupsPanel = function() f.manages = (f.manages or 0) + 1 end
    local chunk = assert(loadstring(ItemTransfersPanelSource))
    setfenv(chunk, env)
    chunk()
    this.InitializeItemTransfersPanel()
    f.this, f.env, f.panel = this, env, panel
    function f:show(key, bag)
        self.context = { key = key, bagId = bag }
        self.scenes[key].callback(nil, env.SCENE_SHOWN)
    end
    function f:hide(key)
        self.scenes[key].callback(nil, env.SCENE_HIDING)
        self.context = nil
    end
    function f:child(index, suffix) return self.controls["card" .. index .. suffix] end
    function f:click(control) control.handlers.OnMouseUp(control, env.MOUSE_BUTTON_INDEX_LEFT, true) end
    return f
end

function GetItemTransferPanelTests()
    return {
        {
            name = "Item transfer diagnostic collection stays quiet and the explicit command prints identical details",
            run = function()
                local f = Setup()
                local messages = {}
                f.env.d = function(message) messages[#messages + 1] = message end
                f.rules.a = { displayName = "Example", transferEnabled = true }
                f.counts.a = { deposit = 3, withdraw = 7 }
                f:show("bank", 2)
                local lines = f.this.GetItemTransferDiagnosticLines()
                assert(#messages == 0 and #lines == 3)
                assert(lines[1]:find("context=bank:2", 1, true))
                assert(lines[2]:find("Example: deposit=3 withdraw=7", 1, true))
                assert(lines[3]:find("running=false", 1, true))
                f.env.SLASH_COMMANDS["/ictransferstatus"]()
                assert(#messages == #lines)
                for index, line in ipairs(lines) do assert(messages[index] == line) end
                f.rules.a.markerConditions = { include = { 1 } }
                local withWarning = f.this.GetItemTransferDiagnosticLines()
                assert(#messages == #lines and #f.warnings == 0)
                assert(#withWarning == 4 and withWarning[3]:find("Marker icon unavailable", 1, true))
                f.this.OpenItemTransfers()
                assert(#f.warnings == 1, "Diagnostic collection must not consume the normal panel warning")
                assert(#f.queue == 0 and not f.running)
            end,
        },
        {
            name = "Item transfer result footer persists and shows directional icons and issues",
            run = function()
                local f = Setup()
                f:show("bank", 2)
                f.this.OpenItemTransfers()
                local result, details = f.controls.panelResult, f.controls.panelResultDetails
                assert(result.hidden and details.hidden)
                f.result = { direction = "deposit", transferredCount = 23,
                    failedCount = 2, unconfirmedCount = 3, notAttemptedCount = 4 }
                f.this.RefreshItemTransfersPanel()
                assert(not result.hidden and result.text:find("23 items transferred", 1, true))
                local bag = assert(result.text:find("icon_bag.dds", 1, true))
                local bank = assert(result.text:find("icon_bank.dds", 1, true))
                assert(bag < bank and not details.hidden)
                assert(details.text == "Failed: 2  Unconfirmed: 3  Not attempted: 4")
                assert(f.controls.panelStatus.hidden and not f.controls.panelInstruction.hidden)
                f.controls.panelClose.handlers.OnClicked()
                f.this.OpenItemTransfers()
                assert(not result.hidden and result.text:find("23 items transferred", 1, true))
                f.result = { direction = "withdraw", transferredCount = 1,
                    failedCount = 0, unconfirmedCount = 0, notAttemptedCount = 0 }
                f.this.RefreshItemTransfersPanel()
                assert(result.text:find("1 item transferred", 1, true))
                assert(result.text:find("icon_bank.dds", 1, true) < result.text:find("icon_bag.dds", 1, true))
                assert(details.hidden)
                f.result = nil
                f.this.RefreshItemTransferStatus()
                assert(result.hidden and details.hidden)
            end,
        },
        {
            name = "Item transfer mirrored rows keep full quantities and fixed location colours independent of capacity preferences",
            run = function()
                local f = Setup()
                local longName = string.rep("Long group name ", 8)
                f.rules = {
                    a = { displayName = longName, transferEnabled = true },
                    b = { displayName = "Second", transferEnabled = true },
                }
                f.counts = { a = { deposit = 123456, withdraw = 0 },
                    b = { deposit = 14, withdraw = 28 } }
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                assert(f:child(1, "Name").text == longName)
                assert(f:child(1, "DepositText").text == "123456" and f:child(1, "Withdraw").hidden)
                assert(f:child(1, "Deposit").width == 121 and f:child(2, "Withdraw").width == 121)
                assert(f:child(1, "DepositText").width >= f:child(1, "DepositText"):GetTextWidth())
                assert(f:child(2, "Deposit").x + 121 + 6 == f:child(2, "Withdraw").x)
                assert(f:child(2, "Deposit").y == 3 and f:child(2, "Withdraw").y == 3)
                assert(f:child(2, "Withdraw").x + 121 == 400)
                assert(f:child(1, "Name").width + 34 + 6 == f:child(1, "Deposit").x)
                assert(f:child(1, "Withdraw").x == f:child(2, "Withdraw").x, "Missing directions retain their column")
                assert(f.cards[1].y == 0 and f.cards[2].y == 38 and f.controls.panelRowsScrollChild.height == 76)
                local function CheckColour(suffix, expected)
                    local actual = f:child(2, suffix).colour
                    for _, key in ipairs({ "r", "g", "b" }) do assert(actual[key] == expected[key], suffix) end
                    assert(actual.a == 1, "Button opacity must not inherit the bar alpha")
                end
                local blue, gold = { r = 0.4, g = 0.75, b = 1 }, { r = 1, g = 0.82, b = 0.4 }
                CheckColour("WithdrawIcon", gold)
                CheckColour("WithdrawText", gold)
                CheckColour("WithdrawTargetIcon", blue)
                CheckColour("DepositIcon", blue)
                CheckColour("DepositText", blue)
                CheckColour("DepositTargetIcon", gold)
                local instruction = f.controls.panelInstruction.text
                assert(instruction ==
                    "Click |cBBBBBB|t16:16:EsoUI/Art/Tooltips/icon_bag.dds:inheritcolor|t|r <- "
                    .. "|cBBBBBB|t16:16:EsoUI/Art/Tooltips/icon_bank.dds:inheritcolor|t|r to withdraw and "
                    .. "|cBBBBBB|t16:16:EsoUI/Art/Tooltips/icon_bag.dds:inheritcolor|t|r -> "
                    .. "|cBBBBBB|t16:16:EsoUI/Art/Tooltips/icon_bank.dds:inheritcolor|t|r to deposit items.")
                assert(f.controls.panelInstruction.maxLineCount == 1)
                local scans = f.scans
                local anchors = f.controls.panelRows.anchorCount
                f.colours["capacity:bag"] = { r = 0.8, g = 0.2, b = 0.6, a = 0.7 }
                f.colours["capacity:bank"] = f.colours["capacity:bag"]
                f.update()
                CheckColour("WithdrawIcon", gold)
                CheckColour("DepositText", blue)
                assert(f.controls.panelInstruction.text == instruction and f.colourReads == 0)
                assert(f.controls.panelRows.anchorCount == anchors, "Idle ticks must not re-anchor the header")
                assert(f.scans == scans and #f.timers == 0, "Colour edits must not rescan candidates")
                f.counts.a.deposit = 1
                f.this.RefreshItemTransfersPanel()
                assert(f:child(1, "Deposit").width == 89 and f:child(2, "Withdraw").width == 89)
                assert(f:child(1, "Name").width == 176, "Smaller buttons must release space for group names")
                f:click(f:child(2, "Deposit"))
                assert(f.queue[1].key == "b" and f.queue[1].direction == "deposit")
            end,
        },
        {
            name = "Item transfer header swaps help and progress without moving the list",
            run = function()
                local f = Setup()
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                local viewport, status = f.controls.panelRows, f.controls.panelStatus
                local instruction = f.controls.panelInstruction
                local anchors = viewport.anchorCount
                local function CheckLayout()
                    assert(viewport.y == 88 and viewport.height == 370 and viewport.anchorCount == anchors)
                    assert(status.y == 44 and instruction.y == 44)
                    assert(status.height == 22 and instruction.height == 22)
                    assert(viewport.y - instruction.y - instruction.height == 22)
                end
                assert(status.hidden and not instruction.hidden)
                CheckLayout()
                f.progress = { profile = f.profile, ruleKey = "a", attemptedCount = 3, totalCount = 7,
                    direction = "deposit", candidates = {} }
                f.running = true
                f.this.RefreshItemTransfersPanel()
                assert(not status.hidden and instruction.hidden and status.text:find("(42%)", 1, true))
                CheckLayout()
                f.progress, f.running, f.shared = nil, false, true
                f.sharedProgress = { attemptedCount = 3, totalCount = 7 }
                f.this.RefreshItemTransfersPanel()
                assert(not status.hidden and instruction.hidden and status.text == "Auto-merging 3 / 7 items (42%)")
                CheckLayout()
                f.shared = false
                f.this.RefreshItemTransfersPanel()
                assert(status.hidden and status.text == "" and not instruction.hidden)
                CheckLayout()
            end,
        },
        {
            name = "Item transfer active group stays bright while other groups dim and all actions remain blocked",
            run = function()
                local f = Setup()
                f.rules.a = { displayName = "A", transferEnabled = true }
                f.rules.b = { displayName = "B", transferEnabled = true }
                f.counts.a = { deposit = 14, withdraw = 28 }
                f.counts.b = { deposit = 7, withdraw = 8 }
                f.candidates.a = { deposit = { { sourceBag = 1, sourceSlot = 0, count = 3 } }, withdraw = {} }
                f:show("bank", 2)
                f.this.OpenItemTransfers()
                for _, mode in ipairs({ "group", "wrong-profile", "merge" }) do
                    f.running = mode == "group" or mode == "wrong-profile"
                    f.shared = not f.running
                    f.progress = f.running and {
                        profile = mode == "wrong-profile" and {} or f.profile,
                        ruleKey = "a", attemptedCount = 3, totalCount = 14, direction = "deposit",
                        candidates = { { sourceBag = 1, sourceSlot = 0, count = 3, attempted = true } },
                    } or nil
                    f.counts.a = { deposit = 9, withdraw = 21 }
                    f.this.RefreshItemTransfersPanel()
                    assert(f:child(1, "DepositText").text == (f.running and "11" or "9"))
                    assert(f:child(1, "WithdrawText").text == (f.running and "31" or "21"))
                    local warnings = #f.warnings
                    for index = 1, 2 do
                        local active = mode == "group" and index == 1
                        for _, direction in ipairs({ "Deposit", "Withdraw" }) do
                            assert(f:child(index, direction).alpha == (active and 1 or 0.45), mode)
                            for _, suffix in ipairs({ "Text", "Icon", "TargetIcon", "Arrow" }) do
                                assert(f:child(index, direction .. suffix).alpha == 1, "Do not double-dim children")
                            end
                            assert(f:child(index, direction .. "BG").alpha == 0.65)
                            f:click(f:child(index, direction))
                        end
                    end
                    assert(#f.queue == 0 and f.deposits == 0 and f.withdrawals == 0)
                    assert(#f.warnings == warnings + 4, mode .. " work must block both actions in every group")
                end
                f.running, f.shared, f.progress = false, false, nil
                f.this.RefreshItemTransfersPanel()
                for index = 1, 2 do
                    assert(f:child(index, "Deposit").alpha == 1 and f:child(index, "Withdraw").alpha == 1)
                end
                for _, direction in ipairs({ "Deposit", "Withdraw" }) do
                    assert(f:child(1, direction .. "Text").alpha == 1)
                    assert(f:child(1, direction .. "Icon").alpha == 1)
                    assert(f:child(1, direction .. "TargetIcon").alpha == 1)
                    assert(f:child(1, direction .. "Arrow").alpha == 1)
                    assert(f:child(1, direction .. "BG").alpha == 0.65)
                    f:click(f:child(1, direction))
                end
                assert(#f.queue == 2 and f.queue[1].direction == "deposit" and f.queue[2].direction == "withdraw")
            end,
        },
        {
            name = "Item transfer usable and unusable sections have one conditional gap with correct scroll height",
            run = function()
                local f = Setup()
                f.rules = {
                    active = { displayName = "Active", transferEnabled = true },
                    empty = { displayName = "Empty", transferEnabled = true },
                    inactive = { displayName = "Inactive", transferEnabled = true, inactiveReason = "FCO unavailable" },
                }
                f.counts = { active = { deposit = 1, withdraw = 0 }, empty = { deposit = 0, withdraw = 0 } }
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                assert(f.cards[1].y == 0 and f.cards[2].y == 50 and f.cards[3].y == 88)
                assert(f.controls.panelRowsScrollChild.height == 126)
                assert(f:child(1, "Icon").alpha == 1 and f:child(2, "Icon").alpha == 0.55)
                f.counts.active.deposit = 0
                f.this.RefreshItemTransfersPanel()
                assert(f.cards[1].y == 0 and f.cards[2].y == 38 and f.cards[3].y == 76)
                assert(f.controls.panelRowsScrollChild.height == 114, "No gap for an entirely unusable list")
                f.rules = { active = f.rules.active }
                f.counts.active.deposit = 1
                f.this.RefreshItemTransfersPanel()
                assert(f.cards[1].y == 0 and f.controls.panelRowsScrollChild.height == 38)
                f.rules = {}
                f.this.RefreshItemTransfersPanel()
                assert(f.controls.panelRowsScrollChild.height == 1)
            end,
        },
        {
            name = "Item transfer action tooltips refresh quantities and clear only owned tooltips",
            run = function()
                local f = Setup()
                f.rules.a = { displayName = "A", transferEnabled = true }
                f.counts.a = { deposit = 14, withdraw = 28 }
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                local deposit, withdraw = f:child(1, "Deposit"), f:child(1, "Withdraw")
                withdraw.handlers.OnMouseEnter()
                assert(f.tooltipOwner == withdraw and f.tooltipText ==
                    "Withdraw 28")
                f.counts.a.withdraw = 31
                f.this.RefreshItemTransfersPanel()
                assert(f.tooltipText == "Withdraw 31")
                withdraw.handlers.OnMouseExit()
                assert(f.tooltipOwner == nil)
                deposit.handlers.OnMouseEnter()
                assert(f.tooltipOwner == deposit and f.tooltipText ==
                    "Deposit 14")
                f.counts.a.deposit = 0
                f.this.RefreshItemTransfersPanel()
                assert(deposit.hidden and f.tooltipOwner == nil)
                withdraw.handlers.OnMouseEnter()
                withdraw.handlers.OnEffectivelyHidden()
                assert(f.tooltipOwner == nil)
                withdraw.handlers.OnMouseEnter()
                f.controls.panelClose.handlers.OnClicked()
                assert(f.tooltipOwner == nil)
                local clears = f.tooltipClears
                f.tooltipOwner, f.tooltipText = "external", "Unrelated tooltip"
                f.this.OpenItemTransfers()
                f.controls.panelClose.handlers.OnClicked()
                assert(f.tooltipOwner == "external" and f.tooltipClears == clears)
                assert(f:child(1, "Icon").handlers.OnMouseEnter == nil)
                f:hide("houseBank")
                f.counts.a.deposit = 14
                f:show("bank", 2)
                f.this.OpenItemTransfers()
                f:child(1, "Deposit").handlers.OnMouseEnter()
                assert(f.tooltipText == "Deposit 14")
                f:child(1, "Withdraw").handlers.OnMouseEnter()
                assert(f.tooltipText == "Withdraw 31")
            end,
        },
        {
            name = "Item transfer title icons prefer Include markers and deterministically represent matching items",
            run = function()
                local f = Setup()
                f.rules = {
                    marker = { displayName = "A marker", transferEnabled = true,
                        markerConditions = { include = { 2, 1 }, exclude = { 3 } } },
                    items = { displayName = "Items", transferEnabled = true },
                    excludes = { displayName = "Excludes", transferEnabled = true,
                        markerConditions = { include = {}, exclude = { 3 } } },
                    empty = { displayName = "Empty", transferEnabled = true },
                }
                for key in pairs(f.rules) do f.counts[key] = { deposit = 1, withdraw = 0 } end
                f.counts.empty = { deposit = 0, withdraw = 0 }
                local low = { sourceBag = 1, sourceSlot = 1 }
                local highZ = { sourceBag = 1, sourceSlot = 2 }
                local highA = { sourceBag = 2, sourceSlot = 3 }
                f.itemLinks = { ["1:1"] = "low", ["1:2"] = "highZ", ["2:3"] = "highA" }
                f.icons = { low = "low.dds", highZ = "z.dds", highA = "a.dds" }
                f.qualities = { low = 1, highZ = 4, highA = 4 }
                f.candidates.marker = { deposit = { highZ }, withdraw = {} }
                f.candidates.items = { deposit = { low, highZ }, withdraw = { highA } }
                f.candidates.excludes = { deposit = { low }, withdraw = {} }
                f.markerIcons[2] = "|cFF0000|t20:20:marker2.dds|t|r"
                f:show("bank", 2)
                f.this.OpenItemTransfers()
                local function Icon(name)
                    for index in ipairs(f.cards) do
                        if f:child(index, "Name").text == name then return f:child(index, "Icon").text end
                    end
                    error("Missing group: " .. name)
                end
                assert(Icon("A marker") == f.markerIcons[2] and f.lastMarker == 2)
                assert(Icon("Items"):find("a.dds", 1, true))
                assert(Icon("Excludes"):find("low.dds", 1, true), "Exclude markers must not supply title icons")
                assert(Icon("Empty"):find("icon_bag.dds", 1, true))
                f.rules = { empty = f.rules.empty }
                f.this.RefreshItemTransfersPanel()
                assert(f:child(1, "Icon").text:find("icon_bag.dds", 1, true),
                    "Recycled cards must not retain the previous group's icon")
            end,
        },
        {
            name = "Item transfer missing active marker icons report one warning and use item fallback",
            run = function()
                local f = Setup()
                f.rules.marker = { displayName = "Marker", transferEnabled = true,
                    markerConditions = { include = { 1 }, exclude = {} } }
                f.counts.marker = { deposit = 1, withdraw = 0 }
                f.candidates.marker = { deposit = { { sourceBag = 1, sourceSlot = 1 } }, withdraw = {} }
                f.itemLinks["1:1"], f.icons.item = "item", "item.dds"
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                f.this.RefreshItemTransfersPanel()
                assert(#f.warnings == 1 and f.warnings[1]:find("Marker icon unavailable", 1, true))
                assert(f:child(1, "Icon").text:find("item.dds", 1, true))
            end,
        },
        {
            name = "Automatic chest display preserves preference and dismissal across scene ordering",
            run = function()
                local f = Setup()
                f:show("bank", 2)
                f.context = { key = "houseBank", bagId = 8 }
                assert(f.this.ShowAutomaticItemTransfers())
                assert(not f.panel.hidden and f.cancels == 1 and f.sharedCancels == 1)
                assert(not f.this.character.itemTransfersPanelOpen.houseBank)
                f.shared = true
                f.sharedProgress = { attemptedCount = 2, totalCount = 5 }
                f.this.RefreshItemTransferStatus()
                assert(f.controls.panelStatus.text == "Auto-merging 2 / 5 items (40%)")
                f.controls.panelClose.handlers.OnClicked()
                assert(f.panel.hidden and f.shared and not f.this.character.itemTransfersPanelOpen.houseBank)
                f.scenes.houseBank.callback(nil, f.env.SCENE_SHOWN)
                assert(f.panel.hidden and f.sharedCancels == 1)
                f.this.RefreshItemTransferStatus()
                assert(f.panel.hidden)
                f:hide("houseBank")
                f:show("houseBank", 8)
                assert(f.panel.hidden)
            end,
        },
        {
            name = "Item transfer panel remembers each storage visit and dismissal without canceling",
            run = function()
                local f = Setup()
                f:show("bank", 2)
                assert(f.panel.hidden and f.adds == 1)
                assert(f.strip[1].name == "Quick Transfers..."
                    and f.strip[1].keybind == "InventoryCompanion_Deposit_Crafted_Items")
                f.strip[1].callback()
                assert(not f.panel.hidden and f.this.character.itemTransfersPanelOpen.bank)
                f.this.OpenItemTransfers()
                assert(not f.panel.hidden and f.raises == 2 and f.deposits == 0 and f.withdrawals == 0)
                f.running = true
                f.controls.panelClose.handlers.OnClicked()
                assert(f.panel.hidden and not f.this.character.itemTransfersPanelOpen.bank and f.cancels == 0)
                f.this.OpenItemTransfers()
                f:hide("bank")
                assert(f.panel.hidden and f.cancels == 1 and f.sharedCancels == 1 and f.removes == 1)
                f:show("houseBank", 8)
                assert(f.panel.hidden)
                f.this.OpenItemTransfers()
                f:hide("houseBank")
                f:show("bank", 2)
                assert(not f.panel.hidden and f.adds == 3)
                f:hide("bank")
                f:show("houseBank", 9)
                assert(not f.panel.hidden and f.this.character.itemTransfersPanelOpen.houseBank)
            end,
        },
        {
            name = "Item transfer cards show only enabled groups and use their eligible counts",
            run = function()
                local f = Setup()
                f.rules.sell = { displayName = "Sell", transferEnabled = true, display = { isHidden = true } }
                f.counts.sell = { deposit = 0, withdraw = 9 }
                f:show("bank", 2)
                f.this.OpenItemTransfers()
                assert(#f.cards == 1 and f:child(1, "Name").text == "Sell")
                assert(f:child(1, "Deposit").hidden and not f:child(1, "Withdraw").hidden)
                assert(f:child(1, "WithdrawText").text == "9")
                f:click(f:child(1, "Withdraw"))
                assert(#f.queue == 1 and f.queue[1].key == "sell" and f.queue[1].direction == "withdraw")
                f.controls.panelManage.handlers.OnClicked()
                assert(f.manages == 1 and not f.panel.hidden)
            end,
        },
        {
            name = "Item transfer panel sorts empty and inactive groups last and omits disabled and virtual rules",
            run = function()
                local f = Setup()
                f.rules = {
                    active = { displayName = "Zulu", transferEnabled = true },
                    empty = { displayName = "Alpha", transferEnabled = true },
                    inactive = { displayName = "Beta", transferEnabled = true, inactiveReason = "FCO unavailable" },
                    off = { displayName = "Off" }, virtual = { displayName = "Virtual", transferEnabled = true, isVirtual = true },
                }
                f.counts = { active = { deposit = 1, withdraw = 0 }, empty = { deposit = 0, withdraw = 0 } }
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                assert(f:child(1, "Name").text == "Zulu" and f:child(2, "Name").text == "Alpha")
                assert(f:child(3, "Name").text == "Beta" and f.cards[4] == nil)
                assert(f:child(2, "Reason").text == "No items to transfer")
                assert(f:child(3, "Reason").text == "Inactive: FCO unavailable")
                assert(f:child(3, "Deposit").hidden and f:child(3, "Withdraw").hidden)
            end,
        },
        {
            name = "Item transfer auto-merge avoids repeated scans including previously queued refreshes",
            run = function()
                local f = Setup()
                f.rules.a = { displayName = "A", transferEnabled = true }
                f.counts.a = { deposit = 3, withdraw = 0 }
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                local scans = f.scans
                f.events[11]()
                assert(#f.timers == 1)
                f.shared = true
                f.timers[1]()
                f.events[11](); f.events[12](); f.update()
                assert(f.scans == scans and #f.timers == 1)
                f.shared = false
                f.counts.a.deposit = 0
                f.this.RefreshItemTransfersPanel()
                assert(f.scans == scans + 2 and f:child(1, "Deposit").hidden)
            end,
        },
        {
            name = "Item transfer inventory refresh is coalesced and cannot reopen or retarget",
            run = function()
                local f = Setup()
                f.rules.a = { displayName = "A", transferEnabled = true }
                f.counts.a = { deposit = 1, withdraw = 0 }
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                local scans = f.scans
                f.events[11](); f.events[12]()
                assert(#f.timers == 1)
                f.timers[1]()
                assert(f.scans == scans + 2)
                f.events[11]()
                f.controls.panelClose.handlers.OnClicked()
                f.timers[2]()
                assert(f.panel.hidden)
                f.this.OpenItemTransfers()
                f.events[11]()
                f.context = { key = "houseBank", bagId = 9 }
                f.timers[3]()
                assert(f.panel.hidden and f.cancels == 1)
                f.this.OpenItemTransfers()
                f.running = true
                f.controls.panelClose.handlers.OnClicked()
                f.context = { key = "houseBank", bagId = 10 }
                f.events[11]()
                assert(f.panel.hidden and f.cancels == 2 and f.sharedCancels == 2)
            end,
        },
        {
            name = "Item transfer panel refreshes changed rules and profiles without idle scans or reopening",
            run = function()
                local f = Setup()
                f.rules = { a = { displayName = "Original", transferEnabled = true } }
                f.counts.a = { deposit = 1, withdraw = 0 }
                f:show("houseBank", 8)
                f.this.OpenItemTransfers()
                local scans = f.scans
                f.update(); f.update()
                assert(#f.timers == 0 and f.scans == scans)

                f.rules = { a = { displayName = "Renamed", transferEnabled = true } }
                f.counts.a = { deposit = 3, withdraw = 0 }
                f.update(); f.update()
                assert(#f.timers == 1 and f.scans == scans)
                f.timers[1]()
                assert(f:child(1, "Name").text == "Renamed")
                assert(f:child(1, "DepositText").text == "3")

                f.rules = {}
                f.update(); f.timers[2]()
                assert(f.cards[1].hidden)
                f.rules = { a = { displayName = "Restored", transferEnabled = true } }
                f.update(); f.timers[3]()
                assert(not f.cards[1].hidden and f:child(1, "Name").text == "Restored")

                f.profile = {}
                f.counts.a = { deposit = 5, withdraw = 0 }
                f.update(); f.timers[4]()
                assert(f:child(1, "DepositText").text == "5")
                f:click(f:child(1, "Deposit"))
                assert(f.queue[1].profile == f.profile)

                f.rules = { a = { displayName = "Later", transferEnabled = true } }
                f.update()
                f.controls.panelClose.handlers.OnClicked()
                f.timers[5]()
                f.update()
                assert(f.panel.hidden and #f.timers == 5)
            end,
        },
        {
            name = "Item transfer panel uses optimistic overlapping counts and one final snapshot",
            run = function()
                local f = Setup()
                for _, key in ipairs({ "a", "b", "c" }) do
                    f.rules[key] = { displayName = string.upper(key), transferEnabled = true }
                    f.counts[key] = { deposit = key == "c" and 0 or 5, withdraw = 0 }
                end
                local source = { sourceBag = 1, sourceSlot = 0, count = 5 }
                f.candidates.a = { deposit = { source }, withdraw = {} }
                f.candidates.b = { deposit = { source }, withdraw = {} }
                f:show("bank", 2)
                f.this.OpenItemTransfers()
                local scans = f.scans
                f.running = true
                f.progress = { profile = f.profile, ruleKey = "a", direction = "deposit",
                    attemptedCount = 5, totalCount = 5,
                    candidates = { { sourceBag = 1, sourceSlot = 0, count = 5, attempted = true } } }
                f.this.RefreshItemTransfersPanel()
                assert(f:child(1, "Deposit").hidden and f:child(1, "WithdrawText").text == "5")
                assert(f:child(2, "Deposit").hidden and f:child(2, "WithdrawText").text == "5")
                assert(not f.controls.panelStatus.text:find("failed", 1, true))
                assert(table.concat(f.bagFilters, ",") == "1,2,3,101,102,103,104,105,106,107,108,109,110",
                    "Slot updates must be filtered to the storage bags")
                f.events[f.env.EVENT_INVENTORY_SINGLE_SLOT_UPDATE](f.env.EVENT_INVENTORY_SINGLE_SLOT_UPDATE, 1)
                assert(f.lastInventoryBag == 1)
                f.events[f.env.EVENT_INVENTORY_FULL_UPDATE]()
                assert(f.lastInventoryBag == "full")
                f.update()
                assert(f.scans == scans and #f.timers == 0)
                f.controls.panelClose.handlers.OnClicked()
                f.this.OpenItemTransfers()
                assert(f.scans == scans and f:child(1, "WithdrawText").text == "5")

                f.running, f.progress = false, nil
                f.result = { direction = "deposit", transferredCount = 3,
                    failedCount = 2, unconfirmedCount = 0, notAttemptedCount = 0 }
                f.finalContents = {
                    { bagId = 1, slotIndex = 0, count = 2, direction = "deposit",
                        matches = { a = true, b = true } },
                    { bagId = 3, slotIndex = 0, count = 3, direction = "withdraw",
                        matches = { a = true, c = true } },
                }
                f.this.RefreshItemTransfersPanel(f.finalContents)
                assert(f.scans == scans)
                assert(f:child(1, "DepositText").text == "2" and f:child(1, "WithdrawText").text == "3")
                assert(f:child(2, "DepositText").text == "2" and f:child(2, "Withdraw").hidden)
                assert(f:child(3, "Deposit").hidden and f:child(3, "WithdrawText").text == "3")
                assert(f.controls.panelStatus.hidden and f.controls.panelResult.text:find("3 items transferred", 1, true))
                assert(f.controls.panelResultDetails.text == "Failed: 2")
            end,
        },
        {
            name = "Item transfer panel excludes unsupported storage and reports progress without moving items",
            run = function()
                local f = Setup()
                f.this.OpenItemTransfers()
                assert(f.panel.hidden and #f.warnings == 1 and f.deposits == 0 and f.withdrawals == 0)
                f:show("bank", 2)
                f.this.OpenItemTransfers()
                f.progress = { attemptedCount = 3, totalCount = 7, direction = "deposit", candidates = {} }
                f.this.RefreshItemTransfersPanel()
                assert(f.controls.panelStatus.text == "Transferring 3 / 7 items (42%)")
                f.progress = { attemptedCount = 7, totalCount = 7, direction = "deposit", candidates = {} }
                f.this.RefreshItemTransfersPanel()
                assert(f.controls.panelStatus.text == "Transferring 7 / 7 items (100%)")
                f.progress = { attemptedCount = 0, totalCount = 0, direction = "deposit", candidates = {} }
                f.this.RefreshItemTransfersPanel()
                assert(f.controls.panelStatus.text == "Transferring 0 / 0 items (0%)")
                f.env.SLASH_COMMANDS["/ictransferstatus"]()
                assert(f.deposits == 0 and f.withdrawals == 0 and #f.queue == 0)
            end,
        },
    }
end
