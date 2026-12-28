# QuestBlocker review-testing integration: implementation plan

Status: RELEASE PREPARATION - offline verification passed; UAT pending
TODO item: [QT002](../../../../Tasks/TODO.md)
Spec: [revised specification](<001 ReviewTestingIntegration - Specification.md>)
Owner: @Tim-P
Updated: 2026-12-27

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestBlocker\QuestBlocker_UnitTests.lua` | Defines and runs standalone synthetic tests and writes their result. | Expose unit-only review provider methods, share the suite runner, and remove the synthetic timing benchmark without replacing it. | Adds provider lifecycle/outcome reporting and removes one suite entry; the expected suite total becomes three. | Yes: adds the provider role and changes the test set. |
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\QuestBlocker\main.lua` | Validates diagnostics and initializes the addon. | Initialize validated review metadata after diagnostics are ready. | Adds unit-only discovery data initialization. | Yes: adds provider initialization. |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\TimsPrivateTestSuite\SetupProfiles.lua` | Lists owned addon setup choices. | Remove QuestBlocker's unbuilt marker. | None. | No. |
| [AddOns/QuestBlocker/Tests/QuestBlockerTests.lua](<../../Tests/QuestBlockerTests.lua>) | Tests actual addon code with isolated ESO mocks. | Cover provider and Debug Key lifecycle, remove timing-output expectations, and expect three functional suite definitions without an API-status check. | None. | No. |
| [AddOns/TimsPrivateTestSuite/Tests/HarnessTests.lua](<../../../TimsPrivateTestSuite/Tests/HarnessTests.lua>) | Tests tester discovery, setup and provider interactions. | Add a focused QuestBlocker provider round trip using isolated addon state. | None. | No. |
| [AddOns/TimsPrivateTestSuite/Tests/Run-HarnessTests.py](<../../../TimsPrivateTestSuite/Tests/Run-HarnessTests.py>) | Loads actual tester and library source into isolated Lua 5.1 runtimes. | Also load QuestBlocker's real unit-test/provider source for the focused round trip. | None. | No. |
| Installed QuestBlocker `ReleaseReview.md` | Records release standards review and UAT evidence. | Record the no-benchmark decision, workload rationale and independent reviewer agreement under the performance criterion. | Adds evidence required by the testing contract. | Yes: updates review evidence. |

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
The previous test-coverage amendment changes the reviewed requirements and
shared contract. Independent review found no material blockers, and Tim
approved that revision at SHA-256
`6503D5271E68850AFD14C8192B2A9E9D4B287EBD72C73594F03FB2633037EDFE`.
Tim later directed that the protected-status test is unnecessary because the
call works and the game does not block it. The addon implementation is already
complete; this release-only test-suite update changes no quest behavior and is
assessed through the release review.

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
| D1 | Add addon-owned provider now, or wait for the separately planned shared adapter. | Add the unit-only provider locally without changing Lib. | Implemented under approved baseline. |
| D2 | Keep an artificial lookup benchmark or record that no meaningful performance test is needed. | Record an addon-specific no-benchmark decision. [Bethesda Support](https://help.bethesda.net/app/answers/detail/a_id/6194) documents the player-facing 25-quest Journal limit; scans are bounded by `MAX_JOURNAL_QUESTS`, and the performance conclusion does not depend on its exact value. Event-driven callbacks and queued work are bounded, with no per-frame or long-running process. | Tim directed omitting the performance test (2026-12-27); the independent reviewer confirmed the rationale and the ReleaseReview records it. |
| D3 | Add a protected-status test for `AbandonQuest`, or rely on observed behavior. | Do not add a protected-status test; retain existing quest calls unchanged. | Tim reports successful quest drops and no game block. This is behavioral evidence, not a private/public classification. |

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

- Baseline provider implementation: complete. Release-test amendment: remove
  the synthetic timing case, then verify the revised suite.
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
  executor. Remove `TestSyntheticLookupPerformance` from `GetReleaseTests()`
  without adding a replacement. The suite decreases from four entries to
  three: exact quest-name matching, Auto-Refuse profile selection, and saved
  quest-list validation. The standalone wrapper still writes its normal
  in-progress and legacy completion lines and returns its existing
  success/count tuple.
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
  definitions, old and new valid report lines, suite pass/failure outcomes,
  no timing-output report, named malformed-field
  diagnostics and preserved fields, legacy standalone runs, a completed
  review followed by standalone, interrupted replacement, stale review
  ID/remote, failure details, correct terminal count and preservation of
  unrelated data. No synthetic or live quest is abandoned.
- The standalone and Test Project unit suite each expose three test cases.
  Expect 3/3 when the exact-name, profile-selection and saved-list checks pass.
  The Test Project reports one completed suite entry, 1/1, when the suite
  passes.

### Task 2: Tester setup and integration

- Baseline integration: complete; revised offline verification passed; UAT remains pending.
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
  UI. Verify the provider call order through `SetRemote`, `beginReviewProgress`,
  `TriggerUnitTests` and `writeReviewProgress`. Existing QuestBlocker offline
  tests cover its real initialization and three production test definitions
  separately.

### Task 3: Record the no-benchmark decision

- Status: Complete.
- Depends on: settled D4 and independent review of the performance rationale.
- Spec coverage: D4.
- File: installed QuestBlocker `ReleaseReview.md`.
- Record the no-benchmark decision, Bethesda Support source, bounded workload
  rationale and independent reviewer agreement under the performance criterion.
- Verification: criterion result is PASS and no performance item remains in
  Pending items. This review update is complete; it does not approve the
  release or replace the other pending release evidence.

## Verification and acceptance mapping

| Criterion | Task | Required evidence | Actual result |
|---|---|---|---|
| AC1 | 1-2 | QuestBlocker Lua test plus actual-provider tester round trip; in-game selection. | Offline checks PASS; in-game UAT PENDING |
| AC2 | 1-2 | Lua pass/failure and tester round trip; in-game unit result; revised suite total is three. | QuestBlocker 37/37 and Test Project 29/29 PASS; in-game 3/3 UAT PENDING |
| AC3 | 1-2 | Lua stale ID/remote, reload and data-preservation tests; in-game reload where practical. | PENDING |
| AC4 | 1 | Lua standalone and interrupted-run tests; in-game observation. | PENDING |
| AC5 | 1 | Source review and synthetic checks; normal addon operation without tester. | PENDING |
| D4 | 3 | `ReleaseReview.md` records the decision and reviewer agreement; spec lists the bounded workload. | PASS: independently reviewed; no benchmark required. |
| D5 | — | Tim's successful-drop/no-block observation is recorded without an API-classification claim; no status test is required. | Agreed by Tim; no additional test. |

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

The previous formal plan review applied to the four-test revision that
included an API-status check. Its approval-hash and ReleaseReview-status
concerns were already addressed in the approval record and by distinguishing
the completed no-benchmark criterion from pending suite execution. The
four-test expectation is superseded here by the three-test suite. This
release-only test-suite update does not reopen the completed addon
implementation or require a new feature-plan approval gate.

The spec follow-up reviewer read plan SHA-256
`281AA28AC548591B9CB52015F5102A7FB7365124D74C2ECAC31C55E2F1C6A141` as
context, not as a formal plan review. Findings and corrections:

| Finding | Correction in this plan |
|---|---|
| B1: Amendment implementation task was missing; baseline 4/4 evidence could be misread as testing the amendment. | Task 1 explicitly removes the timing test without replacement. The revised expected total is three, and baseline commit/report evidence is labeled pre-amendment only. |
| N1: Expected suite total was unspecified. | Task 1 specifies three functional checks; the revised test run expects 3/3. |
| N2: The required ReleaseReview record was outside planned scope. | `ReleaseReview.md` is listed in scope and Task 3; D4 maps to a passing criterion and no longer appears in pending items. |
| N3: The performance rationale lacked a verifiable handler inventory. | The spec now inventories event/user triggers and bounds, citing the installed `main.lua` hash. |
| Suggestion: Ensure thrown ESO API errors are surfaced without passing. | Superseded by Tim's later direction that no API-status test is required. No API status or private/public classification is claimed. |

Formal plan review identified findings against the previous test revision;
the current plan updates the scope to three suite tests and retains the
no-benchmark decision. Current release verification is recorded below and in
`ReleaseReview.md`.

## Approvals

- Explicit spec approval: Tim, 2026-12-27; approved pre-metadata content
  SHA-256 `ECA346464D2645C17A4CF487978290EBADE3A918070444D1E18F1342BACF30A2`;
  committed approved spec and record `2874f1a`.
- Test-coverage amendment spec approval: Tim, 2026-12-27; approved content
  SHA-256 `6503D5271E68850AFD14C8192B2A9E9D4B287EBD72C73594F03FB2633037EDFE`;
  superseded by the revised direction to omit the API-status test.
- Tim previously directed "set that up" on 2026-12-27, subject to the
  independent review gates. That approval applies to the superseded spec
  revision. The QuestBlocker provider implementation is complete; release UAT
  and the single release approval remain governed by `Processes/Release.md`.

## Release-preparation boundary

The addon implementation is complete. The current change only removes an
unneeded synthetic timing case from the Release Test Suite; it does not alter
quest behavior. Continue through the ReleaseReview verification and UAT gates,
not a new feature implementation gate. The MAS checkout is already on
`feature/questing-tools`; do not switch branches without approval.

## Implementation record and acceptance

- Release-test update per Tim's direction: removed the artificial lookup
  timing test without replacement; retained existing `AbandonQuest` calls
  without adding a protected-status test; recorded no meaningful benchmark
  workload for this addon. No quest behavior changed. Offline and in-game
  verification remain pending.
- Implemented the unit-only provider, diagnostic validation and standalone
  report handling in QuestBlocker; removed the Test Project setup entry's
  unbuilt marker without reverting its existing rename.
- Baseline, pre-amendment offline Lua 5.1 checks: QuestBlocker 37/37; Test
  Project 29/29, including the original provider with isolated fixtures and
  setup dependencies. These do not validate the revised suite.
- Baseline, pre-amendment release-suite result reader checks: 21 assertions
  passed. Python editor diagnostics for the modified harness runner: no errors.
- Independent code review by `qb-integration-code-review`: no significant
  issues. QuestBlocker runtime commit `3f1a0b0`, runtime identity
  `EEA76986002866E3DBAB8A6F4D6A2897C9B89275F4D92137DA654DD6D903B94B`;
  this is the pre-amendment baseline, not evidence for the revised suite.
  Test Project setup commit `48db35f` includes the related existing rename.
- Independent release-checklist re-review by `questblocker-release-review`
  found no significant issues and passed the baseline unit-only
  testing-contract row. The reviewer independently reran the pre-amendment
  offline checks: QuestBlocker 37/37 and Test Project 29/29.
- Current release-test revision: removed the synthetic timing test without
  replacement and updated the offline expectations to three tests. The first
  QuestBlocker rerun caught one stale provider assertion expecting four tests;
  after correcting that assertion, QuestBlocker passed 37/37 and the
  Test Project harness passed 29/29. The in-game three-test result remains
  pending.
- Committed the test-only runtime update as `3a8c8b0` in the installed
  QuestBlocker checkout. `RuntimeIdentity` verified
  `BA3CDC0DACD499EE38DD76534179F4844C99EB61B98211AF4661676A808B539D`;
  this is the identity prepared for UAT, which remains pending.
- Current UAT SavedVariables backup: verified by `PackageRelease.ps1 -Action
  Backup` at `AddOns/QuestBlocker/Saved Variable
  Backups/QuestBlocker-20261228-083805391Z.lua`, SHA-256
  `D48496D26654F7C330BBC2561FE95E34FD9F28E9967F071D3457712BBD300365`.
  Tim confirmed ESO is logged out/at character select before the backup.
  No saved-variable schema change is in scope; migration UAT is not required.
- In-game Test Project run: 1/1 completed suite entry; saved QuestBlocker
  `unitSuite` result 3/3, zero failures, runtime API 101051, report line
  `1798447304 | 0.1.0 | 1/1 tests passed | COMPLETE`. The report is from
  runtime identity
  `BA3CDC0DACD499EE38DD76534179F4844C99EB61B98211AF4661676A808B539D`.
  The addon has no guided tests, so no human-observation question was asked.
  Tim reports "it is all working"; UAT is recorded as passed in
  `ReleaseReview.md`.
- Tim reported running the unit tests through the Test Project. The saved
  report at 2026-12-27 21:05:04 UTC records 1/1 completed entries, API
  101051, with the matching unit result 4/4 and zero failures. Runtime files
  were last modified before that report; this is baseline evidence for the
  four-test suite that still contained the timing benchmark, not evidence for
  the revised three-test suite. Attribution to the loaded runtime and the
  remaining release UAT report remain PENDING; Tim's successful-drop/no-block
  observation is recorded in `ReleaseReview.md` under accepted F-1.
- Verified last-on-disk SavedVariables backup:
  `QuestBlocker-20261227-210629338Z.lua`, SHA-256
  `270855091B6104778866619414440016A9E5DD5B56DC01DF91E6EE9C2E380DE0`.
  It does not include any changes ESO has not yet written.
- UAT: PASS on runtime identity
  `BA3CDC0DACD499EE38DD76534179F4844C99EB61B98211AF4661676A808B539D`.
  Tim reports "it is all working." Tim approved the exact manual 0.1.0
  package-preparation details; ESOUI upload remains Tim's manual action.
- Manual first-release package verified: `QuestBlocker-0.1.0.zip`,
  SHA-256
  `01EC43C847A16B603D2693873EE7850758F124AC6E6BDD6A2F3D1BC8FF3BD8B4`.
  It contains exactly eight expected files under one `QuestBlocker/` folder;
  all packaged bytes match the reviewed checkout. Completed review commit:
  `024d98c`. The profile has no ESOUI listing ID; no Freeze or Advance was run.
