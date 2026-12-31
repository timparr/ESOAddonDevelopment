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
    local ungrouped = { "RegisterAddon", "DisplayName", "CreateTimer" }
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

    return tests
end
