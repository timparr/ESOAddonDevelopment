# Shared utilities and Debug Panel: implementation plan

Status: PROVISIONAL - not approved; runtime coding not authorized
Work item: L1
Spec: [library specification](<001 SharedUtilities - Specification.md>)
Spec review: PENDING for new library requirements
Owner: @Tim-P
Updated: 2026-12-13

## Specification review boundary

Retain the completed IC panel R1 review. The separately published library reopens
only dependency, ownership and multi-consumer requirements, including the shared
panel and addon selection. Review the new library spec and affected IC sections,
not the unchanged panel requirements. Initial
finding closure is part of that review; later routine spec re-review is not.

## Current delivery note - 2026-12-13

The intended endpoint is to create the Debug Panel in LibTimsUtilities using the
reviewed IC panel behavior as its UX baseline, then use that panel as the final
step to finish the paused TTC acceptance work recorded in the
[TTC wash-up](<../../../InventoryCompanion/Current Plans/TTCIntegration/003 TTCIntegration - Post-Implementation Wash-Up.md>).
Record actual TTC observations, W9/W10 outcomes and explicit acceptance there.
This is a planning note, not a change to the spec's scope or any approval gate.
The IC R1 review remains complete; the shared-library R2 requirements and
implementation plan still require their recorded review/approval gates.

## Open questions

| ID | Question | Resolution needed |
|---|---|---|
| Q1 | Does the proposed instance/registration contract cover both real consumers without feature knowledge? | **Investigation:** trace AutoNomNom test/message lifecycle before its migration; prove with synthetic adapters. |
| Q2 | What first release metadata should be published? | **Investigation:** confirm public availability of the selected name `LibTimsUtilities` and publication metadata before release. MIT is already confirmed and present in the checkout. |
| Q3 | How should switching addons interact with an active walkthrough or running test? | **Decision:** preserve safe cancellation/recovery and ownership; agree the visible switching behavior before spec approval. |

### Preliminary independent assessment

A rubber-duck agent assessed the draft on 2026-12-15. The library spec SHA-256
was `9CD2571EF34B418A2E1F89DB792FA28BF0D7D5FBE6A2D4BC9322EBD61DDA172B`
and the linked IC spec SHA-256 was
`034585AA2665923766A4098CB7AEAC7F4201C2DE5C9252C6855FDB16DA265557`.
This was an early assessment, not the formal spec review required after
blocking product decisions are agreed.

- Confirmed Q3: the shared spec does not define switching, closing, pending
  confirmations or result visibility while another consumer has an active
  guide or asynchronous action. IC's existing Close/restore requirements must
  remain intact.
- The proposed snapshot-scope conflict is not confirmed: IC's spec explicitly
  excludes other addons' settings and restricts snapshots to IC's settings
  global. FBG is described as available once integrated, not as a required
  initial consumer.
- Registration/load timing, bounded message retention, async failure handling,
  utility compatibility and confirmation ownership need concrete contracts
  and tests during specification/plan development; the assessment does not
  decide them.

## Scope Creep Check

No existing library Lua files exist. The initial setup adds documentation/editor
configuration only. Consumer source changes require their approved migration plans.

| New path | Origin | Responsibility |
|---|---|---|
| LibTimsUtilities.lua | New | Public versioned factory and instance registration. |
| Utils.lua | Extract IC Core\Utils.lua | Generic utility implementation, all mutable locals per instance. |
| DebugPanel.xml | Extract planned panel layout | Reusable templates; never fixed consumer-global control names. |
| DebugPanel.lua | New shared implementation | One switchable window with consumer-owned messages, action catalogs and guide presentation. |
| Tests\LibraryTests.lua | New | Two-consumer and registration/lifecycle regressions. |
| Tests\Run-LibraryTests.py | New minimal harness, if required | Lua 5.1 stubs; no live settings or inventory. Reuse existing runner conventions. |

`LibTimsUtilities.txt` will declare `IsLibrary`, the supported ESO API versions,
library version and XML-before-Lua load order after approval. No manifest is
created now because there is no runtime to load.

## Proposed API and ownership

Names below are proposals, not implemented exports:

- `LibTimsUtilities:Create(addon)` validates required identity and returns one
  instance per stable installation identity. Duplicate registration is an error,
  not silent replacement. Namespace/settings objects stay consumer-owned.
- `instance.Utils` exposes current utility names. Cached display name, message
  limiter, capture clock and captured output live inside this instance.
- `instance:RegisterButton(definition)` accepts `id`, `text`, `infoText`,
  `callback`, optional `isWarning`, `warningText`, `isEnabled` and `confirm`.
- `instance:RegisterDropdownAction(definition)` uses `niceName` instead of `text`
  and otherwise shares the same action contract. IDs are unique per instance,
  not globally; allow the same ID in two different addons.
- `isEnabled()` returns enabled plus a human-readable unavailable reason.
  Validate the contract and recheck after consent. Registration/selection never
  executes the callback.
- An action callback receives an output function and a completion function.
  Make completion explicit for both synchronous and asynchronous actions;
  validate duplicate/stale completion and retain action ownership until finished.
  Exact result shape and cancellation contract must be fixed in plan review.
- `instance:RegisterGuide(definition)` supplies identity, explicit
  start/advance/cancel callbacks and consent/recovery hooks. The library owns
  presentation/action locking; consumer owns steps, samples and settings rollback.
- `instance:SetHistoryProvider(provider)`, `SetWindowStateProvider(provider)` and
  `SetSettingsActions(provider)` accept explicit optional capabilities. Their
  exact contracts are finalized with the IC adapter; no IC schema is encoded here.
- Generic utility `SetDebugOutput(callback)` redirects enabled debug messages.
  Without configuration it retains existing chat/HUD behavior. It never names
  DebugPanel, DiagnosticLog or a consuming addon. User messages and synthetic
  capture retain their existing semantics.

The consumer wires its utility callback to its own panel workspace. The shared
window selects among connected workspaces; opening it from one participating
addon must make the others accessible without separately mapped Debug Keys.
Explicit test
callbacks route diagnostic user/error results; never intercept unrelated gameplay.
No framework-owned test discovery/execution is required: existing runners register
as actions and adapt their own reports.

## Tasks and dependencies

### L1. Extract isolated utility instances

Depends on approved spec/plan and separate GO. Create factory/bootstrap and
Utils module; source from IC's documented portable library without introducing
consumer dependencies. Audit every mutable local, including display-name cache
and synthetic capture. Binding preserves `addon.Utils` call sites.

Verification: LAC1/LAC2/LAC6. Compare existing utility behavior and interleave two
synthetic consumers. No consumer migration or live data change in this step.

### L2. Implement shared panel mechanics

Depends on L1. Create templates and a shared switchable window with isolated
per-consumer state, bounded messages, action catalogs and walkthrough presentation. Implement
the agreed IC panel UX without depending on IC modules. Validate registrations,
required callbacks, eligibility, consent identity and completion at boundaries.
No automatic test/setup execution from opening/selecting/window operations.

Verification: LAC2-LAC7 and LAC10; exercise switching and launching tests for
connected consumers without separate mapped keys, overlapping action/guide IDs,
cancelled/stale dialogs, async failure/completion and missing optional capabilities.
No global `d()`/HUD monkeypatching.

### L3. Bind InventoryCompanion

Depends on L2 and the approved [IC adapter plan](<../../../InventoryCompanion/Current Plans/DebugPanel/002 DebugPanel - Implementation Plan.md>).
IC supplies diagnostics history, action/test exports, TTC guide and all settings
snapshot/recovery policy. Recover interrupted raw data before normal preparation,
then initialize providers/panel and wire debug output before normal diagnostic use.
Update manifest dependency/binding and offline loader together.

Verification: library tests plus existing IC utility/guide tests and all IC ACs.
No extra IC schema bump or runtime DEV flag.

### L4. Bind AutoNomNom

Depends on L2 and an approved consumer-specific migration plan. First inspect
actual suite cleanup/state restoration and messaging; do not assume its tests
are safe to run live. Preserve food automation and account/character settings.
Replace its utility copy and adapt existing test entry points without rewriting
its domain logic. Its current global message helpers require explicit migration,
not library-wide interception.

Verification: synthetic AutoNomNom fixtures, consumer's existing tests where safe,
then approved in-game smoke checks with IC independently and together.

### L5. Package and document the public library

Depends on L3/L4 evidence and explicit release approval. Resolve name availability,
version/dependency floor, author documentation and distribution. Publish the
library before consumer releases require it. Separate repositories/versions;
do not bundle competing copies or reuse IC's release script without review.

Verification: LAC8; isolated library load, each consumer alone, both together,
missing/too-old dependency handling and matching published package versions.

## Verification / risks

All implementation checks remain PENDING. Use `lupa.lua51`, not default lupa.
No new dependency installation during setup. Existing IC offline runner needs its
explicit library source binding before utility extraction can be accepted.
UI layering, real reload persistence and transfers require approved in-game checks.
Consumer-specific schemas stay outside the library; no generic "merge everything"
restore is permitted.

## Independent plan review and approvals

- Reviewer / reviewed plan and source: PENDING.
- Findings/corrections/focused re-review: PENDING.
- Explicit spec approval, plan approval and separate GO to code: PENDING.
- Code review, actual tests, UAT and feature acceptance: PENDING.

## Setup record

2026-12-13: authorized local project/workspace/documents scaffold. No runtime
implementation, utility extraction, consumer migration, remote or publication.
