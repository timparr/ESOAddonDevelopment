# Testing Arbitrary Apps: post-implementation wash-up

Status: IN PROGRESS - in-game testing underway
Spec: [feature specification](<001 TestingArbitraryApps - Specification.md>)
Plan: [implementation plan](<002 TestingArbitraryApps - Implementation Plan.md>)

## Remaining Work

1. **W3:** Make setup ticks reflect loaded addons after a reload and visibly
   mark changes pending application. Tick dependencies as addons are selected,
   add LibTimsUtilities as Flo's optional dependency, and stop automatically
   including Lib solely because the tester is present.
2. **W4:** Make clicking a setup addon's label toggle its checkbox.

## Process and acceptance

| ID | Pending step |
|---|---|
| P1 | Complete the in-game test round and record Tim's observations. |
| P3 | Obtain feature acceptance and complete closeout. |
| P4 | Plan, review and implement W3, then verify it in game. |

## Issue List

### W1: Dropdown includes other authors' addons

**Report - what it is:** During in-game testing, Tim observed that the
test-target dropdown contains addons that are not his.

**Solution (plan):** Use the same `SetupProfiles.own` list that populates the
My addons column to identify Tim's addons. Exclude other authors' addons from
the dropdown. Group opted-in addons first and addons that have not opted in
second, separated by a divider. Keep the existing loaded/remembered-target
behavior for eligible addons.

**Q1 resolved:** Tim chose the same ownership classification used by the
existing two setup columns. `SetupProfiles.own` supplies the My addons column.

**Implementation and verification plan:**
- `SetupActions.lua` `GetTestTargets` filters loaded targets through
  `SetupProfiles.own`, retaining an eligible remembered target when unloaded.
  Leave setup choices and stored selections unchanged.
- `LibraryTests.lua` `RefreshTargetDropdown` groups entries by the contract's
  opt-in marker, sorts names within each group, and uses an unselectable
  divider only when both groups have entries. Disable the ESO combo box's own
  automatic sort so it cannot intermix groups. Provider validation remains
  authoritative when a target is selected.
- If an older saved selection is no longer eligible, preserve it until the
  user selects an eligible target. After rebuilding the eligible dropdown,
  handle the missing selected item before provider resolution: clear the
  displayed selection and stale results, hide test actions, and display a
  clear selection prompt. Do not assert or silently rewrite saved data.
- Update the tester README and harness. Verify filtering, both groups and the
  disabled divider, a single nonempty group, eligible unloaded selections,
  ineligible saved selections and existing target-switch/resume behavior.
- Independent plan review: `test-suite-review` identified the missing explicit
  pre-resolution branch for an older ineligible selection. The plan above
  specifies that branch; focused re-review confirmed the finding resolved.

**Brief record of the fix:** Implemented the owned-addon filter, grouping and
non-selectable divider, including preservation of an older ineligible saved
selection until the user chooses an eligible target. The source harness passed
22/22 tests. Independent reviewer `test-suite-review` found no significant
issues. The updated runtime has been installed, verified against the source,
and passed 22/22 harness checks from the installed checkout. Tim reported
that the dropdown works fine in game.

The W1 tester runtime's ordered file-hash-list SHA-256 identity is
`F03BE53107CBC388E87DA609CF6380B648C80DC1DAF624EAB67548E00BC2A0D2`;
the LibTimsUtilities identity remains
`719BC0751029F07BE6D04B14025F66922AC392E3CF7BF65AD159615603230E97`.
Both SavedVariables files were backed up and hash-verified before installation.

### W2: Dropdown startup error

**Report - what it is:** The first in-game attempt failed during tester
initialization at `LibraryTests.lua:535`: the dropdown container has no
`SetEnabled` method.

**Solution (plan):** Enable or disable the combo-box object rather than its
container, and make the offline harness model the actual control API.

**Brief record of the fix:** All three calls now use
`ZO_ComboBox_ObjectFromContainer(...):SetEnabled(...)`. The corrected harness
reproduced the error before the fix and passed 20/20 tests afterward, including
invalid-settings coverage. Independent reviewer `test-suite-review` found no
significant issues. The fix was installed and the manifest/runtime files were
verified against the reviewed source; in-game testing continues.

The corrected runtime's ordered file-hash-list SHA-256 identities are
`F2159B5691118B16E252049AB03A9F87CCC05EC46F613B80B676A057FE95D846` for
TimsPrivateTestSuite and
`719BC0751029F07BE6D04B14025F66922AC392E3CF7BF65AD159615603230E97` for
LibTimsUtilities.

### W3: Setup ticks do not reflect loaded addons

**Report - what it is:** LibTimsUtilities remained loaded with its setup box
unchecked. The tester automatically adds it as an optional integration, and the
checkboxes currently represent saved setup selections rather than what loaded.

**Solution (plan):** Do not automatically add LibTimsUtilities just because
the tester is present. On reload, tick the listed addons that are loaded.
Visually distinguish a line whose checkbox has changed from its loaded state,
so it is clear that the change is pending. When an addon is selected, also
tick its dependencies immediately and mark newly changed lines as pending.
When an addon is unticked, leave its dependencies ticked; the user can untick
them separately. If a dependency is unticked while a selected addon requires
it, untick that dependent addon too, including transitive dependents. Optional
dependents stay ticked and can run without the unticked optional addon.

**Q2 resolved:** After a reload, the loaded addons are the starting point,
regardless of why they loaded. There is no need to track whether a tick was
chosen explicitly or added for a dependency.

Add `LibTimsUtilities` as an optional dependency in Flo's manifest and the
tester's corresponding setup profile, so selecting Flo also selects Lib.
This declares the dependency and setup behaviour only; it does not implement
Flo's separate review-testing integration or change its runtime logic.

**Implementation and verification plan:**
- In `SetupActions.lua`, capture the listed addons' startup loaded state at the
  first player activation, after addon loading, and use that immutable snapshot
  as the pending-change baseline. Use ESO's `GetAddOnInfo` load state equal
  to `ADDON_STATE_ENABLED` at that point, not the live value after subsequent
  checkbox changes. Capture it only once. This is ESO's startup-enabled state,
  not proof that addon code ran successfully. Do not assume every third-party
  addon exports a same-named global. Treat other known load states as not
  startup-enabled, and invalid state values as errors. Dependency-disabled,
  out-of-date and other exceptional startup cases require in-game verification.
- `main.lua` calls the snapshot operation only after successful setup
  initialization, before `ShowWindow`. The operation seeds the listed
  `setupSelections` from the snapshot and calls `RefreshChoices`; it retains
  unrelated saved fields and unlisted selection keys. Listed unavailable or
  disabled choices no longer retain old ticks across reloads: the new agreed
  startup baseline replaces those ticks. If snapshot capture fails, report the
  error and disable applying the setup rather than using an absent baseline.
- Reuse the existing required-dependency and configured-optional-integration
  resolution for both setup application and immediate checkbox propagation.
  Selecting an available addon resolves its dependency closure and checks
  listed dependencies; unchecking it leaves its own dependencies alone. When a
  dependency is unchecked, also uncheck listed addons which require it,
  transitively; do not uncheck optional dependents. If a mandatory addon
  requires it, retain the tick and report why. Listed optional integrations
  which the user explicitly unticks are not silently re-added on apply;
  unlisted integrations retain their existing automatic behavior. When a newly
  ticked addon's required dependency is missing or invalid, retain the tick
  and display the reason; applying that setup still fails safely. Unavailable
  optional integrations remain explicitly reported. Select none clears the
  listed ticks. Mandatory addons remain included at apply time.
- Refresh row colors after each change: distinguish pending checked and
  unchecked states against the startup baseline; preserve the distinction for
  unavailable rows. Replace the obsolete auto-included-Lib label with a
  pending-change legend. Do not mutate ESO's addon selection until ReloadUI.
- Remove the tester-to-Lib auto-inclusion from `SetupProfiles.lua` but retain
  the tester manifest's optional dependency for load order. Add Flo-to-Lib to
  that profile and the installed Flo checkout's `FlobotsBlameGame.txt`. The
  test runner explicitly exempts the tester's load-order-only declaration from
  automatic integrations and checks Flo's declaration against its profile.
- Update both tester READMEs and focused Lua 5.1 harness checks for startup
  baseline, changed and reverted ticks, enabled versus exceptional states,
  immutable startup snapshot, dependency
  propagation including nested and shared dependencies, unchecked parents,
  unavailable dependencies, select none, preserved saved fields and applying
  without Lib. Run the existing real-library integration checks as well.
- Preserve the existing apply behavior: setup reload disables addons outside
  the computed selection even when no listed row has a pending marker. Explain
  this and the new startup baseline in both tester READMEs. The independent
  test-target dropdown remains separate from the setup checkboxes.
- Independently review the plan before coding and the implementation after
  focused tests. Prepare the reviewed single installed checkout and verified
  SavedVariables backups for Tim's in-game checks. The actual ESO startup
  load-state semantics and visible pending styling require in-game evidence.

Tim authorized W3 implementation on 2026-12-21. Independent reviewer
`w3-plan-review` identified the startup-loaded predicate and other concrete
plan gaps; the latter are addressed in this plan. In game, Tim observed Lib
loaded with `enabled=true`, `state=2`, and `ADDON_STATE_ENABLED=2`. Unticking
Lib in ESO's Add-Ons list without reloading changed the output to
`enabled=false`, `state=1`, while Lib remained loaded. This confirms that the
live state is not a loaded-state history and must be captured at startup.
Focused re-review accepted the startup snapshot with the limitation above;
exceptional-state in-game acceptance remains pending.

**Q3 resolved:** The existing setup builder would otherwise silently re-add an
unticked Lib. Tim chose to allow Flo to stay ticked without its optional Lib;
if Lib is required, untick the dependent addon instead.

Tim requested testing with Flo optionally depending on Lib and IC requiring
Lib. Flo's Lib declaration is included; the isolated harness models IC's
required Lib dependency. Tim will make the temporary IC manifest change
himself for in-game testing and remove it afterward.

**Brief record of the fix:** Implemented in the separate checkout. The focused
Lua 5.1 harness passed 27/27, including the synthetic required-dependency
case and real-library integration. Independent review corrections were made.
Independent reviewer `w3-plan-review` accepted the corrections, with one
remaining ESO API assumption: optional dependencies must not appear in
`GetAddOnDependencyInfo`. An archived external investigation observed that
missing optional dependencies were not returned; it did not independently
demonstrate the installed-optional case. The first in-game check must select
Flo and IC, then untick Lib: Flo stays selected, IC is unticked, and applying
the setup leaves Flo enabled and Lib disabled. The reviewed runtime is now
installed and its harness passed 27/27; in-game verification remains pending.

Installed runtime identities from `Get-RuntimeIdentity`:
- TimsPrivateTestSuite: `49B56EC42FFAAD7260833FC1F2880414051253A12F3DDCE91B04D82FFBBC9104`
- LibTimsUtilities: `CCEF5B7B0FEC95B4CC2A51EFE3D62BB7960FAB9D21E96799676719E2DFA04041`
- FlobotsBlameGame: `2D393BAA2AB83BD1C37A8E9658FFE6FAC30F8C3CB3022DF26E5CF2AA2DA58C31`
- InventoryCompanion: `56F0DE90C07FBFFCBDE4CC81BE33049CA72C7B7044C7C5165115CE41A099D9D0`

Tester and library SavedVariables were backed up and hash-verified; the
library backup contains Tim's intentional fake-failure record. IC's temporary
required Lib declaration remains Tim's change and must be removed after the
in-game checks.

### W4: Setup labels do not toggle checkboxes

**Report - what it is:** Clicking an addon's label does not toggle its setup
checkbox.

**Solution (plan):** Make a label click behave like a click on its checkbox.
Use ESO's normal checkbox click handler, including its enabled-state behavior
and click sound. Cover inside and outside clicks and disabled checkboxes.

**Brief record of the fix:** Implemented in the checkbox row template. The
focused harness passed 27/27, including inside/outside clicks and disabled
checkboxes. Independent reviewer `w3-plan-review` found no blocking issue.
The reviewed runtime is installed; in-game verification remains pending.

## Process record

- 2026-12-21: Tim reported the dropdown observation and directed a change
  during in-game testing.
- 2026-12-21: Tim reported that an interrupted test resumed after ReloadUI and
  selecting the target again, and that the Start/Restart controls were clear.
  He also recorded an intentional fake Lib test failure; it is not an
  unexpected test failure.
- 2026-12-21: **P2 complete:** Tim reported that the W1 dropdown works fine.
  He also observed that LibTimsUtilities remained loaded after its setup box
  was unchecked and the UI reloaded.
