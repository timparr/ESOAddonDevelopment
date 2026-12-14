# Group Summaries: feature spec

Status: COMPLETE - accepted by Tim on 2026-12-08; archived feature record
TODO item: D11, Group Summaries; see [completed work](../CompletedWork.md)
Owner: @Tim-P
Updated: 2026-12-05
Implementation record: [Implementation plan](<002 GroupSummaries - Implementation Plan.md>)

## Overview / proposed changelog text

This describes delivered behavior. Publication is a separate process.

- **Compact group summaries.** Choose groups to show as a single header-only
  row on the Item Tracker or as a single value on the Summary Panel.
  For example, show counts for stolen items, items to sell at a vendor, or
  items crafted by the current character.

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Scope and non-goals

- Add a fixed, header-only Item Tracker row for any chosen group.
- Add a fixed, single-cell Summary Panel entry for any chosen
  group.
- This work is separate from the smaller
  [Quieter Panels and Quick Controls](<../QuieterPanelsAndQuickControls/001 QuieterPanelsAndQuickControls - Specification.md>)
  feature set.

## User experience and behavior

In the Items tab, a group can be set to **Heading only** using its existing
grouping control. Its tracker summary shows the group header information
without child item rows.

Creating a new group retains the current defaults: it is Grouped, not Heading
only, and is not automatically added to the Summary Panel.

Heading-only groups appear first, sorted alphabetically by their displayed
names. A subtle divider separates them from the regular tracker entries below;
the background remains the same. The two lists are sorted independently, with
the regular entries retaining their existing sorting behavior.

The Summary Panel shows one cell for the chosen group, with separate bank and
bag counts when Both is selected. A group can use both summary options.

Counts are quantities of individual items, not stack counts or numbers of
distinct item types. Groups can overlap: each group counts its own matching
items independently, including items also counted by other groups.
Bag means the backpack. Bank includes the standard bank, ESO Plus subscriber
bank and craft bag. Both displays the bank and bag counts separately, bank first.

The existing Currency Summary Panel is renamed **Summary Panel**. Its
**Currencies** editor tab becomes **Summary**, with the title **Manage
Summary**. Update user-facing settings labels and documentation accordingly;
retain existing settings, panel positions and behavior.

Group and currency entries with separate locations show bank and bag icons;
account-wide currencies remain unmarked.

The Summary editor has a group dropdown at the bottom and a **Show**
button aligned with the existing Show column. The dropdown offers groups not
already shown. To add a group, the user selects **Bank**, **Bag**, or **Both**
through Show; that choice determines where its count comes from. Existing currencies
keep their rows and Show and Notify controls; there is no currency dropdown or
separate currency configuration UI. Added group rows can be ordered alongside
currencies and capacity entries. Each group row has a
Show choice of **Bank**, **Bag**, **Both**, or **None**, but no Notify control.
A newly added group goes at the bottom of the shown entries and can then be
moved alongside the currencies and capacity entries.
Choosing None removes the group from the panel immediately and moves its row to
the bottom of the editor for the current visit; closing the editor forgets the
unshown group. It can be restored during that visit. Unshown currencies remain
available because their notification settings still matter.

Illustrative layout; exact control placement remains open:

```text
Manage Summary
                                Show          Notify      Order
Gold                            Both          HUD         ^ v
Bag capacity                    Yes           None        ^ v
Stolen items                    Bag           --          ^ v
Items to sell                   Both          --          ^ v

Not shown
Alliance Points                 None          Chat
Crafted items                   None          --

           [Choose group     v] [Show v]

[Select block] [Clear] [Up 1] [Up 5] [Top] [Down 1] [Down 5] [Bottom]
```

In this example, Crafted items is a group set to None during this visit. It
remains available to restore until the editor closes; Alliance Points remains
available afterwards. The group dropdown includes groups not shown, including
any group temporarily set to None; selecting one must not create duplicate
rows.

Otherwise, use the existing behavior for count display and applicable panel
interactions. In the Summary Panel, group summaries behave like existing
currency items except for the differences specified here.
In the Summary Panel, inactive groups follow the same behavior as hidden
groups. For empty, hidden, deleted or renamed groups, apply the existing
currency-item behavior where applicable.

### Summary Panel group identification

Group summaries show an icon and count or counts in one cell, without a short name. Each
group has icon settings configured in the Groups editor. The user can either
let IC choose an icon based on the group's content or select an icon and color
themselves. Automatic selection, updates and defaults follow existing behavior;
switching to automatic retains the manual selection for later. The chosen icon
and color are also used for tracker group headings when manual mode is active.
Existing panel cells show
their full resource name on hover; full group-name identification on hover is
recommended.

Tim wants the icon selection to cover common inventory concepts: scrolls and
writs, materials, maps, stolen items, junk, potions, provisions, gear, crafted
writ items, treasures, fenceable items, launderable items, and quest items.
Tim initially accepted 90 icons, then reviewed an expanded categorized catalog
of 283 unique ESO textures. The [wash-up](<003 GroupSummaries - Post-Implementation Wash-Up.md>)
and [category record](<004 GroupSummaries - Icon Categories.csv>) preserve that
review and the choices made. An earlier offline tint simulation is not an ESO
rendering test; comprehensive in-game tint and small-size legibility checks
remain unrecorded.

For a selected icon, one picker form contains a category menu, a scrollable grid
of available icons, a color selector, and a result box showing the selection at
panel size. All is selected initially; other categories are alphabetical.
Changing the color recolors the whole grid and result box so the user can
compare icons in that color. Opening the picker retains the current icon
selection, allowing a color-only change without choosing the icon again.

The icon and color belong to the group, not its Summary Panel membership:
forgetting an unshown group from the currency editor does not forget these
group settings.

### Groups editor mockup

The existing editor has a searchable group list with Quick Transfer on the
left, and the selected group's name, scrollable Inclusions and Exclusions,
rule-add buttons, and group actions on the right. The icon and color row below
is a proposed placement for the agreed settings; exact controls and layout
remain open. The example group and rule are illustrative.

```text
Manage Groups  [Main Settings] [Tracking] [Summary] [Groups] [AutoCategory] [X]

[Search             ] [x] Transfer enabled [x] Transfer disabled [+ New Group]

Group       Quick Transfer  | Group Name: Example (1 patterns/rules) [pencil]
                            |
Example               On    | Icon
Other group          Off    | You can select an icon that will represent this
                            | group, or IC can select one for you.
                            | [ ] IC chooses an icon based on the group content
                            | [ ] Selected Icon: [open icon and colour picker]
                            |
                            | Inclusions
                            | Any item matching ANY rule below can be included
                            | in this group, unless an exclusion rule applies.
                            | [+] [*example*                    ] [swap] [x]
                            |
                            | Exclusions
                            | Any item matching ANY rule below will not be
                            | included in this group.
                            |   None
                            |
                            | [      scrollable rules area            ]
                            |
                            | [+ Add Pattern] [+ Add FCO Marker] [+ Add Filter]
                            |
                            | [Delete Group] [Hide Group]
```

The FCO button and bottom actions vary with integration state and group type;
for example, built-in groups can show Reset to Default instead of Delete Group.

Alternatives considered for a stolen-items summary, with an illustrative count:

```text
1. Two cells: [stolen icon] Stole  42
2. One cell:  [stolen icon]        42
3. One cell:  [stolen icon] Stn    42
```

Option 1 would require an even number of cells per row in Tim's proposal.
Option 2 is the most compact but depends on the icon being recognizable.
Option 3 keeps one cell and provides a short label to help distinguish groups.
Tim agreed to option 2 with user-selectable icon and color.

## Preservation and compatibility

Preserve existing groups, matching, tracking and panel preferences. Profile
ownership, saved-data representation and downgrade protection require assessment
before implementation.

Per-group icon, color and grouping choices, and the combined Summary Panel
order, must persist while preserving existing behavior. With no manual icon
selection, the current automatic icon behavior is used. See the provisional
plan for an illustrative saved-variable layout and compatibility assessment.

## Acceptance criteria

- A group set to Heading only shows its header without child item rows.
- A newly created group keeps the existing defaults, starts Grouped rather than
  Heading only, and is not automatically added to the Summary Panel.
- Heading-only groups precede the regular entries, are sorted by displayed
  name, and are separated from the independently sorted regular entries by a
  subtle divider without a different background.
- Both summary options can be used by the same group.
- Each summary counts individual items rather than stacks or distinct item
  types. An item matching multiple groups contributes to each group's count.
- Bag counts use the backpack; bank counts include the standard bank, ESO Plus
  subscriber bank and craft bag. Both displays separate bank and bag counts.
- A group can be added from the Summary editor and ordered alongside
  currencies and capacity entries, with Bank, Bag, Both and None Show choices
  and no Notify control.
- When adding a group, the user chooses Bank, Bag or Both through Show; the
  added group uses that selection.
- A newly added group appears at the bottom of the shown entries and can be
  moved alongside currencies and capacity entries.
- Setting an added group to None removes it from the panel and keeps its row
  temporarily available in the editor; closing the editor forgets it. Unshown
  currencies and their notification settings remain available.
- A group summary uses one cell with an icon and count or counts, without a short name;
  in the Groups editor the user can select an icon and color or let IC choose
  an icon based on the group's content. Removing its Summary Panel entry
  preserves those group settings.
- Automatic icon selection, updates and defaults follow existing behavior;
  manually selected icons and colors also appear on tracker group headings.
- In-game testing checks icon tinting and legibility at panel size, including
  the stolen marker, and records the actual results.
- The icon picker displays a scrollable grid recolored by its color selector,
  previews the selected result at panel size, and permits color-only changes
  without reselecting the icon.
- The combined Summary Panel order of shown groups, currencies and capacities
  is preserved across reloads.
- Count display and applicable panel interactions follow existing behavior;
  Summary Panel group summaries otherwise behave like currency items.
- In the Summary Panel, inactive groups follow the same behavior as hidden
  groups.
- Empty, hidden, deleted and renamed groups follow existing currency-item
  behavior where applicable.
- User-facing panel and editor labels use Summary Panel, Summary and Manage
  Summary; existing settings and panel positions are retained.

Acceptance must also verify count locations, updates, lifecycle and
preservation in both offline and in-game tests.

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Tracker header-only row, currency-panel value, or both. | Both. | Tim agreed to both options and to the same group using both on 2026-12-05. |
| D2 | Tracker selection, ordering and visual separation. | Heading only in the existing Items tab control; summaries first with a subtle divider. | Tim requested the tracker setting and independently sorted lists, then asked to record summaries first, alphabetically by displayed name, with a divider and the same background on 2026-12-05. |
| D3 | Summary Panel selection, ordering and removal. | Add groups at the bottom of the Summary editor; order them with other entries. Keep existing currency rows and controls. | Tim proposed a dropdown of groups not already shown and a Show control aligned with the existing Show column. When adding, choose Bank, Bag or Both. Newly added groups go at the bottom and can be moved alongside currencies and capacity entries. Group rows have Bank, Bag, Both and None Show choices but no Notify; None moves a group to the bottom temporarily and closing the editor forgets it. Unshown currencies remain for their notification settings; there is no currency dropdown or separate currency configuration UI (2026-12-05). |
| D4 | Group icon alone, icon plus five characters across two cells, or icon plus three characters in one cell. | One cell with a per-group icon; preserve full-name identification on hover. | Tim agreed to icon-only, configured per group in the Groups editor, with a choice between IC selecting an icon from group content and the user selecting an icon and color. The picker has a scrollable grid recolored by its color selector, a panel-size result preview, and retains the icon for color-only edits. For Q7, Tim said to follow existing behavior (2026-12-05). |
| D5 | Persistence of group icon, color and tracker grouping. | Preserve existing behavior when no manual icon is selected; retain all grouping choices. | Tim specified per-group saved icon and color, with nil using the current system, and persistence of Heading only or Grouped (2026-12-05). Existing Not grouped behavior must also be preserved. Representation and compatibility remain to be assessed. |
| D6 | Persistence of currency-panel ordering. | Preserve the combined order of shown groups, currencies and capacities. | Tim specified that currency-panel ordering must be stored (2026-12-05). Representation and compatibility remain to be assessed. |
| D7 | Count item quantities, stacks or distinct item types; handle overlapping groups and locations. | Count individual items independently per group, using bag and bank locations and existing count display. | Tim agreed that counts are individual items, overlapping groups each count their own items, bank includes the craft bag and ESO Plus bank, and count display remains the same as now (2026-12-05). |
| D8 | Defaults when creating a group. | Keep current group defaults and do not add it to the currency panel automatically. | Tim agreed that new groups remain Grouped rather than Heading only, with existing defaults unchanged and no automatic currency-panel entry (2026-12-05). |
| D9 | Panel visibility, grouping thresholds, profiles, reloads and other applicable interactions. | Retain existing behavior; treat currency-panel group summaries like currency items except where specified otherwise. | Tim said applicable behavior should remain the same as now and group summaries are like currency items (2026-12-05). |
| D10 | Currency-panel behavior for empty, hidden, inactive, deleted or renamed groups. | Follow existing currency-item behavior where applicable; treat inactive groups the same as hidden groups. | Tim said Q4 should follow existing currency behavior and clarified that inactive groups operate the same as hidden groups in the currency panel (2026-12-05). |
| D11 | Name of the panel and editor. | Summary Panel, with a Summary editor tab and Manage Summary title. | Tim agreed to these names and user-facing label and documentation updates, retaining existing settings and panel positions (2026-12-05). |

## Feasibility notes

The [Item Tracker](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemTrackerPanel.lua>) already builds
group headers and totals. The
[Currency Summary Panel](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/CurrencyPanel.lua>) currently
builds entries for currencies and capacity, so group selection and updates
would need investigation. These observations are not an implementation plan.

## Independent spec review

Reviewer: independent `spec-review` agent, 2026-12-05
Reviewed spec SHA-256: `6C552529881610A3FE0B2B784642F29CA28D34A4EE61F18087E377753DB42287`
Reviewed provisional plan SHA-256: `B38D9C4CD0312EEF0E7BF4D8CE8FCD974E7C4F6116FB009BDFBE092292966E95`

The reviewer raised lifecycle clarity and verification examples, alongside
implementation details still to be developed in the provisional plan. The
latter are not by themselves spec defects. The spec author verified that the
specified single combined Both value differs from existing split currencies,
which display separate location values; Tim approved the spec with that
distinction identified. Stale mockup labels and the picker depiction were
corrected after review. Work out the lifecycle mapping and verification in the
implementation plan without changing the approved behavior.

## Approvals and acceptance

- Product discussion agreement: approved by Tim, 2026-12-05
- Explicit spec approval: approved by Tim, 2026-12-05
- Feature acceptance: Tim requested completion, archive and merge on 2026-12-08.
- Evidence and limitations: Tim confirmed the picker drag fix and reviewed the
  icon-size grid. The [wash-up](<003 GroupSummaries - Post-Implementation Wash-Up.md>)
  retains actual results and unperformed checks; this acceptance does not claim
  those checks passed. Actual older-schema backup migration remains required
  for release UAT.

Spec approval does not authorize coding. Plan approval and a separate GO to code
remain required.
