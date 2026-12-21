# LibTimsUtilities and Tester Contract Compliance: post-implementation wash-up

Status: COMPLETE - W1/W2 implemented, tested, and released in LibTimsUtilities 1.1.0
Spec: [historical Testing All Apps specification](<001 TestingAllApps - Specification.md>)
Current selector feature: [Testing Arbitrary Apps specification](../../Current Plans/TestingArbitraryApps/001 TestingArbitraryApps - Specification.md)
Plan: [LibTimsUtilities and Tester Contract Compliance plan](<004 LibTesterContract - Implementation Plan.md>)

## Remaining Work

None. W1 and W2 are implemented, independently reviewed, and passed the latest
in-game test round. The clean runtime identity, release review, and publication
are recorded below.

## Open questions

None.

## Process and acceptance

| ID | Completed step | Result |
|---|---|---|
| P2 | Associate the recorded in-game run with the clean committed runtime identity. | PASS: source commit `51bed55`; runtime identity `8249B951608798C799DD03285A5BD65D79A3D70880F14F5EC28CBFE5863E7DDB`; review ID `1797850530-51840608-1`. |
| P3 | Update the release review with the result evidence and complete the release gates. | PASS: Freeze commit `8edc2cb`; LibTimsUtilities 1.1.0 published to ESOUI ID 5263 and GitHub. |

### Guided in-game checks

The runner captures ESO's runtime API version for the active review round and
passes it through the contract progress call. Confirm the value is stored with
that round's progress, survives reload/logout, and is returned as
`RuntimeApiVersion` by the reader.
Verify that the existing `timestamp | addon version | x/y tests passed` line
and guided user-observation checks remain unchanged.

#### Outstanding checks

None.

#### Completed checks

| # | Check | Result |
|---|---|---|
| 1 | Runtime API metadata and guided picker observation | PASS: Tim explicitly clicked Pass after the picker question. Saved result line `1797850564 \| 1.1.0 \| 2/2 tests passed`; `RuntimeApiVersion` 101051; `messaging` guided list 2/2 with no failures. `testReportsReviewId`, unit result and guided result all match `1797850530-51840608-1`. The release reader retrieved the persisted result. |

## Issue List

### W1: Capture runtime API version with tester progress

**Report - what it is:** The release reader can verify the add-on version and
passed/total progress but does not identify the ESO runtime API version used
for the test round.

**Solution (plan):** Pass the runner-observed runtime API version to
`addon.reviewtests.writeReviewProgress`, persist it alongside
`releaseSuite.testReports` and `releaseSuite.testReportsReviewId`, and expose
it in the result-reader output. Preserve the existing progress-line format and
the reader's compatibility with addons that do not opt into this contract.

**Brief record of the fix:** The tester now captures `GetAPIVersion()` once
when a review round starts and passes that round-bound value through
`writeReviewProgress(reviewId, apiVersion, passed, total)`. LibTimsUtilities
validates and stores it as `releaseSuite.testReportsApiVersion` alongside the
unchanged progress line and review ID; malformed saved values are reported and
preserved. The release reader exposes it as `RuntimeApiVersion`, accepts older
results without the field, and rejects malformed present values. The
authoritative contract and focused regression tests were updated.

**Verification:** Library tests passed 30/30, tester harness tests passed
14/14 (including real-library integrations), and release-reader tests passed
16 assertions. Independent code review found no significant issues. In-game
reload/logout persistence and the actual runtime API observation remain
pending.

### W2: Restore the guided picker observation

**Report - what it is:** The picker remained a standalone UI trigger, but the
guided list no longer asked Tim to verify selecting an icon and changing its
colour.

**Solution (plan):** Add the manual picker check as step 2 of the existing
`messaging` guided list. Starting that step opens the declared picker trigger,
then asks the user to confirm the interaction with Pass or Fail.

**Brief record of the fix:** The `messaging` list now has two steps. The
optional `triggerId` field in the review-testing contract identifies a
declared UI trigger for a guided step; the tester validates the reference and
the provider opens it on step entry. Picker-open failures are stored as
nonempty guided failures and advance the list. The standalone picker trigger
remains available.

**Verification:** Library tests passed 30/30; tester harness tests passed
14/14, including the real-library guided run and picker-trigger invocation;
release-reader tests passed 16 assertions. Independent review identified a
trigger-exception path that could leave results incomplete; it was fixed and
independently re-reviewed with no significant issues. The saved in-game result
records the picker and messaging steps passed (2/2), no failures, and API
version 101051. Tim explicitly confirmed the picker observation with Pass.

## Process record

- **2026-12-21 — Implementation and offline verification complete.**
  - `python .\AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py` — PASS,
    30/30 isolated Lua 5.1 tests.
  - `python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py` — PASS,
    14/14 isolated Lua 5.1 tests, including integration with the installed
    LibTimsUtilities checkout.
  - `pwsh -NoProfile -File '.\Release Tools\Test-ReleaseSuiteResult.ps1'` —
    PASS, 16 assertions.
  - Independent code review — PASS; no significant issues found.
- **2026-12-21 — W2 guided picker observation restored and tested.**
  - The guided list now opens the picker for its second step and records the
    user's Pass/Fail outcome.
  - Library tests — PASS, 30/30; tester harness — PASS, 14/14; release-reader
    tests — PASS, 16 assertions.
  - Independent code review finding on failed trigger invocation was fixed;
    focused re-review — PASS, no significant issues found.
  - SavedVariables and release reader show `2/2 tests passed`, API version
    `101051`, and matching review ID `1797850530-51840608-1`.
- **2026-12-21 — Release acceptance and publication complete.**
  - UAT is associated with runtime source commit `51bed55` and identity
    `8249B951608798C799DD03285A5BD65D79A3D70880F14F5EC28CBFE5863E7DDB`.
  - Release review Freeze commit: `8edc2cb5ace9b4d7fac6341c642203db5cd65018`.
  - ESOUI 1.1.0 listing ID 5263, compatibility `12.1.0`; GitHub tag `v1.1.0`
    and release published. Frozen ZIP SHA-256:
    `48B779819B30E41FCEB6F0C863946CD63A961CF06206C9913FA11DE321E888A8`.
