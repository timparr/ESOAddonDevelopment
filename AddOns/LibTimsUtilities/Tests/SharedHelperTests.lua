-- Tests for the groups and the shared helpers. Runs after LibraryTests.lua, with its stand-ins for the game.
function GetSharedHelperTests()
    local lib = LibTimsUtilities
    local tests = {}
    local function Add(name, run) tests[#tests + 1] = { name = name, run = run } end

    local groups = {
        Messages = { "UserMessage", "UserError", "UserWarning", "DebugMessage", "ShowAlertLarge", "ShowAlertMedium",
            "ShowAlertSmall", "BeginMessageCapture", "EndMessageCapture", "GetRateLimitHitCount" },
        Text = { "FormatTime", "FormatBigNumber", "EscapeEsoMarkup", "UnCamelCase" },
        Geometry = { "Intersects", "Clamp" },
    }
    local ungrouped = { "RegisterAddon", "DisplayName", "CreateTimer", "ValuesEqual", "RegisterConfirmation",
        "CreateRefreshQueue", "MoveSelected" }
    local testFunctions = { "InitializeReviewTestData", "GetObservedTestDefinitions", "RunObservedTest",
        "CancelObservedTest", "RunReleaseUnitTests" }

    Add("each old name is the same function as the grouped one", function()
        for group, names in pairs(groups) do
            for _, name in ipairs(names) do
                assert(type(lib[group][name]) == "function", group .. "." .. name .. " is missing")
                assert(rawequal(lib[name], lib[group][name]), name .. " is not " .. group .. "." .. name)
            end
        end
    end)

    Add("only the known functions stand outside a group", function()
        local known = {}
        for _, names in ipairs({ groups.Messages, groups.Text, groups.Geometry, ungrouped, testFunctions }) do
            for _, name in ipairs(names) do known[name] = true end
        end
        for name, value in pairs(lib) do
            assert(type(value) ~= "function" or known[name], "Unexpected function outside a group: " .. name)
        end
        for name in pairs(known) do assert(type(lib[name]) == "function", name .. " is missing") end
    end)

    Add("QuestBlocker's calls show the same warning as the grouped name", function()
        local function Send(warn)
            now = now + 100000
            local token = lib.RegisterAddon("QuestBlocker", function() return false end)
            local chatCount, alertCount = #chat, #alerts
            warn(token, "Refused a quest", "Refused a quest", true)
            assert(#chat == chatCount + 1 and #alerts == alertCount + 1)
            return chat[#chat], alerts[#alerts].text, alerts[#alerts].category
        end
        local oldChat, oldAlert, oldCategory = Send(LibTimsUtilities.UserWarning)
        local newChat, newAlert, newCategory = Send(LibTimsUtilities.Messages.UserWarning)
        assert(oldChat == "|cFFEB3BQuestBlocker: |rRefused a quest" and oldAlert == "|cFFEB3BRefused a quest|r")
        assert(oldChat == newChat and oldAlert == newAlert and oldCategory == newCategory)
    end)

    -- InventoryCompanion's own functions as they were on 31/12/26, before it moved onto the library.
    local function SanitizeGroupName(name)
        name = name:match("^%s*(.-)%s*$")
        name = name:gsub("[%z\1-\31\127]", "")
        name = name:gsub("|", "||")
        return name
    end
    local function GetUtf8Prefix(value, characterCount)
        local byteIndex, count = 1, 0
        while byteIndex <= #value and count < characterCount do
            local firstByte = value:byte(byteIndex)
            local byteCount = firstByte >= 0xF0 and 4
                or firstByte >= 0xE0 and 3
                or firstByte >= 0xC0 and 2
                or 1
            byteIndex = byteIndex + byteCount
            count = count + 1
        end
        return value:sub(1, math.min(byteIndex - 1, #value))
    end
    local function SavedValuesEqual(left, right)
        if type(left) ~= type(right) then return false end
        if type(left) ~= "table" then return left == right end
        for key, value in pairs(left) do
            if not SavedValuesEqual(value, right[key]) then return false end
        end
        for key in pairs(right) do if left[key] == nil then return false end end
        return true
    end

    -- Made-up values that are the same in every run.
    local seed
    local function Random(limit)
        seed = (seed * 16807) % 2147483647
        return seed % limit + 1
    end
    local pieces = { " ", "\t", "\n", "\r", "\0", "\1", "\31", "\127", "|", "||", "|cFF0000", "a", "Z", "9", "%", "'",
        "\195\169", "\226\130\172", "\240\159\152\128", "\194\160", "\195", "\169", "\240\159" }
    local function RandomText()
        local parts = {}
        for index = 1, Random(13) - 1 do parts[index] = pieces[Random(#pieces)] end
        return table.concat(parts)
    end

    Add("cleaning removes outer spaces and control characters and leaves markup", function()
        for _, case in ipairs({
            { "", "" }, { "   ", "" }, { "\t\r\n", "" }, { "  two  words ", "two  words" }, { "a\0b\1c\31d\127e", "abcde" },
            { "\1", "" }, { " a|b ", "a|b" }, { " caf\195\169 ", "caf\195\169" }, { "a\tb\nc", "abc" },
            { "\1 a", " a" },
        }) do
            assert(lib.Text.Clean(case[1]) == case[2], string.format("%q", case[1]))
        end
        assert(select("#", lib.Text.Clean("a\1")) == 1)
        assert(not pcall(lib.Text.Clean) and not pcall(lib.Text.Clean, 5))
    end)

    Add("cleaning and escaping together equal InventoryCompanion's group names", function()
        seed = 28
        for _ = 1, 5000 do
            local text = RandomText()
            local escaped = lib.Text.EscapeEsoMarkup(lib.Text.Clean(text))
            assert(escaped == SanitizeGroupName(text), string.format("%q", text))
        end
    end)

    Add("shortening counts characters and equals InventoryCompanion's prefix", function()
        local text = "a\195\169\226\130\172\240\159\152\128z"
        for count, expected in pairs({ [0] = "", "a", "a\195\169", "a\195\169\226\130\172",
            "a\195\169\226\130\172\240\159\152\128", text, text }) do
            assert(lib.Text.Shorten(text, count) == expected, "count " .. count)
        end
        assert(lib.Text.Shorten("", 3) == "" and lib.Text.Shorten("abc", -1) == "")
        assert(not pcall(lib.Text.Shorten, "abc") and not pcall(lib.Text.Shorten, nil, 1))
        seed = 200
        for _ = 1, 5000 do
            local value, count = RandomText(), Random(16) - 2
            assert(lib.Text.Shorten(value, count) == GetUtf8Prefix(value, count), string.format("%q", value))
        end
    end)

    Add("comparing looks inside tables and equals InventoryCompanion's comparison", function()
        local shared = {}
        for index, case in ipairs({
            { true, nil, nil }, { false, nil, false }, { true, 1, 1 }, { false, 1, "1" }, { true, "a", "a" },
            { true, {}, {} }, { false, {}, { false } }, { false, { a = false }, {} }, { false, {}, { a = false } },
            { true, { a = { b = { 1, 2 } } }, { a = { b = { 1, 2 } } } }, { false, { a = { b = { 1, 2 } } }, { a = { b = { 1, 3 } } } },
            { false, { a = {} }, { a = 1 } }, { false, { 1, 2 }, { 1, 2, 3 } }, { true, shared, shared },
        }) do
            assert(lib.ValuesEqual(case[2], case[3]) == case[1], "case " .. index)
            assert(lib.ValuesEqual(case[3], case[2]) == case[1], "case " .. index .. " turned round")
        end
        seed = 1
        local function RandomValue(depth)
            local kind = Random(depth > 0 and 6 or 4)
            if kind == 1 then return Random(2) end
            if kind == 2 then return Random(2) == 1 end
            if kind == 3 then return tostring(Random(2)) end
            if kind == 4 then return nil end
            local value = {}
            for _ = 1, Random(3) - 1 do value[Random(2) == 1 and "a" or Random(2)] = RandomValue(depth - 1) end
            return value
        end
        local function Copy(value)
            if type(value) ~= "table" then return value end
            local copy = {}
            for key, entry in pairs(value) do copy[key] = Copy(entry) end
            return copy
        end
        local equal = 0
        for index = 1, 20000 do
            local left, right = RandomValue(3), RandomValue(3)
            if index % 4 == 0 then right = Copy(left) end
            local expected = SavedValuesEqual(left, right)
            assert(lib.ValuesEqual(left, right) == expected)
            if expected and type(left) == "table" and next(left) ~= nil then equal = equal + 1 end
        end
        assert(equal > 500, "Too few equal tables to prove anything: " .. equal)
    end)

    Add("big numbers show no needless zeros and come back as one value", function()
        for value, expected in pairs({
            [0] = "0", [999] = "999", [999.5] = "999.5", [-5] = "-5", [-1500000] = "-1500000", [1000] = "1k", [1040] = "1k", [1060] = "1.1k",
            [1500] = "1.5k", [10000] = "10k", [100000] = "100k", [999949] = "999.9k", [999950] = "1m",
            [999960] = "1m", [1000000] = "1m", [1004000] = "1m", [1050000] = "1.05m", [1500000] = "1.5m",
            [10000000] = "10m", [100000000] = "100m", [1000000000] = "1000m",
        }) do
            local actual = lib.Text.FormatBigNumber(value)
            assert(actual == expected, value .. " gave " .. actual)
            assert(select("#", lib.Text.FormatBigNumber(value)) == 1)
        end
        assert(lib.Text.FormatBigNumber(nil) == "0" and lib.Text.FormatBigNumber(false) == "0")
    end)

    Add("big numbers differ from 1.1.1 only in zeros and in 1000k", function()
        local function Old(value)
            if value >= 1000000 then
                return (string.format("%.2fm", value / 1000000):gsub("0+$", ""):gsub("%.$", ""))
            elseif value >= 1000 then
                return (string.format("%.1fk", value / 1000):gsub("%.0+", ""))
            end
            return tostring(value)
        end
        local function Check(value)
            local old, new = Old(value), lib.Text.FormatBigNumber(value)
            if old == "1000k" then
                assert(new == "1m", value .. " gave " .. new)
            elseif old:sub(-1) == "m" then
                assert(new:sub(-1) == "m" and tonumber(new:sub(1, -2)) == tonumber(old:sub(1, -2)), value .. " gave " .. new)
                assert(not new:find("%.%d*0m$") and not new:find("%.m$"), value .. " gave " .. new)
            else
                assert(new == old, value .. " gave " .. new .. " instead of " .. old)
            end
        end
        for value = 0, 1100000, 7 do Check(value) end
        for value = 999000, 1011000 do Check(value) end
        for value = 1000000, 300000000, 12347 do Check(value) end
    end)

    -- Stands in for the parts of the game's zo_dialog.lua that a confirmation window uses.
    local function WithDialogs(run)
        local oldRegister, oldDialogs, oldCancel = ZO_Dialogs_RegisterCustomDialog, GAMEPAD_DIALOGS, SI_DIALOG_CANCEL
        local registered = {}
        GAMEPAD_DIALOGS, SI_DIALOG_CANCEL = { BASIC = 1 }, 5001
        ZO_Dialogs_RegisterCustomDialog = function(name, info) registered[name] = info end
        local function Show(name, data)
            local info, dialog = registered[name], { data = data }
            local text = info.mainText.text
            if type(text) == "function" then text = text(dialog) end
            local function Press(index)
                if info.buttons[index].callback then info.buttons[index].callback(dialog) end
            end
            return text, Press, info
        end
        local ok, failure = pcall(run, Show, registered)
        ZO_Dialogs_RegisterCustomDialog, GAMEPAD_DIALOGS, SI_DIALOG_CANCEL = oldRegister, oldDialogs, oldCancel
        if not ok then error(failure, 0) end
    end

    Add("a confirmation window shows its texts and passes the data to each button", function()
        WithDialogs(function(Show)
            local confirmed, declined
            lib.RegisterConfirmation("TEST_FULL", {
                title = "Delete", text = function(data) return "Delete " .. data.name .. "?" end,
                confirmText = "Yes", onConfirm = function(...) confirmed = { n = select("#", ...), ... } end,
                declineText = "No", onDecline = function(...) declined = { n = select("#", ...), ... } end,
            })
            local data = { name = "Potions" }
            local text, Press, info = Show("TEST_FULL", data)
            assert(text == "Delete Potions?" and info.title.text == "Delete" and #info.buttons == 2)
            assert(info.buttons[1].text == "Yes" and info.buttons[2].text == "No")
            Press(1)
            assert(confirmed.n == 1 and confirmed[1] == data and declined == nil)
            confirmed = nil
            Press(2)
            assert(declined.n == 1 and declined[1] == data and confirmed == nil)
            assert(Show("TEST_FULL", { name = "Glyphs" }) == "Delete Glyphs?", "The text must be made at each opening")
        end)
    end)

    Add("a confirmation window needs no decline action, name or data", function()
        WithDialogs(function(Show)
            local count, got = 0, "nothing"
            lib.RegisterConfirmation("TEST_SHORT", {
                title = 101, text = 102, confirmText = 103, onConfirm = function(data) count, got = count + 1, data end,
            })
            local text, Press, info = Show("TEST_SHORT")
            assert(text == 102 and info.title.text == 101 and info.buttons[1].text == 103)
            assert(info.buttons[2].text == SI_DIALOG_CANCEL and info.buttons[2].callback == nil)
            Press(2)
            assert(count == 0)
            Press(1)
            assert(count == 1 and got == nil)
        end)
    end)

    Add("a confirmation window has the same definition as InventoryCompanion's own", function()
        WithDialogs(function(_, registered)
            local function Text(data) return "Are you sure you want to delete '" .. data.groupName .. "'?" end
            ZO_Dialogs_RegisterCustomDialog("OWN", {
                gamepadInfo = { dialogType = GAMEPAD_DIALOGS.BASIC },
                title = { text = "Confirm Group Deletion" },
                mainText = { text = function(dialog) return Text(dialog.data) end },
                buttons = {
                    [1] = { text = "Delete", callback = function() end },
                    [2] = { text = SI_DIALOG_CANCEL, callback = function() end },
                },
            })
            lib.RegisterConfirmation("LIBRARY", { title = "Confirm Group Deletion", text = Text, confirmText = "Delete",
                onConfirm = function() end, onDecline = function() end })
            local function Shape(value)
                if type(value) == "function" then return "function" end
                if type(value) ~= "table" then return value end
                local shape = {}
                for key, entry in pairs(value) do shape[key] = Shape(entry) end
                return shape
            end
            assert(lib.ValuesEqual(Shape(registered.OWN), Shape(registered.LIBRARY)))
            local dialog = { data = { groupName = "Potions" } }
            assert(registered.OWN.mainText.text(dialog) == registered.LIBRARY.mainText.text(dialog))
        end)
    end)

    Add("a confirmation window refuses missing or wrong options and registers nothing", function()
        WithDialogs(function(_, registered)
            local function Options(changes)
                local options = { title = "T", text = "Text", confirmText = "OK", onConfirm = function() end }
                for key, value in pairs(changes) do options[key] = value ~= "missing" and value or nil end
                return options
            end
            for _, changes in ipairs({ { title = "missing" }, { text = "missing" }, { confirmText = "missing" },
                { onConfirm = "missing" }, { title = "" }, { text = {} }, { confirmText = true }, { onConfirm = "x" },
                { declineText = {} }, { onDecline = "x" } }) do
                assert(not pcall(lib.RegisterConfirmation, "BAD", Options(changes)))
            end
            assert(not pcall(lib.RegisterConfirmation, "", Options({})) and not pcall(lib.RegisterConfirmation, "BAD"))
            assert(next(registered) == nil)
            lib.RegisterConfirmation("GOOD", Options({}))
            assert(registered.GOOD ~= nil)
        end)
    end)

    Add("loading the library listens only for its own load and the two events of a fence", function()
        local events = {}
        for _, entry in ipairs(EVENT_MANAGER.registered) do
            assert(not events[entry.event], "Registered twice")
            events[entry.event] = entry.name
        end
        assert(events[EVENT_ADD_ON_LOADED] == lib.Name)
        assert(events[EVENT_OPEN_FENCE] == lib.Name .. "_Interactions" and events[EVENT_CLOSE_STORE] == events[EVENT_OPEN_FENCE])
        assert(#EVENT_MANAGER.registered == 3)
    end)

    -- Stands in for the game's state: the scene that shows, the interaction, and which bank is open.
    local function WithGame(run)
        local old = { SCENE_MANAGER, GetInteractionType, INTERACTION_VENDOR, INTERACTION_STABLE, IsBankOpen, IsGuildBankOpen }
        local game = {}
        SCENE_MANAGER = { IsShowing = function(_, name) return game.scene == name end }
        INTERACTION_VENDOR, INTERACTION_STABLE = 15, 24
        GetInteractionType = function() return game.interaction or 0 end
        IsBankOpen = function() return game.bank == true end
        IsGuildBankOpen = function() return game.guildBank == true end
        local function Fire(event)
            for _, entry in ipairs(EVENT_MANAGER.registered) do
                if entry.event == event then entry.callback(event) end
            end
        end
        local function Set(state)
            for key in pairs(game) do game[key] = nil end
            for key, value in pairs(state) do game[key] = value end
            return lib.Interactions.GetActive()
        end
        local ok, failure = pcall(run, Set, Fire)
        Fire(EVENT_CLOSE_STORE)
        SCENE_MANAGER, GetInteractionType, INTERACTION_VENDOR, INTERACTION_STABLE, IsBankOpen, IsGuildBankOpen =
            old[1], old[2], old[3], old[4], old[5], old[6]
        if not ok then error(failure, 0) end
    end

    Add("the open place is right with keyboard and gamepad, and nil after it closes", function()
        WithGame(function(Set, Fire)
            local places = lib.Interactions
            assert(Set({}) == nil)
            for _, scene in ipairs({ "bank", "houseBank", "furnitureVault", "gamepad_banking" }) do
                assert(Set({ scene = scene, bank = true }) == places.Bank, scene)
                assert(Set({}) == nil)
            end
            for _, scene in ipairs({ "store", "gamepad_store" }) do
                assert(Set({ scene = scene, interaction = INTERACTION_VENDOR }) == places.Store, scene)
                Fire(EVENT_CLOSE_STORE)
                assert(Set({}) == nil)
            end
            for _, scene in ipairs({ "inventory", "gamepad_inventory_root" }) do
                assert(Set({ scene = scene }) == places.Inventory, scene)
                assert(Set({}) == nil)
            end
            for _, scene in ipairs({ "fence_keyboard", "gamepad_store" }) do
                Fire(EVENT_OPEN_FENCE)
                assert(Set({ scene = scene, interaction = INTERACTION_VENDOR }) == places.Fence, scene)
                Fire(EVENT_CLOSE_STORE)
                assert(Set({}) == nil)
            end
        end)
    end)

    Add("a store after a fence is a store, and the keyboard's fence needs no event", function()
        WithGame(function(Set, Fire)
            local places = lib.Interactions
            local gamepadStore = { scene = "gamepad_store", interaction = INTERACTION_VENDOR }
            Fire(EVENT_OPEN_FENCE)
            assert(Set(gamepadStore) == places.Fence)
            Fire(EVENT_CLOSE_STORE)
            assert(Set(gamepadStore) == places.Store)
            Fire(EVENT_CLOSE_STORE)
            Fire(EVENT_OPEN_FENCE)
            assert(Set(gamepadStore) == places.Fence)
            Fire(EVENT_CLOSE_STORE)
            assert(Set({ scene = "fence_keyboard", interaction = INTERACTION_VENDOR }) == places.Fence)
        end)
    end)

    Add("a fence whose window has gone is no longer open, even before the game says so", function()
        WithGame(function(Set, Fire)
            local places = lib.Interactions
            for _, scene in ipairs({ "fence_keyboard", "gamepad_store" }) do
                Fire(EVENT_OPEN_FENCE)
                assert(Set({ scene = scene, interaction = INTERACTION_VENDOR }) == places.Fence, scene)
                assert(Set({}) == nil, scene)
                assert(Set({ interaction = INTERACTION_VENDOR }) == nil, scene)
                assert(Set({ scene = "inventory" }) == places.Inventory, scene)
                assert(Set({ scene = "gamepad_inventory_root" }) == places.Inventory, scene)
                Fire(EVENT_CLOSE_STORE)
            end
        end)
    end)

    Add("a guild bank, a stable, a house preview and other windows are no known place", function()
        WithGame(function(Set)
            assert(Set({ scene = "guildBank", guildBank = true }) == nil)
            assert(Set({ scene = "gamepad_guild_bank", guildBank = true, bank = true }) == nil)
            assert(Set({ scene = "gamepad_store", interaction = INTERACTION_STABLE }) == nil)
            assert(Set({ scene = "housePreview", interaction = INTERACTION_VENDOR }) == nil)
            assert(Set({ scene = "hudui" }) == nil)
        end)
    end)

    return tests
end
