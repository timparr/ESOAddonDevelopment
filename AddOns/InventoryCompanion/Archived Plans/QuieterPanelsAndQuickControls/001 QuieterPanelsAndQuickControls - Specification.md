# Quieter Panels and Quick Controls: feature spec

Status: Accepted and archived 2026-12-03; historical feature specification
Completed TODO items: [F3, F15, F18 and D5](../../../../Tasks/TODO.md)
Owner: @Tim-P
Updated: 2026-12-03
Implementation plan: [002 QuieterPanelsAndQuickControls - Implementation Plan.md](<002 QuieterPanelsAndQuickControls - Implementation Plan.md>) (approved by Tim; independent review complete)

## Overview / proposed changelog text

Draft wording; these changes have not shipped.

- **Show or hide the Currency Summary Panel.** Use a settings toggle instead
  of removing each currency to hide the panel.
- **Manage currencies in their own tab.** Configure currency display and
  notification destinations in the addon's editor rather than a crowded
  settings panel.
- **A more inviting first run.** Initial settings demonstrate useful tracker,
  notification and capacity features without overwhelming new users.
- **Hide all panels together.** Toggle the addon's panels from settings or a
  hotkey, without changing individual choices.

## Current discussion list

The list is in approximate order of implementation ease; the order may change
as details are settled.

| TODO | Name | What it is | How it works |
|---|---|---|---|
| F3 | Currency management tab | Give currencies and capacity resources their own editor tab. | Move resource management out of the crowded settings list into a separate tab alongside the existing editor tabs; support chat and HUD notification choices for both. |
| F15 | Currency panel toggle | Turn the currency panel display on or off. | Add a settings toggle for the whole panel, instead of requiring users to remove every currency to turn it off. Enabled notifications continue independently. |
| F18 | First-run defaults | Show enough to demonstrate useful features without overwhelming new users. | Show bank and bag progress bars; show Motifs and Crafting Recipes in the item panel. Enable HUD and chat notifications for Rare Mats and Harvested Materials, plus chat-only notifications for gold. Show character and bank gold and character Tel Var; hide zero-balance currencies. Hide empty tracker items, default to five visible item rows and improve initial panel positions. Gold currently notifies both chat and HUD; chat-only needs a change. |
| D5 | Global panel visibility | Hide or show panels normally visible outside scenes. | One account-wide **Hide All Panels** toggle in top-level settings, also toggled by a hotkey. Either control can restore hidden panels; individual panel settings stay unchanged. |

Group summaries and the Debug Panel are separate:
[group-summary spec](<../GroupSummaries/001 GroupSummaries - Specification.md>)
and [Debug Panel spec](<../../Current Plans/DebugPanel/001 DebugPanel - Specification.md>).
C1 and F8 are not part of this feature set.

Follow the [feature development process](../../../../Processes/FeatureDevelopment.md).

## Scope and non-goals

- **F3:** a dedicated currency management tab in the existing editor, including
  independent chat and HUD notification choices for currencies and capacity.
- **F15:** one settings toggle for the Currency Summary Panel.
- **F18:** first-run defaults for genuinely new installations, demonstrating
  selected groups, notifications and bag/bank progress bars, plus improved
  initial panel positions.
- **D5:** one Hide All Panels toggle, controlled from top-level settings and
  a hotkey; no panel right-click action.
- Do not add tracker toolbar shortcuts, startup collapse, a Debug Panel or group
  summaries as part of this feature set.
- Do not change group matching, banking transfers or AutoCategory ordering.
  Diagnostic warnings must not be muted by first-run notification choices.

## User experience and behavior

### F3: Currency management tab

Add a separate currency tab alongside the existing item, group and AutoCategory
editor tabs, with navigation from the other editor panels. Currency management
should no longer be squeezed into the settings panel. Retain the existing
currency and capacity management capabilities except for the agreed Show None
change and removal of Reset Panel. The settings panel
retains only the currency panel's show
toggle, show-empty toggle and grid-columns slider, plus a Currencies
button in the navigation strip next to Tracking. The strip has a
**Manage** subheading; its buttons omit "Manage" from their labels.

For each currency or capacity resource, users can choose notifications to chat,
HUD, both or neither. These choices are independent of whether the resource is
shown in the currency panel. For existing settings, initialize both destination
choices from the existing effective Notify value: enabled means both, disabled
means neither. This preserves current behavior. Genuinely new installations
instead receive the first-run choices in F18.

For a combined bag/bank capacity transfer notification, deliver the message to
each destination enabled for either affected resource. If both resources enable
the same destination, deliver one combined message there, not a duplicate.

Do not treat currencies as tracked items: showing a currency controls the
Currency Summary Panel, not the Item Tracker. The new tab uses the selected
settings profile, consistent with the existing currency settings.
For a currency stored account-wide rather than split between character and
bank, clicking Show toggles it directly between lit and dark; it does not open
character/bank location options.

Remove the existing Reset Panel action. Provide **Undo changes** like the other
editor tabs, restoring the currency tab's changes to their state when the tab
was opened.

#### Currency tab mockup

The tab combines the item editor's Show and Notify options with AutoCategory's
movement controls. Recreate the Items Tracker's look and feel for the Show and
Notify values: use its text-style row cells and separate column labels, not
raised default buttons. These cells remain clickable and open the same option
popovers. Per-row and bulk ordering controls use the flat editor button style
described below. When the tab opens, currencies and capacity resources with Show set
to None are grouped at the bottom under Not shown. Show None is the only reason
a resource belongs in that group; its balance, notification choices and panel
visibility do not place it there.

Changing Show takes effect immediately in the currency panel, but the editor row
stays in place for the current visit. A row set to None dims immediately, has
no ordering arrows and can still notify. If it is still in the shown group,
replace its arrows with a **[-]** button that moves it to Not shown immediately.
If a row in Not shown is turned back on, offer a **[+]** button to move it to
the shown group immediately. These buttons move the row without changing its
Show or Notify choices. Otherwise regroup the rows the next time the tab opens;
group headings can therefore temporarily differ from current Show choices while
editing. Values below are examples.

```text
Manage Currencies
[Main Settings] [Tracking] [Currencies*] [Groups] [AutoCategory]  [X]
--------------------------------------------------------------------
                                                     [Undo changes]

                         Show                 Notify
Gold                     Character + Bank     Chat         [^] [v]
Tel Var                  Character            None         [^] [v]
Backpack Space           Yes                  Both         [^] [v]
Bank Space               Yes                  None         [^] [v]

--- Not shown ------------------------------------------------------
Alliance Points          None                 Chat
Writ Vouchers            None                 None

Click a shown resource to select it. Shift-click toggles additional selections.
[Select block] [Clear] [Up 1] [Up 5] [Top] [Down 1] [Down 5] [Bottom]
```

Clicking Show or Notify opens options like the item editor. Movement applies
to shown resources; notifications are independent of display. Tooltips for
the temporary **[-]** and **[+]** buttons identify the destination group.

#### Editor button appearance revision

Remove the Resource column heading from the currency editor, retaining its
Show and Notify headings. Add visible guidance that clicking selects a shown
resource and Shift-click toggles additional selections; keep the existing
selection and ordering behavior. The guidance must not overlap the list or
movement toolbar.

Use the bank item-transfer tile's flat background and hover/pressed feedback
as the visual reference for ordinary action buttons in all four editor tabs,
including the top navigation, Main Settings, Undo, and per-row and bulk
ordering buttons. The current tab looks distinct from both enabled actions and
other disabled actions; enabled actions remain identifiable and clickable.
Preserve actions,
availability, tooltips and layout usability. Checkboxes, close icons, and
the clickable Show/Notify values retain their existing styles, as do other
specialized icon and selector controls.

This revision supersedes D11 only for ordering button appearance. In-game
inspection is required to assess the actual rendering, interaction states and
readability.

### F15: Currency Summary Panel toggle

Provide a toggle in the settings panel to turn the whole currency panel feature
off or on. Users should not have to remove their selected currencies to hide it.
Preserve the selections so they are available when the feature is turned back
on. Like the item tracker toggle, it follows the selected settings profile:
account-wide unless Use Character Settings is enabled.

Turning it off stops panel display and panel-specific listener demand, but
notifications remain active when enabled. Remove registrations only when they
have no remaining consumers: notifications, standalone progress bars and other
enabled features may still need shared listeners. Turning the panel back on
restores its selected settings and listener demand without changing those
independent features. Assess listener ownership and cleanup against the
[ESOUI release-review criteria](../../../../Processes/Templates/ReleaseReview.md).

### Settings UI mockup

Proposed placement of both toggles (`[x]` means on):

```text
+------------------------------------------------------------------------+
| Inventory Companion                                                    |
|                                                                        |
| Account-wide Settings                                                  |
|   [ ] Hide All Panels                                                  |
|   Item Transfer Delay (ms)  [------|-----]                             |
|   [x] Enable Partial Guild Bank Withdrawals                            |
|   [x] Auto-Merge Chest Stacks                                          |
|                                                                        |
|   [ ] Use Character Settings                                           |
|   Copy From  [Select profile          v] [Copy]                        |
|                                                                        |
| Panels                                                                 |
|   Manage                                                               |
|   [Tracking] [Currencies] [Groups] [AutoCategory]                      |
|                                                                        |
|   > Item Tracker Panel                                                 |
|   v Currency Summary Panel                                             |
|     [x] Show Currency Summary Panel                                    |
|     [x] Show Empty Currencies                                          |
|     Grid Columns  [---|-----]                                          |
|   > Standalone Progress Bars                                           |
|                                                                        |
| Integrations                                                           |
|   > AutoCategory                                                       |
|   > FCO ItemSaver                                                      |
|   > TTC (planned)                                                      |
|                                                                        |
|   > Debugging                                                          |
+------------------------------------------------------------------------+
```

Tim specified the currency controls that remain in settings and the navigation
button's placement; the currency tab mockup is above.

### Existing editor panel headers

The existing editor panels gain the Currencies button. `*` marks the active,
disabled button; the AutoCategory button remains conditional on its existing
availability rules.

```text
Manage Tracking
[Main Settings] [Tracking*] [Currencies] [Groups] [AutoCategory]  [X]
--------------------------------------------------------------------

Manage Groups
[Main Settings] [Tracking] [Currencies] [Groups*] [AutoCategory]  [X]
--------------------------------------------------------------------

Manage AutoCategory
[Main Settings] [Tracking] [Currencies] [Groups] [AutoCategory*]  [X]
--------------------------------------------------------------------
```

### F18: First-run defaults

The aim is to show enough useful behavior for a new user to discover what the
addon can do without overloading them. Tim's proposed first-run choices are:

- Show bag and bank progress bars.
- Show Motifs and Crafting Recipes in the item tracker, without notifications.
- Enable both HUD and chat notifications for Rare Mats and Harvested Materials,
  without showing them in the item tracker.
- Enable chat-only notifications for gold.
- Show gold for the character and bank in the currency panel. Hide a currency
  row when all its selected locations have a zero balance.
- Show Tel Var for the character only.
- Default the maximum visible item rows to five.
- Hide empty tracker items.
- Do not show or notify for the other ordinary built-in groups by default.

Gold's current notification mechanism sends to both chat and HUD, so chat-only
requires a change. Improve initial panel positions so they do not start on top
of each other. Tim's current
in-game arrangement is a candidate for the initial positions. The account-wide
DEV SavedVariables file, last written on 2026-12-01 at 23:16 local time,
contains these normal-scene offsets:

| Panel | X | Y |
|---|---:|---:|
| Item Tracker | 257 | 67 |
| Currency Summary | 261 | 0 |
| Bank progress bar | 244 | 1050 |
| Bag progress bar | 0 | 1054 |

These are top-left offsets from the UI root. Tim accepted the last saved
positions as a reasonable starting layout without measuring them against the
current in-memory layout. No separate small-screen behavior is required.

These are **first-run** choices, not a reset or a change to existing users'
settings. Creating or switching profiles in an existing installation must not
be treated as a fresh installation merely to apply these defaults.

### D5: Global panel visibility

Add a **Hide All Panels** toggle in the top-level settings UI. The hotkey
toggles the same setting. Both remain available to restore panels when they
are all hidden; no right-click menu action is added.

Coverage is the Item Tracker, Currency Summary Panel and standalone progress
bars. While the toggle is on, those panels remain hidden in all contexts,
including scenes and settings previews. Panels shown only inside a scene are
not covered.

Hiding and restoring must not overwrite individual panel settings or positions:
restoration respects each panel's own enabled state. The toggle is stored
account-wide and persists across reloads, character changes and profile switches.
Individual panel settings remain profile-specific.

## Preservation and compatibility

- Preserve existing users' effective display and notification choices, selected
  currencies, panel positions and profile data. First-run changes must not
  silently apply to existing installations.
- Preserve the currency selection when F15 is off and individual panel choices
  when D5 hides panels.
- Assess how a genuinely new installation is identified without treating
  malformed or existing saved data as new. Do not silently reset saved data.
- Assess any new saved fields, profile ownership, schema migration and
  downgrade protection in the implementation plan. If the schema changes,
  follow the actual older-schema backup migration UAT safeguards.

## Acceptance criteria

These criteria describe the approved behavior. Actual verification and
limitations are recorded in the implementation plan and wash-up; migration
from an actual older-schema backup remains pending release UAT.

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | F15 follows the selected settings profile and hides and restores the currency panel without losing selections; enabled notifications continue, disabled panel work does not retain listeners, and other consumers keep shared listeners. | Offline profile, settings, notification and listener-transition tests; in-game disable/restore. |
| AC2 | A genuinely new installation receives the agreed F18 display and notification choices, including gold for the character and bank, character-only Tel Var, hidden zero-balance currencies, the selected groups, both destinations for the two material groups, chat-only gold notifications, hidden empty items and a five-row maximum. Other ordinary built-in groups do not show or notify by default. | Offline first-run/default tests and approved in-game first-run verification. |
| AC3 | Existing installations retain their effective settings and positions; a profile switch does not apply first-run defaults. | Offline existing-profile and profile-switch tests; approved in-game checks. |
| AC4 | The D5 setting and hotkey control the same global toggle; either can restore hidden panels. | Offline callback/visibility tests and in-game checks. |
| AC5 | Global hide keeps the tracker, currency panel and standalone progress bars hidden in all contexts; restoring preserves individual panel choices and positions. The account-wide toggle persists across reloads, character changes and profile switches. | Offline visibility and profile tests, including scene and preview contexts, and in-game checks. |
| AC6 | Saved-data changes, if any, preserve unrelated data and meet the project's schema and downgrade-safety requirements. | Offline migration/downgrade tests and actual older-backup migration UAT if required. |
| AC7 | On first run, panels use the recorded initial positions; existing users' saved positions are unchanged. | Offline layout tests and approved in-game first-run verification. |
| AC8 | The currency management tab is reachable from the editor, retains existing currency and capacity management capabilities except for the agreed Show None change and removal of Reset Panel, and lets each currency and capacity resource notify chat, HUD, both or neither independently of display. Existing enabled notifications continue to reach both destinations; disabled notifications remain off. A combined capacity transfer message reaches the union of the affected resources' enabled destinations, without duplicate messages per destination. Undo changes restores the tab's opening state. On opening the tab, currencies and capacity resources are grouped under Not shown only when configured Show None. Changing Show updates display immediately without moving the editor row during the visit; Show None dims the row and removes its ordering arrows without disabling notifications. A temporary [-] or [+] moves an out-of-group row to its matching group without changing preferences; reopening also regroups it. Balance, notification and panel visibility do not determine the group. Show/Notify use the Items Tracker's text-style cells and column labels; the Resource heading is absent and Shift-click selection guidance is visible. | Offline editor, profile and notification tests; approved in-game navigation, destination and appearance checks. |
| AC9 | Ordinary action and navigation buttons across all four editor tabs use the flat bank-transfer-inspired style, including row and bulk ordering buttons. Hover and pressed feedback are visible; the current tab is distinguishable from enabled buttons and other disabled actions. Button actions and tooltips still work. Currency selection guidance does not overlap the list or movement toolbar. Checkboxes, close icons, Show/Notify cells and other specialized icon and selector controls retain their existing appearance and behavior. | Focused offline UI structure/behavior checks and approved in-game checks across all four tabs. |

### Delivered wash-up changes

The Tracking tab uses single-choice Show In and Notify menus and a separate
Grouping column. AutoCategory uses clearer Include/Exclude wording. The Groups
editor has clearer inclusion and exclusion guidance, readable empty states and
Quick Transfer column headings; the Quick Transfer heading itself provides the
tooltip. The bank panel is named Quick Transfers without changing saved
identifiers or transfer behavior. See the
[wash-up](<003 QuieterPanelsAndQuickControls - Post-Implementation Wash-up.md>)
for decisions and evidence.

## Options and product decisions

| ID | Decision or open choice | Status |
|---|---|---|
| D1 | F15 uses a settings toggle for the currency panel instead of removing its currencies. | Tim specified the toggle, clarified that enabled notifications continue while it is off, and chose the same selected-profile ownership as the item tracker toggle on 2026-12-02. |
| D2 | F18 demonstrates selected bars, groups and notifications and improves panel positions on first run only. | Tim confirmed hiding empty items and improved initial positions on 2026-12-02, accepted the last saved account-wide DEV positions as a starting layout without measuring them, and said no separate small-screen behavior is needed. |
| D3 | D5 uses one toggle exposed in top-level settings and through a hotkey. | Tim specified the tracker, currency panel and standalone progress bars as the coverage and confirmed they stay hidden in all contexts. On 2026-12-02, he chose account-wide storage and removed the proposed right-click action. |
| D4 | Group summaries and the Debug Panel are separate features. | Tim requested separate specs on 2026-12-01. |
| D5 | F18 currency-panel contents. | Tim chose character and bank gold, character-only Tel Var, and hiding zero balances on 2026-12-02. |
| D6 | Put currencies in the item list, or give currency management its own editor tab. | Tim requested the separate tab, specified its navigation button next to Tracking under a Manage subheading, and retained only the show, show-empty and grid-columns controls in the currency settings section on 2026-12-02. He subsequently agreed the tab mockup and its row behavior. |
| D7 | Currency and capacity notification destinations. | Tim chose independent chat and HUD options for both, initialized from the existing effective Notify setting to preserve behavior on 2026-12-02. |
| D8 | Regroup currency rows immediately when Show changes, or keep rows stable during editing. | Tim chose to keep rows in place during the current visit and regroup on the next tab opening on 2026-12-02. Temporary [-]/[+] buttons also let users move out-of-group rows immediately. |
| D9 | Keep Reset Panel or use the existing editor undo pattern. | Tim chose to remove Reset Panel and add Undo changes on 2026-12-02. |
| D10 | Combined capacity-transfer notification destinations. | Tim chose to honor both affected resources' destination choices on 2026-12-02. |
| D11 | Currency editor Show/Notify and ordering-control appearance. | Tim clarified on 2026-12-02 that the general design should reuse the Items Tracker look and feel for Show/Notify and AutoCategory's look and feel for ordering; the currency controls should not use raised default-button styling for Show/Notify. |
| D12 | Revise the currency heading and selection guidance, and use flat action buttons across the editor tabs. | Tim requested the bank-transfer appearance on 2026-12-02 and agreed that ordinary actions and tab buttons are in scope while specialized controls retain their appearance. The selected tab must be distinct from disabled actions. This supersedes D11's ordering-button appearance only. The revised spec passed focused independent review and Tim approved it on 2026-12-02. |

## Feasibility notes

The tracker already exposes a maximum-visible-rows setting and built-in group
display/notification preferences. Currency notifications currently send to
both chat and HUD. The currency panel currently hides when it has no visible
entries; a dedicated master setting is a separate behavior.

Existing profiles may inherit built-in defaults rather than store explicit
values. First-run changes must therefore avoid altering their effective choices;
the approach needs investigation, not an assumed migration.

The linked implementation plan has been revised for the dedicated tab; its
independent review findings have been resolved.

## Independent spec review

Reviewer: Independent spec-review agent.
Initially reviewed working-tree spec SHA-256:
`E9A4FE73A4A632E2A8DB7C91E9237603B7FCCE19E159C001F25A5DD8CD0E28F3`.
Code baseline: `main` at `911d553c`.

- **Resolved:** Tim chose selected-profile ownership for F15, matching the
  item tracker toggle.
- **Resolved:** The reviewer asked about the independent display and
  notification flags for the four selected F18 groups. Tim confirmed the
  existing wording was clear: Motifs and Crafting Recipes show without
  notifications; Rare Mats and Harvested Materials notify without showing.
- No confirmed defects or optional suggestions were reported in the initial review.

Focused independent re-review of the revised F15 and F18 decisions reviewed
spec SHA-256
`A2E41B70CA8C25A0B25298E8539B47EAA4796873EE665504C6E75B903943119F`.
The reviewer found the decisions consistent, but noted that the review record
still referred only to the initial revision and said the resolved decisions
were pending. This record was corrected; the hashes identify the reviewed
revisions before recording their results.

Independent re-review of the expanded spec reviewed SHA-256
`93B6328844DAEE1F9EB5E0BF5A741D6AACDC9618DBA4879FA0CBB018587B8B65`
against `main` at `911d553c`. The reviewer found:

- **Resolved:** Tim chose Show None as the criterion for Not shown, with rows
  staying in place during the current visit and regrouping on the next opening.
  The former shown-with-no-locations state no longer appears as shown.
- **Resolved:** Tim chose to remove Reset Panel and use Undo changes like the
  other editor tabs.
- The reviewer noted that the tab layout was open at review time; Tim
  subsequently agreed the mockup and row behavior. F15, F18, D5 and the legacy
  notification mapping were otherwise consistent.

Further source inspection identified that combined bag/bank capacity transfer
messages need a destination rule when the two resources differ. Tim chose to
honor both affected resources' choices. Re-review the affected changes.

Focused independent re-review of those revisions reviewed SHA-256
`32EA120C7520E78F7C36FDEF2CB55C5ED23DFEC083B7EC0CE9349A86E494A2BB`
against `main` at `911d553c`. The reviewer found the currency grouping,
account-wide Show toggle, undo and notification decisions consistent, but
identified an unspecified capacity-row grouping decision. Tim confirmed capacity
rows behave the same as currency rows.

Focused re-review of that correction reviewed SHA-256
`BB0DEBE52AC998BCFFF2DB32646B467CD6AEEDE6FFE3B48A634CF43E27188393`.
The independent reviewer found no material inconsistency in the correction.

Focused review of the D11 Show/Notify and ordering appearance decision reviewed
the spec revision containing the D11/mockup/AC8 updates, SHA-256
`7F9560F521FFC4314389B1167ECC76B6C16DAE2D7A5F2DD3E0000BAEC8C6D6FA`,
before this review result and the final authorization status were recorded,
alongside the corresponding T7 plan change. Reviewer: independent
`currency-style-review` explore agent, 2026-12-02. It compared the revised
mockup and acceptance criterion with the Items Tracker, AutoCategory and
currency editor sources and found no actionable defects or ambiguities.

## Approvals and acceptance

- Document drafting was authorized for an earlier bundle on 2026-11-28.
  The current four-feature scope and decisions above were discussed on
  2026-12-01 and 2026-12-02; the latest correction passed focused independent review.
- Explicit spec approval: Tim approved on 2026-12-02; approved working-tree
  SHA-256 before recording approval:
  `1302799D77432B49ACEDB99EA7718C129F633C0048916A8C50489F5993BD2C32`.
- D11 decision and focused implementation authorization: Tim clarified the
  shared look-and-feel rule and asked to record and fix it on 2026-12-02; the
  revised spec received focused independent review before implementation.
- Feature acceptance and closeout: Tim requested "restore them please and then
  close out this work" on 2026-12-03 after the in-game results. A8, migration
  from an actual older-schema SavedVariables backup, remains pending release
  UAT; it does not block feature acceptance.
- Tim reported A1-A7 and A9-A11 passed. A8, migration using an actual
  older-schema backup, remains pending release UAT. See the
  [wash-up](<003 QuieterPanelsAndQuickControls - Post-Implementation Wash-up.md>)
  and [implementation plan](<002 QuieterPanelsAndQuickControls - Implementation Plan.md>)
  for offline results and limitations.

Spec approval alone does not authorize coding. Tim has also approved the plan
and given a separate GO to code conditional on completing its independent review.
