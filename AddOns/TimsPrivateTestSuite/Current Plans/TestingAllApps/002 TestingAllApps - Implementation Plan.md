# Testing All Apps: implementation plan

Status: PROVISIONAL - discussion and review pending; coding not authorized
TODO item: [TPS002](../../../../Tasks/TODO.md)
Spec: [draft specification](<001 TestingAllApps - Specification.md>)
Spec review: PENDING
Owner: @Tim-P
Updated: 2026-12-20

## Open questions

| ID | Question | What is needed to resolve it |
|---|---|---|
| Q1 | What is the initial addon and test coverage? | **Behavior decision:** resolve the specification's open scope and InventoryCompanion scenarios with Tim. |
| Q2 | How can each selected addon's unit and guided tests be invoked and observed safely? | **Investigation:** trace current entry points, asynchronous completion, result ownership, dependencies and side effects before proposing contracts. |
| Q3 | Are new or changed persisted tester results required? | **Behavior decision and investigation:** agree the reporting workflow, then assess all saved-variable readers, migrations and downgrade safeguards. |

## Scope Creep Check

The exact file list and role changes are PENDING the specification and
integration investigation. Likely investigation targets, not approved edits:

| File | Current role | Possible affected scope |
|---|---|---|
| `TimsPrivateTestSuite\LibraryTests.lua` | Library-specific unit and picker actions. | Generalized unit-test selection and invocation. |
| `TimsPrivateTestSuite\GuidedTests.lua` | Guided-run lifecycle and library-observed integration. | Multiple-addon guided integration and result ownership. |
| `TimsPrivateTestSuite\Window.xml`, `main.lua` | Tester controls and panel lifecycle. | Addon/test selection and status presentation. |
| `InventoryCompanion\Core\Tests.lua`, `AcceptanceTests.lua`, `TTCGuidedTests.lua` | IC-owned unit, acceptance and TTC testing. | Investigate reuse and any necessary IC-owned integration or test changes. |
| `AddOns\TimsPrivateTestSuite\Tests\HarnessTests.lua`, `Run-HarnessTests.py` | Offline tester regressions and integration. | Focused multi-addon integration and safety checks. |

New source files, exact method contracts, affected callers, load ordering and
any other addon-owned files are PENDING investigation. No proposed path above
is authorization to edit runtime code.

## Current implementation and prior art

- The tester detects LibTimsUtilities and invokes its release unit suite and
  observed-test definitions. The tester handles presentation, captures expected
  outputs and records human/automatic results separately.
- InventoryCompanion's `Debug` calls `RunTests("copy autocategory")`; its
  `RunTests` initializes the addon's release-suite report. The optional
  `trackerperf` path finishes asynchronously. IC has separate feature
  acceptance and TTC guided test code. Inspect their full contracts and existing
  release behavior before proposing integration.
- The [accepted tester feature](<../../Archived Plans/LibraryTesting/003 LibraryTesting - Post-Implementation Wash-Up.md>)
  records the existing workflow and its evidence. Do not copy its results as
  fresh evidence for this feature.

## Technical options and decisions

PENDING product discussion and investigation: compare adapting current addon
entry points with a shared registration/adapter contract. Specify ownership,
availability, failure handling and asynchronous completion before selecting
an approach.

## SavedVariables and safety

PENDING: determine whether tester or addon saved-data shapes change. If they
do, document the complete shapes, every supported reader, validation,
non-destructive migration and downgrade protection before implementation.
Do not use live inventory or saved variables as synthetic fixtures. Any
explicitly agreed real-data scenario must document confirmation, backups,
cleanup and recovery.

## Implementation tasks and acceptance mapping

PENDING: after spec agreement, map every acceptance criterion to exact
files/methods, caller wiring, state ownership, failure contracts and focused
offline and approved in-game tests. Include the agreed InventoryCompanion
release-acceptance scenarios without assuming they replace release gates.

## Independent review and approvals

- Independent spec review and explicit spec approval: PENDING
- Detailed plan and independent plan review: PENDING
- Clear GO to implement: PENDING
- Independent code review and actual test evidence: PENDING
- In-game acceptance and explicit feature acceptance: PENDING
- Release: separate process and approvals; not authorized here.
