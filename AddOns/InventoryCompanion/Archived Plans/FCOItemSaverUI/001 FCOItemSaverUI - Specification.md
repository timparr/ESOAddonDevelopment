# FCO ItemSaver UI: feature spec

Status: ACCEPTED; archived at Tim's request, 2026-11-28.
TODO item: User-initiated work; no matching numbered item found in the [master TODO](../../../../Tasks/TODO.md)\
Owner: PENDING\
Updated: 2026-11-28
Implementation record: [Completed plan](<002 FCOItemSaverUI - Implementation Plan.md>)

## Overview / proposed changelog text

Additional to the existing FCO ItemSaver changelog text:

Once integration is turned on, you can add FCO ItemSaver markers to rules in
existing InventoryCompanion groups using Manage Groups. For example, you can add **Gear 1**
and **Gear 2** markers to your **Don't sell** group, or add your custom
**Writs that cost too much to craft** marker as an exclude to your **Writs**
group.

You can then use these groups together with the InventoryCompanion Item Tracking
Panel, the notification system and AutoCategory (if you also integrate with
that addon).

This is draft wording, not a claim that the feature has shipped.

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Scope and non-goals

- In scope: adding FCO marker matching to custom and built-in groups in Manage
  Groups, using the existing built-in override model.
- In scope: when FCO is turned off, remove the complete override for a built-in
  group with marker conditions so the built-in group returns to its defaults,
  without deleting its AutoCategory priority/display positions.
- Out of scope: configuring or repairing inactive groups in the group editor.
  Inactive groups are not available there; AutoCategory priority/display
  settings are the exception.
- Out of scope: adding rules to the special Miscellaneous catch-all group.
- Out of scope: cleanup of how blank pattern rows are saved.

## User experience and behavior

Extend Manage Groups rather than adding a new tab:

- Add an **Add FCO Marker** button and a marker selector.
- Display markers alongside patterns, with the same include/exclude toggle and
  delete controls.
- Show includes above exclusions. Within each section, show patterns first,
  retaining their existing case-sensitive text order, followed by markers in
  alphabetical name order.
- Preserve the existing matching semantics: any include can match; any
  matching exclusion removes the item from the group.
- When FCO integration is suspended, or enabled but FCO is unavailable,
  **Add FCO Marker** is visible but disabled. When integration is off, the
  button is hidden.

```text
Manage Groups
+------------------------+------------------------------------------+
| Groups                 | Group Name: My group                 [edit]|
|                        |                                          |
| > My group             | Any Include can match; an Exclude removes|
|   Other group          | the item from this group.                |
|                        |                                          |
|                        | [Include]  Pattern: *map*       [swap] [x]|
|                        | [Include]  FCO: Deconstruct     [swap] [x]|
|                        | ---------------- Exclusions ------------ |
|                        | [Exclude]  FCO: Sell to vendor  [swap] [x]|
|                        |                                          |
|                        | [+ Add Pattern]  [+ Add FCO Marker]       |
|                        |                                          |
| [+ New Group]          | [Hide Group]  [Delete Group]             |
+------------------------+------------------------------------------+
```

The Include, Exclude and swap labels represent the existing icons.

### Marker selector

The preferred design is a dropdown showing each marker's icon and name, both
in the list and in the selected value:

```text
+ Add FCO Marker

[ Select a marker              v ]
+--------------------------------+
| [icon] Deconstruct             |
| [icon] Sell to vendor          |
| [icon] Sell at guild store     |
+--------------------------------+
```

Once selected, show the same icon and name in the group's rule list. Adapt
this design to what is possible when implementing it, including how FCO marker
names and icons are obtained and rendered.

Clicking **Add FCO Marker** creates a temporary row showing a question mark
icon and **Select a marker**. The row is not saved until a marker is selected;
no placeholder marker ID is stored. The selector offers enabled, available
markers. An unselected row is discarded when leaving the group or editor.
Until then, it behaves like a normal row, including surviving editor redraws
and allowing its include/exclude side to be changed or the row to be deleted.
Once a valid marker is selected and saved, the dropdown no longer offers the
placeholder, only other valid markers. Valid markers remain selectable even
when already present elsewhere in the group. Selecting one moves it to the
selected row's include/exclude side instead of adding a duplicate. If an
existing row is changed from marker A to marker B, A is replaced and B is moved
from its previous position.

If saved data already has the same marker on both sides, show both rows without
changing them when the editor opens. The user can remove or move a row. The
exclusion takes precedence for items with that marker.

Deleting the last marker removes the group's marker conditions. The group and
any patterns remain.

For a built-in group, **Reset to Default** also removes marker-condition
overrides, alongside the existing name and pattern overrides. Display settings
remain unchanged.

## Preservation and compatibility

- Preserve existing pattern editing and matching behavior.
- Preserve other group rules and profile data when changing marker conditions.
- FCO ItemSaver is an external dependency. When it is unavailable, marker
  selection behaves as when integration is suspended.
- The existing framework already supports marker conditions. Any changes to
  saved-data representation, migration or downgrade protection must be
  assessed in the implementation plan.
- Turning FCO off removes the complete saved override for a built-in group
  with marker conditions, rather than marking the built-in group deleted.
  Its AutoCategory priority/display positions are retained; its participation
  setting returns to its default with the rest of the override.

## Acceptance criteria

These are draft criteria; open questions may require additional criteria.

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | In Manage Groups, a custom or built-in group can have an FCO marker added alongside its patterns. The special Miscellaneous catch-all remains non-editable for rules. | In-game: add a marker to each group type and inspect Miscellaneous. |
| AC2 | Clicking **Add FCO Marker** shows a temporary question-mark row with **Select a marker**; no placeholder marker ID is saved before selection. | In-game: inspect the row; offline: verify saved state before selection. |
| AC3 | A selected marker is shown with its name and icon, subject to the feasible presentation established during implementation. | In-game: inspect the selector and rule row. |
| AC4 | A marker can be moved between include and exclude and deleted using controls consistent with pattern rows. | In-game: toggle and delete a marker; offline: verify the resulting conditions. |
| AC5 | An include pattern or marker can include an item, and a matching pattern or marker exclusion removes it from the group. | Both: focused matching tests and in-game observations. |
| AC6 | Inactive groups are not configurable in Manage Groups; their AutoCategory priority/display entries remain the exception. | In-game: check an inactive group and AutoCategory settings. |
| AC7 | Editing marker conditions preserves existing patterns and unrelated group/profile data. | Offline: compare saved data before and after edits; in-game: verify the group. |
| AC8 | When FCO integration is suspended, or enabled but FCO is unavailable, **Add FCO Marker** is visible but disabled. When integration is off, it is hidden, including when FCO is unavailable. | In-game: inspect the button in each integration state, including unavailable FCO. |
| AC9 | The marker selector offers enabled, available markers and not disabled markers. | In-game: compare the selector with FCO marker settings. |
| AC10 | Leaving the group or editor discards an unselected marker row without saving a condition. After selection, the dropdown no longer offers the placeholder and offers only other valid markers. | In-game: leave an unselected row and reopen the group, then select and reopen a marker dropdown; offline: verify saved state. |
| AC11 | Deleting the last marker removes the marker conditions while retaining the group and any patterns. | In-game: delete the last marker and inspect the group; offline: verify the saved group and patterns remain without marker conditions. |
| AC12 | Resetting a built-in group to default removes its marker-condition, name and pattern overrides while preserving its display settings. | Both: reset a built-in group with overrides and verify the resulting group and saved data. |
| AC13 | Selecting a valid marker already present in the group moves it to the selected row's include/exclude side, leaving no duplicate on either side. Changing an existing row from A to B replaces A and moves any existing B. | Both: select an existing marker from each side, including when replacing another marker, and verify the displayed rows and saved conditions. |
| AC14 | Includes appear above exclusions; within each section, patterns appear first in their existing case-sensitive text order, followed by markers in alphabetical name order. | In-game: inspect a group with multiple patterns and markers on both sides; offline: verify the ordering. |
| AC15 | Turning FCO off removes the complete override for a built-in group with marker conditions, and the built-in group is available with its defaults. | Offline: verify affected profiles and retained backups; in-game: turn off FCO and inspect the built-in group. |
| AC16 | Migration from the current LIVE SavedVariables schema succeeds and preserves the user's existing data. | Both: offline migration tests and approved in-game UAT using an actual pre-spike LIVE-schema backup restored into DEV, with the required backup, logout, restore, verification and recovery safeguards. |
| AC17 | An unselected marker row survives editor redraws while the user remains in the group and supports the normal toggle and delete actions without being saved. | Both: redraw, toggle and delete an unselected row and verify saved conditions remain unchanged. |
| AC18 | If saved data has the same marker in include and exclude, opening the editor displays both without changing them; the user can remove or move a row. An item with that marker is excluded from the group. | Both: load a synthetic rule with the marker on both sides, inspect and edit the rows, and verify exclusion precedence and saved-data preservation on open. |
| AC19 | Turning FCO off preserves a restored built-in group's AutoCategory priority/display positions rather than treating the group as deleted. Its participation setting returns to the default. | Offline: verify affected profiles, backups and shared assignment cleanup; in-game: inspect the group's AutoCategory positions after Turn Off. |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Agreed decision and evidence |
|---|---|---|---|
| D1 | Extend Manage Groups or create a separate tab. | Extend Manage Groups. | Extend the existing group editor, as discussed. |
| D2 | Show marker names alone, separate icon previews, or icons and names in the dropdown. | Icons and names in the dropdown and selected value. | Preferred design; adapt to what is possible during implementation. |
| D3 | Persist a placeholder ID or keep an unselected row temporary. | Temporary row; save only on selection. | No placeholder marker ID is stored, as discussed. |
| D4 | Make inactive groups editable or leave them unavailable in the group editor. | Leave them unavailable. | Configuration or repair of inactive groups is out of scope, as discussed. |
| D5 | Offer all markers or only enabled, available markers. | Enabled, available markers. | Enabled, available markers, as discussed; marker selection is disabled when FCO is unavailable. |
| D6 | Retain or discard an unselected row on leaving; retain or remove the placeholder after selection. | Discard the row and remove the placeholder after selection. | Discard an unselected row; save on selection and offer only other valid markers afterward, as discussed. |
| D7 | Keep empty marker conditions or remove them after deleting the last marker. | Remove them. | Remove the marker conditions, retaining the group and any patterns, as discussed. |
| D8 | Treat unavailable FCO as suspended or hide the marker button. | Treat it as suspended. | The marker button is visible but disabled when FCO is unavailable, as discussed. |
| D9 | Limit marker rules to custom groups or also allow built-in groups. | Allow both, using the existing built-in override model. | Both custom and built-in groups, as discussed; Miscellaneous remains a special catch-all. |
| D10 | Keep or remove marker-condition overrides when resetting a built-in group. | Remove them with the other rule overrides. | Reset removes marker-condition overrides as well as name and pattern overrides, preserving display settings. |
| D11 | Prevent selecting an existing marker or move it when selected again. | Allow selection and move the marker. | Selecting an existing marker moves it to the selected row's side rather than duplicating it; replacing A with existing B removes A and moves B, as discussed. |
| D12 | Mix patterns and markers or order them separately within each side. | Patterns first, then markers by name. | Patterns retain their existing order; markers follow in alphabetical name order within includes and exclusions. |
| D13 | Tombstone a marker-dependent built-in group on FCO Turn Off or remove its override. | Remove the complete override and restore the built-in defaults. | Remove the override completely, as discussed. |
| D14 | Discard an unselected marker row on editor redraw or keep it as a normal row. | Keep it until selection, deletion or departure from the group/editor. | It behaves like a real row except it is not saved until selection, as discussed. |
| D15 | Change a saved cross-side duplicate on opening the editor or show both rows. | Show both without changing saved data. | Both rows remain visible so the user can fix the rule; the exclusion takes precedence for marked items. |
| D16 | Remove or retain AutoCategory priority/display positions when Turn Off restores a built-in group. | Retain them; the group still exists. | Retain its positions, as discussed; the complete group override is still removed. |

## Feasibility notes

The [FCO framework](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/FCOItemSaver.lua>) and
[group database](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemDatabase.lua>) support marker
conditions; the [group editor](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/EditPanelGroupsTab.lua>)
now edits markers alongside patterns. Marker names, icons and dropdown rendering
were corrected and accepted in game. See the
[implementation record](<002 FCOItemSaverUI - Implementation Plan.md>).

A custom group is stored in the profile's `trackedRules`. Its
`markerConditions` contains separate `include` and `exclude` arrays of numeric
FCO marker IDs. For example:

```lua
trackedRules = {
    ["my_group"] = {
        displayName = "My group",
        patterns = { "*map*" },
        markerConditions = {
            include = { 9 },
            exclude = { 5 },
        },
        display = {
            show = true, notify = false, bank = false, group = true,
            isExpanded = true, isHidden = false,
        },
        autoCategoryEnabled = true,
    },
}
```

In this example, a name matching `*map*` **or** marker `9` includes an item;
marker `5` excludes it. The numbers are example FCO marker IDs. Multiple
markers can be stored in either array. Both arrays are present, including when
one is empty, as in a marker-only group:

```lua
patterns = {},
markerConditions = {
    include = { 9 },
    exclude = {},
},
```

## Independent spec review

Reviewer: independent `spec-review` agent\
Reviewed spec SHA-256: `9FB0C66E5985833F77F2BAFEA673A5D50F906A146E138E828021B7A568828362`

The subsequent Turn Off AutoCategory correction was discussed and approved by
Tim, who waived another review of that correction.

## Approvals and acceptance

- Product discussion agreement: Tim, 2026-11-26
- Explicit spec approval: Tim, 2026-11-26
- Feature acceptance: Tim, 2026-11-26; closeout/archive and commit authorized 2026-11-28.
- Actual acceptance evidence and disclosed limitations:
  [retained findings and results](<003 FCOItemSaverUI - Post-Implementation Findings.md>).
  Normal F16 crafting/banking observation remains separate, not an editor blocker.

Spec approval does not authorize coding. Record plan approval and GO to code in
the implementation plan.
