# Private library testing: feature specification

Status: ACCEPTED - development complete
TODO item: [TPS001](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-19
Implementation plan: [plan](<002 LibraryTesting - Implementation Plan.md>)

Tim accepted the tester feature as complete on 2026-12-20. The delivered
behavior is described in the [tester README](../../README.md) and the agreed
W1-W17 changes in the [wash-up](<003 LibraryTesting - Post-Implementation Wash-Up.md>).
They supersede conflicting details in the original specification below,
including addon selection, guided tests, optional-library visibility, picker
anchoring and saved-data use. The original scope and criteria are retained as
historical context, not current instructions.

## Overview / proposed changelog text

Original proposal:

- **Private in-game test window.** When this addon is enabled, a reusable
  test window appears at startup, making it obvious that the private test
  suite is enabled without adding test UI to released libraries.
- **Icon and colour picker test.** Open LibTimsUtilities' actual picker using
  synthetic data, exercise its controls, and see the confirm or cancel result.

## Scope and non-goals

- In scope: a separate private addon with a reusable in-game window; an
  initial LibTimsUtilities picker action; focused tests and MAS records.
- Out of scope: publishing the test addon; bundling it with LibTimsUtilities;
  changing InventoryCompanion; changing consumer saved data; replacing other
  addons' own Debug Key suites; implementing tests for unrelated projects.
- Extensibility beyond the first action is a design constraint, not
  authorization to implement a general-purpose test framework.

## User experience and behavior

When the private addon is enabled, a small movable test panel appears at
startup to make its presence obvious, including when LibTimsUtilities is not
loaded. The panel appears after entering the world on login or UI reload, but
not again on later zone changes in the same UI session. It lists available
actions and has a close control; a slash command reopens it without reloading.
Selecting the picker action opens the actual library picker with a synthetic
title, icon and colour. The user can browse, select,
change/reset colour, confirm or cancel. The test window displays the confirmed
icon path and RGBA values, or that the draft was cancelled; it makes no
assertion that an unobserved interaction passed.

The panel appears automatically, but no test action runs automatically. The
test window and picker fixtures are transient and do not write user settings,
inventory, consumer data, or SavedVariables. Panel position resets on reload.
A repeated action cannot silently replace an active picker. If the library is
not loaded or lacks callable `IconPicker.Open` or `IconPicker.IsOpen`, the
panel reports that the picker is unavailable and disables its action.
Presence of these functions is the boundary check, not a version check or a
guarantee that the library works correctly.
The picker starts at the panel's position when opened; it does not follow
subsequent panel movement. Closing the picker reports cancellation even if
the test panel has since been hidden.

## Preservation and compatibility

The test addon is separate from the library and is not included in its package.
The installed library and any other addon retain their existing APIs, Debug Key
suites, settings, and saved data. The scaffold's declared settings and
diagnostics identities are reserved but unused; no saved data, schema or
migration is introduced.
The library remains usable without the test addon.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | The private test panel appears on startup when the addon is enabled, even if the library is unavailable, without automatically running any test action. | Offline missing/incompatible-library checks; approved in-game login/reload with the library enabled and disabled, including unavailable-action observation. |
| AC2 | The panel provides a picker test action and a close control, and a slash command reopens it. | Focused synthetic tests and approved in-game interaction. |
| AC3 | When available, the test opens the real LibTimsUtilities picker and shows the user's actual confirm result or cancellation, including no-colour results. | Stubbed callback tests and approved in-game picker interaction. |
| AC4 | Picker tests use synthetic, transient data and do not mutate consumer settings, inventory or SavedVariables. | Source review and synthetic tests; approved in-game verification. |
| AC5 | The library loads without the private test addon, which is not packaged with it. | Manifest/source review and separately approved library UAT/package checks. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Separate private addon versus test-only UI in the library. | Separate addon to exercise the real picker without adding test UI to the library. | Tim requested the separate addon named TimsPrivateTestSuite. |
| D2 | Centralize all addon tests versus start with libraries. | Start with library UI checks; retain each normal addon's own Debug Key suite. | Tim agreed to start with library projects. |
| D3 | Startup panel versus opening the panel only on demand. | Show the private panel at startup so an accidentally enabled test addon is conspicuous; allow reopening with a slash command. | Tim requested the startup panel and agreed to the slash command on 2026-12-19. |
| D4 | Required library dependency versus optional load ordering. A required dependency prevents the reminder from appearing if the library is disabled. | Keep the library optional and show its unavailability in the panel. | Technical correction to preserve Tim's stated startup-reminder requirement; independently re-reviewed. Later W3 changed unavailable-library presentation. |

## Feasibility notes

`LibTimsUtilities.IconPicker.Open` accepts a positioned anchor, title, optional
synthetic initial values and confirm/cancel callbacks. ESO integration and
actual rendering remain untested. The current library plan previously
specified synthetic consumers without a separate test addon; Tim's request
supersedes that approach for the interactive picker check, without changing
the library's runtime or release gates.

## Independent spec review

Reviewer: independent `private-suite-spec-review` rubber-duck agent.
Initially reviewed spec SHA-256:
`DEF208E820346C851D51B6367E5BCF9CCD60AD95F1180E6377AD76E9F5D53D87`.
Latest re-reviewed spec SHA-256:
`79CCA87E5303E9DAAABD37C8F067BDAD4699506FC22DCE2690AAF1EC76210688`.

- A required library could suppress the startup reminder. The library is now
  optional and its absence is visible, preserving the agreed reminder.
- Spec now distinguishes the unused declared SavedVariables identities from
  actual persisted data; describes activation timing, position reset, and
  picker close/anchor behavior. The plan identifies exact source roots.
- Focused re-review confirmed the reminder correction, incompatible-library
  handling and disabled-library in-game check. It requested an explicit
  definition of the required API. The reviewer verified that correction at
  SHA-256 `D0C6C92F3DDA701528A48D2A29D2E1C540210561FBC502D1580C05165F87ADE2`
  and found no remaining substantive issues.

## Approvals and acceptance

- Product discussion agreement: Tim agreed to the startup panel and slash
  command on 2026-12-19.
- Spec approval: Tim said "go" on 2026-12-19 after the corrected specification
  passed independent review. Earlier he said "no open questions. good. go for
  implementation" before the corrections.
- Feature acceptance: on 2026-12-20 Tim said the test project feature passes
  and is complete. His actual reports and remaining unverified checks are
  recorded in the wash-up; acceptance does not imply they were all performed.
