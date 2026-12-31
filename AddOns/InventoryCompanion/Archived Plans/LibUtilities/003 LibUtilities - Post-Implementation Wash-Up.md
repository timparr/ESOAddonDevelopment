# InventoryCompanion LibTimsUtilities migration: post-implementation wash-up

Status: FINISHED. Released in InventoryCompanion 1.11.2 on 31/12/26. The list below was written before the work began; plans 002 and 004 record what was done.
Spec: [feature specification](<001 LibUtilities - Specification.md>)
Plan: [implementation plan](<002 LibUtilities - Implementation Plan.md>)
Library prerequisite: [LIB002 plan](<../../../LibTimsUtilities/Archived Plans/UtilityLibrary/002 UtilityLibrary - Implementation Plan.md>)

## Remaining Work

1. **W1:** Verify the accepted and published library version/API, then bind IC
   and remove its local utility implementation.
2. **W2:** Extend the offline runner and pass focused/full IC tests.
3. **W3:** Complete approved IC in-game acceptance and publish IC after the
   library is available at the declared minimum version.

## Process and acceptance

| ID | Pending step |
|---|---|
| P1 | Complete LIB002 and resolve the published minimum version; independently review and approve the IC specification. |
| P2 | Independently review and approve the IC plan; obtain a separate GO to code. |
| P3 | Run focused tests, independent code review, finding closure, and focused re-review. |
| P4 | Obtain approval for in-game IC checks; record Tim's actual results and accept the feature. |
| P5 | Complete the separate IC release workflow after LIB002 publication. |

### Guided in-game checks

No guided walkthrough is part of this feature. Use the existing IC release test
entry point and focused normal workflows. Do not mutate inventory or user
settings for synthetic testing.

#### Outstanding checks

| # | Check | Next action or expected result |
|---|---|---|
| 1 | Library binding and existing messages | After implementation, load IC with the published library and verify ordinary messages and debug-enabled output retain their behavior. |
| 2 | Dependency enforcement | Verify the declared minimum library is accepted and an unavailable/incompatible dependency does not fall back to a local utility copy. |
| 3 | IC release | Complete only after LIB002 is published and the separate IC release approval is granted. |

#### Completed checks

| # | Check | Result and evidence |
|---|---|---|
|  | None. |  |

## Issue List

None.

## Process record

- 2026-12-17: IC migration is a separate consumer feature that depends on the
  independently published LIB002 library. No IC runtime code, manifest, release
  identity, SavedVariables, or package has been changed.
