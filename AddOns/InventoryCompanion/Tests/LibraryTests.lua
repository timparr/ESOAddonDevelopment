-- InventoryCompanion on LibTimsUtilities: how it registers.
local chat = {}
function GetGameTimeMilliseconds() return 0 end
function d(text) chat[#chat + 1] = text end
local this = InventoryCompanion

function GetLibraryTests()
    local tests = {}
    local function Add(name, run) tests[#tests + 1] = { name = name, run = run } end

    Add("Library: the manifest requires it, and the start-up file comes first", function()
        assert(ManifestSource:match("## DependsOn:[^\n]* LibTimsUtilities>=%d+"), "The manifest must require LibTimsUtilities")
        assert(ManifestSource:match("\n([%w_/]+%.lua)") == "Core/Init.lua", "Core/Init.lua registers, so it loads first")
    end)

    Add("Library: the addon registers as Inventory Companion", function()
        assert(LibTimsUtilities.DisplayName(this.LibraryRegistration) == "Inventory Companion")
    end)

    Add("Library: the debug setting is read when it is needed, and is always a yes or no", function()
        local previous = this.accountWide
        for _, case in ipairs({ { false, false }, { true, true }, { "malformed", false }, { nil, false } }) do
            this.accountWide = { debugEnabled = case[1] }
            chat = {}
            LibTimsUtilities.Messages.DebugMessage(this.LibraryRegistration, "test")
            assert((#chat == 1) == case[2], "Debug message with the setting at " .. tostring(case[1]))
            for key in pairs(this.accountWide) do assert(key == "debugEnabled", "The settings must not change") end
        end
        this.accountWide = previous
    end)

    return tests
end
