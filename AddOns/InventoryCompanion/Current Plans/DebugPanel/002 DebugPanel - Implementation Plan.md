# Debug Panel: implementation plan

Status: R2 PROVISIONAL - shared-library adaptation; not approved; coding not authorized
TODO item: [F17, Debug Panel](../../../../Tasks/TODO.md)
Spec: [specification and independent review record](<001 DebugPanel - Specification.md>)
Spec review: R1 COMPLETE; R2 dependency/ownership amendment review PENDING.
Wash-up: [implementation/acceptance record](<003 DebugPanel - Post-Implementation Wash-Up.md>)
Owner: @Tim-P
Updated: 2026-12-13
Branch baseline: `feature/debug-panel`, TTC checkpoint `3594eec8`

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
This document describes proposed code shape, not implementation authorization.

## Shared-library boundary (R2)

The [library plan](<../../../LibTimsUtilities/Current Plans/SharedUtilities/002 SharedUtilities - Implementation Plan.md>)
now owns generic utility extraction, instance isolation, panel XML/rendering,
messages and registration mechanics. The remaining tasks here describe the IC
adapter and providers, not a second panel implementation.

`Core\Utils.lua` remains portable during transition. Its protective header is
the only current source change. At approved migration, extract its implementation
to the library and replace its manifest load with `Core\LibraryBinding.lua`.
That binding obtains `LibTimsUtilities:Create(InventoryCompanion)` and assigns
`this.Utils = instance.Utils`, retaining existing call sites. Do not copy
IC-specific routing into either utility implementation.

`Core\DebugPanel.lua` becomes a thin IC adapter around the returned instance,
registering the exact IC catalog, guide and providers. The library's proposed
instance API is still subject to independent review; do not claim IC tasks are
implementation-ready until that contract and consumer load order are approved.

Library setup is a separate local repository beside IC, not a runtime DEV mode
or a bundled copy. `InventoryCompanion-Libraries.code-workspace` opens IC,
LibTimsUtilities and AutoNomNom. No AutoNomNom runtime changes are part of this plan.

## Specification review boundary

The spec's completed R1 review and initial finding closure are authoritative.
Do not repeat it during plan preparation/review, implementation, code
review or acceptance. Reopen only when a later-phase change affects specified
behavior/requirements; record the change and review only affected requirements.
Initial finding follow-up is not a new routine spec review. Spec approval,
plan approval and GO to code remain separate.
R2 explicitly reopens library dependency/ownership and isolation requirements
only; these require focused independent review, not another full R1 review.

## Implementation verification gates

| ID | Obligation | Evidence required |
|---|---|---|
| V1 | Prove snapshot-format/older-reader safety. | Exercise the exact root metadata against the schema-17 checkpoint reader and older released-reader rejection tests; no live-data reuse until safe preservation/rejection is verified. |
| V2 | Pure candidate validation before commit. | Extract current preparation into raw-root candidate preparation; tests prove failure changes neither live globals nor active profile/integration caches. |
| V3 | Complete diagnostic output routing. | Cover every export/dialog/async callback in the output table below, including deliberately raised legacy reports; no expanded chat/HUD leaks. |
| V4 | Library/consumer boundary and dependency safety. | Approve the library API, test IC and a second synthetic consumer in isolation/together, update manifest and offline loader consistently, then perform approved dependency/package checks. |

### Actual planning evidence

On 2026-12-13, two isolated Lua 5.1 checks used synthetic settings only:

- **PASS:** Unmodified schema-17 TTC checkpoint preparation preserves the exact
  proposed root `debugPanel` metadata, active recovery flag and both independent
  snapshots.
- **PASS:** Actual `v1.10.0`-tagged schema-16 preparation rejects schema-17
  settings without mutating any synthetic root/profile/snapshot data. The older
  source was loaded from the tag, not simulated by changing today's schema number.

These checks establish the reader cases exercised, not completed snapshot
implementation or UI acceptance. Full malformed-data/restore/consumer tests,
other supported-reader cases, packaged identity checks and approved real
reload/logout recovery remain PENDING. No live SavedVariables, inventory or
filesystem settings were changed.

## Scope Creep Check

### Changed scope

| .lua file | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| Core\Utils.lua | Portable messaging/formatting/interaction library. | Extract generic implementation into LibTimsUtilities; retire local runtime copy after loader/tests migrate. | Transfers utility implementation to shared library; no IC feature dependencies added. | Yes: ownership transfer only. |
| Core\TTCGuidedTests.lua | Temporary Debug Key walkthrough, automated checks and recovery. | Expose explicit start/next/cancel/state and publish panel instructions/results. | Loses ownership of Debug Key and panel-run HUD/chat instructions. | Yes: presentation/input transfer, not TTC acceptance fixes. |
| Core\Tests.lua | Diagnostics, report saving and slash-command output. | Give panel-launched tests a panel destination while retaining CLI options. | Gains panel invocation/output support. | Yes: diagnostic presentation only. |
| Core\Settings.lua | Settings UI and confirmed diagnostic/setup actions. | Leave Debug Mode and launch in Debugging submenu; reuse existing dialogs from panel. | Debugging controls move to panel; product settings/recovery remain. | Yes: debug UI ownership transfer. |

### No change in scope

| .lua file | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| Core\Init.lua | Identity, initialization and debug routines. | Recover raw data before preparation; route the Debug Key; expose the output-aware rule clearing routine. | None | No |
| Core\Constants.lua | Defaults/constants. | Add agreed panel-state defaults and documented message bound if needed. | None | No |
| Core\DiagnosticLog.lua | Bounded persistent diagnostics and report storage. | Notify panel of new reports/clear results without duplicating store; preserve unavailable reason. | None | No |
| Core\SettingsUpgrade.lua | Saved-profile preparation and validation at login. | Extract raw-root candidate preparation and reuse it for validation/restore. | None | No |
| Tracking\ListsAndUndo.lua | Profile copies, list switches and undo. | Notify guide context changes. | None | No |
| Core\ScanPerformance.lua | Performance runners and reports. | Optional diagnostic output callbacks; preserve existing callback reports and CLI behavior. | None | No |
| Core\AutoCategoryInvestigation.lua | Confirmed item-transfer investigation and reporting. | Carry output/completion callbacks through dialogs and asynchronous work. | None | No |
| Tracking\AutoCategoryReports.lua | Reports on the AutoCategory integration, test mutations and verification. | Add output-aware test exports/dialog callbacks and use returned verification reports for panel runs. | None | No |
| Banking\ItemTransfersPanel.lua | Quick Transfers UI and diagnostic status. | Output-aware `ReportItemTransferDiagnostics`; preserve gameplay notifications. | None | No |
| Core\FCOItemSaver.lua | Marker integration and confirmed test-group helpers. | Pass diagnostic output through test-group helper error/results only. | None | No |
| Project\Tests\TTCGuidedTestsTests.lua | Guided-test regressions. | Adapt explicit invocation/presentation assertions; preserve existing expectations. | None | No |

### New Lua files

| .lua file | Origin | Intended responsibilities |
|---|---|---|
| Core\LibraryBinding.lua | New adapter replacing manifest load of local Utils. | Bind isolated library instance and expose its utilities under this.Utils. |
| Core\DebugPanel.lua | New IC adapter. | Register IC actions, guide and providers; delegate windows/messages to shared instance. |
| Core\DebugSettingsBackup.lua | New boundary module. | Snapshot capture/validation and confirmed scoped restoration of backing data. |
| Project\Tests\DebugPanelTests.lua | New tests in existing runner. | Routing, action/guide state, bounded messages and preservation regressions. |
| Project\Tests\DebugSettingsBackupTests.lua | New tests in existing runner. | Synthetic snapshot/restore safety and older-reader compatibility. |

Other expected edits: library owns `DebugPanel.xml`; no IC-local duplicate.
Update IC manifest dependency/binding ordering and `Project\Tests\Run-RuleTests.py`
library source loading,
focused runner stubs if required, in-game test reference, user manual and
unreleased BBCode changelog. No new textures, build system or external library.
Do not silently add unrelated cleanup/refactors. The extra diagnostic files are
required by review finding DP3, not new tests or changes to product behavior.

## Current implementation and prior art

- `Core\Init.lua`: `Initialize()` prepares profiles before ZOS constructors;
  `ValidateDebugSettings()`, in `Core\SettingsUpgrade.lua`, permits only `autoCategoryRemovedLines` inside
  `accountWide.debug`. New panel state must not be added there unvalidated.
  `this.Debug()` currently calls `TTCGuidedTests.Press()`
  then `RunTests("copy autocategory")`.
- `Core\Settings.lua`: existing native dialogs
  `InventoryCompanion_CONFIRM_CLEAR_DIAGNOSTICS`,
  `InventoryCompanion_CONFIRM_ADD_FCO_TEST_GROUPS` and
  `InventoryCompanion_CONFIRM_ADD_FCO_OVERLAP_GROUPS` must be reused.
- `Core\Utils.lua`: `DebugMessage`, `UserMessage`, `UserError`, `UserWarning`,
  `BeginMessageCapture` and `EndMessageCapture` centralise delivery/capture.
  Existing synthetic capture must retain its semantics.
  The shared-library extraction must preserve those functions per instance;
  IC initialization, not the utilities, wires the panel destination.
- `Core\Tests.lua`: `RunTests` is exported; `FinishTestReport`, `RunBankItems`
  and `RunCleanup` contain direct `d()` output. Panel routing cannot be achieved
  merely by changing `DebugMessage`.
- `Core\DiagnosticLog.lua`: `GetStore()` returns store plus unavailable reason;
  `RecordTestReport()` returns a report or explicit recording failure.
  Existing bounds are 1,000 events, 2,000 samples and 10 reports.
- `Core\SettingsChecks.lua`: exported `CopySavedValue` copies scalar saved
  trees. In `Tracking\ListsAndUndo.lua`, `CopyProfile`/`CopyItemListProfile` intentionally copy selected fields
  and are not whole-settings snapshot methods. In `Core\SettingsUpgrade.lua`, `PrepareSavedVariables()` reads
  the global, prepares all profiles and publishes conversions; it cannot be
  called on a live temporary tree before interrupted recovery.
- `Tracking\PanelLayout.lua` owns normal scene/global-hide behavior. The debug
  overlay must not be registered as an ordinary auto-hidden tracker panel.
- `Core\TTCGuidedTests.lua`: `Press()` and `/icttcguide` own the current guide.
  TTC wash-up W9/W10 remain outstanding; this plan does not fix or accept them.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Generic plugin framework versus direct catalog and small guide contract. | Direct catalog plus the guide methods actually needed. | Selected for this plan; plan approval pending. |
| D2 | Duplicate history versus session messages plus existing store. | 500 bounded current messages; read existing persistent reports/events. | Selected for this plan; plan approval pending. |
| D3 | Per-profile metadata versus one installation-owned root record. | Store `savedRoot.debugPanel` outside `Default` and strict `profile.debug`. One recovery record avoids competing whole-root restores. | Selected for this plan; V1 remains a verification gate. |
| D4 | Replace interfaces/globals versus validated in-place commit. | Prepare a detached whole-root candidate, preserve excluded records, commit backing data in place. User restore reloads; successful walkthrough exit refreshes consumers. | Selected for this plan; V2 remains a verification gate. |
| D5 | Direct Utils-to-panel dependency versus generic library callback. | Library utilities expose SetDebugOutput; IC wires its callback to its own panel instance. All consumer knowledge stays in adapters. | Tim clarified utility portability and approved shared-library setup; API review pending. |

## SavedVariables changes and migration

Persistence is required for settings snapshots and window position/state.
Proposed shape below is illustrative, not approved
or populated with real user data:

```text
InventoryCompanion_SavedVariables_dev                 RETAINED DEV global
  Default                                           RETAINED profile namespace
    <each account key>
      $AccountWide / <each character key>
        version = 17                                RETAINED schema
        <all ordinary settings>                     RETAINED, copied wholesale
        debug.autoCategoryRemovedLines               diagnostic; excluded
  debugPanel                                        NEW installation metadata
    formatVersion = 1                               positive integer, exact match
    position = { x = <number>, y = <number> }          optional until first movement
    open = true                                     boolean, first-run default
    minimised = false                               boolean, first-run default
    settingsBackup                                  USER snapshot; initially absent
      settingsName = <current SettingsName>           nonempty identity string
      schemaVersion = 17                            exact supported schema
      capturedAt = <timestamp>                      positive integer
      settingsTree                                  full settings global copy
        Default.<all accounts/profiles>               ordinary settings retained
        debugPanel.<format/position/open/minimised>   ordinary window settings retained
    walkthroughRecovery                             AUTOMATIC record
      active = false                                boolean, first-run default
      guideId = <registered guide ID>                required only when active
      snapshot = <same snapshot shape as USER>       required only when active
```

Release uses the existing `InventoryCompanion_SavedVariables` identity; no
runtime DEV flag or new identity literal. Both snapshots use a single
`CaptureSettingsTree(savedRoot)` helper on the actual current settings global.
Copy all ordinary settings, not a per-guide field whitelist. Exclude the root
snapshot/recovery records, diagnostic history and runtime/
interface objects; retain ordinary persisted panel settings. Restoration
preserves the excluded records separately and never recursively captures them.
The two backup records are distinct and excluded from the captured root's
`debugPanel`; diagnostic-only `debug.autoCategoryRemovedLines` is also excluded.
No whitelist of ordinary settings is used. Root metadata is not a ZO_SavedVars
profile and never changes account/character ownership. Unknown format/fields,
cycles, unsupported values, non-finite positions or inconsistent active/snapshot
state are boundary errors, not silently defaulted data.

Messages, step progress and runtime action locks remain transient; walkthrough
active/recovery state and its automatic snapshot are persisted. Publish the
active flag and complete snapshot together before guide changes; inactive state
has no pending snapshot. Preserve malformed/inconsistent records for explicit
error reporting, rather than inventing a snapshot or clearing active state.
First-run defaults: open, expanded and no backup; initial position comes from
the XML layout. Later loads restore saved position/open/minimised state,
clamping to the current screen. Recovery does not resume walkthrough steps.
Normal ESO reload/logout persists data; no arbitrary disk-file access is possible.

No second schema bump is proposed for this release. The planning evidence above
covers the checkpoint and tagged-reader cases only; V1 still requires the full
implemented-format matrix before live-data reuse. Validate every
affected profile before constructors. Missing new optional fields may use
documented defaults; malformed present fields must be reported.

## Data, compatibility, and failure contracts

- Reuse current profile validation for candidate restore data without rebinding
  live globals. Extract `PrepareSavedVariableTree(savedRoot)` from current
  `PrepareSavedVariables` candidate construction, using detached tables and
  collecting invalid-profile diagnostics without modifying live caches.
  Snapshot validation rejects malformed candidates; normal startup preserves
  its existing explicit migration/recovery policy. Publish/report only in the
  existing startup wrapper or after a fully validated restore commit.
  Validate the complete target set before committing any change.
- Identity, schema, target existence, scalar types/cycles and snapshot-format
  errors reject restore without mutation. Restore all profiles within the
  installation's settings scope; preserve outside globals and excluded metadata.
- Snapshot capture is a deep copy; later settings edits cannot change it.
  Confirm replacing the user snapshot and every user restore, including reload.
  Automatic restoration is covered by walkthrough consent and runs on exit/load;
  it never consumes or overwrites the user-controlled snapshot. Both manual
  restore and walkthrough consent disclose rollback across all settings profiles,
  including unrelated edits made during a walkthrough.
- Block conflicting actions/restores during an active guide. Check context before
  advancement and asynchronous mutations; clean up against original targets.
- External integrations/API failures become explicit unavailable/failed outcomes.
  Required addon-owned methods/state are called directly; do not hide defects
  behind optional guards, catches or success-shaped fallbacks.
- Keep native consent for mutations and transfers. Snapshot restoration is not
  inventory rollback. Preserve synthetic-test isolation from live data.
- Whole restore restores ordinary settings to the captured tree, including
  removing ordinary keys added after capture; preserve excluded metadata/
  diagnostics and outside globals. Do not merely merge old values and leave
  newly introduced temporary settings behind. Preserve existing backing-table
  identities where constructors already hold references.

## New textures

N/A. Use existing ESO controls/textures; no picker or summary-bounds changes.

## Diagnostic output contracts (DP3 correction)

Library utility routing is generic: `SetDebugOutput(callback)` accepts the
consumer-provided enabled-debug destination and otherwise preserves legacy
behavior. IC wires that callback once from initialization; the utility module
never references DebugPanel/DiagnosticLog or IC feature state. Do not replace
`UserMessage/Error/Warning` globally: selected diagnostics explicitly accept
the output callbacks below, while gameplay and synthetic capture stay unchanged.

Each selected diagnostic export accepts an optional `onMessage(level, text)`
callback. With it, publish all that action's progress/results/errors through
the callback instead of its legacy `d()`/HUD path; without it, retain existing
CLI behavior. Validate supplied callbacks at entry. Do not replace global `d`,
HUD functions or synthetic message capture, and do not capture unrelated
gameplay notifications during asynchronous work.

The panel binds the callback to action identity and `AppendMessage`. Async
completion uses a separate `onComplete` callback so hiding/locking is based on
actual completion, not return from a launch function. Optional callbacks and
dialog context remain transient and never enter snapshots.

| Source / export | Concrete caller changes |
|---|---|
| Core\Tests.lua: `RunTests`, `FinishTestReport`, `RunBankItems`, `RunCleanup` | Export the two local tools for catalog use; pass callbacks through initial checks and final report/recording failure. Panel suite reports full lines irrespective of CLI verbosity; synthetic test messages remain in their existing capture path. |
| Core\ScanPerformance.lua: the three existing exported runners | Add message callback alongside existing report-completion callback; route all start/finish lines. Panel completion records report lines through DiagnosticLog. CLI wrappers retain existing behavior, including deliberate report errors. |
| Banking\ItemTransfersPanel.lua: `ReportItemTransferDiagnostics` | Accept the callback and publish `GetItemTransferDiagnosticLines()` read-only. Do not modify normal Quick Transfers warnings or transfer state. |
| Core\Init.lua: new `RunClearRuleOverrides` | The existing slash closure calls the export without callbacks; catalog calls with callbacks and consent. |
| Tracking\AutoCategoryReports.lua: `ShowTestMutation`, `InjectTestAssignment`, `RemoveTestAssignment`, `VerifyTestAssignment` | Thread callback through existing native dialog data; use `VerifyTestAssignment`'s returned report for the panel, not `ShowTestVerification`'s deliberate error. Keep product recovery output outside these test calls unchanged. |
| Core\AutoCategoryInvestigation.lua: `Run`, `RunIfBankOpen`, `Start`, `Finish` | Carry callbacks in dialog data and active work, including prerequisite errors, event progress, return outcome and report recording failure. Existing bank consent remains a single dialog. |
| Core\FCOItemSaver.lua and Core\Settings.lua: test-group helpers/dialog callbacks | Pass callback only for panel-initiated test-group actions. Existing settings callers without it retain their messages; dialog cancellation reports no mutation and releases action ownership. |
| Core\DiagnosticLog.lua: `Clear` | Allow confirmed panel clear to report through callback; retain store invariants and ordinary CLI/default output. |

No catalog action is evaluated as a slash-command string. Map action IDs to
maintained exports and fixed arguments. Recheck action/selection/profile identity
at consent completion; cancelled dialogs perform no action.

## Implementation tasks

Shared-library extraction/panel/API approval precedes the IC binding work.
IC execution dependencies: **Task 4 -> Task 1 -> Task 2 -> Task 3 -> Task 5**;
Task 3 also directly depends on Task 4. Numbering does not imply execution order.

### Task 1: Window, launch and settings relocation

- Depends on: Task 4's metadata/restore boundary and shared library L1/L2.
- Spec coverage: AC1, AC2, AC9, AC10.
- Files/methods: create `Core\LibraryBinding.lua` and `Core\DebugPanel.lua`;
  modify `Core\Init.lua`, `Core\Settings.lua` and manifest.
- Contracts: IC adapter `DebugPanel.Initialize()` registers providers/actions.
  Its `Open()`, `Close()` and `Toggle()` delegate to the library instance;
  initialize once, opening has no diagnostic side effects. `Toggle()` only
  opens/closes, never calls guide Start/Advance. Create `SetMinimised(boolean)`;
  compact mode has instruction and Next/Expand/Close in one horizontal strip. Window movement clamps
  and saves position plus open/minimised state under the agreed contract.
  `Close()` records close intent and invokes selected-guide cancellation;
  it hides/persists closed state only after the guide reports successful
  required cleanup, not merely when `Cancel()` returns. Failed cleanup keeps
  the panel open/expanded with recovery evidence; repeat close requests must
  not launch duplicate cleanup. Cancel without close intent leaves it open.
- Caller wiring: declare minimum library dependency; library loads its own XML/Lua.
  IC manifest loads Init, LibraryBinding instead of Utils, then existing modules
  and the IC DebugPanel adapter before addon initialization. LibraryBinding creates
  only transient utility/instance state and never reads unprepared saved settings.
  After raw recovery, saved validation and DiagnosticLog.Start, initialize panel
  providers and wire SetDebugOutput before normal integration/module diagnostics
  or settings callbacks. Settings creation may follow. Debug handler calls `Toggle()`;
  Open Debug Panel calls `Open()`. Native confirmation dialogs retain precedence.
- State/data flow: library instance owns transient window/control state; IC
  provider validates/persists visibility/position. Debug Mode reads/writes the
  existing account flag. Do not inherit tracker scene/global-hide registration.
- Layout: one left pane with vertically stacked action buttons; one right pane
  with instructions above logs only for a selected walkthrough. Otherwise logs
  fill the right pane. Upper-left temporary launchers are replaced by
  Start/Next/Cancel in walkthrough mode, matching spec decisions D7-D9.
  Minimise and Close belong at the right of the title bar, not in the action
  column, matching decision D10.
  Permanent tests sit immediately below temporary launchers when inactive,
  before snapshots/setup, matching decision D11. Walkthrough mode hides all
  other test/setup/snapshot sections and mutable debug/logging controls;
  only walkthrough controls, read-only log browsing/status and window controls
  remain, matching decision D12.
  Restore persisted window state at initialization; first run opens expanded.
  Support keyboard/mouse only, without changing the player's input mode.
  Compact mode replaces the full layout with a single-line instruction and
  `[Next] | [Expand] [Close]`. Next reuses guide execution; Expand only calls
  `SetMinimised(false)`, and Close uses cancel/restore-before-hide. No dangerous
  section or log pane appears.
- Preservation/errors: retain product settings/recovery and existing dialog
  actions; update chat-specific tooltips. No automatic mode/integration changes.
- Verification: launch has zero test/mutation calls; settings controls moved
  exactly; actual topmost/movement/input checks require in-game observation.

### Task 2: Viewer and diagnostic delivery

- Depends on: Task 1.
- Spec coverage: AC6, AC7.
- Files/methods: `Core\DebugPanel.lua`, `Core\Init.lua`,
  `Core\DiagnosticLog.lua`, `Core\Tests.lua` and the diagnostic export files
  mapped in the output-contract table above.
- Contracts: adapter delegates `DebugPanel.AppendMessage(level, source, text)`
  to its library instance. Register an IC history provider and refresh it through
  `RefreshHistory()`; library supplies bounded messages with explicit discarded count,
  read-only existing-store view with unavailable reason. Propose 500 current
  messages; final bound is a plan decision. Never copy unbounded full histories.
  `AppendMessage` retains full text and mirrors new messages to chat only while
  minimised. Guide instructions supply full text plus a deliberate compact
  summary when the full instruction cannot fit the strip; send full details
  to chat and retain them in the viewer. Preserve chat length/format boundaries
  without silently truncating full text; no compact HUD duplication.
- Caller wiring: IC Initialize wires its instance's generic SetDebugOutput
  callback to the panel sink. `DebugMessage` publishes there when enabled; normal
  `UserMessage/Error/Warning` retain delivery outside an explicit debug action.
  Panel invocation of `RunTests` selects panel output; `FinishTestReport` publishes
  completion/recording failure there. Report/clear notifications refresh history.
  Apply the complete export/dialog/async mapping above; no catalog action
  bypasses the panel sink when invoked from the panel.
- State/data flow: session display is independent of Diagnostic Logging;
  persisted reports continue through `RecordTestReport`. Closed/minimised windows
  retain messages without implicitly opening or rerunning actions.
- Preservation/errors: do not interfere with existing synthetic message capture
  or legacy explicit verbose CLI output; normal gameplay delivery is unchanged.
- Verification: expanded runs have no duplicate chat/HUD; compact runs mirror
  full messages/instructions to chat with a fitting summary, never HUD.
  Expanding stops mirroring without replay; gameplay notices remain unchanged.
  Cover logging-off, closed-window, overflow and malformed-store cases.
  Prove second-consumer messages, limiter/capture state and histories never enter
  IC's instance. Do not implement shared rendering/buffering in the IC adapter.

### Task 3: Action areas and guided-test presentation

- Depends on: Tasks 1, 2 and 4; agreed catalog.
- Spec coverage: AC3, AC4, AC5, AC10.
- Files/methods: `Core\DebugPanel.lua`, `Core\TTCGuidedTests.lua`,
  `Core\Tests.lua`, existing settings-dialog callbacks.
- Contracts: create `DebugPanel.RunAction(actionId)` and
  `UpdateGuide(checkId, state, instruction, expectedResult)` as adapter calls
  into the library registration/presentation interface. A small explicit
  catalog supplies labels, eligibility reason, mutation/confirmation behavior
  and the production callable. Temporary actions are marked separately and
  identify whether they are one-shot or guided.
  Create `DebugPanel.SelectTool(actionId)` to update selection/information only,
  with no execution or guide-mode transition. Dropdown entries use the spec's
  friendly-name catalog; Run calls `RunAction` only after eligibility/consent.
  Diagnostics and the three performance buttons dispatch their own catalog
  actions independently of dropdown selection; performance entries are not
  duplicated in that dropdown. Dangerous-action metadata selects red information
  text and an explicit warning. Run obtains the existing native confirmation,
  or a new one if none exists, without double prompting; bind consent to the
  selected action and recheck eligibility before execution.
  Hide all four permanent buttons and selector/info/Run during walkthrough mode.
  Create `DebugPanel.SelectGuide(actionId)` to enter ready walkthrough mode
  without executing setup; show instructions/controls and hide all conflicting
  test/setup/snapshot sections and mutable debug/logging controls. Enforce
  action ineligibility at invocation, not only through control visibility.
  Selection calls `DebugSettingsBackup.BeginWalkthrough` to capture the automatic
  snapshot and persist active state before guide changes. Exit restores that
  snapshot and clears recovery state only after success.
  Completion/cancellation after successful required cleanup clears the selection,
  restores log-only layout/actions and retains messages/results; cleanup failure
  does not unlock hidden actions.
  Adapt the TTC guide with explicit `Start()`, `Advance()` and `Cancel()` entry
  points rather than letting Debug Key start it.
- Caller wiring: button callbacks invoke catalog actions; setup buttons call
  existing confirmed FCO dialogs. Run Diagnostics calls `RunTests` with panel
  destination; each performance button calls its own exported callback runner.
  Guided temporary buttons call `SelectGuide`; one-shot buttons
  run without changing walkthrough mode. Full Start and compact Next in ready
  state call the selected guide's `Start()` after consent; subsequent Next calls
  `Advance()`, and Cancel calls `Cancel()`, with state-appropriate eligibility.
  Guide transitions publish state/instructions/results to the panel/logger,
  including cleanup completion/failure that resolves pending Close intent.
  Full/compact/Debug Key Close all call the same `DebugPanel.Close()` path;
  cancellation without close intent returns to the open normal panel.
  Dropdown selection calls `SelectTool`; its Run button dispatches the selected
  existing handler/export. Guided dropdown actions call `SelectGuide` only on Run.
  Reuse existing confirmations and add explicit consent for destructive handlers
  that previously had none. Use performance callback exports, not CLI wrappers
  that intentionally raise their report as an error. Route results to the panel.
- State/data flow: guide owns progress/original settings/sample evidence; panel
  owns presentation and conflicting-action eligibility. Validate original
  profile/context before every advancing or asynchronous mutating callback.
  `SetUseCharacterItemList`, `CopyProfile`, consent callbacks and each guide
  timer validate original profile/context before mutation. A change requests
  cancellation/cleanup against the captured scope, never another profile.
- Preservation/errors: wrong-context/blocked/pending/failed outcomes remain
  distinct. Preserve automatic safe setup and cleanup. Do not repair TTC W9/W10
  here or present the known pending TTC guide as accepted.
- Verification: synthetic guide with actual independent expected outcomes;
  no advance on window operations; cancel/failure/context restoration; setup
  scope/repetition and optional-addon eligibility. Cover four-button routing,
  red dangerous-selection information, cancelled confirmation executing nothing
  and eligibility rechecks. Actual colour/readability remains an author check.

### Task 4: Settings snapshot safety and controls

- Depends on: None. Build the raw metadata/candidate boundary first; Task 1
  supplies the later controls, and Task 3 wires guided actions to it.
- Spec coverage: AC8, AC11 and persistence portion of AC10.
- Files/methods: create `Core\DebugSettingsBackup.lua`; modify
  `Core\Init.lua`, `Core\Constants.lua`, `Core\SettingsUpgrade.lua`,
  `Core\DebugPanel.lua` and required manifest load order.
- Contracts: propose `DebugSettingsBackup.ValidateProfiles(savedRoot)` before
  constructors; shared `CaptureSettingsTree(savedRoot)` deep-copies the complete
  settings global with the documented exclusions. `Capture()` uses it for the
  user snapshot, as does automatic walkthrough capture;
  `ValidateRestore(snapshot)` prepares fully validated copies without mutation;
  `Restore(snapshot)` restores the whole settings scope after consent and reloads as disclosed.
  Create `BeginWalkthrough(guideId)` to store the same whole-settings snapshot
  and active state without overwriting a user backup or unresolved recovery;
  `EndWalkthrough()` restores automatic settings and clears the record only
  after successful restoration. Create `RecoverInterruptedWalkthroughs(savedRoot)`
  to validate/restore the persisted active record before normal consumers load.
  Reuse `PrepareSavedVariableTree(savedRoot)` to prepare a detached restore
  candidate, reattach excluded records and validate every profile/metadata field
  before committing. Normal `PrepareSavedVariables()` calls the same extracted
  preparation logic and retains its current publish/report behavior.
- Caller wiring and cold-load order: `Initialize()` remembers first-run identity,
  initializes DiagnosticLog and registers FCO built-in groups (no addon-settings
  consumers), then calls `RecoverInterruptedWalkthroughs(_G[this.SettingsName])`
  **before** `PrepareSavedVariables()`, migrations or ZOS constructors.
  Recovery validates its record and detached candidate independently of temporary
  live settings. After success, normal preparation/construction/validation,
  DiagnosticLog.Start and panel initialization run, displaying recovery evidence.
  Failed recovery preserves the record, reports the boundary error and stops
  initialization; it does not continue with temporary settings.
  Panel Backup/Restore buttons
  check action exclusion, show required native consent and invoke the boundary
  module. User restore commits validated backing data in place and requests its
  disclosed reload. Warm walkthrough restore waits for item cleanup, commits
  original settings, invalidates rule caches, calls
  `AutoCategoryIntegration.OnProfileChanged()`, `RefreshProfileSettings()` and
  `TrackingSnapshot.UpdateConsumers("walkthrough restore")`, then updates panel
  position/state. Clear the automatic record only after successful restore/refresh.
  Cancel keeps the normal panel open; pending Close hides it only afterward.
  Any failure preserves recovery evidence and keeps the panel open/expanded.
- State/data flow: both snapshots cover the whole current installation's settings
  global, including all profiles; common exclusions prevent recursive capture.
  Panel displays identity/time/schema and
  memory-versus-disk persistence status. No user data enters repository evidence.
- Preservation/errors: malformed/incompatible candidates leave all profiles
  unchanged. Do not mutate globals during dry-run validation or fake successful
  recovery. Prove older-reader behavior before normal-profile testing.
- Verification: deep-copy independence, snapshot overwrite consent, whole-target
  validation before commit, wrong identity/schema, cycles, unknown unrelated data,
  no nested snapshots, fresh-profile defaults and older DEV reader safety.
  Add interrupted reload/logout, absent/malformed active snapshot, restoration
  failure, user-backup independence and clear-only-after-success regressions.
  Include multiple account/character profiles, an unexpected guide-changed field
  outside a declared test scope, retained ordinary panel settings and excluded
  snapshot/recovery records. Verify all-profile validation before any mutation.
  Simulate crash semantics offline; never force a client crash for acceptance.
  Verify recovery precedes preparation even when temporary live values are
  invalid, and profile/table references remain valid after warm restoration.

### Task 5: Focused verification and user documentation

- Depends on: Tasks 1-4; code review and in-game approval follow separately.
- Spec coverage: AC1-AC11.
- Files/methods: new panel/backup tests, existing guide tests, runner stubs only
  where needed; update in-game reference and publishing BBCode manual/changelog.
- Changes/callers: use the existing Lua 5.1 runner; add no tooling. Panel-guided
  acceptance uses explicit action buttons instead of repeated Debug Key presses.
  Keep generic instructions for features without the new panel available.
  Update runner bootstrap to explicitly load the sibling library source and
  binding before utility-dependent tests; missing library source is a clear error,
  not fallback to a stale local copy. Library regressions live in its repository.
- State/data flow: synthetic profiles/items only offline; retained reports use
  diagnostic storage. Real restore/transfer checks require approved backups.
- Preservation/errors: no borrowed TTC pass rates or unperformed UI claims.
- Verification: map every criterion below, independent review, approved UAT and
  actual author results. Documentation describes implemented decisions only.

## Verification and acceptance mapping

Proposed focused command after implementation:
`python Project\Tests\Run-RuleTests.py --test-filter "Debug Panel|Debug settings backup|TTC guided|Debug key"`

| Spec criterion | Task | Required evidence | Actual result |
|---|---|---|---|
| AC1 | 1, 3, 4 | All Close routes wait for successful restoration, delayed cleanup cannot hide/persist closed, failure stays open/expanded, Cancel leaves open; key never starts/advances. | PENDING |
| AC2 | 1 | Real inventory/bank/global-hide/native-modal visibility. | PENDING |
| AC3 | 3 | Guide transition tests and exact author instructions. | PENDING |
| AC4 | 3 | Cancellation/context/failure cleanup and explicit recovery evidence. | PENDING |
| AC5 | 3 | Four independent permanent buttons, remaining dropdown tools, red warning information, no selection/cancel execution, confirmation/eligibility and walkthrough hiding; preset preservation. | PENDING |
| AC6 | 2 | Expanded panel-only output; compact full-text chat mirroring, fitting long-step summaries and no HUD/history replay. | PENDING |
| AC7 | 2 | Bounds, storage failure, closed-window and logging-off tests. | PENDING |
| AC8 | 4 | Shared whole-settings capture, multi-profile/unexpected changes, independent snapshots/exclusions, complete prevalidation and whole-profile rollback warning; approved real restore. | PENDING |
| AC9 | 1 | Settings structure and real settings/editor inspection. | PENDING |
| AC10 | 1, 3, 4 | Compact/button/cleanup behavior, first-load open/expanded, remembered position/open/minimised state, screen clamping and keyboard/mouse interaction. | PENDING |
| AC11 | 3, 4 | Independent snapshots, validated interrupted-load recovery before consumers, preserved failed recovery and no automatic test resumption. | PENDING |
| R2 | library L1/L2, IC 1/2/5 | Standalone library, per-installation utility/window state, two-consumer isolation, minimum-version dependency and adapted offline loader. | PENDING |

Offline tests cannot prove on-screen layering, protected interaction, disk
persistence or visual correctness. Before real changes, verify separately
labelled DEV/release external backups and current global/schema identity.
Actual older-schema migration remains the separate release-test requirement.

## Independent plan review

Reviewer: PENDING
Reviewed plan/spec revision and source identity: PENDING
Findings and re-review: PENDING - review not yet requested.

## Approvals

- Explicit spec approval and revision: PENDING
- Explicit plan approval and revision: PENDING
- Explicit GO to code: PENDING

## Implementation record and deviations

No panel code has been implemented. The author authorized the checkpoint/branch,
specification work, independent spec review/finding corrections, the review
boundary template update and this implementation plan. Product decisions remain
in the reviewed spec; plan review/approval and GO to code remain pending.

## Independent code review and verification

- Reviewer, findings, corrections and re-review: PENDING
- Actual tests and retained evidence: PENDING
- Unavailable checks/limitations: PENDING

## Acceptance and handoff

- Approved in-game scope and actual author results: PENDING
- Explicit feature acceptance: PENDING
- Delivered user docs, TODO/archive/index closeout: PENDING
- Panel commit/merge authorization: PENDING
- Release: separate process; not authorized.
