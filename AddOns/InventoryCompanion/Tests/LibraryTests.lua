-- InventoryCompanion on LibTimsUtilities: how it registers, and that the library does what the addon's own code did.
-- OldUtilsSource and OldPanelLayoutSource are the addon's files from the last commit before the move.
local currentTime, chat, alerts = 0, {}, {}
function GetGameTimeMilliseconds() return currentTime end
function d(text) chat[#chat + 1] = text end
SOUNDS = { NONE = "none" }
CSA_CATEGORY_SMALL_TEXT, CENTER_SCREEN_ANNOUNCE_TYPE_DISPLAY_ANNOUNCEMENT = 1, 2
CENTER_SCREEN_ANNOUNCE = {}
function CENTER_SCREEN_ANNOUNCE:CreateMessageParams(category, sound)
    local params = { category = category, sound = sound }
    function params:SetText(text) self.text = text end
    function params:SetCSAType(value) self.csaType = value end
    function params:MarkSuppressIconFrame() self.suppressed = true end
    return params
end
function CENTER_SCREEN_ANNOUNCE:DisplayMessage(params)
    alerts[#alerts + 1] = table.concat({ params.category, params.sound, params.csaType,
        tostring(params.suppressed), params.text }, "/")
end

local this = InventoryCompanion

local function LoadOldUtils()
    InventoryCompanion = { DisplayName = this.DisplayName, accountWide = { debugEnabled = false } }
    assert(loadstring(OldUtilsSource, "old Core/Utils.lua"))()
    local old = InventoryCompanion
    InventoryCompanion = this
    return old
end

local function Same(expected, actual, what)
    assert(#expected == #actual, what .. ": " .. #expected .. " before, " .. #actual .. " now")
    for index, value in ipairs(expected) do
        assert(value == actual[index], what .. " " .. index .. ": " .. value .. " / " .. tostring(actual[index]))
    end
end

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

    Add("Library: a long series of messages reaches chat and HUD as before", function()
        local names = { "UserMessage", "UserWarning", "UserError" }
        local function Run(start, send)
            local seed = 7
            local function Random(limit) seed = (seed * 1103515245 + 12345) % 2147483648; return math.floor(seed / 65536) % limit end
            -- Both get the same times. Each series starts long after the last, as the library's limit lasts from one to the next.
            chat, alerts, currentTime = {}, {}, start
            for index = 1, 3000 do
                currentTime = currentTime + ({ 0, 100, 499, 500, 2000, 2999, 3000, 9000 })[Random(8) + 1]
                local message = Random(4) > 0 and "message " .. Random(3) or nil
                local alert = Random(3) > 0 and "alert " .. Random(2) or nil
                send(names[Random(3) + 1], message, alert, Random(2) == 0)
            end
            return chat, alerts
        end
        for series, debugEnabled in ipairs({ false, true }) do
            local old = LoadOldUtils()
            old.accountWide.debugEnabled = debugEnabled
            local oldChat, oldAlerts = Run(series * 100000000, function(name, ...) old.Utils[name](...) end)
            local previous = this.accountWide
            this.accountWide = { debugEnabled = debugEnabled }
            local newChat, newAlerts = Run(series * 100000000, function(name, ...)
                LibTimsUtilities.Messages[name](this.LibraryRegistration, ...)
            end)
            this.accountWide = previous
            assert(#oldChat > 1000 and #oldAlerts > 200, "The series must reach both places")
            Same(oldChat, newChat, "Chat line")
            Same(oldAlerts, newAlerts, "Alert")
        end
    end)

    Add("Library: numbers are as before, apart from needless zeros in millions", function()
        local old = LoadOldUtils().Utils
        local new = LibTimsUtilities.Text.FormatBigNumber
        assert((new(nil)) == "0")
        for _, value in ipairs({ -5, 0, 1, 999, 1000, 1049, 1050, 1234, 2000, 45600, 999900, 1230000, 1050000,
            12340000, 987650000 }) do
            local before, now = (old.FormatBigNumber(value)), (new(value))
            assert(before:gsub("0+m$", "m"):gsub("%.m$", "m") == now or before == now, value .. ": " .. before .. " / " .. now)
        end
    end)

    Add("Library: the open place is recognised as before", function()
        INTERACTION_VENDOR = 15
        local showing, bankOpen, interaction, dialogHidden = {}, false, 0, true
        SCENE_MANAGER = { IsShowing = function(_, name) return showing[name] == true end }
        function IsBankOpen() return bankOpen end
        function GetInteractionType() return interaction end
        ZO_StoreDefaultDialog = { IsHidden = function() return dialogHidden end }
        local old = LoadOldUtils().Utils
        local answers = {}
        for _, scene in ipairs({ "none", "store", "gamepad_store", "bank", "gamepad_bank", "inventory", "gamepad_inventory" }) do
            showing = { [scene] = true }
            for _, kind in ipairs({ 0, INTERACTION_VENDOR }) do
                for _, bank in ipairs({ false, true }) do
                    for _, hidden in ipairs({ false, true }) do
                        interaction, bankOpen, dialogHidden = kind, bank, hidden
                        local answer = this.Utils.GetActiveInteraction()
                        assert(answer == old.GetActiveInteraction(), "Place while showing " .. scene)
                        assert(this.Utils.IsItemInteractionActive() == old.IsItemInteractionActive())
                        answers[answer or "nothing"] = true
                    end
                end
            end
        end
        for _, answer in ipairs({ "bank", "store", "fence", "inventory", "nothing" }) do assert(answers[answer], answer) end
    end)

    Add("Library: overlap and clamp give the same results as the addon's own did", function()
        local source = assert(OldPanelLayoutSource:match("local function Intersects.-\nend\n\nlocal function Clamp.-\nend\n"))
        local oldIntersects, oldClamp = assert(loadstring(source .. "return Intersects, Clamp"))()
        local new, seed, overlaps = LibTimsUtilities.Geometry, 3, 0
        local function Random(limit) seed = (seed * 1103515245 + 12345) % 2147483648; return math.floor(seed / 65536) % limit end
        local function Rect() return { x = Random(40) - 10, y = Random(40) - 10, width = Random(20), height = Random(20) } end
        for index = 1, 20000 do
            local a, b, padding = Rect(), Rect(), ({ 0, 5 })[Random(2) + 1]
            local before = oldIntersects(a, b, padding)
            assert(before == new.Intersects(a, b, padding))
            if before then overlaps = overlaps + 1 end
            assert(oldClamp(a.x, a.width, b.width) == new.Clamp(a.x, a.width, b.width))
        end
        assert(overlaps > 1000 and overlaps < 19000)
    end)

    return tests
end
