# Contract for review testing

Status: AUTHORITATIVE - LibTimsUtilities integration accepted; other addon integrations pending
Feature: [Testing Arbitrary Apps specification](<../AddOns/TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/001 TestingArbitraryApps - Specification.md>)
Plan and addon inventory: [historical implementation plan](<../AddOns/TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/002 TestingArbitraryApps - Implementation Plan.md>)

## Tim's summary

This contract defines the requirements for addons that opt into testing
through TimsPrivateTestSuite. Its LibTimsUtilities integration has passed
offline and in-game acceptance. It does not apply to every addon or replace
the broader addon-review requirements. Each opted-in addon must expose its
tests, include a unit suite, and store the latest results and failure details
in its own SavedVariables. The reviewer keeps evidence in the review document.

Addons that do not opt into tester coverage are not subject to these
requirements.

Loaded-addon enumeration, selection and active-run behavior are recorded in the
[generic tester plan](<../AddOns/TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/002 TestingArbitraryApps - Implementation Plan.md>)
and its [wash-up](<../AddOns/TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/003 TestingArbitraryApps - Post-Implementation Wash-Up.md>).
Per-addon adoption is tracked separately in the IC041, NOM007 and FBG004
specifications and plans.

## Data contract

### Terminology

- `AddOnName` is the add-on's canonical ESO identifier, used as its Lua global
  table name and manifest basename; it is not the display title.
- `addon` is `_G[AddOnName]`. The add-on declares its diagnostics SavedVariables
  global as `<AddOnName>_Diagnostics`; `SVROOT` is
  `_G[AddOnName .. "_Diagnostics"]`.
- An add-on opts into review testing when
  `SVROOT.releaseSuite.testEntries` is present. If that path is absent, the
  add-on is not opted in. If the path exists but is malformed, or a required
  `addon.reviewtests` method is missing, the opted-in provider is broken and
  must fail explicitly rather than being treated as unsupported.
- A `testEntry` is the unit suite, one `guidedTestList`, or one UI trigger. (each testEntry becomes one button or entry point to a test in an arbitrary runner ui)
- A `guidedTestList` is one runnable list with one start and one `x/y`
  summary.
- A `guidedTest` is one step in that list.

### Addon and runner methods

Remove a row's ID when that row is agreed; retain the method and do not
renumber the remaining IDs.

Addon methods belong to `addon.reviewtests`. Runner methods belong to the
`remote` interface supplied by the test utility.

**Addon Defines**

| ID | Method | Responsibility |
|---|---|---|
|  | `addon.reviewtests.SetRemote(remote)` | Register the current review round's notification interface. A new review round uses a new remote object; the addon must ignore notifications through a replaced object. |
|  | `addon.reviewtests.beginReviewProgress(reviewId, apiVersion)` | Start a review report by writing the `IN PROGRESS` line and associating the review ID and runtime API version. |
|  | `addon.reviewtests.TriggerUI(triggerID)` | Invoke the addon-owned UI action identified by `triggerID`. |
|  | `addon.reviewtests.TriggerUnitTests(reviewId)` | Run the addon's unit suite for the review, store its result and notify the runner when finished. Ignore late work if `reviewId` no longer matches the current report. |
|  | `addon.reviewtests.TriggerTestStep(reviewId, guidedTestId)` | Set up and run the identified guided test for the review when it starts or is rerun; invoke its declared UI trigger, if any. Ignore late work if `reviewId` no longer matches the current report. |
|  | `addon.reviewtests.onPass(reviewId, guidedTestId)` | Reject a stale review ID or non-current step; otherwise count the identified guided test as passed and advance that list's saved `nextStepNumber`. |
|  | `addon.reviewtests.onFail(reviewId, guidedTestId, text)` | Reject a stale review ID or non-current step; otherwise count the identified guided test as failed, record `text` as its failure detail and advance that list's saved `nextStepNumber`. |
|  | `addon.reviewtests.writeReviewProgress(reviewId, apiVersion, passed, total)` | Write the supplied final count and `COMPLETE` marker. The tester calls this only after every unit/guided entry has an outcome for that ID, including failures. |

**Runner Provides**

| ID | Method | Responsibility |
|---|---|---|
|  | `remote.advanceTestEntry(stepId)` | Ignore notifications from a replaced round-bound remote. Advance the identified guided-test list only if the step ID matches its current step; when a list or unit suite reaches its final outcome, read its result for the active review ID and check report completion regardless of pass/fail. |

For a guided test, `stepId` identifies the step requesting advancement and
includes its list ID. Every addon uses the reserved ID `"unitTests"` to notify
the runner that its unit suite has finished. Guided-test list IDs must differ
from `"unitTests"`.

Guided and trigger methods are required only for entries the addon exposes.
`reviewId`, `triggerId` and guided-test step IDs
are strings; `passed` and `total` are integers; `text` is a string, empty when
the textbox is empty. The unit suite and guided-test lists have distinct,
stable IDs within the addon. A `reviewId` is a non-empty string unique among
the current report and the unit/list result IDs retained by that addon.

Each review uses a round-bound remote object. On a new review, the tester
registers a new object; the addon must not notify through a replaced object,
and the tester ignores calls from an older remote. The addon also rejects
`onPass`/`onFail` calls whose `reviewId` differs from the current
`testReportsReviewId`, so a late outcome cannot be counted in a newer report.

### Test definitions

The guided-test list and UI-trigger definitions are at
`SVROOT.releaseSuite.testEntries`. The add-on declares the diagnostics root in
its manifest as `## SavedVariables: <AddOnName>_Diagnostics`; the tester
calculates `SVROOT` from the selected add-on's canonical identifier. This is
the opt-in marker. The table contains data, not functions. The unit suite is
exposed through `addon.reviewtests.TriggerUnitTests` rather than a saved entry
definition.

The table contains `guidedTestLists` and `uiTriggers` tables. No
contract-version field is required.

For example, `AddOnName = "InventoryCompanion"` means the add-on global is
`_G["InventoryCompanion"]` and its diagnostics SavedVariables root is
`_G["InventoryCompanion_Diagnostics"]`.

Illustrative layout:

```lua
SVROOT.releaseSuite.testEntries = {
    guidedTestLists = {
        {
            id = "guide1",
            label = "Guided test list",
            guidedTests = {
                {
                    stepNumber = 1,
                    label = "Open the backpack",
                    actions = { "fail" },
                },
                {
                    stepNumber = 2,
                    label = "In the picker, select an icon and change its colour. Did both actions work as expected?",
                    actions = { "pass", "fail" },
                    triggerId = "picker",
                },
            },
        },
    },
    uiTriggers = {
        { id = "picker", label = "Open picker" },
    },
}
```

The required methods are addon-owned Lua functions and use these IDs to
identify the requested entry or guided test.

#### Guided-test list schema

| Field | Purpose |
|---|---|
| `id` | Stable guided-test list ID. |
| `label` | Name shown for the list. |
| `guidedTests` | Contiguous, ordered table of steps, supplying their instructions, expected outcomes and permitted actions. |

If no guided-test lists are needed, the addon explicitly provides
`guidedTestLists = {}`. A missing field is not a declaration.

#### Guided-test schema

Each `guidedTest` in the list has:

| Field | Purpose |
|---|---|
| `stepNumber` | Position of the test within its list. |
| `label` | Instruction shown for the test. |
| `actions` | Available user actions, selected from `run`, `pass` and `fail`. |
| `triggerId` (optional) | ID of the declared UI trigger the addon invokes when this step starts or is rerun. It must match an entry in `uiTriggers`. |

The runner constructs `guidedTestId` from the list ID and step number, joined
by a period (for example, `guide1.2`), and passes it to the addon methods. It
is unique within the addon for that run; it is not saved as a separate field.
When a step declares `triggerId`, the addon opens that UI before presenting
the step's actions; the user can then report the observation with Pass or Fail.

### UI triggers

```lua
SVROOT.releaseSuite.testEntries.uiTriggers = {
    { id = "picker", label = "Open picker" },
}
```

| Field | Purpose |
|---|---|
| `id` | Stable UI-trigger ID, passed to `TriggerUI`. |
| `label` | Name shown for the trigger. |

If there are no triggers, the addon explicitly provides `uiTriggers = {}`.

### Test summaries and failure reports

There is one summary for the whole unit suite and one for each
`guidedTestList` run, not one per `guidedTest`. UI-only triggers do not
produce test summaries. A list summary such as `2/4` means two of its four
guided tests passed.

Illustrative SavedVariables layout, where `SVROOT` is the addon's diagnostics
root:

```lua
SVROOT.releaseSuite = {
    testEntries = {
        -- Guided-test list and UI-trigger definitions.
    },
    unitSuite = {
        reviewId = "review-123",
        passed = 4,
        total = 4,
        failures = {},
    },
    guidedTestLists = {
        ["guide1"] = {
            reviewId = "review-123",
            passed = 1,
            total = 2,
            failures = { "Expected notification did not appear" },
            nextStepNumber = 2,
        },
    },
}
```

#### Suite and guided-list result schema

The unit-suite result is at `SVROOT.releaseSuite.unitSuite`. Each guided-list
result is at `SVROOT.releaseSuite.guidedTestLists[guidedTestListId]`.

| Field | Purpose |
|---|---|
| `reviewId` | Review round associated with this run. |
| `passed` | Number of checks or guided steps that passed. |
| `total` | Total number of checks or guided steps in the run. |
| `failures` | One detail line per failure; each line may be user-entered or generated by the test. |
| `nextStepNumber` | For a guided-list result, the 1-based next step to present. The value `#guidedTests + 1` means the list is complete. It is not used by the unit-suite result. |

For each guided list, persist `nextStepNumber` in the same
`SVROOT.releaseSuite.guidedTestLists[guidedTestListId]` result as its
`reviewId` and summary. Store it atomically with the result when a step is
accepted as passed or failed; merely running a step does not advance it. The
addon accepts an outcome only for the step identified by `nextStepNumber`,
rejects stale, duplicate or out-of-order outcomes, and advances the cursor
once. The tester resumes from this position only when the result's `reviewId`
matches the current `testReportsReviewId`. A missing cursor in an older in-progress result starts that list at step 1
rather than guessing from pass counts or failure details. Before restarting
such a matching-ID result, reset that list's partial summary to zero passed,
the current list length and no failures, avoiding double-counting old outcomes.
Validate the cursor as an integer from 1 through one more than the current list
length. A cursor one past the list length means that list is complete for this
report; starting a new report is required to run it again. A new review ID
starts each list at step 1; prior results with another ID are not used for
resumption.

### Review progress

At review start, the tester calls
`addon.reviewtests.beginReviewProgress(reviewId, apiVersion)`. The addon writes
the new `testReportsReviewId` and `testReportsApiVersion`, then writes the
`IN PROGRESS` line last. This makes an interrupted metadata update detectable.
The tester adopts this ID after a target change or
reload, then restores per-entry results and guided-list cursors whose IDs
match it. The guided cursor is stored with the add-on-owned guided-list result;
it is not stored in the tester's SavedVariables.

After each final entry outcome, whether passed or failed, the tester checks
whether every exposed unit suite and guided-test list has a complete result
for the review ID. Once all do, it calls
`addon.reviewtests.writeReviewProgress(reviewId, apiVersion, passed, total)`.
The addon writes the terminal line with `COMPLETE` last, after all result
records are saved. `passed` counts passing suite/list entries, while `total`
counts all exposed suite/list entries. UI triggers do not count.
Illustrative layouts:

```lua
-- At review start.
SVROOT.releaseSuite.testReports = "1735689600 | 1.2.3 | IN PROGRESS"
SVROOT.releaseSuite.testReportsReviewId = "review-123"
SVROOT.releaseSuite.testReportsApiVersion = 101051

-- Once all exposed test entries have results for this review.
SVROOT.releaseSuite.testReports = "1735689700 | 1.2.3 | 1/2 tests passed | COMPLETE"
SVROOT.releaseSuite.testReportsReviewId = "review-123"
SVROOT.releaseSuite.testReportsApiVersion = 101051
```

| Field | Purpose |
|---|---|
| `testReports` | `timestamp \| version \| IN PROGRESS` while running, then `timestamp \| version \| x/y tests passed \| COMPLETE` when all entries have outcomes. |
| `testReportsReviewId` | Non-empty, unique review round ID associated with the current line; written at start and retained at completion. |
| `testReportsApiVersion` | Positive integer ESO runtime API version captured by the runner for that review round; written at start and retained at completion. |

The release-result reader exposes `testReportsApiVersion` as runtime API
metadata. Its absence remains valid for addons and saved results that predate
this opt-in contract; a present malformed value is invalid. The API version
must not be added to or otherwise change the progress-line format. Legacy
completed lines without the `COMPLETE` suffix remain readable. A release
reader must reject `IN PROGRESS` and must still require every test to pass for
release acceptance; `COMPLETE` means all entries finished, not that they all
passed.

In the progress line, `x` is the number of passed unit suites and guided-test
lists; `y` is the number exposed. Neither counts individual guided tests or
UI-only triggers.

## Review checklist

1. [ ] Does the manifest declare `## SavedVariables: <AddOnName>_Diagnostics`,
      with `releaseSuite.testEntries` at the defined opt-in path?
2. [ ] Are the required addon methods exposed under `addon.reviewtests` with
      the specified arguments, and are guided-test and UI-trigger methods
      present when their entries are exposed?
3. [ ] Does the suite cover important behavior and risks, including at least
      one functional test, and either a performance test with a defined workload
      and limit when meaningful performance-sensitive or long-running work
      exists, or an addon-specific decision recorded in its approved
      specification or review explaining why a performance test is not needed?
4. [ ] Does the suite report actual outcomes and counts, without treating
      skipped, incomplete, failed or missing tests as passes?
5. [ ] When the suite finishes, does it store its result and call
      `remote.advanceTestEntry("unitTests")`, whether it passed or failed?
6. [ ] Does `TriggerUI` invoke the identified action? Is the trigger excluded
      from review-test totals without requiring it to produce a test result?
7. [ ] Does the remote call `TriggerTestStep` when each step starts and again
      on Run, invoke any declared UI trigger, offer the declared actions, and
      pass textbox text to `onFail`?
8. [ ] Do the addon methods run, pass or fail the identified step and record
      the failure detail where applicable, without inferring human answers or
      observations from automated results?
9. [ ] Does each suite or guided-list run replace its previous summary with
      the supplied review ID, counts and one detail line per failure? Are
      results retained across addon loads? For guided lists, is the next-step
      cursor updated with each accepted outcome and ignored when its review ID
      differs? An addon may keep separate history.
10. [ ] Does the addon write `IN PROGRESS` with the supplied review ID and
      runtime API version at round start? Does the tester wait until every
      unit/guided entry has an outcome, including failures, before calling the
      final writer, which writes the `COMPLETE` line after all result records?
      Does the release reader reject in-progress reports and failed completed
      reports?
