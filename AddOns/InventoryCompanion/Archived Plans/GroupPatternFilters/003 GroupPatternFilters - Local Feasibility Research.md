# Additional Group Filters: local feasibility research

Status: RESEARCH - not a product decision, approval or live-game test
Date: 2026-11-29
Spec: [001 GroupPatternFilters - Specification.md](<001 GroupPatternFilters - Specification.md>)
Plan: [002 GroupPatternFilters - Implementation Plan.md](<002 GroupPatternFilters - Implementation Plan.md>)

## Scope and evidence

Read-only inspection of current InventoryCompanion source, locally installed
AutoCategory, FCOItemSaver, PersonalAssistant, Dolgubon's Lazy Writ Creator,
WritWorthy, Master Writ Inventory Marker and LibLazyCrafting,
plus this checkout's generated ESO LuaLS globals. No addon code or game state was
changed. No live API calls, item transfers, saved-variable reads or in-game
experiments were performed. Local addon source shows actual API usage, not proof
that every API works in every bag, on every client or after every state change.
The generated globals identify names but declare these APIs as `unknown`, not
authoritative signatures or return contracts.

**API evidenced** below means a relevant check is used in installed source;
it does not mean end-to-end feature acceptance or all-context validation.

## Findings by filter

Tim chose independent, reciprocal writ-requirement matching rather than relying
on other addons' completion markers or crafting listeners. Those sources are
prior art only; their coverage and behavior are not evidence that IC's own
matching works.

| Filter | Result | Evidence and remaining work |
|---|---|---|
| Items: Marked as junk | **API evidenced** | `IsItemJunk(bagId, slotIndex)` is used by [FCOItemSaver](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/FCOItemSaver/FCOIS_API.lua>) and [PersonalAssistant](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/PersonalAssistant/PersonalAssistantJunk/PAJunk/PAJunkCustom.lua>). Verify eligible bags, missing slot handling and refresh on mark/unmark. |
| Items: Stolen | **API evidenced** | `IsItemStolen(bagId, slotIndex)` is used by [AutoCategory](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/AutoCategory/AutoCategory_RuleFunc.lua>) (`IsStolen`, around 693) and [IC transfers](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>) (around 866). IC intentionally prevents depositing stolen items; a matching group must not change that safeguard. Verify laundering and refresh behavior. |
| Crafting: Created by me | **Existing implementation** | [IC crafted collection](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>) compares `GetItemCreatorName(bagId, slotIndex)` with `GetUnitName("player")`, around 1127-1148. [Lazy Writ Creator](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/DolgubonsLazyWritCreator/CraftMultiplier.lua>) does likewise, around 247-256. Creator visibility/format in each consumer still needs validation. |
| Crafting: Created by selected character | **Plausible; identity unresolved** | `GetCharacterInfo(i)` provides a name and character ID in [FCOItemSaver](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/FCOItemSaver/src/FCOIS_Functions.lua>), around 3849-3870. A stable ID can identify the selection, while `GetItemCreatorName` supplies a name for comparison. That does not prove a stable creator ID is present on the item, nor how old items behave after rename/deletion or name reuse. Verify roster availability, formatting and live examples before claiming identity equivalence. |
| Crafting: Created by my account | **Plausible; ownership unresolved** | The same FCO roster gives current account character names and IDs; creator metadata shown above gives a name. Comparing to the roster is a candidate approach, not proven ownership: account/server scope, deleted or renamed characters, name collisions/reuse and item metadata behavior need investigation and an agreed meaning for unknowns. Do not silently include unprovable matches. |
| Crafting: Daily Writ Items | **Partial catalog; full coverage unverified** | Tim chose the regular three-day cycle, all crafting levels and creator independence. [Lazy Writ Creator's smart-multiplier table](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/DolgubonsLazyWritCreator/CraftMultiplier.lua>) identifies equipment and glyphs by item ID; its level tables and crafting loop use those IDs across levels. The table contains 29 entries across blacksmithing, clothing, woodworking, jewelry and enchanting, but none for alchemy or provisioning; those crafts need separate investigation. Its backpack-counting and crafting code additionally filters creator, quality and level for its own purpose; those restrictions are not automatically requirements for IC's check. Verify exact catalog and integration. |
| Crafting: Master writ items | **Promising; implementation verification open** | Tim defined these as outputs matching available sealed writs, not sealed writs or accepted quests. WritWorthy parses requirements for [smithing](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Smithing.lua>), [enchanting](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Enchanting.lua>), [provisioning](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Provisioning.lua>) and [alchemy](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Alchemy.lua>); comparing outputs could also cover manual crafts but identifies suitability, not original intent. [LibLazyCrafting](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/LibLazyCrafting/LibLazyCrafting.lua>) exposes craft-event listeners and some results include output bag/slot plus writ reference; this only observes future library crafts, and result shapes require validation. [Lazy Writ Creator](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/DolgubonsLazyWritCreator/BankWithdraw.lua>) also checks items against active quest conditions, which do not meet the agreed sealed-item scope. Verify craft coverage and storage contexts. |
| Crafting: Master writs ready to turn in | **Partial; implementation verification open** | The sealed writ's unique ID is used by [WritWorthy](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Window.lua>) and [Lazy Writ Creator](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/DolgubonsLazyWritCreator/MasterWrits.lua>) to record or display completion; WritWorthy's state is per character, and a past completion record does not prove the output is still available. Lazy Writ Creator records a reference before checking for success. For some holiday writs, [WritWorthy](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Holiday.lua>) allocates shared stock across writs; Tim instead chose independent checks using quantities combined across the current inventory and currently accessible bank or storage. Validate manual crafting, available storage, refresh and all supported writ types. |
| Items: Bind on equip | **API evidenced** | [AutoCategory](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/AutoCategory/AutoCategory_RuleFunc.lua>) maps `BIND_TYPE_ON_EQUIP` around 330 and uses `GetItemLinkBindType` in `BoundType` around 799. Binding type is not the same as whether an individual item is currently bound. |
| Tradeable: Bind on equip (tradeable) | **Binding checks evidenced; other restrictions open** | [AutoCategory's default BoE rule](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/AutoCategory/AutoCategory_Defaults.lua>) combines `boundtype("on_equip")` with `not isbound()` and separately excludes researchable items. Its [rule functions](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/AutoCategory/AutoCategory_RuleFunc.lua>) use `GetItemLinkBindType` and `IsItemLinkBound` for the first two checks. Do not assume the research exclusion for IC; validate other trade restrictions and refresh. `IsItemBoPAndTradeable` specifically concerns BoP, not a general BoE tradeability test. |
| PVP (My Alliance) | **Agreed ID catalogue; live verification pending** | Tim approved a hard-coded list of alliance-specific IDs, recorded below. `GetUnitAlliance("player")` supplies the current alliance in [PersonalAssistant](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/PersonalAssistant/Utilities/EventManager.lua>), around 376. Verify the IDs, current alliance and contexts with live examples; no general item-alliance restriction API was found in the searched source or generated globals. |
| PVP (Not My Alliance) | **Agreed ID catalogue; live verification pending** | Compare only listed IDs to the current alliance. Shared and unlisted items match neither filter; an unlisted ID is not evidence that an item belongs to another alliance. |
| Items: Treasures | **API evidenced; exact classification needs game check** | [PersonalAssistant](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/PersonalAssistant/PersonalAssistantJunk/PAJunk/PAJunk.lua>) checks both `ITEMTYPE_TREASURE` and `SPECIALIZED_ITEMTYPE_TREASURE` around 650, including for its stolen-treasure behavior around 586. [AutoCategory](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/AutoCategory/AutoCategory_RuleFunc.lua>) `IsTreasure` around 1217 also checks type/specialized type and has a tag/description fallback. These are strong prior art for Tim's in-game “Treasure” classification; validate the exact type criteria and treasure-map exclusion with real items. Do not adopt English-text matching as a localization-safe shortcut. |

## Alliance-specific item IDs

Tim approved maintaining this ID list in a Lua table on 2026-11-29. The IDs and
English item descriptions below are recorded from [PersonalAssistant's siege
data](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/PersonalAssistant/vars/Globals.lua>), not live-tested here.
Its list has 14 types with distinct IDs for each alliance; completeness beyond
these entries is unverified. Only listed IDs match the PVP filters, so newly added
items require list maintenance. No runtime dependency on PersonalAssistant is needed.

| Item type | Dominion | Pact | Covenant |
|---|---:|---:|---:|
| Ballista | 36567 | 36568 | 36569 |
| Fire Ballista | 27970 | 27971 | 27972 |
| Lightning Ballista | 27973 | 27974 | 27975 |
| Cold Fire Ballista | 64515 | 64516 | 64517 |
| Meatbag Catapult | 27964 | 27965 | 27966 |
| Oil Catapult | 27967 | 27968 | 27969 |
| Scattershot Catapult | 44770 | 44777 | 44773 |
| Firepot Trebuchet | 27105 | 27114 | 27115 |
| Iceball Trebuchet | 44768 | 44775 | 44771 |
| Stone Trebuchet | 44769 | 44776 | 44772 |
| Cold Fire Trebuchet | 64512 | 64513 | 64514 |
| Cold Stone Trebuchet | 64520 | 64519 | 64518 |
| Battering Ram | 27136 | 27850 | 27835 |
| Forward Camp | 29533 | 29534 | 29535 |

Flaming Oil (30359) is excluded: PersonalAssistant uses the same ID in all
three lists and labels it "same for all alliances". This source is not an
independent live test of the item's restrictions. Other shared or unlisted
items are excluded too. A failed quickslot-validity check is not an alliance
indicator; it may have unrelated causes.

## Integration and refresh consequences

- Scanning.ReadSlot (removed in IC commit d18c7faa; see IC git history) returns a link, bag, slot,
  item ID and counts. Junk, stolen and creator examples above use a bag/slot;
  treasure and binding type can be checked from links in installed prior art.
  Craft Bag, bank, house-chest and AutoCategory's supplied context must be checked
  individually rather than assuming equal API support.
- [IC's shared matcher](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) receives bag and
  slot, and AutoCategory's `MatchesRule` forwards its checking context in
  [AutoCategoryIntegration.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/AutoCategoryIntegration.lua>)
  around 1107-1120. `GetActiveTrackedRules` and `BuildMasterItemList` both
  explicitly project rule fields (around 1849-1875 and 2669-2681 respectively):
  conditions omitted from either projection will disappear for that consumer.
- `BuildMasterItemList` groups master records by item ID, while group membership
  is evaluated per slot. Check same-ID items with different creators, binding,
  junk or stolen states throughout incremental caches and rendered counts; do not
  assume an item ID alone determines filter facts.
- [Core/Events.lua](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>) handles single-slot inventory
  updates and forwards `stackCountChange`, around 89-103. The source does not
  establish that every junk mark, laundering or binding change emits a sufficient
  event or that every downstream cache updates correctly at unchanged quantity.
  Investigate and test these cases without assuming event delivery.
- [TransferRuleMembership](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>) snapshots
  rule conditions and compares them during a queue. New filter configuration and
  mutable per-item eligibility must be handled without relaxing the existing
  source/context and stolen-item checks.

## Next verification

1. Validate the agreed writ and Tradeable: Bind on equip (tradeable) behavior
   against available APIs and actual item restrictions.
2. Read-only in-game checks with real junk/stolen/treasure/BoE items and crafted
   items from current character and alts; inspect account roster and rename/delete
   limitations without changing characters or live inventory for synthetic tests.
3. Validate the alliance ID catalogue and current-alliance behavior, and
   investigate same-count update delivery. If a selected check cannot be
   supported, report it and seek a decision.
4. Record exact API signatures and tested storage contexts, then revise the plan,
   request independent spec/plan reviews, and obtain their separate approvals.
