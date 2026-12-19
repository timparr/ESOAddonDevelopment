# Shared utilities and Debug Panel: feature spec

Status: DRAFT - scope agreed; independent review and explicit spec approval pending
Work item: L1, shared utilities and panel
Owner: @Tim-P
Updated: 2026-12-15
Plan: [implementation plan](<002 SharedUtilities - Implementation Plan.md>)
Record: [wash-up](<003 SharedUtilities - Post-Implementation Wash-Up.md>)
Process: [feature development](<../../../../Processes/FeatureDevelopment.md>)

## Overview / proposed changelog text

Draft, not shipped:

- **Reusable addon tools.** A standalone library provides shared utility functions
  and a Debug Panel for participating addons.
- **Your addon's actions.** Each addon supplies buttons, friendly-name dropdown
  actions, information text and callbacks. Warning actions display red information
  and require confirmation. Selecting an entry does not execute it.
- **Independent workspaces.** Each addon retains its own messages, settings,
  walkthrough and test results. Installing the library never runs tests.
- **One switchable panel.** Open one shared panel and select any connected
  addon to access its registered actions and tests without mapping a separate
  Debug Key for each addon.

## Scope and non-goals

Include the existing generic utilities from InventoryCompanion's `Core\Utils.lua`,
not just the panel. Replace copied utilities with isolated library instances when
each consumer's migration is approved.

Include generic panel/window mechanics, bounded current messages, action
registration, eligibility, confirmations and explicit walkthrough presentation.
InventoryCompanion's [panel spec](<../../../InventoryCompanion/Current Plans/DebugPanel/001 DebugPanel - Specification.md>)
remains authoritative for its settled UX and action catalog; do not repeat its
completed R1 review. Review only the reopened dependency/ownership requirements.

InventoryCompanion and AutoNomNom are the initial target consumers. Neither is
required by the library, nor must every consumer implement every optional feature.
AutoNomNom migration is separate from project setup and InventoryCompanion work.

Out of scope: a new universal test framework, automatic repairs, consumer-specific
rules/TTC/food logic, arbitrary scripts, cross-addon settings copying, publication
and forced rewrites of existing test suites.

## User experience and behavior

- Each consumer obtains an instance bound to its addon identity. Existing utility
  names remain available.
- The library presents one shared Debug Panel with a way to select any connected
  addon. Opening it from a participating addon gives access to all connected
  addons, including InventoryCompanion, AutoNomNom and Flobot's Blame Game once
  each has integrated. AutoNomNom and Flobot's Blame Game do not require their
  own mapped Debug Keys to launch their registered tests from this panel.
- The selected addon determines the actions, tests, messages and settings shown;
  actions execute only for that addon and results remain with their owner.
  Opening the panel or selecting an addon never starts a test. Test launching
  remains an explicit action and does not bypass consumer safety or confirmation.
- Debug mode contract: when creating its instance, the consumer supplies
  `getDebugEnabled()` and `setDebugEnabled(enabled)` functions. Code asks the
  instance whether debug is on; the instance always calls the getter rather than
  caching the value, and the panel's debug toggle calls the setter. The consumer
  owns storage, validation and persistence (for example in its own SavedVariables);
  the library never receives or reads the consumer's saved-data table. The
  instance validates at creation that both functions are supplied, the getter
  returns a boolean and the setter is called only with a boolean, and fails
  visibly otherwise.
- Each instance can register fixed buttons and dropdown entries with stable IDs,
  visible text/nice name, information text and a callback. Optional warning metadata
  adds red information, explicit warning text and confirmation.
- Optional eligibility returns an actual reason when unavailable. Recheck it and
  action identity when confirmation completes. Cancellation invokes no mutation.
- Existing native consumer confirmations may be used instead of the library
  confirmation; never prompt twice or bypass the warning requirement.
- The library supplies output/completion callbacks. The consumer owns real work
  and must report asynchronous completion; returning from launch is not completion.
- An existing suite can register as an ordinary action with a results callback.
  Test fixtures, assertions, cleanup and evidence belong to the consumer.
- Walkthroughs expose explicit start/advance/cancel operations and instructions,
  summaries, status and completion. Window operations never advance a test.
- History, window-state persistence and whole-settings snapshot/recovery support
  are optional consumer interfaces. Unsupported capabilities are not presented as
  working controls. InventoryCompanion must supply its full required interfaces.
- The library does not inspect arbitrary consumer globals or invent successful
  recovery. Consumer adapters validate their own saved data, persist it under their
  own installation identity and recover before normal settings consumers run.
- No global interception of `d()`, HUD functions or another addon's output.
  Gameplay messages remain unchanged; explicit diagnostic output routes to the
  correct instance, with compact chat mirroring and no HUD duplication.

## Preservation and compatibility

Preserve utility behavior, including throttling, destination handling and synthetic
capture. All mutable utility state and cached identity must be instance-owned.
Consumers initialize saved settings before debug output; utilities have no direct
panel dependency. Generic callbacks connect modules.

Each addon uses its single release-named installation; consumer state remains
isolated by installation identity.
AutoNomNom's existing utility copy and tests differ from InventoryCompanion's;
reuse is not evidence that migration is already safe.

Publish as a separately versioned ESO library. Consumers declare a tested minimum
version and ESO loads it first. No consumer ships a competing runtime copy.
Library compatibility changes and consumer releases are separately tested/released.
MIT is the confirmed library license. Name availability and publication metadata
must be resolved before release, not guessed during scaffolding.

## Acceptance criteria

| ID | Observable requirement | Verification |
|---|---|---|
| LAC1 | Two differently named synthetic consumers bind utilities without editing library source; cached names and debug flags remain independent. | Lua 5.1 tests. |
| LAC2 | Interleaved messages, throttling, capture, action IDs and active guides remain isolated by consumer within the shared panel. | Two-consumer regressions; in-game smoke checks. |
| LAC3 | Button/dropdown registration renders the supplied text/info; selection does not execute; warning Run confirms once and rechecks eligibility. | Callback-count/cancellation tests; UI observation. |
| LAC4 | Sync and async registered runners publish output and finish only for their own instance; no new test format is required. | Existing-runner adapters and failure/completion tests. |
| LAC5 | Generic guide controls preserve InventoryCompanion's settled start/next/cancel/close/compact behavior and recovery ordering. | Consumer guide regressions and approved UAT. |
| LAC6 | Utility behavior and normal gameplay messages remain compatible; library loads without either consumer. | Existing utility regressions, standalone and two-consumer checks. |
| LAC7 | Required/optional capabilities are explicit; invalid registration/data fails visibly; no arbitrary schema access or global message interception. | Boundary and unavailable-capability tests. |
| LAC9 | Debug mode is read through each consumer's getter on every check and changed only through its setter; a missing or non-function accessor, or a non-boolean getter result, fails visibly; no saved-data table is passed to the library. | Lua 5.1 accessor tests with two consumers, including a getter changing between checks; panel toggle observation. |
| LAC8 | Packaged library/dependency versions and load order work with both consumers independently and together. | Approved release-candidate checks; PENDING until implemented. |
| LAC10 | One panel opened from a participating addon can select each connected addon and explicitly launch its registered tests without a separately mapped Debug Key; actions and results stay with the selected owner. Opening and switching do not run tests. | Multi-consumer registration/selection and callback-isolation tests; in-game observation with connected addons. |

## Options and product decisions

| ID | Alternatives | Agreed direction / evidence |
|---|---|---|
| LD1 | IC-specific panel versus reusable library containing panel and utilities | Tim: "I think its worth doing. Can you set it up?" after discussing separate publication. |
| LD2 | InventoryCompanion-only abstraction versus a real second consumer | Tim identified AutoNomNom as another addon to support. |
| LD3 | Rewrite tests versus register existing runners | Keep the library small; runner registration is sufficient. Proposed detailed API remains subject to plan approval. |
| LD4 | Pass the consumer's SavedVariables table versus a library-held property versus consumer getter/setter | Getter/setter: avoids coupling to the consumer's schema and load timing, and avoids two copies drifting. Tim: "add the debugMode contract to it" (2026-12-14). |
| LD5 | Separate panel/key per addon versus one switchable shared panel | Tim: "the one panel will be switchable / usable by any connected addon (so any in the suite)"; NOM and FBG tests should not need separately mapped keys. |

## Feasibility notes

InventoryCompanion currently loads `Core\Utils.lua` after namespace initialization.
AutoNomNom loads its own `Utils.lua` and `AutoNomNom_UnitTests.lua`; its main module
still owns separate message functions. Do not silently relocate those or run its
tests against live state during setup.

## Independent spec review

Reviewer / reviewed revision: PENDING. New library requirements and reopened IC
dependency/ownership requirements only; unchanged IC panel R1 remains reviewed.

## Approvals and acceptance

- Shared-library direction and project setup: authorized 2026-12-13.
- Explicit spec approval: PENDING.
- Feature acceptance and actual evidence: PENDING.
- Spec approval does not grant plan approval or GO to code.
