# Additional Group Filters: feature spec

Status: ACCEPTED - archived; outstanding in-game checks remain pending
TODO item: [D9, Group Pattern Filters](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-11-29
Implementation plan: [002 GroupPatternFilters - Implementation Plan.md](<002 GroupPatternFilters - Implementation Plan.md>)
Feasibility spike: [004 GroupPatternFilters - Feasibility Spike.md](<004 GroupPatternFilters - Feasibility Spike.md>)
Independent review: [005 GroupPatternFilters - Specification Review.md](<005 GroupPatternFilters - Specification Review.md>)

## Overview / proposed changelog text

### Headline Feature: Your groups can check the item, not just its name

Want a group containing items crafted by a particular alt? Or a PvP group that
only includes items for your current character's alliance?

Additional filters in **Manage Groups** let ordinary groups check item properties
alongside their familiar Include/Exclude name patterns and FCO ItemSaver markers.
Configure the group once and use the same matches in tracking, pickup
notifications, AutoCategory and Item Transfers.

For example, include items made by a selected character with **Crafting: Created
by selected character**, or add **PVP (My Alliance)** to a PvP group. Groups
without additional filters keep their existing behavior. No separate virtual
group or new transfer panel is needed.

Creator filters compare the item's creator name with the current character roster.
Items crafted under a character's old name, or by a deleted character, will no
longer match the selected-character or account-roster filters.
The **Crafting: Daily Writ Items** filters are separate for each craft, covering
the regular daily-writ cycles across all crafting levels, independently of
who crafted the item. Include or exclude crafts independently: for example,
exclude daily-writ glyphs, food and drink, or potions and poisons.
This describes the implemented feature; release is a separate process.

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).
Tim selected D9 and authorized preparing these documents on 2026-11-29, following
acceptance of [Item Transfer Groups](<../ItemTransferList/001 ItemTransferList - Specification.md>).
The earlier specification approvals and the scope-revision approval are recorded
below. Spec approval is not plan approval or GO to code.

## Remaining verification and deferred decisions

Q6 tradeability behavior has been discussed. Tradeability checks, alliance ID
and context validation, item-fact
availability and refresh events remain technical verification in the plan.
Tim subsequently directed removal of the bank-only crafted compatibility row
and its legacy transfer path during post-implementation review.

## Scope and non-goals

- Add reusable item-property checks to editable ordinary custom and built-in groups.
- Allow filters to be used as exclusions as well as inclusions.
- Tim selected the listed checks and **Items: Treasures** for the feature on
  2026-11-29, then removed Sellable as a standalone check. Crafting: Created by me is
  was demonstrated by the former crafted-transfer code;
  investigate the remaining checks' precise definitions and feasibility without
  treating them as optional. Return to Tim if a requested check cannot be supported.
- Keep **crafted by a selected alt** distinct from current-character and
  account-wide checks.
- Tim accepted roster-name matching on 2026-11-29, including the limitation that
  items made under a character's old name or by a deleted character no longer
  match selected-character or account-roster filters.
- **Crafting: Daily Writ Items** and **Crafting: Created by me** are separate checks, as Tim clarified on
  2026-11-29. A writ item must not require the current character as creator
  unless the user separately configures a creator condition. Match across all
  crafting levels, not only the current character's crafting level.
- Split Daily Writ Items into seven independently selectable Include or Exclude
  checks: Blacksmithing, Clothing, Woodworking, Jewelry, Enchanting, Provisioning
  and Alchemy. Each checks only its own craft's regular daily-writ items. There
  is no additional all-crafts Daily Writ Items check; select the desired crafts.
- Crafting: Daily Writ Items covers regular daily writs only. Provisioning has
  a three-day rotation; the top-tier alchemy writ has eight rotating requests.
- Include both alliance checks. Tim expects **PVP (Not My Alliance)**
  to be particularly useful in combination with other patterns or markers. Both
  checks apply only to the agreed, hard-coded alliance-specific item IDs, whose
  names identify an alliance. Shared items such as Flaming Oil and IDs not in
  the list match neither check. The list needs maintenance as items are added.
- Use one shared group matcher for tracking, notifications, AutoCategory and
  group transfers. Each consumer retains its existing participation settings.
- Preserve name patterns, marker conditions, profile ownership, undo, reset,
  copy, backups, transfer controls and saved layout.
- Do not change Miscellaneous, AutoCategory's Other or virtual helper-group
  semantics. Do not create a virtual group for each new check.
- No new transfer execution engine, automatic transfers, custom quantities,
  cross-group actions, currency-panel group totals (D11), or wider UI restyling.
- Remove the crafted compatibility row, its hard-coded list and helm exception
  following Tim's post-implementation decision. Preserve existing key assignments.
- No pricing-addon dependency, generic expression language or unrestricted
  scripting editor.

## Selected filter catalogue

All checks below are in scope by Tim's request. The catalogue retains its
original feasibility notes: `[?]` marks checks whose live behavior or contexts
still need confirmation. Implementation and offline verification are recorded
in the plan and post-implementation record; unperformed in-game checks remain
pending. The UI column records the original proposals.

| Check | Intended distinction / evidence needed | Feasibility | Proposed group filter UI | How to test |
|---|---|---|---|---|
| Crafting: Created by me | Creator is the current character, not merely any character on the account. | CONFIRMED: existing crafted transfers compare creator with the current character. | Name the filter | Included if:<br>- The creator name matches the current character. |
| Crafting: Not created by me | Creator differs from the logged-in character, including items without a creator. | Requested by Tim during feature review; live validation pending. | Name the filter, including as an exclusion. | Matches if:<br>- The item was not created by the current character. |
| Crafting: Created by my account | Compare the item's creator name with current roster names; this is a name match, not independent proof of account ownership. | [?] API evidenced: creator and roster names available; rename/deletion limitation accepted. Name formatting and account/server scope still need validation. | Name the filter | Included if:<br>- The creator name matches a character on the current roster. |
| Crafting: Created by selected character | Compare the item's creator name with the selected roster character's current name; never silently select the logged-in character. | [?] API evidenced: creator names and roster IDs/names available; rename/deletion limitation accepted. Name formatting and contexts still need validation. | Select filter, then choose a character from the roster; show unavailable selections in red with an "unavailable" label. | Included if:<br>- The creator name matches the selected character's current roster name. |
| Crafting: Daily Writ Items (Blacksmithing) | Blacksmithing items from the regular daily-writ cycle, at any crafting level and independently of creator. | Cycle families evidenced by Lazy Writ Crafter; IC matching to be tested. | Name the filter | Included if:<br>- The item is a blacksmithing daily-writ cycle item. |
| Crafting: Daily Writ Items (Clothing) | Clothing items from the regular daily-writ cycle, at any crafting level and independently of creator. | Cycle families evidenced by Lazy Writ Crafter; IC matching to be tested. | Name the filter | Included if:<br>- The item is a clothing daily-writ cycle item. |
| Crafting: Daily Writ Items (Woodworking) | Woodworking items from the regular daily-writ cycle, at any crafting level and independently of creator. | Cycle families evidenced by Lazy Writ Crafter; IC matching to be tested. | Name the filter | Included if:<br>- The item is a woodworking daily-writ cycle item. |
| Crafting: Daily Writ Items (Jewelry) | Jewelry items from the regular daily-writ cycle, at any crafting level and independently of creator. | Cycle families evidenced by Lazy Writ Crafter; IC matching to be tested. | Name the filter | Included if:<br>- The item is a jewelry daily-writ cycle item. |
| Crafting: Daily Writ Items (Enchanting) | Enchanting glyphs from the regular daily-writ cycle, at any crafting level and independently of creator. | Cycle families evidenced by Lazy Writ Crafter; IC matching to be tested. | Name the filter | Included if:<br>- The item is an enchanting daily-writ cycle item. |
| Crafting: Daily Writ Items (Provisioning) | Food and drink from the regular daily-writ cycle, at any crafting level and independently of creator. | Sources identified; result catalog to be assembled and tested. | Name the filter | Included if:<br>- The item is a provisioning daily-writ cycle item. |
| Crafting: Daily Writ Items (Alchemy) | Potions and poisons from the regular daily-writ cycle, at any crafting level and independently of creator. | Sources identified; result facts to be assembled and tested. | Name the filter | Included if:<br>- The item is an alchemy daily-writ cycle item. |
| Items: Bind on equip | Binding type; current bound state is a different fact. | [?] API evidenced: `GetItemLinkBindType` and `BIND_TYPE_ON_EQUIP`; live validation pending. | Name the filter | Included if:<br>- The item's binding type is bind on equip, whether or not it is currently bound. |
| Items: Marked as junk | Current item's junk flag, not a name/category approximation. Verify mutation events. | [?] API evidenced: `IsItemJunk`; context and refresh tests pending. | Name the filter | Included if:<br>- The item is currently marked as junk. |
| Items: Stolen | Current item's stolen status; distinguish merchant and fence behavior where relevant. | [?] API evidenced: `IsItemStolen`; context and laundering refresh tests pending. | Name the filter | Included if:<br>- The item is currently stolen. |
| Items: Treasures | Items marked "Treasure" in game, which are sold to fences. Do not equate this with treasure maps based on their names. | [?] API evidenced: treasure item types used by installed addons; exact classification requires live validation. | Name the filter | Included if:<br>- The item is classified as Treasure in game. |
| PVP (My Alliance) | Listed alliance-specific items for the current character's alliance. | [?] ID list and current alliance API evidenced; validate IDs and contexts in game. | Name the filter | Included if:<br>- The item ID is listed for the current character's alliance. |
| PVP (Not My Alliance) | Listed alliance-specific items for another alliance, for use alone or in combination with patterns or markers. | [?] Compare the listed ID's alliance with the current alliance; unlisted IDs do not match by negation. Validate IDs and contexts in game. | Name the filter | Included if:<br>- The item ID is listed for an alliance other than the current character's. |
| Tradeable: Bind on equip (tradeable) | Bind-on-equip items that can actually be traded. Do not automatically exclude researchable items. | [?] API evidenced: `GetItemLinkBindType` with `BIND_TYPE_ON_EQUIP` and `IsItemLinkBound` implement binding checks used by AutoCategory; verify whether other trade restrictions apply and how to check them. | Name the filter | Included if:<br>- The item's binding type is bind on equip.<br>- The item can currently be traded. |
| Tradeable: Tradeable bind on pickup | Bind-on-pickup items temporarily tradeable to eligible group members; distinct from BoE. | [?] API evidenced: AutoCategory's built-in BoP Tradeable rule uses `IsItemBoPAndTradeable`; validate contexts and refresh. | Name the filter | Included if:<br>- The item is bind on pickup and currently tradeable to eligible group members. |

Tim removed **Sellable** as a standalone check on 2026-11-29: a sellable group
could instead combine treasure, junk and possibly an FCO marker using Include OR.

See the [local feasibility research](<003 GroupPatternFilters - Local Feasibility Research.md>)
for source evidence, context limitations and remaining checks. These are local
source findings, not claims that in-game or all-storage testing has passed.
The test column describes each filter's inclusion conditions in isolation, not
completed tests. Exercise the conditions across applicable consumers and storage
contexts once agreed.

## User experience and behavior

### Editing a group

Proposed workflow:

1. Open **Manage Groups** and choose an editable ordinary group.
2. Add an **Additional filters** row from a list of supported checks.
3. Supply any required parameter, such as the selected character for a creator
   check. Keep an unavailable saved character visible, in red and with an
   "unavailable" label.
4. Edit or remove a row without losing unsaved name patterns or marker drafts.
5. Apply the existing group settings to choose tracking, notification,
   AutoCategory and transfer participation independently.

Reuse the editor's existing row, selection and draft patterns. Filter rows use
the same Include/Exclude swap button as pattern and marker rows. Unconfigured
draft rows must not affect matching or be saved as valid conditions.

Filter choices already used by the group are not offered again. The
selected-character filter remains available while the roster contains an unused
character; its character dropdown omits characters already used by other rows.
An edited row retains its own selection.

Use one common icon for filter rows, separate from the Include/Exclude indicator.
Try ESO's `EsoUI/Art/WorldMap/map_indexIcon_filters_up.dds`; verify its appearance
at row-icon size in game before settling on it. Keep the existing Exclusions
divider rather than adding dividers between each row type.

### Group editor mock-up

Proposed addition to the existing Manage Groups editor:

```text
Manage Groups
+-----------------------+----------------------------------------------+
| Groups                | Group: My group                       [edit] |
|                       |                                              |
| > My group            | [Include] Pattern: *sword*          [swap] [x]|
|   Other group         | [Include] Filter: Created by me      [swap] [x]|
|                       | [Include] Filter: Stolen             [swap] [x]|
|                       |                                              |
|                       | [+ Add Pattern] [+ Add FCO Marker]            |
|                       | [+ Add Filter]                               |
+-----------------------+----------------------------------------------+
```

Adding a selected-character filter:

```text
1. Click + Add Filter

   [Select a filter                       v] [x]

2. Open the list and choose the filter

   Crafting: Created by me
   Crafting: Created by selected character
   ...

   [Crafted by ... v] [Select character v] [x]  Unsaved

3. Choose a character

   [Crafted by Elthirinor                  ] [x]  Saved

4. Click the saved filter to edit it

   [Crafted by ... v] [Elthirinor       v] [x]
```

The dropdown list shows category-prefixed names where applicable; closed rows use
shorter standalone labels without the category prefix. The PVP names are already
standalone and remain as shown in the catalogue. Short labels must still be clear:
for example, **Daily Writ Items (Alchemy)**, not just **Items**. A selected-character row
shows **Crafted by ...** while editing and **Crafted by Elthirinor** when saved.
The filter takes effect after the character is selected. Clicking the saved
summary reveals the filter and character dropdowns again, without a separate
edit button; selecting a replacement character saves it and collapses the row.
The existing selection remains active until a replacement is selected.
Saved/Unsaved above describe state; they are not yet a decision to add status
labels to the UI.
The character dropdown is proposed to the right of the filter dropdown; verify
that both fit and remain usable with long names and supported languages.
The add buttons could share one line if they fit comfortably; exact spacing is
open. Filter rows can be Include or Exclude, like existing patterns and markers.

### Combination rule

Tim agreed on 2026-11-29 that filters combine like existing patterns and markers:

```text
(any Include pattern OR any Include filter OR any Include marker)
AND NOT (any Exclude pattern OR any Exclude filter OR any Exclude marker)
```

- One matching Include is enough; a matching Exclude vetoes it.
- Include filters can form a group without a dummy wildcard pattern.
- With no matching Include, including an empty or exclusion-only group, the item
  is not included. Groups without filters retain existing behavior.
- Unknown external facts for new filters must not be negated into a match or
  bypass a filter Exclude. Preserve existing marker behavior; new-filter
  availability handling remains subject to technical verification in the plan.

### Combination examples

| Configuration | Result |
|---|---|
| Include pattern matches; Include creator filter does not | Included unless an Exclude condition matches. |
| Include filter matches; no Include pattern or marker matches | Included unless an Exclude condition matches. |
| Any Include matches; any Exclude pattern, filter or marker matches | Not included. |
| No Include condition matches | Not included, including for an exclusion-only group. |
| PVP (My Alliance); item ID is listed for another alliance | Not included. |
| PVP (Not My Alliance) is an Include; item ID is listed for another alliance | Included unless an Exclude condition matches. |
| Either PVP alliance filter; item ID is unlisted, including Flaming Oil | Not included. |
| Selected creator or required item fact unavailable | No broadened membership; show/report the unavailable prerequisite. |

### Context and unavailable data

- **Current character** and both PVP alliance checks resolve for the logged-in character;
  do not save the current value as a permanent group restriction.
- **Selected character** remains that selection across logins/profile use. A
  renamed, deleted or unavailable character must not silently select another alt;
  show an unavailable selection in red with an "unavailable" label.
- Shared account profiles may therefore match differently on different characters
  for explicitly current-character checks.
- Preserve existing handling of existing conditions. Transient missing facts for
  new filters must not make an item eligible; assess their actual availability
  and error handling in the spike without redesigning existing marker behavior.
- Changes to junk, binding, creator selection, alliance/context, rules or profiles
  must refresh affected membership without needing an item quantity change.
- Editing filter membership during a transfer must trigger existing safe
  cancellation/revalidation, not continue moving items under stale conditions.

## Preservation and compatibility

- Existing groups without filters must retain identical matching and display.
- Save conditions with their owning group/profile; preserve unrelated values in
  every profile and retained backup. Missing optional conditions mean no new filter.
- Unknown/malformed saved condition types or parameters must be reported at the
  loading/import boundary, not silently discarded or made permissive.
- Plan a schema increment before saving new restrictive conditions. Current
  schema-15 readers do not evaluate these conditions and could match/move a broader
  set of items. Older builds must reject the newer schema without modifying data.
- Follow the actual older-backup migration UAT safeguards when the schema changes;
  synthetic tests alone do not certify migration on normal game data.
- Remove the bank-only crafted row and `TargetItems` list. Normal groups decide
  their own membership; Crafting: Created by me does not inherit the former
  helm's `anyCreator` exception.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | Every approved check has a precise truth table, verified API inputs and defined unknown/unavailable behavior. | Documented API evidence plus focused synthetic true/false/unknown cases; actual game checks for boundary facts. |
| AC2 | Approved combination, exclusion and filters-only rules produce the agreed membership; no-filter groups remain unchanged. | Shared matcher regressions covering combinations, empty groups, exclusions and unavailable data. |
| AC3 | Current, selected-alt and account creator checks remain distinct; selected identity is not silently retargeted. | Synthetic differing creators/characters, unavailable/renamed selections; approved real crafted-item checks. |
| AC4 | Both PVP alliance checks follow the current character and compare only the agreed listed IDs; shared and unlisted IDs match neither check. | All listed IDs against each current alliance, shared/unlisted IDs, combinations with patterns and markers, and actual alliance-specific items where available. |
| AC5 | Editor add/edit/remove, parameters, drafts and selection work without losing existing patterns or markers. | Existing editor fixture extended; in-game rendering and visit-scoped undo. |
| AC6 | Conditions survive reload, profile copy, backup/restore and applicable reset/delete paths; malformed data is reported non-destructively. | SavedVariables tests across all profiles/backups; approved backed-up UAT. |
| AC7 | Older supported builds reject the new schema without mutation; migration preserves unrelated data. | Actual older-reader isolated tests before normal saved-data use; real older-schema backup migration UAT. |
| AC8 | Tracking, notifications, AutoCategory and group transfers agree on membership; rule/metadata changes cannot leave stale transfer eligibility. | Consumer parity and active-transfer revalidation tests; approved in-game scenarios. |
| AC9 | No-filter rules issue zero new filter API reads; needed facts are read at most once per item per shared matching pass. | Instrumented isolated API-call counters and existing safe synthetic burst checks. |
| AC10 | The legacy crafted row and code are removed; existing binding assignments, Miscellaneous, Other and unrelated groups remain unchanged. | Transfer/panel/binding regression suites; in-game verification pending. |
| AC12 | Each of the seven daily-writ filters matches only its own craft, across crafting levels and regardless of creator. Each can be included or excluded independently; selecting all seven includes the combined cycle. | Representative positive and negative items for each craft and level, including exclusions for glyphs, food/drink and potions/poisons; combinations with patterns and other craft filters. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Combine filters with patterns and markers. | Match any Include and veto any Exclude, as today. | AGREED by Tim on 2026-11-29. |
| D2 | Current-character, selected-character and account-wide creator choices. | Make scope explicit; use a stable selection where reliable item/roster data permits it. | AGREED by Tim: separate checks and retain unavailable selections visibly in red with an "unavailable" label. Identity, name formatting and context verification remain technical work. |
| D3 | Which items are eligible for the PVP alliance checks. | Match only the recorded alliance-specific IDs, not shared or unlisted IDs. | AGREED by Tim on 2026-11-29; list/context verification remains in the plan. |
| D4 | Replace legacy crafted row now versus retain it while equivalence is demonstrated. | Retain until Tim makes a replacement decision. | Initially deferred; Tim subsequently requested removal of the virtual row and old transfer paths during post-implementation review. |
| D5 | One all-crafts daily-writ check versus craft-specific checks. | Separate checks so individual crafts can be included or excluded. | AGREED by Tim on 2026-11-29: split Daily Writ Items by craft. |
| D6 | Filter Include/Exclude control. | Reuse the existing pattern/marker swap button. | AGREED by Tim on 2026-11-30. |

## Feasibility notes

- [Shared matching](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) currently combines
  Include names/markers with OR, then applies Exclude vetoes.
- The former creator collection compared `GetItemCreatorName` with
  `GetUnitName("player")`; this is prior art for current-character checks, not
  verification of selected-alt/account ownership.
- The removed legacy item list contained static names and an `anyCreator` helm exception.
- [Miscellaneous](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Constants.lua>) is a virtual group with empty
  patterns, not an existing general item-filter implementation to duplicate.
- Consult the [AutoCategory master specification](../FeatureSpecs/AutoCategoryIntegration.md)
  for integration invariants; its dated schema/dependency status is historical.
  Current FCO and schema behavior comes from current source.
- Detailed method/caller and saved-data proposals are in the linked plan.

## Independent spec review

The [independent review](<005 GroupPatternFilters - Specification Review.md>)
records the reviewed revisions, findings and re-reviews, including the focused
review of the scope change.

## Approvals and acceptance

- TODO selection/document preparation: authorized by Tim on 2026-11-29.
- Product discussion agreement: prior behavior agreed; the daily-writ split was
  specified by Tim on 2026-11-29.
- Previous spec approval: Tim, 2026-11-29, for reviewed SHA-256
  `82518E148BFF1B10AEEDDA7699EA520DD1E46230B2BC52B0C74EC3DE0DBE7340`;
  superseded by the daily-writ split.
- Explicit approval of revised spec: Tim, 2026-11-29, for reviewed SHA-256
  `8F817D4DDCC6B601BEB161D6EFC201E18C279AC8716056CB565F38A2ED451D87`;
  superseded by the scope revision.
- Approval of scope revision: Tim, 2026-11-30, for reviewed SHA-256
  `69223A445CAC37DD069AD5A52812A52543BF470818270E98AAA7DF6955419925`.
- Feature accepted by Tim on 2026-12-01: "group pattern filters is done";
  archive, commit and merge authorized. Unperformed in-game checks, including
  migration using an actual older-schema backup, remain pending.

Spec approval does not authorize coding. Plan approval and GO to code are separate.
