# Private library testing: post-implementation wash-up

Status: ACCEPTED - historical record
Spec: [feature specification](<001 LibraryTesting - Specification.md>)
Plan: [implementation plan](<002 LibraryTesting - Implementation Plan.md>)

## Closeout and evidence limits

On 2026-12-20 Tim reported that the guided tests worked smoothly and the UI
was about the right size, and said the tester feature passes and is complete.
Independent review and focused re-review are recorded under W17. His in-game
run preceded the active-report restart guard correction; that correction was
reviewed and tested offline, not separately verified in game.
At closeout the private tester's isolated Lua 5.1 suite passed 50/50, including
integration against the current, uncommitted library checkout.

Earlier individual checks were not all confirmed in game: startup without the
library, colour-dialog cancellation, addon selection, individual unit failure
details and several intermediate UI revisions. W3's missing divider lines were
reported but no separate resolution was recorded. Retain the detailed reports
below as historical evidence, not outstanding acceptance claims or current
test instructions. The library owns its messaging scenarios and their
separate ongoing work.

## Issue List

### W1: Set up addon selections for testing

**Report - what it is:** Preparing an addon selection manually for each test
is inconvenient. Tim requested two buttons in the private test panel: one for
LibTimsUtilities and one for Writs.

**Solution (plan):** Originally, the LibTimsUtilities button selected the minimal library
test setup without Addon Selector. The Writs button applies a hard-coded
snapshot of Tim's current Addon Selector `Writs` package; it does not read
the package at runtime. Both actions reload the UI after applying their
selection. The ESO addon manager can change addon enablement; Addon Selector
uses it rather than editing `AddOnSettings.txt` directly.

The global `Writs` pack inspected on 2026-12-19 contains 76 addon entries.
Some are installed as nested addons rather than top-level directories. The
hard-coded setup also includes TimsPrivateTestSuite, as Tim requested, so
the private panel remains available after switching to Writs. This does not
change the Addon Selector pack. Later edits to that pack will not update the
hard-coded snapshot automatically.

The **Finished** action asks for confirmation that it will log the player
out, enables Addon Selector and its required LibScrollableMenu dependency,
reloads the UI, and logs out. Addon Selector's existing per-character logout
configuration determines the selection it applies; this is not a general
restore of an arbitrary previous selection. If no valid logout pack is
configured or Addon Selector cannot run, report the problem rather than
claiming the normal setup has been restored.

The UI reload destroys addon runtime state. A pending confirmed logout
therefore needs a safely validated, one-use handoff across the reload. A
stale handoff must not cause a surprise logout on a later login. Before W1,
the test addon declared SavedVariables names but created no data; the data
shape, validation and lifecycle required review before implementation.
An ESO developer has described the `EVENT_PLAYER_ACTIVATED` second parameter
as false for activation caused by UI reload and true for login or zone
activation; actual behavior still needs in-game verification.

The library setup contains TimsPrivateTestSuite, LibTimsUtilities,
VotansKeybinder and libAddonKeybinds, as previously requested for testing.
Before applying a setup, check that its named addons are available; report
missing addons without changing the selection. Apply and verify selection
changes through the ESO addon manager, with bounded retries for dependency
ordering. If a change cannot be applied, attempt to restore the previous
selection and report any failure instead of reloading.

The Finished confirmation prepares a one-use, character-scoped handoff in
the addon's own declared SavedVariables. Validate persisted data before use
and preserve unrelated fields. On the first activation after reload, consume
the handoff; log out only for a recent handoff belonging to this character,
on activation caused by UI reload, after Addon Selector has initialized with
a configured logout pack. On login, zone activation, expiry or missing
prerequisites, clear the handoff and report why logout did not occur. A
cancelled confirmation changes nothing.

Offline Lua 5.1 tests must cover both selections, dependency ordering,
missing addons, unsuccessful application and recovery, confirmation and
cancellation, the reload/logout handoff, stale and wrong-character data,
and missing Addon Selector configuration. In-game verification remains
separately approved and pending.

**Brief record of the fix:** Implemented in the private checkout. The two
setup actions use the ESO addon manager; Finished uses a confirmed,
character-scoped reload handoff and checks Addon Selector before logout.
The installed Writs pack was compared read-only against the hard-coded
selection: all 76 pack entries plus TimsPrivateTestSuite matched.
The isolated Lua 5.1 suite passed 18/18 checks, including a simulated
reload. Independent review and focused re-review found no significant
issues. Tim reported on 2026-12-19: "finish button works perfectly."
Other in-game checks remain pending. W3 supersedes the Writs setup.

### W2: Picker test opens too low

**Report - what it is:** In game, the picker opened at the test panel's
position and its bottom edge was clipped.

**Solution (plan):** Pass `GuiRoot` as the test's anchor so the library opens
the picker at the screen's top-left. Leave the library's positioning
contract unchanged; IC intentionally positions its picker over its editor.

**Brief record of the fix:** The test now passes `GuiRoot`; the library is
unchanged. The private suite passed 18/18 isolated Lua 5.1 checks, including
the picker integration under stubs. Focused independent review found no
significant issues. Tim reported on 2026-12-19 that the icon picker "seems
to work flawlessly" and confirmed that Select shows its result.

### W3: Test panel layout

**Report - what it is:** Tim said the Writs setup button is not needed and
requested separate Setup and Tests columns:

```text
+--------------------------------------------------+
| Tim's Private Test Suite                       X |
+--------------------------------------------------+
| SETUP                     | TESTS                |
|                           |                      |
| [ LibTimsUtilities ]      | [ Test Picker ] *    |
|                           | [ Unit Tests ] *     |
|                           |                      |
+---------------------------+----------------------+
| [ Finish ]                                       |
+--------------------------------------------------+

* Shown when LibTimsUtilities is loaded.
```

**Solution (plan):** Remove the button and the unused hard-coded Writs
selection while preserving the library setup and Finished actions. Do not
change the Addon Selector pack. Reorganize the panel as shown above; IC and
AutoNomNom setups are outside the current library-testing scope. Keep the
dividing lines but do not display or check a selected package. The library
setup reloads after successful application.

The Unit Tests action calls `LibTimsUtilities.RunReleaseUnitTests()`, the same
function as the library's Debug Key. It writes the release-suite report to
the library's diagnostics and prints the result in chat. Because it changes
saved diagnostic data, require explicit confirmation before running it.
Afterward, show a dialog reporting whether the suite ran and, when available,
the passed and total counts. Report an execution error or unavailable result
explicitly rather than presenting it as a pass. Pressing OK on the result
dialog reloads the UI; cancelling the initial confirmation does not run tests
or reload.

Show library test actions whenever LibTimsUtilities is loaded, independently
of ESO's enabled addon selection. If it is not loaded, open the panel silently
and hide its tests; if an API is unavailable in a loaded library, disable the
corresponding action. Future addons' tests can appear alongside when those
addons are loaded; their implementation is outside W3. Register separate
confirmation and result dialogs for the release suite. Invoke the external
suite only after confirmation, read its freshly written diagnostic report,
and report errors or a missing or unparseable report without claiming a pass.
Show the result after the
confirmation dialog closes and reload only on result-dialog OK.

**Brief record of the fix:** Removed the button and preset; the Addon
Selector pack was not changed. The isolated Lua 5.1 suite passed 17/17,
including the library setup and Finished checks. Focused independent review
found no significant issues. The revised column layout and loaded-addon
detection passed independent review and 24/24 isolated Lua 5.1 checks.
Tim reported that Unit Tests ran successfully; the library's saved report
showed `0.1.0 | 3/3 tests passed`. Tim considers W3 done but reported that
the requested divider lines were not visible. The offline XML checks established
that divider controls exist, not that they render in game; the missing lines
were changed to solid-colour controls after Tim authorized the outstanding
actions. The private Lua 5.1 suite passed 24/24 and independent review found
no significant issues; in-game rendering verification is pending. Startup
without the optional library is offline-tested but has not been reported as
tested in game.

### W4: Cursor mode after choosing a colour

**Report - what it is:** Tim reported that after choosing a colour, the
colour picker closes but the game leaves cursor mode while the icon picker
remains open, making its Select button difficult to use.

**Solution (plan):** Re-enter cursor mode after ESO closes the colour dialog,
on both acceptance and cancellation, while the same icon picker remains open.
ESO invokes the colour callback before releasing the dialog, so defer cursor
restoration and ignore it if the picker has since closed or been replaced.

**Status:** Implemented in LibTimsUtilities. Independent review found no
significant issues; the library's isolated Lua 5.1 suite passed 24/24,
including deferred cursor restoration and closed/replaced picker checks.
Tim initially reported that the cursor did not return, then reported that it
was working. In-game verification of colour-dialog cancellation is pending.

### W5: Library in-game UI and spam-filter checks

**Report - what it is:** The existing in-game release suite covers only a
small part of the library's messaging behavior. Tim requested observed UI
tests, including spam-filter checks, through the private tester.

**Solution (plan):** Define the checks and expected outcomes before
implementation. Automated in-game checks can use synthetic inputs and the
library's message-capture API to inspect filtering results, including spam
behavior, without requiring a person to judge each result. Capture bypasses
real chat and screen output, so separately plan a clearly identified visual
check of actual output. Tests must not mutate live inventory or consumer
settings. Keep test behavior with the owning project and use the private
tester to launch it; do not build a partial Debug Panel for this purpose.

For observed tests, add a third **Current Test** column to the private panel.
Show the test number and clear instructions giving the exact words Tim should
see and any words that must not appear. Each test can ask him to check a
couple of things, followed by a green `TEST OVER` HUD marker. Expected text
must match the library's actual output.

Provide buttons in this order: **Run**, **Pass**, **Fail**. A new test waits
until Tim has read its instructions and presses Run; Run also repeats the
current test. Pass records his observation and advances to the next test.
Fail records the result; each test specifies whether a failure advances or
ends the run. Provide an optional text box for what happened; a blank note is
allowed. At the end of a run, including an early termination, replace the
Run/Pass/Fail controls with **ReloadUI** so the result can be saved and
inspected on disk immediately after reloading. The report belongs to the
private test addon and records the overall outcome, each test's pass/fail/not
run result, and any optional failure notes. Keep only the latest run; starting
a new run replaces its prior report without changing unrelated saved data.
A summary of results is proposed.

**Status:** Implemented after independent plan review and focused re-review.
The library's isolated Lua 5.1 suite passed 25/25; the private tester suite
passed 38/38, including real-library integration under stubs. Independent
implementation review and focused re-review are complete with no significant
unresolved findings. Actual chat/HUD output and timing have not yet been
verified in game.

### W6: Addon-selection checkboxes

**Report - what it is:** Tim wants to choose which of his MAS addons and
other addons to include, without running their tests. He replaced the
per-addon setup buttons with checkboxes and requested a ReloadUI button.
Unavailable addons appear grey but their checkboxes remain toggleable. The
test addon itself is always included and needs no checkbox.

**Solution (plan):** Provide a checkbox for each other MAS addon instead of a
setup button. A single **ReloadUI** button at the bottom applies the chosen
addon selection and reloads. Preserve TimsPrivateTestSuite, Votan's Keybinder and
its dependency in the setup, include required dependencies of selected addons
and optional dependencies of selected MAS addons, and reuse the existing
selection checks and failure reporting. Include FCOItemSaver with IC as a
known optional integration even though IC does not declare it in its manifest.
This also includes the test addon's optional LibTimsUtilities dependency
while the test addon is selected.
Identify the MAS addons and their dependencies during planning; preserve
Finished behavior and do not change Addon Selector packs. Do not equate an
unpublished addon with one without a build. No other addon's tests are
launched or added in W6, though Tim may want that later.

Add another panel column of checkboxes for additional addons to include in a
setup. Tim named PerfectPixel; PersonalAssistant Banking, Junk and Worker;
LootLog; FCOChangeStuff; Dolgubon's Lazy Writ Creator; rChat; ChatLogger;
BugCatcher; Addon Selector; Inventory Insight; CraftStore; and WritWorthy.
Include the required dependencies of selected addons. Do not recursively
include optional integrations of third-party addons. Remember checkbox
selections across reloads in the test addon's saved data, validating them and
preserving unrelated data. Provide **Select none** to clear user-selected
checkboxes; the always-included addons and their dependencies remain enabled.
Before selections have been saved, all user-selectable checkboxes start off.
Show unavailable addons distinctly and ignore them when applying the
selection, while remembering their checkbox values. Report unavailable
automatically included integrations rather than silently concealing them;
do not claim a selected addon can load if a required dependency is missing.

The on-disk Writs pack contains LibChatMenuButton and LibChatMessage, but no
obvious standalone chat addon. rChat and ChatLogger are installed, though not
confirmed Writs choices. IC declares AutoCategory and TamrielTradeCentre as
optional dependencies; it detects FCOItemSaver at runtime but does not declare
it in the manifest. Tim requested including these integrations with IC. The
on-disk pack may differ from ESO's current in-memory selection.

**Status:** Implemented after independent plan review and focused re-review.
The private tester's isolated Lua 5.1 suite passed 38/38. Independent
implementation review and focused re-review are complete with no significant
unresolved findings; ESO addon-manager and UI behavior remain unverified in
game.

### W5/W6 detailed implementation plan

The private checkout owns `main.lua`, `Window.xml`, `LibraryTests.lua` and
`SetupActions.lua`; the library checkout owns `Messages.lua` and
`LibTimsUtilities_UnitTests.lua`; their offline runners and tests are in MAS.
Extend the private files and manifests, add private `SetupProfiles.lua` and
`GuidedTests.lua`, and add library-owned
`LibTimsUtilities_ObservedTests.lua`. Update both projects' existing tests and
relevant README files. This adds no art assets or other addons' tests.

**Setup and dependencies.** Author-addon choices are InventoryCompanion,
AutoNomNom, FlobotsBlameGame, LibTimsUtilities, AssistantsAndMore,
QuestingTools and TimCollectibles. The other checkbox identities are
`PerfectPixel`, `PersonalAssistantBanking`, `PersonalAssistantJunk`,
`PersonalAssistantWorker`, `LootLog`, `FCOChangeStuff`,
`DolgubonsLazyWritCreator`, `rChat`, `ChatLogger`, `BugCatcher`,
`AddonSelector`, `IIfA`, `CraftStoreFixedAndImproved` and `WritWorthy`.
PersonalAssistant's selected components are nested addons and require the
base addon.

An addon missing from ESO's addon list is unavailable. Also maintain
AssistantsAndMore and QuestingTools as unavailable until they have working
builds: the installed `live\AddOns` checkouts currently contain manifests and
identity-only scaffolds. Unpublished addons with working builds are available.
Unavailable ticks are grey, toggleable and remembered, but ignored. An
unchecked addon may still be included as a dependency; make it clear that
LibTimsUtilities is automatically included by the tester even when unticked.

ESO's `GetAddOnDependencyInfo` supplies required-dependency presence and
versions. An [ESO API investigation](https://github.com/baeghyeon-hub/eso-addon-conflict-inspector/blob/main/docs/Phase%202%20Step%203%20-%20OptionalDependsOn%20API%20Discovery.md)
reports that optional dependencies are not returned; verify this in game.
Maintain selected MAS addons' optional integrations in `SetupProfiles.lua`
and verify that list against their actual manifests in an offline check.
Current entries include tester -> LibTimsUtilities; IC -> AutoCategory,
TamrielTradeCentre and the undeclared FCOItemSaver integration; and
TimCollectibles -> VotansKeybinder. Always include VotansKeybinder and
`libAddonKeybinds>=6`, even though the latter is Votan's optional dependency.
Do not recursively include third-party optionals. Update the curated scaffold
status when a working build is added; offline checks detect manifest drift
during development, not unreviewed live changes.

Resolve transitive required dependencies using ESO's manager, including
version checks and nested identities. Match curated optional identities
against the manager's installed-addon list, not the required-dependency API.
Use `GetAddOnVersion` with the matched `libAddonKeybinds` addon index for its
minimum; if it is unavailable,
invalid or below 6, block application because this integration is mandatory.
Report an unverifiable version rather than assuming a future versioned
optional is compatible. A new preflight function checks missing, ambiguous or
incompatible required dependencies and leaves the selection untouched on
failure. Report missing, incompatible or unverifiable automatic optionals in
a cancelable dialog before applying. Apply the exact resulting setup, disabling
all other installed addons, including previously enabled scaffolds and addons
outside the checkbox lists. Reuse snapshot, bounded retries, verification and
rollback; report rollback failure explicitly. Preserve Finished's confirmed
keep-current Addon Selector reload/logout flow, and never change its packs.

**Saved data.** The private addon's raw global uses schema 1 with optional
`pendingLogout`; no ZOS constructor or character profiles are involved.
Proposed new optional fields are `setupSelections`, a map from checkbox
identity to boolean, and `guidedReport`:

```text
guidedReport = {
  state = "in-progress" | "complete",
  startedAt = <number>, libraryVersion = <string>,
  outcome = "pending" | "pass" | "fail",
  tests = { { id = <string>, status = "not-run" | "pass" | "fail",
              note = <optional string> }, ... }
}
```

Missing fields mean all ticks off and no report. Validate owned fields and
schema before use, preserve unrelated fields, and report malformed values
without silently replacing them. At the external saved-data boundary, handle
validation failure by reporting the error visibly, disabling actions that
need private saved data (including checkbox writes and report creation) and
skipping the pending-logout handoff. Do not clear or normalize malformed
values. Advise backing up and repairing the data or restoring a compatible,
verified backup while logged out. Complete window, slash-command and unaffected
library-test initialization; display the error after other initialization so
it is not overwritten. Confirm before overwriting an existing
report; create an in-progress report on start and update it after each
observation. A report loaded in progress is identified as interrupted without
silently rewriting it. ESO writes at normal reload/logout save points, so a
crash can leave an older report. The last committed tester does not construct
or modify this global; the uncommitted W1 reader only checks `pendingLogout`
and ignores extra fields. No additional schema bump is proposed for these
optional fields; verify both older-reader models with synthetic schema-1 data,
including preservation of the new fields and `pendingLogout`. Never
substitute live saved data in offline tests.

**Synthetic and visual tests.** Expand the library release suite with injected
capture clocks to verify duplicates at 499 and 500 ms across registrations;
five ordinary burst deliveries, sixth check-chat and later chat-only; reset
exactly 3000 ms after the preceding accepted message; restricted destinations
and duplicate keys. Always end capture after an error. Preserve the approved
capture semantics, including nested captures overwriting their predecessor.
Capture does not prove real chat or HUD output.

Use reusable synthetic registrations `LTU Test A` and `LTU Test B` and
test-owned debug callbacks. Each observed test supplies the precise expected
and forbidden chat/HUD words. Start limiter-dependent scenarios after at
least three seconds without test messages; space the three message-type
deliveries by at least five seconds, and wait at least five seconds after the
last expected HUD output before the marker. For back-to-back duplicate alerts,
allow at least ten seconds for both queued alerts before the next scenario or
marker. Call `LibTimsUtilities.ShowAlertSmall("|c00FF00TEST OVER|r")`
directly, independent of the limiter. Enable Pass/Fail only after this call.
Other addons can still interfere with the shared limiter, so allow a repeat.
In-game observation must confirm actual message visibility and queue timing.

1. **Message types:** From A, send `LTU NORMAL CHAT` / `LTU NORMAL HUD`,
   `LTU WARNING CHAT` / `LTU WARNING HUD`, and `LTU ERROR CHAT` /
   `LTU ERROR HUD`, in order. Expect A's chat prefix and white, yellow and red
   respectively, with no duplicate or check-chat notice. Failure ends the
   run because basic delivery is a prerequisite.
2. **Debug settings:** A debug-on sends `LTU DEBUG SHOWN CHAT` /
   `LTU DEBUG SHOWN HUD`; expect `LTU Test A (DEBUG):` and
   `(DEBUG)LTU DEBUG SHOWN HUD`. B debug-off's `LTU DEBUG HIDDEN CHAT` /
   `LTU DEBUG HIDDEN HUD`, and A's `LTU DEBUG OFF CHAT` /
   `LTU DEBUG OFF HUD` after switching its synthetic callback off, must not
   appear. Failure advances.
3. **Duplicate notices:** Send A's `LTU DUP ON CHAT` / `LTU DUP ON HUD`
   twice less than 500 ms apart with debug on; expect
   `[DUPLICATE BLOCKED] LTU DUP ON CHAT` and `[DUP] LTU DUP ON HUD`.
   After a quiet interval, send B's `LTU DUP OFF CHAT` / `LTU DUP OFF HUD`
   twice with debug off; expect the first normal chat/HUD output, then
   `[LTU Test B Dupe Suppressed]: LTU DUP OFF CHAT` in chat and no
   `[DUP] LTU DUP OFF HUD`. Failure advances.
4. **Alert sizes:** Call direct small, medium and large alerts with
   `LTU SMALL`, `LTU MEDIUM`, `LTU LARGE` respectively. Expect those words
   in order at the corresponding sizes and no unrelated test payloads.
   Failure advances.

**Wiring and verification.** `SetupProfiles.lua` supplies checkbox identities,
the curated integrations and unavailable scaffolds. `SetupActions.lua`
validates settings and replaces `ApplyLibrarySetup` with selection calculation
and preflight before reusing existing apply/rollback helpers. `Window.xml`
provides the two setup lists, Tests and Current Test areas, Select none and the
bottom setup ReloadUI; keep lists accessible without clipping.

The library's observed-test module owns definitions and start/cancel
operations; reject overlapping runs and ignore stale timer callbacks.
`GuidedTests.lua` owns report state and Run/Pass/Fail controls, enables
Pass/Fail after the marker, records optional notes and follows each test's
failure rule. On completion or early termination, show the report ReloadUI
instead of those controls. Errors are reported without claiming success.
An explicit cancellation of the library's running operation ends the report
as a failure with a `Test error: Observed test cancelled` note; an interrupted
reload instead leaves its report in progress.
Closing and reopening preserves an active session. `main.lua` initializes
validated setup data first; `LibraryTests.lua` exposes guided tests only when
the library is loaded and reports unavailable APIs without treating a missing
optional library as an error.

Offline tests must exercise selection closure, nested identities, availability,
saved-data validation, malformed `setupSelections`, `guidedReport` and
`pendingLogout` with visible errors and continued unaffected initialization,
omission dialogs, mandatory-version preflight, application and rollback
failures, Finished, capture boundaries, real library output under fake time,
marker order, confirmation, repeats, pass/fail, early termination,
interruption and older-reader compatibility. Run both Lua 5.1 suites and Python syntax
checks. Independent plan and implementation review are required; actual ESO
rendering, timing, configuration and saved-file inspection remain separate
in-game checks.

### W7: Guided-test presentation and timing

**Report - what it is:** Tim reported that Run, Pass and Fail appeared below
the panel, instructions were obscure, guided tests were too slow, and the
divider lines were still missing. Tim reported that all four guided tests
passed in game before these changes. Their display and timing changes still
need separate in-game verification.

**Solution (plan):** Declare the failure-note label before the edit box that
anchors to it. Give the dividers the existing ESO white texture. Present
the expected and forbidden output as lists. Keep the three-second initial
limiter quiet period, but reduce message and marker waits; preserve a margin
over the three-second limiter reset between ordinary messages. Tim accepted
the automated capture of the check-chat notice instead of another manual
test. The earlier W5/W6 timing values above describe the original
implementation, not the revised timings.

**Brief record of the fix:** The ordinary-message and alert-size tests now
finish after 12.4 seconds, debug after 6 seconds, and duplicate notices after
15 seconds. ESO's actual alert queue, legibility, the note box and the
divider rendering still require in-game verification. The private and
library offline suites passed 38/38 and 25/25, respectively; Python syntax and
Git whitespace checks passed. The `guided-washup-review` agent independently
reviewed the changes and found no significant defects; its review also noted
that real alert rendering and queue visibility remain unverified.

### W8: Test controls and remembered checkbox display

**Report - what it is:** Tim requested unit tests without the confirmation
or subsequent reload, completion ticks for unit and guided tests, visible
button styling, and a panel position that avoids chat. He also reported that
the LibTimsUtilities checkbox was no longer ticked after applying a setup.

**Solution (plan):** Use ESO's styled button template and a top-right
starting position, retaining the movable, screen-clamped panel. Restore
checkbox enablement using ESO's checkbox-specific helper so it preserves
checked state. A read-only check of the actual tester SavedVariables showed
LibTimsUtilities was saved as true; the visible checkbox still needs in-game
verification. The exact cause of the missing visible tick remains unconfirmed.
Tim subsequently changed the unit and guided handlers himself to start without
the previous confirmation dialogs. He requested adjacent result labels and
a manual ReloadUI instead of completion ticks or a unit-result dialog.

**Brief record of the fix:** The button template, starting position and
checkbox-specific enable helper were changed; the private offline suite
passed 39/39. The checkbox regression models enablement potentially resetting
state; it does not prove ESO's native behavior. Independent review by
`panel-washup-review` found no significant defects. Adjacent labels now show
the latest available counts, in-progress or interrupted state; the unit-result
dialog no longer reloads. A separate results ReloadUI does not apply the addon
setup; the setup action is labelled Apply & Reload. In-game verification of
these subsequent changes is pending. The private and library offline suites
passed 40/40 and 25/25, and `result-label-review` found no significant issues.
Tim subsequently requested individual unit-test results and failure details;
those are addressed in W9.

### W9: Saved unit-test details

**Report - what it is:** Tim wants individual unit-test outcomes and useful
failure details saved for inspection. The library's existing saved release
report contains only a total, and the tester's start handlers were changed
by Tim. He requested a new flow after being told that saving detailed results
requires confirmation.

**Solution (plan):** Tim chose a persistent confirmation message above the
test buttons: running either suite replaces its previous results, and clicking
the chosen test button confirms that action without a pop-up. Keep his
test-start handlers. The library's release suite stores a structured per-case
report, including failure messages and actual values where possible, in its
own diagnostics. Store it outside the flat `releaseSuite` table and retain
the existing release summary and parser contract unchanged. Existing guided
results remain in the private tester's saved variables. An interrupted or
failed unit-suite execution must not leave the old summary paired with new
incomplete details: use a shared run timestamp and restore both fields on
execution errors. Validate the new externally editable detail field on load,
report malformed data without destroying it, and replace it only when the
user starts a new run. Place the confirmation between the picker and the
run buttons, moving the buttons and manual reload down. ESO persists the
diagnostic files at normal reload/logout.

**Verification planned:** Lua 5.1 tests cover per-case passing and failure
details, error propagation, replacement, and preservation of unrelated data
and the existing release summary. Verify the release-suite reader with
synthetic diagnostics containing the separate detail table.
The private and library suites passed 40/40 and 27/27; the release-result
reader passed 13 assertions with synthetic detail tables. In-game inspection
of the layout and actual ESO-written diagnostic data remains pending.
Independent implementation review by `unit-results-code-review` found no
significant issues.

The `unit-results-plan` reviewer identified summary/detail consistency,
malformed external data, meaningful failure diagnostics, release-parser
compatibility and layout as review concerns. The plan above incorporates
those checks. Offline suites target the installed checkout via MAS profiles;
actual ESO-rendered controls and ESO-written data require in-game checks.

### W10: Reload actions and guided-test feedback

**Report - what it is:** Tim could not enter a failure note, found the
multiple reload buttons confusing, saw an old unit count after reload, and
reported that the guided run stopped after failing its first test. He wants
faster guided tests.

**Solution (plan):** Keep Select none and use one **ReloadUI** action, which
applies the selected addon setup, and **Finished**, which returns to the
configured Addon Selector logout pack by reloading and logging out. Explain
both with tooltips; remove the separate result and guided completion reload
buttons. Keep selection validation and the Finished confirmation unchanged.

Use an explicitly positioned edit box and visible backdrop for failure notes.
On reload, display **Nothing new** for completed unit and guided runs without
deleting saved reports; retain the **Interrupted** indication for an unfinished
guided run. The first library test now advances after a user-recorded failure;
the existing per-test policy still applies, and execution errors still end
the run with an error.

The library's burst limiter changes output at the sixth distinct message less
than three seconds after its predecessor; duplicate detection is separate.
Send the three message-type checks together, and group the duplicate scenarios.
At Run, calculate the remaining quiet period from the shared limiter's last
message; if three seconds have already passed, start immediately. Recheck after
waiting in case another addon sent a message in the meantime. Schedule the
marker 1.5 seconds after each group's output. Start debug and alert-size checks
immediately; stagger the three sizes so their order remains observable, with
the marker at 3.1 seconds. ESO rendering and legibility, especially rapid HUD
alerts, require in-game verification.

**Verification planned:** Exercise saved selections through the one reload
action, preserve completed and interrupted reports across simulated reload,
check failing both the first and second real library tests advances, and test
the exact outputs and timing bounds under Lua 5.1 stubs. Check the XML control
structure and tooltips, then independently review. Actual text entry, tooltips,
HUD visibility, selection application and ESO-written results remain in-game
checks.

**Evidence:** The tester suite passed 41/41 isolated Lua 5.1 checks, including
real library integration, and the library suite passed 27/27. The remaining
quiet-period tests cover a recent message, partial and elapsed waits, and
another message arriving while waiting. The first and second guided failure
paths advanced under real-library integration. Pylance reported no Python
syntax errors and Git whitespace checks passed.

The `tester-w10-review` agent identified that pressing Guided Tests between
observations replaces the unfinished report, and recommended disabling that
action until completion. The behavior is confirmed, but the existing W9
agreement says the visible replacement warning and the test button itself
constitute confirmation. Disabling the action would remove the restart path;
Tim confirmed on 2026-12-20 that starting a new run this way is fine. The
finding is accepted without changing the existing behavior. The actual reason
the old failure-note control did not work in game is not confirmed; the new
control and rapid HUD display still require in-game verification.

### W11: Colour picker cursor and guided instructions

**Report - what it is:** Tim reported that accepting a colour again returns
the game to mouse-look mode. He requested HUD and CHAT sections showing the
exact expected output, preferably in the matching colours.

**Solution (plan):** The old cursor correction was a single zero-delay
callback setting camera UI mode after the colour picker returned, not a
poller. ESO's dialog and scene-manager sources show that closing a dialog
can leave UI mode when no managed top-level window remains. Manage a
dedicated, invisible UI-mode-lock top level for the lifetime of the icon
picker, including direct hiding, cancellation, confirmation and scene-manager
closure. Retain the stale colour callback check. This removes the delayed
cursor reset rather than repeatedly forcing camera state.

Put each guided test's exact expected HUD and chat lines in separate sections,
using the same colour markup and including the green end marker. Retain the
checks for messages that must not appear and the alert sizes. The tester uses
a smaller instruction font so the longer lists fit the existing area.

**Evidence:** The library suite passed 27/27 and the tester suite passed 41/41
isolated Lua 5.1 checks. They include a scene-manager model for colour
confirmation and cancellation, late callbacks, direct hiding and lock
release, plus real-library integration under stubs. Tests also compare the
coloured instruction lines against actual messages emitted under stubs.
Independent reviewer `picker-w11-review` found that alert-size
annotations were mixed into expected output lines. The annotations were
moved into the heading, tests now require exact complete output lines, and the
library and tester suites again passed 27/27 and 41/41. Focused independent
re-review found no significant remaining issues. After being asked to reload
and test the picker, Tim reported on 2026-12-20: "it works." The results for
colour-dialog cancellation and the guided instructions were not separately
reported.

### W12: Tester-panel cursor ownership

**Report - what it is:** Tim wants cursor mode when the tester panel opens and
after selecting an icon, while the tester panel is still open. He agreed that
the calling panel, not the closed library picker, should own its cursor mode.

**Solution (plan):** Use a dedicated UI-mode-locking top level independent of
the tester window and the library picker's own lock. The checked-by-default
Keep cursor mode checkbox controls the tester's lock, so unchecking it allows
ESO to leave cursor mode without hiding the tester. Minimise switches to a
movable single-line strip showing the current test title, Expand and Close; it
does not advance the test or change the checkbox. Expand and `/tptest` restore
the full panel, and `/tptest` also makes the cursor available if needed.
Closing either view releases only the tester's lock.

**Verification planned:** Exercise startup, both views, the checkbox,
repeated `/tptest`, picker selection and cancellation, and closing the tester
while the picker remains open under Lua 5.1 stubs; independently review the
change. Actual rendering and cursor behavior in game remain pending.

**Evidence:** The tester suite passed 43/43 isolated Lua 5.1 checks, including
the real library picker under scene-manager stubs; the library suite passed
27/27. Pylance reported no Python syntax errors and Git whitespace checks
passed. Independent code reviewer `tester-cursor-review` raised a concern that
`/tptest` enters UI mode when the checkbox is off. The reviewer withdrew it
after confirming that `/tptest` intentionally restores cursor access without
reacquiring the lock, allowing the user to leave UI mode normally. No other
high-confidence findings remained. ESO client behavior has not been verified.

### W13: Compact observed tests and faster pacing

**Report - what it is:** Tim wants room for eight lines of expected results,
with Run, Pass, Fail and a reason available while the tester is minimised.
Descriptions should fit that space, tests should emit fewer messages, and the
limiter quiet-period wait should be removed so he can progress quickly. He
also discussed automatically observing chat and HUD output. W14 supersedes
the manual-content-check part of this design, not human visual checks.

**Solution (plan):** Replace W12's title strip with an 800-by-300 movable
compact view containing a 776-by-152 expectation area, the three test
buttons, a synced optional failure note, the cursor checkbox and window
controls. Full and compact views operate on the same guided session. Split
message severities, duplicate modes and alert sizes into nine focused tests.
Each test's expected-output text has at most eight explicit lines; duplicate
checks still require two sends to exercise suppression. Remove the observed
test's limiter quiet-period wait, but preserve the production shared limiter
and the 1.5-second end marker. Other addon messages can still trigger the
shared limiter. The current tests require Tim to check both chat and HUD.

**Evidence:** The tester suite passed 44/44 and the library suite 27/27 under
isolated Lua 5.1, including a complete rapid sequence with exact expected
output and a recent-message/no-wait case. Pylance reported no Python syntax
errors and Git whitespace checks passed. Offline checks bound explicit line
counts and text lengths; actual font wrapping, fit, HUD visibility and timing
remain unverified in game. Independent reviewer `tester-cursor-review` found
no high-confidence issues and independently reran both suites.

### W14: Human presentation checks and automatic content checks

**Report - what it is:** Tim wants one guided run in which he judges whether
output is visible, readable and not overlapping, while the tester checks the
emitted chat/HUD content. Run can repeat the current test; his Pass/Fail and
optional reason remain separate from the automatic result. Guided testing uses
the compact view rather than the rest of the setup UI. Cursor ownership follows
the current action: keep it for button-based observations; release it for an
instruction requiring gameplay. Include an inventory open/close self-test in
the same run to exercise the tester's action/event/cursor transitions. This is
not a test of ESO's inventory feature.

**Proposed implementation:** Add explicit expected chat and HUD messages
(including HUD category) to the library's observed-test definitions. Install
passive ESO chat-router and center-screen-announcement hooks once; collect only
test-tagged messages during the active attempt and compare exact ordered
outputs, without suppressing or replacing them. Show the automatic result and
any mismatch separately from Tim's presentation verdict. Record both; the
combined result fails if either fails. Preserve optional user-entered reasons,
allow rerunning the current test, and leave the production limiter unchanged.
Hooks observe submissions, not whether ESO rendered them or a chat tab showed
them; Tim checks the latter.

Starting a guided run switches from the full panel to the compact view;
`/tptest` reopens that view during the run, and the full panel becomes available
when the run ends. Closing the view preserves an active run. Reopening while
an action test is waiting must not reacquire its cursor lock.

For the tester-owned inventory self-test, listen for the keyboard `inventory`
scene being shown and then hidden. Release only the tester's cursor lock while
waiting, and restore it for a visible button-based view after completion.
If another UI holds a lock, report that rather than forcing it closed. Offer
Cancel during the pending action so the current test can be retried; unregister
its callback on completion, cancellation or restart. A hidden panel must never
reacquire a lock when an event arrives. Preserve the user's normal cursor
preference outside the guided run.

Observe HUD calls before `DisplayMessage` and immediately copy the text and
category because ESO can release its pooled parameters inside that call. Observe
chat through `CHAT_ROUTER:AddDebugMessage`. Both hooks are passive and scoped to
the current attempt. Each retry replaces that attempt's automatic result but
preserves the typed reason until the user edits it or advances. Keep the legacy
`status` and report `outcome` fields and values; add validated optional
automatic/human result fields. Existing reports lacking them remain valid and
older readers must preserve them.

If the library's shared limiter affects a test-owned message, show "Rate limit
hit" instead of a content verdict. The affected attempt cannot be passed; it
can be rerun or marked failed. Do not wait, reset, or bypass the limiter.
Count hits per registration so an unrelated addon's limited message is not
attributed to the test. Give each scenario its own output tag; retain the
green `TEST OVER` marker. The hooks compare submitted output and cannot prove
the identity of another caller emitting an identical tagged message or marker.

**Verification planned:** Independently review this plan before coding, then
test correct, missing, extra and incorrect chat/HUD outputs and categories;
presentation pass/fail and notes; retries and stale callbacks; inventory
shown/hidden and cancellation; cursor ownership and close/reopen; unrelated
addon messages; persisted reports and older-reader compatibility. Run both
Lua 5.1 suites and independently review implementation. ESO rendering, actual
hook interactions and inventory transitions remain in-game checks.

**Review:** Independent reviewer `tester-cursor-review` identified the need to
specify compact-view reopening, cancellation and another UI's lock, HUD
parameter lifetime, and retry/persistence behavior. The plan above records
the corresponding behavior. Focused re-review confirmed the four findings
were resolved; no concrete remaining plan gaps were found.

**Authorization:** Tim said "go for it" on 2026-12-20, subject to the
project's review gates.

**Implementation evidence:** The compact-only guided view, separate human
and automatic results, passive submission hooks, retry behavior, saved-data
validation and keyboard inventory scene self-test are implemented. The tester
suite passed 48/48 isolated Lua 5.1 checks, including rapid retries against
the real library; the library suite passed 28/28. The checker observes
submitted text and category, not actual rendering. Pylance reported no Python
syntax errors and Git whitespace checks passed. Independent implementation
review identified two issues: rapid retries can reach the real shared burst
limiter and produce a misleading content failure, and filtering all output
containing `LTU` can capture unrelated messages. The six-attempt limiter case
was reproduced against the real Lua code. The implemented corrections report
the limiter separately and use scenario-specific tags. Tests cover six and
seven rapid attempts, reset and retry, unrelated limited messages, invalid
diagnostics, saved-data preservation, and tagged output mismatches. Focused
independent re-review by `tester-cursor-review` found no significant remaining
issues and independently reran both suites.

**In-game result, 2026-12-20:** Tim reported that startup cursor mode, the
picker and cursor locking/unlocking worked well. The saved library diagnostics
show 5/5 unit tests passed; the first nine guided tests passed both the
automatic content and human presentation checks. The inventory action recorded
an automatic pass, but Tim marked it failed because it did not advance
automatically. The compact panel stayed in the middle of the view and did not
restore the full panel after the run. Tim could not trigger the rate limiter
by repeatedly pressing Run. W15 covers the requested corrections.

### W15: Guided action progression and panel placement

**Report and authorization:** On 2026-12-20 Tim requested the tester start at
the screen's top-left and stay there, advance automatically after the
inventory action, and restore the full panel when a guided run finishes. Tim
said "fix those and I'll try again." His separate suggestion to reduce and
simplify the visual checks remains under discussion, not part of this fix.

**Plan:** Anchor the full tester at the screen's top-left; retain the compact
view's anchor to it. When the keyboard inventory scene is shown then hidden,
record an automatic pass and advance without inventing a human verdict. Keep
failure and cancellation paths available if the action cannot run. On any
guided-run completion, restore the full tester only if the compact view was
visible; a closed tester must remain closed and must not acquire its cursor
lock. Preserve the user's normal cursor preference and the existing saved
report shape. Test visible and closed completion, early human failure, action
cancellation, repeated callbacks, cursor ownership, and report persistence.
Review the plan and code independently before another in-game check.

**Plan review:** `tester-cursor-review` found no significant issues, including
the automatic-only inventory result and the hidden-panel/cursor lifecycle.

**Implementation:** The full panel now starts at the top-left, and its compact
view starts at the same position. An observed inventory open/close records an
automatic-only pass and advances; completion restores the full panel only if
the compact panel was visible. The test suite covers early failure, cancellation,
stale inventory callbacks, visible and hidden completion, cursor preference,
and report compatibility. The tester suite passed 48/48 isolated Lua 5.1 tests;
the library suite passed 28/28. Pylance syntax and Git whitespace checks passed.
Independent implementation review by `tester-cursor-review` found no
significant issues and independently reran the tester suite. Repeat in-game
verification remains pending.

### W16: Numbered, self-describing observed messages

**Report and authorization:** On 2026-12-20 Tim requested fewer visual tests,
with at most five test messages plus `TEST OVER` per test. Messages should be
numbered and describe their own appearance so he can identify a visual problem.
An output that should not appear should say so; the automatic checker must also
detect unexpected test-tagged output.

**Plan:** Preserve the existing message, warning, error, debug, duplicate-on,
duplicate-off and three HUD-size checks. Combine the normal/warning cases and
the error/debug cases, leaving the differently sized HUD checks separate.
Number and describe each expected chat/HUD submission within a test, with no
more than five submissions across both channels before the marker. Give debug
messages that must remain suppressed distinct labels saying they should not
appear. Keep per-scenario watch tags, exact automatic content/category checks,
the green marker, the real limiter and its diagnostics, and the inventory
self-test. Do not add a quiet-period delay.

The duplicate limiter compares the chat text, so the two duplicate calls must
keep identical chat payloads. Use distinct test registrations with descriptive
numbered names for the duplicate chat lines and distinct HUD payloads, and
include those registrations in the existing per-attempt limiter diagnostics.
These cases still exercise the shared duplicate behavior; the existing unit
suite also covers duplicate behavior independently.

Validate the maximum and numbering against actual captured outputs, including
the unexpected suppressed-debug path, exact categories and ordering, rapid
retries, unrelated messages, cancellation and all guided cases. A grouped
normal/warning attempt sends two rate-limited messages, so rapid retries can
reach the real limiter sooner; report that normally without delaying retries.
Both grouped cases send two small HUD alerts before the existing 1.5-second
marker, as the previously accepted duplicate-on case already does. Review the
plan and implementation independently; actual presentation remains an
in-game check.

**Plan review:** `tester-cursor-review` raised a timing concern about grouping
three different HUD sizes before the marker. ESO's public implementation
confirms that these library calls use `DisplayMessage` directly rather than
the announcement queue, but their real presentation is not proven offline.
The revised plan leaves the size checks separate and groups pairs of small
alerts, matching the previously observed duplicate test. Focused re-review is
complete; `tester-cursor-review` found no significant remaining gaps.

**Implementation:** Seven visual scenarios replace nine, each submitting at
most four numbered, self-describing chat/HUD messages plus the green marker.
Suppressed messages identify themselves as `SHOULD NOT APPEAR`. The tester
continues to compare exact content and categories. The library suite passed
28/28 and the tester suite 48/48 isolated Lua 5.1 checks; Pylance syntax and
Git whitespace checks passed. Independent implementation review by
`tester-cursor-review` found no significant issues and independently reran
both suites. In-game verification is pending.

### W17: Three-line guided view and narrower main panel

**Report and authorization:** Tim approved the conversational mock-up and said
"implement that please" on 2026-12-20. The guided panel has three rows: test
title with automatic status and Max/close controls; a short instruction; and
an unlabeled feedback field plus Run/Pass/Fail. Action tests instead show only
feedback and Fail, start automatically and advance on observed success. Tim
requested a narrower main panel because it no longer needs a Current Test
column.

**Plan:** Reduce the compact view to approximately 720 by 125 pixels, preserve
its top-left positioning, and shorten current instructions to one line. Show
pending/running/pass/fail or `Rate limit hit` in the title; keep detailed
automatic failures in the saved report. Keep the existing note and observed
test retry semantics. Narrow the main panel to approximately 660 pixels while
retaining both addon-selection columns, the Tests column, setup actions and
status. Remove only the redundant full-panel Current Test controls.

Max opens the main panel without ending or restarting an active guided run;
Minimise returns to the compact view. A test callback must not unexpectedly
collapse an explicitly maximized panel. Closing either view still hides the
tester without ending the run or acquiring its cursor lock.

When an action test is reached, begin it immediately, release only the
tester's cursor lock and listen for the inventory scene. Successful completion
records an automatic-only pass and advances. Fail while the action is waiting
unregisters its callback, invalidates stale events, saves the human failure and
feedback, and advances without claiming an automatic pass. An unavailable
action shows its failure and allows Fail. If inventory is already open, tell
Tim to close it and then open and close it again; its initial close alone does
not pass the test. To enter feedback or click Fail
while in mouse-look mode, Tim can switch temporarily to cursor mode. Preserve
other UI locks, the saved report schema, hidden-panel behavior and the
normal cursor preference after completion.

Test layout dimensions and controls, one-line instructions, visual-test
Run/Pass/Fail and rerun behavior, visible automatic results and rate limits,
automatic action start/completion/failure, feedback, cancel-equivalent
cleanup, stale callbacks, maximization/minimization, cursor ownership, hidden
panel, saved reports and real-library integration. Independently review the
plan and code before in-game verification.

**Plan review:** `tester-cursor-review` identified that automatic start while
inventory is already open must not leave the user unable to pass without a
Run button. The plan now requires a fresh open/close after the initial close;
focused re-review found no significant remaining issues.

**Implementation:** The compact panel is 720 by 125 pixels with the approved
three rows; the main panel is 660 pixels wide. Max and Minimise preserve the
active run. Action tests start automatically, and their Fail button records
feedback and safely unregisters callbacks. An already-open inventory requires
a fresh open/close. The tester suite passed 50/50 and the library suite 28/28
isolated Lua 5.1 checks; Pylance syntax and Git whitespace checks passed.
Independent review found that Max exposed a Guided Tests button which could
replace an active report. The button is now disabled during an active run and
its handler rejects an attempted restart; the tester suite again passed 50/50.
Focused re-review found no significant remaining issues. Tim reported that the
guided tests ran smoothly and the new UI was about the right size; his in-game
run predated the active-report correction. He said he considers the test
project feature passed and complete; the library owns its messaging scenarios.

The library's own messaging scenarios and their paced consolidation are
tracked separately in the [library wash-up](../../../LibTimsUtilities/Current%20Plans/UtilityLibrary/003%20UtilityLibrary%20-%20Post-Implementation%20Wash-Up.md).

## Process record

- Tim identified this follow-up as wash-up on 2026-12-19.
- Tim specified the two buttons and the existing `Writs` pack on 2026-12-19.
- Tim chose a minimal library setup and a hard-coded snapshot of the `Writs`
  pack on 2026-12-19.
- Tim requested adding TimsPrivateTestSuite to the hard-coded Writs setup
  without changing the Addon Selector pack on 2026-12-19.
- Tim specified the Finished confirmation, Addon Selector setup, reload and
  logout sequence on 2026-12-19.
- P1: Tim authorized W1 implementation and subsequent testing on
  2026-12-19.
- P2: Implemented W1; the `private-suite-w1-review` code-review agent
  reviewed the implementation and then re-reviewed the final dependency
  checks and reload test. Both reviews found no significant issues. The
  final isolated Lua 5.1 suite passed 18/18 on 2026-12-19.
- Initially reviewed `SetupActions.lua` SHA-256:
  `EECAAD23FA4E56E3C36538957D854C84E7472F9713F98A1F136721AAB9A67F28`.
  Reviewed `SetupProfiles.lua` SHA-256:
  `856DE6B8C3B9EDA0EF06575F5CD7FFA10771A42210EF42786FDCAC5AE441F698`.
- Before in-game checks, byte-verified copies of the on-disk addon settings
  and Addon Selector SavedVariables were made in the session files directory.
  The on-disk addon settings may not reflect ESO's current in-memory state.
- P5: The `private-suite-w1-review` code-review agent independently reviewed
  W2 on 2026-12-19 and found no significant issues.
- Tim requested removing the Writs setup button on 2026-12-19.
- P6: The `private-suite-w1-review` code-review agent independently reviewed
  W3 and found no significant issues.
- Tim requested the W3 two-column layout shown above on 2026-12-19. P6
  reviewed the earlier Writs removal, not this new layout.
- Tim requested displaying the currently selected package on 2026-12-19.
- Tim limited W3 to the library setup and requested a Unit Tests button on
  2026-12-19; IC and AutoNomNom setups are outside this scope.
- Tim requested an in-addon result dialog followed by a UI reload on OK for
  the Unit Tests action on 2026-12-19.
- Tim authorized W3 implementation and subsequent testing on 2026-12-19.
- Independent W3 review identified a same-second repeat-run reporting error.
  It was fixed and re-reviewed without further significant findings; the
  isolated Lua 5.1 suite passed 24/24 checks before the later W3 revision.
- Tim reported the colour-picker cursor issue during interactive testing on
  2026-12-19 and later reported that cursor restoration worked.
- Tim replaced the selected-package check with loaded-addon test visibility,
  kept the dividing lines, and required silent startup without the optional
  library. Tim authorized the remaining W3 and W4 implementation on 2026-12-19.
- The `private-suite-w1-review` agent independently reviewed the final W3
  revision and W4 on 2026-12-19 and found no significant issues. The private
  and library isolated Lua 5.1 suites each passed 24/24. Before the confirmed
  release-suite test, a SHA-256-verified copy of the on-disk library
  SavedVariables was made in the session files; ESO's in-memory data may be
  newer than that copy.
- Tim reported that the Unit Tests button ran successfully. The library's
  on-disk diagnostics subsequently contained
  `1797715030 | 0.1.0 | 3/3 tests passed`. Tim later reported that cursor
  restoration worked after initially reporting that it still failed.
- Tim considered W3 and W4 done but reported that the divider lines were not
  visible, and requested W5 for observed UI tests, including the spam filter.
- Tim requested W6 setup buttons for the other addons, without their tests.
- Tim specified that each W6 setup enables Votan's Keybinder and its
  dependency plus the chosen addon and its dependencies, then reloads.
- The existing library setup applies an exact addon set, disabling other
  installed addons; the checkbox setup's draft retains this behavior.
- Tim authorized implementation of the outstanding actions on 2026-12-19.
- Tim confirmed W5/W6 remain wash-up work and do not require a separate
  feature specification or another GO. Independent plan and implementation
  reviews still apply.
- `guided-spec-review` independently reviewed the W5/W6 behavior and, after
  clarification and Q7, found no significant unresolved findings. Detailed
  implementation planning and independent plan review remain separate.
- Independent plan review found saved-data initialization and optional
  dependency preflight gaps plus several timing and test clarifications.
  The plan was revised. The suggestion to discard malformed fields was not
  adopted because it would alter externally editable data without consent;
  instead preserve it, visibly disable dependent actions and continue only
  unaffected initialization. Focused re-review of revision SHA-256
  `A1727EF6E3B2AE6ADB98D1729FAA1F97B6156467642AFE88D4E5852C0E2753AB`
  found no material remaining issues.
- W5/W6 implementation review identified missing-dependency error reporting
  and incompatible optional-integration handling. Both were fixed and
  covered by the 38/38 private offline suite. Independent review of the
  previously uninspected XML and test coverage found no significant issues.
- Further review identified incomplete unit-test report recovery and missing
  mixed restricted-destination coverage. Both were fixed; focused re-review
  found no significant unresolved defects. The reviewer's concern that
  capture retained the live limiter state before testing is not applicable:
  `BeginMessageCapture` resets the limiter before running and restores it
  afterward. The existing 100 ms performance threshold remains dependent on
  actual client load; offline stubs cannot establish its in-game result.
- Final reviewed SHA-256 values: `SetupActions.lua`
  `19C815C078B6C409155E2E0E2F98E59AD372BCACC5C377C4304111C71D2896B2`;
  `GuidedTests.lua`
  `D6F7E09C696649E488D76ABF36EEF9DE594A00D6E42370AEA935DAA969D11738`;
  `LibTimsUtilities_UnitTests.lua`
  `F8A284E81C6D1EF5B745EF4CFEE2A81B46A7860D2CD4A53997E18EC1DEF03887`;
  `LibTimsUtilities_ObservedTests.lua`
  `A78C4F500C9875DB0E4FEFD34297D993609730E72B9354E6829AD24782235330`.
- Q1: Tim initially suggested advancing after Fail and an optional note field
  for describing what happened; it may be left blank. He then decided that
  each test determines whether failure advances or ends the run.
- Q2: Tim requested recorded results for later inspection and a ReloadUI
  button at the end of the run. He had no preference between failures-only
  and all results; record all results so passed and unrun tests are distinct,
  retaining only the latest run.
- Q3: Tim requested a setup button for every addon in MAS, disabled when the
  addon does not have a build yet. He subsequently replaced those buttons with
  addon checkboxes and one ReloadUI button.
- Tim requested an additional W6 column of addon checkboxes and suggested
  optional UI, inventory, writs, chat and diagnostic addons.
- Tim added rChat and ChatLogger to the checkbox list.
- Tim added Inventory Insight, CraftStore and WritWorthy to the checkbox list
  and asked whether IC would already load FCOItemSaver, AutoCategory and TTC.
- Q4: Tim directed that optional dependencies of selected MAS addons be
  included. IC's FCOItemSaver integration is included explicitly despite not
  being declared in its manifest; third-party addons' optional integrations
  are not recursively selected.
- Tim confirmed the test addon is always included and needs no checkbox; he
  requested remembered checkbox selections and a Select none option.
- Tim accepted that the always-included tester's optional dependency also
  automatically includes LibTimsUtilities, even if its own checkbox is off.
- Q5: Tim chose all user-selectable checkboxes off on first use.
- Q6: Tim chose grey, toggleable entries for unavailable addons; their checked
  state is remembered but ignored when applying the selection. This supersedes
  the earlier disabled-checkbox interaction for addons without builds.
- Q7: Tim chose to grey and ignore the installed, functionally empty
  AssistantsAndMore and QuestingTools scaffolds until working builds exist.
- Tim specified a W5 Current Test column, exact expected and forbidden words,
  a green end marker, and Run/Pass/Fail controls on 2026-12-19.
