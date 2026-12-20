# LibTimsUtilities shared utilities: feature specification

Status: ACCEPTED - Tim accepted the completed feature on 2026-12-20
TODO item: [LIB002, LibTimsUtilities utility library](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-20
Implementation plan: [plan](<002 UtilityLibrary - Implementation Plan.md>)
Post-implementation record: [wash-up](<003 UtilityLibrary - Post-Implementation Wash-Up.md>)

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Overview / proposed changelog text

Delivered in the published library:

- **Shared utility library.** LibTimsUtilities provides the existing generic
  ESO functions: addon-name formatting; large, medium, and small center-screen
  alerts; debug, user, warning, and error messages with spam/duplicate
  suppression; synthetic message capture; and time and large-number formatting.
- **Shared messaging.** Participating addons identify their messages to the
  library, which coordinates anti-spam across addons. Each addon retains
  ownership of its own debug setting.
- **Shared UI utilities.** The library provides simple geometry and ESO markup
  helpers, plus a reusable icon and colour picker and icon catalogue.
- **Shared timing.** The library provides elapsed-time measurement and nested
  phase recording for addon actions.

## Open questions

No open product questions remain for this feature. The implementation plan
retains historical planning and review records.

## Scope and non-goals

- In scope: establish the LibTimsUtilities runtime and manifest; port the
  existing generic utility API from InventoryCompanion's `Core/Utils.lua`;
  include the simple reusable rectangle intersection and bounded-position
  geometry helpers, ESO markup escaping, and the icon/colour picker with its
  icon catalogue; provide reusable elapsed-time and nested-phase recording;
  provide direct stateless helpers and shared messaging coordination; add
  focused offline and in-game library tests; configure the library for packaging
  and publishing; publish the library after its independent release gates pass.
- Out of scope: changing any InventoryCompanion files during this build;
  unrelated utility behavior changes or helper functions;
  interaction detection, which remains in InventoryCompanion; diagnostic
  logging, which stays in IC until the later debug-panel work; addon-specific
  timing snapshots, thresholds and report wording; shared panel coordination,
  which may be considered as a separate future feature; migrating
  AutoNomNom or another consumer; changing consumer saved data; publishing
  InventoryCompanion.

## User experience and behavior

Installing LibTimsUtilities alone has no user-visible side effects and does not
run a consumer's tests or actions. Consumers call stateless formatting helpers
directly on the library. Messaging identifies the calling
addon and uses one global anti-spam limiter across participating addons. An
addon registers its friendly name and debug getter and receives an opaque token,
which it passes to calls requiring addon context. Registration requires all
required information and fails hard if it is missing or invalid; the library
uses the supplied friendly name, with no fallback. Any fallback an addon needs
is its responsibility before registration. Registrations and tokens are
memory-only; addons register again after UI reload. Exact method signatures are
technical planning work. The library does not inspect a consumer's
saved-variable table.

Debug settings remain consumer-owned. Consumers initialize settings before
using them; do not add special load-order guards or silent defaults. The library
calls the registered getter when debug state is needed rather than storing a
copy. A getter result other than a boolean is a hard error; getter failures
also propagate rather than being treated as debug-off.
When a message's handling depends on debug state, use the setting of the addon
that sent that message. Use that addon's supplied friendly name for its
message and duplicate-suppression prefixes, without transforming it.

The picker must be usable by addons without loading InventoryCompanion.
Preserve the IC picker's selection, colour, preview and confirm/cancel
behavior. Its library-facing API and positioning are technical planning work.
The catalogue must be available to consumers independently of IC. Bring any
necessary meaningful UX or behavior change back for discussion.

Timing helpers measure elapsed time and record nested phases without changing
the timed operation's arguments or return values, including nils. Errors
propagate rather than being reported as success. Consumers own their
addon-specific snapshots, thresholds and report wording; timing API and state
ownership details remain to be planned.

## Preservation and compatibility

Preserve the current `InventoryCompanion.Core/Utils.lua` behavior when porting,
except for changes explicitly agreed for shared messaging: message and alert
destinations/formatting, synthetic capture and its optional clock, and
number/time formatting. Registration now requires the addon to
supply its friendly name instead of relying on the old drop-in file's naming
fallbacks. Global anti-spam can change cross-addon behavior. Duplicate
comparison uses the shared limiter: matching messages from different addons
also count as duplicates under IC's existing comparison and timing rules.
Otherwise retain IC's established messaging and capture behavior.

In particular, IC compares the last non-duplicate message key within 500 ms;
normally the key is chat text or, if absent, alert text. Restricted-destination
warnings instead compare both destinations. A duplicate uses the existing
debug-dependent blocked-message or quiet-chat behavior. Non-duplicates less
than three seconds apart form a burst: the first five are delivered normally,
the sixth applies IC's "check chat" behavior, and later messages go to chat
only, subject to the existing restricted-destination rules. Debug messages and
direct screen alerts bypass this limiter. The same rules apply globally rather
than introducing separate severity policies.

Preserve the actual behavior rather than comments that describe different
results: `FormatBigNumber(1000000)` currently returns `"1.00m"`. Nested
message capture currently overwrites the outer capture and saved limiter
state; this transfer does not silently change that behavior.

The simple geometry and markup helpers start from IC's existing behavior.
Preserve the picker's existing IC behavior during its later migration except
where an explicitly agreed shared contract changes it. Geometry policy, scene
detection, saved positions, panel state and the larger placement algorithm
remain IC-owned for this feature. A shared cross-addon panel coordinator may be
considered separately in future.

The library has no dependency on InventoryCompanion and does not inspect the
addon's namespace or saved-variable tables. Library and consumer releases are
separate. The library is published first; a later consumer migration must
declare a tested minimum library version.

No existing SavedVariables schema is changed by this feature. The library
declares a settings identity in its manifest, profile and runtime to meet the
existing MAS contract, but does not create settings merely to populate it. Its
own diagnostics table stores release-test results. Neither identity contains
or mirrors consumer settings.

The current utilities need no library-wide settings. Future cross-addon features
could require library-owned preferences, such as shared logging, shared window
state, or global cache limits; these are examples, not current feature scope.
Individual consumer preferences remain with their consumers. The library's
release-test results belong in its own diagnostics, not in a consumer's data.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | LibTimsUtilities loads as a standalone ESO library without requiring InventoryCompanion, and loading it alone does not run utility actions or tests. | Manifest/package checks and an in-game load with no consumer. |
| AC2 | Stateless formatting helpers are callable directly on the library and preserve their established outputs and return behavior. | Focused Lua 5.1 tests against the port and in-game smoke checks. |
| AC3 | Registration requires valid required information, including a friendly name and debug getter, and fails hard when it is missing or invalid. Registered addons receive tokens used to identify their messages, which are subject to one global anti-spam limiter; matching messages from different addons count as duplicates under IC's existing comparison and timing rules. Registrations and tokens are not saved and addons register again after UI reload. | Lua 5.1 invalid-registration and two-consumer regressions against the agreed rules; in-game smoke and reload checks. |
| AC4 | Debug settings remain consumer-owned; the library calls the registered getter when needed, so changes are observed without re-registration. Non-boolean results and getter failures are hard errors. | Lua 5.1 tests with changing and invalid debug values and a failing getter; approved in-game tests. |
| AC5 | The library's in-game Debug Key runs its library-owned release suite and records exactly the common release-result shape in the library diagnostics SavedVariables. | Approved in-game release-suite run, persisted result read after reload/logout. |
| AC6 | The LibTimsUtilities release profile and package resolve the library checkout, manifest/runtime identity, dependency-free library contents, test entry point, and publication metadata consistently. | Profile and package verification under the agreed manual first-release procedure and release review. |
| AC7 | LibTimsUtilities is published as a separately versioned library before a consumer release depends on it. | ESOUI acceptance and verified package/version evidence; publication remains subject to the separate release approval gate. |
| AC8 | This build does not alter any InventoryCompanion files, saved data, or release. | LIB002 implementation diff review confirms no InventoryCompanion files changed. |
| AC9 | The library exposes the selected stateless geometry and ESO markup helpers with agreed behavior. | Focused Lua 5.1 edge-case tests and agreed in-game checks. |
| AC10 | Consumers can use the icon/colour picker and catalogue without IC installed; selection, colour, preview, confirmation and cancellation preserve IC's existing behavior. | Synthetic API/behavior tests with multiple consumers and approved in-game interactive checks; inspect package and load order. |
| AC11 | Shared timing records elapsed time and nested phases, preserves all operation arguments and returns, and propagates operation errors. | Lua 5.1 tests with a controlled clock, nested operations, nil-containing arguments/returns and failures; approved in-game checks. |

### Acceptance evidence

Tim explicitly accepted the feature on 2026-12-20. The published 1.0.0
runtime identity `005FDF44F2E742BD23E94924DC8F445E3D17B70D5244810183EF7A4D1FB47A1A`
passed the in-game release suite, 5/5, and the saved guided report records
automatic and human passes for messaging and a human pass for the picker
question. Tim separately reported that the picker works fine. The library's
offline Lua 5.1 suite passed 28/28; private tester and library integration
checks passed 50/50. Package and publication evidence is in the
[1.0.0 release review](https://github.com/timparr/LibTimsUtilities/releases/download/v1.0.0/ReleaseReview.md).

The manifest has no required addon dependencies. A separate in-game load with
no consumer was not recorded, nor did the saved picker-question report record
individual selection or cancellation paths; those paths have synthetic
coverage. Timing/error cases also have synthetic coverage rather than a
separately recorded in-game check. Tim accepted the feature with the available
evidence; do not infer additional observations.

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Publish a standalone utility library first, or combine library implementation and consumer migration into one release. Separate releases isolate library compatibility and let the library be usable before any consumer migration; combining them couples both release candidates. | Publish LibTimsUtilities first, then migrate and publish InventoryCompanion in a dependent feature. | Agreed by Tim on 2026-12-17: "the lib can be published without the ic work, but not vice versa". |
| D2 | Give each consumer an entire utility instance, or expose stateless helpers directly and coordinate messaging across addons. A global limiter can let one addon's messages affect another. | Direct stateless helpers and one global anti-spam limiter, retaining IC's established messaging behavior. | Tim chose this shape and the global limiter on 2026-12-19; focused independent review remains pending. |
| D3 | Access consumer settings directly, or leave debug settings with the consumer. | Keep debug settings consumer-owned; do not add special load-order guards or silent defaults. A non-boolean getter result is a hard error. | Tim agreed settings should be initialized before use and chose hard errors for invalid values on 2026-12-19. |
| D4 | Use an author-specific utility-library name or a narrower function-specific name. | Use LibTimsUtilities, reflecting both its owner and its range of helpers. | Tim chose LibTimsUtilities on 2026-12-17. |
| D5 | Declare an unused settings identity under the existing MAS contract, or change MAS to support diagnostics without one. | Retain the identity without creating unused settings; keep test results in library-owned diagnostics. | Agreed with Tim on 2026-12-17; library-wide settings may be useful for future cross-addon features. |
| D6 | Pass addon details on each call, return a messaging handle, or register once and pass an opaque token to context-dependent calls. | Require a valid friendly name, debug getter and any other required registration information; fail hard if absent or invalid. Pass the returned token when addon context is needed. Keep registrations and tokens in memory only. Any naming fallback belongs in the addon. | Tim chose registration and tokens and rejected library fallbacks on 2026-12-19; exact method signatures and additional metadata remain subject to planning. |
| D7 | Extract IC's interaction detection into the library or keep its item-focused interaction helpers in IC. | Keep interaction detection in IC; preserve it during the later migration. | Tim agreed on 2026-12-19 that the current helpers are not general enough for this library. |
| D8 | Share small geometry helpers, ESO markup escaping, and the picker/catalogue, or leave them all IC-owned. | Include those reusable features in LIB002; leave their detailed contracts for discussion. | Tim requested inclusion on 2026-12-19. |
| D9 | Share timing measurement and nested phases now, or defer them with diagnostics. | Share the timing primitives; retain IC-specific snapshots, thresholds and reports in IC. Leave diagnostic logging in IC until the debug-panel work. | Tim agreed on 2026-12-19. |
| D10 | Compare duplicate messages per addon or across all participating addons. | Compare across addons using IC's existing duplicate comparison and timing rules. | Tim chose cross-addon duplicates on 2026-12-19. |
| D11 | Which addon's debug setting controls a message's debug-dependent handling? | Use the sending addon's registered debug getter. | Tim confirmed on 2026-12-19. |
| D12 | Add special cross-addon capture isolation for synthetic tests or retain the existing capture behavior. | Retain existing capture behavior; synthetic data is used only when a test runs. | Tim considered this a non-issue on 2026-12-19. |
| D13 | Treat picker API and positioning as product decisions or technical planning. | Preserve existing behavior and plan the technical contract; discuss any necessary meaningful UX or behavior change. | Tim confirmed on 2026-12-19. |
| D14 | Move the larger placement algorithm now or consider cross-addon panel coordination separately. | Keep IC's placement algorithm for this feature; include only the small geometry helpers and consider shared panel coordination as a separate future feature. | Agreed with Tim on 2026-12-19. |
| D15 | Use the release tools for the first release or prepare and upload the ZIP manually. | Prepare the first approved release ZIP manually; Tim uploads it manually. | Tim chose the manual first release on 2026-12-19; the release-gate procedure remains to be worked through. |

## Feasibility notes

- The source of the existing utility behavior is
  `InventoryCompanion/Core/Utils.lua`. Its public methods are called throughout
  the addon; the library must preserve behavior except for explicitly agreed
  changes and the later IC migration must adapt its existing call sites.
- `InventoryCompanion.txt` currently loads `Core/Utils.lua` immediately after
  `Core/Init.lua`. This first feature does not change that manifest or consumer
  runtime.
- The picker currently depends on IC-named Lua/XML controls, an IC window for
  positioning, an IC button template, icon catalogue and texture-bounds data.
  The shared version must remove IC dependencies; source file layout and public
  API remain to be planned. IC's copy continues to work until IC039.
- The LibTimsUtilities checkout currently has project scaffolding but no
  runtime manifest or Lua implementation.
- MAS profile validation currently requires a settings SavedVariables identity
  first and a diagnostics identity later in the manifest list; packaging also
  checks the matching runtime settings name. The release-result reader checks
  the diagnostics table, not a settings table, in the saved file. The library
  needs its own diagnostics for the common Debug Key release suite.
- InventoryCompanion's offline tests use `lupa.lua51`; the library tests must
  target Lua 5.1 and must not mutate live consumer data.
- The selected name and intended ESOUI title are LibTimsUtilities. This is a
  new listing; its ESOUI ID and first release version are not yet established.
  Tim chose to prepare and upload its first package manually; the plan records
  the remaining release-gate procedure follow-up.

## Independent spec review

Reviewer: independent rubber-duck critic agent
Reviewed document revision: SHA-256 `64669EB49C453CF0F4B6B432798911FA45EA314663F54EA7B0329B93FDD7D7DE`.
Reviewed provisional plan: SHA-256 `7DA9C2AEFACBB0A3120B08340B9FBD00BE708671C910F38EBD0418BCAB6DF125`.
Finding verification: source inspected on 2026-12-17. Focused independent
review by `library-spec-review` on 2026-12-19 covered spec SHA-256
`D37F4149D61F611467303F92AEF649DE58136A6EFCF4A2E090EACCF4A3F4242E` and
plan SHA-256 `DCD93D5A9DE1B0CB4ED21062D730BDED48F4C988D01FE48311B5C78AA6D3F3C9`.
Focused re-review by `spec-corrections-review` covered spec SHA-256
`779F5A2A3EE223192DB34F176C50C39875E9CEEDD2A8F881A6817C3045A9D292` and
plan SHA-256 `C4FE51600303AD9E11917488D00231D6DE1E8290DD1942A84E5691DE6349EB5A`;
it found no remaining high-confidence spec blockers.

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| B1: Debug getter timing and invalid values conflict with legacy pre-settings behavior. | `Core/Utils.lua` checks `accountWide` with Lua truthiness; the new contract requires a boolean. | Tim chose initialization before use and hard errors for invalid values. | Decision recorded; focused re-review PENDING. |
| B2: Identity precedence and missing identity behavior are unspecified. | `Core/Utils.lua` prefers `DisplayName`, otherwise formats `Name`, finally falling back to an IC-specific literal. | Tim chose required registration information and hard errors; any fallback belongs in the addon. | Decision recorded; focused re-review PENDING. |
| N1: Release identity requirements need concrete plan wiring. | MAS Freeze validates the manifest and initialization identity declarations. | None. | Plan corrected; focused re-review PENDING. |
| N2: Number-format comment differs from runtime behavior. | The millions result retains trailing zeros before `m`. | None: behavior preservation is already in scope. | Actual behavior documented; focused re-review PENDING. |
| N3: Nested captures overwrite earlier capture state. | `BeginMessageCapture` overwrites `savedLimiterState`. | None: behavior preservation is already in scope. | Actual behavior documented; focused re-review PENDING. |
| N4: First-publication ID workflow needs verification. | ESOUI has a new-upload route; MAS publication requires a configured positive ESOUI ID before Freeze approval. | Tim chose a manually prepared and uploaded first-release ZIP. | Plan records the choice; the manual release-gate procedure remains a follow-up. |
| N5: Plan omitted the AC2 in-game smoke check. | AC2 requires both offline and in-game verification. | None. | Plan corrected; focused re-review PENDING. |
| R1: The spec and plan still describe settled limiter rules as open. | IC `HandleSpamAndSend` and decisions D2, D10-D12. | None: retain agreed IC behavior. | Source rules and sender attribution clarified; focused re-review found no spec blocker. |
| R2: The picker needs positioning and concurrent-use behavior. | IC picker requires its groups window and asserts when already open. | Tim designated picker API and positioning as technical planning; preserve behavior. | Caller-owned anchor and existing busy assertion preserve IC behavior; focused re-review found no spec blocker. A different visible behavior requires discussion. |
| R3: Timing state, gating and clock need definition. | IC `TimePhase`/`TimeAction` use module-level state and consumer-owned debug gating. | None: shared measurement is in scope, IC settings remain IC-owned. | Independent timing contexts and caller-owned gating are consistent with the spec; focused re-review found no spec blocker. |
| R4: Plan tasks still implement the superseded factory and omit new acceptance criteria. | Current plan tasks and mapping contradicted D2 and AC9-AC11. | None: token registry and global limiter already agreed. | Plan reconciled; independent plan review remains PENDING. |
| R5: Manual first-release path needs equivalent release-gate evidence. | Release checklist requires an ID and Freeze, while first upload creates the ID. | Tim chose manual ZIP and upload for the first release. | Release procedure and evidence remain a release-only follow-up; no gate is bypassed. |

## Approvals and acceptance

- Product discussion agreement: agreed by Tim on 2026-12-19.
- Explicit spec approval: approved by Tim on 2026-12-19.
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding. Record plan approval and GO to code in
the implementation plan. Publication also requires the separate release
approval process.
