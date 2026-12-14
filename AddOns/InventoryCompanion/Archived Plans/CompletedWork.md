# Completed Work

Completed work is recorded here for project history and future release-note drafting. This is an internal record; summarize user-facing changes in a release changelog when publishing.

Supporting documents are grouped by feature in this archive. They preserve
design decisions, implementation details, failed approaches, and dated evidence,
not independent current requirements or outstanding tasks. Completed feature
specifications may also be retained with their archived records. Active work lives in the
[master TODO](../../../Tasks/TODO.md).

## Archived investigations

- **FCO ItemSaver / scanning feasibility spike:** Archived on 2026-11-24
  from `spike/fco-itemsaver` at `16c31c2`, preserving the working DEV code
  on that branch. The spike records (removed in IC commit df781017; see IC git history) retain measurements,
  approvals, diagnostics and known limitations; the original preliminary
  report/checklist are retained in the [feature archive](FCOItemSaver).
  The raw [scaling capture](../Tests/Evidence/FCO-Scaling-20261122-025148.txt)
  remains under test evidence. This is not production feature acceptance.
  Subsequent work is split into
  Scanning Refactor (removed in IC commit 892e8a15; see IC git history),
  Diagnostic Logging (removed in IC commit 892e8a15; see IC git history)
  and subsequently completed [FCO Integration](<FCOItemSaverUI/001 FCOItemSaverUI - Specification.md>).

## Verified Addon Work

- **Group Summaries (D11):** Tim requested completion and archive on 8 December
  2026. Adds heading-only tracker groups, Summary Panel group counts and a
  categorized icon picker. Tim confirmed the picker drag fix and reviewed the
  icon-size grid; the temporary grid was removed and the normal Debug Key
  restored. The offline suite passed 572/572 and generator tests passed 3/3;
  independent cleanup review found no significant issues. Acceptance does not
  certify unperformed in-game checks; actual
  older-schema backup migration remains required for release UAT. See the
  [specification](<GroupSummaries/001 GroupSummaries - Specification.md>),
  [implementation record](<GroupSummaries/002 GroupSummaries - Implementation Plan.md>)
  and [wash-up](<GroupSummaries/003 GroupSummaries - Post-Implementation Wash-Up.md>).

- **Quieter Panels and Quick Controls (F3, F15, F18, D5):** Accepted
  and archived at Tim's request on 3 December 2026. Adds the currency editor,
  panel visibility controls and first-run defaults, and refines the shared
  editor-tab buttons and guidance, including the Quick Transfers rename. Tim
  reported A1-A7 and A9-A11 passed; the full offline suite passed 494/494 after
  the final heading-tooltip revision, and its focused tests passed 2/2.
  Independent reviews found no significant outstanding issues. Actual
  older-schema backup migration remains pending release UAT. See the
  [specification](<QuieterPanelsAndQuickControls/001 QuieterPanelsAndQuickControls - Specification.md>),
  [implementation record](<QuieterPanelsAndQuickControls/002 QuieterPanelsAndQuickControls - Implementation Plan.md>)
  and [wash-up](<QuieterPanelsAndQuickControls/003 QuieterPanelsAndQuickControls - Post-Implementation Wash-up.md>).

- **Group Pattern Filters (D9):** Accepted by Tim on 1 December 2026:
  "group pattern filters is done"; archive, commit and merge authorized.
  Adds item-property filters to normal groups and removes the legacy crafted
  transfer row. Independent reviews found no significant remaining issues;
  the latest full offline Lua 5.1 suite passed 480/480. Acceptance does not
  certify the unperformed in-game checks in the records, including migration
  using an actual older-schema backup, which remains required for release.
  See the [specification](<GroupPatternFilters/001 GroupPatternFilters - Specification.md>),
  [implementation record](<GroupPatternFilters/002 GroupPatternFilters - Implementation Plan.md>)
  and [post-implementation record](<GroupPatternFilters/006 GroupPatternFilters - Post-Implementation Changes.md>).

- **Item Transfer Groups (D12):** Accepted by Tim on 29 November 2026:
  "its done!"; archive, commit and merge closeout authorized the same day.
  Adds normal-group bank/subscriber-bank/house-chest transfers, mirrored action
  routes, stable help/progress header, active-group contrast, remembered placement,
  crafted compatibility and quiet bulk notifications with failure warnings retained.
  Final full offline suite: 429/429 Lua 5.1 tests; independent reviews clear.
  In-game refinement feedback is retained, without individually certifying all
  previously pending cursor/FCO/storage failure cases. See the
  [specification](<ItemTransferList/001 ItemTransferList - Specification.md>),
  [implementation record](<ItemTransferList/002 ItemTransferList - Implementation Plan.md>),
  [feedback and review record](<ItemTransferList/003 ItemTransferList - Post Implementation.md>)
  and [offline output](../Tests/Evidence/ItemTransferList-20261129-Offline.txt).
  Release work remains separately authorized.

- **FCO ItemSaver marker editor:** Accepted by Tim on 26 November 2026;
  finished-feature archive and commit authorized on 28 November. Adds marker
  Include/Exclude rows to custom and built-in groups, draft preservation and
  duplicate movement, and restores built-in defaults while retaining AutoCategory
  positions on Turn Off. Corrected selector accepted in game; actual schema-11
  migration and real mark/unmark, persistence and Suspend/Resume checks passed.
  Latest full offline suite: 386/386. See the
  [specification](<FCOItemSaverUI/001 FCOItemSaverUI - Specification.md>),
  [implementation record](<FCOItemSaverUI/002 FCOItemSaverUI - Implementation Plan.md>)
  and [retained findings](<FCOItemSaverUI/003 FCOItemSaverUI - Post-Implementation Findings.md>).
  Normal F16 crafting/banking observation remains separate in the
  [active handoff](<prehistoric/Find this file when Tim reports an F16 error.md>);
  synthetic checks do not certify every live built-in/profile variant.

- **Debug Key acceptance checks:** Completed and archived at Tim's request on
  28 November. Adds safe production-path matching/editor/lifecycle, tracker-resync
  and protected-evidence checks to Debug Key and `/ictest`. Persisted in-game
  report: 106/106 overall, including 17/17 acceptance checks, on 27 November.
  See the [specification](<DebugKeyAcceptanceTests/001 DebugKeyAcceptanceTests - Specification.md>),
  [implementation record](<DebugKeyAcceptanceTests/002 DebugKeyAcceptanceTests - Implementation Plan.md>)
  and [sanitized evidence](../Tests/Evidence/DebugKeyAcceptance-20261127.txt).

- **Installation identity:** Completed and archived at Tim's request on
  28 November. Removes runtime DEV-mode behavior; packaging substitutes only
  installation identities, while diagnostics and confirmed AutoCategory mutation
  commands are shared. Logging defaults off, preserving existing choices.
  Verification: 386/386 Lua tests, 227 packaging and 168 publication assertions;
  Tim reported reload/smoke and warning/Cancel checks passed. No real release
  staging or publication performed. See the
  [specification](<InstallationIdentity/001 InstallationIdentity - Specification.md>)
  and [implementation record](<InstallationIdentity/002 InstallationIdentity - Implementation Plan.md>).

- **Selective-test isolation (PIF.2):** Completed and archived at Tim's request
  on 28 November. The profile-copy fixture drains its actual queued reconciliation;
  production behavior and burst thresholds are unchanged. Pair 2/2, original
  selector 41/41 and full suite 386/386 pass; independent review clear.
  See the [specification](<SelectiveTestIsolation/001 SelectiveTestIsolation - Specification.md>)
  and [implementation record](<SelectiveTestIsolation/002 SelectiveTestIsolation - Implementation Plan.md>).

- **Scanning Refactor and shared FCO condition framework:** Implementation
  accepted by Tim on 2026-11-26 after independent review, 352/352 offline
  tests, and positive in-game observations. The marker editor is deferred.
  Migration from an actual older-schema DEV backup remains pending final
  acceptance testing; the tracker mismatch remains a logging-monitored risk.
  See the feature specification (removed in IC commit 892e8a15; see IC git history)
  and implementation record (removed in IC commit 892e8a15; see IC git history).

- **Diagnostic Logging:** Implemented with Scanning Refactor and accepted by
  Tim on 2026-11-26. Some in-game variants remain untested, and DEV/release
  diagnostic-log isolation remains a release prerequisite. See the
  specification (removed in IC commit 892e8a15; see IC git history)
  and implementation record (removed in IC commit 892e8a15; see IC git history).

- **Untracked-item browsing (implemented portion of D3):** The item editor's
  Untracked filter scans backpack, bank, subscriber bank, and optionally the
  ESO Plus craft bag, deduplicating items and excluding individually tracked
  items and matches to tracked rules. See
  [CollectUntrackedItems](<../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelItemsTab.lua>).
  This does not establish list sharing or coverage of every owned storage;
  those remaining questions stay in the master TODO.
- **Compiled production rule matching (implemented portion of E3):**
  [GetRuntimeRules and matching](<../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) compile
  Include/Exclude patterns when rebuilding the shared runtime cache. Production
  scans, notifications, editor filtering, and AutoCategory consume compiled
  rules instead of recompiling on every item. Existing
  [regression cases](<../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/RuleTests.lua>) cover lazy rebuilds, compiled
  scan contracts, and current notification matching. Standalone raw-pattern
  helpers retain their separate contract; potential changes remain in E3.

- **AutoCategory integration and settings/editor polish (D11):** Closed by the
  author on 2026-11-04. Includes per-area Display/Priority orders and Hide/Show,
  movable Display-only Other, full profiles, centralized settings/profile tools,
  aligned editor navigation, Manage Tracking Show/Notify columns and visit-scoped
  Undo changes. The [master feature specification](FeatureSpecs/AutoCategoryIntegration.md)
  owns final behavior and documentation handoff; supporting plans, snag lists,
  screenshots and dated evidence are in the
  [AutoCategory archive](<AutoCategory>).
  Release approval and candidate evidence follow the publishing checklist
  separately; historical pending checks do not reopen this implementation.
- **AutoCategory built-in name collision repair (B5):** Promotes exact-case IC
  custom groups to ordinary built-ins while preserving effective patterns,
  display settings, and IC-owned AutoCategory order. Built-in/virtual name
  clashes fail before saved data is changed; AutoCategory-owned data is never
  migrated. The 220-test offline suite and 2026-11-15 in-game acceptance passed.
  See the current [feature specification](FeatureSpecs/AutoCategoryNameCollisionMigration.md)
  and archived [implementation plan](AutoCategory/BuiltInNameCollisionRepairImplementationPlan.md).

- **Item tracker flags / row options (C4):** Implemented and archived at the
  user's request on 2026-10-31. Aligned two-line Show/Notify controls open compact
  boxes for independent backpack/bank display, grouping, and Chat/HUD delivery.
  AutoCategory space collapses while integration is off. Schema 3 migrates
  existing profiles non-destructively and blocks incompatible older builds.
  All 99 isolated Lua 5.1 tests pass; the user confirmed downgrade rejection
  and the in-game acceptance tests passed on 2026-10-31.
  See the [feature plan](ItemTracker/RowOptionsSpecification.md) and
  [implementation and verification record](ItemTracker/RowOptionsImplementation.md).

- **Group-first tracker counts:** Keeps per-group item and aggregate counts in
  the scan snapshot, flattens repeated items only when both raw location counts
  match, retains source-labeled rows for differing counts, and preserves
  singleton group headers. Tim chose to retain group-count bookkeeping after
  the in-game A/B comparison. Merged to main on 2026-11-21; the remaining
  display and differing-source checks are recorded as pending, not passed.
  Specification archived at Tim's request on 2026-11-28 without certifying the
  unrecorded checks. See the [retained feature specification](TrackerGroupFirst/001%20TrackerGroupFirst%20-%20Specification.md),
  [archived implementation plan](TrackerGroupFirst/002%20TrackerGroupFirst%20-%20Implementation%20Plan.md),
  and [consolidated test results](TrackerGroupFirst/008%20TrackerGroupFirst%20-%20Consolidated%20Test%20Results.md).

- **Group pattern exclusions (C5):** Groups match at least one Include pattern
  and no Exclude patterns, without vetoing other groups or individual tracking.
  Includes appear before an Exclusions section, with native IN/OUT indicators,
  a separate swap button, and explanatory tooltips. Automated checks passed
  79/79 isolated Lua 5.1 tests, and the final editor visuals were approved in
  game on 2026-10-30. See the [feature plan](GroupMatching/PatternExclusionsSpecification.md) and
  [implementation and refinement record](GroupMatching/PatternExclusionsImplementation.md).
- **Inventory slot event filtering:** Filtered backpack, craft-bag, bank, and
  subscriber-bank listeners have automated coverage for lifecycle transitions,
  bag filters, duplicate prevention, and refresh debounce. See the retained
  [manual QA and diagnostic history](InventoryEvents/SlotEventFilterQA.md). The
  separate craft-bag stow observation is retained as optional idea F10 in the
  [master TODO tweaks section](../../../Tasks/TODO.md#section-f-tweaks-and-improvement-ideas).
- **Adaptive tracker sizing:** The item area uses a configurable visible-row
  budget, switches to single-line names before collapsing categories, and
  scrolls any remaining overflow while keeping the title fixed. This feature
  shipped in reviewed code and is considered verified. The isolated Lua 5.1
  runner passed 71/71 tests. See the
  [requirements](ItemTracker/HeightConstraintsOriginalProposal.md) and
  [implementation and verification record](ItemTracker/AdaptiveSizingImplementation.md).
- **Delta-only saved rules and lazy matching cache:** Built-in rules persist
  only edited names/flags and sorted pattern additions/removals. Group
  mutations and imports invalidate a shared compiled cache. Implementation,
  automated regression checks, and in-game acceptance are complete. See the
  [subtask log and implementation record](SavedVariables/DeltaOnlySavedVariables.md).
- **Adaptive tracker layout regression coverage:** The isolated Lua 5.1 suite
  exercises row-budget layout, wrapping fallback, category collapse, scrolling,
  profile/context changes, and bounded synthetic workloads. The full runner
  passed 71/71 tests on 2026-10-30.
- **Tracker visibility and smart positioning:** Keeps the tracker visible during bank, store, fence, and inventory interactions and adjusts its position to avoid UI overlap. Implemented in `Core/Events.lua` and `Tracking/ItemTrackerPanel.lua`.
- **Item and group editor switching:** Provides dual-layer group management and window switching while preserving geometry and the last-active tab. Implemented in `Tracking/EditPanelTabManager.lua`, `Tracking/EditPanelItemsTab.lua`, and `Tracking/EditPanelGroupsTab.lua`.
- **Profile selection and full copy:** Main Settings selects retained account/character profiles and replaces complete profile content after confirmation. See the [current profile contract](FeatureSpecs/AutoCategoryIntegration.md#main-settings-and-full-profiles); this supersedes the earlier item-editor list-copy workflow.
- **Context menu integration:** Supports tracked-item addition/removal and partial-stack banking transfers. Implemented in `Core/ContextMenus.lua`.
- **Currency grid columns and scene-aware panel layouts (1.7.2):** Adds
  configurable currency columns, scene-aware visibility and placement,
  per-character per-scene positions within the active profile, logout
  persistence, normal-position restoration, and position-reset/full-profile-copy
  integration. The 1.7.2 release review records `/ictest verbose copy` passing
  88/88, successful schema-10 migration checks, and the author's confirmation
  that migrated settings and positions looked correct and normal transfer tests
  passed. Tim confirmed Minion downloaded 1.7.2 on 2026-11-19. See the current
  [feature specification](FeatureSpecs/CurrencyGridColumnsFeatureSpec.md),
  archived [implementation plan](CurrencyGridAndSceneLayouts/CurrencyGridColumnsStandaloneImplementationPlan.md),
  and [implementation corrections and UAT record](CurrencyGridAndSceneLayouts/CurrencyGridColumnsPostImplementationBugFixes.md).
  The earlier [currency preferences specification](CurrencyPanel/CurrencyPreferences.md)
  remains the reference for the original currency panel.
- **Tracker right-click options:** Toggles empty-item visibility and multiline/single-line view from the tracker context menu. Implemented in `Tracking/ItemTrackerPanel.lua`.
- **Group header quality aggregation:** Colors group headers based on stocked items in the relevant storage locations, so excluded bank items do not affect backpack-only groups. Implemented in `Tracking/ItemTrackerPanel.lua`.
- **Rule-slug keying:** Stores rule settings by their underlying slugs while allowing display-name overrides. Implemented in `Tracking/ItemDatabase.lua` and `Tracking/EditPanelGroupsTab.lua`.
- **Expandable group rows:** Adds expandable group summaries with individual item rows. See the retained [implementation specification](ItemTracker/ExpandableGroupRows.md).
