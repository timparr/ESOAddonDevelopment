# LibTimsUtilities shared utilities: post-implementation wash-up

Status: IMPLEMENTED - independent code review complete; in-game acceptance pending
Spec: [feature specification](<001 UtilityLibrary - Specification.md>)
Plan: [implementation plan](<002 UtilityLibrary - Implementation Plan.md>)

## Remaining Work

1. **W2:** Obtain approval for in-game checks and record actual results.
2. **W3:** Prepare and publish LibTimsUtilities after the separate release
   approval gate.

## Process and acceptance

| ID | Pending step |
|---|---|
| P4 | Obtain approval for library in-game UAT, record the actual release-suite and functionality results, and accept the feature. |
| P5 | Complete the separately approved library release and publication workflow. |

### Guided in-game checks

Use the standard Debug Key release suite and record the exact runtime identity
and result. Plan interactive picker and visible message checks before seeking
UAT approval. Do not load consumer fixtures or alter consumer settings.

#### Outstanding checks

| # | Check | Next action or expected result |
|---|---|---|
| 1 | Standalone library load | Verify the library loads without InventoryCompanion and performs no automatic work. |
| 2 | Debug Key release suite | Run only after approved UAT; verify the persisted result line after reload/logout. |
| 3 | Publication | Complete only after library package checks pass and release approval is granted. |

#### Completed checks

| # | Check | Result and evidence |
|---|---|---|
|  | None. |  |

## Issue List

None.

## Process record

- 2026-12-17: Feature split into an independently publishable library phase and
  a dependent InventoryCompanion migration phase. No runtime code, release
  profile, package, or publication has been changed.
- 2026-12-19: Spec approved and implementation authorized after independent
  plan review. Runtime, offline tests and profile added; offline Lua suite
  passed 23/23 and generator tests passed 4/4. In-game work and publication
  have not been performed.
- Independent code review and focused re-reviews completed; confirmed
  diagnostics and timing findings were fixed and regression-tested. See the
  implementation plan for source identities and evidence.
