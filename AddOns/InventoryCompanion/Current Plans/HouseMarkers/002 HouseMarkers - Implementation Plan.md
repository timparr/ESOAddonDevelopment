# House markers: implementation plan

Status: planned. Checked by a fresh session on 2 January 2027, and its findings are in. Approved by the coordinator on 2 January 2027.
Issue: timparr/Issues#26
Spec: [001 HouseMarkers - Specification](<001 HouseMarkers - Specification.md>)
Owner: @Tim-P
Updated: 2 January 2027

Code: the clone `C:/git/InventoryCompanion-markers`, branch `feature/house-markers-display`, from 2bc6f45 on `feature/house-markers` (timparr/Issues#279 and #280). That
branch stays where it is for mends to those two, which the coordinator announces and which are then merged into this one.
Library: the clone `C:/git/LibTimsUtilities-markers` from 0c43a28 (timparr/Issues#277), read only.
Tests and documents: this repo, on the branch it is on.
Before the build, all 656 offline tests pass with these two clones.

Paths without a folder in front are in the addon's clone. `Tests/` is `AddOns/InventoryCompanion/Tests/` in this repo.

## Subtasks

- [x] 1. Auto-Merge's check can be asked for several chests with one reading of the backpack. No change in what moves. Tested by: the
      existing chest-merge tests. Author tries it: no.
- [x] 2. The settings, with their defaults and the check on loading. Tested by: offline tests, also with the released 1.11.3 reading the
      new settings. Author tries it: no.
- [x] 3. Markers and pins in an owned house, with listeners that exist only while they are needed. Tested by: offline tests against the
      library's real code. Author tries it: in task 7.
- [x] 4. The House Markers section in Settings. Tested by: offline tests. Author tries it: no.
- [x] 5. `TESTHouseMarkers`, the walkthrough for the game. Tested by: offline, against the Test Project's real code. Author tries it: in task 7.
- [x] 6. Changelog, ReadMe and manual. Tested by: reading. Author tries it: no.
- [ ] 7. One round in the game, and what it shows put right. Author tries it: four steps, all in Grand Gallery of Tamriel.

Not in the spec, and small: a collectible's name loses the game's grammar codes, such as `^f` in German, also in the existing message "Opened ..."
and in the names that the right-click menu uses (task 1).

## What must stay true

| Rule | How the plan keeps it |
|---|---|
| With house markers off, InventoryCompanion does no work for them. | Off means no listener, no update, no set and no marker. `Stop()` takes all of it away, and the offline test compares the full list of registrations with the one from before the feature was on. |
| Away from an owned house it listens only for arriving somewhere. | `EVENT_PLAYER_ACTIVATED` is the only listener outside an owned house. All others are added after the house has been looked through, and go on the next arrival. |
| The number is what Auto-Merge moves. | Both call `BuildChestMergePlan`. The markers have no check of their own. |
| Auto-Merge behaves as it does after timparr/Issues#279, also with markers off. | Task 1 only moves the reading of the backpack to the caller. The chest-merge tests stay as they are, apart from the added argument. |
| The library knows nothing about chests. | The library isn't touched. |
| Saved settings keep their format. | One optional table with defaults in the account's settings. Schema 17 stays. |
| InventoryCompanion never requires a library version that isn't on ESOUI yet. | The manifest keeps `LibTimsUtilities>=10200` during the build. The new number goes in at the release, see "Required library version". |
| Data code never calls a panel. | `HouseMarkers.lua` is told by the game's events and by the settings page. No data file calls it. |
| The game's folder isn't touched. | Everything is in the clone. The coordinator installs. |

## Scope Creep Check

### Changed scope

None.

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `Banking/ChestMerging.lua` | What Auto-Merge moves, and moving it | `BuildChestMergePlan` gets the backpack's contents from its caller. Two small functions are exported | None | No |
| `Core/Constants.lua` | Defaults | `defaultsAccount.houseMarkers` | None | No |
| `Core/SettingsChecks.lua` | Checks of saved settings | `CheckHouseMarkers` | None | No |
| `Core/SettingsUpgrade.lua` | Checks and upgrades every saved profile before the game reads it | Calls `CheckHouseMarkers` for the account, and refuses the table in a character's profile | None | No |
| `Core/Settings.lua` | The settings page | The House Markers section | None | No |
| `Core/Init.lua` | Start-up | One line that starts the feature | None | No |
| `InventoryCompanion.txt` | Manifest | Two new files after `Banking/ChestMerging.lua`, and `LibMapPins-1.0` under `OptionalDependsOn` | None | No |
| `Project/Publishing/Source Documents/` `Changelog.bbcode`, `ReadMe-Header.bbcode`, `ReadMe-Body.bbcode`, `UserManual.bbcode` | Texts for players | See task 6 | None | No |
| [Tests/Run-RuleTests.py](<../../Tests/Run-RuleTests.py>) | Offline test runner | The new suite | None | No |
| [Tests/GroupTransferTests.lua](<../../Tests/GroupTransferTests.lua>) | Tests of transfers, with Auto-Merge | The added argument | None | No |
| [Tests/SavedVariablesTests.lua](<../../Tests/SavedVariablesTests.lua>) | Tests of saved settings, which run the real `Init.lua` with their own stand-ins | Cases for the new table, and a stand-in for `HouseMarkers` in `LoadAddon` | None | No |

`Core/Events.lua` doesn't change, see D1.

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `Banking/HouseMarkers.lua` | New | Finds the chests, assistants and vault in an owned house, and gives each its marker, text and colour |
| `Banking/AssistantRoles.lua` | New; the list is taken from Keybind Mapper's `Catalogue.ASSISTANTS` | Only data: collectible ID to role |
| [Tests/HouseMarkersTests.lua](<../../Tests/HouseMarkersTests.lua>) | New | Offline tests |
| `Tests/TESTHouseMarkers/` | New, from `Templates/Walkthrough` | The temporary try-out addon |

### Shared-library reuse and extraction assessment

| Method/process | Existing library API or addon prior art | Disposition | Rationale / follow-up |
|---|---|---|---|
| Drawing, distances, text sizes, pins, and maps that are too big | `LibTimsUtilities.WorldMarkers` | Use | That is what timparr/Issues#277 is for |
| Combining refreshes | `LibTimsUtilities.CreateRefreshQueue` | Use | As in `Core/Events.lua` |
| The number | `ChestMerging.BuildChestMergePlan` | Use | Required by the spec |
| A chest's name | `GetHouseChestName` in `ChestMerging.lua` | Use, divided in two | The part that goes from a collectible to its name also serves the vault and the assistants |
| Finding chests, assistants and the vault | `Chests.lua` of `TESTMarkers` | New code | The TEST addon proved the game's functions. Its code is throwaway |
| Assistants' roles | `KeybindMapper.Catalogue.ASSISTANTS` | Own copy of the list | See D5 |

## Current implementation and prior art

- `BuildChestMergePlan(containerBagId)` reads the whole backpack and the chest on each call, and only reads. Its result has an entry for each
  backpack stack that would move, so the number is the count of different `itemName` values in it. It changes its own copy of the chest's
  contents and never the backpack's, so one reading of the backpack can serve all chests.
- `Core/Events.lua` has one entry for each of the game's events, and its entry for changed slots feeds the tracker and the panels. It has no house chest in its filters.
  `ItemTransfersPanel.lua` and `GuildBankTransfers.lua` already register their own listeners for changed slots.
- From the game's own code (12.1.6): its furniture manager reads the placed furniture and the contents of all ten house chests directly in `EVENT_PLAYER_ACTIVATED`, so both are
  there by then. `EVENT_HOUSING_FURNITURE_PLACED` and `_REMOVED` give the collectible ID, which is 0 for ordinary furniture.
  `EVENT_HOUSING_FURNITURE_MOVED` gives only the furniture ID.
- From the log of `TESTMarkers` in houses 30 and 114:
  - A chest's furniture ID is a number like 18446744069414588993. Read as a Lua number that is "not a number", which can't be a table key and
    never equals itself. So no furniture ID is used as a key or compared with `==`.
  - `GetFurnitureIdFromCollectibleId` returns an ID for a chest that isn't placed too, so only going through the placed furniture tells what is there.
- LibAddonMenu lets a player type any number into a slider, also one between two steps, and keeps its decimals unless `decimals = 0` is given.
- Not proven: whether the game's bounds follow an assistant that walks a path, and whether `GetCollectibleNickname` is empty for an assistant that was never renamed. Tim saw
  the right labels in the try-out, but no log was kept. Task 7 records both.

## Technical options and decisions

| ID | Alternatives and trade-offs | Choice and why |
|---|---|---|
| D1 | Listeners in the registry of `Core/Events.lua`, or the feature's own | Its own, with their own names, as `ItemTransfersPanel.lua` does. The registry holds one handler for each event. Sharing its entry for changed slots would send ten more bags through the tracker's and the panels' code, and need a filter for each bag that comes and goes. |
| D2 | Count each chest by itself, spread over frames, or all in one go with the backpack read once | In one go. With 10 chests, `BuildChestMergePlan` as it is would read the backpack 10 times: about 2,100 slots and 450 in the chests. Reading it once makes that about 660. Spreading would also need an answer for a backpack that changes halfway. |
| D3 | On a change, mend only what changed, or make all markers anew | Anew when a chest, an assistant or the vault is placed or put away, which is rare. Ordinary furniture is ignored by its collectible ID of 0, so decorating costs nothing. The library replaces markers within a frame without a blink. Moving and counting change the existing markers. |
| D4 | Follow assistants once a second, as in the try-out, or more often | Every 200 ms, the library's own rhythm, and only while an assistant is placed. It is one call for each, and the marker moves only when the position has changed. Once a second would let the marker lag by more than a metre. |
| D5 | One list of assistants for InventoryCompanion and Keybind Mapper | Each addon has its own copy, with a comment that names the other. See "The list of assistants" below. |
| D6 | A flat setting for each, or one table | One table, `houseMarkers`, as `ttcIntegration` is. |
| D7 | The section in Settings as a header with nine controls, or folded in | Folded in (a submenu), like the panels and integrations, as the last item under the heading Account-wide Settings. Not after Auto-Merge Chest Stacks: on the page that one comes under Profile Settings, because the profile's controls are put in above it. |

### The list of assistants

Keybind Mapper's list (`KeybindMapper/Collectibles/Catalogue.lua`, commit e9d5cf1) has 19 assistants with five jobs: banker, merchant, fence, armory and deconstructor. Its roles came from
a mock-up and aren't checked against the game yet. That session has a check waiting for Tim's next reload and will send the corrected list. Two
assistants, Siluruz (13063) and Cammio (14204), have no known role. As the spec says, they show their full name.

- InventoryCompanion gets `Banking/AssistantRoles.lua` with the same IDs and the same words, with a capital: Banker, Merchant, Fence, Armory, Deconstructor.
- Neither addon reads the other's list, and it doesn't go into the library, as Keybind Mapper's spec says that it needs none of Tim's addons. A comment in the file names the other list.
  No check compares them (coordinator, 2 January 2027): the list changes rarely, and a missing assistant only shows its full name.
- The corrected list goes in when Keybind Mapper's session sends it. Nothing waits for it.

### Required library version

In `InventoryCompanion.txt`, `LibTimsUtilities>=10200` becomes the number with world markers, at the release, once the library is on ESOUI.
The same number goes into the line on LibTimsUtilities in `ReadMe-Header.bbcode`, and into "Before upgrading" in the changelog. Until then the build works only with the library's clone: with the
library that is on ESOUI now, `LibTimsUtilities.WorldMarkers` doesn't exist and InventoryCompanion stops while loading. So both are installed together for the try-out.

## SavedVariables changes and migration

An optional addition to the account's settings. Nothing is renamed, moved or removed, so there is no migration, and the schema stays 17.

```lua
InventoryCompanion_SavedVariables.Default["@account"]["$AccountWide"] = {
    version = 17,                  -- retained
    autoMergeChests = true,        -- retained, as everything else
    houseMarkers = {               -- new; the values are the defaults
        enabled = true,
        showMapPins = true,
        showNames = true,
        showDepositNumbers = true,
        visibleUpTo = 200,         -- metres, 10 to 200
        startFadingAt = 5,         -- metres, 5 to 200
        showTextWithin = 20,       -- metres, 2 to 50
        nameSize = 100,            -- percent, 50 to 300
        depositNumberSize = 100,   -- percent, 50 to 300
    },
}
```

- A missing table or field gets its default from `ZO_SavedVars`, which also fills tables inside tables.
- Before that, `PrepareSavedVariables` checks every account's profile. A field of the wrong type, or a number that isn't whole or is outside its range, stops the start-up and is named, as for the
  other settings. A number between two steps is allowed, because a player can type one. Unknown fields stay.
- The table in a character's profile is refused, as for `ttcIntegration`. Copying a profile doesn't touch it, because it isn't in `preferenceFields`.
- An older release ignores the table and keeps it. A test runs the code of 1.11.3 (5dd1b69) on it.
- Positions, numbers and names aren't saved.

## Data, compatibility, and failure contracts

- From the game: a house bag without a chest has collectible ID 0, and ordinary furniture too, so 0 never counts as found.
- Behind that, nothing is guarded: a mistake in a call to the library raises an error at the line that made it.
- Without LibMapPins everything works, without pins.

## Implementation tasks

### Task 1: one reading of the backpack

- Depends on: the coordinator's word. Spec coverage: AC2, AC5.
- `Banking/ChestMerging.lua`:
  - `BuildChestMergePlan(containerBagId, backpackMap)`: as now, with the backpack's contents from the caller. Both are needed.
  - Export `chest.ReadBackpack()`, which is `MapBagContentsByName(BAG_BACKPACK)`. `QueueChestMergeInstructions` passes its result.
  - Divide `GetHouseChestName(bankType)`: `chest.GetNameOfCollectible(collectibleId)` returns the nickname, or else the collectible's name through
    `zo_strformat(SI_COLLECTIBLE_NAME_FORMATTER, ...)`. `GetHouseChestName` keeps its check for 0 and calls it.
- Callers: `QueueChestMergeInstructions`, and one test.
- Verification: the chest-merge tests, with one more for a name with a grammar code. The `scans` counter of `GroupTransferTests.lua` shows that opening a chest reads as many
  bags as before.

### Task 2: settings

- Depends on: none. Spec coverage: AC4.
- `Core/Constants.lua`: `defaultsAccount.houseMarkers` as above.
- `Core/SettingsChecks.lua`: `CheckHouseMarkers(settings, context)`: nil is fine, otherwise a table whose known fields, where present, are booleans or whole
  numbers in range. Exported in `checks`. The ranges are in one table there, `checks.houseMarkerRanges`, which the sliders use too, so that the page can't offer what loading refuses.
- `Core/SettingsUpgrade.lua`, in the loop that checks every profile: the call for `$AccountWide`, and the refusal for a character, beside those of `ttcIntegration`.
- Verification in `SavedVariablesTests.lua`: no table, part of a table, a full one, each field with a wrong type, each number below, above, not whole and between two steps, an unknown field, two
  accounts of which the second is damaged and neither changes, a character's profile with the table, and 1.11.3 keeping it. That file has its own short list of defaults and a simple `ZO_SavedVars` that doesn't
  fill tables inside tables, so the case with part of a table uses the real defaults and a copy of how the game's `CopyDefaults` fills them.

### Task 3: markers

- Depends on: tasks 1 and 2. Spec coverage: AC1, AC2, AC3, AC5, AC6, AC7.
- `Banking/AssistantRoles.lua`: `this.AssistantRoles = { [267] = "Banker", ... }`.
- `Banking/HouseMarkers.lua`, `this.HouseMarkers`. Its state is local: `house`, nil away from an owned house, and otherwise
  `{ chestSet, otherSet, chests = { { bagId, furnitureId, name, marker, count, x, y, z } }, assistants = {}, vault }`.

| Function | What it does |
|---|---|
| `houseMarkers.Initialize()` | Called by `Init.lua` after `CreateSettingsPanel`. Calls `Start()` if the feature is on. |
| `Start()`, `Stop()` | `Start` registers `EVENT_PLAYER_ACTIVATED`. `Stop` unregisters it and calls `LeaveHouse()`. |
| `OnArrived()` | `LeaveHouse()`, and then, if `GetCurrentZoneHouseId() ~= 0 and IsOwnerOfCurrentHouse()`, `EnterHouse()`. |
| `EnterHouse()` | Registers the three furniture events and calls `Rebuild()` directly, as the furniture and the chests' contents are there by then. Then asks the queue once for Positions and Counts, because the try-out read the bounds only a second after the arrival. |
| `LeaveHouse()` | Nothing to do without `house`. Otherwise removes both sets, sets `house` to nil, unregisters everything but the arrival, and calls `queue.DropUnneeded()`. |
| `Rebuild()` | Removes the sets if there are any, makes both anew, and only then assigns `house`, so that `house` never exists without its sets. Goes through the placed furniture once, adds a marker for what it knows, counts, and calls `UpdateListeners()`. |
| `UpdateListeners()` | Changed slots and the full update only while there is a chest, and the update that follows assistants only while there is an assistant. |
| `UpdateCounts()` | Reads the backpack once, and for each chest `CountDeposits(bagId, backpackMap)`. Changes colour, priority and text only if the count has changed. |
| `houseMarkers.CountDeposits(bagId, backpackMap)` | The number of different `itemName` values in `BuildChestMergePlan`. Exported for the tests. |
| `UpdatePositions(things)` | Reads the position of each thing, and moves its marker if it has changed. |
| `houseMarkers.ChangeSetting(key, value)` | Called by the settings page. Checks the key, and does nothing if the value is the same, as the Defaults button also sends unchanged values. Saves the value. On and off always take effect, and the others only while `house` exists. It applies them at once: on and off through `Start` and `Stop`, names and numbers through the texts, and the rest through `ChangeOptions`. |

- **The queue:** one `LibTimsUtilities.CreateRefreshQueue(500)` with three requests: Rebuild, Positions and Counts. Each is needed while `house` exists. The first request starts the wait and later ones don't
  lengthen it, so a change shows within about half a second, and nothing runs more than twice a second however many slots change. The order of the three isn't set, so each leaves a right result by itself.
- **Turning on in the settings** calls `Start()` and then `OnArrived()`, so that it shows at once in a house.
- **The listeners:**

| Listener | Exists while | Asks for |
|---|---|---|
| `EVENT_PLAYER_ACTIVATED` | The feature is on | `OnArrived` |
| `EVENT_HOUSING_FURNITURE_PLACED`, `EVENT_HOUSING_FURNITURE_REMOVED` | In an owned house | Rebuild, if the collectible ID isn't 0 |
| `EVENT_HOUSING_FURNITURE_MOVED` | In an owned house | Positions of everything marked |
| `EVENT_INVENTORY_SINGLE_SLOT_UPDATE`, filtered by bag: the backpack, and each house chest that has a marker | A chest is marked | Counts |
| `EVENT_INVENTORY_FULL_UPDATE` | A chest is marked | Counts |
| Update every 200 ms | An assistant is marked | Positions of the assistants, directly |

- **What is found:** for each placed piece of furniture with a collectible ID that isn't 0: a chest if the ID is that of one of the bags `BAG_HOUSE_BANK_ONE` to `BAG_HOUSE_BANK_TEN` (`GetCollectibleForBag`),
  the vault if it is that of `BAG_FURNITURE_VAULT`, and an assistant if its category is `COLLECTIBLE_CATEGORY_TYPE_ASSISTANT`.
- **Where:** the middle of `HousingEditorGetFurnitureWorldBounds`, 45 cm above its top, as in the try-out.
- **The sets:** `chestSet` has `showPins` from the setting, and `otherSet` never has pins. Both have `growth = 50` (D7 of the spec), `minMapShare = 0.01`, and the five distances and sizes from the settings.
- **How they look:** gold `{ 1, 0.75, 0 }` with priority when the count isn't 0, grey `{ 0.55, 0.55, 0.55 }` without, and light blue `{ 0.4, 0.75, 1 }`, as in the try-out.
- **Text:** the name goes in the first line if names are on, and "1 deposit" or "3 deposits" in the second if numbers are on and the count isn't 0. Otherwise the line is nil. The library then draws the number at the place of the name, at
  its own size, and a pin without lines has no tooltip. An assistant's name is its nickname, or its role, or its full name.
- `Core/Init.lua`: `this.HouseMarkers.Initialize()` after `this.CreateSettingsPanel()`. `SavedVariablesTests.lua` needs its stand-in in the same commit, as 32 of its tests fail without it.
- `InventoryCompanion.txt`: `Banking/AssistantRoles.lua` and `Banking/HouseMarkers.lua` after `Banking/ChestMerging.lua`, and `LibMapPins-1.0` under `OptionalDependsOn`.
- Verification, in `HouseMarkersTests.lua`, with the real `ChestMerging.lua`, `InventoryScanner.lua` and the library's real `WorldMarkers.lua` and `WorldMarkerPins.lua`. The stand-ins are a house with furniture, bags, and an event
  manager that refuses a second registration under one name and keeps a list. Furniture IDs are "not a number" there, as in the game, so that using one as a key fails.
  - AC1: an owned house with chests, an assistant with each kind of name, the vault and ordinary furniture. Another player's house, and no house. Two houses one after the other.
  - AC2: the cases of the Auto-Merge test: a stolen stack, several stacks of one item, several items, a full chest. The number equals the different items in what Auto-Merge queues. Then the amounts are moved, and the marker is grey without a number.
    Two chests that can take the same item both count it.
  - Work: ten chests read the backpack once for each count, and 50 changed slots within half a second give one count. Ordinary furniture being placed gives none.
  - AC3: moved, placed and put away. Only the moved chest's marker changes place.
  - AC4: each setting, its effect on the options and texts at once, and names and numbers off together. Each also away from a house and with the feature off, where it is only saved. The Defaults button in all those cases.
  - AC5 and AC6: the list of registrations in all four states (off, away, owned house, back away), with a request waiting when the player leaves, and a house without chests or assistants.
    The library's own update and the waiting timer are in the list too. It is compared after one more frame, as the library stops its update in the next frame.
  - AC7: pins for chests only, in the chest's colour, and none on a map where 10 m is 0.25%, with a small stand-in for LibMapPins in this file. The one in the library's tests is local to them, and another session works there. Everything else again without LibMapPins.
  - `Check-Loading.py` against 11e3b72. It names every global that is new since then and ends with an error for it. The expected result is therefore exactly the game's names that this feature is the first to use, and nothing else:
    `GetCurrentZoneHouseId`, `IsOwnerOfCurrentHouse`, `GetNextPlacedHousingFurnitureId`, `HousingEditorGetFurnitureWorldBounds`, `GetCollectibleIdFromFurnitureId`, `GetCollectibleForBag`,
    `GetCollectibleCategoryType`, `COLLECTIBLE_CATEGORY_TYPE_ASSISTANT`, `SI_COLLECTIBLE_NAME_FORMATTER` and the three `EVENT_HOUSING_FURNITURE_` events.

### Task 4: the settings page

- Depends on: task 3. Spec coverage: AC4.
- `Core/Settings.lua`: `GetHouseMarkerControls()`, a submenu "House Markers" after Item Transfer Delay, so that it is under Account-wide Settings. The two fixed places at which the profile's controls are put in move down by one. Nine controls in the order of the spec's table, which also gives the names, steps and defaults. Each
  reads `this.accountWide.houseMarkers` and writes through `ChangeSetting`. The sliders take their range from `checks.houseMarkerRanges`, and have `decimals = 0`.
- All but the first are greyed out while the feature is off. Show Map Pins also is without LibMapPins (`WorldMarkers.ArePinsPossible()`), and its tooltip then says: "This needs the addon LibMapPins, which isn't installed or is turned off."
- The tooltip of Start Fading At says that there is no fading when it isn't less than Visible Up To. Visible Up To and the sizes say what they measure.
- Verification: each control's name, range, step and default against the spec's table, read and write, and greyed out in the three cases. Pressing Defaults gives the defaults, and the highest and lowest values of each slider pass the check on loading.

### Task 5: the walkthrough

- Depends on: tasks 3 and 4. `Tests/TESTHouseMarkers/`, from `Templates/Walkthrough`. It uses InventoryCompanion's own functions and the library's `WorldMarkers.Internal.sets` to read what is drawn.
- Its automatic part, without Tim, in the owned house: placed chests, assistants and vault against markers, each name and nickname in the log, the time that ten counts take, and every setting changed and put back.
  It also logs for some seconds each assistant's bounds and `HousingEditorGetFurnitureWorldPosition`, and whether it has a path.
- Steps in the house with the chests:
  1. Look at the markers: is there one over every chest, assistant and the vault, with the right name? `CheckStep` compares with the placed furniture.
  2. Open the chest that the step names. If no marker is gold, the step first names an item to take part of from a named chest. `CheckStep` compares the number with the different items that moved, and looks for grey.
  3. In the housing editor, put the named chest away and place it back where it stood. Is its marker above it again? `CheckStep` sees the marker go and come back.
- Step in Grand Gallery of Tamriel (house 114), which has its own map:
  4. Open the map: is there a pin where the named chest stands, and does pointing at it show its name? The addon names a chest that is placed there, or asks Tim to place one.
- The rest is proved offline or by the library's own try-out: looks, fading, sizes, walls and menus.
- Offline: every step against the Test Project's real code.

### Task 6: texts

- `Changelog.bbcode` under `[current version]`: the four points of the spec's overview, and a line on the grammar codes for players in other languages. "Before upgrading" with the library's version comes at the release.
- `ReadMe-Header.bbcode`: LibMapPins among the optional integrations. The library's version comes at the release.
- `ReadMe-Body.bbcode`: one line in the list of features, and a short part under "Bank and chest helpers".
- `UserManual.bbcode`: a part after Auto-Merge Chest Stacks with the settings, and House Markers in the list of what stays account-wide when a profile is copied.

### Task 7: one round in the game

- Depends on: all others, a clean final review, and Tim's agreement through the coordinator.
- The coordinator installs both clones' versions and `TESTHouseMarkers`, and takes out `TESTMarkers`, which draws the same markers.
- Read from the log: the time of a count. Above 10 ms with Tim's eight chests, counting is spread over frames before the release.
- Also from the log: whether the bounds follow an assistant that walks. If they stay put and the position moves, the marker uses the position, with the height from the bounds. If no assistant there has a path, that
  part of the spec stays unproven in the game, and the report says so.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Expected result | Actual result |
|---|---|---|---|---|
| AC1 | 3, 7 | Offline, in-game House step 1 | A marker for each in an owned house, none elsewhere | not run yet |
| AC2 | 1, 3, 7 | Offline, in-game House step 2 | The number is what moves, then grey | not run yet |
| AC3 | 3, 7 | Offline, in-game House step 4 | The marker follows without a reload | not run yet |
| AC4 | 2, 3, 4 | Offline, and the automatic part in the game | Each setting works at once and survives a reload | not run yet |
| AC5 | 3 | Offline | Nothing registered or drawn, and Auto-Merge's tests pass | not run yet |
| AC6 | 3 | Offline | Only the arrival | not run yet |
| AC7 | 3, 7 | Offline, in-game House step 5 | A pin for each chest on the house's own map, none on a zone's | not run yet |

Offline, with `GIT_ALTERNATE_OBJECT_DIRECTORIES=C:/git/InventoryCompanion-structure/.git/objects`:

```
python AddOns/InventoryCompanion/Tests/Run-RuleTests.py --addon-root C:/git/InventoryCompanion-markers --library-root C:/git/LibTimsUtilities-markers
python AddOns/InventoryCompanion/Tests/Check-Loading.py C:/git/InventoryCompanion-markers 11e3b72 --library-root C:/git/LibTimsUtilities-markers
```

Once the new suite is in, the runner needs a library with world markers. Against the game's folder it fails until both new versions are installed there.

## Implementation record and deviations

Built on 2 January 2027 on `feature/house-markers-display`: tasks 1 to 4 (30372bb, ca280ee, and the two commits after them). Offline, 675 tests pass, 19 of them new, and
`Check-Loading.py` names exactly the expected 12 names. 22 deliberate mistakes in the code were each noticed by at least one test.

- Entering a house always registers its listeners anew, so there is no separate `UpdateListeners`. `Rebuild` is `LeaveHouse` and then `EnterHouse`.
- Turning on in the settings also asks for positions and counts once more, as an arrival does.
- The sliders' names end with their unit, "(m)" or "(%)", like "Item Transfer Delay (ms)". The specification's names have none.
- The page has its own test file, `HouseMarkersPageTests.lua`, as it needs the whole addon loaded.
- The tests in this repo now need the new code. Against `feature/house-markers` at 2bc6f45, or the game's folder, the runner stops or fails until the new version is there.
- Task 5, the walkthrough: all four steps can be done in one house, as all eight chests now stand in Grand Gallery of Tamriel (house 114), which has its own map. The
  addon names no house number and works in any owned house with a chest. It depends on LibMapPins, because the Test Project loads only what is ticked and what that needs.
- It has its own test file, `HouseMarkersWalkthroughTests.lua`, which uses the house of `HouseMarkersTests.lua` and the installed Test Project's real `GuidedTests.lua`. 682 tests pass.
  Of 12 deliberate mistakes in the walkthrough, 11 were noticed, two of them after the tests were extended. The twelfth was a condition that did nothing, which is gone.
- Task 6, the texts: Tim saved all four on 2 January 2027. House Markers is written as a headline feature, as in earlier releases: first in the changelog, and at the top of the ReadMe in
  place of Tamriel Trade Centre, with a part of its own further down. The changelog's line on the right-click menu may still change with timparr/Issues#280.
- Tim then dropped the user manual, as it wasn't published anywhere. Three of its points went into the ReadMe. It is in Git up to 63109a0.
- Without LibMapPins, Show Map Pins stays greyed out with the reason in its tooltip. Tim considered a line of text on the page and decided against it.

### Final review

Round 1, 2 January 2027, by a fresh session on 18bb715 and ee06360: nothing serious, and no finding in the addon's own code. Mended afterwards in ac01434 and a323a53. The coordinator read all the mends and ran the tests
on 2 January 2027, and found them good. That ends the final review. The mends:

- The walkthrough's automatic part puts a setting back whatever fails, also when applying the change or putting it back raises an error.
- Step 2 asks for one action at a time and names the chest and the item, also with nothing to take out of a chest or with a full backpack.
- Step 3 has the chest placed back where it stood. A chest that a stopped run left put away is asked for first, also after a reload. The marker gets two seconds to come back.
- The addon no longer asks for the position of anything between a chest, an assistant or the vault being placed or put away and the rebuild half a second later. The game's source
  doesn't show what it returns for something that is gone.
- The changelog's line on grammar codes now names the message in which they showed.

After the mends, 686 offline tests pass, and `Check-Loading.py` still names exactly the expected 12 names.

### One guided test for the whole round (version 2.0.1, later 2.1.0 and 2.2.0)

`TESTHouseMarkers` now holds everything that Tim does in the game, also for timparr/Issues#277, #279 and #280. Its lists, in order: Colours (8 steps) and Speed (1), which the session for
timparr/Issues#277 wrote in `WorldMarkers.lua`, Menu (3), and House (5).

- Everything there is to read stands in the test window, and nothing in the chat. When the addon sees that a step can't pass, the window says why and the step stays open. That is in the template
  `Templates/Walkthrough` too.
- The window stands above the game's own windows, and moves to another corner when it covers a bag, the item menu or a chest's pin.
- The button for the automatic tests runs two that work anywhere. The ones that need the house run by themselves in the first House step.
- The chest's menu step is in the House list, as storage chests only open there.
- A step with nothing to try, such as an empty craft bag, says so and asks for Pass. The log then has SKIPPED with the reason.
- From 2.2.0 on, the lists Colours and Speed are one list, Markers: one dot, four pictures of pairs, and the speed.
- From 2.1.0 on, the log has the names, label, bounds, position and marker of every assistant, whenever one is placed, renamed or walks (`Assistants.lua`).
- It depends on Master Merchant, so that ticking TEST House markers loads it, with everything that it needs.
- `Check-Loading.py` now names 14 names: the 12 above, and `ZO_Menu` and `ZO_Menu_ExitItem` of timparr/Issues#280.

702 offline tests pass. The window's place and layer, and the real menu with Master Merchant, aren't proven outside the game.
