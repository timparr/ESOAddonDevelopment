# Testing Arbitrary Apps: post-implementation wash-up

Status: IN PROGRESS - in-game testing underway
Spec: [feature specification](<001 TestingArbitraryApps - Specification.md>)
Plan: [implementation plan](<002 TestingArbitraryApps - Implementation Plan.md>)

## Remaining Work

1. **W1:** Review Tim's observation that the test-target dropdown includes
   addons that are not his.

## Open questions

| ID | Work | Open question |
|---|---|---|
| Q1 | W1 | Does Tim want the agreed dropdown behavior changed, and if so, how should its contents be limited? |

## Process and acceptance

| ID | Pending step |
|---|---|
| P1 | Complete the in-game test round and record Tim's observations. |
| P2 | Resolve W1 and follow the applicable review gates for any agreed change. |
| P3 | Obtain feature acceptance and complete closeout. |

## Issue List

### W1: Dropdown includes other authors' addons

**Report - what it is:** During in-game testing, Tim observed that the
test-target dropdown contains addons that are not his.

**Solution (plan):** No change has been agreed. The current specification says
the dropdown lists all currently loaded addons, plus a remembered target if
unloaded. Decide whether this behavior should change before planning a fix.

**Brief record of the fix:** No fix has been made. In-game testing continues.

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

## Process record

- 2026-12-21: Tim reported the dropdown observation during in-game testing.
