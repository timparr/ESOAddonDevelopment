# Private library testing: implementation plan

Status: HISTORICAL - implemented and accepted
TODO item: [TPS001](../../../../Tasks/TODO.md)
Spec: [approved specification](<001 LibraryTesting - Specification.md>)
Spec review: complete; approved SHA-256 `E5CF49F83AF04C85194669C243DE7AAD367EBC14E54CB0DF7DBDEC87B7C37FF9`.
Owner: @Tim-P
Updated: 2026-12-19

The later W1-W17 decisions and implementation in the
[wash-up](<003 LibraryTesting - Post-Implementation Wash-Up.md>) supersede
conflicting details in this original plan, which is retained as a historical
record rather than current instructions.

## Scope Creep Check

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `TimsPrivateTestSuite/main.lua` | Inert addon identity. | Add agreed initialization and action wiring. | Adds explicit in-game test entry points. | Yes: creates private test behavior. |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `TimsPrivateTestSuite/TimsPrivateTestSuite.txt` | Inert addon identity and load list. | Add agreed dependency and runtime files. | None. | No. |
| `Release Profiles/TimsPrivateTestSuite.psd1` | MAS profile for the private addon. | Configure its offline runner and clear the associated unsupported reason. | None. | No. |

No LibTimsUtilities or InventoryCompanion runtime files are implementation targets.
Their source is read-only prior art.

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `TimsPrivateTestSuite/Window.xml` | New | Private harness window, action button and result display. |
| `TimsPrivateTestSuite/LibraryTests.lua` | New | Synthetic LibTimsUtilities picker action and result callbacks. |
| `AddOns/TimsPrivateTestSuite/Tests/HarnessTests.lua` | New | Focused synthetic tests of initialization, action and callback wiring. |
| `AddOns/TimsPrivateTestSuite/Tests/Run-HarnessTests.py` | New | Run isolated Lua 5.1 tests against the selected checkout. |

These are proposed paths, subject to the spec and independent plan review.
`TimsPrivateTestSuite/...` paths refer to the installed Git checkout at
`C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\TimsPrivateTestSuite`;
`AddOns/TimsPrivateTestSuite/Tests/...` paths refer to the MAS repository.
The offline runner loads runtime files directly from the MAS profile's checkout
path and does not copy files or read live saved data.

## Specification review boundary

Independent spec review identified a dependency/reminder mismatch; corrections
are recorded in the spec and focused re-review found no remaining substantive
issues. Tim approved spec SHA-256
`E5CF49F83AF04C85194669C243DE7AAD367EBC14E54CB0DF7DBDEC87B7C37FF9`
on 2026-12-19. Changes from the last content-reviewed revision
`D0C6C92F3DDA701528A48D2A29D2E1C540210561FBC502D1580C05165F87ADE2`
were review-status and approval bookkeeping only.

## Current implementation and prior art

The private checkout currently contains only a manifest and `main.lua`
namespace. `LibTimsUtilities.IconPicker.Open(anchorControl, title, initialIcon,
initialColor, onConfirm, onCancel)` opens the shared picker; `IsOpen` reports
whether it is active. The library's in-game release suite does not exercise
the picker. The library's independent offline picker tests use mocked controls.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Add library-specific test behavior inside the library or use a separate consumer. | Separate private consumer so real ESO controls are exercised without shipping test UI in the library. | Tim requested the separate test addon. |
| D2 | Hard-code all tests into the window or create a general extension API. | Keep library-specific actions in separate private addon files without a general framework. | Proposed for independent plan review; no product decision is needed. |

## SavedVariables changes and migration

No saved data is required for the proposed picker action; fixtures and results
remain in memory. The scaffold's declared MAS identity names do not create
settings or diagnostics. If persistence becomes necessary, return to spec and
assess validation, migration and downgrade protection before implementation.

## Data, compatibility, and failure contracts

Use synthetic values only. Do not write live inventory, consumer settings or
SavedVariables. Declare the library as optional for load ordering so the
reminder still appears when it is missing; visibly disable the picker action
when the library is absent or lacks its required `Open` and `IsOpen` API.
This is validation at the dependent-addon boundary, not a guard for private
addon-owned functions. Never replace an active picker silently.

## New assets

N/A: the initial test uses library-owned ESO artwork and controls.

## Implementation tasks

### Task 1: Implement the agreed private test window and picker action

- Depends on: spec approval, independent plan review and Tim's GO to implement.
- Spec coverage: AC1-AC5.
- Files: the scaffold's `TimsPrivateTestSuite.txt` and `main.lua`, the
  private addon's `Window.xml` and `LibraryTests.lua`, and MAS offline tests
  `Tests/HarnessTests.lua` and `Tests/Run-HarnessTests.py`.
- Manifest execution order: declare `## OptionalDependsOn: LibTimsUtilities`;
  load `main.lua`, `Window.xml`, then `LibraryTests.lua` on separate lines. Register one
  `EVENT_ADD_ON_LOADED` handler `OnAddonLoaded` in `main.lua`; only the matching
  addon event initializes UI handlers, registers `/tptest` and the one-shot
  `OnPlayerActivated` callback, then unregisters. XML creates
  `TimsPrivateTestSuiteWindow` hidden; the first player-activation callback
  shows it and unregisters, so zone changes do not reopen it. Each UI reload
  creates a new session. No test action runs automatically.
- `LibraryTests.lua` must not index the optional library at file load. During
  initialization, check that its picker and required methods exist before
  enabling the button; show `LibTimsUtilities picker unavailable` otherwise.
  Check again at the external-library boundary before invoking an action.
- `TimsPrivateTestSuite.ShowWindow()` shows and raises the private window on
  the slash command; its close control hides it. A window button calls
  `TimsPrivateTestSuite.OpenPickerTest()`. That action
  uses title `Private picker test`, initial icon
  `esoui/art/icons/item_generic_coinbag.dds` and colour `{0.2, 0.6, 1, 1}`,
  the positioned private window
  as anchor, and the library's `IconPicker.Open`. A busy picker produces a
  visible message instead of replacing its current consumer's selection.
- `Window.xml` defines `TimsPrivateTestSuiteWindow` as initially hidden,
  movable, mouse-enabled and clamped to screen, with named `Title`, `Close`,
  `Picker` and `Result` children.
  The picker button is enabled only when the optional dependency exposes the
  required picker API. Initialization and callbacks update the `Result` label;
  start state identifies the test or its unavailability.
- `TimsPrivateTestSuite.OnPickerConfirmed(icon, color)` and
  `TimsPrivateTestSuite.OnPickerCancelled()` live in `LibraryTests.lua`, are
  passed to `IconPicker.Open`, and set the session-only
  `TimsPrivateTestSuite.lastPickerResult` and result label to the returned
  icon/colour or cancellation. A nil returned colour must be
  represented explicitly, not treated as an error. Reopening the window
  retains the last transient result for the current UI session. No fixture
  accesses live inventory, consumer settings or saved variables.
- Keep the action in the separate private `LibraryTests.lua` so more private
  library-action files can be added later; do not require changes to the
  tested library or introduce a speculative public registration framework.
- After adding the `lupa.lua51` offline runner, set the MAS profile's
  `OfflineTestEntryPoint` to
  `AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py` and clear its
  corresponding unsupported reason. The private
  addon's packaging and publishing remain disabled.
- Error handling: report an absent or incompatible library and disable its
  action. Do not silently guard private-addon functions or swallow callback
  or initialization errors. Check `IsOpen()` to avoid interfering with an
  existing picker session.
- Verification: assert manifest dependency and file order; Lua 5.1 stubs
  verify matching-event initialization, one-shot startup panel, no automatic action,
  arguments passed to `IconPicker.Open`, busy handling and confirm/cancel
  result display, valid fixture arguments and a missing/incompatible library.
  Approved in-game checks must observe the real picker,
  rendering, inputs, colour reset and callbacks; stubs cannot establish them.

## Verification and acceptance mapping

| Spec criterion | Task | Planned verification / required evidence | Actual result |
|---|---|---|---|
| AC1 | 1 | Stub addon load and activation with library present, absent and incompatible; check panel appears once and no action runs; approved in-game login/reload with library enabled and disabled. | Offline checks passed; in-game PENDING. |
| AC2 | 1 | Stub slash, close and window handlers and action; approved in-game interaction. | Offline checks passed; in-game PENDING. |
| AC3 | 1 | Stub real API boundary and callbacks; approved in-game selection, colour and cancellation. | Offline checks passed, including actual picker under stubs; in-game PENDING. |
| AC4 | 1 | Inspect data flow and verify fixtures/callbacks under isolated stubs. | Offline checks and independent source review passed; in-game PENDING. |
| AC5 | 1 | Inspect dependency direction and library manifest; approved library-only load and package checks. | PENDING |

## Independent plan review

Reviewer: independent `private-suite-spec-review` rubber-duck agent.
Reviewed plan SHA-256 `22D338A9824CB5E34BF009DF52D8C78A367C3C20041962CDC035695D22189636`.
The reviewer requested concrete UI/callback contracts, show-only slash
behavior, source identity traceability, scope/runner details and concrete
valid fixture values. Focused re-review of corrected plan SHA-256
`A29F389ACB1C8926F61A0E4258BC9B157E30D28C77C6133E8A3F1A225DFBDC18`
found no unresolved blockers.
Manifest and profile changes remain in the no-change-in-scope table because
they retain their existing roles; only their configuration changes.

## Approvals

- Spec approval: Tim said "go" on 2026-12-19 after the corrected specification
  passed independent review; approved spec SHA-256
  `E5CF49F83AF04C85194669C243DE7AAD367EBC14E54CB0DF7DBDEC87B7C37FF9`.
- GO to implement: Tim said "ok lets implement the private test addon" on
  2026-12-19. The plan reviewed after that GO is
  `22D338A9824CB5E34BF009DF52D8C78A367C3C20041962CDC035695D22189636`;
  corrections passed focused independent re-review.

## Implementation record and acceptance

The installed private checkout now has the startup panel, `/tptest`, optional
library checks and the synthetic picker action. The MAS profile identifies
the offline runner. The isolated suite passed 9/9 tests, including integration
with the actual library picker under ESO stubs; Pylance found no Python syntax
errors. The profile validated and produced runtime identity
`ED9CDB8B38EDF4BD76955E6CB361E9FCB08BDEFB0CC8E5CDBFBB019C2117157C`
for the uncommitted source. This is not an in-game result.

Independent `private-suite-code-review` reviewed the uncommitted runtime
identified above, against the approved spec and plan, and found no significant
issues. Later in-game observations and Tim's feature acceptance are recorded
in the wash-up.
InventoryCompanion and library runtime were not changed.
