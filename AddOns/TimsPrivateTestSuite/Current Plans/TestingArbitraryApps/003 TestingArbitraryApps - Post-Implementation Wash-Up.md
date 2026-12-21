# Testing Arbitrary Apps: post-implementation wash-up

Status: IN PROGRESS - in-game testing underway
Spec: [feature specification](<001 TestingArbitraryApps - Specification.md>)
Plan: [implementation plan](<002 TestingArbitraryApps - Implementation Plan.md>)

## Remaining Work

1. **W3:** Make setup ticks reflect loaded addons after a reload and visibly
   mark changes pending application. Stop automatically including
   LibTimsUtilities solely because the tester is present.

## Open questions

| ID | Work | Open question |
|---|---|---|
| Q2 | W3 | How should the tester distinguish an explicitly selected addon from an automatically loaded dependency when the current setup came from outside the tester? |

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
so it is clear that the change is pending. Track automatic dependencies
separately from explicit choices so removing a parent need not accidentally
leave its dependency explicitly selected. The handling of setups created
outside the tester requires further discussion.

**Brief record of the fix:** Not implemented; planning and review are pending.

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
