# LibTimsUtilities shared utilities: implementation plan

Status: ACCEPTED - historical implementation and review record
TODO item: [LIB002, LibTimsUtilities utility library](../../../../Tasks/TODO.md)
Spec: [feature specification](<001 UtilityLibrary - Specification.md>)
Spec review: focused independent re-review complete; approved by Tim on 2026-12-19.
Owner: @Tim-P
Updated: 2026-12-19
Dependent consumer plan: [InventoryCompanion migration](<../../../InventoryCompanion/Archived Plans/LibUtilities/002 LibUtilities - Implementation Plan.md>)

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

Tim accepted the completed feature on 2026-12-20 after the library's in-game
checks and publication. Earlier pending statements below are historical; see
the specification and wash-up for actual acceptance evidence and limitations.

**LIB002 implementation boundary:** Do not change any InventoryCompanion
files in this build. IC source is read-only prior art; its migration belongs
to the separate IC039 feature after the library is published.

## Agreed architecture shape

On 2026-12-19, Tim chose this architecture shape instead of creating an entire
utility instance for each addon:

- Stateless formatting helpers are called directly on the library, without
  creating an addon-specific copy of the utility API. Item-focused interaction
  helpers remain in InventoryCompanion and are outside this library's scope.
- Messaging identifies the calling addon through its registration token and
  uses one global anti-spam limiter across participating addons.
- Debug settings remain consumer-owned. Consumers initialize their settings
  before using them; do not add special load-order guards or silent defaults.

Shared throttling can change behavior when multiple addons send messages, even
while retaining IC's established limiter rules. The technical contracts below
replace the earlier whole-utility-per-consumer draft. Focused independent spec
re-review and independent plan review are recorded below.

## Addon registration and API

Agreed on 2026-12-19:

- An addon registers its friendly name and a function that reads its current
  debug setting. The library requires valid values for these and any other
  required registration information; missing or invalid values fail hard.
  The library retains those details and returns an opaque token.
- The library uses the supplied friendly name without a naming fallback.
  An addon that needs a fallback supplies it before registration.
- The addon passes its token to library calls that need addon context. Direct
  stateless formatting calls do not require one.
- The library calls the getter when debug state is needed; it does not cache or
  own the addon's debug setting. A non-boolean return is a hard error and
  getter failures propagate. Debug-dependent message handling uses the sending
  addon's getter. The global limiter uses library-owned message state.
- Registrations and tokens are in memory, not SavedVariables. Their lifetime is
  the current UI session; addons register again after a UI reload. Future
  metadata is optional and is not part of this feature's required registration.

Proposed public methods and load order are specified in the implementation
tasks. IC adapts its calls only in its separately approved migration.

## Consumer integration testing

Library tests use synthetic consumers that register and call the public API as
addons would. Exercise at least two consumers, including shared anti-spam and
consumer-specific identity and debug behavior, without a separate test addon or
changes to live addon data.

Synthetic consumers cannot prove ESO's actual dependency resolution or addon
load order. Each dependent addon verifies its own dependency and load order;
InventoryCompanion does so during its separately planned migration. The library
does not scan for other addons, and its publication does not depend on IC being
migrated.

## Unit tests

Keep the following test categories distinct:

### Synthetic

Offline Lua 5.1 tests use synthetic consumers, clocks, messages, and ESO API
stubs. Exercise the public API, multiple registrations, shared anti-spam, debug
access, formatting, geometry, markup, timing and picker contracts without
touching live data.

### Live auto tests

The library's in-game Debug Key suite runs automated functional and performance
checks and records the standard release result in its own diagnostics. Use
synthetic inputs where possible; do not mutate consumer settings or live
inventory. The suite runs only when explicitly invoked.

### Live interactive tests

Plan an approved in-game interactive check for picker selection, preview,
confirmation and cancellation using a synthetic consumer. Identify any other
checks requiring a person to observe actual chat or screen alerts. Exact steps,
safety and approval remain pending; do not record unperformed observations as
passes.

## Utility sections

Split utility code into modules by responsibility, as agreed with Tim. The
module list below reflects the expanded scope and the reviewed plan.

### Messages

- Current source: `ShowAlertLarge`, `ShowAlertMedium`, `ShowAlertSmall`,
  `DebugMessage`, `UserMessage`, `UserWarning`, `UserError`,
  `BeginMessageCapture`, and `EndMessageCapture` in
  `InventoryCompanion/Core/Utils.lua`.
- Covers chat and center-screen delivery, debug messages, duplicate and spam
  handling, and synthetic capture.
- To plan: token-based caller identification, shared anti-spam wiring and test
  contracts. Matching messages from different addons count as duplicates under
  IC's existing comparison and timing rules. Retain the existing capture
  behavior; synthetic data is used only when a test runs.

### Formatting

- Current source: `DisplayName`, its `UnCamelCase` helper, `FormatTime`, and
  `FormatBigNumber` in `InventoryCompanion/Core/Utils.lua`.
- Covers addon display names, time, and large-number formatting. Stateless
  helpers will be called directly on the library.
- To plan: exact public contracts, applicable existing output/return-value
  preservation, and focused tests. Registration uses the supplied friendly
  name rather than the old drop-in file's name fallbacks.

### Geometry and markup

- Current source: rectangle `Intersects` and bounded-position `Clamp` in
  `InventoryCompanion/Tracking/PanelLayout.lua`, and `EscapeEsoMarkup` in
  `InventoryCompanion/Tracking/EditPanelAutoCategoryTab.lua`.
- Include the small stateless helpers; specify argument, return and edge-case
  contracts and test them. `EscapeEsoMarkup` currently doubles each pipe.
- IC retains scene detection, panel state, layout policy, `PlaceDisplaced` and
  snapping logic for this feature. Cross-addon panel coordination may be
  considered as a separate future feature, not part of this port.

### Icon and colour picker

- Current source: `InventoryCompanion/Tracking/IconPicker.lua`,
  `IconPicker.xml`, `IconPickerCatalog.lua`, and `IconTextureBounds.lua`.
- Include the reusable picker, icon catalogue and supporting preview behavior.
  Remove reliance on IC-named controls, its groups window, IC button templates
  and its namespace. Preserve the current IC experience at migration unless
  a change is agreed.
- The current picker accepts an initial icon and RGBA colour, confirm and
  optional cancel callbacks, supports category browsing and colour reset, and
  rejects another open while active. It anchors to IC's groups window. The
  shared API requires the caller's anchor control and title, retains the
  busy assertion, and supports multiple consumers using it sequentially. Bring
  any necessary meaningful UX or behavior change back to Tim.
- Plan manifest/XML load order, standalone packaging, the texture-bounds
  generator and data ownership, synthetic tests and approved interactive
  checks, including independent consumer use. IC remains unchanged in LIB002.

### Timing

- Current source: `TimePhase` and the timing mechanics of `TimeAction` in
  `InventoryCompanion/Tracking/AutoCategoryIntegration.lua`.
- Generalize elapsed-time measurement and nested phase recording. Preserve
  timed operation arguments and all return values, including nils, and
  propagate errors. Plan timing state ownership and cleanup after failure so
  subsequent measurements remain valid.
- IC-specific snapshots, thresholds, failure context and report wording remain
  IC-owned. Diagnostic logging stays in IC until the later debug-panel work.
- Plan Lua 5.1 synthetic-clock tests for nesting, multiple consumers, returns
  and errors, plus approved in-game checks. IC migrates its callers in IC039,
  after the shared API is finalized and published.

IC's `Enums.Interaction`, `GetActiveInteraction`, and
`IsItemInteractionActive` remain IC-owned. Their preservation and placement
during migration are tracked in the dependent IC plan.

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| None | The LibTimsUtilities checkout currently has no runtime implementation or manifest. | Add a standalone library runtime and release contract. | Adds the library's first runtime surface. | Yes: creates the public library runtime. |

### No change in scope

No InventoryCompanion files are implementation targets. References to IC
files elsewhere in this plan identify read-only source material, not changes.

### New source files

| # | File | Origin | Intended responsibilities |
|---|---|---|---|
| 1 | `LibTimsUtilities/LibTimsUtilities.txt` | New | Declare library identity, SavedVariables identities required by the approved release contract, bindings, and ordered runtime files. |
| 2 | `LibTimsUtilities/LibTimsUtilities.lua` | New | Define the public library namespace, registration and stable runtime identity. |
| 3 | `LibTimsUtilities/Messages.lua` | Selective port of IC utilities | Messaging, alerts, global limiter and message capture. |
| 4 | `LibTimsUtilities/Formatting.lua` | Selective port of IC utilities and markup helper | Formatting and ESO markup escaping. |
| 5 | `LibTimsUtilities/Geometry.lua` | Selective port of IC panel layout | Small stateless geometry helpers. |
| 6 | `LibTimsUtilities/Timing.lua` | Selective port of IC timing mechanics | Elapsed-time measurement and nested phase recording. |
| 7 | `LibTimsUtilities/IconPicker.lua` | Adaptation of IC picker | Shared icon and colour picker behavior. |
| 8 | `LibTimsUtilities/IconPicker.xml` | Adaptation of IC picker XML | Shared picker controls. |
| 9 | `LibTimsUtilities/IconPickerCatalog.lua` | Adaptation of IC catalogue | Shared icon catalogue. |
| 10 | `LibTimsUtilities/IconTextureBounds.lua` | Adaptation of IC bounds data | Texture bounds for picker previews. |
| 11 | `LibTimsUtilities/Bindings.xml` | New | Register the library's release-suite Debug Key. |
| 12 | `LibTimsUtilities/LibTimsUtilities_UnitTests.lua` | New | Provide the in-game release suite for library-owned behavior; do not inspect or mutate consumer data. |
| 13 | `AddOns/LibTimsUtilities/Tests/LibraryTests.lua` | New | Exercise utility compatibility, boundary validation, and isolation with synthetic consumers. |
| 14 | `AddOns/LibTimsUtilities/Tests/Run-LibraryTests.py` | New | Run the library's focused offline Lua 5.1 suite using the existing MAS `lupa.lua51` convention. |
| 15 | `Release Profiles/LibTimsUtilities.psd1` | New | Configure the library checkout, manifest/runtime identities, diagnostics variable, offline test entry point, and release capabilities after metadata is resolved. |
| 16 | `AddOns/LibTimsUtilities/DevDocs/GenerateIconTextureBounds.py` | Adaptation of IC generator | Generate the library-owned texture bounds without writing to IC. |
| 17 | `AddOns/LibTimsUtilities/Tests/IconTextureBoundsGeneratorTests.py` | Adaptation of IC generator tests | Verify library generator output and path ownership using synthetic inputs. |

The IC generator and its tests remain in IC; the library owns its adapted
generator and tests. The generated library file must identify the library
generator and namespace, not IC.

The selected library name and intended ESOUI title are LibTimsUtilities. Its
first ESOUI ID and version remain to be established through the release
workflow. Do not add a remote or publish during document preparation.

### First ESOUI publication evidence

- ESOUI provides an
  [Upload New Interface/Addon selector](https://www.esoui.com/downloads/upload-update.php).
  The independent [ESOUI uploader project](https://github.com/m00nyONE/esoui-upload)
  documents a manual first upload to obtain an ID.
- MAS profile validation requires a positive ID for an enabled ESOUI publishing
  target, and the [release process](../../../../Processes/Release.md) asks for
  that ID before approval and Freeze. The MAS uploader updates an existing ID.
- Tim chose not to use the release tools for the first release: prepare the
  approved ZIP manually and upload it manually. Record the ID from the new
  listing for subsequent automated operations.
- At release preparation, reconcile this manual route with the release
  checklist, including review, UAT, release approval and verification that the
  uploaded ZIP matches the approved runtime. Establish the required evidence
  and process before executing it; this plan does not authorize an upload.

## Specification review boundary

This feature includes the generic utility port and the selected geometry,
markup and picker features, their tests, and the library's independent release
readiness. InventoryCompanion's
runtime remains unchanged until its dependent feature is approved and the
library is available at its tested minimum version.

## Current implementation and prior art

- `InventoryCompanion/Core/Utils.lua` defines `Enums`, `DisplayName`,
  `ShowAlertLarge`, `ShowAlertMedium`, `ShowAlertSmall`, `DebugMessage`,
  `UserMessage`, `UserError`, `UserWarning`, `BeginMessageCapture`,
  `EndMessageCapture`, `FormatTime`, `FormatBigNumber`, `GetActiveInteraction`,
  and `IsItemInteractionActive`.
- Mutable state currently captured by file locals includes the display-name
  cache, message/spam timestamps and counters, last-message duplicate state,
  captured-message array, optional capture clock, and saved limiter state. Lib
  keeps one shared limiter/capture state and a registry of consumer names and
  getters instead of creating a utility instance for each consumer.
- IC's call sites use the existing `this.Utils` surface. The source also sets
  `addon.Utils.addon = addon`; repository search found no IC call site reading
  that property. The migration plan must preserve it only if independent API
  review establishes it as part of the public consumer contract.
- `InventoryCompanion/Core/Constants.lua` defines
  `defaultsAccount.debugEnabled = false`. The library's debug checks must use a
  supplied getter rather than read that table.
- The current IC manifest lists `Core/Init.lua` followed by `Core/Utils.lua`.
  This plan leaves that sequence unchanged in LIB002.
- MAS's current release profile schema requires `RuntimeIdentity.SettingsName`
  to equal the first manifest SavedVariables identifier, and
  `DiagnosticsSavedVariable` to be a later identifier. Its release suite records
  the standard Debug Key result in that diagnostics table. Packaging checks
  both declared identities, but the result reader checks the diagnostics table,
  not whether a settings table exists in the saved file.
- Freeze checks that the folder and manifest have the release name; the
  manifest title and ordered SavedVariables names match the profile; and the
  init file has exact `Name`, `SettingsName`, and `Version` assignments. Manifest
  `Version` and `AddOnVersion` must agree with the init version.
- The current number formatter returns `"1.00m"` for one million; nested capture
  overwrites the first capture and its saved limiter state. This port preserves
  actual behavior, not a cleanup or corrected formatting interpretation.
- The existing IC offline runner is
  `AddOns/InventoryCompanion/Tests/Run-RuleTests.py` and uses `lupa.lua51`.
  Follow its test-isolation conventions without loading or mutating live
  SavedVariables.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Whole utility instance per consumer versus shared stateless helpers and a messaging-specific interface. | Use direct stateless helpers and shared messaging coordination rather than duplicating the whole utility API. | Tim chose the shared shape on 2026-12-19; independent plan review remains pending. |
| D2 | Pass caller details on each call, return a messaging handle, or register and pass an opaque token. | Register the friendly name and debug getter once per UI session; use the token for context-dependent calls. | Agreed with Tim on 2026-12-19; exact signatures remain pending. |
| D3 | Leave the IC copy in place until the second feature, or edit IC during the library implementation. | Leave IC untouched in LIB002 so the library can be independently tested and published; migrate IC only in IC039. | Agreed sequencing: LIB002 precedes IC039; the library may be published independently. |
| D4 | Declare an unused settings identity under the existing MAS contract, or change shared tooling to support a diagnostics-only library. | Retain the existing contract without creating unused settings; store test results in library-owned diagnostics. | Agreed with Tim on 2026-12-17; no shared-tool change is needed for this decision. |
| D5 | One utility file with logical sections versus separate modules by responsibility. | Split the utility code into modules; refine the grouping for the expanded scope during technical planning. | Tim confirmed on 2026-12-19 that the split had already been agreed; the earlier one-file entry was incorrect. |
| D6 | Treat an invalid debug-getter result as debug-off or fail. | Fail hard on non-boolean results and propagate getter failures; do not add load-order fallbacks. | Tim chose hard errors on 2026-12-19. |
| D7 | Supply fallbacks for missing registration details in the library, or require addons to supply valid information. | Fail hard on missing or invalid required information; any friendly-name fallback belongs in the addon. | Tim chose explicit registration requirements on 2026-12-19; drop-in-file fallback behavior is no longer needed. |
| D8 | Use one anti-spam limiter per addon or one global limiter. | Use one global limiter so messages from participating addons are considered together. | Tim chose global on 2026-12-19; existing IC delivery and capture behavior is retained. |
| D9 | Move item-focused interaction helpers into Lib or leave them with IC. | Keep them in IC and address their placement during the dependent migration. | Agreed with Tim on 2026-12-19; this library port excludes them. |
| D10 | Share the small geometry helpers, markup escaping and picker/catalogue, or keep them in IC. | Include them in LIB002; plan the picker contract. | Tim requested inclusion on 2026-12-19. |
| D11 | Share timing primitives now or defer them with diagnostic logging. | Share elapsed-time and nested-phase recording; keep IC-specific timing context and diagnostics in IC. | Tim agreed on 2026-12-19; the proposed timing API and state ownership need independent plan review. |
| D12 | Compare duplicates per addon or across participating addons. | Compare across addons using IC's existing duplicate comparison and timing rules. | Tim chose cross-addon duplicates on 2026-12-19. |
| D13 | Which addon's debug setting controls a message's debug-dependent handling? | Use the sending addon's registered getter. | Tim confirmed on 2026-12-19. |
| D14 | Add special cross-addon capture isolation for synthetic tests or retain the existing capture behavior. | Retain existing capture behavior; synthetic data is used only when a test runs. | Tim considered this a non-issue on 2026-12-19. |
| D15 | Treat picker API and positioning as product decisions or technical planning. | Preserve existing behavior and plan the technical contract; discuss any necessary meaningful UX or behavior change. | Tim confirmed on 2026-12-19. |
| D16 | Move the larger placement algorithm now or consider cross-addon panel coordination separately. | Keep IC's placement algorithm for this feature; include only the small geometry helpers and consider shared panel coordination as a separate future feature. | Agreed with Tim on 2026-12-19. |
| D17 | Use the release tools for the first release or prepare and upload the ZIP manually. | Prepare the first approved release ZIP manually; Tim uploads it manually. Configure the listing ID for subsequent automated operations. | Tim chose the manual first release on 2026-12-19; the release-gate procedure remains to be worked through. |

## SavedVariables changes and migration

The library feature does not change or migrate any consumer SavedVariables.
The release suite requires a library-owned diagnostics table. The current MAS
contract additionally requires a settings identity in the profile, manifest,
and runtime initialization, but the result reader does not require that a
settings table exists in the saved file. Declare the required settings identity
without creating unused settings; store test results in the library's own
diagnostics, never in a consumer addon.

The current utilities need no library-wide settings. Cross-addon features may
need them in future, but no such settings are introduced here. If actual
library settings or a versioned data schema are proposed, return to spec
discussion and assess validation, migration, and downgrade protection.

## Data, compatibility, and failure contracts

- Validate the registered friendly name as non-empty text and its debug getter
  as a function at the public boundary. Invalid registration tokens fail hard.
  The getter must return a boolean whenever queried.
- Do not add silent fallbacks to an IC identity, saved-data table, or shared
  mutable state.
- Preserve the current utility output/destination and capture semantics.
  Failures from ZOS APIs remain external-boundary behavior; defects in library
  callbacks or internal state fail visibly.
- Keep consumer saved-variable validation and initialization in each consumer.
  The library must not accept, inspect, or persist a consumer namespace or
  SavedVariables table.
- The picker needs its XML, icon catalogue and texture-bounds data. Verify
  sources, generation and packaging during detailed planning; the current
  catalogue references ESO texture paths.

## New assets

| Asset | Source / rights | Registration / packaging | Verification |
|---|---|---|---|
| Picker XML, icon catalogue and texture-bounds data | IC picker sources; bounds are generated | Library-owned files and generator; load order specified in Task 1 | Standalone package, catalogue and approved in-game picker checks |

## Implementation tasks

### Task 1: Create the library runtime and port the utility API

- Depends on: Approved LIB002 specification, completed independent plan review,
  and Tim's GO to implement.
- Spec coverage: AC1-AC4, AC8-AC11.
- Files/methods and affected callers: New `LibTimsUtilities/LibTimsUtilities.txt`,
  `LibTimsUtilities/LibTimsUtilities.lua`, and the utility modules listed
  above. Use IC's sources as read-only material.
- Changes: Define the manifest as an ESO library with explicit version and
  runtime identity. Implement the shared registry, limiter, formatting,
  geometry, picker and timing modules. Preserve IC-derived behavior subject
  to the agreed shared messaging changes. IC remains untouched.
  The manifest must match the profile's title and ordered settings/diagnostics
  identities; the init file must contain the exact `Name`, `SettingsName` and
  `Version` assignments required by `PackageRelease.ps1`. Manifest `Version`
  and encoded `AddOnVersion` must match that runtime version. Declare
  `## APIVersion: 101051` (the current IC manifest's supported API) and
  `## IsLibrary: true`.
- Proposed method contracts for independent review:
  - `RegisterAddon(friendlyName, debugGetter)` validates both arguments,
    stores only these values in a memory-only registry, and returns an opaque
    token. Context-dependent methods reject missing, foreign or invalid tokens.
    No addon namespace or saved-variable table crosses the boundary.
    Names are display labels, not unique identifiers: separate registrations
    may use the same name and receive separate tokens.
  - `DisplayName(token)` returns the supplied friendly name unchanged. IC's
    later migration can register its existing `DisplayName`, `Inventory
    Companion`, preserving the existing prefix and settings-panel name.
  - `DebugMessage(token, message, alert)`, `UserMessage(token, message,
    alert)`, `UserError(token, message, alert)` and `UserWarning(token, message,
    alert, restrictDestinations)` use the calling token's name and getter.
    They share one limiter and preserve the specified IC routing, duplicate,
    burst and capture rules. `ShowAlertLarge/Medium/Small(message)` are direct
    stateless screen-alert helpers. `BeginMessageCapture(clockMs)` and
    `EndMessageCapture()` retain IC's optional clock and state behavior.
  - Expose `FormatTime`, `FormatBigNumber`, `UnCamelCase`,
    `EscapeEsoMarkup`, `Intersects(a, b, padding)` and
    `Clamp(value, size, maximum)` directly. Preserve the existing source
    return values, including the additional `gsub` result where applicable,
    and fail on invalid required inputs rather than inventing defaults.
    `FormatBigNumber` retains its existing `"0"` result for nil or false.
    `Intersects` requires rectangles with numeric `x`, `y`, `width` and
    `height`, and numeric padding; `Clamp` requires three numbers. Preserve
    IC's intersection and clamping formulas.
  - `CreateTimer(clockMs)` creates an independent timing context; an omitted
    clock uses `GetGameTimeMilliseconds`, while a supplied function supports
    deterministic tests. Context methods `TimeAction(name, operation, ...)`
    and `TimePhase(name, operation, ...)` record elapsed and nested phases,
    forward all arguments and return values including nils, restore phase
    depth and active action state on every error path, and rethrow errors.
    Pack arguments in a closure when using Lua 5.1 `xpcall`. A nested
    `TimeAction` in the same context becomes
    a phase. `GetLastTiming()` returns the latest action record, or nil before
    any action: its name, start time, elapsed milliseconds, and ordered
    phases with names, depths and elapsed milliseconds. An action or phase
    interrupted by an error has no elapsed value; the error is rethrown, not
    converted to success.
    With no active action, `TimePhase` runs the operation without recording,
    as IC does. The calling addon decides whether to invoke timing based on
    its settings and must gate before gathering snapshots. History, thresholds,
    failure context, next-frame checks and reports remain IC-owned; the action
    start time lets the consumer calculate its next-frame elapsed time.
  - `IconPicker.Open(anchorControl, title, initialIcon, initialColor,
    onConfirm, onCancel)` uses the supplied control's position and title;
    anchors the picker's top-left to the supplied control's top-left, and
    requires a valid positioned control and non-empty title without a library
    default; invalid or missing anchors fail before activating the picker.
    It retains IC's input validation, single-active-picker assertion,
    selection, colour and     callback behavior, and uses library-owned XML and
    data. A positioned hidden control is acceptable. `IsOpen()` lets consumers
    check availability; `GetIcons()`, `SetSummaryTexture(control, path)`,
    `Confirm()` and `Cancel()` preserve their source contracts. Wire both
    cancel buttons and window hide to cancellation, the reset button to colour
    reset, and the colour button to ESO's colour dialog. No IC control or
    template is required.
- Caller wiring and execution order: The manifest loads `LibTimsUtilities.lua`,
  `Messages.lua`, `Formatting.lua`, `Geometry.lua`, `Timing.lua`,
  `IconPickerCatalog.lua`, `IconTextureBounds.lua`, `IconPicker.xml`,
  `IconPicker.lua`, `LibTimsUtilities_UnitTests.lua`, then `Bindings.xml`.
  The catalogue and bounds populate the library namespace before picker Lua
  reads them, and XML creates the window and virtual templates first.
  Replace `InventoryCompanion_IconPickerWindow`,
  `InventoryCompanion_IconPickerIconButton_Template`,
  `InventoryCompanion_IconPickerCategoryButton_Template` and
  `InventoryCompanion_IconPickerHeading_Template` with corresponding
  `LibTimsUtilities_` names; likewise rename the generated heading, icon and
  category control prefixes. Define a library-owned equivalent of
  `InventoryCompanion_EditorActionButton` in the picker XML with the same
  appearance, and remove all IC namespace and control references.
  The library generator produces `IconTextureBounds.lua` in the library
  checkout, and its own tests use temporary synthetic inputs and outputs.
  The
  offline tests are not in the runtime manifest, and loading the in-game suite
  file does not run it. No consumer binding is added in this task; verify the
  exact order with standalone-load tests.
- State and data flow: Registry, limiter and capture state are library-owned;
  timer contexts are independent. Consumer debug settings and all consumer
  saved data remain consumer-owned.
- Preservation/error handling: The supplied friendly name is used as-is;
  invalid registration, tokens or required data fail visibly. Callback and
  timing errors propagate, with timing state cleaned before rethrowing.
- Verification: Focused Lua 5.1 tests cover every contract, including two
  registered consumers sharing duplicate and burst state. Stub the external
  chat and alert APIs outside capture to check each sender's exact prefix and
  debug handling without changing IC's capture entry shape. Test missing and
  invalid picker anchors, hide-driven cancellation, and a caught nested timing
  error followed by a successful phase at the correct depth.

### Task 2: Add isolated offline and in-game library tests

- Depends on: Task 1.
- Spec coverage: AC1-AC5, AC8-AC11.
- Files/methods and affected callers: New
  `AddOns/LibTimsUtilities/Tests/LibraryTests.lua`,
  `AddOns/LibTimsUtilities/Tests/Run-LibraryTests.py`,
  `LibTimsUtilities/Bindings.xml`, and
  `LibTimsUtilities/LibTimsUtilities_UnitTests.lua`.
- Changes: Exercise two synthetic consumers, changed and invalid debug values,
  global duplicate and burst handling, capture, formatting, geometry, markup,
  picker and timing. Provide the addon-interface Debug Key suite and persist
  only its result in the library diagnostics table.
- Method contracts:
  - Create the offline runner to execute the library source under Lua 5.1
    stubs; it must not resolve or modify live SavedVariables.
  - Create the in-game release suite using isolated synthetic inputs and the
    standard `timestamp | version | result` report contract. Include at least
    one functional test and a bounded performance test: 1,000 `FormatTime`
    calls must finish within 100 ms using `GetGameTimeMilliseconds`. ESOUI
    documents that this clock advances during a frame, unlike
    `GetFrameTimeMilliseconds`:
    [clock discussion](https://www.esoui.com/forums/archive/index.php/t-6951.html).
    Treat an unperformed or over-limit check as a failure, not a pass.
- Caller wiring and execution order: ESO's registered Debug Key invokes only
  the library-owned release suite. Library load alone invokes neither suite
  nor consumer code.
- State and data flow: Test fixtures remain synthetic; persistent output is
  limited to the common release result in the designated diagnostics table.
- Preservation/error handling: Fail any incomplete or malformed test result;
  do not record a success-shaped fallback.
- Verification: Run the focused offline test command and the in-game suite
  only at the later approved release UAT gate.

### Task 3: Configure, package, and publish LibTimsUtilities

- Depends on: Tasks 1-2, independent review, an agreed manual-release
  procedure, and separate release approval.
- Spec coverage: AC5-AC7.
- Files/methods and affected callers: `Release Profiles/LibTimsUtilities.psd1`,
  library manifest, publishing source documents in the Lib checkout, and
  library-specific release review/package records.
- Changes: Configure the Lib checkout and supported capabilities and agree the
  release version. Prepare the approved ZIP manually for Tim to upload; record
  the resulting listing ID for subsequent automated operations. Work through
  the manual release procedure and evidence against the release gates before
  executing this task. Publish the library before any consumer requires its
  minimum version.
- Method contracts: Reconcile the manual first-release procedure with the
  Release process; do not invent a version, ESOUI ID, remote, or publication
  metadata.
- Caller wiring and execution order: Library package/publication completes
  before IC039 declares a published minimum dependency.
- State and data flow: No consumer SavedVariables are read or changed. Back up
  only the library's own declared SavedVariables if required by the approved
  release procedure.
- Preservation/error handling: A failed profile/package/release check blocks
  publication; do not bypass the normal release approval gate.
- Verification: Focused library tests, profile/package validation, actual
  release-suite result and publication acceptance evidence.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1 | 1-2 | Manifest/package check and approved in-game library-only load | Library loads without a consumer and performs no automatic work. | PENDING |
| AC2 | 1-2 | `python .\AddOns\LibTimsUtilities\Tests\Run-LibraryTests.py` and approved in-game smoke checks | Public utility methods preserve established behavior under Lua 5.1 and actual in-game observations are recorded. | Offline 23/23 passed; in-game PENDING. |
| AC3 | 1-2 | Library offline runner | Two consumers share duplicate and burst state; invalid registrations and tokens fail. | Offline checks passed; independently reviewed. |
| AC4 | 1-2 | Library offline runner | Getter is called on each debug check; invalid values fail visibly. | Offline checks passed; independently reviewed. |
| AC5 | 2-3 | In-game Debug Key suite and result reader | Exact release result line persisted under the library diagnostics identity. | PENDING |
| AC6 | 3 | MAS profile and package validation | Profile, manifest, runtime identity and package agree. | Profile and runtime identity validated; package PENDING. |
| AC7 | 3 | Approved Release workflow | ESOUI accepts the intended library package/version. | PENDING |
| AC8 | 1-3 | Review of exact diff | No InventoryCompanion files are changed by LIB002. | IC retains its pre-existing `Core/Init.lua` modification; independently reviewed. |
| AC9 | 1-2 | Focused Lua 5.1 geometry and markup tests | Source-compatible outputs, required inputs and edge cases are verified. | Offline checks passed; independently reviewed. |
| AC10 | 1-2 | Synthetic consumer tests and approved in-game picker checks | Library-owned picker and catalogue work without IC and preserve selection and callbacks. | Offline checks passed; in-game PENDING. |
| AC11 | 1-2 | Controlled-clock Lua 5.1 tests and approved in-game checks | Nested timings, nil-containing arguments/returns and error cleanup are verified. | Offline checks passed; in-game PENDING. |

Offline checks do not prove ESO manifest loading, SavedVariables persistence,
or ESOUI acceptance. Library publication requires its own release GO. Do not
start IC039 until the library has been published and its tested minimum version
is available.

## Independent plan review

Reviewer: independent `lib-plan-review` rubber-duck agent.
Reviewed plan SHA-256: `326F913C21BAF5508CAC55D7808A46B00F6BE297D2E54BFF580E9D08E90E509F`.
Reviewed spec SHA-256: `E616D8D0D88FC95750BF6E31A341F0A822088DF2B2FC32362C891FBC048BFA47`.
The reviewer inspected live IC sources as read-only prior art. The same
independent reviewer re-reviewed the corrected plan, SHA-256
`3FFBFB44888549667459A24723400D7DD943ECC873069348CDE4B708E0745ED4`,
and found no actionable implementation blockers. The re-review identified a
missing API-version declaration; Task 1 now specifies it and `IsLibrary`.

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| Display-name method and prefix verification were underspecified. | IC `Core/Utils.lua` and `Core/Settings.lua`; its `Core/Init.lua` already supplies `Inventory Companion`. | None: the supplied name is already agreed to be verbatim. | Specify `DisplayName(token)` and test actual output; no change to IC's existing prefix is required. Re-reviewed. |
| Capture cannot directly show sender or prefix. | IC capture entries contain chat, HUD and optional suppression, not prefix. | None. | Preserve capture shape and verify actual output with stubbed chat/alert APIs. Re-reviewed. |
| Timing cleanup after a caught nested error needs an explicit contract. | IC `TimePhase` restores depth only after a successful operation; Lua 5.1 `xpcall` takes no forwarded arguments. | None. | Require restoration on every error path, packed arguments, and a caught-error regression. Re-reviewed. |
| Picker dependencies, XML names and anchor failure need exact wiring. | IC picker reads its window, catalogue and bounds at load; XML inherits an IC-owned button. | None: picker title and caller-provided anchor were agreed in the plan. | Specify load order, names, equivalent button, anchor validation and hide-cancellation tests. Re-reviewed. |
| Bounds generator ownership and geometry input contracts need detail. | IC generator emits its own namespace; geometry formulas require numeric inputs. | None. | Library owns an adapted generator and tests; exact geometry input/formula contracts recorded. Re-reviewed. |
| Reviewer suggested rejecting duplicate registrations. | The API identifies registrations by opaque tokens; names are display labels, and repeated registration alone does not send messages or increment the limiter. | None. | Do not invent a name-uniqueness restriction; clarify distinct tokens. Re-reviewed. |
| Reviewer suggested replacing the in-game performance clock. | ESOUI's clock discussion distinguishes continuously advancing `GetGameTimeMilliseconds` from frame-snapshot `GetFrameTimeMilliseconds`; MAS requires an in-game bounded performance test. | None. | Retain the specified in-game clock and threshold; do not treat an offline measurement as its substitute. Re-reviewed. |
| Reviewer requested confirmation of title, debug getter and public display name. | The approved spec and plan already agree a title parameter, boolean debug getter, verbatim registered names and preservation of IC behavior. | None. | Record concrete contracts; no new product change or separate approval is needed. Re-reviewed. |
| Manifest API version was omitted. | IC manifest declares `101051`; standalone libraries identify themselves with `IsLibrary`. | None. | Added both manifest declarations to Task 1. |

## Approvals

- Explicit spec approval: approved by Tim on 2026-12-19.
- Plan approval and GO to implement: Tim approved the plan and requested implementation after review on 2026-12-19; review findings and gates must be resolved first.
- Separate release approval: PENDING

## Implementation record and deviations

- Added the standalone manifest and utility modules, picker and library-owned
  data, Debug Key suite, offline tests, generator, and MAS profile. IC retains
  its pre-existing `Core/Init.lua` modification.
- The checkout uses identity `0.1.0`, agreed by Tim as the first-release
  candidate on 2026-12-19. Publication remains subject to release approval.
- Lua 5.1 offline suite: 23/23 passed. Generator tests: 4/4 passed. Pylance
  reported no syntax errors in the three Python files. Manifest entries exist,
  both XML files parse, and MAS profile/runtime identity validation passed.
- Independent code review is complete. In-game UAT, acceptance and publication
  remain pending. Offline checks do not substitute for actual ESO observations.

## Independent code review and verification

- Reviewer: independent `lib-implementation-review` code-review agent.
  Reviewed provisional `0.1.0` manifest SHA-256:
  `692E849106880A1E2D01846E8BD49B5C683ACB32E45B1C4C12E5CEDCAAE1EDD2`.
  Initial manifest-listed runtime composite SHA-256:
  `204076F20C6E56C2144696B16009B8DD701AD8452D7B376EDF49B117455767B2`.
  The composite hashes sorted `filename|SHA256` lines joined with LF, with
  no trailing LF.
- Malformed diagnostics could prevent the Debug Key suite from initializing,
  and malformed test results were retained. Confirmed and fixed by reporting
  and replacing only each invalid value; unrelated diagnostics are preserved.
- An operation error could be masked by a second clock error. A first fix
  reported the clock failure, but focused re-review found that formatting or
  reporting that error could itself mask the operation error. Confirmed and
  corrected by not calling the clock again after operation failure, retaining
  the unfinished action record without elapsed time, and rethrowing the
  original error after cleanup.
- A later re-review found that a failed final clock call left a stale previous
  action as the latest record. The added regression reproduced it (22/23);
  the current record is now retained before the final clock call, whose error
  propagates and leaves the current record unfinished.
- Regression tests reproduced both findings before correction (21/23); after
  correction, the Lua 5.1 suite passed 23/23 and generator tests passed 4/4.
  Corrected runtime composite:
  `83FC9FD4052D187496680E09BC404ACB6E0FF30A46A4CA35FEE4BC6BAEDDA99C`.
- Focused independent re-review of the final corrections found no significant
  issues. In-game behavior, persistence, package checks and publication are
  unverified.

## Acceptance and handoff

- Approved in-game test scope: PENDING
- Actual Tim-reported results: PENDING
- Explicit feature acceptance: PENDING
- Library publication evidence: PENDING
- Commit/merge authorization and outcome: PENDING
- Release: separate process and approval; not authorized by feature approval.
