# InventoryCompanion LibTimsUtilities migration: feature specification

Status: DRAFT - LIB002 published; independent review and explicit spec approval pending
TODO item: [IC039, InventoryCompanion library migration](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-17
Implementation plan: [plan](<002 LibUtilities - Implementation Plan.md>)
Post-implementation record: [wash-up](<003 LibUtilities - Post-Implementation Wash-Up.md>)
Library prerequisite: [LIB002 specification](<../../../LibTimsUtilities/Archived Plans/UtilityLibrary/001 UtilityLibrary - Specification.md>)
Library plan: [LIB002 implementation plan](<../../../LibTimsUtilities/Archived Plans/UtilityLibrary/002 UtilityLibrary - Implementation Plan.md>)

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Overview / proposed changelog text

Draft, not shipped:

- **Shared utility library.** InventoryCompanion uses the published
  LibTimsUtilities implementation for its shared utility functions. Its
  item-focused interaction detection remains part of InventoryCompanion.

## Open questions

| ID | Question | Blocking phase and why |
|---|---|---|
| Q1 | What published LibTimsUtilities version is the tested minimum for InventoryCompanion? | Plan/release: resolve against the accepted library package before changing the manifest or preparing the IC release. |

## Scope and non-goals

- In scope: bind InventoryCompanion to the published LibTimsUtilities runtime;
  remove the local duplicate shared utility implementation; retain IC's
  interaction helpers and preserve their behavior; migrate applicable geometry,
  markup, icon/colour picker and timing callers to the published shared features;
  update offline test loading;
  publish InventoryCompanion only after the library is available at the
  declared minimum version.
- Include IC's use of shared review-testing functions from LibTimsUtilities
  when the [testing contract](../../../../Processes/ReviewTestingContract.md)
  is ready. IC continues to own its test definitions and results; the shared
  implementation must respect the saved-data boundary below. Plan and review
  this integration as part of the migration, not as a prerequisite for
  ongoing IC testing or its current release.
- Out of scope: changing utility behavior or expanding the general utility API;
  changing InventoryCompanion saved data or schema; changing other addons;
  changing unrelated IC behavior or UI.

## User experience and behavior

This is an ownership and dependency change. InventoryCompanion retains its debug
setting, formatting and interaction behavior. Message and alert behavior
follows IC's existing rules with the agreed global anti-spam effects. Preserve
the existing IC picker experience unless a change is
explicitly agreed in LIB002. No action or test runs merely because the library
loads. IC retains its diagnostic logging and its own timing snapshots,
thresholds and report wording.

The IC manifest declares the published library as a required dependency. IC
registers with the library and adapts its utility calls to the final library
API. If the required library or compatible API is unavailable, loading fails
explicitly; IC does not silently fall back to its removed shared implementation.

## Preservation and compatibility

Preserve the utility method surface and observable behavior documented in
[LIB002](<../../../LibTimsUtilities/Archived Plans/UtilityLibrary/001 UtilityLibrary - Specification.md>).
Keep the existing IC-owned debug setting and pass a getter that reads its
current value. The library must not receive or inspect IC's SavedVariables.

No IC SavedVariables schema or field changes are expected. Library publication
is a prerequisite: publish and verify LibTimsUtilities first, then declare its
tested minimum version and publish InventoryCompanion under its own release
process.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | IC registers with LibTimsUtilities before using calls that require its registration token. | Offline loader-order checks and in-game load/reload. |
| AC2 | IC utility behavior is preserved except for agreed global anti-spam effects; debug checks read the current IC setting and IC interaction results remain unchanged. | IC Lua 5.1 suite and focused in-game smoke tests. |
| AC3 | The IC manifest requires the published LibTimsUtilities minimum version, shared utility implementation is not shipped as a competing copy, and IC-owned interaction helpers remain available and behave as before. | Manifest/package inspection, interaction regression tests and dependency-failure check. |
| AC4 | The IC offline test runner loads the configured library source explicitly and fails clearly if it is missing; it does not copy source or touch live SavedVariables. | `Run-RuleTests.py` with the configured Lib checkout and a missing-library failure case. |
| AC5 | IC saved data and schema remain unchanged by this migration. | Focused synthetic saved-data equality checks and diff review. |
| AC6 | InventoryCompanion is published only after LibTimsUtilities is published and the declared minimum is available. | Separate approved IC release review and ESOUI acceptance evidence. |
| AC7 | IC uses the published shared picker/catalogue and applicable geometry and markup helpers, without losing its existing picker functionality or IC-owned layout behavior. | Focused migration regressions, package inspection and approved in-game picker checks. |
| AC8 | IC uses the shared timing primitives while retaining its timing context and report behavior; its diagnostic logging remains IC-owned. | Focused timing regressions, including nested phases and failures, and approved in-game checks. |
| AC9 | IC uses LibTimsUtilities' shared review-testing functions while retaining its own test definitions and result ownership. | Focused integration checks against the agreed testing contract, saved-data boundary and approved in-game observations. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Keep a local IC copy, or depend on the separately published library. A local copy avoids a required dependency but defeats centralized maintenance; a dependency requires publication order and version compatibility. | Depend on the separately released LibTimsUtilities at a tested minimum version. | Agreed by Tim on 2026-12-17: "the lib can be published without the ic work, but not vice versa". |
| D2 | Retain or remove the current `Utils.addon` pointer. IC has no internal call site reading it, but it is externally reachable. | Preserve the IC compatibility field in the binding adapter if API review confirms it is externally observable; do not let library utility code inspect the namespace. | Proposed; plan review pending. |
| D3 | Move IC's item-focused interaction helpers to Lib or retain them in IC. | Retain them in IC and determine their placement during this migration. | Tim agreed on 2026-12-19 that they are not general enough for the library. |

## Feasibility notes

- IC currently declares `Core/Utils.lua` in `InventoryCompanion.txt` after
  `Core/Init.lua`; the binding must occupy that load position after the library
  dependency is available.
- The existing message/utility APIs are used by banking, tracking, core
  diagnostics, settings, and test code. Determine the necessary call-site
  adaptations when the library API is finalized.
- `Core/Constants.lua` sets `defaultsAccount.debugEnabled = false`, and
  `Core/Settings.lua` owns its user control. The IC adapter must read this field
  dynamically; debug storage and validation remain IC-owned.
- IC already has a MAS profile and offline runner at
  `AddOns/InventoryCompanion/Tests/Run-RuleTests.py`. The runner currently loads
  sources from the IC checkout or MAS test folder; it needs an explicit
  library-source route through the LibTimsUtilities profile.
- LIB002 must be completed and the library published before this plan can pass
  its dependency gate. The existing IC profile's ESOUI publishing capability
  does not itself authorize a release.

## Independent spec review

Reviewer: PENDING
Reviewed document revision/source identity: PENDING

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| PENDING | Independent review not performed. | PENDING | PENDING |

## Approvals and acceptance

- Product discussion agreement: PENDING
- Explicit spec approval: PENDING
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding. Record plan approval and GO to code in
the implementation plan. IC publication also requires its separate release
approval process.
