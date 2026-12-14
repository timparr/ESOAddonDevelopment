# Quieter Panels and Quick Controls: implementation plan

Status: Completed and archived 2026-12-03; historical implementation record
Completed TODO items: [F3, F15, F18 and D5](../../../../Tasks/TODO.md)
Spec: [001 QuieterPanelsAndQuickControls - Specification.md](<001 QuieterPanelsAndQuickControls - Specification.md>) (approved 2026-12-02)
Owner: @Tim-P
Updated: 2026-12-02
Inspected source baseline: `main`, `911d553c`

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
Focused spec re-review identified a capacity-row grouping question; Tim
confirmed that capacity rows follow the same behavior as currency rows.
Independent focused re-review found no material inconsistency in that
correction. Tim approved the plan and gave a conditional GO to code; independent
plan review findings have been resolved. Tests remain pending.

## Current implementation and prior art

- [Core/Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>) initializes the diagnostic log and
  FCO groups, calls `PrepareSavedVariables` before the two ZOS constructors,
  validates profiles, initializes helpers/resources and panels, creates
  settings, completes layout, then registers demand-based events.
- [Tracking/ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>)
  validates and stages every saved profile before committing migrations.
  `GetSettingsProfile` chooses account or character settings;
  `RefreshProfileSettings` refreshes bars, currency, tracker, layout and events.
  Rule display values are sparse overrides of
  [Core/Constants.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Constants.lua>) and are normalized;
  changing baseline constants would alter existing users' effective choices.
- [Tracking/CurrencyPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>)
  prepares currency preferences, renders currency/capacity entries, records
  notification baselines and owns currency notifications. The zero-balance
  setting hides a currency row only when all selected locations are zero.
  `ShowCurrencyNotification` and `ShowCurrencyTransfer` currently send both
  chat and HUD; currency notification enablement is independent of panel rows.
- [Core/Events.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>) shares inventory, currency and
  capacity listeners between panels, bars and notifications. It prunes queued
  refreshes when their consumer predicate becomes false.
- [Tracking/PanelLayout.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/PanelLayout.lua>) centrally
  applies visibility, with special scene and gamepad preview paths; panel
  refreshes also write hidden state before asking layout to update.
  [Banking/ProgressBarResources.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/ProgressBarResources.lua>)
  prepares missing bar settings and normal layouts;
  [Banking/ResourceProgressBars.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/ResourceProgressBars.lua>)
  initializes and refreshes the controls.
- [Core/Settings.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Settings.lua>) owns the top-level LAM
  controls. [Bindings.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Bindings.xml>) routes keybinds to addon
  endpoints, and `Initialize` registers their display names.
- [Tracking/EditPanelTabManager.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelTabManager.lua>)
  owns editor navigation, per-visit undo and window geometry. The existing
  item editor has Show/Notify popovers; the AutoCategory editor has row arrows,
  block selection and movement controls. Its ordering helper is coupled to
  AutoCategory data; reuse only a suitable extracted ordering algorithm, not
  AutoCategory integration state or mutations.
- Currency rows currently have an independent `showCompact` and per-location
  `hidden` flags. An included row with no selected location is shown in red in
  settings but contributes no HUD value. Existing ordering and resource
  discovery are in `GetResourceSettingsRows`, `SaveSettingsRowOrder` and
  `GetResourceEntries` in CurrencyPanel.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| T1 | Change shared defaults or seed explicit choices only on a fresh installation. | Keep baseline defaults unchanged; seed explicit first-run values before panels and notifications initialize. | Tim agreed to first-run seeding and approved the plan on 2026-12-02. |
| T3 | Hide each panel by mutating its saved setting, or apply a central visibility override. | Persist one account-wide flag and compose it last in layout visibility, leaving individual choices intact. | Plan approved by Tim on 2026-12-02; individual panel choices remain intact. |
| T4 | Add a schema bump or use schema 16 with a compatible representation. | Keep schema 16. | Tim confirmed on 2026-12-02 that this release already has its schema bump and accepts losing the new hide-all setting when using an older DEV build. No additional bump is needed. |
| T5 | Fixed first-run coordinates or a placement/reflow algorithm. | Seed the specified normal-layout coordinates only; retain existing scene behavior. | Tim chose the specified initial positions and no separate small-screen behavior. |
| T6 | Build currency controls in LAM or a dedicated editor tab. | Add the specified tab; share resource data and appropriate row/order helpers while keeping currency behavior independent of AutoCategory. | Tim chose the tab and mockups and approved the plan on 2026-12-02. |
| T7 | Give the new currency controls independent styling, or reuse the existing editor conventions. | Match the Items Tracker's text-style Show/Notify cells and match AutoCategory's per-row and bulk ordering controls. | Tim clarified on 2026-12-02 that these look-and-feel conventions apply across the new currency editor; raised default-button styling is not intended for Show/Notify. |
| T8 | Continue with raised ordering controls or restyle ordinary editor buttons. | Proposed: a shared flat button style inspired by bank transfer tiles, including navigation and ordering actions, without changing specialized controls or behavior. | Tim requested the revision and agreed the scope on 2026-12-02; implementation approach, review, and approvals remain pending. T8 supersedes T7's ordering appearance only. |

### Editor button revision: implementation proposal

Tim approved the plan and gave GO to code on 2026-12-03, after the focused
independent plan review and re-review recorded in
[post-implementation wash-up](<003 QuieterPanelsAndQuickControls - Post-Implementation Wash-up.md>).

- **Dependencies and coverage:** requires the existing implemented editor;
  covers the revised AC8 and new AC9. No saved-variable fields, migrations,
  schema changes, transfer actions, or external integrations are changed.
- **Shared control:** define a virtual flat action button in
  [Tracking/EditPanelItemsTab.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelItemsTab.xml>)
  before any editor window, inheriting `ZO_DefaultTextButton` and setting the
  `ZO_DefaultButton` font, preserving native click and disabled-text semantics
  without inheriting raised textures. This is a technical refinement of the
  approved proposal: ZOS's `buttontemplates.xml` shows both templates use the
  same click behavior and font colors, while the text template has no raised
  textures to suppress. Add background/fill textures like the bank tiles.
  The manifest already loads this XML before the other editor XMLs. Use the
  bank tile's dark background, subtle fill, and
  stronger hover/pressed fills as the reference. Check in-game that the
  inherited button textures really are suppressed and text is not obscured.
- **Call sites:** replace ordinary `ZO_DefaultButton` action controls in
  [Tracking/EditPanelItemsTab.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelItemsTab.xml>),
  [Tracking/EditPanelCurrenciesTab.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelCurrenciesTab.xml>),
  [Tracking/EditPanelGroupsTab.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelGroupsTab.xml>),
  and [Tracking/EditPanelAutoCategoryTab.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelAutoCategoryTab.xml>)
  with the shared template, preserving names, anchors, text, dimensions,
  hidden state, and click handlers. Include all header/navigation, undo,
  AutoCategory recovery/mode/ordering, group, and currency ordering/group-move
  actions. Do not change checkboxes, close/other icons, combo boxes,
  AutoCategory's specialized participation control, or Show/Notify cells.
- **Style and handler contract:** add `ConfigureFlatEditorButton` to
  [Tracking/EditPanelTabManager.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelTabManager.lua>).
  It accepts an action button and optional enter/exit tooltip callbacks,
  installs the visual mouse handlers once per control, updates the current
  callbacks on later configuration, and does not replace `OnClicked`. It
  adjusts fill on hover/left press/release, resets it when exited/hidden, and
  composes the current tooltip callbacks without stacking handlers. Track which
  styled control owns the tooltip: on effective hide or reuse/rebinding, clear
  only a tooltip owned by that control, reset its visual state, and refresh
  its tooltip from the new callbacks if it remains hovered. Never clear a
  tooltip owned by another control. Add
  `SetFlatEditorButtonCurrent` there to mark the active tab separately from
  ordinary disabled actions, and have `RefreshEditorChrome` set that marker
  for all four navigation buttons after `SetEnabled`. Use the existing row
  selection blue as the proposed current-tab treatment and keep disabled
  action text/background visibly dimmer than enabled controls. Internal
  button and template children are required; missing children fail immediately.
- **Execution order:** initialize static action controls when their respective
  editor windows are refreshed or initialized. Configure currency and
  AutoCategory row action buttons when their rows are created or refreshed.
  In `ConfigureMoves`, `ConfigureMovementToolbar`, `ConfigureToolbar` and
  the recovery branch of `RefreshAutoCategoryEditor` in
  [Tracking/EditPanelAutoCategoryTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelAutoCategoryTab.lua>),
  and `PopulateRow` in
  [Tracking/EditPanelCurrenciesTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelCurrenciesTab.lua>),
  pass existing tooltip callbacks to the shared helper instead of separately
  overwriting its enter/exit handlers. Keep the existing `OnClicked`,
  `SetEnabled`, hidden-state and selection/ordering code in place. Configure
  other actions without tooltip callbacks, including the groups actions in
  `InitNewGroupButton` and `PopulateSingleGroupPane` and the currency actions
  in `ConfigureToolbar` in the currency file. Do not silently omit a control.
- **Currency guidance:** remove `Headers/Resource` in
  [Tracking/EditPanelCurrenciesTab.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelCurrenciesTab.xml>),
  keeping Show/Notify alignment. Add a visible instruction label above
  `MovementBar`; anchor the list bottom above it, following the existing
  AutoCategory footer. Text says clicking a shown resource selects it and
  Shift-click toggles additional selections. Leave `PopulateRow` selection
  handling unchanged.
- **Verification:** update
  [Project/Tests/Run-RuleTests.py](../../Tests/Run-RuleTests.py)'s raised
  arrow assertion and add focused checks for shared-template coverage,
  unchanged specialized controls, absent Resource heading, instruction and
  non-overlapping anchor relationships. Add focused Lua tests in the existing
  editor test harnesses for repeated configuration, tooltip composition,
  current/disabled states, native click delivery, and unchanged selection
  behavior, including Shift-click toggling. Check hiding and reusing a hovered
  button clears or updates only its own tooltip without accumulating handlers.
  Run the relevant editor filters and the full existing
  offline suite; keep in-game verification pending until authorized. In ESO,
  inspect the four tabs, current versus enabled and disabled controls, normal,
  hover and press feedback, tooltips, navigation and selection, including
  recovery and row actions. Offline stubs cannot prove ESO rendering or event
  delivery.

## SavedVariables changes and migration

Current DEV `SettingsVersion` is 16. The published `v1.9.0` reader is schema
15. A schema-16 DEV reader also exists: the offline runner pins commit
`72506328`, while `911d553c` is the latest inspected DEV baseline. Therefore
schema-15 rejection alone does not establish safety for older schema-16 DEV
builds, and no second bump is planned.

### Proposed SavedVariables file shape

This is the relevant hierarchy after the change, not a complete file or a
literal set of values. Field names for the new settings are provisional.
`<account>`, `<character>`, `<currencyType>` and `<location>` are placeholders;
currency types and locations use ESO's numeric IDs. DEV uses the global shown
below; release uses `InventoryCompanion_SavedVariables` with the same shape.
Fields marked existing may be sparse or absent, and omitted data is preserved.

**New fields only:**

- **`$AccountWide.hideAllPanels`** - global hide toggle.
- **`PanelSettings.Currency.showCurrencyPanel`** - selected-profile panel toggle.
- **`notifyChat` and `notifyHud`** - added to each currency and capacity
  preference in the selected profile.

The full hierarchy below marks these fields in **bold** and with **`<<< NEW`**.

<pre>
InventoryCompanion_SavedVariables_dev
  Default
    [&lt;account&gt;]
      ["$AccountWide"]
        version = 16                                existing
        <strong>hideAllPanels = boolean                     &lt;&lt;&lt; NEW, account-wide</strong>
        trackedRules                                existing profile data
          [&lt;rule key&gt;].display                      existing sparse overrides
        PanelSettings                               existing profile data
          Tracker
            showEmptyTrackedItems                   existing
            trackerMaxRows                          existing
            Layout_NoScene = { offsetX, offsetY }   existing
          Currency
            <strong>showCurrencyPanel = boolean             &lt;&lt;&lt; NEW, selected profile</strong>
            showEmptyCurrencies                     existing
            currencyGridColumns                     existing
            Layout_NoScene = { offsetX, offsetY }   existing
            currencyPreferences
              [&lt;currencyType&gt;]
                showCompact, order                  existing
                locations[&lt;location&gt;].hidden        existing
                notify                              existing, retained
                <strong>notifyChat = boolean                &lt;&lt;&lt; NEW</strong>
                <strong>notifyHud = boolean                 &lt;&lt;&lt; NEW</strong>
            capacityPreferences
              ["bag" or "bank"]
                showCompact, order, notify          existing, retained
                <strong>notifyChat = boolean                &lt;&lt;&lt; NEW</strong>
                <strong>notifyHud = boolean                 &lt;&lt;&lt; NEW</strong>
          ["capacity:bag"]
            showBar                                 existing
            Layout_NoScene = { offsetX, offsetY }   existing
          ["capacity:bank"]
            showBar                                 existing
            Layout_NoScene = { offsetX, offsetY }   existing
      [&lt;character&gt;]
        version = 16                                existing
        useCharacterItemList = boolean              existing
        trackedRules                                existing profile data
        PanelSettings                               same profile shape as above
</pre>

`hideAllPanels` belongs only to `$AccountWide` and defaults to false.
`showCurrencyPanel` defaults to true and belongs to whichever profile is
selected by `useCharacterItemList`; currency and capacity preferences,
tracked rules, panel settings and normal layouts also follow that profile.
Other characters may have their own profile data even when not selected.

The first-run seed writes choices into the existing rule, panel, location and
layout fields above; it does not introduce a separate defaults record.
For example, the new installation's normal offsets are Tracker `(257, 67)`,
Currency `(261, 0)`, bank `(244, 1050)` and bag `(0, 1054)`. Existing
installations keep their positions and effective choices. Editor grouping,
selection and undo snapshots are visit state, not new SavedVariables.
The Show changes use the existing visibility/location representation as
described in Task 5; no replacement field is agreed here.

### Migration and preservation

Existing profiles use their existing effective defaults and data. A genuinely
fresh installation is identified before any ZOS constructor by absence of the
addon saved-variable global, not by an empty profile, missing field, saved
coordinates or `itemListInitialized`. An existing table, including an empty or
malformed one, is never classified as fresh. Carry the fresh-install decision
only through this initialization; do not persist a misleading marker. Check
that ESO's actual initial load semantics support this test during UAT.

Stage and validate all account and character profiles before mutation as the
current boundary does. Default missing new switches to their legacy-equivalent
states, validate their ownership and type, preserve unknown unrelated values,
and keep all existing positions and effective rule/notification choices.
For each existing currency and capacity preference, initialize both destination
flags from its effective legacy `notify` boolean when the new flags are absent;
an existing true enables both and a false or absent value enables neither.
Preserve already-set destination values and unrelated fields. Validate legacy
`notify` as boolean or absent, and require the new destination flags to be
either both absent or both boolean; reject partial or malformed pairs with
profile/resource context before committing any migration. When retaining
`notify`, synchronize it with the destination union on new edits so an older
same-schema DEV reader does not interpret an enabled resource as disabled.
Initialize new profiles through the existing copy/profile paths; they must not
be mistaken for fresh installations. Keep the saved version at 16: the schema
bump for this release has already been made.

## Data, compatibility and failure contracts

- Validate new externally editable fields before constructors; malformed values
  fail with context and no partial migration. Do not mask internal defects with
  fallback state or catches. Preserve the existing staged migration invariant.
- Prove the actual schema-15 reader rejects schema-16 data unchanged. Tim
  accepts losing the new hide-all preference when returning to an older DEV
  build. Before using an older same-schema DEV build, follow the project rule:
  verify safe preservation or rejection, or restore a compatible verified backup.
  An older reader can also change the legacy `notify` flag without updating the
  new destinations, or clear both preference tables via Reset Panel. Therefore
  syncing `notify` alone does not establish a safe round trip: notification
  destinations and other currency preferences can be lost or become inconsistent.
  Do not reuse the new data with an older reader without the stated safeguards.
  When using the backup route, first preserve a verified current-format backup,
  restore a verified older-compatible backup for the older build, and restore
  the current-format backup before returning to this build. Changes made while
  using the older backup are not carried forward by that restoration.
  Checking older DEV builds is not a prerequisite for implementing this feature.
- Keep addon-owned settings and functions as required contracts after validation.
  External ESO APIs and saved input remain boundary-validated. Add the new
  editor XML and Lua files to the DEV manifest in compatible load order; no
  external dependency is proposed.
- Testing uses synthetic offline profiles and inventory events. In-game
  migration UAT requires an actual older-schema backup and the release
  checklist's labelled backup, logout, restore, verification and recovery
  safeguards. Never mutate live inventory or saved variables in synthetic tests.

## Implementation tasks

### Task 1: Prepare safe profile state and first-run defaults

- Depends on: approved spec/plan; no code-task prerequisite.
- Spec coverage: AC2, AC3, AC6, AC7.
- Files/methods and affected callers: `Initialize` in
  [Core/Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>);
  `PrepareSavedVariables`, `ValidatePanelSettings`,
  `ValidateSavedRuleProfiles`, `UpdateRuleFlag`, `SetUseCharacterItemList`,
  `CopyProfile` and `RefreshProfileSettings` in
  [Tracking/ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>);
  `InitializeProgressBarResources` in
  [Banking/ProgressBarResources.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/ProgressBarResources.lua>);
  `InitializeCurrencyPanelPreferences` and `InitCurrencyPanel` in
  [Tracking/CurrencyPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>).
- Changes and contracts: identify fresh installation before
  `PrepareSavedVariables`; validate and migrate new fields and ownership in its
  all-profile staging, including retained backups and profiles not selected.
  After constructors and prepared profile state, but before bar and
  panel initialization, seed the exact spec matrix and normal positions into
  the initial account profile. Use explicit sparse overrides, checking their
  resolved values with `ResolveItemDisplay`; do not change shared built-in
  defaults. Set tracker row limit/empty flag, gold and Tel Var locations,
  zero-balance policy, bag/bank bar settings and all four specified coordinates.
  Seed currency preferences after currency discovery but before
  `InitializeCurrencyPanelPreferences` can apply its existing first-init
  policy; do not suppress required resource initialization.
- Caller order and data flow: `Initialize` captures fresh status, validates
  saved input, constructs account/character profiles, prepares rules and
  resources, applies the one-time seed at the correct points before each
  dependent renderer or notification baseline, then initializes panels,
  settings, layout and event registry. Profile switch/copy uses existing paths
  and retains copied settings rather than reseeding.
- Preservation/error handling: no existing installation receives the seed.
  Validate all input before mutation and retain unrelated data. Coordinate
  seeding with Task 2's selected notification representation; don't call
  runtime UI/event setters before their dependencies exist.
- Verification: focused additions to
  [SavedVariablesTests.lua](../../Tests/SavedVariablesTests.lua) and existing
  currency/tracker/layout tests cover exact effective matrix and positions,
  existing sparse profiles, empty/malformed input, profile switch/copy,
  all-profile failure atomicity, notification destination migration for currency
  and capacity, retained backups, and actual older released-reader behavior.

### Task 2: Preserve notification destinations independently of display

- Depends on: Task 1 boundary validation/first-run initialization.
- Spec coverage: AC1, AC2, AC3, AC6, AC8.
- Files/methods and affected callers:
  `IsCurrencyNotificationEnabled`, `SetCurrencyNotificationEnabled`,
  `ShowCurrencyNotification`, `ShowCurrencyTransfer`,
  `FlushCurrencyNotification`, `SeedCurrencyNotificationBaselines`,
  `IsCapacityNotificationEnabled`, `SetCapacityNotificationEnabled`,
  `NotifyCapacityChange`, `NotifyLiveCapacityChanges`,
  `QueueCapacityChange`, `FlushCapacityNotification`,
  `ShowCapacityChange` and `ShowCapacityTransfer` in
  [Tracking/CurrencyPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>);
  `UserWarning` in [Core/Utils.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Utils.lua>);
  `ValidatePanelSettings` in
  [Tracking/ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>).
- Changes and method contracts: expose currency and capacity destination
  getters/setters with validated booleans. Initialize both flags from the old
  effective notify value at the boundary, and seed gold chat-only on a fresh
  installation. Derive demand from the destination union; turning both off
  stops that resource's notification demand without affecting display.
  Route currency gain/spend and transfer messages, plus capacity changes and
  combined transfers, using `UserWarning`'s restricted-destination behavior.
  For a combined capacity transfer, route once per destination in the union
  of the affected bag/bank resources; do not emit duplicates when both select
  the same destination. Preserve batching, load suppression and baselines.
- Caller order and data flow: initialization seeds before baseline setup;
  currency updates call `NotifyCurrencyChange`, which queues and flushes through
  the two emission paths. `NotifyLiveCapacityChanges` reads both resources;
  adapt its queueing/flush so a combined transfer can be recognized and routed
  correctly even when only one resource has a destination enabled. Task 5's
  editor callbacks write the selected profile and update demand/baselines.
  Panel visibility is not an input to destination selection.
- Preservation/error handling: no dropped enabled notification consumer when
  the panel is disabled. Preserve old users' destinations and detect malformed
  external fields at the boundary.
- Verification: existing notification tests cover currency and capacity gains,
  spends and transfers, batching, both/chat-only/HUD-only/none, differing
  bag/bank destinations, one-resource-only enablement, no duplicate deliveries,
  profile switches and legacy notifications.

### Task 3: Add the currency-panel master switch and demand gating

- Depends on: Task 1 validated profile field; Task 2 notification contract.
- Spec coverage: AC1, AC3, AC5, AC6.
- Files/methods and affected callers: `GetCurrencyPanelSettingsControls`,
  `RefreshCurrencyPanel`, `IsCurrencyResourceVisible`,
  `IsCapacityResourceVisible`, `HasVisibleCurrencyResources`,
  `HasCurrencyResourcesToTrack`, `HasVisibleCapacityResources` and
  `HasVisibleCappedCurrencyResources` in
  [Tracking/CurrencyPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>);
  event conditions/handlers and `UpdateEventRegistry` in
  [Core/Events.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>); `NormalVisible` and
  `UpdateVisibility` in [Tracking/PanelLayout.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/PanelLayout.lua>).
- Changes and method contracts: create a shared currency master setter that
  validates a boolean, writes only the selected profile, refreshes the panel
  and layout, and reconciles event demand. Add the LAM checkbox in the currency
  submenu. Gate panel-specific eligibility and refresh demand, including
  capacity and capped-currency paths, without changing selected rows,
  notification demand, independent bars, or unrelated consumers.
- Caller order and data flow: the LAM callback invokes the setter; profile
  switches invoke `RefreshProfileSettings`; each event condition and delayed
  `stillNeeded` predicate consults current consumers. Re-enable rebuilds panel
  entries before updating registrations. Central layout and its gamepad
  settings-preview exception must not resurrect a disabled panel.
- Preservation/error handling: retain currencies, positions and notification
  settings through disable/enable and profile switches; shared listeners remain
  while any other consumer needs them. Fail on invalid internal setter inputs.
- Verification: extend
  [TrackerPanelTests.lua](../../Tests/TrackerPanelTests.lua) event/listener
  transitions and existing currency/layout tests for panel-only demand, shared
  consumers, queued refresh cancellation, profile switches and preview paths.

### Task 4: Add persistent account-wide hide-all control

- Depends on: Task 1 validated account field and Task 3 master visibility.
- Spec coverage: AC4, AC5, AC6.
- Files/methods and affected callers: `UpdateVisibility`,
  `CompleteInitialization`, `UpdateContext` and `OnProfileChanged` in
  [Tracking/PanelLayout.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/PanelLayout.lua>);
  `CreateSettingsPanel` in [Core/Settings.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Settings.lua>);
  `Initialize` and a proposed toggle endpoint in
  [Core/Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>);
  [Bindings.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Bindings.xml>); the panel refresh functions in
  [Tracking/CurrencyPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>),
  [Tracking/ItemTrackerPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemTrackerPanel.lua>),
  and [Banking/ResourceProgressBars.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/ResourceProgressBars.lua>).
- Changes and method contracts: one validated account-wide boolean is the
  source of truth. A shared setter writes it and requests layout visibility;
  the settings checkbox and keybind endpoint call the same setter. Register
  the keybind display name during initialization. In `UpdateVisibility`, apply
  the hide-all result after normal eligibility, scene/cutscene and gamepad
  preview exceptions, for registered tracker, currency and standalone bars.
  Do not alter scene-only panels or the individual settings and positions.
- Caller order and data flow: initialized account data precedes layout;
  settings and hotkey remain usable while hidden. Panel refreshes finish by
  applying central visibility; profile/context changes and reload reuse the
  same account-wide flag. Restore recomputes each panel's own eligibility.
- Preservation/error handling: no context menu action; no overwriting
  per-panel state. Do not let a direct refresh or preview expose a panel after
  suppression. Preserve unrelated notification and listener behavior.
- Verification: existing panel-layout/tracker tests cover both controls, reload,
  profile switches, mixed enabled states, preview/gamepad/scene contexts,
  refreshes while hidden, and preserved positions/settings.

### Task 5: Add the currency and capacity editor tab

- Depends on: Tasks 1-3 for prepared profile data, destination setters and
  currency panel state. It does not depend on Task 4's global hide control.
- Spec coverage: AC1, AC3, AC5, AC8.
- Files/methods and affected callers: add proposed
  `Tracking/EditPanelCurrenciesTab.xml` and
  `Tracking/EditPanelCurrenciesTab.lua`; register both in
  [InventoryCompanion_DEV.txt](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/InventoryCompanion_DEV.txt>), with
  XML before Lua and the manager loaded before tab Lua. Modify
  `RefreshEditorChrome`, `OpenEditorTab`, `GetTab`,
  `ToggleTrackedItemsEditor`, `IsEditorWindowOpen` and
  `EndEditorVisit` in
  [Tracking/EditPanelTabManager.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelTabManager.lua>);
  the navigation headers in all three existing `Tracking/EditPanel*Tab.xml`
  files; `CaptureEditorState`, `RestoreEditorState` and
  `RefreshProfileSettings` in
  [Tracking/ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>);
  `CreatePanelNavigation`, `CreateSettingsPanel` and LAM callbacks in
  [Core/Settings.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Settings.lua>);
  `GetCurrencyPanelSettingsControls`, `GetResourceEntries`,
  `GetResourceSettingsRows`, `SaveSettingsRowOrder`,
  `SetCurrencyLocationVisibility`, `SetSettingsRowVisibility` and
  `ResetCurrencyPanelPreferences` in
  [Tracking/CurrencyPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>).
- Data/model contracts: expose or extract the smallest reusable resource
  enumeration, effective Show/Notify and ordering operations from CurrencyPanel;
  keep currency IDs and capacity keys as stable identities. Convert the old
  `showCompact`/location combinations to the new effective Show semantics:
  an explicitly hidden row is None regardless of saved locations; otherwise
  its available, non-hidden character/bank locations are the Show selection,
  or None if none are selected. Preserve the stored locations when entering
  None; selecting character and/or bank sets those location flags and enables
  the row. For account-stored currency, the existing row visibility controls
  the direct on/off Show action, independently of any saved location flag.
  For capacity, `showCompact = false` is None and the existing default is Yes.
  Do not rewrite legacy selections just to display them in the editor.
  Currency rows show only valid
  character/bank options; capacity rows have their appropriate yes/no Show
  action. Currency/capacity Notify controls use Task 2's destination getters
  and setters. None and zero balance are distinct: zero may suppress a HUD cell
  but must not alter configured Show or editor grouping.
- Visit-state contracts: proposed `RefreshCurrenciesEditor` builds rows from
  the selected profile and the visit's stable group/order snapshot. At opening,
  group currency and capacity resources with effective Show None below the
  divider. Show changes update saved state
  and the actual panel immediately but do not reorder the row during the
  current visit. A newly disabled row dims, loses ordering arrows and offers
  `[-]` only while still in the shown group; a newly enabled row in Not shown
  offers `[+]`. These actions move the row to its matching group without
  changing Show or Notify. Close/reopen recomputes groups. Explicit movement
  and selected-block operations affect shown resources only; preserve the
  relative order of selected resources and prevent crossing the divider.
- Undo contract: extend `CaptureEditorState("currencies")` and
  `RestoreEditorState("currencies", snapshot)` to snapshot and restore only
  currency-tab-owned visibility, location, ordering and notification settings
  for the selected profile. Validate a candidate before committing; keep
  unrelated profile settings, panel positions and standalone bars unchanged.
  `RefreshEditorChrome` owns the opening snapshot, enables Undo only when
  changed, and invalidates it on profile/visit changes. Undo refreshes editor,
  panel, notification baselines and event registry without invoking unrelated
  AutoCategory mutation/recovery paths.
- Caller order and UI wiring: register a currency scene and window with the
  same geometry synchronization, camera/scene lifecycle and layout updates as
  existing editors. Add the tab and `OpenCurrenciesPanel` endpoint to the
  manager; add a Currencies button beside Tracking in each editor header and
  the settings navigation strip under Manage. Shorten button labels to the
  spec's mockups, retain availability gating for AutoCategory, and keep Main
  Settings and close actions working. `ToggleTrackedItemsEditor` remembers
  the new tab. LAM keeps only currency master, show-empty and grid columns;
  remove the old resource list and Reset Panel action. Update the gold demo's
  stale settings-navigation guidance.
- Row styling: render currency Show/Notify as the Items Tracker's text-style
  cells with the same value-label color/active-state treatment and separate
  column headers. Keep the existing click-to-open option popovers. Match
  AutoCategory's per-row arrows and bulk movement controls for ordering; this
  is a presentation convention only and must not reuse AutoCategory state or
  change currency ordering behavior.
- State and preservation: resource model and preferences remain selected-profile
  state; only transient list grouping, selection and opening snapshot belong to
  the editor visit. Profile switches invalidate stale rows, selections and
  snapshots before refreshing. Settings changes, undo, account-wide currencies,
  newly discovered currencies, hidden entries and capacity resources all pass
  through the same validated model and existing event/panel refresh lifecycle.
  Retain existing panel position, standalone bars, unrelated preferences and
  AutoCategory order.
- Verification: focused editor and XML tests in
  [ItemEditorTests.lua](../../Tests/ItemEditorTests.lua),
  [AutoCategoryEditorTests.lua](../../Tests/AutoCategoryEditorTests.lua),
  [CurrencyGridColumnsTests.lua](../../Tests/CurrencyGridColumnsTests.lua)
  and [Run-RuleTests.py](../../Tests/Run-RuleTests.py), plus appropriately
  scoped currency-editor cases, cover all navigation, opening/closing and
  profile transitions; exact Show/Notify choices; old hidden/no-location
  combinations; both directions of deferred regrouping and `[-]`/`[+]`;
  zero-balance stability; row and block movement; undo, absence of Reset Panel,
  notifications while hidden, and no UI overlap in approved in-game checks.

### Task 6: Document and verify delivered behavior

- Depends on: Tasks 1-5 and actual implementation/review results.
- Spec coverage: AC1-AC8.
- Files/methods and affected callers: update
  [UserManual.bbcode](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Project/Publishing/Source Documents/UserManual.bbcode>)
  and [Changelog.bbcode](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Project/Publishing/Source Documents/Changelog.bbcode>)
  from actual delivered behavior; preserve unrelated pending edits and use the
  current-version changelog convention.
- Changes and contracts: describe the currency tab, Show/Notify destinations,
  deferred regrouping and Undo, both visibility controls, selected-profile
  versus account-wide ownership, first-run choices and notification behavior.
  Do not change release versions or publish as part of feature work.
- Caller wiring/state/error handling: N/A; documentation reflects actual
  tested behavior, not a promise that pending tests succeeded.
- Verification: review text against implemented settings and results; UAT is
  separately approved and recorded below.

## Verification and acceptance mapping

This is the original verification plan; the PENDING entries capture its status
at planning time. The closeout evidence and remaining release-UAT limitation
are recorded in the acceptance handoff below.

| Spec criterion | Task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1 | 2, 3 | Focused currency/event tests; approved in-game toggle and notification checks | Profile ownership, selections, notification delivery and shared listener transitions. | Tim reported the associated in-game checks passed; see the wash-up for scope and limits. |
| AC2 | 1, 2 | Focused fresh-install and notification tests; approved in-game first run | Exact group, gold/Tel Var, zero-balance, row-limit and destination matrix. | Tim reported the associated first-run checks passed; see the wash-up for scope and limits. |
| AC3 | 1-3 | Existing-profile, sparse-default and profile-switch tests; approved in-game checks | Existing effective settings and positions unchanged; no reseed on profile switch. | Tim reported the associated profile checks passed; see the wash-up for scope and limits. |
| AC4 | 4 | Binding/settings callback tests; approved in-game interaction | Either control toggles and restores the same account-wide state. | Tim reported the associated visibility checks passed; see the wash-up for scope and limits. |
| AC5 | 3, 4 | Layout tests and approved in-game scene/preview checks | All specified panels remain hidden in every specified context; restored individual settings and positions persist. | Tim reported the associated panel checks passed; this does not certify every scene variant. |
| AC6 | 1-5 | Saved-variable and actual older released-reader tests; actual older-backup migration UAT | Atomic validation, unrelated-data preservation, downgrade safety and recorded recovery safeguards. | Offline coverage passed; actual older-backup migration remains PENDING release UAT. |
| AC7 | 1 | Fresh/existing layout tests; approved in-game first run | Exact four initial positions; existing coordinates unchanged. | Tim reported A7 passed; see the wash-up for the preparation and restoration record. |
| AC8 | 1, 2, 5; editor button revision | Focused currency/capacity editor and notification tests; approved in-game tab checks | Navigation, text-style Show/Notify, flat ordering buttons, selection guidance, per-resource destinations and migration, combined transfers, stable regrouping, manual +/- movement and undo. | Tim reported the related editor checks passed; see the wash-up. Actual older-backup migration remains release UAT. |
| AC9 | Editor button revision | Focused editor structure/behavior checks and approved in-game checks | Flat ordinary action buttons across four tabs; distinct active tab, disabled, hover and pressed states; unchanged actions/tooltips and non-overlapping guidance. | Tim reported the related button and tooltip checks passed; see the wash-up. |

Run focused cases with `python Project\Tests\Run-RuleTests.py --test-filter
"<matching test regex>"`, then the applicable full offline Lua 5.1 suite with
`python Project\Tests\Run-RuleTests.py`. Offline stubs cannot establish actual
UI rendering, gamepad/scene behavior or ESO event delivery; those require
separately approved in-game checks. On 2026-12-02 the full offline suite passed
489/489, including Lua 5.1 compilation and XML structure checks. Focused
editor and destination tests passed 4/4. Tim reported in-game passes for the
master toggle and currency panel toggle on 2026-12-02; subsequent evidence is
recorded in the acceptance handoff below.

After the editor button revision, the full offline suite passed 490/490.
The [wash-up](<003 QuieterPanelsAndQuickControls - Post-Implementation Wash-up.md>)
records the subsequent review, verification and in-game reports.

## Independent plan review

Reviewer: Independent plan-review agent.
Reviewed working-tree plan SHA-256:
`27C6179CDFF98A9711AE76366FA1D71C274B702DA8A64A2DBDF69F75712D9B0A`;
spec SHA-256:
`FD52C15CA1DA14C96C3B86B53C36E0C9817EB84E780A38527BEAFAC3E4F54BA9`;
source baseline: `main` at `911d553cc7b9c5a33acab5f7d5f96e7e9cdcee6b`.

- **Downgrade safety:** The reviewer identified potential loss or inconsistency
  of new destination choices in an older schema-16 DEV reader. On follow-up,
  the reviewer withdrew the proposed extra schema bump as a defect provided
  the existing verified-backup safeguard is followed. The plan now explicitly
  describes the risk and current-format backup/restore sequence.
- **Currency Show mapping:** The reviewer found the legacy-to-editor mapping
  underspecified. Task 5 now defines the mapping using existing fields, without
  inventing an implicit restore-selection action.
- Focused independent re-review of these clarifications reviewed plan SHA-256
  `A272FB3D9EC0BCDA4779FDFDA8E1A22B0288882CC39536BE61DA3289476E467D`.
  The reviewer found both findings addressed and no actionable defects.

Focused review of the D11/T7 UI-style clarification: independent
`currency-style-review` explore agent, 2026-12-02. It compared the revised
spec/plan requirements with the Items Tracker, AutoCategory and currency
editor sources and found no actionable defects or ambiguities. The review
was limited to those revised UI requirements.

## Approvals

- Explicit spec approval: Tim approved on 2026-12-02; spec records the approved revision.
- Explicit plan approval: Tim confirmed approval on 2026-12-02; approved
  working-tree SHA-256 before recording approval:
  `27C6179CDFF98A9711AE76366FA1D71C274B702DA8A64A2DBDF69F75712D9B0A`.
- Explicit GO to code: Tim gave GO on 2026-12-02, conditional on completing
  the independent review.
- Focused implementation authorization: Tim clarified the shared UI styles
  and asked to record the decision and fix it on 2026-12-02; the focused
  spec/plan review was complete before the correction.

## Implementation record and deviations

Implementation on `feature/quieter-panels-quick-controls`, based
on `922ae4d3`. Added the currency editor and notification destinations,
first-run seeding, both visibility controls, migration and focused offline
coverage. Updated the manual and current-version changelog. Tim reported that
the master toggle and currency panel toggle passed in-game. Later acceptance
reports and wash-up corrections are recorded below and in the wash-up.

Follow-up on 2026-12-02: Tim clarified that the currency editor should reuse the
Items Tracker's text-style Show/Notify cells and AutoCategory's ordering
controls, rather than style the Show/Notify values as raised buttons. Updated
the spec and plan, removed default-button styling from the Show/Notify cells,
and aligned their headers and inactive-value color with the Items Tracker.
Per-row and bulk ordering controls already matched AutoCategory's button style
and were left behaviorally unchanged. See the
[post-implementation wash-up](<003 QuieterPanelsAndQuickControls - Post-Implementation Wash-up.md>).

## Independent code review and verification

- Reviewer: independent `code-review` agent on 2026-12-02. Runtime changes
  reviewed against `922ae4d3`: tracked runtime diff Git blob hash
  `e9a6bca460e0b9521d7b4c99063934f874e11109`; untracked currencies editor Lua
  SHA-256 `1EFFCB2A43D65B2B5A69FDD03347D21C7AED19C4E5B72F78A6663E0A1CF2D820`
  and XML SHA-256
  `62BCFEE42B66A7583F9EA05E678EB001F27B7D1CDC53E207EEE90DFB8EE6A3C7`.
- Findings: no significant issues reported. The reviewer did not rerun tests
  or perform in-game checks.
- Actual test results: full offline suite 489/489; focused currency editor and
  notification tests 4/4; `git diff --check` passed. After review, a focused
  test confirmed the actual older schema-15 DEV reader rejects the new
  currency data without mutation, and the full suite was rerun. Offline results
  do not establish ESO rendering, real event delivery or migration from a real
  backup.
- Focused review of the 2026-12-02 Show/Notify styling correction: independent
  `code-review` agent found no confirmed actionable issues. The review covered
  the currency editor XML/Lua against the Items Tracker and AutoCategory, plus
  the new XML structure assertions.
- After the styling correction, the focused currency test filter passed 10/10
  and the full offline suite passed 489/489; Lua 5.1 syntax and XML structure
  checks passed. `git diff --check` passed.

## Acceptance and handoff

- Tim reported A1-A7 and A9-A11 passed, including first run, editor buttons,
  notifications, Groups guidance, Quick Transfers naming and its heading
  tooltip. These are his reports, not a claim that every possible scene or
  recovery variant was independently observed.
- Full offline Lua 5.1 suite: 494/494 after the final heading-tooltip
  revision; its focused tests passed 2/2. Independent reviews of the
  wash-up changes found no significant outstanding issues.
- A8: migration with an actual older-schema backup remains PENDING for release
  UAT. The original DEV settings were restored and hash-verified after logout,
  but the file changed subsequently; further verification is pending. Details
  and backup limitations are in the wash-up.
- Tim requested "restore them please and then close out this work" on
  2026-12-03 after the in-game results. The feature is accepted and archived;
  the later DEV SavedVariables write is a separate data-restoration matter.
- Commit/merge: separate from feature acceptance; no commit or merge has been
  performed.
- Release: separate process; not authorized by feature acceptance.
