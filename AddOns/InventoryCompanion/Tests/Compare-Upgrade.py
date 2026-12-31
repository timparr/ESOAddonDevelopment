"""Upgrade the same saved settings with two versions of the addon, and check that nothing differs.

python Compare-Upgrade.py ADDON_ROOT BEFORE [AFTER] [--data FILE ...] [--library-root FOLDER]
BEFORE and AFTER are commits or tags; without AFTER, the files in ADDON_ROOT are used as they are.
The cases are made up. --data adds saved settings files, which are only read; of those, nothing but counts is printed.
"""
import argparse
import re
import subprocess
from pathlib import Path

from lupa.lua51 import LuaRuntime

from library_source import LibrarySource, addon_folder

parser = argparse.ArgumentParser()
parser.add_argument("addon_root", type=Path)
parser.add_argument("before")
parser.add_argument("after", nargs="?")
parser.add_argument("--data", type=Path, nargs="*", default=[])
parser.add_argument("--library-root", type=Path, help="LibTimsUtilities checkout (defaults to the MAS addon profile).")
args = parser.parse_args()
library = LibrarySource(addon_folder("LibTimsUtilities", args.library_root))

MODULES = ["Core/Init.lua", "Core/DiagnosticLog.lua", "Core/Constants.lua", "Core/InventoryScanner.lua",
    "Core/FCOItemSaver.lua", "Core/TamrielTradeCentre.lua", "Banking/CurrencyHelper.lua",
    "Banking/ProgressBarResources.lua", "Tracking/ItemFilters.lua", "Tracking/ItemDatabase.lua"]

STUBS = r"""
local nextConstant = 1000
setmetatable(_G, { __index = function(_, name)
    if type(name) == "string" and name:match("^[A-Z][A-Z0-9_]*_[A-Z0-9_]+$") then
        nextConstant = nextConstant + 1; rawset(_G, name, nextConstant); return nextConstant
    end
end })
CURT_ITERATION_BEGIN, CURT_ITERATION_END = 1, 12
CURRENCY_LOCATION_CHARACTER, CURRENCY_LOCATION_BANK, CURRENCY_LOCATION_ACCOUNT = 1, 2, 3
messages, SLASH_COMMANDS = {}, {}
local function Nothing() end
EVENT_MANAGER = { RegisterForEvent = Nothing, UnregisterForEvent = Nothing, RegisterForUpdate = Nothing,
    UnregisterForUpdate = Nothing }
CALLBACK_MANAGER = { FireCallbacks = Nothing, RegisterCallback = Nothing }
function d(text) messages[#messages + 1] = tostring(text) end
function GetDisplayName() return "@Someone" end
function GetTimeStamp() return 1 end
function GetGameTimeMilliseconds() return 0 end
function GetAPIVersion() return 101051 end
function GetUnitName() return "test" end
function GetCurrentCharacterId() return "1" end
function GetCurrencyName(id) return "Currency " .. id end
function IsCurrencyValid() return true end
function ShouldShowCurrencyInCurrencyPanel() return true end
function GetCurrencyPlayerStoredLocation(id) return id <= 4 and CURRENCY_LOCATION_CHARACTER or CURRENCY_LOCATION_ACCOUNT end
function CanCurrencyBeStoredInLocation() return true end
function ZO_CreateStringId() end
function zo_strformat(_, text) return text end
function zo_strlower(text) return string.lower(text) end

function write(value, seen)
    if type(value) == "string" then return string.format("%q", value) end
    if type(value) == "number" then return string.format("%.17g", value) end
    if type(value) ~= "table" then return type(value) == "function" and "function" or tostring(value) end
    seen = seen or {}
    if seen[value] then return "cycle" end
    seen[value] = true
    local parts = {}
    for key, child in pairs(value) do parts[#parts + 1] = "[" .. write(key, seen) .. "]=" .. write(child, seen) end
    seen[value] = nil
    table.sort(parts)
    return "{" .. table.concat(parts, ",") .. "}"
end
"""

# Builds one account in the shape that its version had. A variant changes it, or names a deliberate fault.
CASES = r"""
local function Order(key)
    return { contexts = { backpack = { display = { "ac:Native", "ic:" .. key, "ic:__ic_other" },
        matching = { "ic:" .. key, "ac:Native" }, hidden = { ["ac:Native"] = true },
        displayPositions = { ["ic:" .. key] = 2 } } } }
end

local function Profile(version, name, builtin)
    local grouped = version < 17
    local profile = {
        version = version, keep = "untouched " .. name, bankItemDelay = 250, accountWideListBackup = { old = true },
        filterShow = false, filterMute = true, progressBarAlertColors = { warning = { r = 1, g = 0.5, b = 0, a = 1 } },
        trackedItems = { [101] = { mode = 2 }, [102] = { display = { show = true, bank = true } }, [103] = { mode = 3 } },
        trackedRules = {
            custom = { displayName = "Custom", addedPatterns = { "Rune*", "-Old rune" },
                display = grouped and { group = false, notify = true, bank = true }
                    or { displayMode = "headingOnly", notifyHud = true } },
            second = { displayName = "Second", patterns = { "b", "a" }, display = grouped and { group = true } or {} },
            [builtin] = { addedPatterns = { "Extra*" }, removedPatterns = { "nothing" }, display = { isExpanded = false } },
        },
    }
    if version >= 5 then
        profile.trackedRules.custom.autoCategoryEnabled = true
        profile.autoCategoryOrder = Order("custom")
        if version >= 6 then profile.autoCategorySetupComplete = true end
        profile.autoCategoryIntegrationEnabled = true
    end
    local currencies = {
        [1] = { showCompact = true, notify = true, order = grouped and 5 or nil,
            locations = { [1] = { hidden = true, order = grouped and 2 or nil }, [2] = { hidden = false } } },
        [2] = { locations = { [1] = { order = grouped and 3 or nil }, [2] = { order = grouped and 1 or nil } } },
        [77] = { hidden = true, locations = { [3] = { order = grouped and 4 or nil } } },
    }
    local capacities = { bag = { order = grouped and 2 or nil, notify = true }, bank = { showCompact = false } }
    if version < 11 then
        profile.showTrackedItemsPanel, profile.trackerMaxRows, profile.trackerOffsetX = false, 12, -40
        profile.currencyOffsetX, profile.currencyOffsetY, profile.currencyGridColumns = 5, 6, 2
        profile.currencyPreferences, profile.capacityPreferences = currencies, capacities
        profile.progressBarPreferences = {
            ["capacity:bag"] = { showBar = true, offsetX = 11, offsetY = 12, warningThreshold = 0.99, dangerThreshold = 0.5 },
            ["currency:1"] = { showBar = false, normalColor = { r = 0, g = 1, b = 0, a = 1 } },
        }
    else
        profile.PanelSettings = {
            Tracker = { trackerMaxRows = 15, Layout_NoScene = { offsetX = -5 },
                Layout_BankScene = { ["42"] = { offsetX = 1, offsetY = 2 } } },
            Currency = { currencyGridColumns = 4, currencyPreferences = currencies, capacityPreferences = capacities },
            ["capacity:bag"] = { showBar = true, Layout_NoScene = { offsetX = 3, offsetY = 4 } },
        }
        if not grouped then
            profile.PanelSettings.Currency.summaryOrder = { "currency:2", "group:custom", "capacity:bag", "group:gone" }
            profile.trackedRules.custom.icon = "/esoui/art/icons/icon_missing.dds"
            profile.trackedRules.custom.iconColor = { 1, 0.5, 0, 1 }
            profile.trackedRules.second.summary = { show = "both" }
        end
    end
    if version >= 14 then
        profile.itemListInitialized = true
        profile.trackedRules.custom.transferEnabled = true
    end
    if version >= 15 then
        profile.trackedRules.second.markerConditions = { include = { 9 }, exclude = {} }
    end
    if name ~= "$AccountWide" then
        profile.useCharacterItemList = true
        profile.itemTransfersPanelOpen = { bank = true }
    end
    return profile
end

variants = {
    plain = function() end,
    accountOnly = function(account) account.character = nil end,
    characterUnused = function(account)
        account.character.useCharacterItemList = false
        account.character.itemListInitialized = nil
    end,
    characterEmpty = function(account, version)
        account.character = { version = version, useCharacterItemList = false }
    end,
    mixedVersions = function(account) account.character = Profile(11, "character", builtinKey) end,
    renamedBuiltIn = function(account)
        account["$AccountWide"].trackedRules.custom.displayName = builtinName
        account["$AccountWide"].trackedRules[builtinKey] = nil
    end,
    deletedBuiltIn = function(account)
        account["$AccountWide"].trackedRules[builtinKey] = { deletedBuiltIn = true }
    end,
    fcoGroups = function(account)
        for name, profile in pairs(account) do
            profile.fcoTestGroupsCreated = true
            profile.trackedRules[fcoKey] = { displayName = "Mine", addedPatterns = { "*writ*" }, display = { notifyChat = true } }
        end
        account["$AccountWide"].fcoIntegrationState = "enabled"
    end,
    noPreferences = function(account)
        for _, profile in pairs(account) do
            profile.PanelSettings, profile.currencyPreferences, profile.capacityPreferences = nil, nil, nil
            profile.progressBarPreferences, profile.trackedRules, profile.trackedItems = nil, nil, nil
            profile.autoCategoryOrder = nil
        end
    end,
    damagedRule = function(account) account.character.trackedRules.custom.display.show = "yes" end,
    damagedOrder = function(account) account["$AccountWide"].autoCategoryOrder = { contexts = { nowhere = {} } } end,
    damagedPanel = function(account) account["$AccountWide"].PanelSettings = { Currency = { summaryOrder = { "nonsense" } } } end,
    obsoleteOrder = function(account)
        account["$AccountWide"].PanelSettings = { Currency = { currencyPreferences = { [1] = { order = 1 } }, summaryOrder = {} } }
    end,
    bothDisplayModes = function(account)
        account["$AccountWide"].trackedRules.custom.display = { displayMode = "grouped", group = true }
    end,
    displayModeInOldData = function(account)
        account["$AccountWide"].trackedRules.custom.display = { displayMode = "grouped" }
    end,
    unknownDisplayMode = function(account)
        account["$AccountWide"].trackedRules.custom.display = { displayMode = "sideways" }
    end,
    badIcon = function(account) account["$AccountWide"].trackedRules.custom.icon = "not a picture" end,
}

function BuildCase(version, variant)
    local account = { ["$AccountWide"] = Profile(version, "$AccountWide", builtinKey),
        character = Profile(version, "character", builtinKey) }
    variants[variant](account, version)
    _G[InventoryCompanion.SettingsName] = { Default = { ["@Someone"] = account } }
end
"""

RUN = r"""
local this, failures = InventoryCompanion, {}
this.AutoCategoryIntegration = { Fail = function(failure) failures[#failures + 1] = tostring(failure) end }
this.FCOItemSaver.RegisterBuiltInGroups()
local steps = {}
local function Step(name, run)
    local ok, result = pcall(run)
    steps[#steps + 1] = name .. " " .. tostring(ok) .. " " .. (ok and write(result) or tostring(result))
    return ok
end
upgraded = Step("upgrade", this.PrepareSavedVariables)
steps[#steps + 1] = write(_G[this.SettingsName])
loaded = false
if upgraded then
    -- What the game does next: it hands the addon its profiles, which are then checked and read.
    local _, account = next(_G[this.SettingsName].Default)
    this.accountWide = account["$AccountWide"] or {}
    this.accountWide.debug = this.accountWide.debug or {}
    loaded = true
    for name, profile in pairs(account) do
        if name ~= "$AccountWide" then
            this.character = profile
            loaded = Step("check", this.ValidateSavedRuleProfiles) and loaded
            loaded = Step("groups", this.GetRuntimeRules) and loaded
            this.InvalidateRuleCache()
        end
    end
    steps[#steps + 1] = write(_G[this.SettingsName])
    Step("again", this.PrepareSavedVariables)
    steps[#steps + 1] = write(_G[this.SettingsName])
end
steps[#steps + 1] = write(failures)
steps[#steps + 1] = write(messages)
result = table.concat(steps, "\n")
"""


def read_version(commit):
    sources = {}
    for name in MODULES:
        if commit is None:
            sources[name] = (args.addon_root / name).read_text(encoding="utf-8-sig")
        else:
            sources[name] = subprocess.check_output(
                ["git", "show", f"{commit}:{name}"], cwd=args.addon_root).decode("utf-8-sig")
    return sources


def upgrade(sources, prepare):
    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(STUBS)
    library.load(lua)
    for name in MODULES:
        lua.execute(sources[name], name=name)
    lua.execute("""
        builtinKey, fcoKey = nil, "__ic_fco_deconstruct"
        for key, rule in pairs(InventoryCompanion.preLoadedRulesets) do
            if not rule.isVirtual and (builtinKey == nil or key < builtinKey) then builtinKey = key end
        end
        builtinName = InventoryCompanion.preLoadedRulesets[builtinKey].displayName
    """)
    prepare(lua)
    lua.execute(RUN)
    # Line numbers in a message move when code above them goes.
    text = re.sub(r'(\.lua\\?"?\]?):\d+:', r"\1:", lua.globals().result)
    return text, bool(lua.globals().upgraded), bool(lua.globals().loaded)


def made_up(version, variant):
    def prepare(lua):
        lua.execute(CASES)
        lua.globals().BuildCase(version, variant)
    return prepare


before, after = read_version(args.before), read_version(args.after)
probe = LuaRuntime()
probe.execute(CASES)
variants = sorted(probe.globals().variants.keys())
versions = list(range(1, 19))
different, upgraded, stopped = [], 0, 0
plain_ok = set()
for version in versions:
    for variant in variants:
        old = upgrade(before, made_up(version, variant))
        new = upgrade(after, made_up(version, variant))
        if old != new:
            different.append(f"version {version}, {variant}")
            pair = next(((a, b) for a, b in zip(old[0].split("\n"), new[0].split("\n")) if a != b), None)
            if pair:
                at = next((i for i, (a, b) in enumerate(zip(*pair)) if a != b), min(map(len, pair)))
                print(f"DIFFERS {different[-1]}:\n  before ...{pair[0][max(0, at - 60):at + 100]}\n  after  ...{pair[1][max(0, at - 60):at + 100]}")
        upgraded += old[1]
        stopped += not old[1]
        if variant == "plain":
            if old[2]:
                plain_ok.add(version)
            else:
                print(f"version {version} stops: {old[0].splitlines()[0][:230]}")
print(f"{len(versions) * len(variants)} made-up cases: {upgraded} upgraded, {stopped} stopped, {len(different)} different")
expected = set(range(1, 12)) | {14, 15, 16, 17}
assert plain_ok == expected, f"the plain case must load for exactly the supported versions, not {sorted(plain_ok)}"
for number, path in enumerate(args.data, 1):
    text = path.read_text(encoding="utf-8-sig")
    old, new = (upgrade(sources, lambda lua: lua.execute(text)) for sources in (before, after))
    print(f"file {number}: upgraded={old[1]}, loaded={old[2]}, {'same' if old == new else 'DIFFERENT'}")
    if old != new:
        different.append(f"file {number}")
raise SystemExit(1 if different else 0)
