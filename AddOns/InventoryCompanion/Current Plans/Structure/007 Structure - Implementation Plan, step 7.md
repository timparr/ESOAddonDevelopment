# InventoryCompanion structure: implementation plan for step 7

Status: approved by the coordinator on 1/1/27 as written, D1 to D3 included. Built, reviewed clean and in `main` (2e479ea).
Issue: timparr/Issues#205
Spec: [001 Structure - Specification](<001 Structure - Specification.md>)
Pattern, file names and check scripts: [002 Structure - Implementation Plan](<002 Structure - Implementation Plan.md>)
Code: branch `feature/structure`, after step 6. The trial and all numbers below are from 1375bb4 (step 5, in review while this was written).
Mode: quiet build. Tim tries nothing during it.
Owner: @Tim-P
Updated: 1/1/27

Three jobs exist twice. Step 7 makes one of each, and what the player sees stays the same. Step 6 touches none of the code concerned.

## Subtasks

- [x] 1. Three new tests in `AutoCategoryIntegrationTests.lua` (see "New tests"). Tested by: the whole suite on the unchanged addon.
- [x] 2. `GetAutoCategoryProfile` goes. The tests that use it change with it, as some put their own function in its place. Tested by: all checks.
- [x] 3. One `InstallExternalHooks`. Tested by: all checks.
- [x] 4. One `ShowInitialSetup`. Tested by: all checks. Then **stop** and report the exact commits for the review.

Each subtask is a commit of its own. No file is added, so the manifest and the addon's notes for Claude stay as they are.

## Job 1: which profile is in use

`Core/CurrentSettings.lua`, old:

```lua
function this.GetSettingsProfile()
    if this.character.useCharacterItemList then return this.character end
    return this.accountWide
end

function this.GetAutoCategoryProfile()
    if this.character.useCharacterItemList then return this.character end
    return this.accountWide
end
```

New: only `GetSettingsProfile`. The 28 calls of the other one, in 14 files, call it instead. `GetSettingsProfile` is the name that stays, as most places use it already and it fits every use.

**What proves that it does the same:**
- The bodies are the same, word for word, and no addon code puts another function in the place of either.
- When the name is changed in the old files by a plain search and replace, the result is the same as the new files, byte for byte. In `CurrentSettings.lua` the second function is also gone.

## Job 2: following AutoCategory's changes

`Tracking/AutoCategorySync.lua`, old:

```lua
local hooksInstalled = false
local InstallExternalHooks          -- line 40, given its value at 240 and again at 720

InstallExternalHooks = function()
    if hooksInstalled then return end
    -- five hooks
    hooksInstalled = true
end

local renameHookInstalled = false

local originalInstallExternalHooks = InstallExternalHooks
InstallExternalHooks = function()
    originalInstallExternalHooks()
    if renameHookInstalled then return end
    -- the hook for a renamed category
    renameHookInstalled = true
end
```

New, together and above the first function that calls it:

```lua
local hooksInstalled = false
local function InstallLifecycleHooks()
    if hooksInstalled then return end
    -- five hooks
    hooksInstalled = true
end

local renameHookInstalled = false
local function InstallRenameHook()
    if renameHookInstalled then return end
    -- the hook for a renamed category
    renameHookInstalled = true
end

local function InstallExternalHooks()
    InstallLifecycleHooks()
    InstallRenameHook()
end
```

**What proves that it does the same:**
- Both bodies are the same as the old ones, word for word. A script compared them.
- Both callers (`OnEnablementChanged` and `RegisterPlugin`) run after the whole file has loaded, so they always got the second version. It ran the same two parts in the same order.
- Each part keeps its own mark that it is done. So if AutoCategory lacks the function for renaming, the five hooks are still installed, the integration still stops with the same message, and a retry still doesn't install the five again.

## Job 3: the set-up window

`Tracking/AutoCategoryWindows.lua`, old:

```lua
function integration.ShowInitialSetup(resetExpected)
    -- registers the window the first time, and shows it
end

-- the loop that wraps nine functions; ShowInitialSetup isn't one of them

local showInitialSetup = integration.ShowInitialSetup
function integration.ShowInitialSetup(resetExpected)
    if resetExpected ~= nil then return showInitialSetup(resetExpected) end
    return integration.Run(showInitialSetup)
end
```

New, above the loop:

```lua
local function ShowSetupDialog(resetExpected)
    -- registers the window the first time, and shows it
end

-- The reset passes its data. It must work after a failure too, when Run refuses.
function integration.ShowInitialSetup(resetExpected)
    if resetExpected ~= nil then return ShowSetupDialog(resetExpected) end
    return integration.Run(ShowSetupDialog)
end
```

**What proves that it does the same:**
- The body of `ShowSetupDialog` is the old one, word for word. A script compared them.
- Both callers (the confirmation of the reset, and `SetAutoCategoryIntegrationEnabled`) run after the file has loaded, and look the function up when they run. So they always got the second version, which has the same two lines.
- It still isn't in the loop, so the performance report doesn't time it, as today.

One thing differs that only a developer can see: in Debug Mode, the list of calls in a failure report shows other function names and line numbers.

## New tests

I put 11 faults into copies of the trial, in the lines that change. The tests that exist missed six of them. With these three, every fault is noticed, and the trial without a fault passes:

- **"AutoCategory hooks are installed once, also when the integration is turned off and on again"** also checks their order.
- **"AutoCategory without its rename function stops the integration, and a retry adds only that hook"**
- **"AutoCategory setup reports a failure instead of raising it, and only a reset opens it after one"**

All three pass on the unchanged addon and on the trial.

## What the check scripts list

- `Compare-Moves.py` against the commit before subtask 2: 25 changed, 6 missing, 3 new. Of the changed ones, 23 differ only in the name of job 1. The other two are `InstallExternalHooks` and `ShowInitialSetup`. Three of the missing ones are the old copies, one is `GetAutoCategoryProfile`, and two are the local names that held the first versions.
- `Check-Loading.py` reports one problem, which is the purpose of job 1: "InventoryCompanion.GetAutoCategoryProfile is gone".
- Calls between files: no change, with 333 one-way pairs and 47 two-way pairs on 1375bb4.

## Scope check

| File | Change | Does its job change? |
|---|---|---|
| `Core/CurrentSettings.lua` | Loses the second function. | No |
| 14 files that call it | One name, 28 times. | No |
| `Tracking/AutoCategorySync.lua`, `Tracking/AutoCategoryWindows.lua` | Jobs 2 and 3. Both are also among the 14. | No |
| `AutoCategoryIntegrationTests.lua` | The three tests. | No |
| `FCOItemSaverTests.lua`, `SavedVariablesTests.lua`, `TrackerPanelTests.lua` | The name of job 1. `Tests/Fixtures` holds an old version of the addon, and stays. | No |

**Shared library:** nothing moves there, and nothing new is written that it has. **Saved settings:** no change.

## Choices for the coordinator

| ID | Choice | Why |
|---|---|---|
| D1 | The hooks keep two marks, one for each part. | With one mark, a failure between the two parts would have another result: either the five hooks would be installed twice, or the missing one would never be tried again. |
| D2 | `GetAutoCategoryProfile` goes, instead of staying as a second name. | Two names for one thing would leave the double in place. |
| D3 | The three new tests. | They aren't in the spec. Without them, six faults in the changed lines would go unseen. |

## Acceptance criteria

| Criterion | Proof in this step | Result |
|---|---|---|
| AC2 | The whole suite. Before: 621 of 621. After: 624. The trial on 1375bb4 has 617 and 620, as it lacks the three tests of step 6 and one from the review of step 5. | 629 of 629. Before: 626, with five more tests from the review of step 6 |
| AC3 | `Compare-Upgrade.py` with the saved files and `Test-RealFileMigration.py`. | No difference |
| AC4 | Nothing moves to another file. | As it should be |
| AC7 | `Check-Loading.py`, with the one line above. | As planned |

**A trial** of exactly these commits, on scratch copies of 1375bb4 and of the tests: the suite gives 620 of 620 on the unchanged addon with the new tests, and 620 of 620 after the three jobs. Upgrading gives no difference in the 306 made-up cases, the 32 saved files, and the seven files of `Test-RealFileMigration.py`.

**What stays unproven until the game runs it:** the hooks and the set-up window with the real AutoCategory. The version installed on this PC has the function for renaming that the sixth hook needs.

## Implementation record and deviations

**Built on 1/1/27,** as planned, on d5d1b1b. Each job is a commit of its own, compared with the commit before it:

| Check | f63ae53 (job 1) | 62f3d85 (job 2) | 2e479ea (job 3) |
|---|---|---|---|
| The whole suite | 629 of 629 | 629 of 629 | 629 of 629 |
| `Compare-Moves.py` | 25 changed, 1 missing | 1 changed, 3 missing, 2 new | 1 changed, 2 missing, 1 new |
| `Check-Loading.py` | One problem, as planned: `GetAutoCategoryProfile` is gone. 217 fetched names. | No problem, 217 fetched names | No problem, 216 fetched names |
| `Compare-Upgrade.py` | No difference in 306 made-up cases and 32 saved files | The same | The same |
| `Test-RealFileMigration.py` | The same output for 7 real files | The same | The same |

- The three new tests passed on the unchanged addon first (629 of 629).
- All three jobs together, against d5d1b1b: 25 changed, 6 missing and 3 new, as planned.
- Replacing the name in the files of d5d1b1b gives those of f63ae53 byte for byte, apart from `CurrentSettings.lua`, which also loses the function.
- The bodies of `InstallLifecycleHooks`, `InstallRenameHook` and `ShowSetupDialog` are the old ones word for word, apart from the name of job 1.
- I put the 11 faults into copies of the built code: each is noticed.
- Calls between files: 47 files, 342 one-way pairs, 46 two-way pairs and 43 files in the knot, as before the step.

Nothing differs from the plan, apart from the number of tests.

**Review of step 7, 1/1/27,** by a fresh session, of 2e479ea: nothing wrong in the addon's code, and two minor findings in the tests. They missed seven faults in the lines of jobs 2 and 3, before this step as well. Four new tests notice the faults numbered 1, 2, 3 and 6 in the review, one each:
- 1: "AutoCategory hooks that an error left out are installed when the integration is turned on again"
- 2: "AutoCategory renaming a category with wrong names stops the integration and raises nothing"
- 3: "AutoCategory renaming a category changes the order of the list in use, and not the other one"
- 6: "AutoCategory without its refresh function stops the integration with a message"

All four pass on 2e479ea, and each fails on a copy with its fault put in. The other three faults need no test, as the coordinator decided, and neither do the 28 places of job 1. The second finding was a name: the test without the rename function turns the integration on again, and doesn't use the retry. Its name says so now.
