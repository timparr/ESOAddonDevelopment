-- Tests of the House Markers section on the settings page. Runs after ChangesTests.lua, with the whole addon loaded and started.
local this = InventoryCompanion
local WorldMarkers = LibTimsUtilities.WorldMarkers
function GetCurrentZoneHouseId() return 0 end -- Out in the world

-- As in the specification: the name, type, default, and for sliders the lowest, the highest and the step
local specified = {
    { "enabled", "Enable House Markers", "checkbox", true },
    { "showMapPins", "Show Map Pins", "checkbox", true },
    { "showNames", "Show Names", "checkbox", true },
    { "showDepositNumbers", "Show Deposit Numbers", "checkbox", true },
    { "visibleUpTo", "Visible Up To (m)", "slider", 200, 10, 200, 5 },
    { "startFadingAt", "Start Fading At (m)", "slider", 5, 5, 200, 5 },
    { "showTextWithin", "Show Text Within (m)", "slider", 20, 2, 50, 1 },
    { "nameSize", "Name Size (%)", "slider", 100, 50, 300, 10 },
    { "depositNumberSize", "Deposit Number Size (%)", "slider", 100, 50, 300, 10 },
}

local function WithPins(arePossible, run)
    local before = WorldMarkers.ArePinsPossible
    WorldMarkers.ArePinsPossible = function() return arePossible end
    local ok, failure = pcall(run)
    WorldMarkers.ArePinsPossible = before
    if not ok then error(failure, 0) end
end

local function FindSection()
    local heading
    for _, entry in ipairs(SettingsPage) do
        if entry.type == "header" then heading = entry.name end
        if entry.name == "House Markers" then return entry.controls, heading end
    end
    error("The section isn't there")
end

local function IsGrey(control) return control.disabled ~= nil and control.disabled() end

local tests = {
    { name = "House markers page: the controls are those of the specification, under the account-wide heading", run = function()
        local controls, heading = FindSection()
        assert(heading == "Account-wide Settings", heading)
        assert(#controls == #specified)
        for index, expected in ipairs(specified) do
            local control = controls[index]
            local actual = { expected[1], control.name, control.type, control.default, control.min, control.max, control.step }
            for part = 2, 7 do assert(actual[part] == expected[part], expected[1] .. ": " .. tostring(actual[part])) end
            assert(control.type ~= "slider" or control.decimals == 0, "A typed value has to be a whole number")
            assert(control.tooltip and control.getFunc() == expected[4])
        end
        -- The profile's controls are still together under their own heading.
        for index, entry in ipairs(SettingsPage) do
            if entry.name == "Profile Settings" then
                assert(SettingsPage[index + 1].name == "Use Character Settings" and SettingsPage[index + 4].name == "Copy Full Profile")
            end
        end
    end },
    { name = "House markers page: what it saves passes the check on loading, and Defaults puts all back", run = function()
        local controls = FindSection()
        local settings = this.accountWide.houseMarkers
        for index, expected in ipairs(specified) do
            local values = expected[3] == "slider" and { expected[5], expected[6], expected[5] + 1 } or { false, true, false }
            for _, value in ipairs(values) do
                controls[index].setFunc(value)
                assert(settings[expected[1]] == value and controls[index].getFunc() == value)
                this.SettingsChecks.CheckHouseMarkers(settings, "test")
            end
        end
        for _, control in ipairs(controls) do control.setFunc(control.default) end
        assert(LibTimsUtilities.ValuesEqual(settings, this.defaultsAccount.houseMarkers))
    end },
    { name = "House markers page: all but the switch are grey while it is off, and the pins without LibMapPins", run = function()
        local controls = FindSection()
        for _, arePossible in ipairs({ true, false }) do
            WithPins(arePossible, function()
                for _, enabled in ipairs({ false, true }) do
                    controls[1].setFunc(enabled)
                    for index, control in ipairs(controls) do
                        assert(IsGrey(control) == (index > 1 and not enabled or index == 2 and not arePossible), control.name)
                    end
                end
                assert((controls[2].tooltip():find("LibMapPins", 1, true) ~= nil) == not arePossible)
            end)
        end
    end },
}

function GetHouseMarkersPageTests() return tests end
