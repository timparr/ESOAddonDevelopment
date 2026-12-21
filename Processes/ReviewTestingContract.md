# Contract for review testing

Status: AUTHORITATIVE - applies to addons opting into TimsPrivateTestSuite; implementation pending
Feature: [Testing All Apps specification](<../AddOns/TimsPrivateTestSuite/Current Plans/TestingAllApps/001 TestingAllApps - Specification.md>)
Plan and current addon inventory: [implementation plan](<../AddOns/TimsPrivateTestSuite/Current Plans/TestingAllApps/002 TestingAllApps - Implementation Plan.md>)

## Tim's summary

This contract defines the requirements for addons that opt into testing
through TimsPrivateTestSuite. It does not apply to every addon or replace the
broader addon-review requirements. An opted-in addon must expose its tests,
include a unit suite, and store the latest results and failure details in its
own SavedVariables. The reviewer keeps evidence in the review document, and
the tester must implement this contract for participating addons.

Addons that do not opt into tester coverage are not subject to these
requirements.

Implementation investigations, including SavedVariables root mapping, legacy
reports, review evidence, late callbacks and the review-guidance audit, are
tracked in the [plan](<../AddOns/TimsPrivateTestSuite/Current Plans/TestingAllApps/002 TestingAllApps - Implementation Plan.md>).

## Data contract

### Terminology

- A `testEntry` is the unit suite, one `guidedTestList`, or one UI trigger. (each testEntry becomes one button or entry point to a test in an arbitrary runner ui)
- A `guidedTestList` is one runnable list with one start and one `x/y`
  summary.
- A `guidedTest` is one step in that list.

### Addon and runner methods

Remove a row's ID when that row is agreed; retain the method and do not
renumber the remaining IDs.

Addon methods belong to `addon.reviewtests`, where `addon` is the selected
addon's Lua table. Runner methods belong to the `remote` interface supplied
by the test utility.

**Addon Defines**

| ID | Method | Responsibility |
|---|---|---|
|  | `addon.reviewtests.SetRemote(remote)` | Register the test utility's interface for addon notifications. |
|  | `addon.reviewtests.TriggerUI(triggerID)` | Invoke the addon-owned UI action identified by `triggerID`. |
|  | `addon.reviewtests.TriggerUnitTests(reviewId)` | Run the addon's unit suite for the review, store its result and notify the runner when finished. |
|  | `addon.reviewtests.TriggerTestStep(reviewId, guidedTestId)` | Set up and run the identified guided test for the review when it starts or is rerun; invoke its declared UI trigger, if any. |
|  | `addon.reviewtests.onPass(reviewId, guidedTestId)` | Count the identified guided test as passed in its list's review result. |
|  | `addon.reviewtests.onFail(reviewId, guidedTestId, text)` | Count the identified guided test as failed in its list's review result and record `text` as its failure detail. |
|  | `addon.reviewtests.writeReviewProgress(reviewId, apiVersion, passed, total)` | Update the release-reader line with the supplied counts, addon version and generated timestamp; store the runner-observed ESO API version alongside it and associate both with the review ID. |

**Runner Provides**

| ID | Method | Responsibility |
|---|---|---|
|  | `remote.advanceTestEntry(stepId)` | Advance the identified guided-test list only if the step ID matches its current step; if the list has ended or the notification is for the unit suite, read its completed result from addon SavedVariables in memory and update review progress if it passed. |

For a guided test, `stepId` identifies the step requesting advancement and
includes its list ID. Every addon uses the reserved ID `"unitTests"` to notify
the runner that its unit suite has finished. Guided-test list IDs must differ
from `"unitTests"`.

Guided and trigger methods are required only for entries the addon exposes.
`reviewId`, `triggerId` and guided-test step IDs
are strings; `passed` and `total` are integers; `text` is a string, empty when
the textbox is empty. The unit suite and guided-test lists have distinct,
stable IDs within the addon.

### Test definitions

The guided-test list and UI-trigger definitions are at
`SVROOT.releaseSuite.testEntries`, where `SVROOT` is its diagnostics
SavedVariables root. The root is addon-specific; its mapping is tracked in the
implementation plan.

The table contains `guidedTestLists` and `uiTriggers` tables. It contains data,
not functions. The unit suite is exposed through
`addon.reviewtests.TriggerUnitTests` rather than a saved entry definition. No
contract-version field is required.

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

### Review progress

The remote requests progress updates through
`addon.reviewtests.writeReviewProgress`. The addon writes the line in its own
SavedVariables. Illustrative layout:

```lua
SVROOT.releaseSuite.testReports = "1735689600 | 1.2.3 | 1/2 tests passed"
SVROOT.releaseSuite.testReportsReviewId = "review-123"
SVROOT.releaseSuite.testReportsApiVersion = 101051
```

| Field | Purpose |
|---|---|
| `testReports` | Text line in the existing `timestamp \| version \| x/y tests passed` format. |
| `testReportsReviewId` | Review round associated with the progress line. |
| `testReportsApiVersion` | Positive integer ESO runtime API version captured by the runner for the same review round. |

The release-result reader exposes `testReportsApiVersion` as runtime API
metadata. Its absence remains valid for addons and saved results that predate
this opt-in contract; a present malformed value is invalid. The API version
must not be added to or otherwise change the progress-line format.

In the progress line, `x` is the number of passed unit suites and guided-test
lists; `y` is the number exposed. Neither counts individual guided tests or
UI-only triggers.

## Review checklist

1. [ ] Are the data structures set up correctly as above?
2. [ ] Are the required addon methods exposed under `addon.reviewtests` with
      the specified arguments, and are guided-test and UI-trigger methods
      present when their entries are exposed?
3. [ ] Does the suite cover important behavior and risks, including at least
      one functional test and one performance test with a defined limit?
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
      results retained across addon loads? An addon may keep separate history.
10. [ ] Does the addon write the requested progress line with the supplied
      review ID, running version and `GetTimeStamp()` timestamp, and store the
      runner-observed runtime API version with that same review result? Does
      the remote update progress only for passing entries, excluding UI
      triggers?
