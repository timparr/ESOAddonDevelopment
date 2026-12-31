# TTC integration: implementation plan

Status: APPROVED by Tim; independent plan review passed
TODO item: [D2. Tamriel Trade Centre (TTC) Integration](../../../../Tasks/TODO.md)
Spec: [TTC integration spec](<001 TTCIntegration - Specification.md>) - approved
Wash-up: [TTC integration wash-up](<003 TTCIntegration - Post-Implementation Wash-Up.md>)
Owner: Copilot, with Tim
Updated: 2026-12-11

This plan follows the [feature development process](../../../../Processes/FeatureDevelopment.md).
The spec is authoritative for product behavior. A preliminary independent review
of the previous placeholder plan informed this draft; it is not the independent
review of this completed plan.

For an implementing agent: use the [implementation tasks](#implementation-tasks)
and their task-specific supporting material below them. The work overview and
matching walkthrough explain the same design in plain English; they do not
replace those details. Historical review and
superseded investigations are evidence, not implementation instructions.

## Open questions

None. Q8 is resolved by following the existing keyboard-first AutoCategory
scope; gamepad is deferred to F14. The gamepad crafting investigation remains
historical evidence, not an implementation requirement.

Q6 is a safety policy rather than an open design question: before running an
older same-schema DEV build, restore a compatible verified backup unless that
specific build and workflow are verified safe for the actual feature data.
The tested older-reader cases and their limits are recorded below.

Before implementation, investigate only what is needed to resolve the open
questions. Readiness checks and their tests are implementation work, not a
separate investigation.

## Scope Creep Check

Expected files are provisional; add or remove a file here when investigation
changes ownership.

### Changed scope

| .lua file | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `Tracking\AutoCategoryIntegration.lua` | Register IC groups with AutoCategory and synchronize its seven context orders. | Add and remove an independently reversible TTC-only view, categories and matching; refresh availability and slot caches. | Temporary TTC category projection and restoration. | Yes: temporary view. |
| `Core\Init.lua` | Initialize saved data, modules and binding names. | Wire TTC initialization and binding name. | Initialize TTC dependency and view-strip lifecycle. | Yes: TTC startup. |

### No change in scope

| .lua file | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `Core\Constants.lua` | Define addon defaults. | Add account-wide TTC defaults. | None. | No. |
| `Core\Settings.lua` | Build settings and integration controls/dialogs. | Replace TTC placeholder with lifecycle, price and threshold controls. | None. | No. |
| `Tracking\ItemFilters.lua` | Define, validate and evaluate group filters. | Add TTC filter definitions and slot-value evaluation. | None. | No. |
| `Tracking\ItemDatabase.lua` | Validate/migrate saved profiles, resolve groups and match items. | Validate TTC state, preserve profiles, detect TTC-dependent inactive groups and invalidate them when state changes. | None. | No. |
| `Tracking\TrackingSnapshot.lua` | Build and refresh shared tracker/summary snapshots. | Refresh affected snapshots on TTC state or settings changes; add availability observation only if investigation shows it is needed. | None. | No. |
| `Tracking\EditPanelGroupsTab.lua` | Render and edit group conditions. | Show TTC choices, unavailable reasons and row texture. | None. | No. |
| `Core\RuleTests.lua` | In-game group-rule diagnostics. | Add isolated TTC matching and boundary cases. | None. | No. |
| `Project\Tests\SavedVariablesTests.lua` | Exercise saved-data validation and migration. | Add TTC schema, profile, malformed-data and older-reader checks. | None. | No. |
| `Project\Tests\RulePersistenceTests.lua` | Exercise saved group rules. | Add TTC filter persistence and inactive-rule cases. | None. | No. |
| `Project\Tests\GroupEditorTests.lua` | Test group editor controls. | Add TTC selector, icon and unavailable-state checks. | None. | No. |
| `Project\Tests\GroupTransferTests.lua` | Test group transfer selection. | Verify full-slot values and TTC filter matching. | None. | No. |
| `Project\Tests\ItemNotificationTests.lua` | Test item gain notification behavior. | Verify slot-aware TTC group notifications. | None. | No. |
| `Project\Tests\TrackerPanelTests.lua` | Test tracker, settings and prepared refreshes. | Replace placeholder assertions; verify TTC changes refresh consumers. | None. | No. |
| `Project\Tests\AutoCategoryIntegrationTests.lua` | Test AutoCategory projection and recovery. | Add temporary-view, ordering, rollback and restoration cases. | None. | No. |
| `Project\Tests\ItemTransferPanelTests.lua` | Test inventory keybind strip and scenes for Quick Transfers. | Reuse relevant strip mocks for TTC scene lifecycle where appropriate. | None. | No. |

### New Lua files

| .lua file | Origin | Intended responsibilities |
|---|---|---|
| `Core\TamrielTradeCentre.lua` | New adapter. | TTC readiness, validated price and potential full-slot value, settings transitions, TTC-dependent cleanup and invalidation. Proposed name. |
| `Tracking\TTCViewKeybind.lua` | New UI module. | Register and maintain the temporary-view strip button on verified inventory scenes. Proposed name and location; consolidate into an existing owner if investigation finds a better established lifecycle. |
| `Project\Tests\TamrielTradeCentreTests.lua` | New isolated tests. | Adapter, pricing, boundaries and lifecycle with synthetic TTC and slots. |
| `Project\Tests\TTCViewKeybindTests.lua` | New isolated tests. | Keybind scene, fragment, availability and activation lifecycle. |

Also update `InventoryCompanion.txt`, `Bindings.xml`,
`Project\Tests\Run-RuleTests.py`, and directly related publishing documentation.
`Core\InventoryScanner.lua`, `Banking\BankTransfers.lua`,
`Tracking\TrackingSnapshot.lua` consumers and `Core\Events.lua` already carry
slot identity into the common matcher; change those callers only if focused
tests reveal a necessary missing input. The separate inventory sort is a
possible stretch idea, not part of this implementation.

## Work overview

### Setup TTC integration

Connect to TTC and handle its availability (Task 1). Add
enable/suspend/turn-off controls and the price choice (Task 4). Clean up
TTC-dependent groups when integration is turned off (Task 3).

### Define bands (with UI)

Let the user set Trash and Treasure thresholds (Task 4). Calculate the
intermediate bands (Task 1).

### Assign filters to existing groups

Let users add Trash, Treasure and Unknown TTC filters to their normal groups,
alongside the existing patterns, filters and FCO labels (Task 2).

### Update group filters

Extend the existing group matcher to evaluate TTC filters (Task 3). Cache each
item's band and clear the cache when bands or the TTC price choice change
(Tasks 1 and 4).

### Swap out normal AC bands for TTC bands

When the temporary view is on, put TTC band groups first in the AutoCategory
projection. When it is off, project the normal groups and order again
(Task 5). Add the toggle to inventory screens (Task 6).

### Documentation

Update the user manual and changelog for TTC integration (Task 7).

### Testing and verification

After implementation, test the feature and verify it end to end (Task 7).

## Scan and group matching flow

The tracker scan already passes groups and items to the shared matcher. TTC
adds filter conditions to that flow; it does not add a separate scan.
Simplified prepared-scan flow:

1. Get active groups and the bags to scan.
2. Read the items in those bags.
3. Prepare FCO marker answers for the items where supported.
4. For each active group, and for each scanned item:
   - **Match the item against the group.**
   - If it matches, record the group against that item.
5. Build the tracked-item and group results from the matches and counts.
   Include individually tracked items even if they match no group.

The scan shares item facts between group checks for the same item. Other
callers, including AutoCategory, also use the shared matcher. In the temporary
TTC view, AutoCategory supplies temporary band groups to that matcher rather
than using a separate matching algorithm.

### Inside the group matcher

1. If the group is inactive or the item has no name, return no match.
2. **Check Include name patterns, FCO labels and item filters.** If none
   matches, return no match.
3. Check Exclude name patterns, FCO labels and item filters. If any matches,
   or an Exclude item filter cannot be evaluated, return no match.
4. Otherwise, return a match.

### Inside the Include check

The matcher stops as soon as one Include condition matches:

1. Check the group's Include name patterns.
   The prepared Lua patterns are matched against the item name, ignoring case.
2. Check the group's Include FCO labels.
   Compare the item's markers with the selected labels where supported, using
   the built-in FCO slot matcher where applicable.
3. **Check the group's Include item filters.**
   The shared filter evaluator checks each condition, including TTC filters.
4. If none matches, the item is not included.
   An unevaluable Include filter does not count as a match.

### Inside the Include item-filter check

1. Take each of the group's Include item filters in turn.
   Pass the condition and the item's facts to the shared filter evaluator.
2. Evaluate the condition for that item.
   The evaluator reads the facts needed for that filter; TTC filters use the
   item's TTC band as described below.
3. If the condition matches, include the item.
   Stop checking Include filters and continue to the group's Exclude checks.
4. If it does not match or cannot be evaluated, try the next filter.
   If none matches, the item is not included.

### Inside a TTC filter

1. Look for the item's band in the shared cache.
   Reuse it if present; otherwise ask the TTC adapter to classify the item.
2. On a cache miss, get the selected TTC price and calculate the full-slot value.
   Use the configured price preference and Average fallback, multiplied by the
   item's normal-slot maximum stack size.
3. Classify the value against the shared bands and cache the result.
   A completed lookup without a usable price is No Data; errors and unavailable
   dependencies are not cached as No Data.
4. Compare the band with the filter.
   Trash, Treasure and Unknown TTC match their respective bands; an internal
   middle-band condition matches its band's temporary group.

Use the slot's reported maximum stack size. The same evaluator is used for
Exclude filters, with the conservative handling of unevaluable results
described above.

## Implementation tasks

Proposed method names are design targets, not existing methods. Resolve the
open blockers and independently review the plan before implementation.
After the required approvals and GO, follow the dependencies rather than the
display order: Task 1, then Task 3; Tasks 2, 4 and 5 follow their stated
dependencies, followed by Task 6 and then Task 7. Consult the open questions
above and the task-specific supporting material below. The verification items
in Tasks 1-6 describe tests to run after implementation, not investigations
or tests required before coding.

### Task 1: Prepare account settings and TTC adapter

- **Depends on:** the price-validation contract and the Q6 verified-backup policy.
- **Files/methods:** create `Core\TamrielTradeCentre.lua` with
  `IsReady`, `GetReadinessReason`, `GetSlotValue`, `BuildTTCBands`,
  `ClassifyItem`, `Enable`, `Suspend`, `Resume`, and `TurnOff`; modify
  `Core\Constants.lua` defaults, `Tracking\ItemDatabase.lua`
  `PrepareSavedVariables`, `Core\Init.lua` `Initialize`, and manifest
  optional dependency/load order. These method names are provisional.
- **Readiness:** follow the existing FCO adapter's readiness and reason pattern.
  Declare TTC as an optional dependency and check that `TamrielTradeCentrePrice`
  exposes `GetPriceInfo` and an initialized `PriceTable.Data` table. Treat a
  missing dependency, API or price table as unavailable, with a reason; a
  completed lookup with no price is instead No Data. Check readiness after
  TTC loads and on relevant refreshes; test missing, unready and ready states
  and recovery.
- **Price and value:** `IsReady`/`GetReadinessReason` distinguish an
  unavailable TTC API or table from an item with no price. Query TTC's public
  `GetPriceInfo`: Prefer Suggested uses Suggested; Suggested Upper uses
  Suggested times 1.25; both fall back to unmultiplied Average. Accept finite,
  nonnegative prices, including zero and fractions. Report malformed prices
  and fall back where possible; a missing usable price is No Data, not zero.
  Multiply the selected unit price by the item's actual maximum stack size in
  a normal inventory slot, not the quantity held. Use the maximum reported by
  `GetSlotStackSize` for the supplied slot; a non-stackable item uses one and
  craft-bag items use their reported normal-slot maximum. Report lookup
  exceptions, invalid stack maxima and non-finite arithmetic as unevaluable,
  not No Data.
- **Bands:** the adapter owns `BuildTTCBands` and makes its result available to
  both filters and the temporary view, even when the view is off. Recalculate
  only when thresholds change. For Trash `t` and Treasure `T`, calculate
  `n = max(1, floor(log10(T / max(t, 1))))` middle bands and internal
  boundary `i = (t + 1) * ((T + 1) / (t + 1))^(i / n) - 1`, for
  `i = 1 ... n - 1`, rounded to the nearest whole gold. Trash is `<= t`,
  Treasure is `>= T`; middle bands cover the gap and an exact internal
  boundary belongs to the higher band. Fractional values remain valid.
- **Band cache:** `ClassifyItem(itemLink, bagId, slotIndex)` uses the shared
  bands and stores only the resulting Trash, Treasure, middle-band identity or
  No Data against the full item link in memory. On a hit, reuse that identity
  for group filters and AutoCategory rather than calling TTC again. Do not
  persist the cache or require cached unit prices or maximum stack sizes.
  Cache No Data only when a completed TTC lookup establishes no usable price;
  never cache unavailable dependencies, lookup errors or invalid stack
  maxima as No Data. Test whether the full item link identifies every TTC
  input and the portable maximum across contexts; if not, correct the cache
  key. Different links may use separate cache entries even for the same item.
- **Invalidation and wiring:** calculate bands even when the temporary view is
  off. Clear the band cache when bands are recalculated or the selected price
  choice changes; a normal `/reloadui` also discards it. Detect TTC
  availability or API/table replacement through the readiness checks above,
  invalidate the cache and affected consumers, and stop the view on loss.
  Do not assume arbitrary in-place external edits can be observed. Load the
  adapter before initialization and consumers; validate saved defaults before
  ZOS constructors and resolve readiness after TTC's load event. The adapter
  owns no duplicate persisted group state.
- **Verification:** use isolated fake TTC and slots for both price choices,
  fallback, zero, fractions, missing prices, unavailable TTC, malformed
  results, exceptions and numeric limits. Check maximum stack sizes 1, 20, 200
  and above 200; different held quantities and craft-bag holdings must use
  the same portable maximum. Check every boundary and its adjacent values.
  Count TTC calls to prove repeat classification and separate band checks hit
  the cache; verify No Data caching, no error caching, invalidation on
  threshold/band and price-choice changes, and dependency/data replacement.
  Migration tests prove all-profile atomicity, release downgrade rejection and
  same-schema DEV safety.

### Task 2: Add TTC filters to groups

- **Depends on:** Task 3's filter definitions and validation.
- **Files/methods:** modify `Tracking\EditPanelGroupsTab.lua`
  `PopulateFilterRow`, filter selection and `SaveFilterChange`; use
  `Tracking\ItemDatabase.lua` `UpdateRuleItemFilters` to save changes.
- **Contracts:** offer Trash, Treasure and Unknown TTC as Include/Exclude
  options on normal groups alongside existing filters. Display the agreed
  icon and unavailable reasons. Do not expose or save the temporary
  middle-band condition as a user-selectable filter.
- **Wiring/state:** editor selection -> `UpdateRuleItemFilters` -> existing
  saved group profile and rule cache/snapshot refresh. Preserve existing
  patterns, filters and FCO settings.
- **Verification:** editor tests for adding, removing and persisting each TTC
  option, Include/Exclude selection, unavailable choices and icon; verify
  existing group conditions remain unchanged.

### Task 3: Interpret TTC filters when matching groups

- **Depends on:** Task 1.
- **Files/methods:** modify `Tracking\ItemFilters.lua` definitions,
  `GetDefinitions`, `Validate`, `Evaluate` and facts; modify
  `Tracking\ItemDatabase.lua` `GetRuntimeRules`, `UpdateRuleItemFilters`,
  `ItemMatchesCompiledRule`, and profile validation where necessary. Add TTC
  invalidation/cleanup to the adapter; reuse
  `AutoCategoryIntegration.PreflightDeletedFCOGroups` and
  `ApplyDeletedFCOGroups` only after generalizing their contracts safely.
- **Contracts:** TTC filter conditions preserve existing Include OR and Exclude
  precedence; Unknown is a real match for an unpriced item, not an unevaluable
  exclusion. Determine inactivity from both TTC and FCO dependencies without
  discarding either. Invalid slot facts remain unevaluable rather than matching.
  Map Trash, Treasure and Unknown TTC filters to Task 1's cached Trash,
  Treasure and No Data identities; middle bands match none of these three.
  Add an internal-only TTC band condition for the generated middle-band
  groups, evaluated by the same `ItemFilters.Evaluate` path. Do not offer
  that condition in the group editor or persist it in user groups.
  The matcher evaluates the supplied runtime group regardless of its source;
  do not add special matching logic for temporary groups.
  `GetDefinitions` exposes display metadata and TTC availability for Task 2
  without weakening saved-filter validation.
- **Wiring/state:** Prepared scan `TrackingSnapshot.MatchIndexedGroups` and
  incremental scan `findMatchingRulesCompiled`, notification
  `HandleTrackedItemInventoryUpdate`, transfer candidate selection in
  `BankTransfers.lua`, and AC `MatchesRule` -> shared evaluator with bag and
  slot. State transitions invalidate rule and editor caches, update
  tracker/Summary consumers, event subscriptions and AC cache. Enable creates
  no groups; suspend/resume preserve all data. Turn Off uses the preflight
  contract above after explicit user confirmation.
- **Verification:** rule tests for all filters, include/exclude and combined
  FCO/TTC inactivity; slot-specific scan, transfer and notification tests;
  normal and temporary groups using the same evaluator and cached band;
  multi-profile cleanup, built-in position
  preservation and failed-preflight no-mutation tests.

### Task 4: Implement controls and threshold changes

- **Depends on:** Tasks 1 and 3.
- **Files/methods:** modify `Core\Settings.lua` `CreateSettingsPanel` and
  dialog registration; add adapter setters `SetPriceChoice` and
  `SetThreshold` (proposed), reusing existing settings refresh conventions.
- **Contracts:** controls show the two price preferences and agreed defaults.
  Threshold inputs accept integers only. Trash ranges from 0g to 1,000,000g;
  Treasure ranges from 1g to 2,000,000g. Valid crossing
  thresholds adjust the other by exactly 1 gold. Invalid input restores the
  prior values. Apply the pair atomically only after validating
  both and all numeric limits. Lifecycle dialogs preserve the existing explicit
  confirmation and destructive cleanup messaging.
- **Wiring/state:** LAM callbacks -> adapter setters -> account settings ->
  shared invalidation path from Task 3 -> rebuilt group and view results.
  Recompute the adapter's bands and clear its cache when either threshold
  changes, even with the view off. Clear the cache when the price choice
  changes. Do not invalidate for rejected inputs or write group configuration
  or normal category order.
- **Verification:** settings tests for fallback selection, strict threshold
  ordering, both crossings, Trash at 0g and rejection below 0g, fractional
  threshold rejection, other invalid input, the 1,000,000/1,000,001 crossing
  pair, Treasure at 2,000,000g, and immediate refresh.

### Task 5: Add the temporary AutoCategory view

- **Depends on:** Tasks 1 and 3; verified AC supported versions.
- **Files/methods:** modify `Tracking\AutoCategoryIntegration.lua`
  `BuildDefinitions`, plugin `MatchesRule`, `BuildPlans`,
  `ProjectAutoCategory`, `OnProfileChanged`, `OnEnablementChanged` and
  `ClearAutoCategoryItemCache` as needed. Add proposed operations
  `SetTTCViewEnabled`, `BuildTTCViewGroups`,
  `PrepareTTCViewProjection` and `RestoreTTCView`.
- **Contracts:** use Task 1's shared bands and cached classification:
  classify each usable item into exactly one price category, and no-price
  items into No Data. Label Treasure `TTC: Treasure`, Trash `Trash`, and
  middle bands with their whole-gold range and `(per full slot)`; use the same
  rounded boundaries for labels and matching. Use ordinary AutoCategory
  matching and hide behavior.
- **Projection:** create collision-checked, integration-owned temporary TTC
  groups and AC definitions, not permanent user groups. Give each temporary
  group the corresponding TTC filter, including Task 3's internal middle-band
  condition. Resolve these groups in the existing plugin's `MatchesRule` and
  call the ordinary `ItemMatchesRuntimeRule` group matcher; do not create a
  separate band-matching path.
  Feed a temporary order and participation plan through the existing
  `BuildPlans`/`PreflightAutoCategory`/`ProjectAutoCategory` machinery.
  Project Treasure, descending bands, Trash and No Data in both orders ahead
  of the normal AC and IC categories so the TTC view categorizes the
  inventory. Do not modify the saved IC orders during temporary projection,
  replace AutoCategory's matcher or invent a separate hidden-item policy.

  Projection pseudocode (for each context):

  ```text
  normalPlan = build the normal projection for all contexts
  if TTC is on:
      plan = normalPlan with independent copies of its orders
      for each context:
          prepend TTC categories to displayOrder
          prepend TTC categories to priorityOrder
      end for
  else:
      plan = normalPlan
  end if

  project the plan
  ```

  The copied orders belong to the in-memory projection plan, not the saved
  IC lists. Preserve the normal categories, their relative orders and their
  assignment settings. TTC definitions must be registered before projection;
  bands must outrank every normal assignment. `ProjectAutoCategory` currently
  writes its reconciled order to the IC profile, and `BuildPlans` currently
  expects ordinary members: change those paths to support temporary members
  without writing TTC entries into the saved normal orders or adopting
  previously projected TTC assignments as normal groups.
- **Restoration:** toggling off, profile changes, dependency loss and ordinary
  logout restore normal categorization through the existing projection using
  IC's saved normal orders. Remove only identifiable TTC definitions,
  assignments and their own collapse entries. After reload, the view starts
  off and normal reconciliation must recognize and clean up any remaining
  TTC assignments before interpreting them as ordinary groups.
- **Preservation and failure:** retain normal IC-owned and native AC
  assignment properties not represented in IC's order lists, using existing
  templates where applicable; prove the chosen cleanup preserves them.
  Preserve unrelated edits and report conflicts rather than silently
  overwriting them. Reuse the existing in-memory rollback for immediate
  projection failures. Verify account/character profile selection, cleanup
  timing and interrupted saves without assuming a separate journal.
- **Wiring/state:** keybind -> preflight -> project temporary categories and
  normal AC/IC assignments -> invalidate AC item hashes and refresh visible
  contexts. Settings changes recompute and reproject the temporary bands.
  Restore before switching IC or AC profile or disabling either integration.
  Install an AC `UpdateCurrentSavedVars` pre-hook to restore while
  `AutoCategory.saved.bags` and `collapses` still refer to the departing
  profile, before its existing post-hook reconciles the newly selected one.
  Verify both account-to-character and character-to-account switches with
  the view active, including no temporary entries in the profile left behind.
  Observe `AutoCategory.Enabled` through the actual AC refresh invoked by its
  toggle (including QuickMenu's captured toggle), plus a bounded availability
  poll while the view or keybind is active for other external changes. On loss,
  restore the view and refresh keybind availability; avoid recursive refresh.
  Invalidate `AC_hash` in active scroll entries and backing slot records
  before refresh. Use the existing AC integration and normal matching; do not
  install the previously explored matcher or collapse-handler overlays.
- **Verification:** compare 0/1, 0/2, 0/1000, 50/1000 and 1/100000 counts;
  test fractional values, both threshold equalities, every computed boundary
  and adjacent values. Exercise both orders, normal hidden-category priority,
  repeated toggles, settings/profile/dependency changes, reload/logout,
  temporary collapse entries, external edits, conflicts and interrupted
  projection/recovery with isolated saved data. Verify normal IC orders stay
  unchanged, normal categories cannot outrank TTC bands, and normal
  assignment properties survive; exercise both AC account-wide and
  character profiles and both saved-variable write orders.
  Exercise all agreed screens in game; if the existing AutoCategory path
  cannot cover a screen, stop for discussion rather than add new interactions.

### Task 6: Expose the keybind on inventory screens

- **Depends on:** Task 5.
- **Files/methods:** create `Tracking\TTCViewKeybind.lua` with proposed
  `Initialize`, `Refresh` and scene callbacks; add an action to `Bindings.xml`
  and display name in `Core\Init.lua` `Initialize`. Add the file to the
  manifest after integration and before initialization invokes it.
- **Contracts:** register the strip group once per active supported scene,
  remove it on scene hide, and make it available only with both integrations
  enabled and ready. Action toggles the same global temporary view, with an
  accurate on/off label; no keybind action changes settings when unavailable.
- **Wiring/state:** scene show/hide callbacks own strip presence; dependency and
  integration transitions call `Refresh`; callback invokes
  `AutoCategoryIntegration.SetTTCViewEnabled`. Inventory context changes do
  not reset the view. Candidate scene/list mappings, subject to runtime
  capability checks and in-game verification:

  | Input / scene | Active item view and refresh target |
  |---|---|
  | Keyboard `inventory` | `INVENTORY_FRAGMENT` and `CRAFT_BAG_FRAGMENT`; invalidate AC slot hashes and refresh the respective `PLAYER_INVENTORY` list. Craft bag is a tab, not a separate scene. |
  | Keyboard `bank`, `houseBank`, `guildBank`, `furnitureVault` | AC's corresponding `RefreshList` inventory type and backpack deposit view. |
  | Keyboard `smithing`, `universalDeconstructionSceneKeyboard` | AC crafting IDs 880, 881 and 882 for the visible deconstruction/improvement list; do not assume ID 880 refreshes them all. |

  Verify actual initialization, visible-list selection and keybind capacity
  for every mapped screen; identify other keyboard screens presenting an
  inventory item list and extend the map to cover them. Trade and stores are
  not automatically excluded. If an identified screen cannot be supported by
  the existing AutoCategory path, stop for discussion. Do not retain a stale
  strip group when scenes or modes change.
- **Verification:** mock scene/strip transitions, duplicate-registration and
  availability tests; in game, cover at least the backpack, craft bag,
  personal bank, house chest, guild bank, furniture vault, smithing and
  universal deconstruction, and every additional identified keyboard
  inventory screen. For each, record keybind availability, toggle and
  restoration after moving away; exercise repeated toggling.

### Task 7: Documentation and end-to-end verification

- **Depends on:** Tasks 1-6 and approved product wording.
- **Files/methods:** update directly related
  `Project\Publishing\Source Documents\UserManual.bbcode` and the working
  changelog; adjust `Project\Tests\Run-RuleTests.py` to load new modules and
  tests in the same order as the manifest. Add focused offline and in-game
  cases in the files listed above, using isolated synthetic state.
- **Verification:** run relevant filtered offline tests, then the existing
  offline suite as warranted after Tasks 1-6 are implemented. Record exact
  commands and results. After the
  required review and UAT approval, Tim checks real TTC/AC UI and the agreed
  inventories; synthetic tests must not mutate live inventory or saved data.

## Investigations for Task 1

**Q7 resolved for the implementation:** the read-only Debug Key report
compared two backpack stacks of Columbine (200 and 199 held) with one
craft-bag entry (2,217 held). `GetSlotStackSize` reported a maximum of 200 in
each context. Tim accepted that result for the full-slot calculation. The
backpack and craft-bag links differed, so they may have separate cache entries.
This sample does not prove the API or cache key for every item and context;
verify those as part of implementation testing.

### Current implementation and prior art

- `InventoryScanner.ReadSlot` uses `GetSlotStackSize(bagId, slotIndex)` and
  stores both current and maximum counts. `ItemMatchesRuntimeRule` receives
  item link, bag and slot from notifications, group transfers and
  AutoCategory. The Q7 sample above confirms the reported maximum for
  Columbine in the backpack and craft bag, not every item or context.
- Installed TTC 4.27.281.39281 initializes its region price table in
  `TamrielTradeCentrePrice:Init()` during its addon's load event.
  `GetPriceInfo` requires an Average entry; Suggested and Sales average may be
  absent. This is installed-version evidence, not proof of all supported
  versions or live refresh behavior. Suggested Upper is `SuggestedPrice * 1.25`.
  The public lookup returns no record when Average is absent; do not read the
  raw price table to recover an otherwise inaccessible Suggested field.
- DEV currently uses schema 17; the staged release uses schema 16. The existing
  schema-17 migration removes legacy `accountWideListBackup`. TTC Turn Off
  follows FCO's saved-profile cleanup and does not modify external backup files.

### Investigation evidence

Evidence dated 2026-12-11 used installed addon source and isolated `lupa.lua51` runtimes; no live saved variables or inventory were read or changed.

- **Q2, TTC price data:** installed TTC's public `GetPriceInfo` returned
  fractional and zero synthetic values unchanged, returned nil for a missing
  Average or price table, and also passed synthetic negative and string values
  through without validation. The two installed price-table snapshots contained
  61,380 EU and 58,954 NA records with Average; respectively 19,364 and 17,037
  had Suggested. Both tables contained fractional averages and suggestions,
  but no zero or negative values in these snapshots. Largest observed averages
  were 275,000,000g and 200,000,000g, well above the input thresholds.
  Snapshot observations do not establish all valid TTC inputs. Tim confirmed
  that an actual zero price is valid. Accept finite nonnegative numbers,
  including fractional values and zero, without capping prices at the
  configurable thresholds; report malformed values and use the agreed
  fallback when possible.
- **Q5, lifecycle and cost:** installed TTC selects a region and loads its
  price table from `TamrielTradeCentrePrice:Init` during its own addon-loaded
  event. Source search found no other built-in calls to the two region table
  loaders. `GetPriceInfo` turns an item-link string into item information using
  multiple ESO link APIs before table lookup; a nil result also occurs for
  missing items, so a ready table must be checked separately. Two isolated
  100,000-call prepared-item lookups took approximately 39ms each in Lua 5.1
  on this machine; these deliberately exclude item-link parsing and ESO calls,
  so are not an in-game performance result. The selected in-memory band cache
  in Task 1 avoids repeated lookups, but its actual in-game benefit remains
  unmeasured. Other TTC versions, external mutation and initialization
  ordering remain unverified.
- **Q6, earlier DEV:** loaded the actual prior schema-17 DEV reader from
  commit `d18c7faadaa33536742e9b89ca69a4f8e8d2bfa3` into an isolated Lua 5.1
  runtime. All 12 synthetic combinations of three proposed TTC filter IDs,
  Include/Exclude and account/character profiles were rejected as unknown
  filter IDs by `PrepareSavedVariables` before the saved structure changed;
  deep equality confirmed no mutation. A separate settings-only synthetic case
  was accepted and its unknown `ttcIntegration` table preserved during that
  preparation call. This does not prove complete startup, other old DEV
  revisions or the eventual implemented data shape are safe; repeat against
  actual feature data and constructors before reuse. Existing isolated test
  `python Project\Tests\Run-RuleTests.py --test-filter "Actual schema 16 release and DEV readers reject schema 17 in both globals without mutation"`
  passed 1/1 and checked addon Lua syntax. It tests the prior released and DEV
  schema-16 readers, not the as-yet-unimplemented TTC representation.

### Relevant technical decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| T1 | Adapter versus direct TTC calls in each consumer. | Centralize dependency, price, maximum stack size and availability contracts in the new TTC adapter; share per-item facts within matching. | PENDING technical approval. |
| T3 | Repeated TTC lookups versus session band caching. | Cache the resulting band by full item link in memory; share it between the filters and temporary view. Invalidate when bands are recalculated or the price choice changes. | AGREED 2026-12-11: Tim chose band-only caching and these invalidation triggers. Test key correctness, lifecycle and in-game cost during implementation verification. |
| T4 | New schema bump versus use the existing release's bump. | Extend schema 17 migration; released schema 16 must reject schema 17 without mutation. Test same-schema older DEV safety separately. | Prior schema-17 baseline passed the synthetic pre-constructor checks above; use the Q6 verified-backup policy until actual compatibility testing passes. |

### SavedVariables changes and migration

Proposed shape only; names are provisional and sample values are not real user
data:

```text
InventoryCompanion_SavedVariables_dev / InventoryCompanion_SavedVariables
  Default
    [account]
      ["$AccountWide"]
        version = 17                              retained release schema
        ttcIntegration = {                        NEW, account-wide table
          state = "off",                          off/enabled/suspended
          priceChoice = "suggested",              suggested/suggestedUpper
          trashMaximum = 50,                      integer
          treasureMinimum = 1000                  integer
        }
        trackedRules = { ... }                    retained account profile
        autoCategoryOrder = { ... }              retained account profile
      [characterId]
        version = 17                              retained
        useCharacterItemList = boolean            retained
        trackedRules = {                          retained; may be absent
          [ruleKey] = {
            itemFilters = {                       retained representation
              include = { { id = "ttcTrash" } },  NEW filter IDs
              exclude = { { id = "ttcUnknown" } }
            }
          }
        }
        autoCategoryOrder = { ... }              retained; may be absent
```

TTC settings are account-wide; filters use the selected existing group
profile. Temporary category definitions and assignments may be projected into
AutoCategory, but must not become permanent user groups or replace IC's normal
saved order. The view state is not persisted and no old-order journal is
proposed; Task 5 must verify that normal re-projection and cleanup preserve
other AutoCategory settings.

Extend `ItemDatabase.PrepareSavedVariables` candidate preparation and
validation for every account and profile before either ZOS constructor:
validate existing data, prepare defaults only for absent optional fields,
validate the `ttcIntegration` table and its recognized fields plus TTC filter
IDs, then apply after all profiles pass. Preserve unrelated data, including
unrelated table fields. Refuse malformed values with a contextual error and no
partial migration. Do not increment schema again during this release.
Prove release schema-16 rejection without mutation using its actual reader;
also prove older schema-17 DEV safety for the actual completed data shape.
Until that safety is established for the specific older DEV build, restore a
compatible verified DEV backup before running it against feature-era data.
When the release schema changes, actual older-schema SavedVariables migration
UAT remains required under the release process.

### TTC and saved-data contracts

- TTC and ZOS are external boundaries: distinguish a missing/unready
  dependency from an item with no usable price. Validate API shape, numeric
  price and normal-inventory stack maximum; use the agreed Suggested-to-Average fallback. An item
  without either usable value matches Unknown TTC/No Data, not zero. TTC
  unavailable instead makes dependent groups inactive and disables the view.
- **Readiness contract:** declare `TamrielTradeCentre` as an optional manifest
  dependency; require the supported `GetPriceInfo` function and a ready
  installed-version price table with a `Data` table. An absent dependency,
  uninitialized/missing table, or unsupported external API shape is
  unavailable with a reason, not an unpriced item. Recheck after addon load
  and player activation and at normal matching/refresh entry points, so an
  initially unready table is not permanently cached as absent. Schedule
  downstream availability invalidation outside an in-progress match. Check
  the required external API and data shape rather than assuming that evidence
  from the installed TTC version covers every version.
- **Refresh:** Task 1 specifies the band cache and its invalidation. The
  installed TTC loads its region table at initialization; a normal
  `/reloadui` reloads the data and clears the in-memory cache. File updates
  are not claimed to change the running table.
  At player activation, profile and integration changes, view entry and normal
  matching/refresh entry points, compare readiness and the external API,
  price-table and `Data` table identities. Schedule one downstream cache and
  consumer invalidation on a detected change; stop an active temporary view on loss.
  Do not assume observation of arbitrary in-place external edits to TTC's
  internal table; installed TTC's own loader does not perform live refresh.
  Tests must cover replacement and loss of the external table and recovery;
  actual reload behavior and in-game lookup cost remain acceptance evidence,
  not pre-code test results.
- A usable price is a finite number greater than or equal to zero; fractional
  values remain valid. Missing optional Suggested or a missing price record is
  ordinary no-price data. Report a present negative, non-numeric or non-finite
  price as malformed and treat it as unusable, falling back from Suggested to
  Average when possible. Suggested Upper must also remain finite.
- Record/report malformed external and saved data using existing warning or
  error mechanisms; do not convert broken addon-owned state to success.
- If an external TTC lookup throws, report the failure and treat that slot's
  evaluation as unevaluable, not Unknown, zero or a successful match. Preserve
  the existing conservative Include/Exclude handling of unevaluable filters.
- Multiply the chosen unit value by the actual normal-inventory maximum stack
  size, including for craft-bag slots; do not use the quantity held or assume
  every stackable item has a 200-item maximum. Apply the same result to filters
  and the temporary view. Test the API and craft-bag contract with the feature;
  report an unavailable or invalid maximum as unevaluable, not Unknown or a
  fabricated price. Report non-finite arithmetic as an evaluation error.
  Threshold and band calculations must remain finite.

## Investigations for Task 2

### Filter-row texture

The planned TTC filter-row icon is the existing ESO texture
`esoui/art/tradinghouse/tradinghouse_sell_tabicon_disabled.dds`. This is a
group editor UI icon, not a new icon-picker choice or Summary Panel texture,
so picker catalog and Summary bounds changes are not needed. In-game visual
verification is PENDING; revisit the icon if its appearance is unsuitable.
See the [texture instructions](../../../LibTimsUtilities/DevDocs/README.md).

## Investigations for Task 3

### Current implementation and prior art

- `ItemFilters.NewFacts` creates per-slot facts and `Evaluate` returns true,
  false or nil. `ItemDatabase.ItemMatchesCompiledRule` combines filter results
  with patterns and FCO markers; a nil exclusion fails closed. The prepared
  scan's `MatchIndexedGroups` and the incremental `findMatchingRulesCompiled`
  share one facts object across group checks for each item.
- `GetRuntimeRules` currently derives inactivity from FCO groups or marker
  conditions only. TTC filters require separate detection, including rules that
  also depend on FCO. `FCOItemSaver.TurnOff` selects marker groups, so invoking
  it cannot perform TTC cleanup.

### Refresh and cleanup contracts

- TTC settings or availability changes invalidate group/runtime facts,
  snapshots and AutoCategory item caches; rebuild through existing refresh
  paths. A missing TTC price is not itself a dependency failure.
- Turn Off preflights every affected profile and external AutoCategory cleanup
  before mutation. Remove TTC-dependent custom groups, reset affected
  built-ins, retain their AC positions, preserve unrelated groups and FCO
  configuration, and handle profile-key collisions/survivors. Follow the FCO
  cleanup scope and leave external backup files untouched. Suspend and
  unavailability preserve configuration.

## Investigations for Task 4

### Relevant technical decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| T5 | Four top-level TTC settings versus one integration table. | Group the account-wide TTC settings under `ttcIntegration`; FCO currently has only one top-level integration-state field. | Tim approved the plan on 2026-12-11. |

The remaining settings and threshold contracts are in Task 4 and its Task 1 dependencies.

## Investigations for Task 5

Historical Q8 gamepad crafting evidence is grouped with the
[Task 6 screen investigation](#inventory-screens-and-refresh-evidence).

### Current implementation and prior art

- `AutoCategoryIntegration` registers plugin definitions, builds plans for
  backpack, bank, guild bank, house bank, crafting station, craft bag and
  furniture vault, and projects assignment order with rollback on failure.
  `ProjectAutoCategory` writes `profile.autoCategoryOrder`, while AutoCategory
  reads its own saved bag assignments. Reuse that projection for the
  temporary view while keeping IC's normal saved orders unchanged; rebuild
  the normal projection after the view ends. Its existing in-memory rollback
  alone does not survive reload.

### Relevant technical decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| T2 | Reuse existing category projection versus intercepting AutoCategory matching. | Build the normal projection, then prepend TTC categories to in-memory copies of its orders without modifying IC's saved normal orders. Restore by projecting the normal orders. Do not introduce a separate matcher, hide policy or old-order journal. | Tim confirmed this approach on 2026-12-11; cleanup, preservation and final plan approval remain PENDING. |

### Temporary-view preservation contract

- Temporary view must not persist altered normal orders or leave owned
  categories after off, reload, logout, dependency loss, profile changes or
  a failed transition. Preserve unrelated external changes; surface failure
  if a safe return to normal projection is impossible.

### Superseded overlay investigation (historical only)

This investigated a rejected approach. It is not an implementation instruction.

- **Q3, historical overlay investigation (superseded by T2):**
  AutoCategory 4.5.2 keyboard and gamepad code calls
  `AutoCategory:MatchCategoryRules`, which returns match, name, matching
  priority, display priority, bag type and hidden state. An isolated Lua 5.1
  probe wrapped the actual installed method and substituted a temporary
  result in seven synthetic contexts; the saved bag-rule lists remained
  unchanged, and an intervening normal-order edit was visible after toggling
  off. This is a feasibility probe, not the finished implementation. In
  particular, the probe did not exercise actual UI, other addons or recovery.
  AutoCategory's header code calls `SetCategoryCollapsed`, which writes to
  `saved.collapses`; a safe runtime-only design must also isolate temporary
  category collapse state and prevent collisions with ordinary categories.
  The installed method's bag-conversion helper is local, so any wrapper using
  its result must correctly preserve all six returns and special-context
  handling. Calling the original method also evaluates normal rules and can
  write normal collapse entries; a method wrapper alone does not prevent those
  side effects. AutoCategory's keyboard header click and context-menu handlers
  retain a local collapse-setter alias and write through it directly. Replacing
  the public setter alone therefore does not isolate a temporary header's
  collapse state: an isolated test of the actual installed click handler
  persisted a synthetic temporary category even with the public setter
  replaced. A separate isolated candidate intercepted temporary header clicks
  and menus, kept their collapse state in memory, and passed normal header
  actions through after disabling. That used simulated wrappers and menu
  callbacks, not ESO hook registration or a live UI, and does not settle
  collisions or interactions with other addons. This does not establish
  recovery safety for the selected projection approach.
  A combined Lua 5.1 probe subsequently used the installed matching method
  and header handlers with simulated wrappers: three toggle cycles over seven
  synthetic contexts preserved normal bag rules and collapse entries,
  isolated temporary click/menu changes, ignored a stale menu callback, and
  preserved concurrent normal edits. This is still not an ESO or
  other-addon compatibility test.

## Investigations for Task 6

### Current implementation and prior art

- Quick Transfers installs a strip group on `bank` and `houseBank` scenes.
  That is prior art for strip registration, not proof of all inventory scenes.

### Inventory screens and refresh evidence

Evidence dated 2026-12-11 used installed addon source and isolated `lupa.lua51` runtimes; no live saved variables or inventory were read or changed.

- **Inventory scene mapping:** the public ESO UI source at revision
  `f819c808d57e237707c76e7b52518e2589c9e191` creates keyboard storage scenes
  `bank`, `houseBank`, `guildBank` and `furnitureVault` in
  [inventory.lua](https://github.com/esoui/esoui/blob/f819c808d57e237707c76e7b52518e2589c9e191/esoui/ingame/inventory/inventory.lua).
  Its [inventory menu](https://github.com/esoui/esoui/blob/f819c808d57e237707c76e7b52518e2589c9e191/esoui/ingame/inventory/inventorymenubar.lua)
  treats the craft bag as a fragment/tab rather than a separate storage
  scene; the menu refers to the `inventory` scene.
  [Smithing](https://github.com/esoui/esoui/blob/f819c808d57e237707c76e7b52518e2589c9e191/esoui/ingame/crafting/keyboard/smithing_keyboard.lua)
  uses the `smithing` scene; universal deconstruction uses
  `universalDeconstructionSceneKeyboard`. Gamepad sources identify
  `gamepad_inventory_root`, `gamepad_banking` (including house banks and the
  furniture vault), `gamepad_guild_bank`, `gamepadTrade`, `gamepad_store`,
  `universalDeconstructionSceneGamepad`, and distinct smithing mode scenes
  such as `gamepad_smithing_deconstruct` and `gamepad_smithing_improvement`.
  Public source also identifies `gamepad_smithing_refine`,
  `gamepad_alchemy_creation`, `gamepad_enchanting_creation`,
  `gamepad_enchanting_extraction`, `gamepad_provisioner_fillet` and
  `retrait_gamepad`; their crafting inventory classes inherit
  `ZO_GamepadCraftingInventory`, whose methods installed AutoCategory hooks.
  AutoCategory also hooks gamepad trade and store item lists. This is source
  evidence for candidate scenes, not proof every listed screen displays an
  affected list or that registration and refresh work there.
- **Refresh and external enablement:** installed AutoCategory
  `RefreshCurrentList` uses its keyboard `RefreshList` paths, including
  separate IDs 880, 881 and 882 for deconstruction, improvement and universal
  deconstruction. IC's existing seven-context `RefreshContexts` uses only
  880 for crafting and is not evidence that the other crafting lists or
  gamepad screens refresh. Public ESO gamepad source exposes separate
  inventory/craft-bag list refresh methods, bank lists, guild-bank refresh,
  crafting `PerformFullRefresh`, trade inventory refresh, and store
  component refresh. Map the active list to its appropriate refresh rather
  than assume the keyboard helper covers it. AutoCategory's external
  `AC_Binding_ToggleCategorize` changes `AutoCategory.Enabled`; its optional
  QuickMenu integration can capture the original function, so hooking only the
  later global function is insufficient to detect every toggle. An isolated
  probe of the installed keyboard change detector confirmed that setting the
  actual row's `AC_hash` to nil triggers reevaluation; it did not establish
  which live scroll rows share backing slot data or exercise refresh.
- **Gamepad crafting aggregates (historical; outside initial scope):** ESO's
  [virtual-stack builder](https://github.com/esoui/esoui/blob/f819c808d57e237707c76e7b52518e2589c9e191/esoui/ingame/inventory/inventory.lua)
  retains the first contributing bag/slot but sums the displayed quantity
  across contributing slots. Its gamepad crafting inventory passes that
  bag/slot and aggregate quantity to `GenerateCraftingInventoryEntryData`
  without `slotData`. Installed AutoCategory only invokes its matcher when
  `slotData` exists, so a `MatchCategoryRules` wrapper alone misses these
  virtual rows. This is a limitation of the existing AutoCategory path, not
  permission to introduce a separate matching hook. An isolated probe confirmed
  the installed entry generator skips the match; actual gamepad display
  remains untested.

## Investigations for Task 7

### Verification and acceptance mapping

The spec's criteria are approved. No verification result is
claimed.

| Spec criterion | Tasks | Offline verification | Required in-game evidence | Result |
|---|---|---|---|---|
| AC1-AC2: price, fallback, Unknown and full-slot value | 1, 3 | Adapter and rule cases, including stack limits, fractional and missing values | Real TTC prices and normal/craft-bag stack limits | PENDING |
| AC3: settings and threshold adjustments | 1, 3, 4 | Validation, atomic crossing and affected consumer tests | Settings UI and updated group results | PENDING |
| AC4-AC5: group rules and workflows | 2, 3 | Editor, scan, notification and transfer cases | Displays, notification and approved ordinary transfer checks | PENDING |
| AC6-AC8: bands, labels, order and toggle | 1, 5, 6 | Numeric boundaries, seven contexts, lifecycle and recovery | Inventory screens, craft bag, visual ordering and restoration | PENDING |
| AC9: integration lifecycle and cleanup | 1, 3, 4 | All-profile preservation, cleanup and preflight failure | Lifecycle and visible inactivity | PENDING |
| AC10: SavedVariables compatibility | 1-5 | Old release reader, old DEV reader, malformed/multiple profiles | Actual older-schema backup migration UAT when required | PENDING |

### Independent plan review

**Interim Q3 design check:** `ttc-overlay-design-review` (independent
rubber-duck agent), 2026-12-11. Reviewed plan SHA-256
`9C86711B39F380EDB1F37B81F886351B2FF284DC6E54B90532D0AB4E49408146`.
This reviewed a superseded overlay, not the selected projection approach,
and was not the final independent plan review. Its collapse-state, priority,
cache and screen-coverage findings remain relevant to the new design. The
user resolved the hidden-item question in spec D35. Independently re-review
the revised design.

**Preliminary review:** `ttc-plan-review` (code-review agent), 2026-12-10,
reviewed the uncommitted provisional spec and placeholder plan before this
rewrite on `feature/ttc-integration`. The documents had no commit identity;
the reviewed plan contained pending scope, migration and task sections.

| Finding | Evidence | Resolution / re-review |
|---|---|---|
| Spec decisions, measurable criteria and approval were pending. | Spec Q20 and approval section at review time; feature process gates. | Q20 and Q27-Q30 resolved; draft criteria added after independent spec review, with approval still PENDING. |
| Plan lacked scope, contracts, tasks, wiring and verification mapping. | Prior plan's pending sections. | Draft sections and source-backed tasks added above; final independent review PENDING. |
| FCO inactivity and Turn Off do not automatically cover TTC filters. | `GetRuntimeRules` and `FCOItemSaver.TurnOff`. | TTC-specific detection, preflight and cleanup planned; Tim confirmed FCO's saved-profile scope for TTC. |
| Temporary view and all-screen keybind lacked safe lifecycle and restoration. | AC `ProjectAutoCategory` persists order; Quick Transfers uses only two scenes. | Tasks 5-6 cover projection, cleanup and keyboard-screen verification; gamepad is deferred under F14. |
| External API, numeric boundaries and schema safety lacked contracts. | TTC lookup and `PrepareSavedVariables`. | Price validation and readiness are specified in Task 1; Q6 has a verified-backup policy while actual feature-data testing remains pending. |

**Independent review:** `ttc-plan-independent`, 2026-12-11. Reviewed spec
SHA-256 `87B4664052D6B80FF28D3C6ACF7F9021DE4AE4A01E3D7C3440E0843B6CDCC21D`
and plan SHA-256 `A3329D3128530291C848EB4D28B43946DFD5607BA1190C161599C90C010BBD15`.
The reviewer found that the AC profile-change callback occurs after the
profile switches, and that hooking the global toggle misses QuickMenu's
captured function. Task 5 now specifies pre-switch restoration and an
observer of AC's actual enabled state.

**Focused re-review:** `ttc-plan-independent`, 2026-12-11. Reviewed spec
SHA-256 `55F7824C015D29F9148E8C5DAF86C0A6E8C89D45FBC8F7FBA86BAD3DAA573C7C`
and plan SHA-256 `F85CA40F931F335D95147DBC6C0C18A7D431000CBDB4D8D52375C54B8DB54CEA`.
The reviewer confirmed both lifecycle corrections against installed AC
source and found no remaining blockers.

### Approvals

- Explicit spec approval: Tim confirmed his prior GO, 2026-12-11.
- Explicit plan approval: Tim approved, 2026-12-11.
- Explicit GO to code: Tim directed implementation after review, 2026-12-11.

### Implementation record and deviations

- Implemented the TTC adapter, price validation and band cache, full-slot
  classification, account-wide settings, group filters, controls, shared
  profile cleanup, temporary AutoCategory projection and keyboard keybind.
- The temporary projection restores normal assignments before a profile
  switch or player deactivation. If the player activates again without
  logging out, it resumes only while both integrations remain available;
  logout and reload discard the in-memory request.
- Added ownership-based cleanup, projection rollback, explicit normal-order
  edit preservation and AutoCategory cache invalidation. The keybind follows
  named keyboard scenes and the shared inventory fragment; actual scene
  delivery, rendering and strip capacity remain in-game checks.
- Screen-coverage discovery: installed AutoCategory's keyboard `prehookSort`
  explicitly returns without categorizing `INVENTORY_QUEST_ITEM`. Tim directed
  the obvious decision on 2026-12-11: leave quest items uncategorized while
  retaining the toggle on the inventory screen.
- Independent focused spec review (`ttc-quest-clarification-review`,
  2026-12-11): PASS, no confirmed blockers; verified the installed AutoCategory
  exclusion and consistency with the all-screen toggle requirement.
- Updated the TTC manual and cumulative changelog. Independent code review
  passed; approved in-game acceptance remains outstanding. Do not treat
  offline results as feature acceptance or release readiness.

### Independent code review and verification

- Independent code review and focused re-review: `ttc-implementation-review`
  (code-review agent), 2026-12-11, found no significant issues. The reviewer
  confirmed both untracked implementation files were included. Reviewed HEAD:
  `db439fa7d52ef8aa414ba6ed127da849aa5732e2`; reported complete working-tree
  diff Git blob: `bafc41bf7291e70a09d05be29ba6a818edbf98e1`. The focused
  re-review included the later filter-availability, shared-fragment and
  deactivation/reactivation changes. Reviewed Git blobs for those implementation
  files: `EditPanelGroupsTab.lua` `9a80ad34b35b370c35e8cce7dc7eaf48ec1e5af2`;
  `TTCViewKeybind.lua` `02a627330553f0572b57975463b07c8829b52c41`.
  The new TTC adapter's reviewed Git blob was
  `034606758ef66cd2e128318ac49312da870fc75a`.
- `python Project\Tests\Run-RuleTests.py`: 599/599 isolated tests passed;
  addon Lua syntax checked with Lua 5.1. Synthetic tests do not touch live
  inventory or SavedVariables.
- `python Project\Tests\Run-AutoCategorySpike.py`: 31/31 harness tests passed
  against the installed AutoCategory modules with UI boundaries mocked. Its
  historical top-slot experiment printed FAIL for heading order; the harness
  checks the diagnostic rather than asserting that experiment passes.
- Actual `v1.10.0` release reader rejected schema-17 TTC data without
  mutation. The pre-TTC schema-17 DEV reader rejected each TTC filter ID
  without mutation and preserved TTC settings on initialization when no TTC
  filters were present. Other same-schema DEV editing workflows are not
  established safe; use a compatible verified backup unless the actual
  workflow and data are verified.
- In-game rendering, actual event delivery, all keyboard inventory contexts,
  real TTC data and the applicable older-schema backup migration remain
  unverified. In-game checks and acceptance require Tim's approval.

### Acceptance and handoff

- Approved in-game test scope: PENDING
- Actual Tim-reported results: PENDING
- Explicit feature acceptance: PENDING
- Current spec, user docs, TODO, completed-work index, and archive links updated: PENDING
- Commit/merge authorization and outcome: PENDING
- Release: separate process; not authorized by feature acceptance.
