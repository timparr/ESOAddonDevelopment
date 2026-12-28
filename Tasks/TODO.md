# Tim's ideas to turn into formal todos
quick 
# Suite Master To-Do List

Entries use addon-specific IDs; MAS IDs identify suite-wide work. Previous
letter-number IDs are retained in parentheses for historical references.
Sections retain their existing grouping; new items receive the next unused ID
for their addon or suite-wide work.

Selecting, specifying, planning, implementing, and accepting an item follows the
[feature development process](../Processes/FeatureDevelopment.md).

Completed AutoCategory and settings/editor work is documented in the
[master feature specification](<../AddOns/InventoryCompanion/Archived Plans/FeatureSpecs/AutoCategoryIntegration.md>),
with supporting plans and evidence in the
[AutoCategory archive](<../AddOns/InventoryCompanion/Archived Plans/AutoCategory>). It is no longer a
pending roadmap item.

The [settings/editor UI mockup](<../AddOns/InventoryCompanion/Archived Plans/prehistoric/SettingsUIUXMockup.md>)
is an unapproved proposal for discussion, not approved implementation scope.

**TPS001** is complete; see the [private tester records](../AddOns/TimsPrivateTestSuite/README.md).

**TPS002** is complete; see the archived [specification](<../AddOns/TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/001 TestingArbitraryApps - Specification.md>)
and [wash-up](<../AddOns/TimsPrivateTestSuite/Archived Plans/TestingArbitraryApps/003 TestingArbitraryApps - Post-Implementation Wash-Up.md>).

**LIB002** is complete and published; see the archived
[specification](<../AddOns/LibTimsUtilities/Archived Plans/UtilityLibrary/001 UtilityLibrary - Specification.md>),
[implementation plan](<../AddOns/LibTimsUtilities/Archived Plans/UtilityLibrary/002 UtilityLibrary - Implementation Plan.md>)
and [wash-up](<../AddOns/LibTimsUtilities/Archived Plans/UtilityLibrary/003 UtilityLibrary - Post-Implementation Wash-Up.md>).
IC's copy remains in use until the separately approved IC039 migration.

## Section A: 🛠️ In Progress & Immediate Tasks

- **QT001. QuestBlocker:** Maintain a list of quests to drop immediately,
  using the same `AbandonQuest` method as AutoAbandonContracts. Provide a UI
  listing the current character's active quests so the user can choose quests
  to block, plus hotkeys and UI to enable or disable the addon as a whole.
  Include equivalent previous/next quest hotkeys as separate actions, leaving
  QuestCycleHotKeys and its existing key bindings unchanged when both coexist.
  Specify list management, storage scope, handling of already-active quests
  and safeguards before implementation; add focused tests and the MAS Debug
  Key suite. The current [addon scaffold](../AddOns/QuestBlocker/README.md)
  does not refuse quests or modify AutoAbandonContracts.
- **QT002. QuestBlocker review-testing integration:** Expose the existing
  synthetic unit suite through TimsPrivateTestSuite without guided tests or UI
  triggers. See the [draft spec](<../AddOns/QuestBlocker/Current Plans/ReviewTestingIntegration/001 ReviewTestingIntegration - Specification.md>)
  and [provisional plan](<../AddOns/QuestBlocker/Current Plans/ReviewTestingIntegration/002 ReviewTestingIntegration - Implementation Plan.md>).
- **TPS003. Test and debug window:** One window in LibTimsUtilities for every
  addon's unit tests, debug tests, guided tests, results, logs, data setup and
  settings backup. Each addon owns its tests, and guided tests are lists of
  steps. First used for InventoryCompanion's price checks. Draft, not approved;
  see the [specification](<../AddOns/LibTimsUtilities/Current Plans/TestAndDebugWindow/001 TestAndDebugWindow - Specification.md>).
  If approved, it replaces IC034, IC041, NOM007 and FBG004.
- **AAM001. AssistantsAndMore:** Specify and implement hotkeys for assistants,
  mementos and companions, with focused tests and the MAS Debug Key suite.
  The current [addon scaffold](../AddOns/AssistantsAndMore/README.md) has no
  hotkey behavior and does not modify TimCollectibles. To be covered by KEY001
  instead of being built separately.
- **IC039. InventoryCompanion LibTimsUtilities migration:** With LIB002 now
  published, remove IC's duplicate shared utilities while retaining IC-owned
  interaction helpers, depend on the published minimum, verify behavior, and
  publish IC. IC's tester integration is separate work under IC041 and does
  not block this migration.
  See the [IC specification](<../AddOns/InventoryCompanion/Current Plans/LibUtilities/001 LibUtilities - Specification.md>),
  [implementation plan](<../AddOns/InventoryCompanion/Current Plans/LibUtilities/002 LibUtilities - Implementation Plan.md>)
  and [wash-up](<../AddOns/InventoryCompanion/Current Plans/LibUtilities/003 LibUtilities - Post-Implementation Wash-Up.md>).
- **IC041. InventoryCompanion review-testing integration:** Opt IC into the
  tester contract after classifying the safety of its unit and guided
  scenarios. Keep IC-owned results and preserve operation without the tester.
  Resolve whether this uses helpers delivered under IC039; see the
  [draft spec](<../AddOns/InventoryCompanion/Current Plans/ReviewTestingIntegration/001 ReviewTestingIntegration - Specification.md>)
  and [provisional plan](<../AddOns/InventoryCompanion/Current Plans/ReviewTestingIntegration/002 ReviewTestingIntegration - Implementation Plan.md>).
- **NOM007. AutoNomNom review-testing integration:** Expose the synthetic
  release suite through the tester, retain its 1,000-iteration/100 ms
  performance case, and explicitly declare no guided tests or UI triggers.
  See the [draft spec](<../AddOns/AutoNomNom/Current Plans/ReviewTestingIntegration/001 ReviewTestingIntegration - Specification.md>)
  and [provisional plan](<../AddOns/AutoNomNom/Current Plans/ReviewTestingIntegration/002 ReviewTestingIntegration - Implementation Plan.md>).
- **FBG004. Flobot's Blame Game review-testing integration:** Use the
  lightweight local Blame action and release suite as the additional provider
  for TPS002 selector validation; no social-chat output or unrelated cleanup.
  See the [draft spec](<../AddOns/FlobotsBlameGame/Current Plans/ReviewTestingIntegration/001 ReviewTestingIntegration - Specification.md>)
  and [provisional plan](<../AddOns/FlobotsBlameGame/Current Plans/ReviewTestingIntegration/002 ReviewTestingIntegration - Implementation Plan.md>).

FCO marker editing, Debug Key acceptance checks, installation identity,
selective-test isolation, Item Transfer Groups (D12), Group Pattern Filters
(D9) and Group Summaries (D11) are completed and archived; see the
[completed-work index](<../AddOns/InventoryCompanion/Archived Plans/CompletedWork.md>).
Actual schema-11 to schema-15 migration passed on 26 November 2026. Actual
schema-15 to schema-16 migration passed release UAT on 5 December 2026; other
unperformed D9 in-game checks remain identified in its archived records.
Normal F16 crafting/banking observation remains open under F16 below.

---

## Section B: 🐛 Bug Fixes (Pending)

- **MAS002. PersonalAssistant phantom inventory follow-up:** The installed full
  diagnostic patch is **NOT READY**: independent review failed because an
  ordinary fill followed by a same-item merge is rejected even after settlement,
  a material behavior regression. Offline test passes do not establish
  suitability; correcting this requires a serialization redesign. The
  [investigation record](PA-PhantomInventory/README.md) preserves the full
  patch and identifies the tested minimal diagnostic recovery. Leave runtime
  changes pending Tim's decision. The observations have been sent to the PA
  author; reassess after a reply or a PA update. A/B/A evidence implicates the transfer
  path but does not establish the underlying cause.
- **IC001 (B3). Item Transfer Edge Cases:** Audit and refine bank/chest transfer
  execution plans and stack merging helpers.
- **IC002 (B4). Account-Wide AutoCategory Initial Setup Choice:** Make the initial
  setup choice/completion account-wide rather than prompting separately for
  character profiles. During 1.6.3 migration UAT, Ja'Vazzir's integration worked
  while his character profile's `autoCategorySetupComplete` remained unset;
  Tyelron Radiantmantle also had initialized rules, items, and context orders
  without that flag. Preserve independent profile arrangements and hydrate
  newly initialized character profiles without reapplying a preset over
  existing choices. Include saved-schema/downgrade protection and migration
  tests if the stored contract changes.
- **IC003 (B5). Partial Craft Bag and Furniture Vault Transfers:** Add context-menu
  actions to withdraw one item, one 200-item stack, or all but one item from
  Craft Bag and Furniture Vault stacks into the backpack, plus Stow 1, N-1,
  or the full stack from eligible backpack stacks into the Craft Bag. See the
  [archived combined specification and implementation plan](<../AddOns/InventoryCompanion/Archived Plans/Plans/CraftBagAndFurnitureVaultWithdrawalsPlan.md>).
- **NOM002. AutoNomNom timer and debug mode:** Correct the nil update namespace
  (`nn.name` versus `nn.Name`) and ensure enabling debug logging does not stop
  the normal food-handling loop. Check registration failures and verify both
  debug states; actual ESO timer behavior remains untested.
- **NOM003. AutoNomNom manifest encoding:** Replace the invalid UTF-8 byte in
  the manifest comment and verify the manifest remains valid UTF-8 without a
  BOM.
- **NOM004. AutoNomNom global functions:** Remove the unprefixed messaging and
  snapshot globals without changing their behavior. The diagnostic review did
  not establish an actual collision with another addon.
- **NOM005. AutoNomNom saved-data validation:** Validate externally editable
  settings across profiles before the ZOS constructors, reporting malformed
  values and preserving unrelated data. Assess migration and schema protection
  before changing stored data; no live data loss was established.
- **NOM006. AutoNomNom restricted-state assessment:** Verify whether food use
  can run in restricted states not explicitly checked, including Tribute and
  the Crown Store, and address any confirmed issue. The diagnostic review did
  not test actual game behavior in those states.
- **FBG002. Flobot's Blame Game death listener:** Correct the conflicting
  `group` prefix and exact `player` filters on one event registration, while
  avoiding duplicate announcements if the local player has both tags. Verify
  actual player and group death-event delivery in ESO when testing is approved.
- **FBG003. Flobot's Blame Game saved-data validation:** Validate externally
  editable settings across profiles before the ZOS constructors, reporting
  malformed values and preserving unrelated data. Assess migration and schema
  protection before changing stored data; no live data loss was established.
---

## Section C: ✨ Quality of Life (QOL) & Tweaks

- **IC004 (C1). Tracker Panel UI Toolbar Additions:** Add dedicated toolbar buttons
  for **all-bank** mode and quick show/hide-zero filters.
- **IC005 (C3). Interaction Settings Control:** Add LAM options to individually
  configure whether the tracker snaps, hides, stays, or shifts on overlap for
  each interaction type (bank, store, inventory, fence).
- **IC006 (C4). Consistent Button Styles:** Update buttons across the addon UI to use
  the new button styles, preserving their existing actions and states. The four
  custom editor tabs are restyled; other addon UI remains to assess.
- **IC007 (C5). Column Heading Tooltips:** Add helpful tooltips to column headings
  where their purpose may not be obvious. Groups and Quick Transfers headings
  were addressed; other headings remain to assess.
- **IC008 (C6). Friendly Icon Names:** Give picker icons readable names and show the
  selected name instead of its texture path in the icon picker. Continue saving
  texture paths; show the path for older or custom icons without a known name.
---

## Section D: 🚀 Features Roadmap (Pending)

- **KEY001. Keybind Mapper (Idea):** A new addon that answers two questions:
  which keys are free, and what do S, Shift-S, Alt-S and Ctrl-Alt-S each do?
  It also sets bindings with modifiers, which currently means editing Votan's
  saved variables by hand. Not specified or approved for implementation.
  - **Window idea:** a clickable keyboard diagram. Shift, Ctrl and Alt buttons
    switch the whole board to show what is free with those modifiers. Clicking
    a key lists all eight combinations in a side panel, where a binding can be
    set or cleared.
  - **Points to settle:** an unbound combination may still clash in play
    (Shift-S while Shift is sprint and S is walk back); one key can do different
    things in normal play, menus and housing; UK and US layouts; mouse buttons.
  - **Votan's Keybinder:** use its saved data or methods, or do a similar job
    and stand alone. Undecided. Overlap is fine, as this addon does more.
  - **Decided 27 December 2026:** it replaces TimCollectibles, which stays
    published with no further releases. Planning chooses which of its functions
    to keep. Write it from scratch without copying tralce's or Votan's code.
    Existing users would need to set those hotkeys again.
  - **Lead to test in game:** `KEYBINDINGS_MANAGER:SetChordingAlwaysEnabled(true)`
    may make the game's own binding screen accept modifiers. TimCollectibles,
    rChat and FCO ItemSaver override `KEYBINDING_MANAGER` instead, which the
    local copy of the game source shows the binding dialog does not check.
- **IC009 (D1). Auto-Restock & Stack Balancer:** Add `targetCount` settings and
  `autoBalance` toggles to tracked items to automatically queue
  deposits/withdrawals upon opening a bank or chest.
- **IC010 (D2). Tamriel Trade Centre (TTC) Integration:** Integrate TTC pricing data
  and set a "valuable" item threshold for chat notifications.
- **IC011 (D3). Tracked Item List Sharing & Remaining Untracked Storage Coverage:**
  Discuss list-sharing requirements and whether untracked browsing should cover
  storage beyond backpack, bank, subscriber bank, and the optional craft bag.
  The existing Untracked filter already covers those bags; do not reimplement it.
  "All owned" storage beyond that scope is not established by the current scan.
- **IC012 (D6). Consolidated Gained Messages:** Buffer rapid-fire item pickups (under
  one second) into a single summary chat/HUD message.
- **IC013 (D7). World Chest Indicators:** Add persistent floating icons over known
  house chests showing nicknames and stack states.
- **IC014 (D8). Wizard's Wardrobe Integration:** Add gear set checks, quick deposit
  keybinds, and inter-character gear sync.
---

## Section E: 🏗️ Post-V1 Refactoring Tickets

- **IC015 (E1). Phase 1: Shared Utility Migration (`Core/Utils.lua`):** Extract string
  sanitization (`SanitizeText`), debounced action queues (`Debounce`), and
  wildcard pattern compilation (`CompileWildcards`) into centralized utility
  methods.
- **IC016 (E2). Phase 2: Naming Convention Standardization:** Standardize file names
  (e.g., renaming `EditPanelItemsTab.lua` to `ItemEditorWindow.lua`), XML root
  control tags, and refresh methods (`RefreshItemEditor()` /
  `RefreshGroupEditor()`) while clearly separating data rules from UI groups.
- **IC017 (E3). Standalone Matching Helper Review:** Production scanning, notifications,
  editor filtering, and AutoCategory already use precompiled runtime rules.
  `ItemMatchesRule` and `ItemMatchesAnyRule` still compile raw patterns for
  standalone calls; assess whether changing those helpers has any demonstrated
  benefit before refactoring. Do not repeat the completed runtime-cache work.
- **IC018 (E4). Modular Settings Panel:** Review the currency panel settings UI,
  which is already partially owned by `Tracking/CurrencyPanel.lua`, as a
  template. Discuss whether and how to modularize the remaining settings
  sections so the panel can be assembled from modules.
- **IC019 (E5). Addon Structure and Module Responsibilities:** Review the addon as a
  whole for duplicated responsibilities and modules that have grown beyond
  their intended scope. Identify consolidation or extraction candidates,
  including moving profile validation and migration out of
  `Tracking/ItemDatabase.lua` into a dedicated SavedVariables module. Preserve
  pre-constructor validation, all-profile migration, downgrade protection and
  unrelated saved data; verify existing behavior without changing the saved
  schema merely for a refactor. Discuss and plan any resulting changes before
  implementation.
- **IC040. Suite-wide timing-assumption audit:** Review maintained addons for
  delayed actions or polling that assume an asynchronous transition has
  finished. Start with IC's 50 ms group-dialog cursor resets and IC and
  AutoNomNom's 50 ms context-menu additions. Investigate actual ESO lifecycle
  events, hooks and state before replacing confirmed timing guesses; retain
  intentional pacing, debouncing and timeouts. Plan and test fixes without
  changing unrelated behavior.

---

## Section F: Tweaks and Improvement Ideas

Ideas considered during earlier planning but not included in the final release,
plus low-priority observations worth revisiting.
These are optional candidates for discussion, not committed implementation
tasks. Superseded approaches and closed proposals are not carried forward.
Entries are self-contained so useful ideas survive removal of the old plans.
They may be refined or discarded during future triage.

- **MAS003. BBCode editor (Idea):** A small editor for each addon's ESOUI
  ReadMe and changelog. Pick an addon, edit the text as it will look on ESOUI,
  and Save writes the BBCode source. Start as a page of its own; it could later
  become a pane in the workspace app. Until then, edits go through Word and are
  converted by hand.
- **IC020 (F1). Configurable Currency Grid Columns:** Promoted to active standalone
  task D10.3 after a fresh discussion; the integrated HUD-editor path remains
  abandoned.
- **IC021 (F2). Summed Character and Bank Currency Balances:** Offer a combined total
  for currencies held in both locations, distinct from the existing combined
  cell that displays the two balances separately.
- **IC022 (F4). Currency Panel Overlap and Visibility:** Broader panel repositioning
  and mode-specific visibility remain shelved beyond D10.3's settings-open
  overlay. Any additional behavior needs a fresh discussion. See the
  [D10 archive](<../AddOns/InventoryCompanion/Archived Plans/HUDLayoutAndVisibility/README.md>).
- **IC023 (F5). Currency Storage-Location Badges:** Explore small character/bank badges
  over currency icons, provided they remain readable at the compact grid size.
- **IC024 (F6). Tracker Pickup Highlighting:** Briefly highlight the tracked item or
  category receiving new inventory without changing category expansion.
- **IC025 (F7). Optional Open-on-Pickup Behavior:** Consider an opt-in setting to open
  the category receiving an item. Respect filters and manual choices, and
  handle multi-category pickup bursts without disruptive switching.
- **IC026 (F8). Collapse Categories on Login:** Consider an optional startup preference
  to begin with categories collapsed instead of restoring their saved expansion.
- **IC027 (F9). Editor Font-Size Adjustment:** Consider adjustable text size for item
  and group editor inputs if the corrected standard fonts are insufficient.
  The existing tracker title-size setting is already implemented and is not
  part of this idea.
- **IC028 (F10). Craft-Bag Stow Tracker Refresh:** Consider investigating the observation
  that backpack-to-craft-bag stowing produced no logged slot event or immediate
  tracker refresh. Harvesting directly into the craft bag and withdrawing to
  the backpack worked. Stowing was not tested against the older code, so this
  is not an established event-filter regression. Impact is minor, and another
  event may refresh the tracker shortly afterward.
- **IC029 (F11). Search Input Debounce:** Consider a short debounce (150-200ms) for the
  item editor's `FindBox` `OnTextChanged` handler only if a responsiveness issue
  is observed. No search performance problem has been reported.
- **IC030 (F12). Per-Character Tracker Placement:** Consider saving the item tracker
  window position separately for each character while keeping other settings
  account-wide.
- **IC031 (F13). Adapt to Combat:** Explore optional combat adaptations, including
  possible changes beyond panels and notifications. One idea is to extend the
  global panel-visibility control with **Show**, **Hide** and **Hide in combat**
  modes. Also consider independent
  controls for panel and notification areas/types, such as muting notifications
  while leaving panels visible. Detect combat entry/exit and restore the
  appropriate behavior without changing individual preferences. Discuss hotkey
  behavior, which areas are independently configurable, and whether suppressed
  notifications are discarded or summarized afterward.
  Separate future idea, not part of D10's current implementation scope.

- **IC032 (F14). Whole-Addon Gamepad Review:** Test the entire addon in gamepad mode,
  including scene visibility, panel positioning, settings/editors, and banking
  interactions. Identify and discuss fixes as separate follow-up work. D10.3
  preserves existing gamepad behavior; it does not add or repair gamepad support.

- **IC033 (F16). Tracker Drift Verification (Idea):** Two linked options arising from the
  unexplained 25 November tracker mismatch (see the Scanning Refactor plan).
  Start with [Find this file when Tim reports an F16 error](<../AddOns/InventoryCompanion/Archived Plans/prehistoric/Find this file when Tim reports an F16 error.md>)
  when presented with `Tracker mismatch logged - see TODO F16` or a
  `trackerMismatch` event; it records repeat evidence, diagnostic limits and
  the next-recurrence procedure.
  (a) Visible alert: IMPLEMENTED in DEV 25 November for the acceptance pass.
  A chat/HUD error "Tracker mismatch logged - see TODO F16" appears only when
  logging is on and the mismatch was recorded; the item-detail log entry holds
  the evidence. It is now shared by DEV and release; no runtime DEV-mode flag
  remains. Eligible sliced scans compare against a current incrementally
  updated index; synchronous scans do not, and absence of an alert does not
  establish a verified clean result. Expanded event-history capture is
  implemented; diagnostic format 4 additionally protects the first recorded
  incident and recent context until explicit Clear while logging continues.
  The investigation procedure requires verified archival before clearing
  live diagnostics to rearm capture. On 27 November, three captured incidents
  and an isolated reproduction identified a bulk-restack/full-update canary
  assumption, corroborated by PersonalAssistant stack timestamps. The approved
  correction records known bulk resyncs quietly while retaining the protected
  F16 alert for unexpected drift. All 375 offline tests pass and independent
  re-review is clear; in-game acceptance remains pending in the standalone
  investigation.
  Safe Debug Key acceptance checks now cover quiet resync, subsequent genuine
  drift, cancellation/synchronous replacement, yielded reruns and protected
  evidence without touching live inventory or diagnostics. Tim's 27 November
  in-game run passed all five F16 and three evidence checks, verified in the
  persisted report. Those executable implementation checks are complete;
  normal crafting/banking observations remain in the
  [retained closeout findings](<../AddOns/InventoryCompanion/Archived Plans/FCOItemSaverUI/003 FCOItemSaverUI - Post-Implementation Findings.md>).
  On 28 November Tim reaffirmed that F16 remains monitored by the canary, not
  a release blocker. Resolving it or waiting for crafting writs is not a release
  prerequisite. Normal-workflow observation remains unverified; with logging
  enabled, a new unexpected-drift alert triggers the documented investigation.
  Separate release approvals and candidate testing still apply.
  (b) Post-burst verification scan:
  one full scan shortly after a transfer or crafting burst settles, which gives
  more comparisons and a meaningful clean result. A scan that also replaces the
  index would hide the fault from the display, so decide deliberately whether it
  verifies and logs only or also heals; this needs a root-cause finding first
  and a spec change. Not started.

- **IC034 (F17). Debug Panel:** Specification/planning on `feature/debug-panel`, from
  TTC checkpoint `3594eec8`; implementation not authorized. A movable debug
  workspace for guided walkthroughs, quick setup actions, permanent test
  launchers and a log viewer replacing debug chat/HUD. Include settings
  backup/restore; settings retain only Debug Mode and panel launch.
  The current Debug Key advances the TTC guide or runs ordinary diagnostics;
  the panel will replace that immediate-run routing. R1 independent spec review
  and finding closure are complete. The utility-library work is now tracked
  separately as completed LIB002 followed by IC039; IC's utilities have not
  yet been migrated.
  AutoNomNom remains outside these two features and would need separate approval.
  The library is published and a multi-root workspace is set up.
  Plan/API review is pending. Explicit
  approvals and GO to code remain pending. See the
  [reviewed specification](<../AddOns/InventoryCompanion/Current Plans/DebugPanel/001 DebugPanel - Specification.md>),
  [implementation plan](<../AddOns/InventoryCompanion/Current Plans/DebugPanel/002 DebugPanel - Implementation Plan.md>)
  and [wash-up](<../AddOns/InventoryCompanion/Current Plans/DebugPanel/003 DebugPanel - Post-Implementation Wash-Up.md>).

- **IC035 (F19). Master Writ Filters:** Explore filters for completed master writs and
  their finished items, deferred from D9. Consider optional WritWorthy
  integration, offering its filters only when available. WritWorthy's completion
  record identifies the writ but does not persist the finished-item association;
  determine how to identify suitable items and handle unavailable saved
  conditions. A recorded completion does not prove the items remain in storage.
  Prior feasibility evidence is in the
  [group-filter spike](<../AddOns/InventoryCompanion/Archived Plans/GroupPatternFilters/004 GroupPatternFilters - Feasibility Spike.md>).

Source design history: [Currency Preferences](<../AddOns/InventoryCompanion/Archived Plans/CurrencyPanel/CurrencyPreferences.md>)
and [Currency Panel Implementation Plan](<../AddOns/InventoryCompanion/Archived Plans/CurrencyPanel/ImplementationPlan.md>),
plus [Adaptive Tracker Sizing](<../AddOns/InventoryCompanion/Archived Plans/ItemTracker/AdaptiveSizingImplementation.md>).

- **IC037. In-addon Information Panels (Unsorted Idea):** Explore information
  buttons explaining how to use each element and what it does, instead of
  relying on the manual.

## Section G: Abandoned / Not Pursuing

- **IC036 (D10). HUD Layout and Visibility:** D10.1 positioning, D10.2 bar visibility,
  and the integrated HUD-editor-dependent D10.3 approach were abandoned
  2026-11-15. Standalone D10.3 currency columns have since resumed as an active
  draft, separate from that HUD work. Historical documents remain in the
  [D10 archive](<../AddOns/InventoryCompanion/Archived Plans/HUDLayoutAndVisibility/README.md>); the active
  standalone plan and spec are linked under D10.3 above.

## Section H: Release Process

- **MAS001. Streamline the release process:** Identify the essential
  requirements for releasing these addons, including standalone libraries,
  and make the process proportionate to their risks. Review and relax the
  criteria for author-accepted failures on less important points, recording
  the actual outcome, risks and decision while distinguishing genuinely
  mandatory requirements. Consider both first and subsequent releases.

### Release process tests

Verify the shared release process during each addon's next actual release; no
special version-only release is required. Follow the normal review, testing and
approval gates. These TODOs do not themselves authorize a release or block
ongoing development.

- **IC038. InventoryCompanion release process test:** Verify the shared process
  during its next release.
- **NOM001. AutoNomNom release process test:** Verify the shared process during
  its next release.
- **FBG001. Flobot's Blame Game release process test:** Verify the shared
  process during its next release.
- **TC001. TimCollectibles release process test:** Verify the shared process
  during its next release.
- **LIB001. LibTimsUtilities release process test:** Verify the shared process
  when the implemented library is released.