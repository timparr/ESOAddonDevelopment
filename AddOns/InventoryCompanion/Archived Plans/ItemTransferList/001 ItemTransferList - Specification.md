# Item Transfer Groups: feature spec

Status: ACCEPTED - archived feature specification
TODO item: [D12, User-Configurable Item Transfer List](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-11-29
Implementation plan: [002 ItemTransferList - Implementation Plan.md](<002 ItemTransferList - Implementation Plan.md>)

## Overview / proposed changelog text

Delivered feature; draft release wording, not yet published.

### Headline Feature: Semi-automatic bank transfers

Do you find yourself always transferring your "sell at guild store" items from
bank to backpack and back again? Your deconstruction items? What about your
potions and gear sets?

Well, now you can automate that process (sort of).

You just need to enable the groups you want to be able to transfer, and then open
your bank. The Item Transfers panel shows your enabled groups and how many
eligible items are available to move. Choose **Withdraw** to bring a group's
items into your backpack, or **Deposit** to put them back in the bank. The addon
queues the eligible whole stacks for that group, so you do not have to move each
item individually.

Use your normal Inventory Companion groups, with familiar Include/Exclude rules
and optional FCO ItemSaver marker matches, to decide what belongs in each group.
Transfer participation is separate from showing a group on the tracker or
receiving pickup notifications.

You stay in control: nothing moves just because you open the bank. Choose one
group and direction at a time; the panel shows progress and reports anything
that could not be moved. Both existing crafted-item hotkeys now open the panel
instead of moving items directly. Its My Crafted Writ Items actions retain the
current crafted eligibility, including the Helm of the Veiled Heritance exception.

First-version scope agreed on 28 November: reuse existing normal groups, a
storage-side panel, one group per action and whole eligible stacks. Supported
storage includes normal/subscriber bank and house chests. Furniture Vault is
deferred for now; guild bank is excluded. No automatic transfers, new hotkeys, custom quantities
or cross-group batch actions.
Retain existing Deposit/Withdraw binding identities and assigned keys, repurposed
to open the panel without moving items.
Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Value, effort and delivery target

This is useful for moving crafted writ gear, selected set pieces and marker-defined
items without editing a hardcoded list. A visible bank panel exposes group names,
direction and eligible counts rather than requiring remembered key assignments.

This is a medium-sized feature, not another minor fix. Reusing normal groups and
compiled matching reduces effort, but safe transfer execution, profile/schema
migration, bank-panel lifecycle and in-game verification remain substantial work.
No delivery-time estimate has been established.

The author intends to tackle this alongside
[Quieter Panels and Quick Controls](<../QuieterPanelsAndQuickControls/001 QuieterPanelsAndQuickControls - Specification.md>)
for the next release. They remain separate feature scopes with their own reviews
and acceptance. This target is not a GO to code, a release-version agreement, or
authorization to stage/publish.

## Open questions

None currently. The initial two-line cards were refined into compact mirrored
routes with fixed bag/bank colours, interchangeable help/progress and active-group
contrast. Tim accepted the completed feature on 2026-11-29: "its done!"
See the [post-implementation record](<003 ItemTransferList - Post Implementation.md>)
for the historical decisions, verification and limits of recorded evidence.

## Scope and non-goals

Agreed first-version scope:

- Existing normal groups determine membership through their established matching
  rules; add independent on/off transfer participation, not new membership rules.
- A bank-side UI for initiating one normal group's transfer per action, showing
  direction, eligibility and results. Move all eligible whole stacks matching
  that group in the selected direction.
- Keep existing crafted-item binding identities/assigned keys, but make both
  open the panel rather than transfer directly. Keep the crafted movement path.
  Show a fixed virtual row, **My Crafted Writ Items**, only in storage where
  the unchanged crafted transfer endpoints work against the current storage.
- Reuse existing normal groups with independent transfer configuration, not a
  separate group type or matching engine.
- Normal/subscriber bank and house chests, each using the currently
  open storage as its transfer destination/source.

Not included without further agreement:

- Automatic deposit on bank opening, restock targets, stack balancing, currency
  transfers, guild-bank transfers, Craft Bag actions, or remote
  inventory moves.
- Furniture Vault panel/actions are deferred. The author chose to leave it out
  for now because that use would require furniture-focused groups.
- Selling, deleting, deconstructing, bypassing ZOS transfer restrictions, or
  adding optional-addon protection integrations.
- New item-matching syntax or changed AutoCategory/tracker notification semantics.
- New creator restrictions, conversion of the hardcoded crafted list into editable
  groups, or replacing the existing crafted transfer mechanics. Future
  item-check filters belong to [D9, Group Pattern Filters](../../../../Tasks/TODO.md).
- Numbered group hotkeys, custom quantities, selected-member transfers and batch
  actions across groups are deferred.
- Quieter Panels and Quick Controls is a separate feature.

## User experience and behavior

### Group creation and editing

Create or select a normal group and edit its membership through the existing
group editor. This transfer feature consumes the group's resolved matches; item
identity, variant selection and matching syntax are the group's responsibility.
Do not add a transfer-specific exact-item selector or membership representation.

Select an existing normal group and configure its independent transfer role.
A transfer-only group must not appear on the HUD, emit
pickup alerts, or join AutoCategory merely because it was created for transfers.
Show that editing a shared group's matching definition also
affects existing uses; transfer participation is not the group's Show/Notify flag.

Use the existing normal-group matcher unchanged, including its Include/Exclude
and marker semantics. Transfer eligibility is applied separately after matching.
Do not introduce transfer-specific AND/OR rules or override group exclusions.

### Manage Groups transfer controls

Keep transfer configuration in Manage Groups, not a separate settings tab.
Add a directly clickable transfer toggle beside each normal group in the left
list, using the existing Manage Tracking controls' look and feel. This is the
only participation control and edits `transferEnabled` without moving items.
Do not duplicate it with a checkbox in the selected-group inspector; keep the
inspector focused on group membership.

Add **Transfer enabled** and **Transfer disabled** filter checkboxes on the same
line as the search field, both checked initially. These filters work with the existing search
and are independent of Show/Notify settings, so transfer-only groups remain
discoverable. Keep the controls readable; do not assume the list needs cramped
or icon-only controls. Final widths and anchors require visual verification.
Do not add individual-item transfer participation or new Show/Notify controls.

Reapply search and transfer filters immediately after a participation change.
If the group no longer matches, remove its row from the visible list. If it was
selected, clear the selection and dismiss its details in the right-hand pane;
do not automatically select another group. Keep Manage Groups itself open.

Revised Manage Groups mockup; names and patterns are illustrative:

```text
+-------------------------------------------------------------------------------------------+
| MANAGE GROUPS                                                                         [X] |
| [Main Settings] [Manage Tracking] [Manage Groups] [Manage AutoCategory]                     |
|-------------------------------------------------------------------------------------------|
| Search: [____________]  [x] Transfer enabled  [x] Transfer disabled           [+ New Group] |
|                                                                                           |
| GROUPS                       Transfers | Sell at guild store (12 explicit items) [Edit]   |
|                                        |                                                  |
| > Sell at guild store          [ On ]  |                                                  |
|   Deconstruction               [ On ]  |                                                  |
|   Potions                      [ Off ] | Any Include can match; Exclude removes items.    |
|   PvP gear                     [ Off ] |--------------------------------------------------|
|                                        | Include                                          |
|                                        |   [pattern________________________]          [X] |
|                                        |   [FCO marker_____________________]          [X] |
|                                        |                                                  |
|                                        | Exclude                                          |
|                                        |   [pattern________________________]          [X] |
|                                        |                                                  |
|                                        | [+ Add Pattern] [+ Add FCO Marker]               |
|                                        |                                                  |
|                                        | [Hide Group] [Delete Group]                       |
+-------------------------------------------------------------------------------------------+
```

The On/Off buttons illustrate the sole participation controls. Existing group-specific actions
remain unchanged; the mockup shows a user-created group's actions.

### On/off and profile behavior

Each group has one profile-owned transfer participation toggle enabling both
Deposit and Withdraw; there are no deposit-only or withdraw-only toggles.
Off removes it from executable
transfer choices while retaining its definition. New arbitrary groups start off
for transfers until the user enables them. Where supported, the fixed My Crafted
Writ Items row is present independently of normal-group transfer participation.
Transfer participation follows the normal group's existing profile ownership:
account-wide groups share the toggle across characters using that profile;
character-profile groups have character-specific participation. There is no
character override layer over account-wide groups. Store `transferEnabled` on the
saved group definition; a missing value (`nil`) means OFF.

Turning tracking visibility or notifications off must not silently change transfer
participation, and vice versa. Profile selection, copy, rename and deletion must
leave no stale transfer targets or mismatched labels.
Normal-profile copy carries transfer participation with the copied group
definition. No separate transfer-setting copy action is needed.

### Bank-side panel

Provide an **Item Transfers...** button in the supported storage UI while that
storage is open. The preferred placement is the existing bottom menu/keybind
strip for bank and house-bank scenes. Reuse an existing repurposed crafted-item
binding for the strip action; no binding-free descriptor or new binding identity
is required. Verify storage-specific strip lifecycle/placement before
implementation. Both existing crafted-item hotkeys also open or raise the panel
in supported storage without moving items. They do not close an already-open
panel. Default to opening only through the strip action or these existing keys.

Remember whether the user left the panel open, defaulting to closed for new
settings. Opening it with the bank-side button records it as open. Closing the
storage hides the panel but preserves that context's remembered state, so it reopens
on the next visit to that storage context. Closing the panel with **[X]** records
that context as closed, so it stays
closed on subsequent visits until opened with the bank-side button again.

There is no Show when banking checkbox. Remembered state persists across reloads per character and storage type.
Normal bank and its subscriber extension share one bank context. House chests
have their own independent autoshow/remembered-open state, not inherited from
the normal bank. These states follow the agreed last-open/[X]
behavior, not a restored panel checkbox. All house banks/chests share one
house-bank remembered-open state per character; there is no per-chest setting.
Automatic panel opening is not
automatic item movement.

Agreed layout direction; final sizes and anchors remain to be designed:

```text
+-------------------------- BANK --------------------------+
|  Your bank's normal inventory                           |
+---------------------------------------------------------+

Bottom menu/keybind strip (reuse existing binding):
[ Existing storage actions ]       [ Item Transfers... ]

+--------------------------------------------------------+
|  ITEM TRANSFERS           [Manage Groups]          [X]  |
| Click [bag] <- [bank] to withdraw and [bag] -> [bank] to deposit items. |
|                                                        |
|  [icon] Sell...       [12 [bag] -> [bank]] [[bag] <- [bank] 28] |
|  [icon] Deconstruct                      [[bag] <- [bank] 16] |
|  [icon] Potions       [8 [bag] -> [bank]]  [[bag] <- [bank] 4]  |
|  [icon] My Crafted... [24 [bag] -> [bank]]                     |
|                                                        |
|  [icon] Empty group          No items to transfer      |
|                                                        |
+--------------------------------------------------------+
```

Normal-group names/counts are examples, not automatically created groups.
My Crafted Writ Items is the fixed compatibility row described below.
Do not use a grid
with separate Group/Backpack/Bank headers or count cells. Put the eligible count
beside its source icon in each action route.
Omit a direction's button when its eligible count is zero. Keep Deposit buttons
aligned with one another and Withdraw buttons aligned with one another; a missing
direction must not shift the other into its space. Put Deposit left of Withdraw
beside the group name, shown once. Deposit reads `55 [bag] -> [bank]`; Withdraw
reads `[bag] <- [bank] 33`. Both routes keep bag on the left and bank on the
right; the arrow shows movement. The quantity belongs to the source. Use
`EsoUI/Art/Tooltips/icon_bag.dds` and `EsoUI/Art/Tooltips/icon_bank.dds`,
with fixed bright blue for the bag and amber-gold for the bank at full opacity.
Each quantity takes its source colour; destination icons keep their own location
colour and arrows remain neutral. Colours do not inherit or change progress-bar
preferences. Tooltips show only the action and quantity, for example
`Deposit 23` / `Withdraw 11`. Distinct routes,
fixed positions and tooltips preserve identification without relying on colour.
Right-align Deposit's leading quantity and left-align Withdraw's final quantity,
each beside its source icon with a 3px gap. Use 3px edge
padding and internal gaps without reducing fonts or icon sizes. Measure the shared
action width from the largest visible quantity. The fixed header shows one short
sentence while idle: `Click [bag] <- [bank] to withdraw and [bag] -> [bank] to deposit items.`
Use full-brightness text with neutral grey 16px icons, not the buttons' blue/gold
colours. During transfers, existing progress replaces the instruction in the
same single-line slot. Keep one blank line underneath either, so the list never
jumps when work starts or finishes.
Both buttons in the active group stay full contrast, because both quantities
change; other groups' buttons dim. Active identity includes the operation's
profile/rule key, or the crafted compatibility queue. Unrelated chest merging
must not highlight the crafted row. All conflicting actions remain blocked.
Keep the progress label's confirmed outcomes unchanged.
This replaces the earlier single directional-icon trial.

Style the Deposit/Withdraw actions as flat action tiles inside each group card,
not standard ZOS buttons with top and bottom borders. Use a soft translucent charcoal
background, the source/destination icons and readable quantity, with
clear hover highlighting and pressed feedback. Apply the same styling to the
crafted compatibility row. Retain aligned direction slots and zero-count
omission; the tiles must still look clickable. The ASCII button outlines above
denote interactive areas, not the standard ZOS bordered-button treatment.
Use one faint full-row divider rather than individual button borders.
Verify font fitting and appearance in-game.
Use readable `ZoFontGame` fonts for quantities and instructions. The fixed
header slot and the blank line below it are reserved permanently. The list
starts at the same position for idle, group-transfer and shared-transfer states.

The 2026-11-29 post-implementation refinement supersedes the initial two-line
group block and proposed W/D labels: use a 38px row with a leading small
group icon without a backing, an ellipsized name, then two side-by-side 28px
actions separated by 6px. The name and group icon are centred beside the pair. Long names
must not squeeze the buttons. Empty/inactive status occupies the action area.
The 2026-11-28 refinement adds one representative
group icon: first Include FCO marker, otherwise a matching item
icon, otherwise a generic group icon. Exclude markers never supply the title
icon. Do not add multiple group icons or a group-icon hover tooltip; the group
icon is non-clickable. Keep empty/inactive rows dimmed and separate them from
preceding usable rows by a small gap, only when both sections exist.

Without a saved user position, the panel sits immediately left of the
bank/house-chest window with bottom edges aligned. Its rectangle takes priority over other displaced IC
panels. Respect the visible backdrop, screen bounds and keybind strip; use
existing safe placement when the preferred location cannot fit. Automatic moves
do not save layout data or interrupt dragging.

Dragging uses the same snapping/docking as other IC panels; Shift-release keeps
the exact drop. Save the chosen position per character, separately for bank
(including subscriber bank) and all house chests, and restore it after reopening
or reload. These positions remain character-owned across group/profile copies.
Temporary avoidance never overwrites them, and canceled drags never save.

When both directions have zero eligible items, retain the card at the bottom
of the list, after actionable groups, with dimmed text and **No items to transfer**.
Do not rely on colour alone or hide the enabled group entirely.
If a group's required marker integration is unavailable, show its established
inactive reason instead of No items to transfer, with no executable action tiles.
Place **[Manage Groups]** beside the panel title at the top, with **[X]** on
the right. Keep the header accessible when the group list scrolls. No settings
footer or auto-open checkbox is needed.
The **[X]** is the only explicit panel-dismissal control; there is no additional
Close button and the bank-side open button is not a show/hide toggle.
Dismissal records closed but does not cancel an existing transfer run. Storage
closure/context changes cancel pending work; do not add a separate Cancel button.
Closing the bank still hides the panel automatically without changing its
remembered state. Manage Groups opens editing; it is not a dismissal action.
Do not display "Whole eligible stacks; one group per action" as panel help text.
That is an execution requirement, not a user-facing instruction; the named group
and Deposit/Withdraw count-bearing buttons explain the action.

Counts must be direction-specific: backpack candidates for Deposit; candidates
in the currently open supported storage for Withdraw. The Withdraw route
uses that storage's inventory, never another bank's cached contents.
Never show one count as if it
applied to both directions. Items known to be ineligible do not inflate eligible
counts; final ZOS acceptance is established during execution. Manage Groups opens the
familiar group editor with transfer participation controls. No Transfer All action.

Report unavailable actions with a reason, not a success-shaped no-op; omission
of zero-count direction buttons is intentional. Both-zero cards use the agreed
dimmed, bottom-of-list **No items to transfer** presentation.
Offer access to group management without starting transfers. Show progress,
completed counts and skipped/failed entries using actual outcomes. Add a
whole-number percentage to confirmed x/y panel progress, floored from confirmed
items (0% for a zero total). Remove legacy crafted-queue HUD percentage milestones
and normal-group success announcements; retain failure warnings. During group
and crafted bulk runs, suppress routine item/group gain and bag/bank-capacity
notifications while preserving tracker updates, count caches and capacity
baselines. Cancel pending coalesced capacity notices before movement so they
cannot appear after completion. Normal/manual notifications resume after the
run; currency-amount notifications and unrelated chest merging remain unchanged.
For normal-group
transfers, give one concise warning summarizing items that did not move; do not
silently give up, emit repeated per-item alerts, or raise a Lua error for a rejected
ZOS transfer. Internal defects must still fail fast. During a run,
block conflicting duplicate starts and make cancellation stop pending work;
completed moves remain completed.
Clicking a Deposit or Withdraw button starts that group's transfer immediately,
after execution-time eligibility validation. Do not add a confirmation dialog
or a separate preview step. The button's direction/count and group name provide
the information needed to choose the action.

The selected supported storage must remain accessible for each step. Closing it or changing its context
stops pending actions; profile/group edits must not retarget a queued action.
Recheck each source item immediately before moving it. A changed slot must not
move a different item because it occupies an old candidate's position.

No automatic transfer from opening the panel, changing a checkbox, editing a
group, logging in or loading a profile.
Guild banks are excluded: do not show the bank-side transfer button or panel
there, and do not add guild-bank group execution behind a warning. Their shared
inventory, permissions and transfer restrictions require a separate safety design.

### Transfer amounts, eligibility and protection

Each action transfers all eligible whole stacks for one selected group. Do not
add quantity entry, individual-member selection or batch actions for this version.
Move each source slot at most once per operation, even if explicit membership
and multiple matching criteria all admit it. The earlier numbered-group hotkey
idea is deferred.

For normal groups, apply the group's existing matching, supported bag/destination
rules and space checks. Use supported ZOS transfer APIs and respect their
restrictions; add no separate locked/protected-item filter or optional-addon
protection integration. Report known ineligibility reasons and summarize rejected
or unconfirmed moves in one concise warning, counting only confirmed moves as
completed. Empty/full bags and rejected ZOS operations are normal external boundary
failures, not permission to bypass restrictions.
Do not add creator-policy controls to normal transfer groups. The compatibility
row alone retains the existing crafted implementation's creator rules.

Do not assume matched gear is safe to deposit just because it is on the tracker.
Missing/unready external marker data must not broaden a match to all items.

### Existing hotkeys and upgrade

In normal/subscriber bank, include **My Crafted Writ Items** as a fixed virtual
row with the same icon/count-bearing Deposit and Withdraw buttons as normal groups.
It is a UI wrapper for the existing crafted transfer endpoints, not a newly saved normal group
or editable membership definition. Normal-group enable/disable choices do not
remove this row. Zero-count directions follow the same omitted-button rule.

Its Deposit invokes the existing `Deposit` transfer endpoint; Withdraw invokes
the existing `Withdraw` transfer endpoint. These functions still move crafted
items; redirect only the binding callbacks to panel opening, so clicking the
crafted action tiles cannot recursively reopen the panel. Counts must reflect
their existing eligibility: enabled list
entries crafted by the current character, disabled Superb glyph entries excluded,
and the explicit Helm of the Veiled Heritance creator-independent exception.
The row label does not change that existing exception.
Show the fixed row only where the legacy endpoints operate on the currently open
storage. Source investigation confirms that the unchanged withdrawal endpoint
reads only normal/subscriber bank. Show this row only there; omit it in all
house-chest and Furniture Vault panels. Do not add a warning-and-redirect action
or change the legacy path.
Normal user-group transfers still support all agreed storage contexts.
Retain the helm exception until the new normal-group transfers provide a working,
tested replacement for it. Once the author can configure a normal group matching
the helm and deposit/withdraw it successfully, remove the exception from the
hardcoded list. Do not remove it merely because the panel exists; keep the crafted
hotkey path and My Crafted Writ Items row for their remaining supported items.

Do not automatically add the helm to other transfer groups or convert every
existing normal group into an enabled transfer group.
Keep existing crafted eligibility and movement behavior unchanged;
the technical plan's internal `ProcessBags` naming refactor does not change these
transfer endpoints. Retain both binding identities and assigned keys, but change
both callbacks to open/raise the panel in supported storage without transferring
or closing it. Unsupported storage must not open this feature panel or trigger a
crafted transfer. Update Controls descriptions to explain the new panel-opening
behavior. No crafted-list migration or replacement is included.
A future D9 crafted-by-me filter can be consumed by
normal groups without changing the new group-transfer matching interface. Removing
this compatibility path later requires a separate decision.

## Preservation and compatibility

Preserve normal groups' names, Include/Exclude rules, markers, display/notification
flags, expansions, AutoCategory assignments and existing profile arrangements.
Participation stays on its saved group definition. Queued actions must retain
stable group/profile identities, not editable display names or row indices.
Deleting a group must invalidate its pending actions without selecting another
group in its place.

All new saved fields require schema/downgrade assessment before in-game use.
A bump is required if older supported builds cannot safely read or preserve the
data; otherwise prove compatibility without a bump. Validate all profiles and stage any migration before ZOS
constructors. Malformed user-edited data must be reported, not silently replaced
with an unrestricted group. DEV/release data isolation remains unchanged.

No new mandatory dependency is proposed. Reuse optional integrations at their
validated boundaries and existing Lua 5.1/load-order conventions.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | Users edit existing normal groups through Manage Groups and toggle transfer participation directly in its left list, without a duplicate inspector checkbox. Transfer enabled/disabled filters start checked and work with search independently of Show/Notify. A participation change immediately removes a row that no longer matches; if selected, clear its selection and right-hand details without selecting another group or closing Manage Groups. No separate configuration tab or individual-item transfer setting is added. Transfer candidates use the existing matcher without new membership semantics. | Offline shared-matcher and editor toggle/filter tests, including selected-row removal; in-game group editing/transfer workflow and readable list controls. |
| AC2 | One profile-owned toggle enables a group's participation in both Deposit and Withdraw, with no direction-specific toggles. Missing transferEnabled means OFF. Transfer participation is independent of Show/Notify/AutoCategory choices; arbitrary existing groups are not enabled on upgrade. | Offline participation/migration/profile tests and in-game toggle/visibility/notification check. |
| AC3 | The bank-side button opens the panel without a hotkey and remembers it as open. Bank close hides it without clearing that state; the next visit restores it. [X] remembers it as closed until manually reopened. New settings default closed, with no auto-open checkbox or footer; Manage Groups is beside the title. Action buttons include direction-correct eligible counts; zero-count directions are omitted and remaining buttons keep their alignment. Both-zero cards remain below actionable groups with dimmed text and No items to transfer. Only an explicitly chosen transfer moves items. | Stubbed lifecycle/persistence/action tests and approved in-game bank workflow, including reload, long labels, omitted directions and transitions between actionable and both-zero cards. |
| AC4 | Both existing crafted binding identities/assigned keys open or raise the panel in supported storage, never transfer directly or close it. My Crafted Writ Items is bank-only; its tiles call existing Deposit/Withdraw transfer endpoints, not the panel-opening binding callbacks. Preserve crafted eligibility and the helm exception until its normal-group replacement is verified, then remove only that exception. Controls descriptions explain the changed key behavior. | Offline binding/panel/transfer callback separation and eligibility/count tests; in-game both-key and crafted-tile checks; author-confirmed helm-group deposit/withdraw before exception removal. |
| AC5 | Each source slot moves at most once per operation; slot replacement, closed/changed bank, cancellation, full destination and ZOS rejection cannot silently move a wrong item or report success. | Synthetic queue/failure tests; safe in-game cancellation/space checks. |
| AC6 | Normal-group transfers use supported ZOS APIs without bypassing restrictions or adding protection integrations/creator policies. Rejected or unconfirmed moves produce one concise summary warning, not silent failure, repeated per-item alerts or Lua errors; completed counts include only confirmed moves. Unavailable marker data cannot broaden matches. The compatibility row retains its existing implementation and creator restrictions. | Synthetic rejected/no-movement/partial-completion tests verifying warning count and confirmed totals; approved integration UAT, with a known non-bankable item if available. |
| AC7 | Transfer participation follows group profile ownership: shared for account-wide groups, character-specific for character-profile groups. Normal-profile copy carries the flag with the group definition; no character override layer is introduced. Remembered panel state remains per character/storage type, with one normal/subscriber-bank context and no guild-bank panel. Group rename/deletion and reload retain valid settings without retargeting actions or changing unrelated normal-group behavior. | Offline profile copy/switch/group lifecycle and context tests; in-game shared-account versus character-profile and reload checks. |
| AC8 | All profiles validate non-destructively. Without a schema bump, older supported builds safely read and preserve new data through normalization/copy/cleanup; otherwise bump the schema, migrate non-destructively and ensure older supported builds reject it without mutation. | Offline older-reader compatibility or downgrade/migration tests as applicable; actual older-schema backup UAT if the schema changes. |
| AC9 | Each normal-group action targets one group and whole eligible stacks in the currently open normal/subscriber bank or house chest. Each supported storage type has independent character-specific autoshow state. Guild banks and Furniture Vault expose no feature panel/action. No new group hotkeys, quantity controls or cross-group batches are introduced; compatibility routing must not select the wrong storage. | Offline storage identity/context/amount and excluded-scene tests; approved UAT in each supported storage type. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Normal groups with transfer configuration versus a separate group type. | Reuse normal groups with independent transfer settings. | Agreed for first version, 2026-11-28. |
| D2 | Explicit auto-open setting versus remembering whether the panel was left open. | Bottom-strip action or either repurposed crafted hotkey opens/raises the panel; remembered open/closed state, no checkbox. Manage Groups beside title, [X] at right. | Agreed revised UX, 2026-11-28; both existing keys now open the panel without moving items. |
| D3 | Convert the crafted list into editable groups versus keep the existing implementation. | Fixed My Crafted Writ Items virtual row calls existing crafted transfer endpoints unchanged; existing binding callbacks instead open the panel. No new creator policies. | Agreed by author, 2026-11-28; key callbacks subsequently repurposed without changing tile transfer behavior. |
| D4 | Single enabled state versus separate deposit/withdraw states. | One profile-owned participation toggle enables both directions; no deposit-only or withdraw-only toggles. | Agreed by author, 2026-11-28. |
| D5 | Immediate explicit action versus preview/confirmation. | Start immediately on Deposit/Withdraw; keep eligible counts on buttons and validate at execution time. No extra dialog or preview step. | Agreed by author, 2026-11-28. |
| D6 | Whole stacks for one group versus custom quantities/batch actions. | Whole eligible stacks, one group per action. | Agreed for first version, 2026-11-28. |
| D7 | Storage coverage and independent autoshow state. | Include normal/subscriber bank and one shared context for all house banks/chests, with independent character-specific remembered visibility. Defer Furniture Vault; exclude guild bank. | Revised by author, 2026-11-28: Furniture Vault removed from current scope; shared house-bank autoshow retained. |
| D8 | Shared profile participation versus character-specific transfer choices. | Participation follows group profile ownership: transferEnabled on the saved group, nil means OFF; no character overrides. Remembered panel state remains per character/storage type. Guild-bank support is excluded rather than enabled behind a warning. | Revised by author, 2026-11-28; supersedes independent per-character participation. |
| D9 | Card layout and both-zero presentation. | Two-line cards; both-zero cards remain below actionable groups with dimmed text and No items to transfer. | Agreed by author, 2026-11-28; Q10 resolved, with refinement possible after trying the layout. |

## Feasibility notes

- CraftedItems.lua (removed in IC commit b82871ca; see IC git history) is currently a static
  name-to-policy table; the helm uses an `anyCreator` exception.
- [BankTransfers.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>) `ProcessBags` scans
  sources and queues listed creator-eligible slots. Reuse its existing movement
  mechanics; the new feature adds group selection, current-storage routing and
  lifecycle/result bookkeeping, not a replacement transfer engine. Existing
  queued milestones do not confirm movement, so normal-group reporting needs
  actual-outcome observation.
- Furniture Vault has an existing storage-specific withdrawal path in that
  module, but integration with this feature is deferred and requires no changes now.
- [ItemDatabase.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) already resolves
  compiled normal groups and matches item links with bag/slot-aware marker
  conditions. Reuse that path rather than introducing a second pattern engine.
- [EditPanelGroupsTab.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelGroupsTab.lua>) and its
  XML own familiar group editing. Membership remains their responsibility;
  add only the agreed left-list transfer toggle and filters. Clear selection
  and right-hand details when the selected group becomes filtered out, rather
  than letting the existing first-group auto-selection choose another group.
- [Events.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>) currently gates bank-open handling on
  chest auto-merge; transfer-panel lifecycle must be independent of that option.
- The locally installed Unboxer provides bottom-strip registration/lifecycle
  prior art, recorded in the technical plan. It uses a declared keybinding,
  and the agreed design now reuses an existing repurposed crafted-item binding.
  Binding-free activation is no longer required; storage-specific wiring still
  needs verification.
- Preliminary isolated compatibility checks passed against the released 1.9.0
  and current DEV readers (30 assertions). The group flag and character panel
  state do not presently appear to require a schema bump; final compatibility
  regression/acceptance remains pending in the technical plan.

## Independent spec review

Reviewer: independent rubber-duck agent `3c6f1780-8fb0-42b2-a225-46e327c919a6`.
Reviewed revision: baseline `db956d8e` with the 2026-11-28 concrete technical
contracts and subsequent focused corrections. Final re-review found no coding
blockers or unresolved product decisions. No in-game tests were performed.

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| Queue ownership, cursor recovery, context source and inactive feedback needed concrete contracts | Existing banking queue and revised technical-plan review | Preserve original scope; correct verified technical gaps under author authorization | Contracts completed and independently re-reviewed: no remaining blocker. |

## Approvals and acceptance

- Product discussion agreement: normal groups, storage-side panel, one group/action,
  whole eligible stacks; normal/subscriber bank and house chests included,
  Furniture Vault deferred and guild bank excluded, as revised by author 2026-11-28.
  Initial two-line layout and repurposed panel-opening keys agreed during the
  original discussion. The author approved the compact icon/quantity refinement
  on 2026-11-29; its implementation and reviews are recorded in the
  [post-implementation record](<003 ItemTransferList - Post Implementation.md>).
- Delivery target: next release alongside the minor-fixes feature, author intent
  recorded 2026-11-28; implementation and release approvals remain separate.
- Q9 resolved 2026-11-28: rely on supported ZOS transfer APIs, with no additional
  protection integration. Normal-group transfer failures receive one concise
  warning summarizing items that did not move; preserve crafted transfer behavior
  behind the compatibility tiles. The later key decision changes only binding
  callbacks to panel opening.
- Explicit spec approval: author's 2026-11-28 instruction to proceed once reviews
  complete; independent spec/plan review completed with no unresolved decisions.
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding.
