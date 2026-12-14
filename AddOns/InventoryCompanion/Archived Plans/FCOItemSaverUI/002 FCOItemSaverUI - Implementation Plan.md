# FCO ItemSaver UI: implementation plan

Status: ACCEPTED; historical implementation record, archived 2026-11-28.
TODO item: User-initiated work; no matching numbered item found in the [master TODO](../../../../Tasks/TODO.md)\
Spec: [FCO ItemSaver UI specification](<001 FCOItemSaverUI - Specification.md>), approved 2026-11-26\
Owner: PENDING\
Updated: 2026-11-28

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
The retained spec describes delivered product behavior. Implementation, review
and acceptance results follow; original task instructions are historical.

## Spec review

Independent reviewer: rubber-duck agent `spec-review`; read-only review of the
uncommitted spec and provisional plan at HEAD `df78101732d2ae97b73a148615131e0357079edc`.
Reviewed spec SHA-256:
`AFA196AABD402F1F53864843D904528EAE4556D501DD4554A4154BC7B927AB81`.
Findings were discussed and Tim approved the spec and coding on 2026-11-26.
The current LIVE schema has no marker groups, so no migration decision is
needed for pre-existing cross-side marker duplicates.

Review also identified known implementation work: reset-button detection and
reset must include marker overrides; the last-marker deletion must remove the
condition object; the mutation path must refresh AutoCategory and tracker
matching. These are addressed below, not new product questions.

## Current implementation and prior art

- `Tracking\ItemDatabase.lua`: `GetRuntimeRules` combines built-in baselines
  and profile overrides; `CheckMarkerConditions` validates dense positive-ID
  arrays and requires at least one marker; `UpdateRulePatterns`,
  `HasResettableRuleOverrides`, `ResetRule`, `CaptureEditorState` and
  `RestoreEditorState` provide adjacent mutation/reset/undo patterns.
- `Tracking\EditPanelGroupsTab.lua` and `.xml`: `PopulateSingleGroupPane`
  renders pattern rows in include/exclude sections; `RefreshGroupsEditor`,
  the group selection handlers and effective-hidden handler govern refresh and
  editor lifetime. The existing pattern rows use toggle and delete controls.
- `Core\FCOItemSaver.lua`: `IsReady`, `IsMarkerIdAvailable` and
  `GetAvailabilitySignature` provide external-boundary checks. The existing
  adapter exposes no general marker name/icon lookup. `TurnOff` currently
  tombstones built-in groups with marker conditions; AC15 changes that path.
  Legacy FCO baselines are registered temporarily for migration and removed
  by `PrepareSavedVariables`; migrated FCO groups are ordinary custom groups.
- `Tracking\AutoCategoryIntegration.lua`: `OnRuleMutation("patterns", key)`
  schedules rule-match reconciliation. `Tracking\ItemTrackerPanel.lua`
  polls marker availability and refreshes the group editor on changes.
- `Tracking\EditPanelAutoCategoryTab.lua` uses `ZO_ComboBox`; inline texture
  markup is used elsewhere in the addon but has not been verified in this
  dropdown. `Project\Tests\GroupEditorTests.lua` supplies headless editor
  controls and existing group/reset/undo tests.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| T1 | Reuse the schema-15 include/exclude arrays or introduce a new UI-specific saved representation. | Reuse existing arrays and keep draft rows in UI memory. | Agreed; no new saved fields. |
| T2 | Refresh every dropdown after each edit or rebuild options when opened. | Rebuild options when needed, provided ESO supports it and selected rows stay correct. | Rebuild on editor refresh; in-game rendering remains unverified. |
| T3 | Use the existing group-change mechanisms or change their behavior for markers. | Call the existing mechanisms; verify they handle marker edits without changing how they work. | Agreed; use the existing pattern mutation notification. |

## SavedVariables changes and migration

**Assessment: verified offline against the prior schema-15 reader.** The
proposed UI writes the existing profile-owned `trackedRules[groupKey]`
`markerConditions = { include = { ... }, exclude = { ... } }` contract; a
missing condition represents no marker rules. The draft row is never persisted.
No new field or schema bump is required.

Schema 15 is already the DEV runtime version. The actual prior DEV reader at
commit `df78101732d2ae97b73a148615131e0357079edc` accepts and preserves marker
conditions in synthetic built-in and custom account/character profiles. The
actual release schema-11 reader rejects schema-15 data before modification.

The installed release copy inspected on 2026-11-26 reports version 1.8.1 and
schema 11; DEV reports schema 15. Verify the current LIVE baseline at test
time. Focus migration acceptance on the current LIVE schema, not intermediate
DEV schemas. AC16 requires both offline migration coverage and in-game UAT:
identify and verify a pre-spike backup from the LIVE schema, then restore it
into DEV for the test. Verify its saved-variable global and schema, and follow
the release checklist's backup, logout, restore, verification and recovery
safeguards. Do not modify the LIVE saved variables; synthetic tests alone do
not satisfy this criterion.

## Data, compatibility, and failure contracts

- Use the active account-wide or character profile through existing rule
  accessors; preserve unrelated rules, display data, patterns, AutoCategory
  settings and inactive groups during editor operations.
- Validate the complete candidate marker lists before mutating saved state;
  enforce positive IDs and the existing dense-array contract. Remove the
  condition when its last ID is removed. Display existing cross-side marker
  duplicates without changing saved rules merely by loading or displaying them.
- Treat FCO APIs/settings and saved data as external boundaries. Report
  malformed or unavailable external data through existing user-facing error
  mechanisms. Internal contracts fail fast; do not silently substitute marker
  data or persist invalid placeholders.
- Preserve the existing editor undo snapshot/restore and profile isolation.
  Draft state is transient and must not enter saved data or undo snapshots.
- Migration/rollback: no migration planned pending the assessment above.
  Turn Off must continue to preflight all affected profiles and retained
  backups before applying cleanup.

## Implementation tasks

### Task 1: Verify FCO marker metadata and dropdown feasibility

- Depends on: None. Spec coverage: AC3, AC8, AC9, AC14.
- Files/methods and affected callers: inspect `Core\FCOItemSaver.lua`
  `IsReady`, `IsMarkerIdAvailable`, `GetAvailabilitySignature`; inspect the
  FCO dependency's actual metadata and `ZO_ComboBox` behavior. Existing
  dropdown prior art is `Tracking\EditPanelAutoCategoryTab.lua`.
- Changes: establish which supported FCO fields/APIs provide enabled IDs,
  user-visible names and current textures, including custom markers. Verify
  in-game whether list entries and selected text render icons. Propose a
  small adapter method, `FCOItemSaver.GetAvailableMarkerChoices()`, only after
  the external contract is known.
- Method contract: proposed `GetAvailableMarkerChoices()` returns validated
  `{ id, name, icon }` choices from FCO; IDs must pass
  `IsMarkerIdAvailable`. Its unavailable/malformed-data reporting and
  presentation limitations are investigated in this task, not silently guessed.
  Discuss product-visible limitations before changing the preferred design.
- Caller wiring and execution order: editor obtains choices only while
  integration is enabled and FCO is ready, and rechecks on selection;
  availability changes invalidate or rebuild displayed choices.
- State and data flow: FCO owns marker metadata; the adapter translates it
  for the editor without saving names or textures.
- Preservation/error handling: no runtime or saved-data changes in the
  investigation; report external API limitations.
- Verification: isolated adapter tests for enabled/disabled/custom markers and
  malformed metadata; in-game dropdown and custom-icon rendering.

### Task 2: Marker rule mutation and reset

- Depends on: Task 1's availability contract for UI calls.
  Spec coverage: AC1, AC4, AC5, AC7, AC11, AC12, AC13.
- Files/methods and affected callers: `Tracking\ItemDatabase.lua`
  `CheckMarkerConditions`, `UpdateRulePatterns`, `HasResettableRuleOverrides`,
  `ResetRule`, `GetRuntimeRules`; `Tracking\AutoCategoryIntegration.lua`
  `OnRuleMutation`; `Tracking\ItemTrackerPanel.lua` marker polling.
- Changes: propose `UpdateRuleMarkerConditions(ruleName, conditions)` in
  `Tracking\ItemDatabase.lua`. Validate and copy a complete candidate before
  changing the active profile; a nil condition removes the marker field.
  Preserve other rule properties, prune empty built-in overrides, invalidate
  the rule cache and call the existing group-change mechanisms. Do not rewrite
  matching or change the behavior of those mechanisms. Verify they handle
  marker edits; stop for discussion if they do not. Add marker overrides to
  reset detection and reset; update the reset confirmation text in
  `Tracking\EditPanelGroupsTab.lua`.
- Method contracts: `UpdateRuleMarkerConditions` takes a rule key and either
  valid include/exclude arrays or nil, asserts internal contract violations,
  writes only the intended marker field and follows the matching-rule
  notification path. `HasResettableRuleOverrides` recognizes marker-only
  overrides; `ResetRule` clears them with name/pattern overrides while
  preserving display settings.
- Caller wiring and execution order: editor callbacks construct the complete
  candidate, validate, call the mutation method, then refresh editor, tracker,
  event registration and marker polling as required; AutoCategory receives a
  matching-rule mutation after cache invalidation. `DoResetGroup` retains its
  confirmation and calls the updated reset path.
- State and data flow: the active profile owns marker IDs; built-ins use their
  existing override entry. Editor undo continues to use the existing
  `CaptureEditorState`/`RestoreEditorState` tracked-rules snapshot.
- Preservation/error handling: invalid candidates do not partially mutate
  data; preserve other rules and display fields. Last-marker deletion removes
  the field rather than writing empty lists. Turn Off cleanup is Task 4.
- Verification: `Project\Tests\GroupEditorTests.lua`,
  `Project\Tests\FCOItemSaverTests.lua` and `Core\RuleTests.lua` cover
  replacement, cross-side movement, last deletion, built-in reset,
  matching/exclusions, undo and unrelated-data preservation.

### Task 3: Group editor marker rows and lifecycle

- Depends on: Tasks 1 and 2. Spec coverage: AC1-AC4,
  AC6-AC11, AC13, AC14, AC17, AC18.
- Files/methods and affected callers: `Tracking\EditPanelGroupsTab.xml`
  defines the button and row controls; `Tracking\EditPanelGroupsTab.lua`
  `PopulateSingleGroupPane`, `GetSortedGroupNames`, `PopulateGroupListPane`,
  `RefreshGroupsEditor`, selection handlers and `OnEffectivelyHidden` render
  and manage them. Existing XML loads before Lua in
  `InventoryCompanion_DEV.txt`; no new manifest entry is expected.
- Changes: render marker and pattern rows in the spec's section/order, with
  existing include/exclude status and action controls; create a temporary
  unselected row without writing the profile. Use the existing marker icon
  rather than a separate marker colour. Update button visibility/enablement
  for off, suspended and unavailable states; preserve the Miscellaneous
  special case and filtering of inactive groups.
- Method contracts: proposed local `PopulateMarkerRow` binds a stable marker
  ID and side, displays the verified FCO metadata, and sends selection,
  toggle and deletion through Task 2. A local draft-row owner tracks the
  selected group/profile, survives redraws and is cleared on group/editor
  departure. The draft supports toggle and delete without saving.
- Caller wiring and execution order: add click creates draft; dropdown
  selection rechecks availability, moves an existing selected marker and
  commits one candidate; toggle/delete commit once. Refresh rebuilds visible
  rows and editor chrome without overwriting unsaved pattern text; selection,
  profile switches, undo and window hiding handle draft state consistently with
  the agreed lifecycle. Integration state/availability refreshes use existing
  FCO and tracker callbacks.
- State and data flow: row controls are transient; marker IDs remain in the
  active saved profile. Sorting marker names is presentation-only.
- Preservation/error handling: keep include/exclude status colours; no
  additional marker colour. Handle an external marker becoming unavailable
  between opening and selection with explicit feedback and no invalid write.
- Verification: focused headless UI tests for state, selection, ordering,
  reset visibility, refresh and undo; in-game icon, layout and interaction
  checks, including dependency state transitions.

### Task 4: Restore built-in defaults on FCO Turn Off

- Depends on: None. Spec coverage: AC15, AC19.
- In `Core\FCOItemSaver.lua`, change `RemoveProfileFCOData`: remove the
  built-in group's override instead of setting `deletedBuiltIn = true`, and
  retain its AutoCategory priority/display references and associated hidden and
  display-position metadata. In `TurnOff`, treat restored built-ins as
  surviving when deciding which shared AutoCategory
  assignments to purge. Preserve existing preflight and refresh wiring; normal
  AutoCategory participation handling still applies.
- Update `Project\Tests\FCOItemSaverTests.lua` and
  `Project\Tests\SavedVariablesTests.lua` to verify defaults are restored
  across profiles and backups, positions are retained, shared cleanup is
  consistent for one or multiple profiles, and unrelated data remains intact.

### Task 5: Documentation and safety verification

- Depends on: Tasks 1-4. Spec coverage: AC1-AC19.
- Files/methods and affected callers: relevant BBCode source documentation in
  `Project\Publishing\Source Documents`; existing offline runner
  `Project\Tests\Run-RuleTests.py` and migration tests in
  `Project\Tests\SavedVariablesTests.lua`; in-game `Core\RuleTests.lua`.
- Changes: update the existing FCO changelog/manual text to describe delivered
  behavior and remove the outdated statement that no marker-selection editor
  exists. Update the Turn Off warning to reflect the agreed built-in reset.
  Verify the current LIVE schema, then add or extend offline tests proving its
  migration to the current DEV schema preserves existing data in all profiles
  and retained backups. Separately test migration in game using a verified
  pre-spike LIVE-schema backup restored into DEV.
- Method contracts and wiring: N/A for documentation; reuse existing test
  runners and diagnostic entry points. Do not add a release or publish step.
- State and data flow: tests use stubbed or synthetic profiles, not live saved
  variables or inventory. In-game tests require separate approval and backups.
- Preservation/error handling: run schema-15 reader and downgrade checks
  before normal saved-data testing. The LIVE-to-DEV migration UAT requires
  backup, logout, restore, verification and recovery safeguards regardless of
  whether this UI work changes the schema.
- Verification: run the focused offline test filter, then broaden only if
  failures or integration changes require it. Retain actual evidence and
  distinguish stubbed results from real FCO/ESO behavior.

## Verification and acceptance mapping

Real-use addendum, 27 November 2026: Tim confirmed real mark/unmark tracker
updates without moving the item, marker-condition persistence after reload/logout,
and Suspend/Resume filtering with retained AutoCategory positions. He additionally
verified that live Turn Off permanently deletes FCO groups. These results, the
17/17 Debug Key acceptance checks and their evidence boundaries are recorded in
the [current acceptance dashboard](<003 FCOItemSaverUI - Post-Implementation Findings.md>)
and [sanitized evidence](<../../Tests/Evidence/DebugKeyAcceptance-20261127.txt>).
The per-criterion table below records the available evidence at closeout.
Synthetic coverage is not certification of every live profile or UI variant.

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1-AC4 | 1-3 | Group editor/FCO focused offline tests; in-game editor | Custom and built-in add/select/toggle/delete; placeholder and icons | PASS: offline and Debug Key mutation checks; corrected editor accepted by Tim. |
| AC5 | 2, 5 | Focused `Core\RuleTests.lua`; in-game matching | Include OR and exclusion precedence with synthetic cases | PASS: synthetic truth cases and read-only live matcher check; Tim confirmed real mark/unmark updates. |
| AC6 | 3 | Group editor/FCO tests; in-game inactive group and AutoCategory | Inactive editor filtering and retained priority/display entries | PASS: synthetic lifecycle checks; Tim confirmed Suspend/Resume and retained positions. |
| AC7 | 2-3 | Focused saved-data and undo tests | Unrelated group/profile fields remain unchanged | PASS: offline preservation and isolated Debug Key mutation/copy checks. |
| AC8-AC10 | 1, 3 | FCO/group editor tests; in-game dependency and dropdown checks | State visibility, valid choices, transient-row lifecycle | PASS: offline coverage, live metadata and synthetic draft checks; selector accepted in game. Not every dependency variant observed live. |
| AC11-AC13 | 2-3 | Group editor/FCO tests; in-game reset and move | Last removal, built-in reset, replacement and duplicate movement | PASS: offline and synthetic production mutation/reset checks; editor accepted. Not every built-in reset observed live. |
| AC14 | 1, 3 | Group editor ordering tests; in-game rendering | Existing pattern order and marker name order per side | PASS: offline ordering checks; corrected editor accepted in game. No separate per-ordering visual certification. |
| AC15 | 4 | FCO Turn Off and saved-profile tests; in-game check | Built-in defaults restored in every affected profile and backup | PASS: synthetic all-profile/backup restoration; Tim confirmed live custom-group deletion. Every built-in/profile restoration was not separately observed live. |
| AC16 | 5 | Offline LIVE-schema migration tests; separately approved in-game UAT with a verified pre-spike LIVE-schema backup restored into DEV | Current LIVE data migrates successfully and is preserved; safeguard and recovery evidence recorded | PASS: actual restored schema-11 data used extensively in game; 26 November verification found all 11 profiles at schema 15 and all 43 original group records unchanged. |
| AC17 | 3 | Group editor tests; in-game interaction | Unselected row survives redraw and supports toggle/delete without persistence | PASS: offline and Debug Key draft-lifecycle checks; editor accepted. |
| AC18 | 2-3 | Synthetic saved-rule, group editor and matching tests | Existing cross-side duplicate is displayed unchanged, can be edited, and excludes marked items | PASS: synthetic saved-rule/editor/matching coverage; no separate live malformed-data test. |
| AC19 | 4 | FCO Turn Off/AutoCategory tests; in-game check | Restored built-in positions survive across profiles and backups; shared cleanup is correct | PASS: synthetic all-profile/backup coverage. Every built-in/profile position was not separately observed live. |
| Safety | 2, 5 | `python Project\Tests\Run-RuleTests.py --test-filter "Group editor|FCO|marker|schema|SavedVariables"` | Relevant regressions pass; actual older-reader and schema safety evidence recorded | PASS: latest full suite 386/386, including downgrade protection; actual schema-11 migration verified separately. |

Offline tests do not prove ESO rendering, FCO metadata behavior, event delivery,
or real inventory effects. In-game acceptance requires Tim's separate approval.

## Independent plan review

Reviewer: independent `spec-review` agent\
Reviewed plan SHA-256: `0125E677A807B8143D9DE183F0A88D085F48AFA1BE300E77268ECEA6BB0C7075`\
Reviewed spec SHA-256: `9FB0C66E5985833F77F2BAFEA673A5D50F906A146E138E828021B7A568828362`

Tim agreed the Turn Off AutoCategory correction after review and waived another
review of that correction.

## Approvals

- Explicit spec approval: Tim, 2026-11-26
- Explicit plan approval: Tim, 2026-11-26
- Explicit GO to code: Tim, 2026-11-26

## Implementation record and deviations

- Added marker metadata choices, transient group-editor rows and marker-rule
  mutation/reset; marker edits use the existing matching-rule notification.
- Turn Off removes affected built-in overrides while retaining their separate
  AutoCategory references and deletes FCO-dependent custom groups as before.
- Initially used FCO's `GetIconText` for names and inline-texture labels.
  In-game testing exposed its inability to name standard markers without a
  configured name. The authorized post-implementation correction uses
  `GetLAMMarkerIconsDropdown("standard", false, false)` for localized/default
  and custom names and `BuildIconText` for labels. It also replaces the invalid
  placeholder texture with `EsoUI/Art/Miscellaneous/help_icon.dds`.
  Corrected dropdown/icon rendering subsequently passed Tim's in-game retest.
- Updated the settings warning and publishing source documentation.
- Preserved unsaved pattern text across same-group redraws after independent
  review identified that marker redraws could otherwise discard it. Drafts are
  discarded on group/profile departure, undo or editor close.
- A pre-spike schema-11 SavedVariables backup was restored to DEV with its
  global renamed; current DEV and RELEASE were backed up first. Actual migration
  in ESO subsequently passed. At the initial handoff, the restored DEV hash matched the verified
  restore, and RELEASE still matched its pre-restore backup after offline tests.

## Independent code review and verification

- Reviewer: independent `fco-code-review` agent; reviewed the uncommitted
  implementation based on HEAD `df78101732d2ae97b73a148615131e0357079edc`.
- Finding: a marker-driven redraw could discard unsaved pattern text. Added
  transient pattern drafts and a focused regression test. The same independent
  reviewer confirmed the finding resolved in a focused re-review and found no
  additional actionable issues.
- Actual test results: `python Project\Tests\Run-RuleTests.py --test-filter
  "schema 15|Group editor|FCO|schema 11"` passed 48/48; the full offline
  `python Project\Tests\Run-RuleTests.py` passed 361/361, including Lua 5.1
  syntax and XML structure checks.
- Additional selective run `"marker|exclusion|pattern"` failed the synthetic
  AutoCategory burst assertion (38/39). The burst passes alone and in the full
  suite, but fails when run immediately after the existing explicit-profile-copy
  test. The same two-test failure reproduces using the committed pre-change
  runtime and test sources, so this selective-test interaction predates the
  feature. It was subsequently resolved by the archived SelectiveTestIsolation
  change: pair 2/2, original filter 41/41 and full suite 386/386 pass.
- Historical initial handoff: real ESO/FCO dropdown rendering, event delivery,
  inventory matching and migration from the restored backup were then pending.
  The corrected selector and actual older-schema migration have since passed;
  current remaining questions are tracked below.

## Acceptance and handoff

- Single current list of open questions, unrecorded checks and completed items:
  [Open questions and remaining checks](<003 FCOItemSaverUI - Post-Implementation Findings.md#open-questions-and-remaining-checks>).
- In-game result: Tim confirmed the corrected marker editor works well on
  26 November 2026; the dropdown defect is resolved. Actual older-schema
  migration also passed. Individually unreported checks remain listed in the
  open-questions dashboard.
- Explicit feature acceptance: Tim, 26 November 2026: "that works. really well.
  I think its done!" Recorded as acceptance of the FCO marker editor work,
  not certification of unrelated or deferred follow-up checks.
- Current spec, user docs, TODO, completed-work index and archive links updated: COMPLETE, 2026-11-28.
- Commit authorization: Tim, 2026-11-28: "commit everything and move the documentation for the finished features to completed".
  Included in the feature-closeout commit on main; no merge, push or release authorized.
- Release follows a separate process and is not authorized by feature acceptance.