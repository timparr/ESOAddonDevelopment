# Debug Panel: feature spec

Status: R1 REVIEWED; R2 shared-library dependency/ownership changes reopened for review
TODO item: [F17, Debug Panel](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-13
Implementation plan: [plan for discussion](<002 DebugPanel - Implementation Plan.md>)
Post-implementation record: [wash-up](<003 DebugPanel - Post-Implementation Wash-Up.md>)

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Follow-up for scope review

Tim is considering keeping guided tests in the private test addon, while the
debug panel provides addon diagnostics, logs, fixes and unit-test launchers.
Before progressing this spec, review the
[private tester's guided-test work](<../../../TimsPrivateTestSuite/Archived Plans/LibraryTesting/003 LibraryTesting - Post-Implementation Wash-Up.md>)
and decide how to avoid duplicating it. This is a proposed scope change, not
an approved replacement for the existing walkthrough requirements below.

## Overview / proposed changelog text

This is a draft idea, not shipped behavior.

- **One place for debugging.** Open the Debug Panel with the Debug Key or its
  settings button. Use it for guided testing, quick setup actions, permanent
  test launchers and viewing debug logs instead of receiving debug messages in
  chat and the HUD while expanded. When minimised, messages also go to chat.
- **Keep the next instruction visible.** Move the panel away from the inventory
  or bank you are inspecting. Minimise it to a single-line instruction strip
  with Next, Expand and Close, leaving more space for the actual UI.
- **Back up and restore settings.** Capture a settings snapshot before testing
  and restore it through an explicitly confirmed action. These snapshots are
  not inventory backups or replacements for external SavedVariables file backups.

## R2 amendment: shared library and consumer ownership

Tim agreed on 2026-12-13 to a separate utility/panel library, including the actual
portable utilities, and identified AutoNomNom as another consumer. Selected name:
`LibTimsUtilities`. The [library specification](<../../../LibTimsUtilities/Current Plans/SharedUtilities/001 SharedUtilities - Specification.md>)
owns reusable/multi-consumer requirements. This reopens dependency, scope and
ownership only; unchanged R1 panel behavior/catalog remains independently reviewed.

- InventoryCompanion will require a separately installed/versioned library,
  declared with a tested minimum version in its manifest. Publish the library
  before a consumer release requires it. This setup is not publication.
- The library owns generic utilities, panel rendering/window mechanics, messages,
  action registration, warnings/confirmation and guide presentation. It has no
  dependency on InventoryCompanion, TTC, FCO groups, rules or our saved-data schema.
- IC registers its buttons, dropdown actions, labels, information, callbacks,
  warning status and eligibility; existing runners do not need a new test format.
- IC owns settings/diagnostic storage, validation, snapshots, interrupted recovery,
  test execution and item cleanup. The library uses explicit consumer interfaces;
  it never guesses how to restore IC settings or inspect unrelated addons.
- One shared library panel can switch among connected addons; opening it from IC
  also provides access to their registered tests without separate mapped Debug
  Keys. Each consumer retains isolated utility/panel state: no shared limiter,
  history, active guide or snapshot.
- AutoNomNom is a second library consumer, not extra IC product functionality.
  Its runtime migration requires separate planning/approval.
- Current live behavior/manifests remain unchanged until approved implementation.

R2 acceptance adds dependency/load-order checks and two-consumer isolation
verification alongside AC1-AC11. It does not relax any existing IC acceptance
criterion. R2 independent review/explicit approval remains PENDING; do not
re-review unrelated R1 requirements.

## Panel mockup

The left pane contains a single column of action buttons, grouped by purpose.
Minimise and Close are window controls at the right of the title bar.
With a walkthrough selected, the right pane contains instructions above logs.
Otherwise, the log viewer fills the right pane. Temporary-test launchers sit
near the top of the left pane, in the slot used by walkthrough controls when
a guide is selected. Permanent tests sit immediately below that group, ahead
of settings snapshots and quick setup when inactive. Walkthrough mode hides
all sections that could launch another test or change settings/data.
Sample messages are illustrative, not actual test results.

### Walkthrough inactive

Temporary tests are visible; walkthrough controls and instructions are hidden.

```text
+----------------------------+---------------------------------------------------+
| Debug Panel (drag to move)                                  [Minimise] [Close] |
+----------------------------+---------------------------------------------------+
| ACTIONS                    | MESSAGES / LOG VIEWER                             |
| Debug Mode [x]             | View: Current messages                            |
|                            |                                                   |
| Temporary tests            | INFO: Ready. Choose a test or setup action.        |
| [TTC guide (pending)]      |                                                   |
|                            |                                                   |
| Permanent tests            |                                                   |
| [Run diagnostics]          |                                                   |
| [Tracker timing]           |                                                   |
| [Bookkeeping comparison]   |                                                   |
| [Filter timing]            |                                                   |
| Other tools                |                                                   |
| [Clear rule overrides   v] |                                                   |
| Info (RED): Clears current |                                                   |
| rule data. Backup advised. |                                                   |
| Confirmation required.     |                                                   |
| [Run]                      |                                                   |
|                            |                                                   |
| Settings snapshot          |                                                   |
| [Backup settings]          |                                                   |
| [Restore settings]         |                                                   |
| Snapshot: none             |                                                   |
|                            |                                                   |
| Quick setup                |                                                   |
| [Add test FCO groups]      |                                                   |
| [Add overlapping groups]   |                                                   |
|                            |                                                   |
| Log viewer                 |                                                   |
| [Current messages]         |                                                   |
| [Saved reports]            |                                                   |
| [Diagnostic events]        |                                                   |
| Diagnostic Logging [off]   |                                                   |
| [Clear diagnostic history] |                                                   |
|                            |                                                   |
|                            |                                      (scrollable) |
+----------------------------+---------------------------------------------------+
```

`Info (RED)` illustrates red information text for a dangerous selection;
pressing Run opens its confirmation, not immediate execution.

### Walkthrough selected / active

Selecting a guided test enters walkthrough mode. The temporary-test launchers
are hidden and replaced by Start/Next/Cancel in the same upper-left area.
Permanent tests, snapshots, quick setup and mutable logging/debug controls
are also hidden. Only walkthrough controls, read-only log browsing and window
controls remain available.

```text
+----------------------------+---------------------------------------------------+
| Debug Panel (drag to move)                                  [Minimise] [Close] |
+----------------------------+---------------------------------------------------+
| ACTIONS                    | INSTRUCTIONS                                      |
| Debug Mode: on             | Check: Panel visibility                           |
|                            | State: Awaiting visual review                     |
| Walkthrough controls       |                                                   |
| [Start]                    | Inspect the panel over the inventory window.      |
| [Next]                     | Expected: The instruction remains visible         |
| [Cancel]                   | above the inventory.                              |
|                            |                                                   |
| Log viewer                 +---------------------------------------------------+
| [Current messages]         | MESSAGES / LOG VIEWER                             |
| [Saved reports]            | View: Current messages                            |
| [Diagnostic events]        |                                                   |
|                            | INFO: Inventory opened for visibility check.      |
|                            | WAITING: Visual confirmation required.            |
|                            | No result recorded yet.                           |
|                            |                                                   |
|                            |                                      (scrollable) |
+----------------------------+---------------------------------------------------+
```

### Minimised walkthrough

Minimisation is included in the first version. The compact, movable panel
uses a single horizontal line: instruction, Next, then Expand/Close:

```text
+--------------------------------------------------------------------------------+
| Inspect the panel above your inventory.       [Next] | [Expand] [Close]          |
+--------------------------------------------------------------------------------+
```

Blocked or failed state replaces the instruction when appropriate; minimising
must not hide an error or advance the walkthrough. Keep the instruction readable
without silently losing essential text. Next performs the same step work as in the full panel;
if the selected guide has not started, compact Next performs Start after required
consent. Expand restores the full panel without advancing or restarting the guide.
Close cancels/restores before closing; full-panel Cancel remains available
after expanding.

There are no test launchers, snapshot controls or log pane in this compact view.
Without a selected walkthrough, show that status and disable Next; Expand and
Close remain available.

When minimised, also send messages and the current step's full instruction to
chat, retaining their full text in the log viewer. If the instruction is too
long for the strip, display a deliberate short step summary there and put the
full action, expected result and details in chat. The summary must preserve the
required action and any blocked/failure state, not silently truncate details.

## Scope and non-goals

- The four initial uses are:
  1. A guided testing walkthrough with instructions, actual results and recovery.
  2. Quick setup actions: add specific test groups or recreate an agreed setup
     on a fresh settings profile.
  3. Permanent launchers for existing diagnostics and recurring tests.
  4. A log viewer replacing debug chat/HUD messages while expanded, with
     full-text chat mirroring when minimised.
- Include the Debug Mode toggle, instruction and messages panes, settings
  backup/restore, permanent actions and a clearly labelled temporary-test area.
- Move the existing Debugging submenu's logging controls, test-group buttons
  and slow-action threshold into the panel. Settings retain only Enable Debug
  Mode and Open Debug Panel, with descriptions updated for panel output.
- Out of scope for IC: arbitrary user-authored scripts, a general repair engine,
  other consumers' logs/settings, OS-level overlays, inventory rollback and release
  work. Product recovery controls in the AutoCategory editor remain there.
- TTC acceptance fixes and acceptance itself remain separate paused work.
  Hosting its temporary guide must not claim those outstanding checks passed.
- This work is separate from the smaller
  [Quieter Panels and Quick Controls](<../../Archived Plans/QuieterPanelsAndQuickControls/001 QuieterPanelsAndQuickControls - Specification.md>)
  feature set.

## User experience and behavior

### Window and controls

Opening the panel does not run tests, enable Debug Mode, change integrations,
create groups or move items. The panel is movable, clamped to the screen and
remains above ordinary ESO UI while open, including inventory and banker UI.
It is independent of normal tracker-panel scene hiding and global panel hiding.
"On top" does not mean above the operating system or native confirmation dialogs.

See the [panel mockup](#panel-mockup) above for the proposed arrangement.

On first load, start open and expanded. Persist the window position, open/closed
state and expanded/minimised state, restoring them on later loads and clamping
the position to the current screen. Walkthrough recovery remains separate and
must not resume an interrupted test.

The first version uses keyboard/mouse interaction; full controller navigation
is not required. Do not automatically change the player's input-mode preference.

The Debug Key only launches/closes the panel, including when it is minimised.
It never starts a test, advances an interim step or substitutes for Next.
If a walkthrough is selected/active, Close uses the same cancellation and
automatic-restoration path as Cancel, then closes only after required cleanup
succeeds. This applies to title-bar Close, compact Close and Debug Key closing.
Wait for asynchronous cleanup; a cancellation request alone is not completion.
Do not persist a closed state while cleanup is still pending.

Cancel alone returns to the normal panel and leaves it open. If cleanup fails,
keep the panel open and expanded with the error/recovery status visible and
conflicting actions blocked. Closing an inactive panel simply closes it.

Only an explicit Start/Next action advances a guide. Reopening, moving or
minimising the panel must not advance or restart it. The required compact layout
retains the instruction or explicit blocked/failure state alongside Next,
Expand and Close in a single horizontal strip.

### Walkthrough mode and test launchers

When no walkthrough is selected, temporary-test buttons appear near the top of
the left pane and the log viewer occupies the full right pane. There is no
empty instruction panel or Start/Next/Cancel group.

Selecting a guided temporary test enters walkthrough mode and identifies the
selected guide without performing its setup or mutations. Its launchers hide,
Start/Next/Cancel replace them, and instructions appear above the log viewer.
Hide the permanent-test, snapshot and quick-setup sections entirely, not just
their buttons. Also hide Debug Mode/Diagnostic Logging toggles, the slow-action
threshold and diagnostic-history clearing. Read-only status and log browsing
remain visible; window controls remain available.
Start executes the selected guide after required consent; it is enabled only
before execution. Next is available when the guide requires the author's next
action or observation, and Cancel exits the selected/running walkthrough.

After completion or cancellation and required cleanup, return to the log-only
layout and show the hidden action sections again. Keep results and cleanup errors
in the viewer; changing layout must not clear them. Hidden actions remain
ineligible at their invocation boundary, so a stale callback cannot start a
second test or capture/restore settings. Keep them hidden and blocked until
required cleanup completes; cleanup failure must not unlock them prematurely.

A one-shot temporary test can run and publish results without entering
walkthrough mode. Only guided tests need the instruction panel and controls.

### Guided walkthrough

Give each check a stable identity. Display instructions separately from
progress, PASS, FAIL, BLOCKED and PENDING results. A failed prerequisite names
the actual missing condition, rather than masquerading as another instruction.

Automate all safely programmable setup, mode changes, sample selection,
execution, recording and restoration on the first Start action after required
consent. Ask the author only for actions or observations the addon cannot perform.
Name actual items, quantities and locations. Visual checks state concrete
expected labels, placement or behavior, not merely "looked right".

Next verifies the previous required human action/observation before advancing.
Wrong context does not advance; unavailable cases remain pending. Actual
mismatches fail, and unobserved behavior is never marked passed. An active guide
must not continue against a different profile after a context change.

Cancel, completion and failure restore temporary settings and report any
cleanup problem. Any moved item that cannot be returned safely is named with
its actual known location; settings restoration is not described as inventory
restoration. Only one conflicting diagnostic/mutating action runs at a time.

### Quick setup and permanent launchers

Keep the existing Debugging controls: Debug Mode, Diagnostic Logging on/off,
Clear Diagnostic Log, Add test FCO groups, Add overlapping FCO test groups
and the AutoCategory slow-action threshold. Keep a dedicated **Run Diagnostics**
button for the main `/ictest` suite. Put **Tracker Timing**, **Bookkeeping
Comparison** and **Filter Timing** directly below it as permanent buttons.

Below those four buttons, provide an **Other tools** dropdown for the remaining
tools using friendly names, a small
information panel and a **Run** button. Selecting an entry only updates its
description; it never runs the tool or changes settings. The information panel
explains purpose, prerequisites, affected data/items and any confirmation needed.
Run rechecks eligibility and obtains required consent. With no selection or an
unavailable/busy tool, Run is disabled with a precise reason.

Dangerous tools show their entire information text in **red**, with an explicit
warning so risk is not communicated by colour alone. This includes settings/
integration changes, creating/removing test data, destructive cleanup and real
item transfers; ordinary report generation is not itself dangerous.
Run must obtain a confirmation naming the selected action, affected scope and
consequences before execution. Reuse existing native confirmations where
available, add one where missing and avoid duplicate prompts. Cancelling changes
nothing; recheck eligibility before executing the confirmed action.

### Test and tool catalog

The table gives the proposed literal information text for each existing tool.
The first four have permanent buttons; the remainder use the dropdown (with
temporary-guide shortcuts where applicable). `WARNING:` entries display their
entire information text in red and require confirmation. AutoCategory saved
data and inventory are not protected by an InventoryCompanion settings snapshot.
No new slash command is invented for a function-only tool.

| Slash command | Nice name | Information text |
|---|---|---|
| `/ictest` | Run Diagnostics | Runs the main addon diagnostic suite, including rule checks and performance thresholds, and records pass/fail results. Does not perform guided visual acceptance. |
| `/ictrackperf` | Tracker Timing | Measures inventory scanning, display-list building and layout-model building. Keep the bank open/closed state unchanged until the test finishes. |
| `/ictrackperfcompare` | Bookkeeping Comparison | Compares tracker scan performance with and without bookkeeping. Keep the bank open/closed state unchanged until the comparison finishes. |
| `/icfilterperf` | Filter Timing | Compares item-filter performance and records a timing report. Requires an available character roster; inventory changes may invalidate the comparison. |
| `/icbankitems [1-20]` | Inspect Bank Items | Lists items in the standard and available subscriber bank without moving them. Open a bank first. Shows up to 10 items per bank by default. |
| `/ictransferstatus` | Inspect Transfer Status | Reports storage context, group eligibility, transfer queues and last results without moving items or starting a transfer. Available after addon initialization; a bank is not required to inspect status. |
| `/icactest verify` | Verify AutoCategory | Shows a read-only verification report for the active AutoCategory integration. Requires AutoCategory to be loaded. |
| `/icactest inject` | AutoCategory Recovery: One Missing Group | WARNING: Inserts one deliberately malformed backpack assignment into the active AutoCategory profile to exercise recovery. Back up AutoCategory settings first; confirmation required. |
| `/icactest inject1` | AutoCategory Recovery: Three Groups | WARNING: Inserts three deliberately malformed backpack assignments into the active AutoCategory profile to exercise recovery. Back up AutoCategory settings first; confirmation required. |
| `/icactest inject2` | AutoCategory Recovery: All Inventory Areas | WARNING: Inserts one deliberately malformed group assignment in each of seven inventory contexts. Changes the active AutoCategory profile. Back up AutoCategory settings first; confirmation required. |
| `/icactest inject3` | AutoCategory Recovery: Thirty Groups | WARNING: Inserts thirty deliberately malformed backpack assignments into the active AutoCategory profile to exercise recovery. Back up AutoCategory settings first; confirmation required. |
| `/icactest inject4` | AutoCategory Recovery: Five Groups | WARNING: Inserts five deliberately malformed backpack assignments into the active AutoCategory profile to exercise recovery. Back up AutoCategory settings first; confirmation required. |
| `/icactest remove` | Remove AutoCategory Test Setup | WARNING: Removes reserved InventoryCompanion test assignments from the active AutoCategory profile and may retry synchronization. Other assignments are preserved. Confirmation required. |
| `/icbankinvestigation` | Bank Transfer Investigation | WARNING: Transfers a marked backpack item to the personal bank to investigate integration events. Requires active AutoCategory synchronization, an available FCO deconstruction marker, a suitable unlocked single item and bank space. Confirmation required. |
| `/icttcguide start` / `/icttcguide cancel` | TTC Guided Walkthrough | WARNING: Guided TTC checks use temporary settings and may move Craft Bag items. Requires TTC and AutoCategory. Use the panel's Start/Next/Cancel controls; verification fixes and acceptance remain pending. Confirmation required before test mutations. |
| None; existing `RunWritInvestigation()` | Inspect Master Writ Candidates | Records sealed master writs and possible same-item-ID candidates from available inventory/storage. Candidates are not proof that a matching finished item is ready. Does not move items. |
| `/icclean` | Diagnostic Cleanup | WARNING: Removes known diagnostic saved-data entries and audits currency names. Changes saved settings; review the results and reload/logout to persist them. Confirmation required. |
| `/icclearoverrides` | Clear Rule Overrides | WARNING: Clears current shared or character profile rule data and returns rules to baseline defaults. Existing customizations will be lost. Back up settings first; confirmation required. |
| `/iccleanautocategory` | Clean AutoCategory Integration Data | WARNING: Removes owned AutoCategory integration data and assignments, preserving unrelated settings. Available only to the account permitted by this command. Back up settings first; confirmation required, then reload UI. |

Existing `/ictest` options (`verbose`, `veryverbose`, `copy`, `autocategory`,
`trackerperf`) remain available through the slash command; they are not five
additional test buttons. Guided selection adapts the legacy TTC command's
Debug-Key-based execution to panel controls; the key never advances its steps.

Keep existing setup shortcuts and temporary-guide shortcuts in their sections.
If also listed in the dropdown, they invoke the same action, not duplicate logic.
A guided selection enters walkthrough mode only when Run is pressed; that mode
hides all four permanent buttons and the dropdown/info/Run section, like other dangerous
sections. One-shot tools run and log results without entering walkthrough mode.
No additional fresh-profile preset is introduced beyond the existing setup actions.

Setup actions describe the affected profile, added groups, ordering/settings
changes and repetition behavior before execution. Preserve existing native
confirmations and integration eligibility. An unavailable optional integration
disables only its affected actions and gives a precise reason.

A fresh-profile preset recreates only its explicitly agreed setup, not an
unrecorded personal configuration. An in-addon snapshot cannot restore data
after the SavedVariables file containing that snapshot has also been deleted.

Temporary test actions are visibly distinct, have explicit start/cancel
behavior and can be removed when the associated investigation finishes.
Permanent diagnostics remain available without TTC or AutoCategory installed.

### Messages and log viewer

Debug messages and panel-launched diagnostic/guide progress go to the panel.
While expanded, do not duplicate them in chat/HUD. While minimised, mirror new
messages and full step instructions to chat, never HUD; retain the complete
text in the viewer. Long instructions use a short summary in the strip and
full details in chat. Expanding stops chat mirroring without replaying history.
Messages continue to be retained while
the panel is closed or minimised, within a documented bound.

Show severity and source/check identity where available, with explicit failures
and a visible indication when older messages are discarded. Provide a scrollable
view of current messages and existing retained diagnostic reports/events.
Viewing a report does not rerun it or clear it.

Normal gameplay notifications and errors retain their existing delivery.
Debug Mode and persistent Diagnostic Logging remain separate controls:
turning off disk logging does not silently disable the panel's current-session
messages or ordinary test-result display. A missing/malformed diagnostic store
is reported as unavailable, not presented as an empty successful history.

Existing slash commands remain available. Their explicitly requested verbose
output may remain in chat. Expanded panel actions must not require reading chat;
the compact strip may direct the author to full step details there.

Every panel-launched tool must route its progress, results and errors to the
viewer, including tools that currently write directly to chat/HUD. Use explicit
diagnostic output callbacks/exports, including asynchronous work and confirmed
dialog callbacks, rather than replacing global chat functions. Reports that
legacy slash commands deliberately raise in an error window are displayed as
reports in the panel, not mistaken for failures. Normal gameplay output remains
unchanged.

### Settings snapshots

Maintain two independent snapshots:

- **User-controlled snapshot:** Backup/Restore buttons capture and restore the
  whole installation's addon settings, including all account-wide and character
  profiles. A walkthrough never overwrites or consumes this snapshot.
- **Automatic walkthrough snapshot:** entering walkthrough mode captures the
  same whole-settings scope, with original identity, and stores a
  persistent active/recovery flag alongside it before temporary changes.
  Do not overwrite an unresolved recovery record with a new walkthrough.

Both use the same full-settings capture helper, rather than asking each guide
to enumerate what it will change. Include settings across every profile in the
current DEV or release settings global; do not mix installation identities.
Whole automatic restoration also rolls back other settings edits made during
the walkthrough, so disclose that consequence before starting.

Backup captures current in-memory settings, using actual
saved backing data rather than copying ZO_SavedVars interface methods.
Display snapshot identity, schema, scope and capture time.

Keep one user snapshot and one independent automatic snapshot. Confirm before
replacing the user snapshot. User Restore always requires confirmation,
explicitly warns that all addon profiles will be restored, validates the entire
candidate before changing settings and preserves data outside the settings
global plus snapshot/recovery records. A required reload must be
disclosed in that confirmation and performed programmatically.

Snapshots persist through normal reload/logout. Clearly distinguish
"captured in memory" from "saved to disk"; a crash does not save them.
Do not include inventory, other addons' settings, diagnostic history, runtime
state or either snapshot/recovery record. Exclude those records from every
profile, but retain ordinary settings, including any persisted panel position.
Do not use a per-guide setting whitelist that could omit an unexpected change.
Reject incompatible identity/schema or
malformed data without partially changing the current settings.

### Persisted walkthrough recovery

Store the walkthrough-mode flag and automatic snapshot together in SavedVariables.
The flag means an interrupted walkthrough may require recovery; it is not
permission to resume tests or evidence that any check passed.

Completion, cancellation and failure restore automatic settings, then clear
the flag and automatic snapshot only after successful restoration. A failed
restore preserves the recovery record and keeps conflicting actions blocked.
The user-controlled snapshot is untouched. Close requests cancellation and waits
for the same successful restoration before hiding the window.

On a new load, inspect the raw settings global and validate/recover persisted
active records before `PrepareSavedVariables()`, profile migration, ZOS saved
constructors or other normal consumers can process temporary settings. Validate
the recovery record and a separate candidate tree, not the live temporary tree.
Restore the original settings,
clear successfully recovered records and return to inactive/log-viewer mode;
do not resume guide progress automatically. Malformed/incompatible records or
restoration failures must be reported and preserved, not silently cleared.

Reload/logout can save both temporary settings and their recovery record.
A crash saves neither unsaved in-memory changes nor their unsaved snapshot, so
there is no promise that a new record reached disk. Inventory changes are
separate and cannot be undone by settings recovery.

## Preservation and compatibility

Existing diagnostic capabilities, native confirmations, Debug Mode and logging
semantics remain available. Ordinary gameplay controls and tracker visibility
remain unchanged. No runtime DEV-mode flag is introduced.
The R2 dependency/ownership amendment above supersedes the earlier IC-local
implementation assumption, not these behavior requirements.

Panel metadata belongs outside the strict `profile.debug` fields; exact
representation is an implementation-plan responsibility, not an open product
decision. Specify it at schema 17 and verify older DEV readers preserve it or
reject it without mutation before implementation approval. Validate the boundary
and retain actual compatibility/UAT results separately; source inspection or
unperformed tests must not be labelled passes. The current development schema
must not be bumped again casually.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | Debug Key only launches/closes the panel, never starts or advances tests in full/compact mode; settings launch opens the same panel without side effects. All Close routes cancel/restore a walkthrough and wait for successful cleanup before hiding; failure keeps the panel open/expanded. Cancel alone leaves it open. | Routing, delayed/failed cleanup and Cancel-versus-Close tests; in-game launch/close. |
| AC2 | Panel remains movable, screen-clamped and above ordinary inventory/bank UI while open, independent of normal panel hiding; native confirmations remain usable. | In-game inventory, bank, scene and global-hide checks. |
| AC3 | Instructions and results are distinct; Start automates supported setup; Next only advances after required evidence; blockers name actual missing conditions. | Focused guide tests and author walkthrough. |
| AC4 | Cancellation, failure and context changes cannot continue a test against the wrong profile; temporary settings restore, and incomplete item recovery is explicitly reported. | Synthetic cleanup/context cases; approved real guide run. |
| AC5 | Diagnostics and the three performance tools have permanent buttons; remaining tools use friendly dropdown names, selection-only information and explicit Run. Dangerous selections show red information plus a warning and require confirmation; cancellation executes nothing, and eligibility is rechecked. The whole section hides during walkthrough. Existing setup scope/confirmations remain. | Permanent-button routing, selection-without-execution, danger styling, cancelled/accepted confirmation, eligibility and hidden-section tests; approved real actions. |
| AC6 | Expanded debug/progress output stays in the viewer without duplicate chat/HUD; minimised output also sends full messages/instructions to chat, never HUD. Long steps have a readable strip summary and complete chat/log details. Expanding stops mirroring without replay; gameplay notifications remain unchanged. | Mode-routing and long-step regressions; actual strip fit/full-chat-text observation. |
| AC7 | Current messages and retained reports are readable; bounds/discarding and unavailable storage are explicit; logging-off still permits current-session display. | Bounded-buffer/storage tests and in-game viewer checks. |
| AC8 | Both independent snapshots capture all addon settings/account/character profiles using the same helper. Capture remains independent of later edits and includes unexpected guide-changed settings; restore warns of whole-profile rollback, validates all candidates before mutation, excludes backup/recovery/diagnostic/runtime data and preserves data outside the settings global. | Synthetic multi-profile, unexpected-change, exclusion/independence and malformed-input tests; backed-up, approved real restore. |
| AC9 | Settings Debugging submenu contains only Debug Mode and panel launch; moved controls work in the panel; product recovery controls remain unchanged. | Source/UI structure checks and in-game settings/editor inspection. |
| AC10 | Inactive mode shows upper-left temporary/permanent launchers and a full-height log viewer. Walkthrough mode shows controls and instructions above logs, hiding/blocking dangerous sections. Compact mode is a single-line instruction strip with Next, Expand and Close; Next shares execution, Expand only restores the full view, and Close cancels/restores before hiding. Window operations never advance tests. Completed cleanup restores inactive actions/results; failure does not unlock them. First load is open/expanded; later loads restore position and window state. Keyboard/mouse interaction suffices. | Offline mode/visibility/action-lock/persistence/compact-button tests and in-game inventory/reload/input checks. |
| AC11 | User and automatic snapshots remain independent. Persisted active walkthroughs recover settings before normal initialization without resuming tests; the flag/automatic snapshot clear only after successful restoration. Missing/incompatible/malformed recovery data is reported without partial restoration or silent loss. | Synthetic interrupted-load, failed-restore and independence tests; approved reload/logout recovery check, not a forced crash. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Immediate Debug Key test run versus panel launch. | Debug Key launches/closes only; tests require panel actions. | Older draft requested a persistent command panel; Tim now explicitly excludes interim test steps from the key. |
| D2 | Logs later versus initial viewer. | Include viewer initially. | The December 1 draft treated logs as future work; superseded by Tim's four-use list: log viewer replaces debug chat/HUD messages. |
| D3 | Command list alone versus guided/setup/test/log workspace. | Four distinct uses with instructions and results. | Tim explicitly listed all four uses and requested backup/restore, instruction/messages panes and permanent/temporary buttons. |
| D4 | Keep duplicate settings UI versus move debug controls. | Settings retain only Debug Mode and launch. | Tim explicitly requested removal of the other existing debug settings UI. |
| D5 | Ordinary panel visibility versus independent debug overlay. | Keep visible above normal UI while open; closing remains explicit. | Tim requested "stays on top all the time"; OS/native-modal limits are disclosed above. |
| D6 | Targeted snapshots versus whole-addon settings snapshots. | Capture all account-wide/character profiles for both independent snapshots with one helper. | Tim approved whole-settings scope for both to avoid a guide omitting a setting it later changes; unrelated edits during a guide are also rolled back. |
| D7 | Full-width sections versus a two-pane layout. | Buttons in one left-hand column; instructions above logs on the right. | Tim explicitly requested the left button pane and stacked right-hand instruction/log panels. |
| D8 | Always show walkthrough UI versus show it only for a selected guide. | Log-only right pane when inactive; instructions/logs and Start/Next/Cancel when active. | Tim proposed walkthrough mode and requested the document reflect the discussed behavior. |
| D9 | Temporary tests at the bottom versus near walkthrough controls. | Upper-left launchers select guided tests, then hide in favour of walkthrough controls; one-shot tests remain log-only. | Tim requested temporary tests higher, just above the control area, and hidden during walkthrough mode. |
| D10 | Window controls in the action column versus title bar. | Minimise and Close at the right of the title bar. | Tim explicitly requested title-bar placement. |
| D11 | Permanent tests below setup versus immediately below temporary tests. | Permanent launchers directly below temporary launchers when inactive; hidden during walkthrough under D12. | Tim explicitly requested permanent tests higher, just under temporary tests. |
| D12 | Disabled dangerous sections versus invisible sections during walkthrough. | Hide other test launchers, setup, snapshots and mutable debug/logging controls; retain walkthrough, read-only log browsing and window controls. | Tim explicitly requested dangerous sections be invisible to prevent other tests or accidental snapshots. |
| D13 | Shared snapshot versus independent user/automatic snapshots. | Preserve the user backup; automatically capture/restore walkthrough settings separately. | Tim proposed both roles and reaffirmed automatic recovery remains useful. |
| D14 | Memory-only walkthrough mode versus persisted recovery state. | Save active state with the automatic snapshot; recover on load, never auto-resume. | Tim explicitly requested storing walkthrough mode in SavedVariables so a new load knows recovery is needed. |
| D15 | Full window only versus compact walkthrough. | Include a movable single-line instruction strip with Next, Expand and Close. | Tim approved minimisation, then preferred the earlier single-line layout and explicitly requested `[Next] | [Expand] [Close]`. |
| D16 | Debug Key advances tests versus launch/close only. | Start/Next buttons perform the work; compact Next also starts an unstarted selected guide. | Tim explicitly stated the key cannot perform interim steps and Next must do the work. |
| D17 | Panel-only output in all modes versus compact chat mirroring. | Mirror full messages/step details to chat when minimised; summarise long instructions in the strip. | Tim explicitly requested minimised messages also go to chat and long steps use a summary in the pane with full text in chat. |
| D18 | One button per tool versus a hybrid button/selector layout. | Permanent Diagnostics/Tracker Timing/Bookkeeping Comparison/Filter Timing buttons; friendly-name dropdown, information pane and Run for the rest. | Tim explicitly approved the four-button hybrid; original Debugging controls are retained. |
| D19 | Ordinary information versus dangerous-tool warnings. | Dangerous selections have red information, explicit warning and confirmation before Run executes. | Tim explicitly requested red information and confirmation for dangerous tools. |
| D20 | Transient window state versus persisted position/state. | First load open/expanded; remember position, open/closed and expanded/minimised state thereafter. | Tim resolved Q4: start open and remember position/state. |
| D21 | Full controller navigation versus keyboard/mouse interaction. | Keyboard/mouse only for the first version; leave player input preferences unchanged. | Tim answered Q5 "no" to full controller navigation. |
| D22 | Disable Close during walkthrough versus cancel/restore first. | Cancel restores and leaves the panel open; Close shares cleanup, waits for success, then hides. Failure leaves the full panel open with the error. | Tim delegated Q7; selected cancel/restore-before-close to preserve useful window controls without abandoning temporary changes. |
| D23 | IC-local utilities/panel versus separately published library. | Shared utilities and panel with consumer-owned adapters; preserve settled UX. | Tim agreed to setup after discussing two publications and identified AutoNomNom as another consumer; R2 review pending. |

## Feasibility notes

The checkpointed [Debug Key handler](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Init.lua>) first advances
the TTC guide, otherwise runs diagnostics. The new panel replaces that routing,
not the underlying tests. The existing [Debugging submenu](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Settings.lua>)
provides the controls to move.

[DiagnosticLog.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/DiagnosticLog.lua>) already retains bounded
reports/events. [Utils.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Utils.lua>) owns common message
delivery and temporary capture; reuse those paths rather than adding competing
loggers. Direct diagnostic chat/HUD output also needs explicit panel routing.

ESO permits in-memory saved-setting snapshots, not arbitrary file copies.
The [plan](<002 DebugPanel - Implementation Plan.md>) records source contracts,
proposed persistence and the remaining safety investigation.

## Independent spec review

R1 status: COMPLETE - no confirmed blocking defects remain in reviewed R1.
Reviewer: independent `debug-panel-spec-reviewer`.
Completed: 2026-12-13; initial review plus focused closure of its findings.
Reviewed requirements revision: R1.
Corrected document SHA256 before insertion of this administrative review record:
`1560680C2AD64267672B7E24487B971FE724E53EE7CE26D8C6A9A0E66C658E4A`.

| Finding | Verified correction / disposition | Status |
|---|---|---|
| DP1: recovery ordering | Raw recovery precedes settings preparation/migration, ZOS constructors and normal settings consumers. | CLOSED; independently confirmed. |
| DP2: missing diagnostic launcher | Added `/ictransferstatus` with its friendly name and read-only information text. | CLOSED; independently confirmed. |
| DP3: direct chat/HUD output bypass | Explicit output-aware exports/callbacks cover diagnostic tools, confirmations and asynchronous results; no global output replacement. Concrete caller mapping is in the plan. | CLOSED; independently confirmed. |
| DP4: snapshot representation/older-reader safety | Technical plan/verification gate, not an unresolved product decision. The plan selects one root metadata record and records actual synthetic reader checks separately from pending implementation/UAT. | No product blocker; implementation verification remains required. |

R1 review is complete, not an instruction to review the spec again while
planning, reviewing the plan, implementing or reviewing code. Reopen only when
a later-phase change affects specified behavior/requirements; record why and
review the affected requirements. Initial finding closure is complete.
Review completion does not grant spec approval, plan approval or GO to code.

R2 status: PENDING for the shared-library amendment, dependency/ownership and
associated preservation/acceptance changes only. Reason for reopening: Tim chose
a separately published reusable utility/panel library after R1 review completion.
Unchanged R1 window behavior, launcher catalog and snapshot requirements are not
reopened.

## Approvals and acceptance

- Product discussion agreement: PENDING
- Explicit spec approval: PENDING
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding. Plan approval and a separate GO to code
remain required.
