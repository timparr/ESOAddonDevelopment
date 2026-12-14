# Group Summaries: implementation plan

Status: COMPLETE - historical implementation record; accepted 2026-12-08
TODO item: D11, Group Summaries; see [completed work](../CompletedWork.md)
Spec: [Approved specification](<001 GroupSummaries - Specification.md>)
Approved spec SHA-256 at planning start: `525F82E1674CCA0413B23E3E93232746DF346B170DD8B8A8A8F28CA07B2ABA71`
Current spec SHA-256 after status/wording-only edits: `4895A13FF6221814FFE3AD38700B3AC5AB0D19359B785CA03005D97AB0E3F235`
Owner: @Tim-P
Updated: 2026-12-05

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
The spec defines behavior; this plan specifies the intended implementation.
Tim approved the plan and gave a separate GO to code after the review cycle.
This plan preserves its original proposals and dated results; the
[specification](<001 GroupSummaries - Specification.md>) and
[wash-up](<003 GroupSummaries - Post-Implementation Wash-Up.md>) record the
subsequent changes, including separate bank and bag counts and tracker icons.
Pending results in the original verification mapping were not retroactively
certified by feature acceptance.

## Scope Creep Check

The existing scanning files will be renamed, not duplicated. Changed scope
means responsibilities are added, removed or transferred, not simply that
feature-specific behavior or tests change. New paths, including rename
destinations, are listed separately below.

### Changed scope

| .lua file | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `Tracking\PreparedScanning.lua` → [Tracking/TrackingSnapshot.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/TrackingSnapshot.lua>) | Prepared matching and slot-index construction. | Rename and move shared scan jobs and index lifecycle out of the tracker. | Add ownership and publication of the shared tracking snapshot and updates. | Yes: gains shared snapshot lifecycle for both panels. |
| [Tracking/ItemTrackerPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemTrackerPanel.lua>) | Tracker layout and rendering; sliced scans, inventory index, incremental updates and marker polling. | Render heading-only rows; move shared scan/index lifecycle into TrackingSnapshot. | Remove ownership of shared scan jobs, index, incremental updates and marker polling; retain tracker rendering. | Yes: transfers shared lifecycle to TrackingSnapshot. |
| [Tracking/CurrencyPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>) | Currency and capacity collection, preferences, ordering, notifications and panel rendering. It does not scan inventory items. | Retain currency/capacity collection and notifications; add mixed order and group summary cells using TrackingSnapshot. | Add rendering and management of group summaries; no existing scanning responsibility is removed. | Yes: gains group summaries alongside resources. |
| [Tracking/EditPanelCurrenciesTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelCurrenciesTab.lua>) | Currency/capacity editor, visit state and ordering. | Add and arrange group rows; manage temporary removal. | Add management of group-summary entries. | Yes: gains group entries alongside resources. |
| [Tracking/EditPanelGroupsTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelGroupsTab.lua>) | Group rules and group editor controls. | Open the shared icon picker for a group, save its result and refresh Summary. | Add group icon and color selection. | Yes: gains group appearance selection. |
| [Core/Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>) | Addon initialization, schema version and diagnostic commands, including tracked-list backup. | Bump schema, retain pre-constructor migration and remove `/iclistbackup`. | Remove the tracked-list backup command. | Yes: loses tracked-list backup commands. |
| [Tracking/ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) | Rules, profiles, saved data, matching, editor snapshots and tracked-list backup/restore. | Migrate and validate modes and group settings; support Summary Undo and profile lifecycle; retire tracked-list backup and remove its saved data. | Remove tracked-list backup/restore and its validation. | Yes: loses tracked-list backup/restore. |
| [Core/FCOItemSaver.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/FCOItemSaver.lua>) | FCO marker integration and FCO-data cleanup, including tracked-list backups. | Update scanner references and remove cleanup of retired tracked-list backups. | Remove FCO cleanup for tracked-list backups. | Yes: loses cleanup of retired backup data. |

### No change in scope

| .lua file | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| [Core/Constants.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Constants.lua>) | Addon defaults and constants. | Defaults required for display mode and Summary settings. | None | No |
| `Core\Scanning.lua` → [Core/InventoryScanner.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/InventoryScanner.lua>) | Read inventory slots and bags for multiple features. | Rename module and its API; preserve reading behavior. | None | No |
| [Core/Events.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>) | Inventory and currency event registration and dispatch. | Keep shared inventory updates running for either panel. | None | No |
| [Core/Settings.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Settings.lua>) | Main settings and editor navigation. | Rename visible panel and editor labels. | None | No |
| [Banking/CurrencyHelper.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/CurrencyHelper.lua>) | Currency discovery and information. | Reuse its discovery iteration before constructors when migrating Summary order. | None | No |
| [Core/AcceptanceTests.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/AcceptanceTests.lua>) | In-game synthetic feature-acceptance tests. | Update FCO cleanup tests for retired backup data. | None | No |
| [Core/ScanPerformance.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/ScanPerformance.lua>) | Scanning diagnostics and performance checks. | Update inventory-scanner API references. | None | No |
| [Core/Tests.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Tests.lua>) | In-game diagnostics and tests. | Update scanner references and shared-snapshot checks. | None | No |
| [Core/RuleTests.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/RuleTests.lua>) | In-game rule tests. | Update scanner test stubs and references. | None | No |
| [Banking/BankTransfers.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>) | Bank transfer workflows. | Update inventory-scanner API references. | None | No |
| [Tracking/PanelLayout.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/PanelLayout.lua>) | Panel layout, visibility and context updates. | Notify the shared snapshot lifecycle when visibility or context changes. | None | No |
| [Tracking/EditPanelItemsTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelItemsTab.lua>) | Item and group tracking controls. | Heading-only grouping choice. | None | No |
| [Tracking/EditPanelTabManager.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelTabManager.lua>) | Editor navigation, visit lifecycle and Undo. | Preserve scoped Undo and visit cleanup for Summary settings. | None | No |
| [Project/Tests/RulePersistenceTests.lua](../../Tests/RulePersistenceTests.lua) | Rule persistence regressions. | Group defaults and mode persistence tests. | None | No |
| [Project/Tests/ItemEditorTests.lua](../../Tests/ItemEditorTests.lua) | Tracking editor tests. | Heading-only control and default tests; update scanner stub. | None | No |
| [Project/Tests/TrackerPanelTests.lua](../../Tests/TrackerPanelTests.lua) | Tracker display, layout and update tests. | Heading-only, shared updates and count regressions. | None | No |
| [Project/Tests/FeatureAcceptanceTests.lua](../../Tests/FeatureAcceptanceTests.lua) | Offline feature-acceptance harness. | Both summary options and independent-panel checks. | None | No |
| [Project/Tests/PreparedScanningTests.lua](../../Tests/PreparedScanningTests.lua) | Prepared matching and slot-scan tests. | Overlapping-group and location-count regressions. | None | No |
| [Project/Tests/GroupTransferTests.lua](../../Tests/GroupTransferTests.lua) | Group transfer tests. | Update inventory-scanner stubs. | None | No |
| [Project/Tests/ScanPerformanceTests.lua](../../Tests/ScanPerformanceTests.lua) | Scanning performance tests. | Update inventory-scanner stubs. | None | No |
| [Project/Tests/AutoCategorySpikeTests.lua](../../Tests/AutoCategorySpikeTests.lua) | Isolated AutoCategory spike tests. | Update inventory-scanner stubs. | None | No |
| [Project/Tests/FCOItemSaverTests.lua](../../Tests/FCOItemSaverTests.lua) | FCO integration and cleanup tests. | Update cleanup tests for retired backup data. | None | No |
| [Project/Tests/CurrencyGridColumnsTests.lua](../../Tests/CurrencyGridColumnsTests.lua) | Currency editor and grid tests. | Mixed entries, ordering, removal and Summary rendering tests. | None | No |
| [Project/Tests/GroupEditorTests.lua](../../Tests/GroupEditorTests.lua) | Group editor tests. | Icon/color picker and group-setting tests. | None | No |
| [Project/Tests/SavedVariablesTests.lua](../../Tests/SavedVariablesTests.lua) | Saved-data migration and older-reader safety tests. | Schema-17 migration, obsolete-backup removal, mixed order and downgrade protection tests. | None | No |

### New Lua files

| .lua file | Origin | Intended responsibilities |
|---|---|---|
| [Core/InventoryScanner.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/InventoryScanner.lua>) | Rename of `Core\Scanning.lua`. | Read inventory slots and bags for tracking, banking and other features. |
| [Tracking/TrackingSnapshot.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/TrackingSnapshot.lua>) | Rename and extension of `Tracking\PreparedScanning.lua`. | Match tracked items and groups; own and publish the shared snapshot, index and updates. |
| `Tracking\IconPicker.lua` | New module. | Own the available icon catalog and reusable icon-and-color picker; return a selection to its caller without saving feature-specific data. |

## Current implementation and prior art

- [Core/Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>) initializes the current DEV
  1.10.1 with `SettingsVersion = 16`, calls `PrepareSavedVariables` before
  ZOS constructors, and initializes tracker before currency panel. DEV and
  release globals are different. The current published tag `v1.10.0` also
  has schema 16; the older `v1.9.0` baseline was schema 15. The older plan's
  statement that 15 was the published baseline is historical, not current.
- [Tracking/ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) owns the
  profile selector, rule resolution, all-profile preparation and validation,
  profile copy, editor snapshots, group mutation and shared item matching.
  `GetTrackerBagIdList` enumerates backpack, both bank bags and the virtual
  craft bag when ESO+ is active. `group.bagCount` is backpack; `group.bankCount`
  is the combined total, so bank-only is `bankCount - bagCount`.
- [Tracking/TrackingSnapshot.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/TrackingSnapshot.lua>),
  formerly `Tracking\PreparedScanning.lua`, scans matching groups and builds a
  slot index in one prepared pass.
  [Tracking/ItemTrackerPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemTrackerPanel.lua>)
  owns the current sliced scan, incremental index, marker polling and tracker
  rendering. Both its job and inventory event handling currently stop when the
  tracker is disabled, so the existing index is not yet a shared service.
- [Core/InventoryScanner.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/InventoryScanner.lua>), formerly
  `Core\Scanning.lua`, reads raw slots and bags for banking and other
  features. Move the tracker's shared snapshot lifecycle into
  `Tracking\TrackingSnapshot.lua`. Keep generic bag reading separate from
  tracking-specific matching and state.
- `BuildDisplayList` returns a flat list below the tracker grouping threshold;
  heading-only groups need a separate first section even on that path.
  `ProcessGroupsAndMembers` selects the current automatic group icon from
  relevant matching items, with special handling for Miscellaneous and an
  empty-slot fallback.
- [Tracking/CurrencyPanel.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>) has
  per-entry numeric order, resource collection, grid rendering and show-empty
  handling. It reads currency balances and bag-capacity totals, not inventory
  item scans; those existing resource reads remain in the panel. Existing
  split currencies display separate location values. The approved group
  summary instead shows one combined value for Both, using TrackingSnapshot.
  [Tracking/EditPanelCurrenciesTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelCurrenciesTab.lua>)
  maintains shown/hidden row lists per visit; current movement saves only
  shown rows. [Tracking/EditPanelTabManager.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelTabManager.lua>)
  owns visit-scoped Undo.
- [Core/Events.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>) debounces updates and
  registers slot/full-inventory listeners based on consumers. FCO marker
  polling currently depends on tracker visibility; it must also work for
  displayed summaries without changing tracker behavior.

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | Per-entry order indices versus one persisted combined list. | Store one ordered list in the Summary Panel settings for currencies, capacities and groups. Migrate and remove the old order indices so the list is the sole source of order. | Tim agreed that the order belongs to the panel and should be a single list (2026-12-05); hidden currencies remain in it, and groups set to None leave it when the editor closes. Apply existing currency behavior to movement and restoration where applicable. |
| D2 | Extend `display.group` with `headingOnly` versus replace it with a mode. | Replace the group boolean with one `displayMode` value and migrate existing data with a schema bump. | Tim preferred a single display mode and migration on 2026-12-05. The plan uses the field and values below; older-reader safety still requires verification. |
| D3 | Scan independently for each panel versus share the existing prepared scan and index. | Rename the existing modules to InventoryScanner and TrackingSnapshot; move shared scan/index lifecycle to TrackingSnapshot and have both panels consume it independently. | Tim agreed that the shared TrackingSnapshot is cleaner (2026-12-05). Verify preserved diagnostics and performance. |
| D4 | Retain hidden/unavailable preferences versus remove them as soon as the group disappears. | Follow currency discovery's dormant-preference model where applicable; distinguish None, hidden or inactive groups from deletion. Apply existing group deletion behavior. | Tim agreed to follow existing currency behavior where applicable and to delete the settings with a deleted group (2026-12-05). |

## SavedVariables changes and migration

The feature adds persisted group presentation, grouping mode and Summary
membership/order. The current released reader is schema 16, not schema 15.
Use one bump to schema 17 for this release, with a non-destructive
migration from existing group booleans to a single display mode and from
currency/capacity order indices to one panel-owned list. The released
schema-16 reader rejects unknown group display flags; migration and explicit
version protection avoid relying on an old reader accepting the new format.
Migrate all supported profiles before constructors and test that the released
v1.10.0 reader rejects schema-17 data without mutation. Perform the
corresponding safety test for older DEV readers and restore a verified
compatible backup before using an unsafe older DEV build.

Tim directed retirement of `/iclistbackup` and removal of its obsolete
`accountWideListBackup` saved data on 2026-12-05. Remove that field from every
profile during the same atomic schema-17 migration, without changing unrelated
fields. The live SavedVariables file is not edited directly. Existing
file-level SavedVariables backups remain the recovery mechanism.

### Planned file shape - synthetic

`<account>`, `<character>`, `<group-key>` and `<currency-id>` are placeholders.
Example values are not defaults. Release uses
`InventoryCompanion_SavedVariables` rather than the DEV global shown.

```lua
InventoryCompanion_SavedVariables_dev = {
    Default = {
        ["<account>"] = {
            ["$AccountWide"] = {
                version = 17,                         -- CHANGED: schema bump
                trackedRules = {                      -- existing profile-owned rules
                    ["<group-key>"] = {
                        display = {
                            displayMode = "headingOnly", -- NEW: replaces group boolean
                        },
                        icon = "<texture-path>",       -- NEW optional manual icon
                        iconColor = { 1, 0.3, 0.3, 1 }, -- NEW optional RGBA
                        summary = { show = "bag" },     -- NEW group setting
                    },
                },
                PanelSettings = {                     -- existing profile settings
                    Currency = {                      -- retained internal key
                        summaryOrder = {               -- NEW sole source of panel order
                            "currency:<currency-id>",
                            "capacity:bag",
                            "group:<group-key>",
                        },
                        currencyPreferences = {
                            [<currency-id>] = { },     -- existing preferences; order removed
                        },
                        capacityPreferences = {
                            bag = { },                 -- existing preferences; order removed
                        },
                    },
                },
            },
            ["<character>"] = {
                useCharacterItemList = true,           -- existing selector
                -- Own trackedRules and PanelSettings when character-specific.
            },
        },
    },
}
```

Use `displayMode` values `"grouped"`, `"ungrouped"` and
`"headingOnly"`; exactly one mode applies. Migration maps the effective
existing `display.group` value of true to `"grouped"` and false to
`"ungrouped"`, preserving inherited defaults as well as explicit overrides.
New groups keep their existing Grouped default. Sparse saved data may omit a
mode when it inherits the relevant group default; validation rejects
unrecognized modes and contradictory legacy/new fields rather than guessing.
The existing group boolean is removed from migrated group display data; other
display settings and non-group data are preserved.

The group owns its Summary Show setting; omitted `summary` means not added.
The panel owns `summaryOrder`, a dense list of distinct stable resource
references; group references use the rule key rather than the editable name.
Currencies and capacities retain their other preferences, including
notifications. Migrate their existing order values into the list and remove
those values after successful migration; do not maintain a second source of
order. Preserve existing effective ordering, with deterministic handling of
ties and unordered/discovered entries to be verified during migration.

Hidden currencies remain in the list. A group set to None is immediately
absent from the panel, stays available during the editor visit and leaves the
list when that visit closes. Its icon and color survive Summary removal.
Picker preview and editor selection are visit state, not persistent lists.
For icon and color, nil uses the current system; trace how existing behavior
applies in each case without inventing new defaults. Implement restoration
during the visit consistently with existing currency behavior where applicable.

## Data, compatibility and failure contracts

- Extend `ValidateSavedRules`, `CheckDisplay`, `ValidatePanelSettings` and
  `PrepareSavedVariables` to validate new fields in every account and
  character profile before any ZOS constructor. Check the display-mode enum,
  legacy/new field combinations, group key/value types, valid `show` enum,
  dense unique supported Summary order references, valid icon path and four
  finite RGBA components in range. Validate legacy numeric order values when
  migrating them.
  The picker offers only the approved catalog, but saved icon validation
  checks the path's type and usable texture-path form rather than requiring
  catalog membership: a previously selected icon must not become invalid
  merely because a future catalog changes. Report an unavailable external
  texture rather than treating it as a valid rendered result.
  Missing optional legacy fields inherit existing behavior. Report malformed
  external saved data with its profile/field context; preserve unrelated
  fields, and do not silently repair contradictory maintained state.
- Build and validate migration candidates for all profiles before committing
  any; preserve unrelated rules, currency notification preferences, panel
  positions and account/character selection. Test older-reader rejection or
  preservation against both global names, without touching live data.
- Extend `CopyItemListProfile`, `CopyProfile`, `CaptureEditorState` and
  `RestoreEditorState` for the relevant new group and panel fields. Keep
  editor Undo scoped to its own visit; switching profile/tab closes the old
  visit and invalidates temporary rows. Retain the current reset semantics
  unless the approved spec explicitly changes them.
- Groups-editor Undo must restore a deleted group's saved fields and its
  Summary order reference at its prior position. Capture the group references
  and their mixed-order positions as part of the Groups visit baseline;
  restore them with the group rules without overwriting unrelated currency or
  capacity preferences or their current relative ordering. Validate the
  combined candidate before committing and refresh both panels.
- Rule/display name changes retain the stable group identity. For hidden or
  inactive groups, keep saved preferences while excluding the group from the
  panel as specified; on return, rediscover it without duplicating a row.
  Deleting a custom group retains existing deletion behavior: remove its
  rule and group-owned icon, color and Summary settings, and remove its
  Summary order reference. A new group with the same name is a different
  group and does not inherit those settings. Existing currencies keep their
  own independently saved notifications.
- Internal calls and required state fail at their source. Guard external ESO,
  FCO, texture availability and saved-data boundaries as appropriate; report
  invalid data or external failure rather than substituting a success-shaped
  count or icon. A canceled or stale scan never publishes partial results.
- If existing behavior does not determine an observable outcome, stop and
  discuss that product decision with Tim rather than assuming it.

## Implementation tasks

### Task 1: Group and panel data contracts

- **Depends on:** None.
- **Spec coverage:** grouping/defaults, per-group icon and color, persistence,
  membership, profile and lifecycle preservation.
- **Files and methods:** modify `Tracking\ItemDatabase.lua`
  (`CheckDisplay`, `ValidateSavedRules`, `ValidatePanelSettings`,
  `PrepareSavedVariables`, `GetRuntimeRules`, `GetActiveTrackedRules`,
  `CopyItemListProfile`, `CopyProfile`, `DeleteCustomRule`, `ResetRule`,
  `CaptureEditorState`, `RestoreEditorState`, tracked-list backup methods and
  FCO backup validation); defaults as required in `Core\Constants.lua`;
  `Core\Init.lua` for the schema-17 bump and command removal;
  `Core\FCOItemSaver.lua` and `Core\AcceptanceTests.lua` for retired backup
  cleanup; and the related offline FCO and saved-variable tests. Update the
  current release-review reference, runtime-process documentation and
  working changelog; leave historical fixtures and archived evidence intact.
- **Contracts:** extend the rule resolver and validators with the agreed three
  modes and icon/color fields. Migrate each group's effective legacy boolean,
  including inherited defaults, before replacing the old representation.
  Add group Summary setting accessors in `Tracking\ItemDatabase.lua` and
  panel-order accessors in `Tracking\CurrencyPanel.lua`, using stable group
  keys and validated references. The order list is authoritative, while group
  Show and currency/capacity settings stay with their respective entries.
  Mutators invalidate the rule/cache revision only when the corresponding
  rule changes; panel-order writes do not alter currency notifications.
- **Caller order and state:** `Initialize` calls `PrepareSavedVariables`
  before constructors, then `ValidateSavedRuleProfiles`. Resolve fields into
  the currently selected profile; existing group editor and Summary editor
  mutators call the relevant setters, then refresh both affected consumers
  and `UpdateEventRegistry`. Copy, reset, deletion, Undo and profile change
  use the same validated contracts, not parallel representations.
- **Backup retirement:** remove `/iclistbackup`, its backup/restore and
  validation helpers, and FCO traversal of retired backup data. Strip
  `accountWideListBackup` from all account and character profiles only when
  publishing the fully validated migration candidates, before any ZOS
  constructor; do not validate or migrate the discarded backup contents.
  Keep all unrelated profile fields and other FCO cleanup behavior. Remove
  obsolete command-specific tests, retain historical reader fixtures, and
  add a changelog entry identifying the command and stored-data removal.
- **Verification:** synthetic profiles for every currently supported source
  schema (14, 15, 16 and 1-11) and new profiles, including schema-14 FCO
  conversion and obsolete account-wide backups; all
  grouping modes, malformed nested values, unknown unrelated fields,
  obsolete backup removal across accounts and profiles (including malformed
  retired backup values), no removal if another profile fails validation,
  and unchanged unrelated FCO cleanup;
  multi-account atomicity, profile copy/selection, deletion and same-name
  recreation without orphaned Summary entries, hidden/inactive preservation,
  delete then Groups Undo restoring the group settings and exact Summary
  position without altering unrelated resource preferences or order, reset,
  both older readers and both globals. Actual older-schema backup UAT is required
  because the schema bump requires it.

### Task 2: Shared matching snapshots and update delivery

- **Depends on:** Task 1's resolved rule/membership contracts.
- **Spec coverage:** counts, overlap, locations, independent panels, existing
  behavior and updates.
- **Files and methods:** rename `Core\Scanning.lua` to
  `Core\InventoryScanner.lua` and `Tracking\PreparedScanning.lua` to
  `Tracking\TrackingSnapshot.lua`; modify `Tracking\ItemTrackerPanel.lua`
  (`GetTrackerDisplayList`, `StartSlicedTrackerRefresh`,
  `ApplyTrackerSlotUpdates`, `QueueTrackerSlotUpdate`,
  `NoteTrackerFullInventoryUpdate`, `PollTrackerMarkers`,
  `StartTrackerMarkerPolling`, `RefreshItemTrackerPanel`);
  `Tracking\ItemDatabase.lua` (`GetTrackerBagIdList`,
  `BuildTrackerSnapshotFromSlotIndex`, `GetTrackerContext`);
  `Core\Events.lua` (`ShouldListenSlotUpdate`,
  `ShouldListenFullInventoryUpdate`, `OnInventorySlotUpdate`,
  `OnFullInventoryUpdate`); and `Tracking\CurrencyPanel.lua`
  (`RefreshCurrencyPanel`, `SetCurrencyPanelEnabled`), and
  `Tracking\PanelLayout.lua` (`UpdateVisibility`); update `InventoryCompanion_DEV.txt`,
  `Project\Tests\Run-RuleTests.py` and the scanner API callers and stubs in the
  scope table. Preserve load order: generic scanner before tracking snapshot,
  database and prepared matching dependencies before snapshot consumers.
- **Contracts:** `InventoryScanner` retains raw `ReadSlot` and
  `GetBagContents` behavior for all callers, including banking. Rename its
  namespace from `this.Scanning` to `this.InventoryScanner` and update its
  maintained callers. `TrackingSnapshot` replaces `this.PreparedScanning` and
  owns prepared matching, the shared index, sliced scan job, incremental slot
  updates and marker polling. Move the tracker's existing lifecycle and
  diagnostics there, exposing explicit refresh, slot-update, full-update,
  consumer-state and snapshot-publication entry points; leave tracker-only
  layout and rendering in `ItemTrackerPanel.lua`.
  One current index/snapshot is owned independently of either visible panel;
  consumers receive only a complete snapshot for the current profile, rule
  revision, bank/subscriber state and generation. `snapshot.groups[key]`
  supplies backpack and combined counts; derive bank-only by subtraction and
  Both as one total. Count matching quantities once per group, allowing
  overlaps. Preserve existing scan/marker APIs and diagnostics.
- **Snapshot API and wiring:** expose these operations on
  `this.TrackingSnapshot`:
  - `HasConsumers()` returns whether the tracker or Summary currently needs
    tracking data. Both event predicates use it alongside their existing
    non-tracking consumers.
  - `UpdateConsumers()` reevaluates that state, starts needed work and marker
    polling, or cancels pending work when the last consumer stops. Call it
    after panel visibility or displayed group membership changes, then
    `UpdateEventRegistry`.
  - `RequestRefresh()` invalidates the current generation and schedules a
    full scan if a consumer needs one. Call it after relevant profile, rule,
    bank or subscription changes and when no current index is available.
  - `QueueSlotUpdate(bagId, slotIndex)` marks the slot dirty during a scan
    and coalesces incremental index updates. `OnInventorySlotUpdate` calls
    it for tracking consumers; existing notification and capacity handling
    remains independent.
  - `NoteFullInventoryUpdate()` marks a running scan for a full rerun, or
    requests a scan when none is running. `OnFullInventoryUpdate` calls it
    for tracking consumers.
  - `GetSnapshot()` returns the latest complete, current snapshot, or nil
    while a current generation is unavailable. The module publishes each
    completed generation by notifying `RefreshItemTrackerPanel` and
    `RefreshCurrencyPanel` only for their respective enabled consumers.
    Consumers do not render stale or partial snapshots.
  `Initialize` calls `UpdateConsumers` after both panels initialize.
  `SetItemTrackerPanelVisible` and `SetCurrencyPanelEnabled` call it after
  changing their settings. `PanelLayout.UpdateVisibility` calls it after
  updating actual panel visibility and in place of its current marker-poll
  call; repeated calls with unchanged consumer and context state must not
  trigger scans. While a consumer is active, compare the current
  `IsBankOpen()` and `IsESOPlusSubscriber()` state with the snapshot context
  in this visibility update and request a refresh when either changes.
  Register `EVENT_OPEN_BANK` and `EVENT_CLOSE_BANK` for snapshot consumers
  regardless of the auto-merge setting, and request refresh on those events;
  retain the existing auto-merge behavior. Refresh on `EVENT_PLAYER_ACTIVATED`
  when a consumer is active. Test both direct events and context-change
  detection, including Summary-only operation.
  `ItemDatabase` profile/rule mutations and the Items, Groups and Summary
  editor callbacks request refresh or reevaluate consumers as applicable.
  The existing tracker refresh entry point keeps tracker-only layout changes
  such as expand/collapse separate from full inventory scans. FCO availability
  changes request refresh and update polling through the snapshot module.
  Keep or update existing marker-polling callers in `FCOItemSaver`,
  `PanelLayout`, initialization and the editors consistently.
- **Caller order:** `Initialize` starts the existing panels, then the current
  consumer predicate enables snapshot work. Relevant rule/profile/show
  changes invalidate and request a scan through `TrackingSnapshot`; slot
  events call its slot-update entry point and queue the existing
  incremental index update; full updates trigger rescan. Job completion
  publishes to enabled consumers, with tracker rendering separately gated by
  its own visibility and Summary rendering gated by its own visibility.
  Reconcile dirty slots and rerun full updates as the existing sliced job
  does. Extend FCO availability and marker polling to work when only Summary
  needs it, without enabling tracker rendering. Recompute event registry
  when the last consumer is enabled or disabled.
- **State and failures:** discard stale generations on profile/rule/bank or
  subscription changes; stop pending work only when no consumer needs it.
  Keep the existing mismatch/resync diagnostics and do not silently swallow
  coroutine failures. Do not save scan snapshots or mutate inventory.
- **Verification:** synthetic multiple stacks, overlapping groups and all
  four supported bag IDs; Bag 5 plus Bank 7 produces Both 12. Test tracker
  off/Summary on and the reverse, rapid slot bursts, full updates during a
  sliced scan, profile changes, FCO availability and marker changes, and
  no consumers. Assert one shared initial scan rather than one per panel,
  no full scan per slot event, coalescing of a burst, and no refresh after
  last consumer disables. Compare scan timing/slice diagnostics to the
  existing safe synthetic performance baseline; report actual results. Verify
  banking scans and all renamed loader paths still work, and preserve
  historical older-reader fixtures rather than rewriting their source.

### Task 3: Tracker heading-only section

- **Depends on:** Tasks 1 and 2.
- **Spec coverage:** heading-only mode, first alphabetical section, divider,
  independent regular ordering and existing defaults.
- **Files and methods:** modify `Tracking\EditPanelItemsTab.lua` and
  `Tracking\EditPanelItemsTab.xml` for the existing grouping control;
  `Tracking\ItemTrackerPanel.lua` (`BuildDisplayList`,
  `CollectSortedGroupNames`, `ProcessGroupsAndMembers`, `BuildLayoutModel`,
  `SelectRows`, `PopulateBaseRow`, `RenderPopulatedRows`) and
  `Tracking\ItemTrackerPanel.xml` for the divider if needed.
- **Contracts:** the grouping control reads/writes Grouped, Not grouped or
  Heading only through the validated mode contract. Build heading-only rows
  from group header data before applying the existing threshold/regular-list
  logic, sort that section by displayed name, omit child rows, and keep the
  existing regular ordering and row behavior. Render a subtle divider only
  between nonempty sections with the same background. Heading-only rows must
  not acquire expansion controls or be expanded by row-budget layout.
- **Caller order:** mode selection updates the rule, invalidates the snapshot
  if needed, refreshes the editor and tracker; shared snapshot publication
  triggers the tracker list build only when tracker is enabled. Existing
  collapse/expand, row budget, scrolling, wrapping and per-item options
  continue to apply to regular entries.
- **Verification:** groups with displayed names different from rule keys,
  above and below threshold, overlapping matches and an empty section;
  assert row sequence, no children or expand controls, divider placement,
  and unchanged regular row ordering/layout. Verify divider visually in game.

### Task 4: Summary editor, ordering and visit lifecycle

- **Depends on:** Tasks 1 and 2.
- **Spec coverage:** add/select Show, ordering with resources, None/restore,
  preserved notifications, group availability and reload behavior.
- **Files and methods:** modify `Tracking\EditPanelCurrenciesTab.xml` and
  `Tracking\EditPanelCurrenciesTab.lua` (`StartVisit`, `CurrentRows`,
  `Orderable`, `MoveSelection`, `OpenOptions`, `PopulateRow`,
  `RefreshCurrenciesEditor`, scene show/hide callbacks);
  `Tracking\CurrencyPanel.lua` (`GetResourceEntries`,
  `GetResourceSettingsRows`, `GetCurrencyEditorRows`,
  `SetCurrencyEditorShow`, `SaveSettingsRowOrder`,
  `SaveCurrencyEditorOrder`); `Tracking\EditPanelTabManager.lua`
  (`RefreshEditorChrome`, `OpenEditorTab`); editor snapshot methods from
  Task 1.
- **Contracts:** add a distinct group row kind keyed by stable rule key.
  The dropdown lists eligible not-shown groups; Show adds with Bag/Bank/Both
  and appends. Group Show has those choices plus None, no Notify. Setting None
  removes the panel entry immediately and keeps one temporary editor row;
  closing/switching profile or tab clears it, without affecting group icon
  data. Restoring it cannot create a duplicate. Preserve currency/capacity
  row behavior and notification settings.
- **Ordering:** use the one persisted Summary Panel sequence, including hidden
  currencies, as the source of order. Follow existing currency behavior for
  moves and restoration during the visit where applicable. Check the existing
  behavior before wiring the new list, including how hidden entries retain
  their position. Migrate legacy numeric indices
  once, then remove them. Investigate existing ties,
  unordered currencies and later discovery; use the previously discussed
  alphabetical tie-break and a stable final key where legacy indices tie.
- **Caller order:** scene show starts a visit and captures Undo; selector and
  Show callbacks update profile data, then editor, shared snapshot consumers,
  panel and event registration. Scene hide/profile switch finalizes temporary
  removal and discards visit state. Undo validates/restores the snapshot and
  refreshes all affected consumers, not unrelated settings.
- **Verification:** add three groups with each location, move mixed
  multi-selection past hidden currencies, migrate tied legacy orders, remove/restore/close,
  dropdown duplicates, profile changes and visit Undo. Confirm currencies'
  hidden and notification preferences remain unchanged; reload preserves the
  resulting visible order.

### Task 5: Summary rendering and group icon picker

- **Depends on:** Tasks 1, 2 and 4.
- **Spec coverage:** single summary cell/value, automatic/manual icon and color,
  picker, tint, name on hover, empty and unavailable groups.
- **Files and methods:** add `Tracking\IconPicker.lua` and
  `Tracking\IconPicker.xml` for the picker and its controls; load the XML
  before the Lua, and the Lua before `Tracking\EditPanelGroupsTab.lua` in
  `InventoryCompanion_DEV.txt`. Include the Lua in the offline test runner.
  Modify `Tracking\CurrencyPanel.lua`
  (`GetResourceEntries`, `GetVisibleGridEntries`, `GetEntryText`,
  `ShowCellTooltip`, `RefreshCurrencyPanel`,
  `InitializeCurrencyGridColumns`, `GetCurrencyPanelSettingsControls`);
  `Tracking\EditPanelGroupsTab.xml` and
  `Tracking\EditPanelGroupsTab.lua` (`PopulateSingleGroupPane`,
  `RefreshGroupsEditor`, group edit callbacks).
- **Contracts:** create a group grid entry with stable key, current displayed
  name, selected-location count from the shared snapshot, and automatic or
  manual texture/color. Render one numeric value for Both, preserve existing
  currency/capacity formatting and show-zero policy, and supply full group
  name on hover using existing tooltip conventions. Count group cells in
  grid-column discovery and in panel visibility independently of currency
  and capacity listeners. Hidden/inactive and deleted cases use the approved
  existing-behavior mapping; do not confuse no matching items with an
  unavailable group.
- **Picker:** `Tracking\IconPicker.lua` owns the catalog of 90 approved ESO
  texture paths and provides a reusable selector with a scrollable grid,
  color control, live recolored grid and panel-size preview. Generate the 78
  sequential Armory paths and include the 12 additional paths specified in
  the spec. Its open operation accepts an initial icon/color and confirmation
  callback; it owns temporary selection until confirmation, passes the chosen
  icon/color back to the caller, and does not write group or panel settings.
  Cancel and closing the editor discard the draft without calling the
  confirmation callback. Reopening retains the saved selection and permits a
  color-only change. Use existing ESO color-picker patterns. Keep the existing automatic icon algorithm,
  including Miscellaneous and empty fallback, and other-panel icon behavior.
  Do not assume offline tint simulations prove in-game rendering.
- **Caller order:** group pane opens the picker for the selected stable key;
  changes/confirmation write the agreed group fields, update the editor and
  Summary Panel, and participate in group-editor Undo. Inventory/rule changes
  recompute automatic icons via the shared snapshot rather than depending on
  tracker being enabled. Update grid limit on membership changes without
  losing the saved column preference.
- **Verification:** the catalog contains exactly the 90 approved unique
  texture paths; picker confirmation returns the selected values without
  writing group settings, and cancel leaves them unchanged. Test each mode,
  color-only edit and cancel/Undo, icon settings
  surviving None, automatic icon change and empty fallback, hover identity,
  zero visibility, dynamically added cells and independent tracker state.
  In ESO test the full icon grid and stolen marker for tint and readability.

### Task 6: User-facing names and documentation

- **Depends on:** Tasks 3-5 for final UI behavior; text inventory may be
  prepared independently.
- **Spec coverage:** Summary Panel, Summary and Manage Summary naming, user
  navigation and preserved saved preferences/positions.
- **Files and methods:** visible labels in
  `Tracking\EditPanelItemsTab.xml`, `Tracking\EditPanelCurrenciesTab.xml`,
  `Tracking\EditPanelGroupsTab.xml`, `Tracking\EditPanelAutoCategoryTab.xml`,
  `Tracking\CurrencyPanel.lua` and `Core\Settings.lua`; update
  `Project\Publishing\Source Documents\ReadMe-Body.bbcode`,
  `UserManual.bbcode` and the current unreleased `Changelog.bbcode` entry.
- **Contracts and wiring:** rename visible navigation, window title, settings
  and help text coherently; retain internal Currency scene/control names,
  SavedVariables keys and positions unless necessary for a documented
  compatibility reason. Explain new group controls, combined count and picker
  without claiming untested functionality. Preserve prior released changelog
  history.
- **Verification:** inspect each tab, settings navigation and docs; verify
  profile/panel position unchanged after reload and package conversion.

## Verification and acceptance mapping

Test names below are proposed additions to existing harnesses, not results.
Run focused cases first using
`python Project\Tests\Run-RuleTests.py --test-filter "<regex>"`; use the
normal complete runner when integration or baseline comparison requires it.
Use Lua 5.1 via `lupa.lua51`, not the default runtime. XML structure checks
and compilation are part of the runner. Do not mutate live inventory or live
SavedVariables in synthetic tests.

| Spec criterion | Task | Proposed verification and required evidence | Result |
|---|---|---|---|
| Heading only, no child rows | 1, 3 | `TrackerPanelTests.lua`: selected mode produces one header and no children/expand action. | PENDING |
| New group defaults | 1, 3, 4 | `RulePersistenceTests.lua`, `ItemEditorTests.lua`: existing defaults, Grouped, no Summary membership. | PENDING |
| First, alphabetical, separated tracker section | 3 | `TrackerPanelTests.lua` plus in-game visual check: displayed-name ordering, threshold cases, divider/background and unchanged regular order. | PENDING |
| Both summary options usable together | 2-5 | `FeatureAcceptanceTests.lua` plus in-game: same group in tracker and Summary simultaneously and independently. | PENDING |
| Individual quantities and overlapping groups | 2 | `PreparedScanningTests.lua` / `TrackerPanelTests.lua`: stacks 2+3 and overlapping groups independently total 5. | PENDING |
| Bag, bank, craft bag, subscriber bank and Both | 2, 5 | Synthetic bag-ID matrix, including Bag 5/Bank 7/Both 12; in-game ESO+ observation. | PENDING |
| Add and order, Show choices, no Notify | 4 | `CurrencyGridColumnsTests.lua`: new rows, three location selections, None and no group Notify. | PENDING |
| New entry at bottom and movable | 4 | Mixed resources and group movement, including hidden ordered currency and tie handling. | PENDING |
| None temporarily available; close forgets; currency notifications retained | 1, 4 | Visit, restore, close/reopen, Undo and profile-switch tests; existing currency notifications survive. | PENDING |
| One cell, icon/value, group settings survive removal | 1, 4, 5 | `CurrencyGridColumnsTests.lua`, `GroupEditorTests.lua`: one combined value, one cell, manual/automatic choices and retention. | PENDING |
| Existing automatic and other-panel icon behavior | 2, 5 | Automatic icon quality/tie/fallback and Miscellaneous regression; unchanged tracker/transfer icons. | PENDING |
| In-game tint and legibility including stolen marker | 5 | Tim's actual in-game observations of all 90 textures, panel-size result and stolen marker. | PENDING |
| Recolored picker grid, result preview, color-only edit | 5 | UI callbacks/Undo tests and in-game visual inspection, including cancel. | PENDING |
| Mixed order persists across reload | 1, 4 | SavedVariables round-trip and in-game reload, with profile isolation. | PENDING |
| Existing count display and panel interactions | 2, 3, 5 | Existing tracker tests and currency tests, with approved Both-as-one-total exception; visibility, thresholds and reload. | PENDING |
| Inactive groups behave like hidden in Summary | 2, 4, 5 | FCO disabled/unavailable/re-enabled and hidden/unhidden: same Summary treatment, no unexpected tracker change. | PENDING |
| Empty/hidden/deleted/renamed group lifecycle | 1, 4, 5 | Discovery, zero setting, stable identity and dormant preference regression cases against existing currency behavior; in-game check. | PENDING |
| Summary names, settings and positions | 6 | XML/settings tests and in-game navigation; existing saved values and panel positions survive. | PENDING |
| All-profile compatibility and downgrade protection | 1 | `SavedVariablesTests.lua`, actual published and older DEV reader against synthetic files, no mutation on rejection; actual older-schema backup UAT for the bump. | PENDING |
| Performance and event safety | 2 | Safe synthetic inventory burst and existing in-game diagnostics; report actual scans, timing, maximum slice and tracker-disabled path. | PENDING |

Offline UI stubs cannot prove ESO rendering, real event delivery, icon tint or
actual older-schema migration. Record the approved in-game scope, real results
and runtime identity separately; back up and restore SavedVariables following
release safeguards where migration UAT is required.

## Independent plan review

Reviewer: independent `code-review` agent `group-plan-review`.
Reviewed plan SHA-256: `C84177DB570961B28F72A77E5493B0E0377EEAD50D2DE705C08D3A23B53E3EFE`.
Reviewed spec SHA-256: `4895A13FF6221814FFE3AD38700B3AC5AB0D19359B785CA03005D97AB0E3F235`.

- The picker catalog had no owner: addressed by the separate `IconPicker`
  module and manifest wiring in Task 5, as Tim agreed.
- Snapshot entry points and caller contracts were unspecified: addressed in
  Task 2; focused re-review is pending.
- Migration verification omitted supported schema 14: addressed in Task 1,
  which also includes the supported 1-11 source schemas.
- Deleted-group preferences and same-key recreation require a decision:
  current deletion removes the group-owned settings, while currency
  preferences can remain dormant. The approved spec applies currency behavior
  only where applicable. Tim confirmed on 2026-12-05 that existing group
  deletion behavior should apply; Task 1 removes the group settings and
  Summary reference rather than retaining orphaned preferences.
- Tim directed removal of `/iclistbackup` and its saved data. Independent
  focused review of the retirement plan at SHA-256
  `4D7E40475830ABC0544CAB3384C949E98AEFCCC59340932531B6794B0A1526F2`
  found no significant issues.

Focused re-review of plan SHA-256
`AFD986C73C793CBFC7F7F3F9F4E82AF4B80F14169FE4C93B4F0DCA0C6BEA0B63`
confirmed the schema coverage and picker ownership fixes. It found missing
visibility, polling and bank/subscription wiring, now addressed in Task 2.
It also requested catalog-only saved-icon validation; the plan instead
explicitly validates saved paths independently of catalog membership so a
future catalog change cannot invalidate a previously selected icon. Further
focused review of plan SHA-256
`07A5FC6FCBE7CA742EA8A62B4CF05A7446B6939684C6EFA66D3248C91BFAC485`
found no remaining issues on those corrections. Resolution of the deletion
decision is recorded above. A focused review of the deletion changes at plan
SHA-256 `AF2BB62C378E04656CA12966DB79458B06B65B8CA6B92514AE71E1A2F631B3EF`
found that Groups Undo also needs to restore the deleted Summary reference
and its position. The reviewer found no actionable defects in the correction
at plan SHA-256 `BFDCC791BC6D3D254A367075F1E0582E605DA27AAE4F75355944E190FC33FE96`.

## Approvals

- Explicit spec approval: Tim, 2026-12-05; approved revision hash above.
- Plan approval: Tim, 2026-12-05, after the review-fix-review cycle.
  Final focused review covered plan revision
  `BFDCC791BC6D3D254A367075F1E0582E605DA27AAE4F75355944E190FC33FE96`;
  subsequent changes record review and approval status.
- GO to code: Tim, 2026-12-05, after the review-fix-review cycle.

## Implementation record and deviations

- Renamed the two scanning files and their internal namespaces, updated
  maintained callers, loader paths, test stubs and the current release-review
  reference; historical fixtures and evidence remain unchanged. This
  behavior-preserving portion of Task 2 was done ahead of Task 1; the shared
  lifecycle itself still depends on Task 1.
- Offline regression after the rename: `python Project\Tests\Run-RuleTests.py`
  passed 497/497 tests and Lua 5.1 syntax checks. The feature implementation,
  independent code review and in-game acceptance remain pending.
- Independent `scanner-rename-review` found no significant issues in the
  scanner rename. This is not the final review of the feature implementation.
- `python Project\Tests\Run-AutoCategorySpike.py` passed 31/31 isolated tests;
  its synthetic exploratory report also displayed a top-slot ordering failure,
  which the spike reports separately from the automated test results.
- Removed `/iclistbackup`, its backup helpers and backup traversal, and updated
  the current review and runtime-process references. Obsolete data removal is
  implemented at the schema-17 publication point but is not active while the
  runtime remains on schema 16.
- Offline regression after backup retirement: `python Project\Tests\Run-RuleTests.py`
  passed 495/495 tests and Lua 5.1 syntax checks, including synthetic schema-17
  deletion and rollback tests. Schema-17 migration now rejects malformed
  AutoCategory data before publication; on schema-16 startup, the existing
  integration-only isolation behavior remains unchanged. The rest of the
  schema-17 migration is pending.
- Added schema-17 group-mode migration, presentation validation and group
  setters, mixed-order validation and legacy resource-order migration behind
  the inactive version bump. Currency discovery is now reusable during
  pre-constructor migration without changing its initialization. Added
  schema-17 group deletion/Undo, Summary Undo, profile-copy and resource-order
  handling, with focused tests. Actual v1.10.0 and older DEV schema-16 readers
  reject synthetic schema-17 data in both globals without mutation. The Summary
  editor and group rendering, shared lifecycle, UI and real schema activation
  remain pending; this is not yet a usable feature.
- Moved the tracker's sliced scan, incremental updates, index diagnostics and
  marker polling into `TrackingSnapshot`. Started schema-17 consumer and event
  wiring, including Summary-only scans, full-update reruns and bank transitions.
  Focused tests cover Summary-only updates, suppression of a scan superseded
  by a full update, and shared scans across bank-context changes; the shared
  lifecycle still needs its remaining caller, context, visibility, performance
  and FCO coverage before Task 2 is complete.
  The tracker and Summary UIs and schema activation remain pending.
- Offline regression after the lifecycle extraction and initial wiring:
  `python Project\Tests\Run-RuleTests.py` passed 509/509, including the new
  shared-snapshot regressions and Lua 5.1 syntax checks.
- Added heading-only tracker rendering, the mixed Summary editor and panel,
  group icon controls and the 90-icon picker; updated visible names and
  publishing source text. Added focused synthetic UI and snapshot tests.
- Fixed the bank-close listener's scope, preserved group order when changing a
  shown group's location, retained FCO availability monitoring without panel
  consumers, and preserved the targeted tracker expansion across shared scans.
  Added a free-trial status listener and focused regression tests for these
  paths. The actual schema-14 FCO conversion now also has a schema-17 test.
- The Summary grid slider now follows group-count changes without overwriting a
  saved column selection; a layout regression exercises a group-only panel.
- Tracker expansion/collapse now updates the cached layout flag without
  invalidating the matching snapshot. A focused regression checks that a
  collapse or large-group expansion causes no new scan; an interrupted scan
  retains the explicit expansion target. FCO availability changes also
  reevaluate event listeners, and a synthetic Summary-only marker polling
  case passes. Additional focused tests cover a profile change during a
  yielded scan and subscription changes with both consumers. Independent
  review of these corrections is pending.
- With the runtime still at schema 16, the full offline suite passed 530/530
  and Lua 5.1/XML checks. A trial
  activation of schema 17 yielded 441/523: many existing fixtures assume
  schema 16 or synchronous tracker refreshes, and require investigation and
  adaptation rather than being treated as passes. Activation was reverted;
  schema 17, full regression, shared lifecycle coverage and in-game testing
  remain pending. No live SavedVariables were changed.
- Interim independent `summary-ui-review` reported no significant findings in
  the Summary UI, tracker and picker review. It does not cover migration or
  snapshot lifecycle and does not replace the required final code review.
- Focused UI re-review found that a full inventory update during an explicit
  tracker expansion dropped the targeted group on the rerun. Preserved the
  reason and target and added a passing row-budget/full-update regression;
  focused independent re-review found no significant issues.
- Interim independent `summary-lifecycle-review` reported no significant
  findings in the saved-data and shared lifecycle review. Final review and
  schema-17 regression evidence remain pending.
- Activated schema 17 in the DEV runtime. The first complete run with the
  updated saved-data fixtures passed 474/534 tests; tracker fixtures and
  shared-runtime regressions are being investigated, so this is not a pass.
  The three explicitly schema-16 AutoCategory isolation cases passed 3/3.
  No live SavedVariables were changed.
- A further lifecycle re-review found that a full update could replace a
  pending render and discard its deferred expansion target. The target now
  carries into the replacement scan; the focused shared-tracker suite passed
  5/5 before subsequent incremental-layout changes. Layout changes queued
  during incremental updates now retain their target without starting a full
  scan. Focused tests and independent re-review of these changes are pending.
- The lifecycle reviewer also identified non-inventory replacement scans
  discarding deferred layout intent. Replacement refreshes now preserve it
  within the same tracker context; profile/reset changes discard it. F16
  synthetic diagnostics also isolate the added pending-layout state. The
  focused shared-snapshot and F16 tests passed 13/13; further focused cases
  and independent re-review are pending.
- A separate inspection found that a completed, throttled scan could reach
  publication after its profile, rules or bank context changed. Publication
  now checks the index context and refreshes instead of rendering that stale
  snapshot; a rerun also drops layout intent from an obsolete tracker context.
  Focused shared-snapshot/F16 checks passed 16/16, including replacement and
  profile-change intent cases. A targeted pending-publication regression and
  independent re-review are pending.
- With schema 17 active, focused Summary, heading and picker tests passed
  22/22; the schema-17 migration and packaging-identity selection passed
  12/12. `git diff --check` passed. These checks do not replace the complete
  regression suite, final independent review or in-game acceptance.
- The dedicated item-editor suite passed 20/20 with schema 17 active;
  focused FCO and Summary-only lifecycle checks passed 6/6.
- The lifecycle reviewer reproduced a newly tracked unmatched item crashing
  when the cached snapshot did not include it, and an obsolete Show Empty
  setting being used by a pending publication. Scans now freeze tracked-item
  membership and rebuild from the existing slot index when that membership
  changes; publication reads the current setting. F16 isolation includes the
  new metadata. Focused shared-snapshot/F16 checks passed 23/23, including
  completed, yielded and pending scans, setting changes and stale publication.
  Summary rendering reads the shared snapshot once per render; focused
  Summary/currency checks passed 24/24. Independent re-review is pending.
- An earlier complete schema-17 regression run passed 545/546; the remaining
  event-listener test failed because its isolated fixture did not prepare
  Currency panel settings. This failure was subsequently corrected as
  recorded below.
- Corrected the synthetic in-game event diagnostic to isolate Currency
  settings and account for the snapshot bank and subscription listeners.
  The offline event regression exercises all optional listener constants.
  The complete schema-17 suite now passes 551/551, including XML and Lua 5.1
  syntax checks; `git diff --check` passes. Synthetic tracker limits measured
  62/1000 ms for 5,000-item expansion and 750/1500 ms for five refreshes;
  100 x 20-item and 20 x 1,000-item refresh workloads measured 69/250 ms and
  448/1500 ms, respectively. These are offline results, not in-game evidence.
- The lifecycle reviewer found row-limit changes could be lost while work was
  pending, and a later setting could overwrite a deferred expansion. Deferred
  layout reconciliation now retains the settings and expansion sequence;
  focused tests cover pending scans and incremental work, replacement scans,
  and both increasing and decreasing the row limit. Independent re-review is
  pending.
- The broader code reviewer initially reported a stale Summary tooltip after
  group rename, but retracted the finding after checking the actual cache
  invalidation and refresh path. Its focused re-review found no significant
  issue with fetching the Summary snapshot once per render.
- Further lifecycle review found that coalescing layout requests lost the
  ordering of expansions and multiple row-limit changes. Pending layout
  operations are now replayed in order against a virtual layout at publication;
  focused tests cover settings-before-expansion and intermediate limit
  changes. Re-review is pending.
- Independent review also found that the in-game event diagnostic could
  normalize live saved rules against synthetic baselines while restoring
  listeners. Listener restoration now evaluates deep-copied profiles with the
  real baselines, then restores the synthetic state. A saved-data preservation
  regression and independent re-review are pending. No live SavedVariables
  were used or changed during offline testing.
- The saved-rule preservation regression now passes, and independent
  re-review found no significant issue in the copied-profile restoration.
  The complete suite subsequently passed 555/555. A later-discovered
  diagnostic failure path could leave an unfiltered listener registered if
  filter setup fails; cleanup and error propagation were added, with
  fault-injection regression and independent re-review pending.
- A focused lifecycle re-review found multiple actions could overwrite each
  other before queued slot work ran. The queue now retains the existing
  action list; its regression passes. Focused re-review found no significant
  issues.
- Fault-injection regressions now cover both a rejected filter and an error
  while installing it. Independent re-review found no significant issues in
  the listener cleanup. The final complete schema-17 offline suite passed
  557/557, including XML and Lua 5.1 checks; `git diff --check` passed.
  Synthetic expansion of 5,000 matches took 64/1000 ms, five refreshes
  668/1500 ms, and the 100 x 20 and 20 x 1,000 refresh workloads took
  60/250 ms and 417/1500 ms. Actual in-game results remain pending.
- `python Project\Tests\Run-AutoCategorySpike.py` again passed 31/31 isolated
  tests; its separate exploratory report still displayed the previously
  recorded synthetic top-slot heading-order failure. In-game rendering and
  startup remain unverified.

## Independent code review and verification

- Independent reviewers: `group-summary-final-review` and
  `summary-lifecycle-review`, with focused re-reviews after corrections.
  The former retracted its rename-tooltip finding after reproducing the actual
  invalidation path; confirmed lifecycle and diagnostic findings and fixes are
  recorded above. The final focused reviews reported no significant issues.
- Review started from branch `feature/group-summaries`, HEAD
  `4f7f1f63900fc9f6e2a15b93c7be920ad1363e5b`, with the feature in the
  worktree. The current DEV runtime identity after reviewed corrections is
  `D2A660F09840A22CAE757DAE00C88B0E256D1CB027EDEA06F43A41D7F8A1A471`.
  The final lifecycle re-review covered SHA-256
  `D142922BED909BE985587825AEB6833224AAF56DDFB275BB1896D37765AA6A9C`
  for `TrackingSnapshot.lua` and
  `459D2A495AF4B8BA8E04896BD485D721740002E98B963BB210649832C08C2B7E`
  for `ItemTrackerPanel.lua`. The final diagnostic re-review covered
  `Core/Tests.lua` SHA-256
  `5D40837A46E86A667BBADD1AB96871E46081F36EDD18E2879BF933718D49FF27`.
- Offline: 557/557 passed; `git diff --check` passed. The isolated
  AutoCategory spike passed 31/31, while its separate exploratory top-slot
  heading-order report still showed the previously recorded failure.
  In-game testing, actual older-schema migration evidence and feature
  acceptance remain pending.

## Acceptance and handoff

Tim requested feature completion, archive and merge on 2026-12-08. The
[wash-up](<003 GroupSummaries - Post-Implementation Wash-Up.md>) records the
actual visual observations and the remaining unperformed in-game checks.
Acceptance does not certify those checks. Actual older-schema backup migration
remains required for release UAT. Release follows a separate process and is
not authorized by feature acceptance.
