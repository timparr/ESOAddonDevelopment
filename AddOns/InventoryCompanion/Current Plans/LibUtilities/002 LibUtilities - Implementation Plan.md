# InventoryCompanion LibTimsUtilities migration: implementation plan

Status: PROVISIONAL - LIB002 published; not approved; coding not authorized
TODO item: [IC039, InventoryCompanion library migration](../../../../Tasks/TODO.md)
Spec: [feature specification](<001 LibUtilities - Specification.md>)
Spec review: PENDING
Owner: @Tim-P
Updated: 2026-12-17
Library prerequisite: [LIB002 specification](<../../../LibTimsUtilities/Archived Plans/UtilityLibrary/001 UtilityLibrary - Specification.md>)
Library plan: [LIB002 implementation plan](<../../../LibTimsUtilities/Archived Plans/UtilityLibrary/002 UtilityLibrary - Implementation Plan.md>)

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## IC-owned interaction helpers

`Enums.Interaction`, `GetActiveInteraction`, and `IsItemInteractionActive`
remain in InventoryCompanion; they are not supplied by LIB002. When adapting
IC, retain these helpers and their existing behavior and update their callers
and manifest load order as needed. Decide whether to retain or relocate them
when this migration is planned; do not delete the whole local utility file
without preserving them. Add focused regressions for their behavior.

The factory/instance binding described below predates the library's agreed
registration-token API and must be reconciled with the final LIB002 contract
before this plan is approved or implemented.

LIB002 now also includes selected geometry and markup helpers, the shared
icon/colour picker and catalogue, and timing primitives. During IC039, plan
migration of their callers and removal of duplicate shared picker code/data
while retaining IC-owned scene, panel-state and placement policy, timing
snapshots, thresholds and reports. Diagnostic logging remains in IC until the
later debug-panel work. Preserve the IC picker and timing experiences against
the agreed library contracts. The file inventory, tasks, asset handling and
tests below predate this expanded scope and need reconciliation after LIB002's
APIs and picker behavior are settled.

## Shared review-testing functions

Include IC's use of the shared review-testing functions in LibTimsUtilities
during this migration. The [testing contract](../../../../Processes/ReviewTestingContract.md)
defines the interface under discussion; IC retains its own test definitions
and results. Reconcile the library API, published minimum, saved-data boundary,
affected files and verification with the final contract before plan approval.
This later migration does not block current IC testing or its current release.

## Open questions

| ID | Question | What is needed to resolve it |
|---|---|---|
| Q1 | What published LibTimsUtilities version/API is the verified minimum dependency? | **Investigation:** record the accepted library package/version and verify its public factory/API before editing IC. |
| Q2 | Does any external IC integration depend on `InventoryCompanion.Utils.addon`? | **Investigation:** repository search found no internal reader; confirm whether to preserve the field as a compatibility alias in `Core/LibraryBinding.lua`. |

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `InventoryCompanion/Core/Utils.lua` | Implements utility methods, item-focused interaction helpers, and helper-local message state. | Remove shared utility implementations after binding to Lib; retain interaction helpers here or relocate them within IC. | Transfers shared utilities to Lib; interaction detection remains IC-owned. | Yes: shared utility ownership transfers. |
| `InventoryCompanion/InventoryCompanion.txt` | Defines addon identity, dependencies, and runtime load order. | Add the tested LibTimsUtilities minimum; replace the local Utils source entry with the binding. | Adds a required shared-library dependency. | Yes: runtime dependency/load order changes. |
| `InventoryCompanion/Core/LibraryBinding.lua` | New binding module. | Create and assign the IC-specific utility instance. | Establishes the library boundary for existing call sites. | Yes: new adapter responsibility. |
| `AddOns/InventoryCompanion/Tests/Run-RuleTests.py` | Resolves IC checkout sources and executes isolated Lua 5.1 test groups. | Resolve the library checkout from its MAS profile and load library sources explicitly for relevant tests. | Adds cross-checkout test source resolution. | Yes: test runner gains a required library source. |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| IC utility call sites in `Core`, `Banking`, and `Tracking` modules | Consume `this.Utils` methods. | Keep these calls unchanged. | None | No |
| `InventoryCompanion/Core/Constants.lua` | Owns defaults, including `debugEnabled`. | No saved setting or schema changes. | None | No |
| `InventoryCompanion/Core/Settings.lua` | Owns the existing debug setting UI and persistence. | No setting UI changes; the library getter reads the existing field. | None | No |
| `Release Profiles/InventoryCompanion.psd1` | Defines IC release identity and publishing capability. | Keep identity; confirm dependency/package validation with the new manifest. | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `InventoryCompanion/Core/LibraryBinding.lua` | New | Create an IC utility instance from the published library and assign `InventoryCompanion.Utils` before dependent modules run. |
| `AddOns/InventoryCompanion/Tests/LibraryBindingTests.lua` | New | Verify load-order, method availability, debug getter behavior, instance isolation, and no saved-data mutation. |
| `AddOns/InventoryCompanion/Tests/Evidence/LibUtilities-<date>.txt` | New test evidence | Retain actual focused offline and approved in-game results; use an actual date at execution. |

## Specification review boundary

This plan depends on LIB002's accepted factory/API and a published library
version. Do not re-review unrelated feature documents. If LIB002 changes the
utility API or consumer contract, update this plan and review only the affected
requirements before implementation.

## Current implementation and prior art

- `InventoryCompanion/Core/Init.lua` establishes the `InventoryCompanion`
  namespace and registers the AddOnLoaded initializer. The manifest currently
  loads `Core/Utils.lua` immediately afterward.
- `Core/Utils.lua` sets `addon.Utils.addon = addon` and defines the current API.
  Search found no IC code reading `Utils.addon`; Q2 covers possible external
  integrations.
- IC's utility call sites already use `this.Utils`, so the binding can preserve
  call sites without a bulk rewrite.
- The account-wide debug flag is loaded by the normal IC initializer. The
  library factory must retain the getter and query it when debug behavior is
  requested, not capture the current value at module-load time.
- `AddOns/InventoryCompanion/Tests/Run-RuleTests.py` has a `source_path`
  function for IC checkout and `@Tests\\` paths. Add an explicit
  `@Library\\` source route resolved from the LibTimsUtilities profile; do not
  copy library source into IC's tests.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Load the old local file as a fallback, or fail when the required library is unavailable. Fallback conceals a broken dependency and risks running a stale copy. | Require the manifest dependency and assert the published factory/API in the binding; no local fallback. | Proposed; plan review pending. |
| D2 | Pass `InventoryCompanion` to the library, or provide only identity/display name and a getter closure. Passing the namespace exposes all consumer state. | Use the minimum API agreed in LIB002; capture the IC debug field only inside an IC-owned closure. | Proposed; plan review pending. |
| D3 | Keep `Utils.addon` inside library implementation, drop it, or set it in the IC adapter. | If compatibility review requires it, set `this.Utils.addon = this` in the IC adapter; the library never reads it. | Proposed; Q2 pending. |

## SavedVariables changes and migration

No IC SavedVariables fields or schema values change. Existing account-wide and
character settings remain owned by IC. No migration or downgrade guard is
needed for this code-only dependency change. Tests must prove that initializing
the library binding does not mutate IC settings.

## Data, compatibility, and failure contracts

- `InventoryCompanion.txt` declares the exact published minimum dependency
  established by LIB002. ESO load order must place the library before IC files.
- `Core/LibraryBinding.lua` requires the library namespace and factory directly,
  asserts the returned instance and utility methods expected by IC, then assigns
  `this.Utils`. It does not guard missing addon-owned methods with fallback
  behavior.
- The debug getter reads `InventoryCompanion.accountWide.debugEnabled` when
  called. IC initializes and validates its SavedVariables before any utility
  output occurs.
- Remove the local shared utility implementations only in the same change
  that adds and tests the required dependency and binding. Preserve the
  IC-owned interaction helpers even if the remaining file is relocated.
- No assets are required.

## New assets

| Asset | Source / rights | Registration / packaging | Verification |
|---|---|---|---|
| N/A | N/A | N/A | N/A |

## Implementation tasks

### Task 1: Bind IC to the published library and retire the local utility file

- Depends on: LIB002 is accepted, published, and its tested minimum version is
  available; IC spec/plan approved and separate GO to code.
- Spec coverage: AC1-AC3, AC5.
- Files/methods and affected callers: `InventoryCompanion.txt`,
  `Core/LibraryBinding.lua`, and `Core/Utils.lua`; all existing modules using
  `this.Utils`.
- Changes: Add the tested `LibTimsUtilities` dependency and its binding.
  Preserve the IC-owned interaction helpers and update their manifest ordering
  and callers as needed. Remove only the local implementations now supplied by
  Lib; decide during planning whether the remaining IC helpers stay in
  `Core/Utils.lua` or move to an IC-owned module.
- Method contracts:
  - Create `InventoryCompanion.BindLibraryUtilities()` in
    `Core/LibraryBinding.lua`: require the published public API, call its
    factory with IC's display identity and a getter for
    `accountWide.debugEnabled`, assert the returned `Utils` API, and assign
    `InventoryCompanion.Utils`.
  - If Q2 resolves in favor of retaining the alias, assign
    `InventoryCompanion.Utils.addon = InventoryCompanion` in the IC binding
    only; library code does not inspect it.
- Caller wiring and execution order: ESO resolves the manifest dependency,
  loads the LibTimsUtilities manifest, then `Core/Init.lua`, then
  `Core/LibraryBinding.lua`, followed by the existing IC modules. The normal
  AddOnLoaded initializer loads and validates IC settings before invoking any
  utility that reads the debug flag.
- State and data flow: IC retains ownership of debug settings. Its getter
  closure reads the current boolean on each request; all utility-local mutable
  state resides in the IC library instance.
- Preservation/error handling: Missing/incompatible library or missing
  required utility fails visibly; no fallback implementation or silent success.
  Existing messages, formatting, capture, and interaction results remain the
  same.
- Verification: Targeted binding tests exercise required exports and changed
  debug values; IC suite verifies all existing call sites still function.

### Task 2: Extend offline test source resolution and verify integration

- Depends on: Task 1.
- Spec coverage: AC1-AC5.
- Files/methods and affected callers: `AddOns/InventoryCompanion/Tests/Run-RuleTests.py`,
  new `LibraryBindingTests.lua`, and test files exercising utility behavior.
- Changes: Resolve LibTimsUtilities checkout from its release profile and load
  the library source into isolated Lua 5.1 runtimes in manifest order. Add a
  clear missing-checkout/manifest failure case. Do not copy sources into the IC
  repository.
- Method contracts:
  - Extend `source_path` to recognize a dedicated `@Library\\` prefix and
    resolve it through the validated Lib profile; preserve existing
    `@Tests\\` and IC-root behavior.
  - Add focused tests for instance binding, `Utils.addon` decision, debug
    getter changes, and unchanged saved data.
- Caller wiring and execution order: The Python runner loads the library
  bootstrap and utility source before `Core/LibraryBinding.lua` and only then
  loads IC callers in each relevant Lua runtime.
- State and data flow: All SavedVariables and inventory fixtures remain
  synthetic. No runtime code or saved data is copied into test folders.
- Preservation/error handling: Missing library paths are explicit failures;
  do not skip affected tests or silently use local source.
- Verification: Run
  `python .\\AddOns\\InventoryCompanion\\Tests\\Run-RuleTests.py` and focused
  library-binding selectors under Lua 5.1.

### Task 3: Accept and publish InventoryCompanion against the library

- Depends on: Tasks 1-2, code review, approved IC UAT, and separate IC release
  approval; LIB002 publication evidence is required.
- Spec coverage: AC2, AC5-AC6.
- Files/methods and affected callers: IC's existing publishing source
  documents, release review, manifest/package, and release evidence.
- Changes: Record actual behavior changes (expected to be none beyond
  dependency ownership) in the authoritative changelog at release start. Run
  the standard IC release process only after the library is published and
  tested at the declared minimum version.
- Method contracts: Use the existing InventoryCompanion release profile and
  release tools; do not change release versions or publish without the release
  gate's approvals.
- Caller wiring and execution order: Publish/accept the library first; then
  package and publish IC with the required dependency available to users.
- State and data flow: Existing IC SavedVariables remain unchanged; follow
  IC's normal backup and single-installed-checkout release safeguards.
- Preservation/error handling: A missing, too-old, or unaccepted library
  blocks the IC release. No fallback to a local utility copy is permitted.
- Verification: Record focused test results, runtime identity, Tim's actual
  functionality report, package checks, and ESOUI acceptance.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1 | 1-2 | Focused Lua 5.1 binding tests and approved in-game load | IC utility instance exists before all consumers. | PENDING |
| AC2 | 1-2 | Full `Run-RuleTests.py` and approved in-game smoke checks | Existing IC messages, debug behavior and utility outputs are unchanged. | PENDING |
| AC3 | 1 | Manifest/package/dependency and interaction regression checks | Published minimum required; no competing shared utilities are shipped; IC interaction helpers remain functional. | PENDING |
| AC4 | 2 | `python .\\AddOns\\InventoryCompanion\\Tests\\Run-RuleTests.py` | Runner resolves library source explicitly and fails when absent. | PENDING |
| AC5 | 2 | Synthetic saved-data comparison | IC saved data and schema are unchanged. | PENDING |
| AC6 | 3 | Approved IC Release workflow | IC is accepted by ESOUI after the Lib release is available. | PENDING |

Offline tests cannot establish actual ESO dependency loading, real message
delivery, or package acceptance. In-game tests and both release processes
remain pending. No schema migration UAT is required unless implementation
discovers a saved-data contract change; any such discovery returns to review.

## Independent plan review

Reviewer: PENDING
Reviewed plan/spec revision and source identity: PENDING

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| PENDING | Independent plan review not performed. | PENDING | PENDING |

## Approvals

- LIB002 published minimum and API identity verified: PENDING
- Explicit spec approval and revision: PENDING
- Explicit plan approval and revision: PENDING
- Explicit GO to code: PENDING
- Separate IC release approval: PENDING

## Implementation record and deviations

No implementation started.

## Independent code review and verification

- Reviewer and reviewed diff/source identity: PENDING
- Findings, corrections, decisions where needed, and re-review: PENDING
- Actual test results and retained evidence: PENDING
- Unavailable checks and remaining limitations: PENDING

## Acceptance and handoff

- Approved in-game test scope: PENDING
- Actual Tim-reported results: PENDING
- Explicit feature acceptance: PENDING
- IC publication evidence: PENDING
- Commit/merge authorization and outcome: PENDING
- Release: separate process and approval; not authorized by feature approval.
