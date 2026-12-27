# QuestBlocker review-testing integration: implementation plan

Status: REVIEWED - implementation authorized
TODO item: [QT002](../../../../Tasks/TODO.md)
Spec: [approved specification](<001 ReviewTestingIntegration - Specification.md>)
Owner: @Tim-P
Updated: 2026-12-27

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestBlocker\QuestBlocker_UnitTests.lua` | Runs standalone synthetic tests and writes their result. | Expose unit-only review provider methods and share the existing suite runner. | Adds Test Project review lifecycle and outcome reporting. | Yes: adds provider role. |
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestBlocker\main.lua` | Validates diagnostics and initializes the addon. | Initialize validated review metadata after diagnostics are ready. | Adds unit-only discovery data initialization. | Yes: adds provider initialization. |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\TimsPrivateTestSuite\SetupProfiles.lua` | Lists owned addon setup choices. | Remove QuestBlocker's unbuilt marker. | None. | No. |
| [AddOns/QuestBlocker/Tests/QuestBlockerTests.lua](<../../Tests/QuestBlockerTests.lua>) | Tests actual addon code with isolated ESO mocks. | Cover provider and Debug Key lifecycle and malformed-data boundaries. | None. | No. |
| [AddOns/TimsPrivateTestSuite/Tests/HarnessTests.lua](<../../../TimsPrivateTestSuite/Tests/HarnessTests.lua>) | Tests tester discovery, setup and provider interactions. | Add a focused QuestBlocker provider round trip using isolated addon state. | None. | No. |
| [AddOns/TimsPrivateTestSuite/Tests/Run-HarnessTests.py](<../../../TimsPrivateTestSuite/Tests/Run-HarnessTests.py>) | Loads actual tester and library source into isolated Lua 5.1 runtimes. | Also load QuestBlocker's real unit-test/provider source for the focused round trip. | None. | No. |

### New source files

None planned.

### Shared-library reuse and extraction assessment

| Method/process | Existing library API or prior art | Disposition | Rationale |
|---|---|---|---|
| Review provider | LibTimsUtilities' existing provider and the shared review-testing contract | Keep QuestBlocker-owned. | A subscriber adapter is not yet available or approved; don't change the library. |
| Suite execution | QuestBlocker's existing `GetReleaseTests` and `RunReleaseTestSuite` | Reuse/extract locally. | One suite must produce consistent standalone and Test Project results. |

## Specification review boundary

Independent spec review: completed; see the spec for reviewed revisions and
findings. Tim approved the specification on 2026-12-27. The spec immediately
before its approval-status and approval-record updates had SHA-256
`ECA346464D2645C17A4CF487978290EBADE3A918070444D1E18F1342BACF30A2`.
The approved specification with those metadata updates was committed as
`2874f1a` (file SHA-256
`2AA0983F1C71017069EE2E7C4C59351AAFE0B41569CFB8DF179C373FDE369699`).

## Current implementation and prior art

QuestBlocker currently writes a legacy standalone result line and rejects
malformed reports. The Test Project's `ResolveProvider` requires the opt-in
marker, four unit-only provider methods, a `guidedTestLists` result table and
valid report/result data. LibTimsUtilities demonstrates the existing provider
contract; it is prior art, not a subscriber API.
The installed tester's `LibraryTests.lua` defines `ResolveProvider` at line 97;
the MAS profile points at that installed checkout, not an older checkout at
`C:\Git\TimsPrivateTestSuite`.

QuestBlocker's manifest loads `main.lua`, then settings, then
`QuestBlocker_UnitTests.lua`; ESO calls `OnAddonLoaded` after those files load.
`InitializeDiagnostics` runs inside that callback after settings validation.
`Debug` calls `RunReleaseTestSuite`; the existing runner catches individual
test failures and reports each in chat. The tester already supports unit-only
fake providers and real Lib provider integration in its harness.

The QuestBlocker checkout is on `main` at
`f273d6387c9aa465a008dd1b2d0eea8934a9332c`; the Test Project checkout is on
`main` at `811250a0e7582045f402a391ba380a55904fd84b`, with existing
uncommitted `SetupProfiles.lua` edits to preserve. MAS is on
`feature/questing-tools`, the current branch for this work.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Add addon-owned provider now, or wait for the separately planned shared adapter. | Add the unit-only provider locally without changing Lib. | PENDING spec and plan approval. |

## SavedVariables changes and migration

The existing unversioned `QuestBlocker_Diagnostics.releaseSuite` gains
contract-owned fields; `QuestBlocker_SavedVariables` quest settings and its
schema version are not changed. QuestBlocker has not been released under its
new identity; the previous local reader accepts legacy reports but not
`COMPLETE`, so it is not a supported downgrade target for this unreleased
integration. Preserve existing legacy reports and unrelated data; do not
reuse incompatible saved data with an older checkout.

Proposed shape; values shown are examples, not live data:

```lua
QuestBlocker_Diagnostics = {
    releaseSuite = {
        testEntries = { guidedTestLists = {}, uiTriggers = {} }, -- new
        guidedTestLists = {}, -- new, empty results container
        unitSuite = { reviewId = "example", passed = 4, total = 4, failures = {} }, -- optional
        testReports = "timestamp | version | 1/1 tests passed | COMPLETE", -- existing field
        testReportsReviewId = "example", -- optional
        testReportsApiVersion = 101051, -- optional
    },
}
```

Preserve unrelated fields and valid legacy reports. Validate external saved
data at load before reuse; surface malformed values and preserve data outside
any explicitly permitted replacement. The remote callback and test functions
remain transient, never saved.

## Data, compatibility, and failure contracts

The provider follows the existing review-testing contract for ID validation,
start/final ordering, stale callbacks, pass/fail totals and failure details.
The standalone result reader and Debug Key remain compatible. Before a
standalone run replaces an in-progress review report, explicitly report the
replacement. Before any standalone run, clear `testReportsReviewId` and
`testReportsApiVersion`, including metadata from a completed review, so old
callbacks and results cannot complete or claim the standalone run. Retain any prior `unitSuite`
record as historical data without modifying it; the tester must not attribute
it to the new standalone line. Discard a late unit result before writing
`unitSuite` or notifying a remote. An interrupted standalone `IN PROGRESS`
line without review metadata must produce an explicit incomplete or
provider-error indication, never be counted as a pass. The tester reports
that line as a provider error; a successful Debug Key rerun replaces it with
a read-only standalone result. Synthetic tests must never use or modify
normal saved settings or active quest data.

## New assets

N/A.

## Implementation tasks

### Task 1: Unit-only provider and diagnostics

- Depends on: spec approval, independent plan review and approved plan baseline.
- Spec coverage: AC1-AC5.
- Files/methods: change `IsValidTestReport` and `InitializeDiagnostics` in
  `main.lua`; change `RunReleaseTestSuite` and add a local shared test executor
  plus the four `QuestBlocker.reviewtests` methods in
  `QuestBlocker_UnitTests.lua`. Existing `Debug` remains the standalone caller.
- Initialization: the executor/provider functions are installed when the
  manifest loads the unit-test file; `OnAddonLoaded` then calls
  `InitializeDiagnostics`. Accept legacy and `COMPLETE` result formats;
  validate externally supplied result containers and metadata before use.
  Add empty `testEntries.guidedTestLists`, `testEntries.uiTriggers`, and
  `guidedTestLists` only when absent. Preserve unknown unrelated fields.
  Malformed provider-owned fields are reported and preserved instead of
  silently replacing them; a malformed existing report keeps the current
  explicit report-and-replace behavior. Diagnostics name the malformed field
  and direct the user to exit ESO, back up SavedVariables and repair the named
  field before retrying. If repair leaves report metadata unpaired, a
  standalone rerun can replace that report; any removal of retained data
  requires explicit user confirmation. Normal quest startup must continue.
- Shared executor: run `GetReleaseTests()` once, retain the existing per-test
  chat output and protected test execution, and return actual passed/total and
  one nonempty failure detail per failed test. Do not write a report from this
  executor. The standalone wrapper still writes its normal in-progress and
  legacy completion lines and returns its existing success/count tuple.
- `SetRemote(remote)`: validate the supplied external callback interface and
  replace the transient current remote; do not persist functions. A remote
  replacement invalidates pending notifications.
- `beginReviewProgress(reviewId, apiVersion)`: validate a nonempty ID and
  positive integer API version; write those metadata first, then the
  `IN PROGRESS` line. The tester chooses a fresh ID and invokes this at start.
- `TriggerUnitTests(reviewId)`: validate inputs and ignore stale IDs before
  and after executing the shared suite. Capture the current remote; after
  execution, write `{reviewId, passed, total, failures}` only if the active ID
  and remote are still current, then call
  `remote.advanceTestEntry("unitTests")` on both success and failure.
- `writeReviewProgress(reviewId, apiVersion, passed, total)`: validate
  arguments, matching active ID/API, the current in-progress line and the
  complete same-ID unit outcome; require `total == 1` and `passed == 1` only
  when the suite fully passed, otherwise `passed == 0`. Write the final entry
  count with `COMPLETE` only after the outcome exists. A replaced ID cannot
  complete a review.
- Caller order: tester `StartReviewRound` sets the remote and calls begin;
  `RunSelectedUnitTests` calls the trigger; its notification causes tester
  `AggregateProgress` to call the final writer. Reload and target switching
  bind a new remote to the existing valid in-progress ID. No UI, XML, manifest
  load order, quest events or settings are changed.
- Verification in `QuestBlockerTests.lua`: real initialization and empty
  definitions, old and new valid report lines, four-test pass and injected
  failure, named malformed-field diagnostics and preserved fields, legacy
  standalone runs, a completed review followed by standalone, interrupted
  replacement, stale review ID/remote, failure details, correct terminal count
  and preservation of unrelated data.

### Task 2: Tester setup and integration

- Depends on: Task 1.
- Spec coverage: AC1-AC4.
- Remove only QuestBlocker's unbuilt marker in `SetupProfiles.lua`. Its row is
  then selectable in setup and its mandatory manifest dependencies are
  resolved by the existing setup machinery; preserve all other dirty edits.
- In `Run-HarnessTests.py`, resolve the QuestBlocker checkout through its MAS
  profile, as for the library, and expose its real
  `QuestBlocker_UnitTests.lua` source to the isolated Lua harness. In
  `HarnessTests.lua`, install minimal synthetic QuestBlocker state and test
  executor fixtures, load that real source, select the addon, start a review,
  run Unit Tests, and assert the generic tester resolved QuestBlocker rather
  than LibTimsUtilities, the stored result, completion, and empty guided/trigger
  UI. Existing QuestBlocker offline tests cover its real initialization and
  four production test definitions separately.

## Verification and acceptance mapping

| Criterion | Task | Required evidence | Actual result |
|---|---|---|---|
| AC1 | 1-2 | QuestBlocker Lua test plus actual-provider tester round trip; in-game selection. | PENDING |
| AC2 | 1-2 | Lua pass/failure and tester round trip; in-game unit result and timing. | PENDING |
| AC3 | 1-2 | Lua stale ID/remote, reload and data-preservation tests; in-game reload where practical. | PENDING |
| AC4 | 1 | Lua standalone and interrupted-run tests; in-game observation. | PENDING |
| AC5 | 1 | Source review and synthetic checks; normal addon operation without tester. | PENDING |

Offline commands from MAS root:

```powershell
python 'AddOns\QuestBlocker\Tests\Run-QuestBlockerTests.py'
python 'AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py'
```

Use the configured Python interpreter and existing Lua 5.1 `lupa` dependency;
do not install dependencies unless a chosen command reports them missing.

Back up the complete current QuestBlocker SavedVariables before in-game UAT.
Record the reviewed committed runtime identity; offline mocks do not prove
actual ESO UI, event behavior or disk persistence.

## Independent plan review

Reviewer: `qb-spec-review`
Initial reviewed plan SHA-256:
`6CD0EB637FBA60A60D5AADEE6BCD0AA5E89D14567A61AD85BE677EFB884AAEE7`.

| Finding | Evidence and resolution |
|---|---|
| BL1: Preserve a malformed saved report instead of replacing it. | The plan retains the existing report-and-replace behavior; [AddonInterface.md](../../../../Processes/AddonInterface.md) requires reporting malformed results and replacing only that field. Reviewer confirmed resolved. |
| G1: Approval hash differs from committed spec hash. | Clarified the former identifies the pre-approval-record content, while `2874f1a` identifies the approved file including approval metadata. Reviewer confirmed resolved. |
| G2: Plan must be committed before implementation. | Agreed; this is the existing pre-implementation gate. |
| M1: Generic tester resolution not found. | Reviewer confirmed generic resolution in the profile's actual installed checkout; added a QuestBlocker-target assertion. |
| M2: Identify where standalone metadata is cleared. | The plan explicitly changes `RunReleaseTestSuite`; its existing lines 63 and 74 are the standalone writer. Clarified metadata clearing for all standalone runs. |
| NB1: Preserved malformed provider data needs a recovery path. | Require field-specific diagnostics and a backup/repair direction; test that fields are named and preserved. |

Focused re-review of plan SHA-256
`F47FA29F560C2B3E9D1607EE12868FB02A0F2EEBA8978ECD36D6FE2890A76074`:
no remaining major blockers. The subsequent change adds the reviewer's
non-blocking recovery direction and records the outcome.

## Approvals

- Explicit spec approval: Tim, 2026-12-27; approved pre-metadata content
  SHA-256 `ECA346464D2645C17A4CF487978290EBADE3A918070444D1E18F1342BACF30A2`;
  committed approved spec and record `2874f1a`.
- Tim directed "set that up" on 2026-12-27 before plan review, subject to the
  independent review gates, which are now complete.

## Pre-implementation gate

Complete independent spec and plan reviews, obtain spec approval and a clear
GO for the reviewed plan, then commit the approved documents before coding.
The MAS checkout is already on `feature/questing-tools`; do not switch branches
without approval.

## Implementation record and acceptance

- Implemented the unit-only provider, diagnostic validation and standalone
  report handling in QuestBlocker; removed the Test Project setup entry's
  unbuilt marker without reverting its existing rename.
- Offline Lua 5.1 checks: QuestBlocker 37/37; Test Project 29/29, including
  the real provider with isolated fixtures and setup dependencies.
- Release-suite result reader checks: 21 assertions passed. Python editor
  diagnostics for the modified harness runner: no errors.
- Independent code review by `qb-integration-code-review`: no significant
  issues. QuestBlocker runtime commit `3f1a0b0`, runtime identity
  `EEA76986002866E3DBAB8A6F4D6A2897C9B89275F4D92137DA654DD6D903B94B`.
  Test Project setup commit `48db35f` includes the related existing rename.
- Independent release-checklist re-review by `questblocker-release-review`
  found no significant issues and passed the unit-only testing-contract row.
  The reviewer independently reran the 37/37 and 29/29 offline checks.
- Tim reported running the unit tests through the Test Project. The saved
  report at 2026-12-27 21:05:04 UTC records 1/1 completed entries, API
  101051, with the matching unit result 4/4 and zero failures. Runtime files
  were last modified before that report; attribution to the loaded runtime
  and Tim's actual observations remain PENDING.
- Verified last-on-disk SavedVariables backup:
  `QuestBlocker-20261227-210629338Z.lua`, SHA-256
  `270855091B6104778866619414440016A9E5DD5B56DC01DF91E6EE9C2E380DE0`.
  It does not include any changes ESO has not yet written.
- Final in-game acceptance, gameplay observations and feature acceptance:
  PENDING.
