# Additional Group Filters: implementation plan

Status: HISTORICAL - implementation accepted and archived
TODO item: [D9](../../../../Tasks/TODO.md)
Spec: [001 GroupPatternFilters - Specification.md](<001 GroupPatternFilters - Specification.md>) (scope revision approved)
Post-implementation record: [006 GroupPatternFilters - Post-Implementation Changes.md](<006 GroupPatternFilters - Post-Implementation Changes.md>)
Owner: @Tim-P
Updated: 2026-11-29

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
The spec owns product behavior; technical names/shapes below guide implementation.
See [local feasibility research](<003 GroupPatternFilters - Local Feasibility Research.md>)
for source-backed filter evidence and remaining live/context limitations.
The [feasibility spike](<004 GroupPatternFilters - Feasibility Spike.md>)
provides the evidence for planning. Walk through the technical choices with Tim
before independent plan review; retain separate plan approval and GO-to-code gates.

## Current implementation and prior art

Historical planning baseline: `e6d71f68` on main, plus the separate uncommitted
changelog editorial revision. At that point no runtime changes for D9 had been made.

- [ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>):
  `ValidateSavedRules` (line 346), `ValidateSavedRuleProfiles` (441),
  `NormalizeRule` (577), `PrepareSavedVariables` (1409),
  `GetRuntimeRules` (1708), `GetActiveTrackedRules` (1849),
  `UpdateRuleMarkerConditions` (2140), `HasResettableRuleOverrides` (2154),
  `ResetRule` (2180), `ItemMatchesCompiledRule` (2349),
  `ItemMatchesRuntimeRule` (2405) and `findMatchingRulesCompiled` (2541)
  provide validation, lifecycle, shared matching and reusable marker-answer reads.
- `GetActiveTrackedRules` explicitly projects fields; adding a field only to
  `GetRuntimeRules` would lose it on editor/tracker views.
- `BuildMasterItemList` also explicitly projects compiled rule fields and groups
  master records by item ID while matching individual slots. Carry filters through
  both projections and test same-ID items with different slot metadata and
  incremental cache updates.
- [EditPanelGroupsTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelGroupsTab.lua>):
  `SaveMarkerChange` (484) demonstrates draft-safe row mutation, saved-rule updates,
  editor/tracker refresh and marker-poll lifecycle. Reuse the pattern, not its
  FCO-specific payload.
- [BankTransfers.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>):
  `TransferRuleMembership` (900) snapshots matching fields;
  `GroupTransferStillValid` (912) compares them. New conditions must participate
  or an edit could leave a running queue using stale membership.
  Crafted collection around 1127 establishes current-character creator feasibility.
  Tim explicitly included Crafting: Created by me on 2026-11-29. Integration and regression
  tests remain required; basic feasibility is no longer an open investigation.
- [AutoCategoryIntegration.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/AutoCategoryIntegration.lua>):
  registered `MatchesRule` around 1107 calls `ItemMatchesRuntimeRule` with the
  checking item link, bag and slot. Extend the shared matcher, not AC expressions
  with a second filter implementation.
- [Constants.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Constants.lua>): Miscellaneous is virtual with
  empty patterns. Preserve this presentation helper rather than repurposing it.
- [Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>): `SettingsVersion = 15`.
  The [AutoCategory master spec](../FeatureSpecs/AutoCategoryIntegration.md)
  defines integration invariants; its schema-10/dependency notes are dated history.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice |
|---|---|---|---|
| T1 | Put new filter logic in ItemDatabase versus a dedicated filter module. | A single `Tracking\ItemFilters.lua` module for all new property filters; ItemDatabase combines their answers with existing patterns and FCO markers. | AGREED by Tim on 2026-11-29. |
| T2 | Persist filter display text versus stable filter IDs; retain selected character by ID versus name. | Save stable filter IDs and, for the selected-character filter, the chosen character name. | AGREED by Tim on 2026-11-29. A name absent from the current roster remains saved and is shown in red as unavailable; it is not retargeted after a rename. |
| T4 | New predicates embedded in consumers versus compiled shared conditions. | Compile via GetRuntimeRules and evaluate through existing matching entry points. | AGREED as part of T1 and the shared combination rule. |

### Matching contract proposed for discussion

`Tracking\ItemFilters.lua` owns definitions and evaluation of the new property
filters, including daily writ filters. It
supplies filter results to the shared matcher; it does not own group
persistence, editor controls, FCO marker reads, or event registration.
`Tracking\ItemDatabase.lua` remains responsible for combining Include and
Exclude results with existing patterns and marker answers. All consumers use
that shared matcher, not separate filter implementations. Add the module to
`InventoryCompanion_DEV.txt` before `Tracking\ItemDatabase.lua`.

Each predicate returns true, false or unknown. A true Include joins the
existing Include OR; false or unknown contributes no Include match. A true
or unknown Exclude vetoes eligibility; false does not. This preserves existing
pattern and marker behavior and prevents a missing exclusion fact broadening a
group. Report an unavailable external prerequisite through the existing
inactivity/error presentation without treating a valid but missing selected
character as malformed saved data.

For creator checks, compare the existing slot creator name with the logged-in
name or the current roster's names. Save the selected-character filter's chosen
name, not a character ID. If that name is no longer on the roster, retain it
and show it as unavailable instead of switching to a renamed or different
character. Roster names come from `GetNumCharacters`/`GetCharacterInfo`;
normalize names consistently with the existing comparison and verify formatting
during implementation.

### Writ and tradeability design inputs

- **Daily writ items:** expose separate Include/Exclude filters for
  Blacksmithing, Clothing, Woodworking, Jewelry, Enchanting, Provisioning and
  Alchemy, without an additional all-crafts filter. Use a maintained,
  creator-independent catalog based on the established equipment/glyph cycle
  and provisioning/alchemy sources. Assemble and verify craft, level and
  output-property coverage during implementation; recipe IDs are not output
  IDs. Do not require an active quest or another addon.
- **Tradeability:** the game checks bound, stolen and player-locked state;
  `IsItemBoPAndTradeable` identifies temporary BoP tradeability. The game's
  further eligibility check concerns an actual trade partner, which a general
  group filter does not have. Do not claim a particular recipient is eligible.

Daily-writ catalog work must cover the following without relying on the
current character's quest or crafting level:

| Craft | Source and implementation task |
|---|---|
| Blacksmithing, clothing, woodworking, jewelry | Lazy Writ Crafter's smart-multiplier item list provides the established cycle families. Independently record the relevant output IDs and ensure all supported levels match. |
| Enchanting | The same multiplier identifies the three glyph families and level mapping; include every supported writ level. |
| Provisioning | The [provisioning guide](https://benevolentbowd.ca/games/esotu/eso-provisioning-writs/) lists six tiers, with faction variants in the first three. Build a maintained catalog of crafted result IDs, not recipe or trade-site IDs. |
| Alchemy | Use the [alchemy writ guide](https://eso-hub.com/en/guides/alchemy-crafting/alchemy-crafting-writ-dailies) and game data to identify the applicable potion/poison effects and levels. Represent results by the facts needed to distinguish valid outputs, not localized names alone. |

These are source leads and implementation tasks, not a claim that the final
consumable catalog has already been assembled or verified.

## SavedVariables changes and migration

New include and exclude predicates change the meaning of saved groups. The inspected
schema-15 matcher does not evaluate them; an older build could consequently miss
items or match and transfer more items. Plan a schema increment before writing any new condition.
With the present baseline the next schema would be 16; recheck before coding if
another approved feature advances it. Do not change runtime/schema versions now.

Provisional example only; representation is for discussion and independent review:

```lua
trackedRules = {
    example_group = {
        -- Existing patterns, markers, display and transferEnabled are retained.
        itemFilters = {
            include = {
                { id = "craftedByCharacter", characterName = "Example Character" },
            },
            exclude = {
                { id = "bindOnEquip" },
            },
        },
    },
}
```

- Before: no `itemFilters` field. After migration: absent means unchanged matching;
  do not create filters on old groups or infer them from the legacy crafted list.
- Both lists are dense arrays of stable filter IDs with typed parameters; the
  selected-character parameter stores the chosen name, checked against the
  current roster at evaluation time.
- Exact representation and duplicate handling remain for discussion and review.
- Validate all active/inactive account/character profiles and retained backups
  before ZOS constructors or data mutation, using the existing preparation path.
- Preserve unrelated fields, deleted-built-in tombstones, transfer participation,
  AutoCategory positions and editor/profile backups.
- Validate known IDs, dense entries, allowed parameters and ownership. Reject
  malformed data explicitly; a valid saved selection whose character is unavailable
  is a separate external availability case, not permission to retarget it.
- Existing older-reader tests must prove refusal without mutation at the new
  schema, including the schema-15 transfer build. Use synthetic SavedVariables only.
- Actual older-schema backup migration UAT is required before normal game-data
  acceptance; follow the release checklist's backup/logout/restore safeguards.

## Data, compatibility, and failure contracts

- Keep maintained functions/state direct and fail near contract violations.
  Boundary checks cover saved/imported data, ESO facts and optional-addon context.
- Define **unknown/unavailable** separately from false. Do not negate an unknown
  answer into an eligible item or ignore an unavailable exclusion.
- No new filter means zero new metadata API reads and unchanged existing truth
  tables. Existing marker-availability behavior is not an unrelated redesign.
- The fact cache belongs to one item/matching pass, not the saved profile or the
  compiled rules. Do not reuse facts across replaced slots or metadata mutations.
- Current-character/alliance values are runtime context; the selected-character
  name is persisted and must never be silently changed or retargeted.
- For the two PVP filters, use a maintained Lua table of the 42 alliance-specific
  IDs recorded in the [research](<003 GroupPatternFilters - Local Feasibility Research.md>).
  Compare the listed alliance with `GetUnitAlliance("player")`, without a
  PersonalAssistant dependency or localized name matching. Shared and unlisted
  IDs match neither filter; an unavailable current alliance is an unknown fact,
  not a match for the opposite filter.
- Use repository notifications/inactivity reasons for external capability failures;
  do not add broad catches, silent fallback ownership or success-shaped results.

## Implementation tasks

### Task 1: Resolve API facts and product contracts

- Depends on: None; product approval gates remain prerequisites for coding.
- Spec coverage: AC1-AC4, AC8-AC9, AC12.
- Files/methods: inspect the current shared matcher, crafted collection and existing
  scanning/event paths; consult ESO API evidence without altering production.
- Changes: record exact true/false/unknown tables for each selected check, including
  Items: Treasures, required context and update events. Resolve spec choices and revise
  this plan accordingly; discuss any unsupported check with Tim rather than
  silently removing it.
- During implementation, test the recorded alliance IDs for each current
  alliance and shared/unlisted IDs.
  The source list is a maintained catalogue, not proof it includes every eligible
  item; do not infer an alliance from an unlisted ID or a failed quickslot check.
- Caller/data flow: map item link/bag/slot and current/selected character data from
  each consumer to the same fact definitions. Do not infer account ownership.
- Preservation/errors: unsupported facts remain explicitly unsupported; no surrogate
  name-pattern match or guessed API success.
- Verification: resolve only remaining feasibility unknowns from existing
  evidence first. In-game investigation is warranted only for a specific
  unresolved question; implementation tests verify the resulting behavior.

### Task 2: Add safe persistence and group lifecycle

- Depends on: Task 1, approved schema/representation and explicit GO to code.
- Spec coverage: AC5-AC7, AC10.
- Files/methods: modify `Core\Init.lua` SettingsVersion,
  `Tracking\ItemDatabase.lua` validation, normalization, profile preparation,
  copy/reset/backup/undo and rule projection paths, and
  `Tracking\ItemFilters.lua` for filter definitions/parameter contracts.
- Proposed methods:
  - Local `CheckItemFilters(filters, context)`: validate the agreed saved shape,
    IDs and typed parameters without mutating unrelated values.
  - `UpdateRuleItemFilters(ruleName, filters)`: validate an editable existing group,
    copy the accepted payload into the active owning profile, prune optional empty
    data, invalidate rule caches and use the existing rule-mutation notification.
- Caller wiring: `PrepareSavedVariables` validates/migrates all profiles/backups
  before constructors; the editor calls the updater; `GetRuntimeRules` and
  `GetActiveTrackedRules` carry the new data to all consumers.
- Migration gate: update the explicit `PrepareSavedVariables` schema-15 gate to
  admit schema 16 and its supported inputs 15, 14 and 1-11, preserving the
  existing migrations and rejection of unsupported versions. Schema 15 to 16
  adds no conditions to existing groups. Verify each supported input, including
  all profiles and backups, and actual schema-15 reader refusal of schema 16
  before any data mutation.
- State: saved configuration belongs to trackedRules; resolved predicates/facts
  must not be serialized or accidentally shared between profile copies.
- Preservation/errors: built-in reset removes filter overrides consistently;
  custom reset/delete/undo/copy retain their existing contracts. Virtual groups
  and deleted-built-in records cannot acquire unsupported condition payloads.
- Verification: extend `Project\Tests\SavedVariablesTests.lua` and
  `Project\Tests\GroupEditorTests.lua` for all-profile validation, preservation,
  lifecycle and actual older-reader refusal.

### Task 3: Compile and evaluate in the shared matcher

- Depends on: Tasks 1-2.
- Spec coverage: AC1-AC4, AC8-AC10, AC12.
- Files/methods: create `Tracking\ItemFilters.lua`, add it before
  `Tracking\ItemDatabase.lua` in `InventoryCompanion_DEV.txt`, and modify
  `Tracking\ItemDatabase.lua`'s shared matcher.
- Proposed methods:
  - `ItemFilters.GetDefinitions()`: expose the UI catalogue/parameter
    descriptions without giving callers mutable predicate state.
  - `ItemFilters.Compile(filters)`: resolve validated stable IDs into the
    predicate description; unknown owned IDs are errors.
  - `ItemFilters.Evaluate(compiled, facts)`: evaluate new predicates with
    explicit true/false/unknown results; ItemDatabase applies the agreed
    Include/Exclude combination rather than duplicating it in the module.
- Caller wiring: `GetRuntimeRules` compiles conditions; `ItemMatchesRuntimeRule`
  and `ItemMatchesCompiledRule` evaluate them without bypassing existing exclusion
  vetoes. `findMatchingRulesCompiled` shares needed facts across groups for the
  same item, as it already shares marker answers. In
  `Tracking\PreparedScanning.lua`, `MatchIndexedGroups` must create one lazy fact
  context per input slot and reuse it across all compiled rules in that scan;
  discard those contexts after the pass. Preserve the existing fifth marker-answer
  argument if adding an optional fact-context argument.
- State: current identity/availability comes from the verified runtime context;
  facts are per pass and have explicit known/value status. No filters takes the
  existing matching path without new reads.
- Verification: extend `Core\RuleTests.lua` with focused matching/unknown/exclusion
  cases and instrumented zero/one-read assertions through both incremental matching
  and a full prepared scan; add runner stubs only where new behavior actually
  requires them.
- In-game performance: extend `Core\ScanPerformance.lua` to compare repeated
  real-inventory scans using the normal scan and matching paths and actual ESO
  APIs. Add temporary groups in isolated in-memory rule tables, without changing
  saved groups or live inventory. Compare scans with the new filters, the same
  groups without filters, and the temporary groups removed. Repeat the comparison
  for FCO markers when FCO is available, without changing item markers. Report
  timings and differences for each case, along with inventory and storage context.
  Outside the timed scans, compare the selected bag identities, storage context
  and relevant slot contents before and after each comparison, and observe
  inventory updates while the test yields. Abort and report a detected change;
  include relevant marker state in the marker comparison and report any context
  changes that cannot be detected as a limitation.
  The no-temporary-groups comparison includes group overhead; the no-condition
  comparison helps isolate condition cost, though different matches and scan
  bookkeeping can also affect the timings. Report unavailable marker integration
  or missing relevant item types as limitations, not successful measurements.

### Task 4: Add editor rows and safe parameter selection

- Depends on: Tasks 2-3 and approved UI/combination choices.
- Spec coverage: AC3, AC5-AC6, AC10.
- Files/methods: `Tracking\EditPanelGroupsTab.lua` and
  `Tracking\EditPanelGroupsTab.xml`, with existing `RefreshGroupsEditor`,
  draft-selection and visit-scoped undo patterns.
- Proposed local `SaveItemFilterChange`: assemble a validated replacement payload
  from the selected group and draft row, call `UpdateRuleItemFilters`, then refresh
  the editor/tracker through existing hooks. Do not directly write runtime rules.
- Caller wiring: add/edit/remove callbacks retain group identity and revalidate
  current profile/selection. Required-parameter drafts stay unsaved until complete.
- Row order: include patterns, include filters, include FCO markers, then the
  Exclusions divider followed by exclude patterns, exclude filters and exclude
  FCO markers. Filters combine with patterns and markers using Include OR and
  Exclude vetoes. Use the existing pattern/marker swap button to switch each
  filter between Include and Exclude.
- Save timing: **+ Add Filter** creates an unsaved draft. Selecting a name-only
  filter saves it immediately; the selected-character filter shows a roster
  dropdown to the right and saves only after a character is selected. The saved
  summary is clickable to reveal both dropdowns again, without a separate edit
  button; retain the old selection until a replacement is chosen, then save and
  collapse the row. Incomplete drafts do not affect matching. Changes to a saved
  filter take effect immediately; ESO writes SavedVariables to disk on logout or
  `/reloadui`. Verify the side-by-side controls fit with long names and localization.
- Labels: show category-prefixed names where applicable in the filter dropdown
  and clear, shorter standalone labels in closed rows; keep the PVP names as shown
  in the catalogue. The selected-character row reads
  `Crafted by ...` while editing and `Crafted by <character>` when saved.
- State: draft rows belong to the editor visit; selected character parameters
  belong to persisted conditions. Retain unavailable saved selections visibly,
  in red and with an "unavailable" label.
- Preservation/errors: unsaved name/marker edits survive row refresh; no deletion
  or hidden defaults for an unavailable external character/capability.
- Verification: extend existing GroupEditor tests for immediate name-only saves,
  incomplete and completed character drafts, reopening and changing a saved
  selection, include/exclude row ordering, matching refresh, mutations, recycled
  rows, profile switches, unavailable-selection presentation and undo; actual
  XML/editor rendering remains UAT.

### Task 5: Refresh consumers and invalidate active transfer membership

- Depends on: Tasks 2-3; final UI acceptance also depends on Task 4.
- Spec coverage: AC8-AC10.
- Files/methods:
  - `Banking\BankTransfers.lua`: include the saved/resolved semantic filter
    configuration in `TransferRuleMembership`; retain `GroupTransferStillValid`.
    Do not snapshot volatile facts or compiled closure identity as configuration.
  - `Tracking\ItemTrackerPanel.lua`, `Tracking\ItemDatabase.lua`,
    `Core\Events.lua` and scanning paths: wire the verified metadata mutation events
    into existing affected-slot reconciliation and coalesced redraw hooks.
  - `Tracking\AutoCategoryIntegration.lua`: keep `MatchesRule` on the shared entry
    point and route rule/context mutations through existing reconciliation hooks.
- Caller/data flow: condition edits invalidate compiled rules and membership;
  item mutations invalidate the appropriate item/pass facts and affected
  consumers. Profile/context changes resolve current-character checks anew.
- Preservation/errors: no speculative permanent polling loop; do not assume stack
  changes are the only metadata events. Keep current transfer confirmations,
  cancellation, notification quieting and compatibility-row eligibility.
- Verification: focused `GroupTransferTests.lua`, `TrackerPanelTests.lua` and
  existing AutoCategory tests for parity, same-quantity changes and edits during
  an in-flight transfer; safe synthetic burst regression.

### Task 6: Documentation, review and acceptance

- Depends on: Tasks 1-5.
- Spec coverage: AC1-AC10, AC12.
- Files: approved spec/plan, `Project\Publishing\Source Documents` readme/manual/
  changelog, `Project\Tasks\TODO.md` and actual test evidence.
- Changes: document only the delivered checks and exact combination/availability
  behavior. Use the changelog's player-facing headline/feature highlights and
  separate other/technical changes, not a list of development iterations.
- Verification: focused existing runner commands first, full suite when integration
  warrants; independent code review; approved backed-up migration and item checks.
  Do not copy D12's successful results into this feature's evidence.

## Verification and acceptance mapping

| Spec criterion | Tasks | Required evidence | Actual result |
|---|---|---|---|
| AC1-AC4 | 1, 3 | Verified API catalogue and exact combination/creator/alliance/unknown truth tables. | PENDING |
| AC5-AC6 | 2, 4 | Editor/lifecycle tests and real selection/draft/reload/profile observations. | PENDING |
| AC7 | 2, 6 | Actual older-reader refusal before mutation; safe real older-backup migration UAT. | PENDING |
| AC8 | 3, 5 | All-consumer parity, same-count metadata changes and active transfer revalidation. | PENDING |
| AC9 | 3, 5 | Zero new reads for unfiltered groups; at most one required fact read per item/pass. Compare real-inventory scan timings with temporary filtered, marker, unconditioned and absent groups. | PENDING |
| AC10 | 2-6 | Existing compatibility and virtual-group regressions remain passing. | PENDING |
| AC12 | 1, 3, 4 | Seven independent craft-specific daily-writ filters, per-craft and cross-craft matches/exclusions, levels and creator independence. | PENDING |

Use `python Project\Tests\Run-RuleTests.py --test-filter "<focused regex>"`,
then the existing full runner if warranted. No build/linter or new dependencies
are proposed. Offline tests compile addon Lua 5.1 and inspect actual XML; they
must not touch live inventory or SavedVariables.

## Independent plan review

Reviewer: independent Copilot `d9-plan-review`, 2026-11-30.
Reviewed spec SHA-256:
`B297275D32986F584324509D1F96B54C332472211841B0202C416F64EF57FC30`.
Reviewed plan SHA-256:
`072BE9F845AA229B437A96735F31721FEEC43A75233A01DEAA94768C966E0616`.

| Finding | Resolution |
|---|---|
| Schema-16 migration must update the explicit schema-15 gate. | Confirmed in `PrepareSavedVariables`; added migration and older-reader checks to Task 2. |
| Full prepared scans need shared per-slot filter facts. | Confirmed in `PreparedScanning.MatchIndexedGroups`; added wiring and read-count tests to Task 3. |
| Performance comparisons need explicit context-change detection. | Confirmed the existing harness checks bank-open state only; added bag/slot, inventory-update and marker context checks to Task 3. |
| Include/Exclude filter control remained unapproved. | Tim agreed on 2026-11-30 to reuse the existing pattern/marker swap button; recorded in the spec and Task 4. |

Focused independent re-review: Copilot `d9-plan-recheck`, 2026-11-30, found no
blockers in the three technical corrections. Reviewed plan SHA-256:
`59DC0871D656A2AA2DD6F231B2EA9A618F848EDCD04871C0ED0951E0696699D1`.
The Include/Exclude control was subsequently resolved with Tim.
Independent focused reviewer `d9-control-recheck` found no significant blockers
in the control clarification or its wiring. Reviewed plan SHA-256:
`00F63E2942FFDEE5D12795E4184C5D106C87DCBAB9DA9940AE4C11C710F8A46B`.

## Approvals

- Document preparation: authorized by Tim on 2026-11-29.
- Previous spec approval: Tim, 2026-11-29, reviewed SHA-256
  `82518E148BFF1B10AEEDDA7699EA520DD1E46230B2BC52B0C74EC3DE0DBE7340`;
  superseded by the daily-writ split.
- Revised spec approval: Tim, 2026-11-29, reviewed SHA-256
  `8F817D4DDCC6B601BEB161D6EFC201E18C279AC8716056CB565F38A2ED451D87`;
  superseded by the scope revision.
- Scope-revised spec approval: Tim, 2026-11-30, reviewed SHA-256
  `69223A445CAC37DD069AD5A52812A52543BF470818270E98AAA7DF6955419925`.
- Explicit plan approval: Tim, 2026-11-30, SHA-256
  `FA553133F885653C5DCAB5469AC569DAA832D77E24798AA597BEA88121026FD2`.
- Conditional GO to code: Tim, 2026-11-30, after plan review; plan approval
  remains a separate gate.
- Branch: work is on `feature/group-pattern-filters`. No further branch switch
  is authorized.

## Implementation record, review and handoff

- Tim's subsequent feature-review changes, independent code review and test
  evidence are recorded in the [post-implementation record](<006 GroupPatternFilters - Post-Implementation Changes.md>).
- Started `Tracking\ItemFilters.lua` with the filter catalogue and saved-condition
  validation. Added candidate daily-writ item-ID sets for the five equipment and
  glyph crafts and provisioning, plus alchemy item-ID/tier matching and an
  initial lazy item-fact evaluator. The shared matcher accepts filter conditions
  and fails closed on unknown exclusions. Schema 16 now validates and projects
  saved conditions into the matcher, with reset and transfer-snapshot handling.
  The editor now supports filter drafts, swapping, character selection, unavailable
  names, undo and stale-row rejection. Provisioning
  result IDs were cross-referenced
  between the [daily writ list](https://benevolentbowd.ca/games/esotu/eso-provisioning-writs/)
  and the [recipe/result catalogue](https://xn--icktfv53s.xn--tckwe/games/eso/provisioning/recipes/);
  two name variations and representative result IDs were checked separately.
- Alchemy needs tier-specific verification: the
  [writ reference](https://en.uesp.net/wiki/Online:Alchemist_Writ) reports
  different requested ravage potions by tier, no distillate requests, and
  top-tier poisons. Its top-tier list has eight potion/poison requests;
  [player reports](https://forums.elderscrollsonline.com/en/discussion/675215/daily-alchemist-writ)
  also describe eight rotating combinations. The spec's global three-day
  wording was corrected to describe each craft's regular daily-writ cycle;
  this does not add master writs or non-daily items. The alchemy helper uses
  item ID and requested level/tier and still needs in-game verification of
  multi-effect items.
  Prepared and incremental scans share fact contexts per slot, and transfer
  snapshots include filter conditions. The actual schema-15 reader rejects
  schema-16 filter data without mutation in the tested profile locations.
  Schema-15 profile and backup migration and malformed schema-16 conditions were
  tested offline; actual older-backup migration UAT remains pending.
- `/icfilterperf` compares real scans with conditioned temporary groups, identical
  unconditioned groups and no temporary groups, separately for filters and available
  FCO markers. It records the report in diagnostic SavedVariables, detects observed
  inventory and context changes, and reports measurement limitations. Offline
  harness tests passed; the actual in-game comparison remains pending.
- Baseline offline suite: 430/430. After initial evaluation and matcher work:
  455/455 isolated tests passed after editor, performance and migration work; Lua
  5.1 syntax checked.
- Independent partial predicate review found no confirmed bugs; catalog coverage,
  treasure classification and tradeability still require in-game verification.
  An independent performance review likewise found no confirmed bugs, with
  real-client API and event behavior still unverified.
- Independent implementation review (`code-review` agent) of the feature
  worktree and approved specification/plan found no significant issues.
  Focused re-review of subsequent test-isolation and context-check changes found
  no significant issues. The reviewed implementation includes SHA-256 identities:
  `ItemFilters.lua` `F64C0A73A7F1383804DFF760ADF046888F08569064688524B0F55B043C16D351`,
  `ScanPerformance.lua` `B3C00FF1F4595FEA9887A00F0F5F41EA9B7BA957B45B192F1CCE38644B40B6F9`,
  `ItemDatabase.lua` `29A4537E97903828162BB2C20C2D2CFFB2892763F7FDC5141FC3D89210B597C2`,
  `PreparedScanning.lua` `35C3972FB9C675C3480DA784D4DE552CAC8D9A0F08B4127BE3AE570D6EF266D6`,
  `EditPanelGroupsTab.lua` `53949B4AC049A1CEDAF6CA497C1FA3C67BDD91A116060FF2A9FA9152024C4005`,
  `EditPanelGroupsTab.xml` `87425B6FB035C7B9411181DBC190490FC20CE7553BD8C194DE89FD2EABD8A7B5`,
  `BankTransfers.lua` `8A0880E1F0E8AE4992AA02F7F9BC5F0CDD28FEBD59CE19027EFB0CA09B1434E3`,
  `Init.lua` `B5A05D826ED70E9427CA424B389AEB7322D9334B46744F7CFF6E6EBDD553BF1B`.
- Independent code review and offline tests: COMPLETE. In-game evidence: PENDING.
- Approved in-game/migration scope and actual results: PENDING.
- Feature accepted by Tim on 2026-12-01; archive and commit/merge authorized.
  Acceptance does not mark unperformed in-game checks as passed.
- Release: separate process; not authorized by this planning request.
