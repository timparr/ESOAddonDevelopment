# TTC integration: feature spec

Status: APPROVED - implementation and acceptance pending
TODO item: [D2. Tamriel Trade Centre (TTC) Integration](../../../../Tasks/TODO.md)
Owner: Copilot, with Tim
Updated: 2026-12-11
Implementation plan: [TTC integration plan](<002 TTCIntegration - Implementation Plan.md>)
Wash-up: [TTC integration wash-up](<003 TTCIntegration - Post-Implementation Wash-Up.md>)

## Overview / proposed changelog text

Proposed wording; the feature is not yet implemented:

- **Tamriel Trade Centre integration.** Use TTC pricing data in Inventory
  Companion to help identify valuable items. Configure shared TTC price
  filters in settings, use them in groups, and toggle a temporary price view
  in AutoCategory.

## Feature list

- One global TTC price choice and centrally configured Trash maximum and
  Treasure minimum potential full-slot values.
- Reusable **Trash**, **Treasure**, and **Unknown TTC** group filters.
- Price-filtered groups can use group notifications, tracker and Summary
  Panel displays, Quick Transfers, and AutoCategory.
- A keybind on all keyboard inventory screens, including the craft bag, to toggle a
  temporary TTC AutoCategory view with Trash, Treasure, No Data, and middle
  price bands.

Implementation and acceptance remain pending.

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Dedicated valuable-item notifications or group gain notifications. | Use the group's HUD, Chat, Both, or None notification setting for matching gains. | AGREED 2026-12-08: Tim identified that a valuable-items group can use the existing HUD notification setting. Verify the new filter works with that path. |
| D2 | One value calculation instead of separate non-stackable item and stack calculations. | Compare potential full-slot value with the centrally configured thresholds. | REVISED 2026-12-11: Tim replaced the prior actual-stack calculation with the full-slot rule in D36. |
| D3 | Price-based group filters. | Groups can Include or Exclude Trash, Treasure, and Unknown TTC. | AGREED 2026-12-08: Tim requested price-based group filters; the three fixed choices replace arbitrary per-group bounds under D14. |
| D4 | AutoCategory price bands or a simpler switch. | Use a temporary TTC view with automatically calculated middle bands. | REVISED 2026-12-10: Tim initially preferred a simpler switch; middle bands were subsequently selected under D23. |
| D5 | Sorting individual inventory slots by TTC value, independently of banding them into categories. | Treat slot-price sorting as a possible stretch idea, not a feature requirement; feasibility needs investigation. | REVISED 2026-12-10: Tim moved the previously requested sorting to a possible stretch idea. |
| D6 | Show and use TTC prices in the Item Tracker, or focus on other workflows. | Do not add TTC price display, price sorting, or price-change alerts to the Item Tracker. | AGREED 2026-12-08: Tim preferred not to duplicate price information already available through other addons. |
| D7 | Handling items without a usable TTC price in group filters. | Provide an Include/Exclude Unknown TTC filter for items with neither a usable preferred Suggested price nor a usable Average fallback. TTC unavailability makes the integration inactive instead. | REVISED 2026-12-10: Tim agreed to this definition after choosing the Average fallback. |
| D8 | Threshold inclusivity. | Trash matches values at or below its maximum; Treasure matches values at or above its minimum. | AGREED 2026-12-10: Tim chose `<=` and `>=`, respectively. |
| D9 | Whether price-filtered groups should have special limitations. | Support group editing, tracking and Summary display, gain notifications, Quick Transfers, and AutoCategory participation as described below. | AGREED 2026-12-08: Tim stated that the filter is not worthwhile unless the group works as other groups do. |
| D10 | What happens when the TTC dependency is unavailable. | Make dependent groups inactive and preserve their configuration and AutoCategory positions. | AGREED 2026-12-08: Tim requested the existing behavior for FCO-dependent groups when FCO is unavailable. |
| D11 | TTC price selection. | One global choice applies across TTC workflows: Prefer Suggested or Prefer Suggested (Upper), defaulting to Prefer Suggested. Both fall back to Average if Suggested is unavailable or unusable. | REVISED 2026-12-10: Tim chose the two preference options and agreed to the Average fallback. |
| D12 | How to handle stale TTC price data. | Use usable TTC values without a separate age check or stale-data warning. | AGREED 2026-12-09: Tim chose to ignore staleness; TTC's FAQ says its addon reports missing or very outdated price data. |
| D13 | How to value craft-bag quantities. | Use the same portable full-slot value as for other inventories, regardless of the quantity held. | REVISED 2026-12-11: D36 replaces the actual-quantity/craft-bag-cap rule. |
| D14 | Arbitrary named or inline price filters versus fixed shared filters. | Configure Trash maximum and Treasure minimum centrally; expose Trash, Treasure, and Unknown TTC to groups. | AGREED 2026-12-10: Tim chose these three group filters with a single global price choice and no separate per-group TTC values. |
| D15 | TTC filter row icon. | Use ESO's FCO Sell icon provisionally and check it in game. | AGREED 2026-12-10: Tim chose the FCO Sell icon for now; revisit its appearance or recolor the generic filter icon if it looks odd. |
| D16 | Default Trash and Treasure thresholds. | Default Trash maximum to 50 gold and Treasure minimum to 1,000 gold. | AGREED 2026-12-10: Tim proposed 50 for Trash and 1,000 for Treasure. |
| D17 | Suggested TTC price variants. | Prefer Suggested uses SuggestedPrice; Prefer Suggested (Upper) uses SuggestedPrice times 1.25. If Suggested is unavailable, either option uses Average without an upper multiplier. | REVISED 2026-12-10: Tim chose to prefer Suggested or Suggested (Upper) and agreed that both fall back to Average. |
| D18 | Invalid threshold input. | Restore the previous value. | AGREED 2026-12-10: Tim chose to restore the previous threshold value when input is invalid. |
| D19 | Crossing or equal Trash and Treasure thresholds. | Keep Trash strictly below Treasure by moving the other threshold to the newly entered value plus or minus 1 gold. | AGREED 2026-12-10: Tim requested that setting Trash at or above Treasure moves Treasure to Trash + 1, and setting Treasure at or below Trash moves Trash to Treasure - 1. |
| D20 | How to switch TTC AutoCategory categorization. | Provide a dedicated keybind on the keybind strip of all inventory screens, including the craft bag, to toggle the temporary TTC view. | AGREED 2026-12-10: Tim requested a strip keybind like Quick Transfers and specified all inventory screens, including the craft bag. |
| D21 | Temporary TTC AutoCategory view. | Across all storage schemes, order categories as Treasure, middle bands from most to least valuable, Trash, then No Data, for both Display and Priority. Pressing the key again restores normal categorization. | REVISED 2026-12-10: Tim specified this ordering after choosing middle bands, replacing the earlier view in which intermediate values retained normal categories. |
| D22 | TTC view keybind availability. | Offer the button only when both TTC and AutoCategory integrations are enabled and available. | AGREED 2026-12-10: Tim specified that both integrations must be enabled and available. |
| D23 | Number of middle price bands. | Use `max(1, floor(log10(treasure / max(trash, 1))))` middle bands to cover the entire gap between the thresholds. Trash, Treasure, and No Data are separate. | AGREED 2026-12-10: Tim chose the ratio idea with a minimum of one middle band. |
| D24 | Middle-band boundaries. | Space boundaries logarithmically using the 1-gold offset formula below, then round internal boundaries to the nearest whole gold. | REVISED 2026-12-11: Tim chose whole-number boundaries rounded to the nearest gold. |
| D25 | Exact internal-boundary ownership. | Assign an exact internal boundary to the higher-value middle band; Trash and Treasure retain their inclusive thresholds. | AGREED 2026-12-11: Tim accepted the proposed non-overlapping ranges. |
| D26 | Temporary category labels. | Label Treasure `TTC: Treasure`, each middle band with `TTC`, its whole-number value range and `(per full slot)`, and Trash simply `Trash`; retain the No Data category. | REVISED 2026-12-11: Tim proposed per-full-slot wording after choosing potential value; Trash remains without its range. |
| D27 | Threshold input precision. | Trash and Treasure thresholds accept integers only. | AGREED 2026-12-11: Tim specified integer-only thresholds; TTC prices and stack values may still be fractional. |
| D28 | Maximum threshold inputs. | Set the Trash maximum to 1,000,000 gold and the Treasure maximum to 2,000,000 gold. | REVISED 2026-12-11: Tim raised the Treasure maximum to 2 million while keeping Trash capped at 1 million. |
| D29 | Minimum Treasure threshold. | Set the minimum Treasure threshold to 1 gold. | AGREED 2026-12-11: Tim specified a minimum Treasure value of 1 gold. |
| D30 | Turn Off cleanup scope. | Follow FCO Turn Off: clean affected groups in saved profiles, leaving external backup files untouched. | AGREED 2026-12-11: Tim chose the existing FCO Turn Off behavior as the pattern. |
| D31 | Temporary-view lifetime. | Keep the view active while moving between inventory screens, but turn it off on reload, logout, profile change, or loss of either integration. Preserve normal category settings. | AGREED 2026-12-11: Tim accepted the session-transient behavior. |
| D32 | Inventory screen coverage. | Make the keybind available on all inventory screens, including the craft bag, when both integrations are enabled and available. | AGREED 2026-12-11: Tim confirmed all inventory screens and noted that AutoCategory works in all of them. |
| D33 | Minimum Trash threshold. | Set the minimum Trash threshold to 0 gold. | AGREED 2026-12-11: Tim accepted 0 gold as the minimum. |
| D34 | A TTC price of zero. | Treat an actual TTC price of 0g as usable; missing prices remain Unknown. | AGREED 2026-12-11: Tim confirmed that 0g is a valid price. |
| D35 | AutoCategory behavior in the temporary view. | Use the existing category projection, ordering and participation mechanism; AutoCategory's ordinary matching priority and hide behavior apply. Restore the prior configuration when the view ends. | AGREED 2026-12-11: Tim specified that this remains the same operation as existing AutoCategory group and order changes, with restoration for the temporary view. |
| D36 | Actual quantity versus potential full-slot value. | For both filters and bands, multiply the TTC unit price by the item's actual maximum stack size in a normal inventory slot; non-stackable items use one. Apply the same rule to the craft bag. | AGREED 2026-12-11: Tim chose potential full-slot value rather than actual quantity and asked to record the actual stack-limit distinction. |

The all-screen requests in D20 and D32 use the existing keyboard-first
AutoCategory scope; interpreting them as a new gamepad requirement was an
overreach. Gamepad remains deferred under F14.

Use the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Scope and non-goals

- In scope: the TTC pricing, group filters and temporary AutoCategory view
  described below.
- Out of scope: adding TTC price display, price sorting, or price-change
  alerts to the Item Tracker.
- Gamepad support is outside initial scope, consistent with the existing
  AutoCategory integration; the broader gamepad review is tracked as F14.
- Inventory slot sorting by TTC value is a possible stretch idea, not a
  requirement of this feature; its feasibility needs investigation before it
  can be considered.
- Other pricing sources and unrelated integrations are not selected by this
  request; discuss them separately if desired.

## User experience and behavior

The roadmap mentions a valuable-item
threshold for chat notifications; existing group notification settings will
be reused. Existing disabled placeholder labels and values are not defaults.

One global TTC price choice applies to all TTC workflows:

- **Prefer Suggested** (default): use TTC's `SuggestedPrice` when usable,
  otherwise use `Avg`.
- **Prefer Suggested (Upper)**: use `SuggestedPrice * 1.25` when Suggested is
  usable, otherwise use `Avg` without a multiplier.

A usable TTC price is a finite, nonnegative number, including zero and
fractional values. A missing price is not zero. Treat negative, non-numeric
and non-finite values as invalid, report malformed data, and use the agreed
fallback when possible.

Calculate **potential value per full slot** by multiplying the selected unit
price by the item's maximum stack size in a normal inventory slot. A
non-stackable item's maximum is one. Use the same portable maximum for the
craft bag, not the quantity held or the craft bag's capacity. For example, an
item priced at 40g with a normal maximum of 200 has a potential value of
8,000g whether the slot contains one, three or 200; with a maximum of 20 its
value is 800g. This is not the sale value of the currently held quantity.

If total holdings value is needed in future, calculate it separately as total
item quantity multiplied by unit price, not from potential full-slot values.

The user configures a maximum potential full-slot value for **Trash** and a minimum
for **Treasure** in TTC settings. Both use the global price choice; groups
cannot override their values or price choice. **Unknown TTC** identifies items
with neither a usable preferred Suggested price nor a usable Average fallback
and has no separate setting. If TTC itself is unavailable, the integration is
inactive instead. Unpriced items are not assigned a price of zero. Trash matches values less than or equal
to its maximum, which defaults to 50 gold; Treasure matches values greater than
or equal to its minimum, which defaults to 1,000 gold. Threshold inputs accept
integers only. Trash ranges from 0 to 1,000,000 gold; Treasure ranges from
1 to 2,000,000 gold. Fractional TTC prices and stack values remain valid for
matching. When threshold input is invalid, restore its previous value.

Trash must remain strictly below Treasure. When the user sets Trash at or above
the current Treasure threshold, move Treasure to the new Trash value plus 1
gold. When the user sets Treasure at or below the current Trash threshold, move
Trash to the new Treasure value minus 1 gold. Invalid threshold input restores
the previous value.

Groups can add any of these three filters as Include or Exclude. A central
setting change affects every group using the corresponding filter. Any matching
Include pattern, filter, or marker can include an item; any matching Exclude
takes precedence. If a price condition cannot be evaluated, it cannot satisfy
an Include, and it prevents the group matching when used as an Exclude.

### Settings mock-up

Illustration only: labels and layout are not final; the price choice and
thresholds shown are the agreed defaults. Exact placement and valid-input
details remain open.

```text
Settings > Addons > Inventory Companion > TTC

  Integration                  [Enable / Suspend / Resume / Turn Off]

  TTC price                    [Prefer Suggested        v]
                               Prefer Suggested / Prefer Suggested (Upper)

  Trash: maximum full-slot value    [50        ] gold
  Treasure: minimum full-slot value [1000      ] gold
```

### Group window mock-up

Illustration only; the TTC entries are proposed additions to the existing
filter selector, not approved final labels or layout.

```text
Groups                                      [x]
[Tracking] [Summary] [Groups] [AutoCategory]

Search [________]  [x] Transfer enabled  [x] Transfer disabled  [+ New Group]

Group              Quick Transfer  | Vendor candidates
                                   | Summary icon  [x] Inventory Companion chooses
Vendor candidates       On         |
Treasure                Off        | Inclusions
Materials               Off        |   IN  TTC: Trash              [swap] [x]
                                   |
                                   | Exclusions
                                   |   OUT TTC: Unknown            [swap] [x]
                                   |
                                   | [+ Add Pattern] [+ Add FCO Marker] [+ Add Filter]
                                   |
                                   | [Hide Group] [Delete Group]
```

**+ Add Filter** offers Trash, Treasure, and Unknown TTC alongside existing
filters. Use the swap control to move a filter between Include and Exclude;
thresholds are configured in TTC settings, not on the group row. Unknown TTC
has no settings entry. Label the dropdown choices with a `TTC:` prefix, and
give selected TTC filter rows the provisional FCO Sell icon
`esoui/art/tradinghouse/tradinghouse_sell_tabicon_disabled.dds` instead of the
generic filter icon. Check its appearance in game; if it looks odd, revisit
the choice, including the possibility of recoloring the generic filter icon.
Show TTC choices as unavailable
with a reason when the integration is suspended or TTC is unavailable;
TTC-dependent groups are inactive in those circumstances.

The separate AutoCategory toggle is not shown in this group-window mock-up.

Use usable prices TTC provides regardless of their age. Do not add a separate
staleness check or warning in IC.

When TTC is unavailable, TTC-dependent groups become inactive rather than
matching partially; their configuration is preserved. Inactive groups are
hidden in Manage Groups and Manage Tracking, but retain their positions in
Manage AutoCategory with an inactivity reason. Once TTC is ready and the
integration is enabled, dependent groups can become active again. An individual
item lacking a price is distinct from TTC itself being unavailable.

TTC integration is account-wide and starts off; group configuration follows
the selected profile. Enable requires TTC to be ready and does not create
groups. Suspend preserves configuration and makes dependent groups inactive;
resume requires TTC to be ready. Confirmed Turn Off deletes dependent custom
groups from all saved profiles and resets affected built-in groups, while
retaining built-in AutoCategory positions, following the FCO Turn Off pattern.
It does not change external backup files or TTC's own data or settings.

Price-filtered groups support these workflows:

- **Editing and display:** Create and edit groups and their Include/Exclude
  conditions in Manage Groups. Choose whether a group is shown in the Item
  Tracker for backpack, bank, both, or neither; grouping and expansion remain
  configurable. Select a group in the Summary Panel to show its item count.
  Neither panel gains TTC price display or price sorting.
- **Gain notifications:** Choose HUD, Chat, Both, or None for backpack and
  craft-bag gains. A group can notify without being shown in the tracker.
  Matching groups and individually tracked items combine their destination
  requests into one notification per gain. Routine gain notifications are
  suppressed during group transfers and automatic chest-stack merging.
- **Quick Transfers:** Enable transfer for the group in Manage Groups.
  At a bank or house chest, choose Deposit or Withdraw to move matching
  source items; group Show, Notify, and tracker-hidden settings do not control
  eligibility. New groups start with transfers off. Guild banks, the craft
  bag, and the furniture vault are outside this transfer panel's scope.
- **AutoCategory:** Include or exclude the group separately in each supported
  area and place it in that area's Display and Priority orders. Display order
  controls placement; Priority order determines which matching category wins.

Verify potential full-slot-value matching in every workflow, including
notification and transfer paths.

The keybind appears on the keybind strip of all keyboard inventory screens, including
the craft bag, like the bank's Quick Transfers control. When activated, the
temporary TTC view applies across all storage
schemes. It has separate **Trash**, **Treasure**, and **No Data** categories,
plus middle price bands covering the entire gap between the Trash maximum and
Treasure minimum. All contexts use the same potential full-slot valuation.

Acceptance covers at least the keyboard backpack and craft-bag tab, personal
bank, house chest, guild bank, furniture vault, smithing, and universal
deconstruction. Identify and test any other keyboard screens presenting an
inventory item list, including trade or stores if applicable. For each, record
keybind availability, toggling and restoration after moving away. If an
identified screen cannot be supported by the existing AutoCategory path,
stop for discussion rather than silently excluding it.
The inventory's Quest Items tab is an agreed exception: its quest tools are not
ordinary tradable inventory, and AutoCategory does not categorize the list.
The toggle remains available there, but the list itself is not categorized.

For nonnegative thresholds with Trash strictly below Treasure, the number of
middle bands is:

```text
max(1, floor(log10(treasure / max(trash, 1))))
```

For Trash maximum 0 and Treasure minimum 1 or 2, this gives one middle band;
for 0 and 1,000 it gives three; for the defaults 50 and 1,000 it gives one;
and for 1 and 100,000 it gives five. Values can be fractional, so the gap
must be covered even when the thresholds differ by only 1 gold. Logarithmic
spacing makes bands wider as values increase. With a 1-gold offset, for `n`
middle bands, boundary `i` is
`(trash + 1) * ((treasure + 1) / (trash + 1))^(i / n) - 1`,
for `i = 1 ... n - 1`. For thresholds 0 and 1,000, its three bands have
internal boundaries approximately 9.003 and 99.067 gold, rounded to the nearest
whole gold: 9 and 99 for both matching and display. An exact internal boundary belongs to the higher-value
middle band. Trash includes its maximum and Treasure includes its minimum, so
the lowest middle band excludes the Trash maximum and the highest excludes the
Treasure minimum. For example, with exact internal boundaries of 10 and 100
and thresholds of 0 and 1,000, the middle bands are `> 0 and < 10`,
`>= 10 and < 100`, and `>= 100 and < 1,000`. With one middle band, it is
strictly between the thresholds.

Label Treasure `TTC: Treasure` and each middle band with `TTC` and its
whole-number value range and `(per full slot)`, such as
`TTC: 50 - 100g (per full slot)`. Label Trash simply `Trash`,
without its range. Adjacent labels can share a boundary number; the higher-value
band owns the exact boundary. Trash includes its maximum.

In both Display and Priority order, the temporary categories are Treasure,
middle bands from most to least valuable, Trash, then No Data.
AutoCategory applies its normal matching and hiding rules to the projected
order. For example, an item normally hidden by a lower-priority category is
shown if a higher-priority TTC category matches it first.

Pressing the key again removes the temporary view and restores normal
categorization. The button is available only while both TTC and AutoCategory
integrations are enabled and available. Moving between inventory screens keeps
the view active; reload, logout, profile change, or loss of either integration
turns it off. Normal category settings remain unchanged.

Separate sorting of individual inventory slots by TTC potential full-slot value is
a possible stretch idea, distinct from categorizing slots into groups. It is
not part of the feature requirements. If considered later, investigate its
feasibility and decide activation, direction, tie-breaking, unpriced items,
supported views, and interaction with AutoCategory.

## Preservation and compatibility

Preserve behavior outside the agreed scope and unrelated saved data. Integration
state is account-wide; groups and their filters follow the selected account or
character profile. Validate and migrate all profiles before saved-variable
constructors and verify older released builds reject incompatible data without
mutation. Assess same-schema older DEV safety, external dependency availability
and temporary-view recovery before implementation.

## Acceptance criteria

Draft criteria below express the decisions already made. No tests or acceptance
are claimed.

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | For values returned by TTC's supported price lookup, default preference uses Suggested; Upper uses Suggested times 1.25; either uses unmultiplied Average if Suggested is unusable. Finite, nonnegative values, including 0g and fractional prices, are usable; malformed values are reported. No usable returned value yields Unknown TTC/No Data, never a fabricated zero price. TTC unavailability makes dependent groups inactive instead. | Offline synthetic TTC results, including zero Suggested and Average, malformed values and fallback; in-game TTC availability/prices. |
| AC2 | An item priced at 40g with a normal stack maximum of 200 matches at 8,000g whether the slot contains 1, 3 or 200; a craft-bag holding of 5,000 of that item also matches at 8,000g. An item with maximum 20 matches at 800g, and a non-stackable item matches at 40g. | Offline stack-limit, rule, scan, transfer and notification cases; in-game normal inventory and craft bag. |
| AC3 | Trash includes its maximum and Treasure includes its minimum. Defaults are 50g and 1,000g; threshold inputs accept integers only, Trash ranges from 0g to 1,000,000g, and Treasure ranges from 1g to 2,000,000g. Crossing either threshold moves the other by 1g as specified, and invalid input restores its previous value. | Offline threshold and settings cases, including 0g and negative Trash inputs, fractional input rejection and the threshold limits; in-game settings. |
| AC4 | TTC filters support Include and Exclude with existing OR/Exclude precedence. A TTC-dependent group becomes inactive if TTC is unavailable or suspended, and resumes with its configuration and AC position preserved. | Offline mixed-filter and dependency cases; in-game group editor and dependency lifecycle. |
| AC5 | Price-filtered groups work in tracker and Summary displays, gain notifications, Quick Transfers, and ordinary AC participation using the applicable slot value. No TTC price display or sort is added to the tracker. | Offline focused workflow cases; in-game displays, notification and approved ordinary transfer checks. |
| AC6 | The temporary view uses Treasure, middle bands descending, Trash, No Data in both orders across all storage schemes; its keybind is available on all keyboard inventory screens only when both integrations are enabled and available. Moving between inventory screens keeps it active; a second keypress, reload, logout, profile change or loss of either integration turns it off and restores normal categorization without changing normal category settings. | Offline context/order, toggle and lifecycle cases; in-game all keyboard inventory screens including the craft bag. |
| AC7 | Trash/Treasure thresholds 0/1 and 0/2 yield one middle band, 0/1,000 yields three, and 1/100,000 yields five. At 0/1,000 the internal boundaries round to the nearest whole gold, 9 and 99: 0 is Trash, 9 and 99 belong to their higher-value bands, and 1,000 is Treasure. Fractional values between thresholds are assigned exactly once. | Offline boundary, adjacent-value and fractional tests; in-game category labels and ordering. |
| AC8 | The view labels Trash simply `Trash`, Treasure `TTC: Treasure`, and middle bands with `TTC`, their whole-gold ranges and `(per full slot)`. | Offline label tests and in-game visual inspection. |
| AC9 | Enable creates no groups; Suspend preserves configuration; Resume requires TTC ready. Confirmed Turn Off resets TTC-dependent built-ins and deletes TTC-dependent custom groups across saved profiles, preserving unrelated data, external backup files and built-in AC positions. | Offline multi-profile, preflight and preservation tests; in-game lifecycle checks. |
| AC10 | Migration validates every profile before constructors, preserves unrelated data and rejects incompatible data in older released builds without mutation; earlier same-schema DEV use is verified safe or requires a compatible verified backup. | Offline migration and actual older-reader tests; actual older-schema SavedVariables migration UAT when required by release process. |

## Feasibility notes

- [D2](../../../../Tasks/TODO.md) proposes TTC pricing and a valuable-item
  threshold for chat notifications.
- [Earlier polishing notes](<../../Archived Plans/AutoCategory/PolishingNotes.md>)
  propose minimum-price bands and tracker/AutoCategory groups; the
  [polishing plan](<../../Archived Plans/AutoCategory/PolishingPlan.md>) explicitly
  deferred TTC functionality, API choices, price bands, and group behavior.
- [Settings](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Settings.lua>) currently has a disabled
  `TTC (planned)` submenu with disabled example thresholds; it does not
  implement the integration.
- [Group matching](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) combines Include and
  Exclude conditions and treats unevaluable Exclude filters conservatively.
  The [user manual](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Project/Publishing/Source Documents/UserManual.bbcode>)
  describes group editing, FCO lifecycle, and per-area AutoCategory ordering.
- [TTC's addon page](https://www.esoui.com/downloads/info1245-TamrielTradeCentre.html)
  documents `TamrielTradeCentrePrice:GetPriceInfo(itemLink)` and price fields
  including `Min`, `Avg`, `SuggestedPrice` and `SaleAvg`. It specifies
  suggested high as `SuggestedPrice * 1.25` and describes
  listing-derived prices and yesterday's pricing data; availability, exact
  semantics and edge cases still need verification against the installed
  version before designing the integration.
- [TTC's FAQ](https://eu.tamrieltradecentre.com/help/FAQ?lang=en-US) describes
  the addon's warning when the price table is missing or very outdated and
  identifies the TTC client as responsible for keeping prices updated.

## Independent spec review

Reviewer: `ttc-spec-review` (independent code-review agent), 2026-12-11.
Reviewed uncommitted spec SHA-256:
`97F968E82A1D93F938206E84D1B6066DA3A67710C3246341492D4D3B1D9E3811`.
Related reviewed plan SHA-256:
`AC8E21540F4AC58104F8579347798E8CE4FE55D79FA61DE918E7D764FC294418`.

| Finding | Evidence | Resolution / re-review |
|---|---|---|
| Acceptance criteria were missing and the open-questions table was empty. | Previous acceptance section and unresolved plan questions. | Added draft criteria and Q27-Q30; focused re-review completed, unresolved questions below remain open. |
| Plan contradicted the agreed rounded-boundary matching rule. | Plan Task 4 said both to round and never to round. | Removed the contradictory sentence; focused re-review confirmed consistency. |
| All-screen support was raised for investigation. | Quick Transfers only registers two scenes; former plan Q4. | Q30 resolved: Tim confirmed all inventory screens and reports AutoCategory works in them. Keybind coverage is part of ordinary implementation and acceptance checks. |
| Existing AC projection persists normal orders; safe temporary restoration is unproven. | `ProjectAutoCategory` writes profile order; former plan Q3. | Q29's user-visible lifetime is resolved. Normal IC orders remain unchanged; projection cleanup and preservation are implementation and verification work in plan Task 5. |
| Turn Off's backup scope was ambiguous. | Spec lifecycle and former plan Q7; schema-17 migration removes legacy backup. | Q27 resolved: Tim chose the FCO pattern, cleaning saved profiles and leaving external backup files untouched. |
| Numeric validity, limits and rounding were unspecified. | Spec threshold and boundary rules; former plan Q2. | Q28 resolved: Tim set the threshold limits and nearest-whole-gold rounding. D34 and the price-validation contract were added after the later focused review; re-review is pending. |

**Focused re-review:** `ttc-spec-review`, 2026-12-11. Reviewed revised spec
SHA-256 `83A2FDACBDFE748C9529776026CBFECB4EF8FA388FC383E97F4E2612C66AF1CB`
and plan SHA-256
`7003508B3AABAB3F016B1D2D75B664CE22A90C27EA9A0FA330F874EA14853653`.
The reviewer confirmed the boundary correction and criterion mapping, and
reported Q27-Q30 and the plan's readiness and older-DEV investigations still
open at that time; Q27-Q30 have since been resolved. The reviewer also noted that the installed TTC public lookup returns no
price record if Average is missing, even if raw data contained Suggested.
Clarified AC1 to apply to values returned by the supported lookup; do not read
TTC's raw price table to invent a Suggested-only result. Readiness is now
specified in plan Task 1, with implementation tests pending. Further focused review is required
after the open decisions and investigations are resolved.

**Focused review:** `ttc-spec-final-review` (independent code-review agent),
2026-12-11. Reviewed spec SHA-256
`7C41C7018C017E1D830E6DE103421ED6E4EFE35B9D6E00FB228D655AB3072E74`
and plan SHA-256
`EDA4643E9E3812446D0387647B8DC31FE2A9E2FB0F9FED1460325132578AD8A9`.
The plan's investigation evidence was updated after the reviewed revision;
that update has not yet been re-reviewed.

| Finding | Status |
|---|---|
| Usable TTC price values, including zero and malformed values, are not specified precisely enough to test. | D34 confirms zero is valid; numeric validation and fallback were added and passed the focused re-review below. |
| The then-proposed temporary overlay must isolate AutoCategory's locally cached collapse setter and other saved-state interactions. | Overlay superseded by D35; temporary-entry cleanup and preservation remain to be implemented and verified in plan Task 5. |
| TTC readiness, refresh and supported-version contracts need definition. | Readiness checks are specified in plan Task 1; implementation and in-game verification remain pending. |
| Earlier schema-17 DEV compatibility is unproven for the eventual saved shape. | PENDING Q6 verification or a compatible verified backup before using an older DEV build. |
| The all-screen keybind plan lacks a concrete scene mapping. | PENDING plan investigation; actual in-game coverage remains an acceptance check. |

**Focused re-review:** `ttc-spec-final-review`, 2026-12-11. Reviewed spec
SHA-256 `C3556AC9739F362FE684D2ED7DE797F94806A6D4D8CFA4E7FCEE4CD97DCA3CEB`
and plan SHA-256
`9E9EB0B6C63188E17548ADF68DA0F342DBA25AADD8DD42C13D8A5BA045587E13`.
No new or blocking specification defects found. The reviewer confirmed D34,
price validation and fallback, and AC1 are consistent. At that review, Q3, Q5,
Q6 and scene mapping remained plan/design work; see the current plan for their
subsequent status; Tim later confirmed spec approval.

**Independent scope re-review:** `ttc-spec-independent`, 2026-12-11. Reviewed
spec SHA-256 `C64A9336B71D42912D969CDE2375FE4E188339818544295438872D095655D6DD`
and plan SHA-256 `C0ADCCA1C33B92899E531EEA96EE8BB144FCD247771A93253B07316FA81E4A8C`.
The reviewer found that "all keyboard inventory screens" needed a repeatable
acceptance procedure. In follow-up, the reviewer confirmed that a minimum
screen list plus discovery preserves Tim's all-screen requirement without a
new product decision. The procedure was added above.
Projection preservation and unperformed tests remain implementation verification.

**Focused scope re-review:** `ttc-spec-independent`, 2026-12-11. Reviewed
spec SHA-256 `7E764A1FD6498FC2573C20D22C985B07618CFA253A3E79EA1FD8A3DF52327F83`
and plan SHA-256 `A3329D3128530291C848EB4D28B43946DFD5607BA1190C161599C90C010BBD15`.
The reviewer confirmed the procedure preserves keyboard-first all-screen
coverage and resolved the finding; no blocking screen-coverage defect remains.

## Approvals and acceptance

- Product discussion agreement: Tim confirmed, 2026-12-11.
- Explicit spec approval: Tim confirmed his prior GO, 2026-12-11.
- Feature acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Spec approval does not authorize coding. Record plan approval and GO to code in
the implementation plan.
