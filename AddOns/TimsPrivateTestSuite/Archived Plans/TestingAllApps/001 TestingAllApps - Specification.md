# Testing All Apps: feature specification

Status: SUPERSEDED - split into the current Testing Arbitrary Apps feature and separate addon integrations; retained as historical design record
TODO item: [TPS002](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-20
Implementation plan: [provisional plan](<002 TestingAllApps - Implementation Plan.md>)
Review contract: [contract for review testing](../../../../Processes/ReviewTestingContract.md)

Replacement: [Testing Arbitrary Apps specification](../../Current Plans/TestingArbitraryApps/001 TestingArbitraryApps - Specification.md)

## Overview / proposed changelog text

Draft, not implemented:

- **Test multiple addons.** Use the private tester to run an addon's available
  unit and guided tests instead of requiring a separate testing interface for
  each addon. InventoryCompanion is the first intended release-acceptance use.

## Open questions

| ID | Question | Blocking phase and why |
|---|---|---|
| Q6 | What should happen if the selected addon changes, the tester closes, or the UI reloads during a running test? How should cancellation and retry behave? | Spec: determines the observable lifecycle and preservation of an active run. |

## Scope and non-goals

- In scope: add InventoryCompanion integration and an extensible framework for
  future addons, while retaining the existing library tests and supporting
  InventoryCompanion's intended release-acceptance workflow. No other addon
  integrations are required for this feature.
- Each tested addon defines its own tests, questions, behavior and expectations.
  The tester discovers what the selected addon exposes, offers controls to run
  or invoke those items, and displays results; it does not define their contents.
- Each addon stores its guided-test list and UI-trigger definitions at
  `SVROOT.releaseSuite.testEntries`. The tester reads that table in memory;
  locating the addon's SavedVariables root remains to be designed. The unit
  suite is exposed through a dedicated addon method, not a saved definition.
- Run review tests through the tester instead of requiring an addon Debug Key
  binding. An addon may expose a review-only unit suite, reuse its existing
  suite, or compose one from other tests. Update the existing review and
  release guidance to remove the Debug Key requirement while preserving the
  separate release approvals and other safeguards.
- The addon-facing model comprises one unit-test suite, a set of UI triggers
  and a set of guided tests. UI triggers invoke addon-provided UI, such as the
  library's icon picker, and are primarily useful for libraries without their
  own interface. Which triggers and guided tests an addon exposes is its own
  responsibility, not this feature's scope.
- In the contract, a `guidedTestList` is one runnable list with one result;
  each `guidedTest` is a step within it. References below to a runnable guided
  test mean a `guidedTestList`.
- Define and document the shared testing contract explicitly, building on the
  existing [MAS and addon interface](../../../../Processes/AddonInterface.md).
  Addon review must assess whether the addon exposes its unit-test suite and
  either exposes guided tests or explicitly states that it does not need any.
  UI triggers are exposed where applicable. The contract records the agreed
  no-guided-tests statement; review evidence is tracked in the plan.
- Make the review contract document the sole source of truth for all review
  requirements, criteria and required review data, including testing. Update
  all relevant documentation, AI rules and other review-related material to
  point to it; consolidate conflicting or duplicated authoritative guidance
  there rather than maintaining competing definitions. Preserve historical
  records and the separate release process and approval gates.
- This authority applies to what reviews require and record, not to the
  results of an individual review: reviewers continue to record actual test
  rates, observations, findings and decisions in the review document.
- InventoryCompanion's tests include unit tests, guided walkthroughs of new
  features and guided general UAT satisfaction questions. Guided content may
  change between versions. Changes to individual IC test scenarios belong to
  the relevant IC work, such as its TTC wash-up, rather than this feature.
- Out of scope: publishing the tester, conducting a release now, or bypassing
  the separate release process and its approvals.

## User experience and behavior

Use a separate test-addon dropdown to choose which addon's tests to run.
Its choices are loaded addons from the Your Addons list, plus the currently
selected addon even when it is not loaded. Remember the selection across
reloads rather than silently switching away from an unloaded addon. On first
launch, before a selection has been remembered, select LibTimsUtilities.
Loaded means loaded in the current game session, not merely checked for the
next ReloadUI.

The existing addon checkboxes continue to select which addons load on reload;
they are not test-suite navigation controls. The remaining controls,
retry/cancellation behavior and result presentation are to be discussed; the
existing compact guided UI is prior art, not an automatic decision that all
new tests use an identical workflow.

### Proposed main panel

Illustrative layout; checkbox entries are examples, not the complete lists.
The only proposed new control is the test-addon dropdown.

```text
+-----------------------------------------------------------------------+
| Tim's Private Test Suite                            [Minimise]    [X] |
| [x] Keep cursor mode                       Testing [InventoryComp. v] |
+------------------------+------------------------+---------------------+
| YOUR ADDONS            | OTHER ADDONS           | TESTS               |
| [x] InventoryCompanion | [ ] PerfectPixel       | [Unit Tests]        |
| [x] LibTimsUtilities   | [ ] BugCatcher         |   Nothing new       |
| [ ] AutoNomNom         | [ ] Addon Selector     | [Guided Tests]      |
| ...                    | ...                    |   Nothing new       |
|                        |                        |                     |
|                        |                        |                     |
+------------------------+------------------------+---------------------+
| [Select none]                     [ReloadUI]              [Finished] |
+-----------------------------------------------------------------------+
```

The checkboxes still control the addon setup applied by ReloadUI. The tests
area presents only what the selected addon exposes. For example, the library's
Test Picker UI trigger is available when the library is selected, not when IC
is selected as above. Show buttons only for exposed items: the unit suite, and
multiple buttons when the addon exposes multiple guided tests or UI triggers.
The mockup shows one example guided-test button; the actual buttons depend on
the selected addon's suite. The compact guided view is unchanged in this
proposal.

When the selected addon is not loaded, show no test actions and display
`[addon name] not loaded`. When it is loaded but exposes no tests, show no
test actions and display `[addon name] does not expose any tests`. Do not show
results belonging to a different addon in either state.

Beyond the dropdown and addon-specific buttons, no other visible UI changes
are currently proposed. Whether the existing guided controls can present
addon-provided walkthroughs and satisfaction questions remains to be checked.

The user must be able to distinguish an actual pass, failure, interrupted run
and test that did not run. Human observations must not be inferred from
automated results or treated as a pass without an observation.

Guided tests expose ordered steps with addon-declared user actions: Run, Pass
and/or Fail. The addon supplies the step instructions and handles the actions.
A runner-provided callback lets the addon advance the current step without
depending on a particular tester addon. Each step's ID combines its list ID
and step number and is unique within the selected addon for that run.

### Review testing workflow

1. The tester starts a review round with a review ID.
2. The addon exposes one unit suite and any guided-test lists.
3. Each guided list contains steps. The tester calls `TriggerTestStep` when
   each step starts and again if the user selects Run, and offers the step's
   declared actions. The addon calls `advanceTestEntry(stepId)` to advance;
   the step ID must match the current step and includes its list ID.
4. The addon saves one `x/y` result and failure details for the unit suite and
   each guided list, associated with the review ID.
5. On `advanceTestEntry`, the tester shows the next guided step if there is one.
   Otherwise—the unit suite has no steps, or the guided list has finished—it
   reads the addon's SavedVariables in memory and updates its UI with the
   result.
6. For each passing suite or list, the tester asks the addon to update the
   overall release-reader line. UI triggers do not count.

The exact method signatures and active-run interruption behavior remain open.

## Preservation and compatibility

- Preserve the existing LibTimsUtilities testing workflow and tester setup,
  except for selected-addon action visibility, empty-state behavior and
  result-storage ownership changes described here.
- Each tested addon's SavedVariables own its persisted review test results.
  Save one latest `x/y passed` figure for the unit suite and one for each
  guided test run, with a detail line for each failure, including a
  user-entered label or generated text as applicable. These are aggregate
  results, not one per individual check; UI-only triggers need no result.
  Store these summaries under `releaseSuite`, associated with the review ID
  supplied to the addon's test methods. The addon exposes a method accepting
  the review ID for the tester to request an overall `testReports` line in
  the addon's diagnostics: it counts the unit suite and guided tests that have
  passed, not the individual checks within them. UI-only triggers are
  excluded. If a suite or guided test has any failures, the tester does not
  request a new progress line for that run.
  The tester may retain its own selections, UI memories, operational state
  and data needed for its own unit tests, but must not save test results or
  answers in its SavedVariables.
- Treat test results as ephemeral. SavedVariables make the latest run available
  on disk for inspection after ESO persists them, not as a required
  release-review history. A reviewer records any evidence worth retaining
  separately. An addon may choose to keep its own history, but the shared
  release-review workflow requires only the most recent run.
- Retain shared review test data across addon loads and associate each result
  with the supplied review ID. A new run replaces the earlier result for the
  same unit suite or guided test. Preserve unrelated saved data and any
  separately maintained addon history.
- **Behavior that must change:** the tester currently saves the library's
  latest guided report, including automated and human results and notes, in
  `TimsPrivateTestSuite_SavedVariables.guidedReport`. Future library guided
  records must instead be saved in LibTimsUtilities' SavedVariables, without
  changing the existing testing workflow. InventoryCompanion's records must
  likewise be saved in its own SavedVariables.
- Preserve existing data non-destructively. The handling of already-saved
  tester-owned reports, including any migration, remains to be agreed and
  planned before implementation.
- Maintain each addon's ownership of its release suite and diagnostics. The
  agreed addon-owned provider approach is documented in the contract; its
  detailed integration remains to be designed. Each addon must still load and
  run without the tester.
- Protect normal inventory, settings and SavedVariables. Any real-data
  interaction or mutation needs explicit scope, safeguards and approval;
  synthetic fixtures must not mutate live inventory or SavedVariables.
  Recording actual test results in the tested addon's designated
  SavedVariables is separate from using live data as a synthetic fixture.
- InventoryCompanion release acceptance remains subject to the existing
  backup, runtime identity, in-game test and separate approval gates in the
  [release process](../../../../Processes/Release.md).

## Acceptance criteria

These are initial criteria for discussion. Individual addon test scenarios
are owned by their respective addon work.

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | Tim can select a supported addon, discover and run its exposed unit and guided tests, and invoke its exposed UI triggers; unavailable tests are distinguishable from passes. | Offline integration checks using a fixture with a unit suite, multiple guided tests and a trigger; approved in-game observations of selection and invocation. |
| AC2 | InventoryCompanion's exposed unit and guided tests can be run through the tester and their actual results identified. | Offline integration checks and approved in-game observations; IC owns its scenario coverage. |
| AC3 | With LibTimsUtilities selected, its unit suite and guided tests run and show their results, and its picker trigger opens the picker. | Regression tests and approved in-game checks. |
| AC4 | Outcomes distinguish success, failure, interruption and not-run; human feedback is not invented. | Offline result and lifecycle tests; in-game interaction as agreed. |
| AC5 | The existing release-suite result-line format is preserved for the overall summary. Synthetic fixtures do not mutate live inventory, user settings or other live user data; actual test results may be written to the tested addon's SavedVariables without changing unrelated saved fields. Other real-data mutations require explicit scope, safeguards and approval. | Source review, isolated fixture tests checking preservation of unrelated saved fields, the updated release-result reader and separately approved release checks. |
| AC6 | IC and library test results and failure details are persisted in the tested addon's SavedVariables, not the tester's; tester-owned settings and operational data remain usable. | Offline persistence and regression tests, with approved in-game checks. |
| AC7 | The dropdown defaults to LibTimsUtilities on first launch, then retains the selection across reloads. It lists loaded Your Addons entries and the remembered selection, even if unloaded. An unloaded selection and a loaded addon exposing no tests each show the specified message with no test actions or another addon's results. | Offline selection, reload and availability tests; approved in-game checks. |
| AC8 | The shared testing contract is documented, and addon-review guidance checks for an exposed unit suite and either guided tests or an explicit statement that none are needed. | Verify the guidance covers an addon with guided tests, one stating none are needed, and missing unit-suite or guided-test evidence. |
| AC9 | Only exposed test and trigger buttons appear; multiple exposed guided tests or UI triggers each have a button. | Offline UI/discovery checks and approved in-game observation. |
| AC10 | The latest test run is available in the tested addon's SavedVariables for inspection; the shared workflow does not require test-result history. | Offline persistence checks and approved in-game inspection; an addon's optional history remains addon-owned. |
| AC11 | IC and LibTimsUtilities load and operate without the tester installed or enabled; running their review suites without the tester is not required. | Check their manifests for no required tester dependency and exercise addon initialization with tester globals absent offline; confirm both load with the tester disabled in approved in-game checks. |
| AC12 | The review contract is the sole authoritative source for review requirements, criteria and required data. Relevant documentation, AI rules and other review-related material point to it without competing authoritative definitions; actual review evidence remains in the individual review document. | Audit repository review guidance, templates, AI rules and other review-related material; verify references, resolve conflicting or duplicated definitions, and check that historical records and release approval gates remain intact. |
| AC13 | Review unit tests run through the tester; addon review and release guidance no longer require a Debug Key binding or Debug Key test round. A review-only suite is permitted. | Run the exposed suites through the tester in offline integration and approved in-game checks; audit current review and release guidance for obsolete Debug Key requirements. |
| AC14 | The unit suite and each guided test have one latest aggregate result with an `x/y passed` figure and one detail line per failure; rerunning the suite or guided test replaces its previous shared review result. The tester calls an addon method to write a `testReports` line counting passed suites and guided tests, excluding UI-only triggers; a failed run produces no new progress line. An earlier passing line must not cause a failed review round to pass. | Offline persistence and reader tests covering one unit suite and two guided tests progressing through `1/3`, `2/3`, `3/3`; automatic and user-entered failure details; multiple failures; reruns; and rejection of stale passing results after failure. Approved in-game inspection. |
| AC15 | Test and progress methods accept a review ID and associate their saved results with it. Shared results survive addon reloads; a new run replaces the earlier result for that test without changing unrelated data or separate addon-owned history. Results from another review ID are not treated as current. | Isolated persistence tests covering reloads, two review IDs, reruns and unrelated saved fields; verify ESO disk persistence in approved in-game checks. |
| AC16 | Guided steps offer their declared Run, Pass and/or Fail actions. The tester triggers each step on entry and again on Run. The addon receives selected actions and textbox text for Fail, and can request advancement by step ID without depending on a particular tester global. | Offline guided-run tests covering a Fail-only step and a Run/Pass/Fail step, step entry and rerun, action and text delivery, automatic advancement and step identification; approved in-game checks. |
| AC17 | `advanceTestEntry(stepId)` advances only the current guided step, showing the next step when one remains; otherwise it reads the completed unit-suite or guided-list result from addon SavedVariables in memory and updates the UI. The unit suite uses the reserved ID `"unitTests"`. | Offline integration checks for an intermediate guided step, a mismatched step ID, final guided step and unit-suite completion; approved in-game checks. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Integrate InventoryCompanion first or implement all applicable addon integrations in the same delivery. | Provide an extensible framework without adding other integrations now. | Tim agreed IC is the only new integration for this feature; existing library testing remains supported. |
| D2 | Adapt each addon's existing entry points or define a common testing interface. | Define an explicit shared contract; investigate how existing entry points meet it. | Tim agreed to an addon-owned interface. Test-entry definitions are stored in the addon's SavedVariables; detailed method exposure and integration remain to be designed. |
| D3 | Reuse the current compact guided view or extend it for addon-specific scenarios. | Preserve the existing interface where it remains suitable. | PENDING |
| D4 | Use the addon-load checkboxes for navigation or select the test addon separately. | Keep setup and test selection separate. | Tim agreed to a separate dropdown containing loaded Your Addons entries plus the remembered selection even if unloaded; checkboxes remain load selections. He specified the unloaded and no-tests messages above. |
| D5 | Store test records in the tester or the addon under test. | Keep test definitions and records with the addon. | Tim specified addon-owned test records; the tester saves only its own data. The later decision D12 specifies the review result contents. |
| D6 | Specify IC's test scenarios as part of this feature or discover addon-owned suites. | Discover and present each addon's exposed tests and UI triggers. | Tim specified one unit-test suite, a set of UI triggers and a set of guided tests per addon. Individual addon test contents, including IC scenarios, belong to that addon's work. |
| D7 | Leave testing expectations implicit or include them in addon review. | Document the contract and make it reviewable. | Tim specified that addon review checks for an exposed unit suite and either exposed guided tests or a statement that none are needed. He classified Q5's declaration and review-evidence details as implementation questions; see IQ4. |
| D8 | Choose a first-launch selection and how to show available tests. | Default to the library and show only exposed actions. | Tim chose LibTimsUtilities on first launch, buttons only for exposed items, and multiple buttons for multiple guided tests or UI triggers. This resolves Q2. |
| D9 | Retain shared test-result history or treat results as temporary inspection data. | Keep only the latest run for the shared release-review workflow. | Tim specified that SavedVariables provide disk access for inspection; reviewers record any lasting evidence separately. An addon may retain its own history. This resolves Q4. |
| D10 | Distribute review requirements across guidance or make the contract authoritative. | Use the contract as the sole source of truth and align related material with it. | Tim requested that the contract be the sole source of truth for all review data and that documentation, AI rules and anything else point to it. Individual reviews retain their actual evidence. |
| D11 | Require the Debug Key release suite or run review tests through the tester. | Replace the Debug Key requirement with tester-run review tests. | Tim agreed that a separate review-only suite is permitted and that review tests run through the tester instead of requiring a Debug Key. Addons remain able to load and operate without the tester. |
| D12 | Persist every answer and detailed diagnostic field or only the acceptance result. | Keep the latest aggregate pass figure and failure details for the unit suite and each guided test. | Tim specified an `x/y` pass figure and one detail line per failure, such as a user-entered label or generated automatic-test text. Results are per suite or guided run, not per individual check; UI-only triggers need no result. This refines the earlier answer-persistence requirement. |
| D13 | Store result records separately from the release summary or together. | Keep them under the existing `releaseSuite` namespace. | Tim chose the existing namespace and an overall `testReports` line. The later decision D14 defines what it counts. |
| D14 | Count individual checks or completed test actions in the release-reader line. | Count the unit suite and guided tests that passed. | Tim specified `1/3`, `2/3`, then `3/3` for one unit suite and two guided tests; a run with any failure does not produce a new progress line. UI-only triggers do not count. The tester calls an addon-provided method to write the line. |
| D15 | Retain shared review results across addon loads or clear them. | Associate results with a review ID and retain them across reloads. | Tim replaced the earlier load-time clearing decision: test and progress methods accept a review ID, and each new run replaces the previous record for that test. |

## Feasibility notes

- The existing tester directly integrates LibTimsUtilities for its picker, unit
  suite and observed tests. The library provides its own messaging scenarios.
- InventoryCompanion exposes `RunTests` and currently routes its Debug Key to
  `RunTests("copy autocategory")`. It also has feature-acceptance tests and a
  separate TTC guide. Their coverage, lifecycle, side effects and suitability
  for reuse need investigation before a design is agreed.
- The tester's existing library guided report is tester-owned; moving future
  reports to the library is an agreed change. The existing report's transition
  and the exact saved-data contracts remain undecided.

## Independent spec review

Reviewer: independent `testing-apps-spec-review` rubber-duck agent.
Reviewed spec SHA-256:
`5A1106906FAE7219CBC9BBF15E99FB3D02A14ED3F1995D52977611DA6FCEFAE1`.
Reviewed plan SHA-256:
`2A94EFAABF4CCA382B93EE49AD488F87FB171CC996DED88EEB5947EA621E0980`.

- Clarified runtime-loaded selection, addon independence, synthetic-fixture
  safety and measurable acceptance checks. Focused independent re-review by
  `testing-apps-focused-review` passed those corrections at spec SHA-256
  `A4A0DB47B87FCE1D136F85DB099F9189CF27BF80A0ED5822B8642C63DF11E83B`
  and plan SHA-256
  `F0AC54A7C8492F8BD00A072833EE23970FDFC2D41DF21D531FEE249AEEDF1C7D`.
  The re-review requested clearer AC5 wording and a direct independence
  acceptance check. A further focused review by `testing-apps-ac-review`
  examined spec SHA-256
  `8F7B7FDCED04EEE33EC061C9803C152092D350A715C49DC92B1E49E13E985DA6`
  and plan SHA-256
  `8C18E51F504C427D7231F66542AEBF522BEBFB66A83E4E2FE9C849B6FD077EC5`.
  AC5 now explicitly distinguishes live user data from the addon's test-result
  fields, and AC11 specifies tester-absent checks. Its proposed fixture marker
  and universal backup requirement would add unagreed behavior; they are not
  adopted. Focused follow-up confirmed AC5 and withdrew its remaining AC11
  concern after verifying the library's Debug Key binding. The last checked
  spec revision had SHA-256
  `E0DCE087B18204E38C607462B0E90AA97C6D9CF99ED68261EE26CB778525CFB4`.
  Q6 remains open and any resulting requirement changes need focused review.
- The reviewer suggested restoring resolved questions to the open list.
  Rejected: the spec template requires omitting the section when no questions
  are open; decisions remain in the decision register.
- Run interruption, cancellation and switching need a product decision: Q6.
  The existing IC suite and guided tests can interact with live runtime state;
  their safety contracts must be investigated in the implementation plan.
- At review time, exact SavedVariables keys, legacy report handling and the
  addon declaration mechanism remained implementation investigations. The
  declaration mechanism has since been agreed in the contract.
- The later contract-authority requirement and its acceptance criterion have
  not yet received focused independent review. The later replacement of the
  Debug Key requirement, result-content decision, revised AC6 and AC11, and
  new AC13-AC17 and guided-step behavior also need review.

## Approvals and acceptance

- Product discussion agreement: PENDING
- Explicit spec approval: PENDING
- Feature acceptance and actual evidence: PENDING

Spec approval does not authorize implementation. Follow the
[feature development process](../../../../Processes/FeatureDevelopment.md).
