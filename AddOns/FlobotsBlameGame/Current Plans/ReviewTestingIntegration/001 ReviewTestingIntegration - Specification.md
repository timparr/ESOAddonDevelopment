# Flobot's Blame Game review-testing integration: feature specification

Status: DRAFT - not approved
TODO item: [FBG004](../../../../Tasks/TODO.md)
Parent feature: [Testing Arbitrary Apps](<../../../TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/001 TestingArbitraryApps - Specification.md>)
Contract: [authoritative review-testing contract](../../../../Processes/ReviewTestingContract.md)
Owner: @Tim-P
Updated: 2026-12-21
Implementation plan: [provisional plan](<002 ReviewTestingIntegration - Implementation Plan.md>)

## Overview / proposed changelog text

Draft, not implemented:

- **Run Flobot's Blame Game checks in TimsPrivateTestSuite.** Select the addon
  to run its release unit suite and a one-step guided check of its local Blame
  output; no social-chat message is sent.

## Scope and non-goals

- In scope: make Flobot's Blame Game the lightweight second enabled app for
  validating tester selection alongside the existing LibTimsUtilities
  provider; expose its existing release suite and one safe guided observation.
- Preserve the existing joke action and outputs. The guided check asks the
  reviewer to confirm local chat and center-screen output.
- Out of scope: broad addon cleanup, changing the joke behavior, publishing
  to ESOUI, changing the generic tester, or sending messages to group,
  guild, zone or other social chat channels. Broader cleanup can be specified
  separately after this minimal integration.

## User experience and behavior

When the loaded addon is selected, the tester offers the unit suite and one
guided list. Starting the guided step invokes the addon's local Blame action,
then asks the reviewer whether both the local chat line and center-screen
announcement appeared as expected. The reviewer may Pass or Fail and supply a
failure detail. The action must not broadcast to any social chat channel.

The unit suite is the addon's existing six-case release suite: five functional
checks and a 1,000-iteration performance check with a 100 ms limit. The addon
stores its latest unit/list results in its own diagnostics. The tester stores
no results.

## Preservation and compatibility

- Preserve existing release suite behavior and direct Debug Key invocation.
- Keep provider data and review results under
  `FlobotsBlameGame_Diagnostics.releaseSuite`; preserve unrelated fields.
- The addon remains usable with TimsPrivateTestSuite absent.
- No saved-variable schema bump is assumed; the plan verifies prior readers and
  downgrade behavior before implementation.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | Flobot's Blame Game exposes the review-testing provider and six-case unit suite. | Contract-shape test and approved in-game discovery. |
| AC2 | The suite reports five functional cases and a 1,000-iteration performance case, passing performance only at or below 100 ms. | Focused Lua 5.1 harness and approved in-game run. |
| AC3 | The provider exposes one guided list and a Blame UI trigger; the step's actions are Pass and Fail and its trigger invokes the addon-owned local action. | Definition/trigger tests and approved in-game observation. |
| AC4 | The guided step asks the reviewer to confirm both local chat and center-screen output; no social-chat channel receives a message. | Source review and approved in-game observation. |
| AC5 | Unit and guided results contain the active review ID, counts and failure details under addon-owned diagnostics. | Contract and release-reader tests. |
| AC6 | The direct Debug Key path and operation without the tester remain intact. | Focused regression and load test without tester. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Use Flo as the selector's second provider or test only the existing library. | Add the minimal Flo provider and guided check to validate that selection is not library-hardcoded. | Tim chose Flo as the additional enabled app on 2026-12-21. |
| D2 | Make the guided check purely automatic or require human confirmation of visible output. | Use an explicit human Pass/Fail observation because local chat/HUD visibility is not proven by a function return. | Proposed from the existing action behavior; review pending. |
| D3 | Broadcast the joke to a social channel or keep the check local. | Keep output local to the invoking user. | The candidate Blame action uses local `d()` and center-screen output; preserve that behavior. |

## Feasibility notes

- Existing source includes a six-case release suite: five functional cases and
  a 1,000-iteration performance case with a 100 ms limit.
- The optional Blame action writes local chat output through `d()` and shows a
  center-screen announcement, which can be checked by one human guided step.
- Flobot's Blame Game is selected as the second enabled app for selector
  validation; this minimal integration does not authorize unrelated cleanup.

## Independent spec review

Reviewer: PENDING
Reviewed document revision/source identity: PENDING

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| PENDING | PENDING | PENDING | PENDING |

## Approvals and acceptance

- Product discussion agreement: PENDING
- Explicit spec approval: PENDING
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding. Follow the
[feature development process](../../../../Processes/FeatureDevelopment.md).
