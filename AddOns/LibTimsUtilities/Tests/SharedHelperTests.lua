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
    local ungrouped = { "RegisterAddon", "DisplayName", "CreateTimer", "ValuesEqual" }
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

    return tests
end
