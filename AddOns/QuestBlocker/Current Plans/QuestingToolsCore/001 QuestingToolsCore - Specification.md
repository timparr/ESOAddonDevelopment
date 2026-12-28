# QuestingToolsCore: feature spec

Naming update, 27 December 2026: Tim chose QuestBlocker as the complete addon
identity. References to QuestingTools below describe the same addon under its
original name; the current addon, saved-variable and binding identifiers use
the QuestBlocker prefix. Existing QuestingTools saved data is not migrated.

Status: Approved 2026-12-22; later clarifications reflect Tim's explicit
directions and are covered by the conditional implementation approval.
TODO item: [QT001, QuestingTools](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-22
Implementation plan: [002 QuestingToolsCore - Implementation Plan.md](<002 QuestingToolsCore - Implementation Plan.md>)

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Overview / proposed changelog text

This is a draft specification, not a description of shipped behavior.

- **Choose quests to drop automatically.** Open QuestingTools and add quest
  names from the current character's active quest journal. Matching newly
  acquired quests are abandoned immediately with the same `AbandonQuest`
  method used by AutoAbandonContracts.
- **Control quest cycling from the keyboard.** Use the existing previous and
  next quest actions in QuestingTools. QuestCycleHotKeys remains independent;
  its existing keybinds are unchanged.
- **Turn QuestingTools on or off without removing its settings.** Use the
  addon enable/disable control to pause all QuestingTools refusal and cycling
  behavior while retaining the configured drop list and keybinds.
- **Share established addon utilities.** QuestingTools requires
  `LibTimsUtilities>=10100` and may use its reviewed methods for UI, formatting,
  diagnostics or test integration where the implementation needs them.

## Scope and non-goals

- In scope:
  - A maintained list of quest names to drop after acquisition.
  - One shared drop-list template, by default, with a per-character toggle to
    maintain an independent character-specific drop list.
  - IC-style profile copying for quest lists.
  - A QuestingTools UI listing the current character's active journal quests.
  - A **Drop Now** button and a **Drop Always** button next to each active
    quest, plus controls to remove entries from the drop-always list.
  - QuestingTools-wide enable/disable state.
  - A hotkey to open the QuestingTools settings panel.
  - Previous/next quest hotkeys equivalent to QuestCycleHotKeys.
  - Independent, addon-prefixed QuestingTools keybind actions, preserving
    QuestCycleHotKeys' existing actions and assignments.
  - A required load-time dependency on `LibTimsUtilities>=10100`.
- Out of scope:
  - Modifying AutoAbandonContracts behavior or saved variables.
  - Modifying or suppressing QuestCycleHotKeys.
  - Quest cycling rules beyond the existing previous/next behavior.
  - Pattern matching and quest-giver filtering. These may be considered for a
    future extension, but are not part of this feature.
  - Scripted quest rules.
  - Live or synthetic quest-abandon mutation outside the approved in-game
    acceptance flow.

## User experience and behavior

### Quest drop list

Quest management lives in the QuestingTools panel under ESO's **Settings →
Addons**; there is no separate QuestingTools window. The layout below is a
provisional mockup for discussion; controls, confirmations and feedback are
not yet agreed:

```text
QuestingTools
Account-wide options
  [x] Currently enabled
v Messages
  On Enabled/Disabled  [x] show in HUD  [x] show in chat
  On Quest drop        [ ] show in HUD  [x] show in chat
  On Error             [x] show in HUD  [x] show in chat

Per-character options
  [x] use shared list rather than [name's] own
  Copy from: [Shared list          v] [Go]

v Current quests
  Quest A             [Drop Now] [Drop Always]
  Quest B             [Drop Now] [Drop Always]

v Auto-Refuse list
  Quest C             [Remove]
```

The **Messages**, **Current quests** and **Auto-Refuse list** sections are
expanders and start open. Long quest lists must be scrollable so every entry
remains accessible. The copy label, dropdown and **Go** button share one line
if they fit; otherwise, put **Copy Lists From:** above a line containing the
dropdown and **Go** button.

QuestingTools provides a UI with two visible areas: the current character's
active quests and the saved drop list. Active quests remain identifiable by
the exact name shown in the ESO journal. Each active quest has **Drop Now**
and **Drop Always** actions. Both lists are sorted alphabetically by quest name.
The saved drop list is the **Auto-Refuse list**, also called the drop-always
list below.

The options panel provides independent HUD and chat checkboxes for
enabled/disabled, quest-drop and error messages. It also provides **Currently
enabled** and **use shared list rather than [name's] own** controls.
Enablement and message options are account-wide; the list-selection control
is per character. Enablement defaults to on for a new account configuration.
Each message is sent only to its selected destinations. Enabled/disabled and
error messages default to both HUD and chat; quest-drop messages default to
chat only. There is no separate silent mode. Enabled/disabled messages
correspond to a change of enabled state, quest-drop messages follow the
known-working AutoAbandonContracts sequence, and error messages correspond to
detected errors. Do not add a separate quest-removal confirmation mechanism;
Tim reports that the existing call-and-message sequence drops the quest every
time. If a drop appears to fail, check whether the quest is still in the active
list.

**Drop Now** abandons that currently active quest only. It does not add or
remove an entry from the drop-always list. **Drop Always** adds the exact
quest name to the active shared or character-specific drop-always list and
does not itself abandon an already-active quest. The saved drop-always list
provides removal controls for entries that no longer need automatic refusal.
An edit to the shared list affects all characters that select that list.
Removing an entry removes it from the selected list without an additional
message.
Disable an active quest's **Drop Always** button while its name is already on
the selected drop-always list; no other special indication is needed. The button
becomes available again when the name is no longer on that list.

**Drop Now** requests abandonment of the selected active quest without a
confirmation dialog or lost-progress warning. If a drop appears to fail, check
whether the quest is still in the active list. Use the known-working
AutoAbandonContracts call-and-message sequence without a second confirmation
step. A **Drop Always** action changes future matching behavior only.

The addon enabled state is account-wide, independently of whether a character
uses the shared or character-specific drop list. Disabling pauses automatic
quest drops and QuestingTools cycling hotkeys across characters.
The settings UI remains usable for list management and manual **Drop Now**
actions. Disabling does not clear drop lists or change keybind assignments.

The drop list follows the IC-style shared/character profile pattern: it uses
the shared template when the current character is not using character-specific
settings. A character setting toggle switches that character to its own
drop-list storage. On first use, its quest list is blank; the user may copy
another list if desired. Subsequent switches return to that character's
retained list. Switching back to the shared template does not replace or
delete either list.

Like IC, **Copy from** selects the shared list or another character's list;
**Go** confirms before replacing the currently selected list. Copying
replaces rather than merges entries and does not change account-wide enabled
state or message options. An unavailable source or an attempt to copy a list
onto itself is reported without replacing the destination.

After a quest is acquired, QuestingTools compares the acquired quest's journal
name with the saved drop-always list and calls `AbandonQuest` only when the
exact name is listed. Other quests remain active. Adding a quest to the
drop-always list does not abandon that quest while it is already active.
Automatic drops occur only when a quest is picked up; logging in, enabling the
addon, switching or copying lists does not drop existing quests. **Drop Now**
is a separate manual convenience.

Entries use the exact displayed quest name supplied by the addon. Matching is
exact, including case and localized text, with no special localization or
same-name disambiguation. If multiple quests have the same displayed name,
the entry matches each of them. A user who wants to keep one can disable
QuestingTools, pick it up, then enable QuestingTools again; enabling does not
drop the already-active quest.

If ZOS quest events or quest names are unavailable, the boundary behavior must
be explicit and fail safely: no fabricated match and no abandonment. UI entries
must not survive a reload with silently altered names or rules.

### Hotkeys

An open-settings hotkey opens the QuestingTools settings panel without changing
settings or abandoning quests.

One toggle hotkey switches the account-wide enabled state on or off.
It remains available while disabled and changes the same setting as the
**Currently enabled** checkbox. Enabled/disabled messages use their selected
HUD and chat destinations.

QuestingTools exposes previous and next quest actions. The previous action
selects the quest before the currently assisted quest, wrapping to the last
quest. With no assisted quest, or no matching entry in the journal, previous
does nothing. The next action delegates to the same
`FOCUSED_QUEST_TRACKER:AssistNext()` behavior as QuestCycleHotKeys.

QuestingTools uses its own addon-prefixed action names for these controls.
QuestCycleHotKeys can remain installed and active independently; its actions
and assignments are not modified or suppressed. Its existing assignments do
not automatically become QuestingTools assignments. The QuestingTools binding
labels remain `Previous Quest` and `Next Quest`. QuestingTools also exposes its
own Debug Key for the MAS Release Test Suite.

## Preservation and compatibility

- Preserve QuestCycleHotKeys' previous/next semantics in QuestingTools while
  using separate QuestingTools-prefixed actions. Leave QuestCycleHotKeys'
  actions and assignments unchanged.
- Declare `LibTimsUtilities>=10100` as a required dependency in the manifest.
  QuestingTools must not provide fallback implementations of methods owned by
  the library or continue as if the dependency contract is available.
- Declare `LibAddonMenu-2.0>=43` as a required dependency for the settings
  panel. QuestingTools must not provide a fallback settings UI.
- Do not modify AutoAbandonContracts or QuestCycleHotKeys at runtime.
- QuestingTools loads only with its required dependencies; optional libraries
  must not be assumed available for core behavior.
- Saved drop-list data belongs to the agreed shared template or the current
  character-specific override. Existing QuestCycleHotKeys saved variables are
  unrelated and must not be reused silently.
- No schema bump or migration is authorized until the saved-data shape and
  downgrade behavior are assessed in the implementation plan.
- Do not overwrite or reset existing ESO keybind assignments.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | When enabled, QuestingTools automatically drops a quest only on pickup when it matches the selected list; login, enabling and list switches or copies do not automatically drop active quests. | Focused Lua 5.1 event and lifecycle tests with synthetic quests, plus approved in-game observation. |
| AC2 | Enable/disable defaults to on and is retained account-wide, independently of drop-list scope. While disabled, no automatic quest abandon or QuestingTools quest-hotkey behavior occurs on any character. | Synthetic multi-character, profile-switch and reload tests; approved in-game observation. |
| AC3 | The UI lists current active quest names; **Drop Always** adds the exact name to the selected list without dropping the active quest, and remove removes the selected entry. | Offline UI/state tests and approved in-game navigation. |
| AC4 | Added entries persist; removing an entry removes its future effect. | Synthetic SavedVariables reload tests and approved in-game reload. |
| AC5 | QuestingTools' separately named previous/next actions reproduce QuestCycleHotKeys' semantics. Both addons can be active without suppressing one another, and existing QuestCycleHotKeys assignments remain unchanged. | Binding identity and callback tests; approved in-game coexistence and binding checks. |
| AC6 | Malformed saved data is reported and rejected without changing unrelated saved variables or abandoning quests based on malformed entries. Only explicitly recognized legacy data follows a documented migration. | Synthetic boundary/migration tests; no live SavedVariables mutation. |
| AC7 | The MAS Debug Key suite discovers and runs the QuestingTools test suite; normal addon operation does not depend on test UI. | Offline runner suite and approved in-game Release Test Suite run. |
| AC8 | AutoAbandonContracts behavior is unchanged during the feature. | Dependency/load regression and source review. |
| AC9 | QuestingTools declares `LibTimsUtilities>=10100` as required and the installed runtime exposes that dependency before QuestingTools initialization. | Manifest/source review, offline load test, and approved in-game load. |
| AC10 | **Drop Now** requests abandonment of the selected active quest without a confirmation dialog or lost-progress warning and does not change the drop-always list. | Focused synthetic UI callback tests and approved in-game observation. |
| AC11 | Account-wide enabled/disabled and error messages default to HUD and chat; quest-drop messages default to chat only. Each has independent HUD and chat controls; enabled and list selection use their respective account and character scopes. | Synthetic defaults, multi-character and destination-combination tests and approved in-game UI observation. |
| AC12 | The active-quest list and drop-always list are each displayed in alphabetical order by quest name. | Focused list-order tests and approved in-game UI observation. |
| AC13 | An active quest's **Drop Always** button is disabled when its name is already on the selected drop-always list and becomes available when it is no longer listed. | Synthetic UI tests covering add, remove and list switching; approved in-game observation. |
| AC14 | The three specified sections start expanded, can be collapsed and reopened, and all entries remain accessible when either list exceeds the visible area. | UI state tests and in-game checks with synthetic lists exceeding the visible area. |
| AC15 | While disabled, the settings UI still permits list management and manual **Drop Now** actions. | Synthetic disabled-state UI tests and approved in-game observation. |
| AC16 | First use of a character-specific list starts blank; subsequent switches retain independent lists. Confirmed profile copying replaces the selected list, cancellation leaves it unchanged, and account-wide enablement and message options are preserved. | Synthetic multi-profile, copy-isolation and cancellation tests; approved in-game observation. |
| AC17 | One hotkey toggles the account-wide enabled state in both directions, including while disabled, and reflects the same state as the checkbox. | Synthetic callback and UI-state tests; approved in-game keybind observation. |
| AC18 | An open-settings hotkey opens the QuestingTools settings panel without changing settings or abandoning quests. | Synthetic callback tests and approved in-game keybind observation. |
| AC19 | Removing an entry removes it from the selected Auto-Refuse list without an additional message. | Synthetic removal and message-capture tests; approved in-game observation. |
| AC20 | Matching uses the exact displayed name, including case and localized text; quests with the same name match the same entry. A quest acquired while disabled remains active when re-enabled. | Synthetic name-matching, duplicate-name and disable/pickup/re-enable tests; approved in-game observation. |
| AC21 | QuestingTools requires `LibAddonMenu-2.0>=43` for its settings panel and does not initialize that panel without the dependency. | Manifest/source review, offline load test, and approved in-game load. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Character-specific list only, shared/account-wide list only, or shared template with per-character override. | Shared template by default, with a per-character toggle for an independent character-specific list, matching IC. | Agreed: 2026-12-21; IC-style profile copying added 2026-12-22. |
| D2 | Exact quest-name entries versus pattern matching. | Exact names, to prevent unintended abandonment of similarly named quests. | Agreed: 2026-12-21 |
| D3 | Add-only future refusal versus immediate abandon of newly selected active quests. | Separate the actions: Drop Now abandons the active quest; Drop Always adds exact-name future refusal without an immediate abandon. | Agreed: 2026-12-21 |
| D4 | Account-wide addon enable state versus character-specific state. | Account-wide enabled state, independent of drop-list scope. | Tim changed the earlier per-character decision on 2026-12-22 to avoid settings being fiddly across characters. |
| D5 | Separate cycling actions versus suppressing or superseding QuestCycleHotKeys. | Use addon-prefixed QuestingTools actions; leave QuestCycleHotKeys independent and unchanged. | Agreed: 2026-12-21; both addons may remain active. |
| D6 | Use no shared library versus add LibTimsUtilities as a required utility dependency. | Require `LibTimsUtilities>=10100`; use only reviewed public methods and no duplicate fallback implementations. | Agreed: 2026-12-21 |
| D7 | ESO addon settings panel versus a separate QuestingTools window. | Use the addon settings panel. | Agreed: 2026-12-21; Tim: "6 is settings panel". |
| D8 | Require confirmation or a lost-progress warning for **Drop Now**, or act directly. | Act without either. | Agreed: 2026-12-21; Tim: "8 no" and "q8 it shouldn't". |
| D9 | Message destinations and options layout. | Account-wide HUD/chat controls for enabled/disabled, quest drops and errors; no separate silent mode. List selection remains per character. | Agreed: 2026-12-21; defaults and account-wide message scope agreed 2026-12-22. |
| D10 | Recovery when a drop may have failed. | Check whether the quest is still in the active list. | Tim considers failures unlikely; 2026-12-21. |
| D11 | Quest list order. | Sort both lists alphabetically by quest name. | Agreed: 2026-12-21. |
| D12 | Indication that an active quest is already on the drop-always list. | Disable its **Drop Always** button; no special additional indication. | Agreed: 2026-12-22; Tim notes it may remain active after adding it or an error. |
| D13 | Settings-panel organization and long lists. | Group account-wide enablement and Messages first, then character list controls and the Current quests and Auto-Refuse list expanders; start expanders open and allow long lists to scroll. | Agreed: 2026-12-22; account-wide grouping updated after the scope decision. |
| D14 | Settings access and manual actions while disabled. | Keep list management and **Drop Now** available. | Agreed: 2026-12-22; Tim: "10 yes". |
| D15 | Empty character list versus automatic first-use copy, with profile-copy UI. | Start with a blank character list; provide confirmed copy-from controls. | Agreed: 2026-12-22; Tim clarified that copying is optional. |
| D16 | Default enabled state for a new account configuration. | On. | Agreed: 2026-12-22; Tim: "default ON"; scope later changed to account-wide. |
| D17 | Enable/disable hotkey behavior. | Use one toggle hotkey. | Agreed: 2026-12-22; Tim: "11 just a toggle hotkey". |
| D18 | Settings access by hotkey. | Provide a hotkey that opens the QuestingTools settings panel. | Agreed: 2026-12-22. |
| D19 | Automatically dropping already-active quests on lifecycle or list changes. | Automatic drops occur only on pickup; **Drop Now** is a manual convenience. | Agreed: 2026-12-22; Tim: "14 no the addon only drops quests when they are picked up. the 'drop now' is a convenience in the ui". |
| D20 | Feedback when removing an Auto-Refuse entry. | Remove it from the list without an additional message. | Agreed: 2026-12-22; Tim: "15 none - except it should be removed from the list". |
| D21 | Exact names, localization and duplicate displayed names. | Match the exact displayed name without special disambiguation; disable before pickup to keep a same-named quest. | Agreed: 2026-12-22. |
| D22 | Settings-panel library dependency. | Require the installed LibAddonMenu API used by the existing addons. | Technical decision: use `LibAddonMenu-2.0>=43`, matching InventoryCompanion's declared minimum and the installed library version. |

## Feasibility notes

- AutoAbandonContracts currently calls `AbandonQuest(questIndex)` on
  `EVENT_QUEST_ADDED` after loading account-wide saved variables.
- QuestCycleHotKeys defines `QuestCycleHotKeys_NextQuest`,
  `QuestCycleHotKeys_PreviousQuest`, and `QuestCycleHotKeys_Debug` in a
  `Quest Cycle Hotkeys` category. QuestingTools must not reuse those identities.
- QuestCycleHotKeys' next behavior delegates to `FOCUSED_QUEST_TRACKER:AssistNext()`;
  previous behavior locates the current quest in `QUEST_JOURNAL_MANAGER.quests`
  and wraps to the previous entry or last entry.
- The QuestingTools repository folder is currently an inert README-only
  scaffold; implementation requires a real manifest/init source, test entry
  point, and MAS profile test wiring.
- `LibTimsUtilities` is an ESO library. QuestingTools must declare version
  `1.1.0` (`AddOnVersion=10100`), the published version, as its minimum and
  use only library methods verified in the implementation plan.
- Verify that the chosen settings-panel implementation can refresh the
  active-quest list as quests change.
- The generated ESO globals list `CanAbandonQuest`, `CanAbandonJournalQuest`
  and `EVENT_QUEST_REMOVED`, but do not document their contracts. Verify actual
  availability, signatures and outcome semantics before relying on them to
  detect or report failed drops.

## Independent spec review

Reviewer: `rubber-duck` agent `98a8277b-7b77-4f15-aacb-c470cbb2ded7`
Reviewed document revision/source identity: uncommitted draft at MAS HEAD
`b11fa46b9a142cfde1961264539ab31b69b458fe`, SHA-256
`869291F065E8F33B4C36071C32F38265E19467F7FAD463170D29336C8996BF3E`
(before corrections). Focused follow-up reviewed SHA-256
`9188FCDC2D23A9741D5E9BD829B354AE3A9322CD16277CF5C719970701BE022C`
before this review-record update; it found no blocking spec-text findings.
`QT plan reviewer` agent `45eabfb9-073b-4737-ad25-b0a21c9c4c20` then reviewed
the revised spec SHA-256
`E2AE688FACC4C6BB936A04BB8FD407987754CB47360D767760216CEEC494DD35` alongside
the plan. It found no blocking spec-text findings; the installed LibAddonMenu
API-version check remains an in-game verification item in the plan. Subsequent
edits only clarified the review status and did not change requirements.
The current plan records the source findings; implementation and in-game
verification remain pending.

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| B1: Message triggers and failure feedback | Destinations were specified, but triggers were not. | Tim's agreed recovery is to check the active list if a drop appears to fail. | Clarified: enabled-state notices follow a state change, quest-drop notices follow the known-working AutoAbandonContracts call-and-message sequence, and errors follow detected errors. |
| B2: Pickup versus login event | ESO event semantics were not evidenced by the generated stubs. | Tim directs reuse of the known-working AutoAbandonContracts pickup and immediate abandon-call sequence, with bugs fixed later. | Clarified: automatic drops occur only on pickup; no separate removal-confirmation mechanism is added. Runtime tests remain PENDING. |
| B3: Settings-panel dependency | ESO settings-panel mechanism and dependencies were not established. | Require the established LAM settings panel used by other addons. | Resolved by D22 and AC21: require `LibAddonMenu-2.0>=43`; manifest/load verification remains PENDING. |
| B4: TODO binding-migration wording | TODO referred to migration while the spec keeps independent actions. | Tim agreed both addons remain independent and existing assignments remain unchanged. | TODO clarified to match D5; follow-up resolved. |
| B5: Malformed data criterion | AC6 did not distinguish malformed data from recognized legacy migrations. | None required: project boundary rules apply. | AC6 clarified; the scaffold has no recognized legacy format. The plan defines schema-boundary handling; execution tests remain PENDING. |
| N1, N3, N5: Terminology, measurable criteria and shared-list effect | Auto-Refuse/drop-always names, list visibility and cross-character impact needed clarity. | None required. | List names linked, AC3/AC14 and shared-list effect clarified; follow-up resolved. |
| N2: Quest cycling edge cases | Previous-quest behavior when no assisted/matching quest was not explicit. | None required: preserve the inspected QuestCycleHotKeys behavior. | Previous no-op and next delegation clarified; follow-up resolved. |
| N4: Profile-copy sources | Source availability, self-copy and discovery needed clarity. | None required for self-copy/unavailable sources: IC pattern reports these. | Failure behavior clarified; plan uses the shared list and existing validated character-ID profiles, including valid blank lists. |
| N6: Library messaging reuse | Shared messaging behavior may affect selected destinations. | Tim directs that message delivery and limiting remain LibTimsUtilities responsibilities; do not add Quest-side routing or a queue. | Focused review completed. Use `UserWarning` with nil-or-text chat/HUD arguments and the restricted flag; runtime destination tests remain PENDING. |

## Approvals and acceptance

- Product discussion agreement: Agreed by Tim.
- Prior explicit spec approval: Tim, 2026-12-22; reviewed revision SHA-256
  `9188FCDC2D23A9741D5E9BD829B354AE3A9322CD16277CF5C719970701BE022C`.
- Revised spec agreement: Tim's explicit directions to use the
  AutoAbandonContracts call-and-message sequence and existing LAM settings
  panel, with no substantial product-scope change; conditional implementation
  approval applies.
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding. The implementation plan follows
[002 QuestingToolsCore - Implementation Plan.md](<002 QuestingToolsCore - Implementation Plan.md>).
