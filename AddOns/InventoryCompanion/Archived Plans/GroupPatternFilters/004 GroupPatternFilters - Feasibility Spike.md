# Additional Group Filters: feasibility spike and test plan

Status: READY FOR PLAN - spike research complete; implementation not tested
Date: 2026-11-29
TODO item: [D9](../../../../Tasks/TODO.md)
Spec: [001 GroupPatternFilters - Specification.md](<001 GroupPatternFilters - Specification.md>)
Provisional plan: [002 GroupPatternFilters - Implementation Plan.md](<002 GroupPatternFilters - Implementation Plan.md>)
Prior evidence and alliance IDs: [003 GroupPatternFilters - Local Feasibility Research.md](<003 GroupPatternFilters - Local Feasibility Research.md>)

**Later decision, 2026-11-30:** Tim deferred master-writ filters, including the
optional WritWorthy integration discussed after this spike, to
[TODO F19](../../../../Tasks/TODO.md). The historical evidence remains useful,
but master-writ work is no longer part of D9.

## Test progress

**READY FOR PLAN** means the feasibility evidence is sufficient to plan that
area, not that the feature has been implemented or tested end to end. Use
existing evidence first; do not run in-game tests to reconfirm known facts.

| Area | Spike status | Established | Remaining spike work |
|---|---|---|---|
| S1 - Creator and character identity | READY FOR PLAN | Creator information, existing comparison and roster APIs are available; Tim accepted roster-name limitations. | None. |
| S2 - Daily writ catalog | READY FOR PLAN | Lazy Writ Crafter's smart multiplier identifies the equipment/glyph cycle; provisioning and alchemy sources identified. | None. Design seven craft-specific filters and coverage for all levels, then test IC's filters during implementation. |
| S3 - Master writ matching | READY FOR PLAN | WritWorthy demonstrates requirement decoding; finished-item properties and quantity approaches are available. Two observed provisioning writs have the requested food in bank stock. | None. Design and test IC's independent matching during implementation. |
| S4 - Storage and refresh | READY FOR PLAN | Backpack, closed bank and open chest contents were observed together; existing update paths identified. | None. Design refresh and verify it during implementation. |
| S5 - Consumer consistency and cost | READY FOR PLAN | Shared matcher paths and incremental tracking identified. | None. Design integration and verify correctness and performance during implementation. |
| S6 - Binding, tradeability and item properties | READY FOR PLAN | AutoCategory already identifies temporary BoP tradeability; the game's trade manager checks bound, stolen, locked and recipient eligibility. The item-level checks are available without an active trade. | None. Design the filters using those facts; actual recipient eligibility remains specific to a trade partner. |
| S7 - Alliance catalog | READY FOR PLAN | All 42 IDs checked against the source; current-alliance API identified. | None. Verify comparisons during implementation. |

## Purpose and outcome

Resolve only unknowns that could prevent planning the selected filters. Existing
addon behavior, established prior art and already collected observations count as
evidence. Integration, regression and performance tests belong to implementation,
not a preliminary in-game test of a fact already known.

Spike diagnostics are temporary investigation code, not the D9 implementation.
A test plan or a favorable result does not approve the spec or authorize
production feature code. Return to Tim if a requested behavior cannot be
supported instead of silently changing scope.

## Filter inventory and current evidence

**Existing logic** means IC already performs the basic comparison in another
feature, not that the new filter is implemented. **API evidenced** means source
shows a relevant API or data, but its complete behavior and contexts are untested.
**Investigate** means the required matching or data is not yet demonstrated.
No D9 filter has passed end-to-end testing.

| Filter | Current evidence | Spike tests |
|---|---|---|
| Crafting: Created by me | Existing creator/current-character comparison; filter integration untested. | S1, S5 |
| Crafting: Created by my account | API evidenced: item creator and roster names; scope/format unverified. | S1, S5 |
| Crafting: Created by selected character | API evidenced: creator names and roster IDs; identity/availability unverified. | S1, S5 |
| Crafting: Daily Writ Items (seven crafts) | Candidate cycle data by craft; consumable output catalog and IC matching remain implementation work. | S2, S5 |
| Crafting: Master writ items | Investigate independent sealed-writ requirement matching for all craft types. | S3, S4, S5 |
| Crafting: Master writs ready to turn in | Investigate requirement matching, quantities and available-storage lifecycle. | S3, S4, S5 |
| Items: Bind on equip | API evidenced: item-link binding type. | S6, S5 |
| Items: Marked as junk | API evidenced: slot junk status. | S6, S5 |
| Items: Stolen | API evidenced: slot stolen status. | S6, S5 |
| Items: Treasures | API evidenced: item/specialized types; exact game classification unverified. | S6, S5 |
| PVP (My Alliance) | Agreed 42-ID catalog and current-alliance API; live values unverified. | S7, S5 |
| PVP (Not My Alliance) | Same catalog and API; unlisted/shared IDs must match neither filter. | S7, S5 |
| Tradeable: Bind on equip (tradeable) | API evidenced for binding, but actual trade restrictions remain unverified. | S6, S5 |
| Tradeable: Tradeable bind on pickup | API evidenced: temporary BoP tradeability check; contexts unverified. | S6, S5 |

## Safety and evidence rules

- Inspect source and API documentation read-only first. Offline probes use Lua
  5.1 and isolated synthetic fixtures; they never read or write live
  SavedVariables or mutate live inventory.
- Tim clarified that read-only scan tests do not require separate approval.
  Identify any manual action that changes an item or inventory and obtain
  separate approval before it. No automated inventory transfers, crafting,
  purchases, laundering, character changes or normal-profile mutations.
- If an in-game investigation needs buttons, Tim requested they go under a
  **Temporary Investigations** expander inside the existing **Debugging**
  section. Do not add a control before its diagnostic and safety scope are
  defined; remove temporary investigation code and controls at spike closeout.
- Follow the shared [in-game test setup reference](../../DevDocs/InGameTests.md)
  for temporary investigation controls and safety.
- An investigation button arms its diagnostic for the next Debug Key press and
  can show instructions, such as opening the bank first. That press runs the
  armed diagnostic, then subsequent presses revert to normal Debug Key behavior.
  Keep the armed state temporary, clear it before running the diagnostic so a
  failure cannot leave the key armed, and explicitly report an incorrect context
  or diagnostic failure. Do not save this state in SavedVariables.
- Record client/API version, storage context, relevant input item properties,
  API inputs/outputs and expected versus actual results. An unavailable sample
  is **PENDING**, not a pass. Retain sanitized evidence without character names
  or other identifying information unless required and explicitly approved.
- Tests establish feasibility, not feature acceptance. Where APIs return missing,
  ambiguous or unsupported data, record that explicitly; do not treat it as a
  negative result that broadens an exclusion.

## Remaining spike work

### S1: Creator and character identity

Creator names and roster APIs are already established. Plan the agreed
name-based comparison and unavailable-character behavior; test the implemented
filter rather than repeating an in-game creator-information scan. Roster-name
matching is not independent proof of account ownership.

### S2: Daily writ catalog

**Question:** Does a maintainable item-ID catalog cover the regular three-day
cycle for all crafting levels without a creator restriction?

Lazy Writ Crafter's smart multiplier identifies the full equipment and glyph
cycle. Use that prior art and the identified provisioning and alchemy sources
to design coverage across crafts and levels. Do not treat recipe IDs as
crafted-output IDs. Test IC's positive and negative cases during implementation;
no separate in-game spike test is needed.

### S3: Master-writ requirement matching

WritWorthy demonstrates requirement decoding; existing item-link APIs and
effect data provide a basis for comparing finished items. This is sufficient
to plan the filter, not evidence that IC's implementation has been tested.
Design IC's own comparisons and quantity handling without copying third-party
implementations or introducing an addon dependency.

Test IC's matching, incorrect properties, insufficient quantities and
independent duplicate/overlapping writs during implementation. Report any
genuinely unavailable field or unsupported writ type rather than guessing.

### S4: Available storage and cross-item refresh

Scanning the backpack, closed bank and open chest is established. Use existing
events and consumer lifecycles in the implementation design; no separate
always-running readiness process or repeat storage scan is required. Verify
combined quantities, availability and dependent-writ refresh when the feature
exists. Report 7 remains evidence, not proof of readiness.

### S5: Shared consumers, context and cost

The existing matcher and its consumer paths have been traced. Specify fact
sharing and cache invalidation in the plan; test consumer consistency,
transfer revalidation and safe synthetic burst performance after implementation,
not as prerequisite spike tests.

### S6: Binding, tradeability, junk, stolen and treasure

The game's trade manager checks bound, stolen and player-locked state and, for
temporarily tradeable BoP items, whether the actual trade partner is eligible.
AutoCategory already uses the item-level temporary-BoP API without an active
trade. These facts are sufficient for planning: use the appropriate item-level
checks and do not claim a particular recipient is eligible without that
recipient's identity. Test the implemented filters and their updates during
implementation; do not scan items merely to reconfirm known APIs.

### S7: Alliance catalog

The 42 IDs and current-alliance API are established. Plan the comparison using
the [recorded catalog](<003 GroupPatternFilters - Local Feasibility Research.md#alliance-specific-item-ids>);
test the implemented filters across alliances and shared/unlisted IDs rather
than performing a separate in-game API check.

## Evidence and findings (2026-11-29)

- **S1 - creator identity:** [IC's existing crafted
  transfers](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>) compare slot creator names
  with the current character name. [FCOItemSaver's roster
  helper](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/FCOItemSaver/src/FCOIS_Functions.lua>) obtains a name and
  character ID from `GetCharacterInfo`, and formats the name with `SI_UNIT_NAME`.
  This supports the proposed ingredients, but creator/roster formatting and
  actual bag availability have not been compared in game.
- **S2 - daily writ catalog, ready for plan:** a read-only count of Lazy Writ Creator's
  [smart-multiplier table](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/DolgubonsLazyWritCreator/CraftMultiplier.lua>)
  found 29 unique entries: blacksmithing 9, clothing 9, woodworking 6, jewelry
  2 and enchanting 3. That table contains no alchemy or provisioning entries;
  those crafts are handled elsewhere in the addon. It is therefore not a
  complete all-craft catalog. Assemble consumable coverage as part of the IC
  implementation. A [provisioning guide](https://benevolentbowd.ca/games/esotu/eso-provisioning-writs/)
  describes a three-day rotation across six recipe-improvement tiers, with
  faction-dependent recipes in the first three tiers. Its trade-search IDs
  refer to recipes, not necessarily the crafted outputs, and must not be used
  directly as the output catalog. Other public references describe alchemy
  potion/poison requirements by solvent rank
  ([UESP](https://en.uesp.net/wiki/Online:Alchemist_Writ),
  [ESO Hub](https://eso-hub.com/en/guides/alchemy-crafting/alchemy-crafting-writ-dailies)).
  They provide leads, not a verified current ID catalog or proof that every
  listed case belongs to the agreed regular three-day cycle. Resolve the
  consumable catalog in the implementation plan, not through an in-game spike
  test of the established smart multiplier.
- **S3 - master writs, ready for plan:** [WritWorthy's parser
  factory](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy.lua>) selects different parsers,
  and its [link-field reader](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Util.lua>)
  extracts numeric fields whose meaning depends on craft. Its
  [smithing](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Smithing.lua>),
  [alchemy](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Alchemy.lua>),
  [enchanting](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Enchanting.lua>) and
  [provisioning](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Provisioning.lua>) parsers
  interpret different requirements. Tim confirms WritWorthy is established and
  working in practice, so its successful requirement parsing is meaningful
  feasibility evidence and does not need to be rediscovered by in-game tests.
  It does not by itself establish IC's independent finished-item comparison.
  Those source
  files contain licensing notices; do not copy their implementation. Quest
  condition APIs in generated globals are not evidence of sealed-writ support.
  The inspected parsers treat the numeric link fields differently: smithing
  uses item, material, quality, set, trait and style; enchanting uses glyph,
  level and quality; alchemy uses a solvent and effects; provisioning uses a
  result item. A [holiday-writ parser](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Holiday.lua>)
  also uses festival-specific quantity rules and states that the sealed-writ
  API text does not expose the requested count. [UESP's provisioning master
  writ guide](https://en.uesp.net/wiki/Online:A_Masterful_Feast) describes the
  ordinary requirement as usually eight, not invariably eight. Neither source
  proves the quantity for every sealed writ in the observed report. These
  observations identify matching inputs and a quantity-coverage risk, not an
  independently verified contract or permission to copy an implementation.
  For output gear, installed [LibLazyCrafting](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/LibLazyCrafting/Smithing.lua>)
  reads set ID, trait, style, quality and level from item links. These are
  candidate comparison facts; translating writ item/material fields to the
  finished item's facts still needs design. The installed
  [alchemy parser](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/WritWorthy/WritWorthy_Alchemy.lua>) uses a
  requirement of 16 outputs for current API versions. For crafted potions,
  [AutoCategory](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/AutoCategory/AutoCategory_RuleFunc.lua>) checks
  trait-on-use abilities, while an installed [tooltip consumer](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/CarosSkillPointSaver/csps_gear.lua>)
  reads their text. Separately, [UESP's item-link research](https://en.uesp.net/wiki/Online:Item_Link#Potion_Effects)
  documents numeric finished-potion effects in the link, and installed
  [LibAlchemy](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/LibAlchemy/LibAlchemy.lua>) decodes those effects.
  Its [effect data](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/LibAlchemy/LibAlchemy_Database.lua>) also
  maps some old and new IDs to equivalent effects, including Update 51 changes.
  This supports a locale-independent approach without depending on the library.
  Address ID equivalences, level and quantity in the plan and test IC's matching
  during implementation; do not copy the library's implementation.
- **S4 - storage:** [GetItemTransferContext](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Banking/BankTransfers.lua>)
  identifies an open personal/subscriber bank or the specific open house chest
  for transfers; it excludes guild banks. This transfer-specific scope does not
  prove the full set of available contexts for the new filters. The core
  [event registry](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>) filters slot updates to backpack,
  Craft Bag and personal/subscriber bank, and its bank-open listener is
  conditional on auto-merge. The transfer panel separately registers bank-close
  and unfiltered slot events. A readiness implementation must account for these
  differences; event delivery and exact availability remain unverified in game.
  [GetTrackerBagIdList](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) includes both bank
  bags even when the bank is closed. [QueueTrackerSlotUpdate](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemTrackerPanel.lua>)
  updates the changed slot in the tracker index; it does not by itself
  re-evaluate a different slot containing a dependent master writ. A readiness
  design needs explicit cross-item invalidation. The Item Transfers panel has
  separate unfiltered slot/full-update and bank-close listeners; observing their
  events does not prove that readiness dependencies refresh.
- **S5 - existing matcher:** [prepared scanning
  tests](../../Tests/PreparedScanningTests.lua) exercise agreement between
  existing prepared, incremental and direct marker matching, including its
  supported-bag behavior. They do not test D9 filters or cross-writ dependencies.
  The compiled matcher currently receives a normalized name and slot, not the
  item link; prepared scans, tracker slot evaluation, AutoCategory, notifications
  and transfer candidate/revalidation paths all need access to the same writ
  facts. Per-item full-inventory rescans would multiply work across those
  consumers. A shared, context-aware snapshot/index is a candidate; design its
  consistency and cross-slot invalidation in the plan and test the implementation.
- **S6 - tradeability, ready for plan:** generated globals list `CanTradeItem` as
  `unknown`, and the public ESO API documentation does not list a standalone
  function with that name. The public ESO UI's
  [trade manager](https://github.com/esoui/esoui/blob/f819c808d57e237707c76e7b52518e2589c9e191/esoui/ingame/tradewindow/tradewindow.lua)
  instead defines a method taking item data: it rejects bound, stolen and
  player-locked items and checks the trading partner for temporary BoP
  eligibility. The separate
  [inventory slot helper](https://github.com/esoui/esoui/blob/f819c808d57e237707c76e7b52518e2589c9e191/esoui/ingame/inventory/inventoryslot.lua)
  is local and requires an active trade. The manager's item-level checks can
  inform the filter without an active trade; its partner check is inherently
  recipient-specific. AutoCategory already uses `IsItemBoPAndTradeable` as
  an item-level rule. Do not equate an unbound BoE item with tradeability
  without also considering the manager's stolen and player-locked checks.
- **S7 - catalog:** the 42 IDs in the research table were compared
  against PersonalAssistant's source, with all entries matching. No live item
  observations or synthetic three-alliance filter tests have been performed.

Offline baseline command:

```powershell
python Project\Tests\Run-RuleTests.py --test-filter 'Group uses exact chest context|Group withdrawal includes both normal-bank bags|Prepared and single-slot scans share mixed positive and negative marker matching'
```

Result: **3/3 isolated existing tests passed**, and addon Lua syntax checked
under Lua 5.1. These verify existing simulated transfer/matching behavior only;
they do not prove D9 readiness or real ESO storage/event behavior.

After adding the temporary storage diagnostic, the following focused command
also checks the one-shot Debug Key, settings control and existing baseline:

```powershell
python Project\Tests\Run-RuleTests.py --test-filter 'Storage investigation uses the debug key once|Debug key runs tests without|Main addon settings expose AutoCategory|Group uses exact chest context|Group withdrawal includes both normal-bank bags|Prepared and single-slot scans share mixed positive and negative marker matching'
```

Result: **6/6 isolated tests passed** for the earlier storage diagnostic.
Independent reviews found no significant issues. The storage diagnostic has
since been replaced by the two-press writ diagnostic; the latter passed **3/3**
focused offline tests for its candidate output, dialog, error handling and
restoration of normal Debug Key behavior; the complete offline suite passed
**430/430**. Independent review found no significant issues.

**S4 in-game observation, 2026-11-29:** Diagnostic report 5 recorded an open
house chest (`houseBank`, bag 14), with 60 of 60 slots used. It also reported
backpack bag 1 as 164/215, bank bag 2 as 240/240 and subscriber bank bag 6 as
153/240. Follow-up report 6 (API 101051) scanned 240 bank slots, 153 subscriber
bank slots and 60 chest slots in that same house-chest context, agreeing with the
used-slot counts. This confirms those slots supplied item IDs, links and stack
counts to IC's scanner. Tim confirmed this also works with the bank closed;
reading bank contents is distinct from being able to transfer items through the
bank UI. The report does not establish freshness, writ matching or storage events.

**S3 in-game observation, 2026-11-29:** Diagnostic report 7 (API 101051)
recorded 171 sealed writs with house chest bag 11 open. Two provisioning writs
specified result item ID 68252; the scan found two regular-bank stacks with that
ID, containing 100 and 73 items. This supplies a real duplicate-writ and
same-ID stock example without allocating the stock between writs. The
[UESP item record](https://content3.m.uesp.net/esolog/itemLink.php?itemid=68208&summary)
independently identifies result ID 68252 as the food named by both writs. This
supports the provisioning item-identity comparison, but does not establish the
required quantity or verify readiness. The logged enchanting writs
had no same-ID output candidates; glyph level/quality matching remains pending.
Other writs were logged but not matched by this diagnostic.

## Handoff

Keep the progress grid current as the remaining unknowns are resolved. Carry
implementation checks into the plan, then follow independent plan review,
explicit plan approval and a separate GO before coding.
