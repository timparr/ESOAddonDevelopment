# Item Transfer Groups: technical design and implementation plan

Status: ACCEPTED - historical implementation and review record
TODO item: [D12](../../../../Tasks/TODO.md)
Spec: [001 ItemTransferList - Specification.md](<001 ItemTransferList - Specification.md>) (approved for implementation)
Owner: @Tim-P
Updated: 2026-11-29

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
Source investigation resolves technical questions; only genuine behavior choices
go back to product discussion. Concrete contracts below passed independent review
under the author's authorization to implement after review. In-game behavior
verification and feature acceptance remain separate.

Agreed first version: existing normal groups, a bank-side panel, one group per
action, whole eligible stacks, normal/subscriber bank and house chests.
Each supported storage context has independent character-specific autoshow state.
Furniture Vault is deferred; guild bank is excluded. No automation, new hotkeys, custom quantities or cross-group
batches. Target the next release alongside Quieter Panels and Quick Controls;
this intent does not authorize implementation or release work.

## Remaining technical investigations

| ID | Question | What is needed to resolve it |
|---|---|---|
| Q2 | How should the bottom-strip action be wired for bank/chest scenes? | Reuse an existing crafted binding for the strip descriptor; no binding-free entry is needed. Verify storage-specific registration/removal and lifecycle independent of chest auto-merge, following Unboxer prior art. |
| Q3 | How should existing movement paths report confirmed outcomes and coordinate queued work? | Reuse pickup/PlaceInTransfer, not a replacement engine or manual destination-slot finder. Finalize completion observation, source/context checks, cancellation and coordination with crafted action tiles, chest merging and context-menu transfers. Preserve one normal-group failure-summary warning. |

Q1 (saved-group lifecycle) and Q5 (legacy storage routing) are resolved by source
investigation. Q4 is resolved: two-line cards, with dimensions verified during
UI work rather than a required one-line comparison. Q6's manual target-slot
investigation is unnecessary for the reused pickup/PlaceInTransfer path; ZOS
handles placement. Furniture Vault remains deferred.

## Current implementation and prior art

Inspected baseline: DEV after the helm exception, not a frozen release candidate.

- CraftedItems.lua (removed in IC commit b82871ca; see IC git history): static list with
  boolean eligibility and the named creator exception.
- [BankTransfers.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>): `ProcessBags`,
  local transfer instructions and queued execution; source-slot identity is not
  revalidated against a group snapshot before every move.
- [Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>): existing Deposit/Withdraw endpoints.
- [ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>): normal runtime
  groups, marker-aware matching and the all-profile saved-data boundary.
- [EditPanelGroupsTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelGroupsTab.lua>):
  existing group-editing and inactive-group behavior.
- Scanning.lua (removed in IC commit d18c7faa; see IC git history): reusable occupied-slot item
  shape and bag scanning for backpack, normal/subscriber banks and chests.
- [Events.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>): current bank-open handling is gated
  by `autoMergeChests`; do not make transfer-panel access depend on that setting.
- [PanelLayout.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/PanelLayout.lua>): existing keyboard
  storage scene/window identities; use bank and house bank for this feature.

### Resolved source findings, 2026-11-28

- **Q1:** `ValidateSavedRules` accepts additional rule fields; `NormalizeRule`
  and `PruneRule` preserve a nonempty transfer-only override. Rename changes
  `displayName`, not the rule key. `ResetRule` clears matching/name overrides
  without clearing unrelated fields. Profile copying deep-copies saved rules,
  and deletion removes the whole custom-group record. The new flag fits these
  existing lifecycle operations.
- `GetRuntimeRules` and `GetActiveTrackedRules` explicitly construct their
  output records, so both need to expose `transferEnabled`. `UpdateRuleFlag`
  only accepts display flags; transfer participation needs its own setter,
  not a new meaning for a display flag.
- **Q5:** `Deposit` supplies `BAG_BANK`; `Withdraw` scans only `BAG_BANK` and
  `BAG_SUBSCRIBER_BANK`. The unchanged compatibility row therefore belongs only
  in normal/subscriber-bank panels, never house chests or Furniture Vault.
- `ExecuteTransferInstruction` already performs
  `PickupInventoryItem` followed by `PlaceInTransfer`. Its queue does not check
  placement outcomes, so existing milestone messages are not confirmation of
  movement. Reuse these mechanics with normal-group outcome bookkeeping.
- Furniture Vault withdrawal already uses `RequestMoveItem` and batched
  completion polling through `SendNextContextStorageWithdrawalBatch` and
  `PollContextStorageWithdrawal`. This remains prior art only: Furniture Vault
  is deferred, and its existing transfers must remain unchanged.
- `PopulateGroupListPane` currently selects the first group when selection is
  absent. The new filtered-out-selection path must suppress that behavior and
  hide the right-hand details as agreed; it is not sufficient to refresh the
  list without handling selection.

### Bottom-strip prior art

The locally installed
[Unboxer.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/Unboxer/Unboxer.lua>), `AddKeyBind` at line 430,
demonstrates a descriptor with a callback, visibility predicate and ordering in
a left-aligned keybind button group. It registers a `StateChange` callback on
`BACKPACK_MENU_BAR_LAYOUT_FRAGMENT`, adds the group through
`KEYBIND_STRIP:AddKeybindButtonGroup` on `SCENE_SHOWN`, and removes it through
`RemoveKeybindButtonGroup` on `SCENE_HIDING`.

Reuse that ZOS registration/lifecycle pattern, not an Unboxer dependency.
Unboxer uses the action `UNBOX_ALL`, declared as rebindable in its
[Bindings.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/Unboxer/Bindings.xml>). The agreed design now uses
an existing repurposed crafted binding, so a binding-free descriptor is no longer
required. Verify the exact bank/house-bank
fragment callbacks before wiring; the backpack fragment example alone does not
establish storage-specific behavior. No Unboxer files were modified.

## Technical options and decisions

Reuse normal groups, runtime matching, profile validation and existing UI patterns.
Store `transferEnabled` directly on each saved normal-group definition, following
the existing account-wide/character-profile ownership. Do not introduce a
character override map, separate participation references, separate group type
or duplicate matching engine. Queued actions still require stable group/profile
identity; do not use editable display names or row indices as executable identity.

The feature is primarily scaffolding for **which** items to move and **where**
to move them. Reuse the current bank/chest pickup-and-place mechanics.
Furniture Vault integration is deferred. Do not replace crafted eligibility,
transfer behavior with a new engine. Retain existing binding identities/assigned
keys, but redirect both to opening the panel. Normal-group source
selection, current-storage routing, lifecycle safeguards and outcome bookkeeping
are the new responsibilities.

### Transfer entry points and responsibility split

Agreed during technical discussion, 2026-11-28:

- Keep selection/routing entry points and shared movement helpers in
  [BankTransfers.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>).
- Rename `ProcessBags(sourceBags, targetBag)` to
  `QueueCraftedItemTransfers(sourceBags, targetBag)`. This is a naming refactor,
  not a change to its crafted eligibility or movement behavior. Update
  [Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>)'s `Deposit`/`Withdraw` calls and directly
  dependent tests; the `Deposit`/`Withdraw` transfer endpoints remain intact.
  Redirect the two existing binding callbacks to the shared panel opener instead.
- Add `QueueGroupItemTransfers` accepting the stable rule key and profile
  context, direction, and current storage context. Final parameter ordering is
  to be specified with the context contract; do not accept a display name,
  UI row index or pre-resolved list from the panel.
- The group entry point resolves current matching source slots when clicked
  using `ItemMatchesRuntimeRule` with bag/slot context. Displayed counts are
  advisory, not an executable snapshot. Validate participation, profile and
  storage before building deduplicated whole-stack instructions.
- Pass resolved instructions to the shared queue/movement helpers. The group
  entry point decides **which items and where**; shared execution handles
  instruction processing, per-step source/context revalidation and normal-group
  outcome bookkeeping around the existing movement calls.
- Preserve storage-specific routing. Reusing shared execution is not permission
  to redirect a chest action to normal bank. Crafted transfer behavior remains
  behind the compatibility action tiles, not direct hotkey execution.
  Do not add Furniture Vault entry points while that storage is deferred.

### Shared candidate selection and button counts

Agreed during technical discussion, 2026-11-28: keep one shared normal-group
candidate-selection helper in
[BankTransfers.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>), alongside the queue
entry points. It consumes group/profile identity, direction and current storage
context, reuses the existing matcher, and returns eligible source-stack candidates
plus their total item quantity. Final helper name and exact return shape remain
to be specified with the queue contracts.

- Deposit scans backpack candidates; Withdraw scans the currently open storage.
  Normal-bank withdrawal includes normal and subscriber-bank bags; house-chest
  withdrawal uses the actual current chest source.
- Count each source slot once and sum stack quantities, not the number of slots.
  Matching stacks of 10 and 5 produce a button count of 15 items.
- The panel calls this helper for direction-specific counts. Refresh counts
  when inventory, group rules or participation changes; no matching logic belongs
  in the UI and opening/refreshed counts never move items.
- `QueueGroupItemTransfers` calls the same helper afresh on explicit activation
  and queues the returned candidates. Do not execute the panel's previously
  resolved list; retain per-step source/context validation during execution.
- Apply the same known transfer-eligibility rules to counting and queue selection.
  Counts remain advisory because final ZOS acceptance is established when moving.
  The fixed crafted compatibility row continues to use the crafted path's
  eligibility, not normal-group matching.

## SavedVariables changes and migration

Working assessment: the proposed fields do not themselves appear to require a
schema bump; retain schema 15 unless further compatibility evidence requires a
change. On 2026-11-28 an isolated Lua 5.1 probe reused
[SavedVariablesTests.lua](../../Tests/SavedVariablesTests.lua)'s fixture
loader with the unmodified `v1.9.0` reader and current DEV reader: 15 assertions
per reader, 30 passed. It exercised true/false/missing group flags, initialized
inactive character data, runtime normalization, rename, built-in reset, profile
switch/copy/delete isolation and preservation of character panel-open state.
No live SavedVariables were read or modified.
An additional isolated probe against both readers passed editor undo,
account-wide backup/recovery, first-use character-profile copy and preservation
of the final bank/house-bank panel-state shape. Persistent regression coverage
is still required before acceptance.
The probe included the then-proposed Furniture Vault panel-state key; the current
feature now retains only bank and house-bank state because vault integration
was subsequently deferred.

This is feasibility evidence, not complete feature acceptance. Add persistent
focused regression cases for the final representation, including editor undo
and saved backup/recovery paths. If an older supported reader cannot safely
read/preserve the final data, bump the schema and test rejection without mutation.
Do not add a transfer-specific item identity or membership structure.
Do not choose a schema number while another draft also proposes a schema change.

Add a character-owned `itemTransfersPanelOpen` table containing optional boolean
keys `bank` and `houseBank`; missing keys mean closed. Do not add Furniture Vault
state while its integration is deferred.
Keep it at character-profile top level, not inside group definitions or the
strictly validated existing `PanelSettings` structure.
Normal bank/subscriber bank share one context. The house-chest context has
independent state, not inherited normal-bank visibility.
Use one shared house-bank key for all house banks/chests per character, not keys
for individual chest IDs. This visibility key must not replace the actual open
chest's bag identity used for counts and transfers. Manual open writes
true; explicit [X] dismissal writes false. Bank-close
hiding leaves it unchanged. No auto-open checkbox or separate competing setting.

Add one optional boolean, `transferEnabled`, to the saved normal-group definition.
`true` enables both Deposit and Withdraw; `false` or a missing value (`nil`) means
OFF. Validate non-boolean values at the saved-data boundary. Account-wide groups
share participation among characters using that profile; character-profile
groups keep character-specific participation. Normal-profile copy carries the
flag with the group definition. No separate override map, direction toggles or
transfer-setting copy operation is needed.
Validate all relevant profiles non-destructively without enabling arbitrary
existing groups. Keep the hardcoded crafted list,
disabled entries and helm exception unchanged. My Crafted Writ Items is a fixed
panel row, not saved group data; do not migrate that list into normal groups.
The exception is temporary: retain it until author-confirmed normal-group deposit
and withdrawal of the helm works. Then remove only the helm entry, retaining the
remaining crafted transfer implementation and compatibility row.
Test immediately previous supported-reader compatibility before normal in-game
data is used; if a schema bump is needed, test rejection without mutation and
exercise actual older-backup migration during UAT.

### Group-flag wiring

Planned changes in [ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>):

- Extend `ValidateSavedRules` to require `transferEnabled` to be nil or boolean
  and restrict transfer participation to normal groups, not the special
  Miscellaneous catch-all.
- Add `SetRuleTransferEnabled(ruleKey, enabled)`: validate a boolean input and
  an existing normal group in the active profile, create a sparse saved override
  for a built-in when needed, store true for ON and nil for OFF, prune empty
  overrides and invalidate the runtime-rule cache. Do not call `UpdateRuleFlag`
  or change Show/Notify/AutoCategory settings.
- Resolve `transferEnabled = saved.transferEnabled == true` in
  `GetRuntimeRules`, and carry it through `GetActiveTrackedRules`.
- Preserve existing name/pattern/reset/copy/delete behavior. Missing flags
  default OFF without creating overrides for every group.
- Existing `CaptureEditorState`/`RestoreEditorState` deep-copy `trackedRules`,
  so transfer toggles belong to the existing group undo snapshot; add focused
  verification rather than a separate transfer undo system.

The left-list callback in
[EditPanelGroupsTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelGroupsTab.lua>) calls the
setter, refreshes transfer-filtered rows/details and refreshes any visible
Item Transfers panel. Exact panel-refresh ownership is still to be finalized.

## Data, compatibility, and failure contracts

Saved group flags and panel settings are external input to validate on load/import.
Maintained internal matcher/executor contracts must fail fast.
Candidate selection and execution are separate: revalidate identity, counts,
destination context and supported bag/space constraints immediately before each move.
Use supported ZOS transfer APIs without bypassing restrictions or adding
optional-addon protection filters. Reuse existing movement helpers/sequences.
Confirm actual movement rather than treating
an accepted API call as completion. Report partial completion/cancellation
explicitly; aggregate rejected or unconfirmed moves into one concise user warning
per normal-group operation, not repeated per-item alerts or a Lua error.
Only confirmed moves count as completed; internal defects still fail fast.
The existing crafted transfer path behind the compatibility tiles is outside
this new outcome-reporting contract; the repurposed hotkeys only open the panel.
No synthetic test may move live inventory or change live SavedVariables.

## Implementation tasks

### Concrete implementation contracts for review

The author authorized committing the baseline, creating the feature branch,
completing independent reviews and proceeding directly to implementation on
2026-11-28. Confirmed findings are corrected unless they require an author
decision. This authorization is conditional on completing the review gates;
in-game acceptance and release remain separate.

- Banking owns `GetItemTransferContext()`, returning nil outside normal/subscriber
  bank or house chest, otherwise `{ key = "bank" | "houseBank", bagId = ... }`.
  Normal/subscriber bags share a visibility key; a chest retains its exact bag ID.
  Read `bagId` from `GetBankingBag()`, mapping normal/subscriber bags to bank and
  accepting only `IsHouseBankBag(bagId)` for houseBank.
  Require `IsBankOpen()` and reject guild-bank context. Storage identity is
  rechecked before every move, not inferred from the visibility key.
- Banking owns `CollectGroupTransferCandidates(profile, ruleKey, direction,
  context)`, returning candidates and total quantity. Each candidate contains
  source bag/slot, item ID, item link, unique item identity and expected whole-stack
  count. Use the shared matcher with bag/slot context, never Show/Notify/isHidden
  filtering. Use `"deposit"`/`"withdraw"` directions and deduplicate source slots.
  The supplied profile must be the active profile, and the rule must be a
  transfer-enabled nonvirtual normal group.
- `QueueGroupItemTransfers(profile, ruleKey, direction, context)` builds a fresh
  candidate snapshot, captures active profile/rule/context identity and permits
  one group operation at a time. `CancelGroupItemTransfers(reason)` stops pending
  instructions, not a move already submitted to ZOS. Expose
  `IsGroupItemTransferRunning()` and read-only operation progress to the panel.
- Shared movement retains pickup/PlaceInTransfer. Group operations require an
  empty cursor before pickup and validate that pickup selected the intended
  bag/slot before placement. Never place an unrelated user-held cursor item.
  Poll source decrement and destination increment for the exact item variant,
  counting only confirmed quantity. If placement leaves our identified source
  item on the cursor, return it with `ClearCursor()` and report rejection; never
  clear an unrelated cursor item. Stop as uncertain if cursor ownership changed.
  Use existing 100ms polling/10-second timeout
  prior art and bankItemDelay between instructions. Explicit rejected items may
  be skipped; unknown/partial outcomes, context/profile/rule changes or a busy
  cursor stop pending work. Report one final normal-group warning with confirmed
  totals and failures, without asserting that uncertain items never moved.
- Refuse conflicting starts with chest auto-merge and existing context-menu
  transfer work, and prevent those paths from starting while a group run is
  active. Preserve crafted action-tile movement behavior; it cannot overlap a
  group run. No automatic retries after an uncertain outcome.
  Add an active token to the existing crafted/merge queue, cleared on completion
  or storage close, and expose `IsSharedTransferWorkRunning()`; this bookkeeping
  preserves existing movement/eligibility while making exclusion enforceable.
- `Banking\ItemTransfersPanel.xml` defines the top-level panel and two-line card
  template; `Banking\ItemTransfersPanel.lua` owns `OpenItemTransfers`,
  `RefreshItemTransfersPanel`, initialization and context lifecycle. Load XML
  before Lua after the editor/tracker modules but before Core events in the
  manifest. Init calls panel initialization after saved profiles are prepared.
  Cards use flat mouse-enabled buttons, existing deposit/withdraw textures,
  count labels, hover/pressed fills, and fixed directional columns. [X] records
  closed without canceling an existing run. Manage Groups calls the existing group
  editor; leaving storage cancels pending work. No new footer/control is required.
- Register storage scene `StateChange` callbacks for `"bank"` and `"houseBank"`
  to add/remove one keybind group and restore/hide the panel. Use the existing
  deposit action ID for the descriptor and `OpenItemTransfers` as callback.
  Do not rely on the autoMergeChests-gated bank event. Register independent
  inventory-update refresh handling while these scenes are active, coalescing
  updates; panel counts never depend on HUD/notification settings. Capture the
  current context when scheduling refreshes so old callbacks cannot reopen a
  closed panel or retarget a chest.
  Enabled inactive marker groups report their `inactiveReason`, not a misleading
  No items to transfer result; they expose no executable direction buttons.
- Both existing Bindings.xml callbacks call `OpenItemTransfers`; existing
  Deposit/Withdraw functions continue calling `QueueCraftedItemTransfers`.
  Banking also owns crafted candidate counting so its compatibility card and
  crafted execution use the same eligibility, including the temporary helm.
- Saved-data changes belong in ItemDatabase: validate all profiles and backups
  before constructors, add the group setter/runtime projection, and validate
  character `itemTransfersPanelOpen` boolean keys without copying them with
  group profiles. Group editor adds the transfer toggle and transient filters,
  default both checked on opening; disappearing selection must not auto-select
  another row. New callbacks use current group/profile identity, not row index.
- Add a read-only `/ictransferstatus` diagnostic that prints current storage,
  scene/panel state, enabled groups, direction counts and operation status.
  The existing Debug key invokes the same report after normal diagnostics.
  Neither this report nor offline tests move inventory or change settings.
  In-game UI/API investigation and acceptance require author testing; do not
  label them passed based on stubs.

1. **Complete remaining technical contracts.** No code-task prerequisite.
   Representation and ordinary group-lifecycle preservation are established
   above. Resolve Q2/Q3 and complete schema compatibility evidence before
   independent plan review. Use two-line cards and verify dimensions during UI
   work; no one-line comparison or manual destination-slot design is required.
2. **Prepare saved transfer configuration and editing.** Depends on task 1 and
   GO to code. Add optional `transferEnabled` to saved normal-group definitions and
   expose it through a direct left-list toggle only; do not duplicate it with an
   inspector checkbox. Enable both Deposit and Withdraw without direction-specific
   toggles.
   Add Transfer enabled/disabled list filters on the same line as search,
   initially both checked, composed
   with search independently of Show/Notify.
   Reapply filters immediately after a toggle. If the selected group becomes
   filtered out, clear its selection and right-hand details without selecting
   another group or closing Manage Groups.
   Follow the spec's revised Manage Groups mockup and existing tracking-control
   look and feel; verify readable
   widths without adding a separate configuration tab or individual-item settings.
   Leave membership editing and
   matching semantics unchanged. Preserve baseline eligibility.
   Normal-profile copy must preserve the flag with its group; profile switching
   selects that profile's participation, without an override layer.
   Trace normalization, rename/deletion and queued profile/group changes so the
   flag is preserved appropriately and pending actions cannot retarget an
   unrelated group.
   Covers AC1/AC2/AC4/AC7/AC8.
3. **Add selection/routing around existing transfers.** Depends on validated configuration
   from task 2. Implement the entry-point split above in
   [BankTransfers.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>), including the
   behavior-preserving `QueueCraftedItemTransfers` rename and its dependent
   callers/tests. `QueueGroupItemTransfers` resolves candidates from its group,
   profile, direction and storage inputs at action time, then passes instructions
   to shared execution. Its candidate helper also supplies panel counts by
   summing eligible stack quantities without duplicating UI matching logic.
   Reuse compiled matching, apply transfer eligibility separately,
   deduplicate slots and revalidate queued candidates. Reuse existing bank/chest
   pickup/place calls rather than building a replacement movement engine.
   Do not add Furniture Vault execution while it is deferred. Cover cancellation,
   destination availability, concurrency and confirmed outcome reporting.
   Aggregate items that did not move into one concise warning per operation.
   Covers AC5/AC6.
4. **Add bank panel and compatibility endpoints.** Depends on tasks 2/3.
   Show direction-correct candidates and invoke explicit actions; keep existing
   crafted transfer behavior while repurposing existing keys to panel opening.
   Limit panel actions
   to one group and whole eligible stacks in the currently open supported storage; introduce no new
   group bindings. Covers AC3/AC4/AC9.
   - Include a fixed virtual **My Crafted Writ Items** row only in contexts
     supported by the crafted transfer endpoints, independently of enabled normal groups.
     Its Deposit/Withdraw callbacks
     directly call [Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>)'s existing `Deposit` and
     `Withdraw` endpoints. Do not replace their transfer implementation,
     create a saved compatibility group or add creator-policy controls.
   - Compute this row's direction-specific counts using the existing
     `QueueCraftedItemTransfers` eligibility (currently `ProcessBags`), including current-character crafting, disabled
     glyph entries and the helm exception. Finalize shared eligibility access
     during detailed planning; do not invent a divergent matching policy.
     Use the same icons, button labels/alignment and zero-count omission as
     normal-group rows.
     Limit the compatibility row to normal/subscriber bank. Omit it in every
     house-chest and Furniture Vault panel; the unchanged withdrawal endpoint
     cannot read those sources. Do not change the legacy path or send an action
     to a different bank.
     Normal-group chest execution belongs to task 3 and uses the actual open
     chest's supported APIs and constraints. Furniture Vault execution is deferred.
   - After normal-group execution and the bank UI are implemented and tested,
     verify that the author can configure a helm group and deposit/withdraw it.
     Only then remove its `anyCreator` entry from
     CraftedItems.lua (removed in IC commit b82871ca; see IC git history), update relevant
     regression expectations and documentation, and verify that the normal group
     handles it while remaining crafted tile behavior stays unchanged. No removal
     before the replacement is usable.
   - Add an **Item Transfers...** access action to the existing bottom menu/keybind
     strip in normal bank and house-chest scenes, reusing the existing
     `InventoryCompanion_Deposit_Crafted_Items` action for its descriptor.
     Both existing crafted actions open the same panel; no new binding identity
     or binding-free descriptor is required. Verify storage wiring under Q2.
     Show it only while the supported storage is open and remove it on scene exit.
     Follow the local Unboxer fragment-state/AddKeybindButtonGroup pattern,
     using our own descriptor and callback; verify mouse/key activation and
     storage-specific registration before marking Q2 resolved.
     Its callback opens the panel without invoking transfer execution.
     Add a shared `OpenItemTransfers` access endpoint in the panel's owning Lua
     module (file/load order to be finalized). The strip and both existing
     [Bindings.xml](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Bindings.xml>) action callbacks call it:
     `InventoryCompanion_Deposit_Crafted_Items` and
     `InventoryCompanion_Withdraw_Crafted_Items`. Preserve these action names
     and assigned keys; update the two Controls display strings in
     [Init.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Init.lua>) to describe opening Item Transfers.
     In supported storage, opening records remembered-open true and refreshes/
     raises the panel; repeated keys do not close it or transfer items.
     Outside supported storage, report unavailable access without opening the
     panel or invoking a crafted transfer. Keep `Deposit`/`Withdraw` themselves
     as transfer endpoints for crafted tiles to avoid recursive panel opening.
     Exclude guild-bank scenes entirely, rather than adding a warning-and-proceed
     path. House-chest panel/execution is included; Furniture Vault exposes no
     feature panel/access action while deferred.
   - Implement the ASCII layout in the spec: title, **Manage Groups** beside it,
     **[X]** at the right, group labels, count-bearing
     **Deposit N items** / **Withdraw N items** buttons and
     **Manage Groups**. Do not add a header/count grid.
     Build Deposit/Withdraw as flat action tiles with a subtle filled background,
     existing direction icon and readable action/count label, clear hover
     highlighting and pressed feedback. Do not use the standard ZOS button
     treatment with top/bottom borders. Apply this styling to normal-group and
     crafted compatibility actions; verify click affordance and visual states
     in the initial two-line layout and in-game UI checks.
     Keep the title/management/close header visible when the group list scrolls;
     do not add a settings footer or auto-open checkbox.
     **[X]** is the only explicit dismissal control; the bank-side button opens
     or raises the panel, not toggles it closed. Bank close still hides it.
     Do not display the technical "Whole eligible stacks; one group per action"
     footer; retain those execution semantics without adding that panel text.
     Keep each direction's buttons aligned across groups; hide zero-count
     direction buttons without shifting the other direction. Retain both-zero
     cards below actionable groups with dimmed text and **No items to transfer**;
     refresh their placement when eligibility changes. Use two-line group cards:
     name above aligned action tiles. Verify short/long names and tile labels
     at the chosen dimensions; the author may request refinement after trying it.
     Reuse the deposit/withdraw textures already used by
     [EditPanelGroupsTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelGroupsTab.lua>)'s
     Include/Exclude lists: `EsoUI/Art/Bank/bank_tabicon_deposit_up.dds` and
     `EsoUI/Art/Bank/bank_tabicon_withdraw_up.dds`. Show the appropriate icon
     alongside each button's action/count label and include it in sizing/alignment
     checks; do not add new image assets.
     The management action opens the existing group editor; no Transfer All button.
   - Proposed panel lifecycle handlers: `ShowItemTransferPanel` refreshes the
     eligible rows and shows the panel. Separate explicit dismissal (save closed)
     from bank-close hiding (preserve remembered state). Ownership/file/load-order
     details must be finalized after inspecting the bank UI and existing controls.
   - On a supported-storage opening, show its access button and open the panel
     only when the current character's corresponding storage remembered-open state is
     true. Existing UI refreshes must
     not repeatedly reopen a manually dismissed panel during the same visit.
     The bank-side button may reopen it.
   - The bank-side open button saves remembered-open true. [X] saves false and
     dismisses the panel; neither action executes a transfer.
   - Bank close hides button/panel without altering remembered-open and cancels
     pending work under task 3's contract. Panel dismissal must not cancel
     unrelated existing transfers.
   - Refresh button labels from direction-specific eligible candidates; omit
     zero-count directions and report other unavailable states explicitly.
     Recheck candidates at explicit
     action time rather than treating displayed counts as a transfer snapshot.
     Deposit/Withdraw callbacks immediately invoke the validated group executor;
     do not insert a confirmation dialog or separate preview workflow.
5. **Review, test and document.** Depends on delivered tasks 2-4.
   Focused offline matching/migration/execution/UI-callback tests followed by
   independent code review and approved, backed-up in-game UAT.

Concrete files/methods, ownership, manifest order and callback sequencing are
recorded above. Actual layout rendering, scene delivery, cursor timing and chest
withdrawal remain in-game verification items, not claimed passed by offline tests.

## Verification and acceptance mapping

| Spec criteria | Tasks | Required evidence | Actual result |
|---|---|---|---|
| AC1/AC2/AC4/AC7/AC8 | 1/2/4 | Shared matching, group toggle/filter/selection/undo tests, fixed-row callback/count parity, profile copy and older-reader preservation. Migration/downgrade tests and actual older-schema backup UAT if a schema change proves necessary. | Offline tests PASS, including actual `v1.9.0` reader preservation, undo/reset/rename/backup/copy and malformed inactive-profile/backup rejection. Schema remains 15. Real marker/UI checks PENDING. |
| AC5/AC6 | 3 | Synthetic changed-slot, overlap, cancellation, space, API-rejection/no-movement and partial-completion cases; verify one summary warning and confirmed-only totals. Safe in-game checks, using a known non-bankable item if available. | Synthetic execution tests PASS in full suite. Real cursor, bank/chest placement and failure-timing UAT PENDING. |
| AC3/AC9 | 4 | Default closed; manual opening saves open for that storage context; close/reopen preserves state; [X] saves closed; independent bank/chest autoshow, correct current-storage counts/actions and reload persistence; guild-bank/Furniture Vault exclusion; supported-storage and legacy compatibility UAT. | Isolated panel lifecycle/count/callback/idle-refresh tests PASS. Actual scene/keybind delivery, rendering and reload persistence UAT PENDING. |
| All retained criteria | 5 | Lua 5.1 regression results, independent review and Tim's acceptance evidence. | Full offline suite 410/410 PASS; independent code review found no significant issues. In-game acceptance PENDING. |

## Independent plan review

Reviewer: independent rubber-duck agent `3c6f1780-8fb0-42b2-a225-46e327c919a6`.
Reviewed revision: `db956d8e` plus concrete implementation contracts and the
2026-11-28 focused corrections. Initial findings: active shared-queue token,
cursor ownership/recovery, context source, lifecycle independence, crafted
count extraction, inactive feedback and cancellation scope. Corrected contracts
were re-reviewed; final conclusion: clear to implement, no coding blocker or
unresolved product decision. Real cursor/scene/chest/FCO behavior remains UAT.

## Approvals

- Explicit spec/plan approval: author's 2026-11-28 conditional authorization
  to proceed when reviews complete; final independent re-review completed.
- Explicit GO to code: "you move directly to implementation when reviews are
  complete, again stopping only if you need a decision"; condition satisfied.

## Implementation record and deviations

2026-11-28: Drafted product discussion and provisional outline only. No
user-configurable transfer functionality implemented.
2026-11-28: Recorded the narrowed first-version scope and next-release intent.
Remaining product decisions, detailed plan, reviews and GO to code remain pending.
2026-11-28: Recorded agreed bank-side button access, panel-local saved auto-open
checkbox and the ASCII layout in the spec, with lifecycle/callback requirements
above. No runtime/UI implementation performed.
2026-11-28: Subsequent discussion superseded that checkbox with remembered
open/[X]-closed state. Participation follows existing group profile ownership,
with a sole left-list toggle and filters beside search. Source investigation
resolved Q1/Q5 and found lifecycle/selection integration requirements. Recorded
30 passing isolated reader-preservation assertions and the author's direction
to reuse existing movement mechanics. Runtime implementation remains unstarted.
2026-11-28: Author selected two-line cards initially, with refinement after use
if needed. Both existing crafted action identities/assigned keys are retained
but open/raise Item Transfers instead of moving items. Crafted tiles continue
calling the transfer endpoints directly; no new binding identity is needed.
2026-11-28: Author deferred Furniture Vault because its use would require
furniture-focused groups. Removed vault panel/actions, remembered state and
execution/iteration investigation from current implementation scope; existing
vault transfers remain unchanged.
2026-11-28: Committed the discussion baseline as `db956d8e`, created the approved
`feature/group-storage-transfers` branch, completed independent design re-review
and implemented the reviewed contracts. Added sparse group participation and
character panel-state validation, transfer filters, banking selection/confirmed
execution, flat two-line panel, compatibility row and retained binding IDs.
Existing search-only selection behavior is preserved; transfer filters clear
selection without replacement. Creating a new OFF group clears Search and
enables the disabled filter so it remains visible/editable.
2026-11-28: Fixed an integration gap found during verification: an idle visible
panel now compares cached runtime-rule/profile identities and coalesces refresh
after rename, matching edits, delete, undo and profile changes. Unchanged ticks
do not collect candidates, and hidden panels are never reopened by refresh.
Added a focused regression for this behavior.
2026-11-28: Full Lua 5.1 offline runner passed 410/410 tests (baseline 388/388).
Persistent tests exercised actual `v1.9.0` and current readers, sparse participation
preservation and malformed inactive profiles/retained backups before constructors.
No schema or addon version bump, live SavedVariables access, live item movement,
staging, publication or helm removal occurred. Updated working BBCode manual,
readme and changelog; frozen release documents are untouched.

## Independent code review and verification

- Independent code reviewer: `e1d919a4-3906-4324-a9cc-2f0d9a3322b9`;
  reviewed the implementation diff/new files against base `db956d8e`.
  Final conclusion: "No significant issues found in the reviewed changes."
  No code corrections were required by this review.
- Validation: `python Project\Tests\Run-RuleTests.py`, 410/410 PASS, Lua 5.1.
  Init/debug fixture dependencies were updated, and existing search-only
  selection behavior was preserved after the first targeted regression run.
  New/changed XML parsed successfully; flat action-tile control contracts,
  manifest XML-before-Lua ordering and `git diff --check` passed.
- Environmental limits: ESO client UAT not performed. Verify chest withdrawal
  through `PlaceInTransfer(BAG_BACKPACK)`, cursor readback timing, bank/houseBank
  scene/keybind behavior, FCO marker matching and flat-card/group-editor rendering.
  Use `/ictransferstatus` or the Debug Key for read-only investigation.
  Stop for a decision if real mechanics contradict the approved routing contract.

## Acceptance and handoff

Post-build observations, fixes and acceptance evidence are tracked in
[003 ItemTransferList - Post Implementation.md](<003 ItemTransferList - Post Implementation.md>).

- Tim accepted the completed feature on 2026-11-29: "its done!" The preceding
  in-game UI/transfer feedback is retained in the post-implementation record.
  This does not certify each previously pending cursor/FCO/storage failure case.
- Final full offline suite: 429/429 passed in Lua 5.1. Retained
  [actual output](../../Tests/Evidence/ItemTransferList-20261129-Offline.txt).
- Working user documentation and TODO updated; records archived on 2026-11-29.
- Commit/merge approved on 2026-11-29: "ok lets commit that, and merge it back onto main, and check the changelog".
- Release: separate process; not authorized by feature acceptance.
