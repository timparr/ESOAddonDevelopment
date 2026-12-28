# Lib shared review-testing registration: specification

Status: DRAFT - not approved
TODO item: [FBG004](../../../../Tasks/TODO.md)
Core project: LibTimsUtilities
First test subject: Flobot's Blame Game
Existing contract: [review-testing contract](../../../../Processes/ReviewTestingContract.md) (walkthrough fit to be assessed)
Library context: [LibTimsUtilities shared utilities](<../../../LibTimsUtilities/Current Plans/SharedUtilities/001 SharedUtilities - Specification.md>)
Owner: @Tim-P
Updated: 2026-12-21
Implementation plan: [previous Flo-focused draft](<002 ReviewTestingIntegration - Implementation Plan.md>) (not aligned with this scope)

## Core aim

The primary goal is to make **addon-owned guided walkthroughs** available
through shared LibTimsUtilities support and the existing TimsPrivateTestSuite.
A walkthrough is a running test, not just a list of Pass/Fail questions. It
can automate setup and checks, request necessary human actions or observations,
continue after asynchronous work, and clean up safely.

The addon owns its test logic and any addon-specific state, actions and
recovery. Lib and the tester provide reusable integration, presentation,
controls and reporting, so each addon does not need its own tester plumbing.
The subscriber-facing interface should be small and stable; its precise
registration, dispatch and data shape remain open.

Unit suites and UI triggers are also supported, but walkthroughs drive this
feature's design. Flo is the first test subject, not the feature owner.
The existing TimsPrivateTestSuite is the reviewer-facing UI and runner; its
current contract must be assessed against the walkthrough requirements rather
than assumed sufficient. No separate shared Debug Panel is required.

## What a walkthrough must support

- Perform safely programmable setup and checks without asking the reviewer to
  repeat work the addon can do. Obtain appropriate consent before changes.
- Present specific instructions and expected outcomes when a human action or
  observation is needed. Distinguish those observations from automatic checks.
- Continue after asynchronous work or a required action; distinguish waiting
  and blocked conditions from failures and completed results. Never infer a
  pass from an unperformed or unobserved check.
- Handle cancellation, failure and completion, including addon-owned cleanup
  and recovery of temporary changes. Surface cleanup failures and preserve
  evidence instead of claiming restoration succeeded.
- Keep each addon's active run, callbacks and results isolated. Ignore stale
  completions from a previous or cancelled run.

The [IC TTC walkthrough](<../../../InventoryCompanion/Current Plans/TTCIntegration/003 TTCIntegration - Post-Implementation Wash-Up.md>)
is the concrete design example: it automates settings and checks, asks for
visual observations and a bank visit, waits for an item move, and restores
settings and items. Its known verification and instruction problems remain
unresolved; this example is not evidence that the walkthrough passed.
This feature must design for that class of walkthrough, not reduce it to
manual Pass/Fail steps. Migrating or repairing IC's walkthrough is separate.

## Proposed responsibilities

These are the ownership boundaries under discussion, not a finalized API.

| # | Responsibility | Flo provides | Lib provides | Source |
|---|---|---|---|---|
| 1 | Test definitions | Identifies its unit suite, UI actions and walkthroughs. | Makes valid registered tests discoverable to the tester. | Definition source and registration shape are open. |
| 2 | Addon-specific behavior | Owns and runs its tests, walkthrough work and any required cleanup. | Invokes addon work and receives its progress and outcomes. | Flo's Lua code; invocation interface is open. |
| 3 | Walkthrough presentation and controls | Supplies the current instructions, actual progress and outcomes. | Supports reusable tester presentation, start/continuation and cancellation. | Addon-owned walkthrough; shared Lib/tester integration. |
| 4 | Saved results | Owns its diagnostics data and preserves unrelated fields. | Supports validation and recording of review results without using Lib's SavedVariables for subscriber results. | Flo's diagnostics; exact access and write ownership are open. |
| 5 | Registration | Makes the addon and its available tests known to Lib. | Validates registration and exposes the shared integration. | Flo's initialization and Lib's registration API; exact inputs are open. |

### Methods and callbacks

These methods describe the **existing** tester-facing contract, not an agreed
walkthrough API. Decide which Lib can supply unchanged and which contract or
tester changes are required for an addon-driven walkthrough. Subscriber addons
should not have to reimplement generic tester plumbing.

| # | Method or callback | Implemented by | Responsibility |
|---|---|---|---|
| 1 | `SetRemote(remote)` | Existing provider | Receives the current review-round notification interface. |
| 2 | `beginReviewProgress(reviewId, apiVersion)` | Existing provider | Starts the report for the active review round. |
| 3 | `TriggerUI(triggerId)` | Existing provider | Invokes an addon-owned UI action by ID. |
| 4 | `TriggerUnitTests(reviewId)` | Existing provider | Runs the unit suite, stores its result and notifies the runner. |
| 5 | `TriggerTestStep(reviewId, guidedTestId)` | Existing provider | Starts or reruns a guided step and its declared trigger, if any. |
| 6 | `onPass(reviewId, guidedTestId)` / `onFail(reviewId, guidedTestId, text)` | Existing provider | Records a human outcome for the current step and advances the saved list cursor. |
| 7 | `writeReviewProgress(reviewId, apiVersion, passed, total)` | Existing provider | Writes the terminal report after every exposed test entry has an outcome. |

How addon-driven instructions, asynchronous completion, cancellation and
cleanup map to these methods remains open. A single `RunTest(id)` dispatcher
is one option, not an agreed API. SavedVariables contain data, not executable
functions.

### Existing SavedVariables contract

For `AddOnName`, the contract root is
`SVROOT = _G[AddOnName .. "_Diagnostics"]`. The addon declares
`## SavedVariables: <AddOnName>_Diagnostics`. The existing tester discovers
and reads these contract fields:

| # | Path | Purpose |
|---|---|---|
| 1 | `SVROOT.releaseSuite.testEntries.guidedTestLists` | Ordered guided-test lists and their data-only step definitions. |
| 2 | `SVROOT.releaseSuite.testEntries.uiTriggers` | Data-only declarations for addon UI triggers. |
| 3 | `SVROOT.releaseSuite.unitSuite` | Latest unit-suite result: `reviewId`, `passed`, `total`, and `failures`. |
| 4 | `SVROOT.releaseSuite.guidedTestLists[guidedTestListId]` | Latest guided-list result: `reviewId`, `passed`, `total`, `failures`, and `nextStepNumber`. |
| 5 | `SVROOT.releaseSuite.testReports` | `IN PROGRESS` or completed report line. |
| 6 | `SVROOT.releaseSuite.testReportsReviewId` | Review round associated with the report. |
| 7 | `SVROOT.releaseSuite.testReportsApiVersion` | ESO API version associated with the report. |

The addon owns this SavedVariables root. How test definitions are supplied,
how Lib obtains and validates access, and which component writes each field
remain open. The design must preserve unrelated data and avoid forcing addons
to maintain Lib's internal tester-data layout.

## Flo as the first test subject

Flo is the first real subscriber. Its existing unit suite and a local Blame
observation are candidate tests; the latter must not send social-chat
messages. The [Flo walkthrough test case](<003 How to Build a Walkthrough.md>)
exercises the harder integration requirements, not merely a simple Flo
observation.

The addon's existing direct Debug Key remains separate from the tester
integration. With Lib unavailable, the addon remains usable, but it does not
register for contract-based review testing.

## Scope and non-goals

- In scope: design and implement reusable support for addon-owned walkthroughs,
  alongside unit suites and UI triggers; use Flo as the first real consumer.
- In scope: use TimsPrivateTestSuite as the UI/runner and identify any changes
  needed to support walkthroughs. Validate reuse and isolation with another
  synthetic consumer and Flo's IC-style walkthrough test case.
- Out of scope: a Lib Debug Panel, migrating or repairing IC's walkthrough,
  Flo-specific tester plumbing, changes to Flo's joke behavior, and unrelated
  utility migration. Flo's local utility replacement is separate work.
- No publication or release is authorized by this specification.

## Options and product decisions

| # | ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|---|
| 1 | D1 | Implement tester plumbing separately in each addon, or share it through Lib. | Provide a small, stable subscriber interface and keep reusable tester integration in Lib. | Tim's direction on 2026-12-21: "an addon that registers with lib, gets testing enabled for free." Exact interface remains open. |
| 2 | D2 | Build a new Lib Debug Panel, or use the existing tester UI. | Keep TimsPrivateTestSuite as the existing test UI; no Debug Panel dependency. | Tim confirmed a Lib Debug Panel is not needed for this feature on 2026-12-21. |
| 3 | D3 | Put tests in Lib or in each subscribing addon. | Definitions and test behavior belong to the subscriber; Lib supplies the reusable contract implementation. | Tim's direction on 2026-12-21: Flo is the test subject and provides everything Lib needs. |
| 4 | D4 | Treat guided tests as static questions or support running addon-owned walkthroughs. | Design around real walkthroughs with automated work, human interaction, asynchronous progress and cleanup. | Tim: "the walkthrough tests are not [easy], but they are the whole reason this feature exits" (2026-12-21). |

## Acceptance criteria

| # | ID | Required observable result | Verification and environment |
|---|---|---|---|
| 1 | AC1 | A subscriber can run an addon-owned walkthrough through Lib and the tester without implementing generic tester plumbing; a second synthetic subscriber uses the same support without Flo-specific shared code. | Two-subscriber integration and isolation tests. |
| 2 | AC2 | Flo's walkthrough lists inventory, selects a bank item, verifies the reviewer's withdrawal, returns it for human confirmation, and rescans after the bank is reopened to reconcile quantities. It reports actual outcomes and handles asynchronous work safely. | Synthetic transfer/recovery tests and an approved in-game run with explicit confirmation. |
| 3 | AC3 | Cancellation, failure and completion invoke the addon's required cleanup; cleanup failures are reported, stale completions cannot advance another run, and unobserved checks are not reported as passed. | Lifecycle, asynchronous and failure-path tests. |
| 4 | AC4 | The tester discovers and runs Flo's registered tests through Lib without Flo-specific tester code; its local Blame check sends no social-chat message. | Integration tests and approved in-game run. |
| 5 | AC5 | Subscriber review results remain associated with the correct addon and review, preserve unrelated saved data and remain available to the release reader. | Saved-data, multi-subscriber and release-reader tests. |
| 6 | AC6 | Flo's existing direct Debug Key and normal behavior remain usable without Lib; Lib-backed review testing is unavailable when Lib is absent. | Load and regression tests with and without Lib. |
| 7 | AC7 | Subscriber unit suites and declared UI triggers can be run through the shared integration independently of walkthroughs. | Focused unit-suite and trigger tests. |

## Feasibility and open requirements

- The current tester contract defines discovery at
  `SVROOT.releaseSuite.testEntries` and runner-facing methods under
  `addon.reviewtests`.
- The installed Lib implements its own `reviewtests` provider but has no
  subscriber registration API. Its existing message `RegisterAddon` is not a
  review-test registration method.
- The current tester's step/Pass/Fail interface must be assessed for dynamic
  instructions, addon-driven progress, asynchronous work, cancellation and
  cleanup. Do not assume compatibility or require it to remain unchanged.
- Decide where definitions originate, how test behavior is invoked, how
  progress and outcomes flow, and who owns presentation and each lifecycle
  transition. Consider a stable registration interface and compatibility
  when shared implementation or saved-data structures evolve.
- The Lib SharedUtilities draft currently describes a different proposed
  instance API and treats test suites as ordinary actions. It must be aligned
  with this generic provider contract before implementation.
- No Lib Debug Panel is required. Any future panel is independent work.
- The existing Flo draft's detailed implementation plan must be reconciled
  with this Lib-owned scope before plan review.

## Independent spec review

Reviewer: PENDING
Reviewed document revision/source identity: PENDING

| # | Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|---|
| 1 | PENDING | PENDING | PENDING | PENDING |

## Approvals and acceptance

- Product discussion agreement: PENDING
- Explicit spec approval: PENDING
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding. Follow the
[feature development process](../../../../Processes/FeatureDevelopment.md).
