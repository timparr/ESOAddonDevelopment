# QuestingToolsCore: implementation plan

Status: PROVISIONAL - not approved; coding not authorized
TODO item: [QT001, QuestingTools](../../../../Tasks/TODO.md)
Spec: [001 QuestingToolsCore - Specification.md](<001 QuestingToolsCore - Specification.md>)
Spec review: COMPLETE; findings and reviewed hashes are recorded in the spec.
Tim approved the reviewed spec on 2026-12-22. Technical investigations remain
PENDING; coding is not authorized.
Owner: @Tim-P
Updated: 2026-12-22

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
This document proposes code shape only.

## Open questions

| ID | Question | What is needed to resolve it |
|---|---|---|
| Q2 | What schema version and saved-data handling are required? | **Investigation:** assess current data, any recognized legacy format, rejection reporting, ESO constructor behavior and downgrade protection. The IC-style per-profile version fields and ownership are agreed. |
| Q3 | How will the settings panel refresh its active-quest list as quests change? | **Investigation:** verify the selected settings-panel mechanism supports the agreed workflow before finalizing its dependencies and UI wiring. |
| Q4 | Which quest-drop failures and outcomes can be detected reliably? | **Investigation:** verify ESO's abandonment and removal-event contracts, including stale or non-abandonable quests, without reporting an unconfirmed drop as successful. |
| Q5 | How should message destinations be routed through the library? | **Investigation:** verify library messaging behavior against all selected HUD/chat combinations and agreed account-wide defaults. |
| Q6 | Does the chosen panel-opening method work from a keybind? | **Investigation:** IC uses LibAddonMenu's `OpenToPanel`; verify the selected mechanism from a QuestingTools keybind in game. |
| Q7 | Does the quest-added event distinguish pickup from loading existing quests? | **Investigation:** verify actual ESO event behavior across login and reload; preserve the spec's pickup-only rule (spec review B2). |
| Q8 | Which settings-panel mechanism and dependencies satisfy the agreed UI? | **Investigation:** assess IC's LibAddonMenu panel and refresh behavior, declare any required dependency and verify load order (spec review B3). |
| Q9 | Which saved characters are available as copy sources? | **Investigation:** assess IC source discovery and the proposed blank character profiles; define available sources without fabricating or altering saved data (spec review N4). |

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| [AddOns/QuestingTools/README.md](<../../README.md>) | Describes the current inert scaffold. | Replace with the delivered feature summary and installed/installed-copy usage. | Gains user-facing feature and test documentation. | Yes: documentation scope. |

### No change in scope

No repository implementation files exist yet beyond the scaffold README.
External AutoAbandonContracts and QuestCycleHotKeys source remain outside this
feature's repository and must not be edited merely to implement QuestingTools.

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| [AddOns/QuestingTools/QuestingTools.txt](<../../QuestingTools.txt>) | New manifest for the scaffold. | ESO identity, `LibTimsUtilities>=10101` dependency, saved variables, load order and Bindings.xml registration. |
| [AddOns/QuestingTools/main.lua](<../../main.lua>) | New init implementation replacing the live scaffold. | Initialization, saved state, event wiring, UI registration, quest matching and hotkey dispatch. |
| [AddOns/QuestingTools/Bindings.xml](<../../Bindings.xml>) | New binding surface. | Define distinct QuestingTools-prefixed cycling, enable-toggle, open-settings and Debug Key actions. |
| [AddOns/QuestingTools/QuestingTools_UnitTests.lua](<../../QuestingTools_UnitTests.lua>) | New Lua 5.1 regression suite. | Synthetic quest and saved-state tests. |

Additional existing repository surfaces may be edited after plan review:
the MAS Release Profile and README/test-discovery files, if exact profile/test
conventions require it. These remain subject to source inspection and scope
review before implementation.

## Specification review boundary

The spec passed independent review and Tim approved the reviewed revision on
2026-12-22. The plan is not implementation-ready until its remaining
investigations are resolved and it passes independent review.

## Current implementation and prior art

- The repository scaffold contains only `README.md`; the live checkout contains
  `QuestingTools.txt` and `main.lua`, but no repository implementation exists.
- AutoAbandonContracts uses `EVENT_QUEST_ADDED` and `AbandonQuest(questIndex)`.
  It loads settings in `OnAddonLoaded`.
- QuestCycleHotKeys names next/previous action bindings
  `QuestCycleHotKeys_NextQuest` and `QuestCycleHotKeys_PreviousQuest`; the
  previous implementation wraps and the next implementation calls
  `FOCUSED_QUEST_TRACKER:AssistNext()`.
- The MAS profile declares `main.lua`, both saved-variable tables and an
  unsupported offline test entry point. The implementation must replace those
  unsupported declarations.
- IC's `Core\Settings.lua` registers its settings panel with LibAddonMenu and
  opens it using `LAM:OpenToPanel(settingsPanel)`; keybind use remains Q6.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Shared template only, character-specific lists only, or shared template with character override. | Shared template plus per-character toggle, initially blank character lists and optional confirmed profile copying. | Agreed: 2026-12-21; copying and blank first-use list clarified 2026-12-22. |
| D2 | Exact names vs wildcard/pattern entries. | Exact names with no arbitrary matching syntax. | Agreed: 2026-12-21 |
| D3 | Immediate abandon after adding active quest vs separate now/always actions. | `Drop Now` abandons directly; `Drop Always` is future-only. | Agreed: 2026-12-21 |
| D4 | Add separate UI module vs keep all implementation in `main.lua`. | Separate UI only if complexity requires it after source review. | PENDING |
| D5 | Separate cycling actions versus suppressing or superseding QuestCycleHotKeys. | Use distinct QuestingTools-prefixed actions and leave QuestCycleHotKeys and its assignments unchanged. | Agreed: 2026-12-21; both addons may remain active. |
| D6 | Required versus optional shared-library integration. | Required manifest dependency `LibTimsUtilities>=10101`; no fallback or duplicate implementation. | Agreed: 2026-12-21 |
| D7 | SavedVariables ownership and proposed shape. | Use the file shape below, with the same schema version in account and character profiles as in IC. | Tim agreed the shape and restored per-profile versions for easier lift/shift on 2026-12-22. Schema version and safety investigations remain open. |

## SavedVariables changes and migration

The addon is a first implementation of its own saved-variable table. The
proposed ownership, profile shape and per-profile version fields are agreed;
the numeric schema version and data-safety assessment remain PENDING (Q2).

### Proposed file shape

This is the agreed proposed shape, not an approved implementation schema or
actual saved data. Field names and list representation remain provisional.
The hierarchy follows IC's account-wide and character-ID profile pattern,
including a version in each profile. Verify ESO constructor and serialization
behavior before implementation (Q2).
`SCHEMA_VERSION` is a placeholder for the still-undecided numeric schema version.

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

-- QuestingTools_Diagnostics is a separate global; its shape is pending.
```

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
- Minimum manifest version is `LibTimsUtilities>=10101`, matching the library's
  `AddOnVersion` 10101. Do not silently lower or omit the minimum.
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
- Disable state must gate all automatic abandon and addon hotkey behavior.
- Enable state and message destinations are account-wide regardless of
  drop-list scope; profile copying must not change them.
- The implementation must not call or modify AutoAbandonContracts.

## New assets

N/A. No textures or UI art are proposed.

## Implementation tasks

### Task 1: Establish QuestingTools identity, loading and saved state

- Depends on: agreed storage scope and matching/migration decisions.
- Spec coverage: AC2, AC4, AC6, AC16.
- Files/methods and affected callers:
  - `AddOns/QuestingTools/QuestingTools.txt`
  - `AddOns/QuestingTools/main.lua`
  - `AddOns/QuestingTools/QuestingTools_UnitTests.lua`
  - Changes: create the ESO manifest/init identity with
    `## DependsOn: LibTimsUtilities>=10101`, load and validate saved state,
    verify the required library contract, and define first-run defaults.
- Method contracts: exact method names remain subject to implementation review;
  initialization must use the profile selected in the spec and publish one
  validated state object.
- Caller wiring: addon-load callback initializes state before event/UI/keybind
  registration. No quest/list/keybind behavior starts before initialization.
- Verification: synthetic load, malformed state, shared enablement and message
  options across characters, blank first-use list, independent profiles, scope
  switching and reload tests.

### Task 2: Implement active-quest drop-list UI and event behavior

- Depends on: Task 1.
- Spec coverage: AC1, AC3, AC4, AC6, AC10, AC11, AC12, AC13, AC14, AC15, AC16, AC19, AC20.
- Files/methods and affected callers:
  - `AddOns/QuestingTools/main.lua`
  - optional UI XML only if source review shows it is required
- Changes: list active quests and saved entries, add/remove controls, enable
  checkbox, and `EVENT_QUEST_ADDED` matching/abandon behavior in the ESO addon
  settings panel. **Drop Now** requests abandonment without confirmation or
  a lost-progress warning and does not alter the drop-always list. Verify list refresh behavior before
  finalizing the UI design. Provide the specified separate HUD/chat controls
  for enabled/disabled, quest-drop and error messages, respecting the decisions
  on the agreed defaults and storage when settled. Disable **Drop Always** for quests
  already on the selected list and update it after changes or list switching.
  Present the three specified initially expanded sections and keep long lists
  scrollable and accessible. Keep list management and manual **Drop Now**
  usable while automatic behavior is disabled. Offer IC-style source selection
  and confirmed replacement of the currently selected quest list.
- Method contracts: quest matching accepts exact validated names; acquisition
  handling accepts a quest index and reads it directly from ZOS; UI callbacks
  mutate validated saved state only.
- Caller wiring: the event callback reads the enabled state and drop list,
  matches the acquired name once, and calls `AbandonQuest` only on an exact
  agreed match. UI callbacks update the list and refresh the journal display.
- State and data flow: one owner for the saved profile, in-memory active quest
  snapshot, and enabled state.
- Verification: synthetic acquisition, disable, exact-match, malformed-name,
  add/remove and reload tests.

### Task 3: Add previous/next and Debug Key bindings

- Depends on: Tasks 1-2.
- Spec coverage: AC2, AC5, AC7, AC17, AC18.
- Files/methods and affected callers:
  - `AddOns/QuestingTools/Bindings.xml`
  - `AddOns/QuestingTools/main.lua`
- Changes: use distinct QuestingTools-prefixed action names, retain the
  existing previous/next semantics, and expose the MAS Debug Key without
  changing or suppressing QuestCycleHotKeys. Add an enable-toggle hotkey that
  remains usable when disabled and updates the same state as the checkbox.
  Add an open-settings hotkey after verifying the panel-opening API.
- Caller wiring: ESO binding callbacks dispatch directly to named methods
  initialized only after saved state is ready.
- Verification: callback/source tests, distinct binding identity checks and
  in-game coexistence and keybind observation.

### Task 4: Integrate focused tests and the MAS Release Test Suite

- Depends on: Tasks 1-3.
- Spec coverage: AC1-AC8.
- Files/methods and affected callers:
  - `AddOns/QuestingTools/QuestingTools_UnitTests.lua`
  - `Release Profiles/QuestingTools.psd1`
  - MAS test-discovery/profile surfaces identified during source review
- Changes: replace inert profile test declarations, expose a standalone suite,
  and register the suite with the MAS Debug Key flow.
- Verification: run the smallest Lua runner covering the new suite, then the
  profile/Debug Key suite. Synthetic tests must never mutate live inventory or
  SavedVariables.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1 | 2 | Quest acquisition and lifecycle unit cases | Exact-match pickup calls; no automatic abandon for non-matches or lifecycle/list changes | PENDING |
| AC2 | 1-3 | Multi-character enable-state, scope-switch, reload and callback tests | Account defaults on and shares enabled state; no automatic abandon or QuestingTools key behavior while disabled | PENDING |
| AC3 | 2 | Active-list/UI state tests | Current-character active names and add/remove state | PENDING |
| AC4 | 1-2 | Synthetic save/reload tests | Entries remain/are removed after reload | PENDING |
| AC5 | 3 | Binding identity and hotkey source tests; in-game coexistence | Distinct actions, preserved QuestCycleHotKeys assignments and prior/next semantics | PENDING |
| AC6 | 1-2 | Malformed-state boundary tests | Safe rejection/migration and no fallback match | PENDING |
| AC7 | 4 | MAS offline suite and in-game Debug Key run | Suite discovery and result line | PENDING |
| AC8 | 2 | Load/source regression | No calls or state changes to AutoAbandonContracts | PENDING |
| AC9 | 1 | Manifest/load tests and in-game load | Required dependency is present before QuestingTools initialization | PENDING |
| AC10 | 2 | Synthetic UI callback tests and in-game observation | Drop Now requests the selected quest's abandonment without confirmation, lost-progress warning or list changes | PENDING |
| AC11 | 2 | Synthetic default and destination-combination tests and in-game UI observation | Toggle/errors default to HUD and chat, quest drops to chat only; destinations remain independently configurable | PENDING |
| AC12 | 2 | List-order tests and in-game UI observation | Both quest lists appear in alphabetical order | PENDING |
| AC13 | 2 | UI tests for add, remove and list switching; in-game observation | Drop Always disabled exactly while the quest name is on the selected list | PENDING |
| AC14 | 2 | Expander state and long-list UI tests; in-game observation | Sections start open, toggle and retain access to all list entries | PENDING |
| AC15 | 2 | Disabled-state UI tests and in-game observation | List management and manual Drop Now remain available while disabled | PENDING |
| AC16 | 1-2 | Synthetic profile-copy and cancellation tests; in-game observation | Blank first-use list, independent lists, confirmed replacement and preserved account-wide enablement and messages | PENDING |
| AC17 | 3 | Hotkey callback and UI-state tests; in-game observation | Toggle changes the account-wide enabled state in both directions | PENDING |
| AC18 | 3 | Open-settings callback test and in-game observation | Hotkey opens the QuestingTools panel without settings or quest mutation | PENDING |
| AC19 | 2 | Removal and message-capture tests; in-game observation | Entry disappears from selected list with no additional message | PENDING |
| AC20 | 2 | Exact-name, duplicate-name and disable/pickup/re-enable tests; in-game observation | Exact displayed-name matching; re-enabling does not drop an already-active quest | PENDING |

## Independent plan review

Reviewer: PENDING
Reviewed plan/spec revision and source identity: PENDING

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| PENDING | PENDING | PENDING | PENDING |

## Approvals

- Explicit spec approval and revision: Tim, 2026-12-22; reviewed SHA-256
  `9188FCDC2D23A9741D5E9BD829B354AE3A9322CD16277CF5C719970701BE022C`,
  followed only by review-record and approval-status updates.
- Clear GO to implement and plan revision: PENDING

## Implementation record and deviations

No implementation has started.

## Independent code review and verification

- Reviewer and reviewed diff/source identity: PENDING
- Findings, corrections, decisions where needed, and re-review: PENDING
- Actual test results and retained evidence: PENDING
- Unavailable checks and remaining limitations: PENDING

## Acceptance and handoff

- In-game test scope and readiness: PENDING
- Actual Tim-reported results: PENDING
- Explicit feature acceptance: PENDING
- Current spec, user docs, TODO status, and archive links updated: PENDING
- Commit/merge authorization and outcome: PENDING
- Release: separate process; not authorized by feature acceptance.
