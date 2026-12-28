# QuestingToolsCore: implementation plan

The addon was subsequently renamed QuestBlocker. Paths and identities below
describe the original implementation and its historical evidence; current
paths and rename verification are recorded in the wash-up.

Status: Implementation in progress; plan approval and pre-implementation gate complete
TODO item: [QT001, QuestingTools](../../../../Tasks/TODO.md)
Spec: [001 QuestingToolsCore - Specification.md](<001 QuestingToolsCore - Specification.md>)
Spec review: COMPLETE; the revised requirements and source findings are recorded
in the spec.
Owner: @Tim-P
Updated: 2026-12-22

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
This document proposes code shape only.

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| [AddOns/QuestingTools/README.md](<../../README.md>) | Describes the current inert scaffold. | Replace with the delivered feature summary and installed/installed-copy usage. | Gains user-facing feature and test documentation. | Yes: documentation scope. |
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestingTools\QuestingTools.txt` | Existing installed manifest and scaffold identity. | Add required dependencies, bindings and implementation files in load order. | Gains runtime dependencies and feature registration. | Yes: manifest scope. |
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestingTools\main.lua` | Existing installed identity table only. | Implement initialization, saved-state validation, quest behavior and hotkey callbacks. | Gains runtime state and feature behavior. | Yes: runtime scope. |
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestingTools\QuestingTools_Settings.lua` | Does not exist. | Add the LAM settings panel and list/profile controls. | Gains UI presentation and callbacks. | Yes: runtime scope. |
| [Release profile](<../../../../Release Profiles/QuestBlocker.psd1>) | Identifies the installed checkout and its unsupported test/release capabilities. | Set the offline test entry point to the QuestingTools Python/Lupa runner and remove that entry point from `Unsupported`; keep packaging and publishing disabled. | Enables MAS offline test discovery only. | Yes |

No other existing files are planned for modification.

AutoAbandonContracts and QuestCycleHotKeys remain outside this feature and
must not be edited merely to implement QuestingTools.

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestingTools\Bindings.xml` | New binding surface in the installed checkout. | Define distinct QuestingTools-prefixed cycling, enable-toggle, open-settings and Debug Key actions. |
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestingTools\QuestingTools_UnitTests.lua` | New Lua 5.1 regression suite in the installed checkout. | Synthetic quest and saved-state tests. |
| `C:\Git\ESOAddonDevelopment\AddOns\QuestingTools\Tests\Run-QuestingToolsTests.py` | New MAS-owned offline test runner. | Run focused QuestingTools tests with Lua 5.1 through `lupa`; never touch the installed checkout's SavedVariables. |
| `C:\Git\ESOAddonDevelopment\AddOns\QuestingTools\Tests\QuestingToolsTests.lua` | New MAS-owned Lua 5.1 test cases. | Exercise pure addon logic and synthetic saved-state fixtures through the offline runner. |

The UI module is separate because the settings panel, two dynamic lists,
profile-copy controls and keybind entry point form a substantial presentation
surface. `main.lua` remains the owner of initialization, validated state,
quest behavior, messaging registration and binding callbacks.

### Shared-library reuse and extraction assessment

| Method/process | Existing library API or addon prior art | Disposition | Rationale / follow-up |
|---|---|---|---|
| Addon identity and user messaging | `LibTimsUtilities.Messages.lua`: `RegisterAddon`, `UserWarning(..., restrictDestinations)` | Reuse existing library | Register once per addon load and use its restricted-destination API for each configured message category. Delivery, attribution and duplicate/burst limiting remain library-owned; QuestingTools adds no routing, limiter or queue. |
| Quest pickup matching and abandonment | Installed `AutoAbandonContracts.lua`: `EVENT_QUEST_ADDED`, quest name/index lookup and `AbandonQuest` | Keep addon-owned; reuse the proven call flow | QuestingTools owns its exact-name list and enable/profile rules. Do not edit the other addon or generalize quest-specific policy into the library. |
| Previous/next quest cycling | Installed `QuestCycleHotKeys` actions and focused quest tracker behavior | Keep addon-owned; preserve as independent bindings | QuestingTools needs its own actions and bindings; behavior is specific to ESO quest state and must not change the existing addon's assignments. |
| Settings panel and list controls | LibAddonMenu controls used by InventoryCompanion and other installed addons | Reuse existing UI library | These are established LAM elements, not new shared utilities for LibTimsUtilities. |
| Copy-from profile UI | IC `Core\Settings.lua` profile dropdown/button/confirmation and `Tracking\ItemDatabase.lua` copy routine | Candidate for future reusable UI; keep this implementation addon-owned | The presentation pattern may recur, but available profiles, validation, copied fields and replacement semantics are tied to each addon's SavedVariables schema. Consider a generic UI API only when a stable caller-supplied adapter contract and another concrete consumer justify it. |
| SavedVariables profile validation and migration | IC `Tracking\ItemDatabase.lua` validates and migrates IC-specific profiles before ZOS constructors | Keep QuestingTools validation addon-owned; assess shared helpers separately when repeated contracts emerge | Schema fields and migrations remain addon-specific; do not move IC logic or saved-data assumptions into LibTimsUtilities as part of QuestingTools. |

## Specification review boundary

The approved spec was clarified from Tim's explicit direction to reuse the
known-working AutoAbandonContracts call-and-message flow without a second
confirmation mechanism, and to require the existing LibAddonMenu dependency
used by the specified settings panel. The independent follow-up found no
blocking spec-text findings. The installed LAM API-version mismatch is
documented below and remains a live-runtime verification item; other
implementation and in-game checks remain pending until their acceptance gates.

## Current implementation and prior art

- MAS contains the scaffold `README.md` and release profile; the separate
  installed QuestingTools checkout already contains `QuestingTools.txt`,
  `main.lua` and `AGENTS.md`. Its Git repository has no commits and those
  files are untracked as of 2026-12-22. Do not replace or discard them.
- Baseline installed scaffold identity (SHA-256, captured 2026-12-22):
  `QuestingTools.txt` =
  `335671CADC60F5ABAA49BD120D461A16AB3E603266D027B87B5771835E8F4AA2`;
  `main.lua` =
  `8D1E493D4873290E47B3DE31FD96A9EBBDB5CC4B6CB4F5224540242D3E396F7F`;
  `AGENTS.md` =
  `5A392971317A5DEFAFB97C535BB01BC363075C0D388F9F755256CF37B2E691E2`.
  These hashes identify the existing installed scaffold without creating an
  unauthorized baseline commit; refresh them if any scaffold source changes
  before implementation.
- AutoAbandonContracts handles `EVENT_QUEST_ADDED`. Tim's existing hack matches
  names beginning `Death to the Crone` and `Seeds of Hope`, calls
  `AbandonQuest(questIndex)` immediately, then reports that the quest was
  abandoned. Tim confirms this works perfectly every time and directs that
  QuestingTools reuse this simple, known-working pattern, with any bugs fixed
  later. No separate drop-test mechanism or failure-detection investigation is
  needed. Preserve AutoAbandonContracts unchanged. Copy its
  `EVENT_QUEST_ADDED` quest-index/name retrieval and `AbandonQuest` call,
  adapting only the match to QuestingTools' exact selected-list rule; no
  separate event-timing investigation is needed.
- QuestCycleHotKeys names next/previous action bindings
  `QuestCycleHotKeys_NextQuest` and `QuestCycleHotKeys_PreviousQuest`; the
  previous implementation wraps and the next implementation calls
  `FOCUSED_QUEST_TRACKER:AssistNext()`.
- The MAS profile declares `main.lua`, both saved-variable tables and an
  unsupported offline test entry point. Keep both SavedVariables identifiers,
  configure the planned Python runner, and retain unsupported package and
  publication capabilities.
- IC's `Core\Settings.lua` registers its settings panel with LibAddonMenu and
  opens it using `LAM:OpenToPanel(settingsPanel)`; QuestingTools can use the
  same call from its keybind.
- The installed LibAddonMenu manifest is `LibAddonMenu-2.0`, AddOnVersion 43;
  IC requires `LibAddonMenu-2.0>=43`. Its panel has a scroll container,
  `registerForRefresh` refreshes existing controls, and custom controls have
  creation/refresh callbacks and height constraints. Use a custom control with
  a fixed-height viewport and its own scroll child for each long list; do not
  depend on the parent panel's scrolling to expose the full list. Set the
  approved sections expanded at initial construction and preserve that state
  during refresh. The installed manifest advertises API versions 101049 and
  101050 while QuestingTools targets 101051. InventoryCompanion already uses
  this installed library; confirm it loads in the live runtime before treating
  the settings-panel acceptance check as passed. Do not add a fallback UI.
- The installed LibTimsUtilities checkout is the authoritative runtime source
  (version 1.1.1, AddOnVersion 10101). Its `Messages.lua` implements
  `RegisterAddon(friendlyName, debugGetter)`, stores each consumer under an
  opaque token, and requires that token for consumer messaging. Multiple-addon
  registration is already implemented. Its duplicate/burst limiter state is
  shared globally across registrations; ordinary `UserMessage` and `UserError`
  are not destination-restricted, while `UserWarning(..., true)` is. Use the
  restricted API for every configured message category; message color is not
  specified by the feature. Register once after dependency validation, retain
  the returned token for the lifetime of the addon load, and do not attempt to
  unregister it (there is no unregister contract). The MAS `LibraryTests.lua`
  exercises cross-consumer duplicate/burst behavior, sender identity,
  per-registration rate-limit counts, and restricted warnings.
- The [ESO UI source at API 101051](https://github.com/esoui/esoui/tree/f819c808d57e237707c76e7b52518e2589c9e191)
  documents `EVENT_QUEST_ADDED(journalIndex, questName, objectiveName)` and
  `EVENT_QUEST_REMOVED(isCompleted, journalIndex, questName, zoneIndex,
  poiIndex, questID)`. `IsValidQuestIndex` and `CanAbandonJournalQuest` return
  booleans; `AbandonQuest(journalQuestIndex)` has no documented return.
  Callback signatures also include the event code. Documentation does not
  establish event timing or prove that a removal was caused by our request.
- IC discovers copy sources from the current account's saved profiles. For
  QuestingTools, propose the shared list and existing validated character-ID
  profiles, including valid blank lists; do not invent profiles for characters
  that have never created one. Display the saved `$LastCharacterName` where
  available and a character-ID label otherwise. Use profile keys as selection
  values, revalidate the source and reject self-copy before confirmation and
  again before replacement. Replace only a deep copy of the selected list;
  cancel or an unavailable source leaves all data unchanged (spec review N4).

### Messaging integration

Register QuestingTools once with `RegisterAddon` and a constant-false boolean
debug getter, then retain the returned token for this addon load. Use
`UserWarning(token, chatMessage, hudAlert, true)` for each configured message
category. Set `chatMessage` and `hudAlert` independently from that category's
account-wide controls; nil skips that destination. The library's normal send
path emits only non-nil outputs, and the restricted flag preserves its
restricted duplicate/burst behavior. Message color is not specified by the
feature. Attribution, delivery and duplicate/burst limiting belong to
LibTimsUtilities; QuestingTools must not add its own routing, limiter or queue.
If both destinations for a configured message are off, skip the library call
to avoid advancing its shared limiter state. Any later transport change is
library-level work.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Shared template only, character-specific lists only, or shared template with character override. | Shared template plus per-character toggle, initially blank character lists and optional confirmed profile copying. | Agreed: 2026-12-21; copying and blank first-use list clarified 2026-12-22. |
| D2 | Exact names vs wildcard/pattern entries. | Exact names with no arbitrary matching syntax. | Agreed: 2026-12-21 |
| D3 | Immediate abandon after adding active quest vs separate now/always actions. | `Drop Now` abandons directly; `Drop Always` is future-only. | Agreed: 2026-12-21 |
| D4 | Add separate UI module vs keep all implementation in `main.lua`. | Put the settings panel and dynamic controls in `QuestingTools_Settings.lua`; keep state and quest behavior in `main.lua`. | Technical decision: separate UI surface keeps the profile/list presentation isolated without generalizing addon-specific saved-data logic. |
| D5 | Separate cycling actions versus suppressing or superseding QuestCycleHotKeys. | Use distinct QuestingTools-prefixed actions and leave QuestCycleHotKeys and its assignments unchanged. | Agreed: 2026-12-21; both addons may remain active. |
| D6 | Required versus optional shared-library integration. | Require `LibTimsUtilities>=10100` and `LibAddonMenu-2.0>=43`; no fallback or duplicate implementation. | LibTimsUtilities agreed 2026-12-21; LibAddonMenu minimum matches the existing settings-panel consumer and installed library. |
| D7 | SavedVariables ownership and proposed shape. | Use the file shape below, with the same schema version in account and character profiles as in IC. | Tim agreed the shape and restored per-profile versions for easier lift/shift on 2026-12-22. The proposed initial version and safeguards are described below. |
| D8 | Direct ESO settings UI vs LibAddonMenu. | Require `LibAddonMenu-2.0>=43` and use its registered settings panel. | Spec clarification: use the existing LAM panel and require the installed minimum used by InventoryCompanion. |
| D9 | Initial schema number. | Use `1` for the first supported QuestingTools schema, after the pre-load checks below. | Technical proposal; not a schema bump of an existing supported release. |
| D10 | Dynamic UI. | Use LAM custom controls for the specced initially open, scrollable lists. | Technical implementation direction: 2026-12-22; preserves the approved UI behavior. |
| D11 | Library messaging integration. | Register once on addon load and use `UserWarning` with independently nil-or-text chat/HUD arguments and the restricted flag for configured messages. Skip the call if both are nil. Keep attribution and duplicate/burst limiting in LibTimsUtilities; no Quest-side routing or queue. | Tim's direction: library owns messaging delivery; use the existing API without Quest-side routing. |

## SavedVariables changes and migration

The addon is a first implementation of its own saved-variable table. The
proposed ownership, profile shape and per-profile version fields are agreed.
Schema `1` is proposed, not yet implemented or approved through a plan GO.

The installed scaffold only defines identity and has no saved-variable
constructor or writer. On 2026-12-22, no `QuestingTools*` file was present in
the live `SavedVariables` directory. This does not establish that no backup or
other build exists. No legacy format is recognized by the inspected scaffold;
do not infer one or use another addon's data.

The [ZOS SavedVars implementation](https://github.com/esoui/esoui/blob/f819c808d57e237707c76e7b52518e2589c9e191/esoui/libraries/utility/zo_savedvars.lua)
clears an existing unversioned or older-version profile before applying
defaults; it also writes the requested version even over a newer profile.
Character-ID initialization can move a name-keyed profile and writes
`$LastCharacterName`. Therefore, before either constructor, validate every
account and profile, reject missing, malformed, unsupported or newer versions
in existing profiles with an explicit error and without mutation, and preserve
unrelated data. A genuinely absent root or absent profile is first-run data;
existing unversioned data is not automatically disposable. Recognized future
migrations must validate all profiles first and migrate non-destructively
before constructors. Retest the file/table and schema before using any real
saved data or backup. Future incompatible releases must make their previous
released readers reject the newer schema without changing it; verify that
with the actual previous reader, not ZOS constructors alone.

### Proposed file shape

This is the agreed proposed shape, not an approved implementation schema or
actual saved data. Field names and list representation remain provisional.
The hierarchy follows IC's account-wide and character-ID profile pattern,
including a version in each profile. Source evidence establishes constructor
behavior; actual serialization and reload still require in-game verification.
`SCHEMA_VERSION` is a placeholder for the proposed numeric schema version.

```lua
QuestingTools_SavedVariables = {
    ["Default"] = {
        ["<account>"] = {
            ["$AccountWide"] = {
                version = SCHEMA_VERSION,
                enabled = true,
                messages = {
                    enabledChanged = { hud = true,  chat = true },
                    questDrop      = { hud = false, chat = true },
                    error          = { hud = true,  chat = true },
                },
                autoRefuse = {}, -- shared list, initially empty
            },
            ["<character ID>"] = {
                version = SCHEMA_VERSION,
                useAccountWideList = true,
                autoRefuse = {}, -- own list, initially empty
                -- ZOS character metadata retained where present
            },
            ["<another character ID>"] = {
                version = SCHEMA_VERSION,
                useAccountWideList = false, -- example, not the default
                autoRefuse = { "Example Quest" }, -- example, not the default
                -- ZOS character metadata retained where present
            },
            -- Other existing data retained
        },
    },
}

QuestingTools_Diagnostics = {
    releaseSuite = {
        testReports = "timestamp | version | IN PROGRESS",
    },
}
```

`QuestingTools_Diagnostics.releaseSuite.testReports` is the only diagnostics
field owned by this feature. At test-suite start, replace it with the
`IN PROGRESS` line; at completion, replace it with
`timestamp | version | x/y tests passed`. Validate the existing field before
reuse, report malformed data, and preserve unrelated diagnostics fields.
Runtime literals and reported versions must match the installed manifest
(`Version`, `AddOnVersion`) and `main.lua` version.

`enabled`, message destinations and the shared list belong to the account-wide
profile. Each character owns its list-selection toggle and own list. Copying
replaces only the selected destination quest list, not the toggle, account-wide
settings, diagnostics or unrelated data. Quest names in the example are
synthetic. Active-journal rows and UI state used to display them are transient;
they are not quest-list entries until the user adds them.

The plan must not reuse or overwrite live state until the loading boundary
records the verified file/table and schema. It must validate every profile,
preserve unrelated keys, migrate recognized legacy data non-destructively, and
reject incompatible data as close to the load boundary as possible.

## Data, compatibility, and failure contracts

- ZOS `EVENT_QUEST_ADDED`, quest-name/repeat APIs, `AbandonQuest`, journal
  collections and keybind callbacks are external boundaries. Quest names and
  saved data are untrusted inputs and require validation.
- `LibTimsUtilities` is a required external addon dependency. Loading order
  must place the library before QuestingTools. QuestingTools must validate the
  required public API/instance contract at initialization and fail near the
  boundary if a required method is unavailable or incompatible.
- Minimum manifest version is `LibTimsUtilities>=10100`, matching the library's
  published version 1.1.0. Do not silently lower or omit the minimum.
- Addon-owned state and internal contracts must not be nil-guarded as a silent
  substitute for implementation bugs.
- Malformed entries must not match all quests or trigger abandonment.
- Initialization must fail near the root cause if required internal UI or
  state wiring is missing after boundary validation.
- Quest abandon calls must use the real quest index supplied by the event.
- Automatic drops are triggered only by quest pickup, not login, enabling,
  list switching or profile copying. Manual **Drop Now** remains separate.
- Keybind callbacks must handle no assisted/current quest deterministically;
  no fallback quest must be fabricated.
- Quest cycling callbacks must no-op while disabled. Previous is a no-op when
  there is no assisted journal quest; next retains the direct
  `AssistNext()` behavior and adds no fallback or fabricated selection.
- Disable state must gate automatic abandon and quest-cycling hotkeys, while
  the enable-toggle and settings hotkeys remain usable.
- Enable state and message destinations are account-wide regardless of
  drop-list scope; profile copying must not change them.
- The diagnostics boundary validates only the expected
  `releaseSuite.testReports` value before using it and preserves other fields.
- The implementation must not call or modify AutoAbandonContracts.

## New assets

N/A. No textures or UI art are proposed.

## Implementation tasks

### Task 1: Establish QuestingTools identity, loading and saved state

- Depends on: approved specification and this plan's review.
- Spec coverage: AC2, AC4, AC6, AC9, AC21.
- Files/methods and affected callers:
  - Installed `QuestingTools\QuestingTools.txt` and `QuestingTools\main.lua`.
  - MAS-owned `AddOns\QuestingTools\Tests\Run-QuestingToolsTests.py` and
    `QuestingToolsTests.lua`; update `Release Profiles\QuestingTools.psd1`:
    `OfflineTestEntryPoint = 'AddOns\QuestingTools\Tests\Run-QuestingToolsTests.py'`
    and `Unsupported.OfflineTestEntryPoint = ''`.
- Changes: declare `LibAddonMenu-2.0>=43` and
  `LibTimsUtilities>=10100`. Before either ZOS SavedVariables constructor,
  `PrepareSavedVariables` validates every existing profile and rejects
  malformed, unversioned, unsupported or newer-than-1 data without mutation.
  No legacy shape is recognized. Then initialize account-wide and character-ID
  profiles at schema 1, apply documented defaults, and preserve unrelated
  fields. Validate `QuestingTools_Diagnostics.releaseSuite.testReports`
  separately. Validate the public LibTimsUtilities API, call
  `RegisterAddon("QuestingTools", function() return false end)` exactly once,
  and retain its returned token for this addon load. Validate LAM's required
  `RegisterAddonPanel`, `RegisterOptionControls` and `OpenToPanel` methods at
  this dependency boundary.
- Caller wiring: The `EVENT_ADD_ON_LOADED` handler first filters for addon name
`QuestingTools`, then unregisters itself and calls boundary validation,
constructors, diagnostics validation and one-time library registration
before UI, quest events or hotkeys are initialized. Missing required
external APIs fail at this boundary; internal methods are called directly
after initialization.
- Test harness: establish the Python/Lupa Lua 5.1 runner and profile entry
  point here; subsequent implementation tasks extend the synthetic cases.
- Verification: Python command from the MAS root:
  `python .\AddOns\QuestingTools\Tests\Run-QuestingToolsTests.py`.
  Include absent-root defaults, valid schema-1 reloads, malformed profiles,
  preservation of unrelated keys, and a future-version-2 fixture passed to
  the schema-1 reader; assert the fixture remains deep-equal and that no ZOS
  constructor ran.

### Task 2: Implement quest pickup and manual drop behavior

- Depends on: Task 1.
- Spec coverage: AC1, AC8, AC10, AC11, AC20.
- Files/methods and affected callers:
  - Installed `QuestingTools\main.lua`.
- Changes: implement the `EVENT_QUEST_ADDED` callback using AutoAbandonContracts'
  existing quest-index/name retrieval and immediate `AbandonQuest(questIndex)`
  call flow. Compare quest names with plain Lua `==`, never Lua pattern
  matching. Match only the exact validated name in the currently selected
  list, while enabled. Issue the quest-drop message immediately after the call
  through the registered LibTimsUtilities token and its
  `UserWarning(token, chatMessage, hudAlert, true)` restricted-destination
  API, as directed by Tim. Set `chatMessage` and `hudAlert` independently to
  the quest message or nil from the selected chat and HUD settings. When both
  are nil, do not call the library; this avoids changing its shared limiter
  state when the user has disabled both destinations. The restricted flag
  retains the library's restricted-message behavior; the nil arguments select
  the actual destinations.
  Do not add a separate removal-confirmation mechanism. Implement the same
  call-and-message sequence for manual **Drop Now** without changing the list.
  All configured message categories use the library's
  restricted-destination flag, with HUD alert state taken from their own
  account-wide settings. Do not add raw `d()` calls, local routing, a limiter
  or a queue.
- Method contracts: the acquisition handler consumes the external event's
  journal index and quest name, validates those inputs, checks enabled state
  and the selected validated name set, then calls `AbandonQuest` only on an
  exact match. Manual **Drop Now** revalidates that its selected journal index
  is active and `CanAbandonJournalQuest` is true before calling `AbandonQuest`;
  a stale or invalid selection reports an error through LibTimsUtilities.
- Caller wiring: register quest handlers once after initialization; keep them
  active and let the enabled-state check gate automatic drops. Refresh the
  active-quest snapshot on quest add/remove for the settings UI.
  AutoAbandonContracts and QuestCycleHotKeys remain untouched.
- Verification: matching and non-matching synthetic pickups, literal names
  containing Lua pattern characters, case/localized name equality, disabled
  pickup, reload/list-switch behavior, manual drop while disabled, no list
  mutation, and message capture for every chat/HUD combination. Exercise
  destination capture during normal, duplicate and burst-limited paths; assert
  nil channels remain absent and both-disabled settings do not call the library.
  Confirm every user-facing message uses LibTimsUtilities.

### Task 3: Build the settings panel and list/profile controls

- Depends on: Tasks 1-2.
- Spec coverage: AC3, AC4, AC11, AC12, AC13, AC14, AC15, AC16, AC19.
- Files/methods and affected callers:
  - Installed `QuestingTools\QuestingTools_Settings.lua`.
- Changes: register the panel with LibAddonMenu and implement the three
  specified sections, initially expanded. Show the current quest names and
  selected Auto-Refuse list alphabetically; provide **Drop Now**, **Drop
  Always**, remove, account enablement, independent message controls, list
  scope and IC-style confirmed copy controls. Use a fixed-height custom-control
  viewport with an explicit scroll child for each long list. Refresh from the
  validated state and active-quest snapshot without replacing saved data.
- Method contracts: UI callbacks call the core methods directly; list add,
  remove, profile-switch and copy operations mutate only their specified
  validated fields. A confirmed copy replaces only the selected quest list;
  cancellation or invalid/self source leaves it unchanged.
- Caller wiring: initialize controls after Task 1 state and Task 2 methods are
  available. Require a non-nil panel result from
  `LAM:RegisterAddonPanel(...)` before registering controls; a missing result
  is an explicit initialization failure. `LAM:OpenToPanel(settingsPanel)` is
  the sole panel-open method.
- Verification: test defaults, alphabetical ordering, disabled buttons,
  expander state, scroll access beyond the viewport, list switching, copy
  confirmation/cancellation and preservation of account settings.

### Task 4: Add QuestingTools quest and settings hotkeys

- Depends on: Tasks 1-3.
- Spec coverage: AC2, AC5, AC17, AC18.
- Files/methods and affected callers:
  - New installed `QuestingTools\Bindings.xml`
  - Installed `QuestingTools\main.lua`
- Changes: create each unique string ID with `ZO_CreateStringId` during addon
  initialization before binding callbacks are registered:
  `SI_BINDING_NAME_QuestingTools_PreviousQuest`,
  `SI_BINDING_NAME_QuestingTools_NextQuest`,
  `SI_BINDING_NAME_QuestingTools_ToggleEnabled`,
  `SI_BINDING_NAME_QuestingTools_OpenSettings` and
  `SI_BINDING_NAME_QuestingTools_Debug`. Previous and next are no-ops while
  disabled; previous also no-ops without an assisted journal quest. When
  enabled, previous preserves QuestCycleHotKeys' wrap behavior and next calls
  `FOCUSED_QUEST_TRACKER:AssistNext()` without fabricating a quest or adding a
  fallback. Previous is also a no-op when its assisted quest has no matching
  journal entry. The toggle remains active while disabled and updates the same
  account-wide state as the checkbox. Open-settings calls the LAM panel API.
- Caller wiring: binding callbacks dispatch to initialized addon methods only
  after Task 1 state exists. Keep QuestCycleHotKeys actions and assignments
  independent and unchanged.
- Verification: unique action/string IDs, disabled gating, previous wrap/no
  assisted quest/no matching journal entry, next delegation, toggle parity
  and panel-open callback; in-game coexistence and assignment checks.

### Task 5: Integrate offline tests and the in-game Release Test Suite

- Depends on: Tasks 1-4.
- Spec coverage: AC1-AC7, AC9, AC21.
- Files/methods and affected callers:
  - Installed `QuestingTools\QuestingTools_UnitTests.lua` and
    `QuestingTools\Bindings.xml` (Debug Key action).
  - MAS `AddOns\QuestingTools\README.md`.
- Changes: the MAS offline suite in `QuestingToolsTests.lua` is the source of
  truth for exhaustive synthetic unit cases; the installed in-game suite has
  distinct smoke and performance tests and is not a duplicate. The Debug Key
  runs the in-game Release Test Suite, which records
  `GetTimeStamp() | version | IN PROGRESS`, then
  `GetTimeStamp() | version | x/y tests passed` in
  `QuestingTools_Diagnostics.releaseSuite.testReports`. Include at least one
  functional test and a synthetic performance test of 1,000 exact-name
  lookups against a 1,000-entry local list, limited to 100 ms using
  `GetGameTimeMilliseconds`; never mutate SavedVariables or live inventory.
  Update the MAS README with the implemented controls, required dependencies
  and offline/in-game test entry points.
- Verification: run
  `python .\AddOns\QuestingTools\Tests\Run-QuestingToolsTests.py` from MAS
  root, then the in-game Release Test Suite after the installed checkout's
  runtime identity is verified. All test fixtures and performance data are
  local synthetic values. The 100 ms threshold is required by the MAS/addon
  interface's Release Test Suite contract and follows the existing AutoNomNom
  performance-test precedent.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1 | 2, 5 | Quest acquisition and lifecycle unit cases | Exact-match pickup calls; no automatic abandon for non-matches or lifecycle/list changes | PENDING |
| AC2 | 1, 2, 4 | Multi-character enable-state, scope-switch, reload and callback tests | Account defaults on and shares enabled state; no automatic abandon or QuestingTools key behavior while disabled | PENDING |
| AC3 | 3 | Active-list/UI state tests | Current-character active names and add/remove state | PENDING |
| AC4 | 1, 3 | Synthetic save/reload tests | Entries remain/are removed after reload | PENDING |
| AC5 | 4 | Binding identity and hotkey source tests; in-game coexistence | Distinct actions, preserved QuestCycleHotKeys assignments and prior/next semantics | PENDING |
| AC6 | 1, 5 | Malformed-state boundary tests | Safe rejection/migration and no fallback match | PENDING |
| AC7 | 5 | MAS offline suite and in-game Debug Key run | Suite discovery and result line | PENDING |
| AC8 | 2 | Load/source regression | No calls or state changes to AutoAbandonContracts | PENDING |
| AC9 | 1 | Manifest/load tests and in-game load | Required LibTimsUtilities dependency is present before QuestingTools initialization | PENDING |
| AC10 | 2, 3 | Synthetic UI callback tests and in-game observation | Drop Now requests the selected quest's abandonment without confirmation, lost-progress warning or list changes | PENDING |
| AC11 | 2, 3 | Synthetic default and destination-combination tests and in-game UI observation | Toggle/errors default to HUD and chat, quest drops to chat only; destinations remain independently configurable | PENDING |
| AC12 | 3 | List-order tests and in-game UI observation | Both quest lists appear in alphabetical order | PENDING |
| AC13 | 3 | UI tests for add, remove and list switching; in-game observation | Drop Always disabled exactly while the quest name is on the selected list | PENDING |
| AC14 | 3 | Expander state and long-list UI tests; in-game observation | Sections start open, toggle and retain access to all list entries | PENDING |
| AC15 | 2, 3 | Disabled-state UI tests and in-game observation | List management and manual Drop Now remain available while disabled | PENDING |
| AC16 | 1, 3 | Synthetic profile-copy and cancellation tests; in-game observation | Blank first-use list, independent lists, confirmed replacement and preserved account-wide enablement and messages | PENDING |
| AC17 | 4 | Hotkey callback and UI-state tests; in-game observation | Toggle changes the account-wide enabled state in both directions | PENDING |
| AC18 | 4 | Open-settings callback test and in-game observation | Hotkey opens the QuestingTools panel without settings or quest mutation | PENDING |
| AC19 | 3 | Removal and message-capture tests; in-game observation | Entry disappears from selected list with no additional message | PENDING |
| AC20 | 2 | Exact-name, duplicate-name and disable/pickup/re-enable tests; in-game observation | Exact displayed-name matching; re-enabling does not drop an already-active quest | PENDING |
| AC21 | 1 | Manifest/source review, offline load test, and approved in-game load | Required LibAddonMenu dependency is present before panel initialization | PENDING |

## Independent plan review

Reviewer: `QT plan reviewer` agent `45eabfb9-073b-4737-ad25-b0a21c9c4c20`
Reviewed plan SHA-256
`204D62E832553EE38F9A2E6531D563AD1F7DDD6A2494763E96BBC92722D90714`;
spec SHA-256
`E2AE688FACC4C6BB936A04BB8FD407987754CB47360D767760216CEEC494DD35`.
Review source identity: MAS HEAD `ef5a04c34d340fe995e96d7d26b8175460ce75b4`;
installed scaffold hashes are recorded above. The author resolved the
reviewer's non-blocking corrections below; they do not change feature scope.

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| B1/N6: Message destinations and library ownership | `Messages.lua` sends only non-nil chat/HUD arguments; restricted mode also changes duplicate/burst behavior. | Tim directs that LibTimsUtilities owns delivery and limiting; no Quest-side routing or queue. | Task 2 passes each configured destination as text or nil, skips calls when both are off, and specifies destination-capture tests across normal, duplicate and burst paths. Color is unspecified. Source-verified; no material re-review needed. |
| B2/N8: Pickup abandon and success message | AutoAbandonContracts calls `AbandonQuest` then raw `d()`; the spec previously demanded separate confirmation. | Tim reports the existing call-and-message sequence works every time and directs reuse without extra confirmation. | Spec and Task 2 use that sequence, with all QuestingTools messaging through LibTimsUtilities. Task 2 requires literal `==` matching, not AAC's Lua pattern match. |
| B3/N3: LibAddonMenu requirement | IC requires version 43; installed LAM is API 101049/101050 while the game/addon target is 101051. | Tim directs use of the established LAM settings UI already used by the other addons. | Require `LibAddonMenu-2.0>=43`, fail if panel registration returns nil, and retain the live-runtime load check as pending acceptance evidence. No fallback UI. |
| B4/N7: Hotkey edge cases and binding identity | The spec requires independent actions and deterministic no-op behavior. | Preserve QuestCycleHotKeys semantics and assignments. | Task 4 gates previous/next while disabled, specifies previous no-ops for missing assisted/matching quests, delegates next to `AssistNext`, creates unique string IDs with `ZO_CreateStringId`, and preserves existing assignments. |
| B5/N10: Runtime identity and library token lifecycle | Installed QuestingTools scaffold has no commit; `RegisterAddon` returns an opaque token and has no unregister contract. | Use recorded source hashes rather than an unauthorized baseline commit. | Baseline hashes are recorded above. Task 1 filters `EVENT_ADD_ON_LOADED` by addon name, unregisters that handler, and retains one registration token for the addon load. |
| N1/N2/N4/N5/N9: Profile scope, diagnostics, tests and schema downgrade | The profile entry point, diagnostics result field, test sequencing and newer-schema behavior needed explicit contracts. | None required; follow MAS/AddOnInterface and saved-data rules. | The profile scope is marked changed; the runner path/command and `GetTimeStamp()` result format are explicit; offline tests are the unit-test source of truth, the in-game suite has distinct smoke/performance cases, and schema-2 fixture tests require unchanged data/no constructors. |
| N6: Long-list scrolling and panel registration | Parent-panel scrolling alone does not guarantee access to list contents. | Use the specified initially open, scrollable controls. | Task 3 uses a fixed-height custom viewport with an explicit scroll child and fails initialization if panel registration returns nil. |

## Approvals

- Spec approval: Tim's explicit directions cover the revised call-and-message
  sequence and established LAM panel; the independent follow-up found no
  blocking spec-text findings.
- Clear GO to implement and plan revision: Tim's conditional authorization
  applies; the reviewer found only narrow technical clarifications, not a
  substantial change in feature scope.

## Pre-implementation gate

- Approved spec and plan documentation-only commit before implementation:
  COMPLETE, MAS commit `7350277` (`Document QuestingTools implementation plan`).
- Dedicated feature branch created from that documentation commit before any
  code, test, manifest or release-profile changes: COMPLETE,
  `feature/questing-tools`, created from `7350277`.

## Implementation record and deviations

Implemented the approved scope in the single installed QuestingTools checkout:
required LAM and LibTimsUtilities dependencies, validated schema-1 account and
character profiles, exact-name pickup/manual abandonment, restricted library
messaging, independent quest/settings bindings, LAM settings and copy controls,
scrollable quest lists, and the in-game Release Test Suite. Added the MAS
Lua 5.1 offline runner/tests, enabled the QuestingTools release-profile test
entry point, and replaced the scaffold README with feature usage and test
instructions. No product-scope deviation was made. The LAM expander and list
controls follow the installed LAM/InventoryCompanion patterns; live rendering
remains an in-game acceptance check.

## Independent code review and verification

- Reviewer: `QuestingTools code review` agent
  `46022c8d-2a61-4067-9791-31a2639be3ef`; completed in 70 seconds.
  Reviewed-source SHA-256 values:
  - Installed `QuestingTools.txt`:
    `4F3821C18A8081A9C503FB9ABB04E731F884189F49C7226BF1719936FE25418E`
  - Installed `main.lua`:
    `9DA3F7FBD8E9A9B9130AED42ACF33D7246859135B681C1C1DEAF915BB51E82FC`
  - Installed `QuestingTools_Settings.lua`:
    `8DC643BD1E77CC276FAD5D4E97436BF0994AF574F8B972340D6D0B9283EA4627`
  - Installed `Bindings.xml`:
    `35AB16E1F149AB06DA0F17B0E42AF88D579BADFF7EDCBBDDD1106CCE496F581B`
  - Installed `QuestingTools_UnitTests.lua`:
    `FB9D22D997089687CB118F88213A456AD18A9C16762320358B829985276737B1`
  - MAS `Run-QuestingToolsTests.py`:
    `49E11DEDCABEC969DF255620C0C0E407021CCE07FE3F1F9DAE9A8D45D984724E`
  - MAS `QuestingToolsTests.lua`:
    `2EC8C12BE46E0B39E4BD5EFA48158762D6620B8788FBE529D0374608B6C7B77C`
- Findings, corrections, decisions where needed, and re-review: no
  high-confidence findings; no re-review required.
- Actual test results and retained evidence: `python
  .\AddOns\QuestingTools\Tests\Run-QuestingToolsTests.py` passed, 17/17 tests;
  targeted `git diff --check` passed.
- Unavailable checks and remaining limitations: LAM UI rendering, installed
  dependency load, bindings/coexistence and quest behavior have not been
  exercised in game. The QuestingTools SavedVariables file was absent when
  checked; no live saved data was used or changed.

## Acceptance and handoff

- In-game test scope and readiness: PENDING
- Actual Tim-reported results: PENDING
- Explicit feature acceptance: PENDING
- Current spec, user docs, TODO status, and archive links updated: PENDING
- Commit/merge authorization and outcome: PENDING
- Release: separate process; not authorized by feature acceptance.
