# Quieter Panels and Quick Controls: post-implementation wash-up

Status: Completed; feature accepted 2026-12-03. Actual older-schema migration remains release UAT.
Date: 2026-12-02
Spec: [001 QuieterPanelsAndQuickControls - Specification.md](<001 QuieterPanelsAndQuickControls - Specification.md>)
Plan: [002 QuieterPanelsAndQuickControls - Implementation Plan.md](<002 QuieterPanelsAndQuickControls - Implementation Plan.md>)

## Remaining Work

None.

## Process and acceptance

None. Actual older-schema migration remains a separate release UAT item below.

## Acceptance checks

None.

## Issue List

### 1. Currency Show/Notify appearance

**Report - what it is:** The new currency editor's Show and Notify values
looked like raised buttons instead of the Items Tracker's text-style values.

**Solution (plan):** Tim clarified on 2026-12-02 that Show/Notify should match
the Items Tracker, while ordering should initially match AutoCategory. This
was recorded as D11/T7 in the specification and plan. The later Issue 2
supersedes the ordering-button appearance and removes the Resource heading.

**Brief record of the fix:** Replaced the raised Show/Notify controls with
clickable text-style cells and aligned headings, preserving option popovers
and matching active/inactive colors. Added Resource, Show and Notify headings
and matched the existing AutoCategory ordering buttons at that point. Added
XML structure checks. The focused currency filter passed 10/10, the full
Lua 5.1 suite passed 489/489, `git diff --check` passed, and an independent
focused code review found no actionable issues. Tim reported in-game passes
for the master toggle and currency panel toggle on 2026-12-02; the revised
currency editor appearance and other feature acceptance remain pending.

### 2. Currency guidance and editor button appearance

**Report - what it is:** Tim requested removal of the Resource heading,
Shift-click multi-selection guidance, and flatter buttons like the bank
item-transfer controls across all editor tabs, including navigation and
ordering actions.

**Solution (plan):** Restyle ordinary action and tab buttons, preserve actions
and selection behavior, and make the selected tab distinct from other disabled
actions. Keep checkboxes, close icons and clickable Show/Notify values in their
existing styles. This revises only D11/T7's ordering-button appearance.

**Brief record of the fix:** Added a shared flat action-button template,
active-tab highlight and tooltip-preserving handlers; removed the Resource
heading and added selection guidance. The template uses ZOS's texture-free
`ZO_DefaultTextButton` with the original default-button font; ZOS's
`buttontemplates.xml` gives both templates the same click behavior and font
colors. The full offline Lua 5.1 suite passed 490/490, including XML structure
checks; actual ESO rendering, events and acceptance remain pending.
On 2026-12-03, Tim reported that the new button styles look very good; this
was appearance feedback, not full feature acceptance. Later that day, Tim
reported checking all tabs and buttons, that they all worked fine, and that he
was happy with their appearance and operation. This does not establish the
other detailed acceptance checks or saved-data safeguards.

The focused specification review by `editor-style-spec-review` reviewed
SHA-256 `A0A8EF599165AFCED3E3D72DE311D11A86F8972144A6FFD2C3482C9DB6F186BB`.
Tim chose a selected-tab appearance distinct from other disabled actions;
focused re-review by `editor-style-revision-review` found no blocking spec
inconsistency in SHA-256
`31CD2BBF172760CC40F7666B83572EE967267E228BD1B52AD1DB5D94C3D43D19`.
Its provisional plan gaps on state comparisons, Shift-click and AC9 were
recorded in the plan. Tim approved the revised spec on 2026-12-02.

Plan reviewer `editor-style-plan-review` reviewed SHA-256
`75E669517CEF3D196C09A75612BD936E012FEA9CA908FDECF8F6EAD283E135AC` and
identified a tooltip cleanup gap for hidden or reused controls. The plan was
corrected; focused re-review by `editor-style-plan-followup` found no actionable
issues in SHA-256 `ab171a55096080cc2ca01db4c16e78f758e4b0fbf2f15364996e8e61227b2b9a`.
Tim approved the plan and gave GO to code on 2026-12-03.

### 3. Tooltip ownership review finding

**Report - what it is:** Independent reviewer `editor-style-code-review`
reported that the tooltip check uses the wrong `GetAnchor(0)` return value,
potentially leaving editor tooltips visible after exit or hide.

**Solution (plan):** Check the tooltip's documented `GetOwner()` directly
rather than infer ownership from an anchor. Verify that hiding or reusing an
editor button clears its own tooltip without clearing another control's
tooltip, and re-review the fix.

**Brief record of the fix:** W1 now checks `GetOwner()` and preserves tooltips
owned by other controls. The focused ownership test passed 1/1 and the full
Lua 5.1 suite passed 492/492. Independent reviewer `tooltip-owner-review`
found no significant issues; in-game verification is pending. Tim requested
the fix on 2026-12-03. ZOS's
[anchor implementation](https://github.com/esoui/esoui/blob/live/esoui/libraries/utility/zo_anchor.lua)
assigns the returns to `isValid, point, relTo, relPoint, ...`, and the code
uses the third value; the offline stub models that order. The official
[API documentation](https://github.com/esoui/esoui/blob/live/ESOUIDocumentation.txt)
also specifies `isValidAnchor, point, relativeTo, ...`, so the reviewer's
return-order claim is contradicted by ZOS's documentation.

ZOS's [tooltip initializer](https://github.com/esoui/esoui/blob/live/esoui/libraries/zo_templates/tooltip.lua)
uses `SetOwner` when available, not the fallback `SetAnchor` path.
[InformationTooltip](https://github.com/esoui/esoui/blob/live/esoui/publicallingames/tooltip/tooltip.xml)
is a `Tooltip`, and the API documents both `SetOwner` and `GetOwner` for that
control type. The source does not establish that `SetOwner` makes anchor 0
relative to its owner; the current stub assumes that relationship rather than
proving it. Actual ESO behavior remains unverified. Tim's decision on the
original return-order finding is not required for the implemented ownership
change.

### 4. Currency Show/Notify options

**Report - what it is:** The currency Show value `Character + Bank` is
inconsistent with the shorter choices elsewhere. Checkbox popovers are clunky
because changing a choice leaves the popover open until the user clicks away.

**Solution (plan):** Display `Both` for character and bank. Replace the
currency Show checkbox choices with single selections for Character, Bank,
Both and None, and the Notify choices with HUD, Chat, Both and None. Selecting
an option applies it and closes the popover. Preserve the existing direct Show
toggle for account-wide currencies and capacity resources. Only offer supported
locations. Record this small correction and its verification here; the full
body of work is reviewed before release.

**Brief record of the fix:** Tim requested the single-choice,
close-on-selection menus and agreed to include None on 2026-12-03. W7 has been
implemented using single-choice buttons, preserving supported locations and
the existing saved settings. Focused offline currency editor tests passed 3/3;
the full Lua 5.1 suite passed 490/490. Independent reviewer `currency-w7-review`
found no significant issues. The reviewed Lua and XML SHA-256 hashes were
`AA5EB89DED725E832BDB56DC0AB97EA475332221945AF3875FD0F653D7D30929` and
`71A4ED8F25A1A6690A552CE00D6E8DE7FB4AF42A8631E4C3E61E019AA4074D45`,
respectively. In-game verification remains pending.
On 2026-12-03, Tim reported that the new option menus work nicely; this is
feedback on the change, not full feature acceptance.

### 5. Tracking card option menus

**Report - what it is:** The Tracking card still uses checkbox popovers rather
than the currency editor's single-choice, close-on-selection menus.

**Solution (plan):** Use single choices for backpack/bank and HUD/chat
destinations while retaining all existing behavior. Tracking group
rows also have an independent `Display items together` setting, exposed as a
separate Group/Ungroup action that closes the menu.
Unlike the currency editor, one selection can change two independently saved
flags, including sparse rule overrides or promotion of an untracked item. Keep
the update in this wash-up.

**Brief record of the fix:** W8 is implemented. Tim requested the fix and
chose the wash-up scope and Group/Ungroup action on 2026-12-03. Each choice
closes the menu; location and destination choices preserve grouping and use
the existing saved flags and sparse rule updates. The focused editor suite
passed 18/18 and the full Lua 5.1 suite passed 492/492. Independent review
by `tracking-w8-review` found no significant issues. The reviewed Lua and XML
SHA-256 hashes were
`3259686CD6578FD7EEF49CCD0A734EED8AD37012DF64D360C4ABB947F480BC45` and
`3F619B47600F0068ED58BE112E845454E5CEFB10D2675B69569BF005D0C3C581`,
respectively. In-game verification remains pending.

Tim later requested separating grouping into its own column; Issue 6 supersedes
the Group/Ungroup menu placement above.

### 6. Separate Tracking grouping column

**Report - what it is:** The combined Group/Ungroup and location choices are
unwanted. Tim prefers a separate column and considers there to be space for it.

**Solution (plan):** Add a separate **Grouping** column to Tracking and rename
the **Show** header to **Show In**, leaving Backpack, Bank, Both and None in
that menu. Show Grouped or Not grouped for group rows and toggle it by clicking;
individual item rows have no grouping control. Verify that the column fits
without obscuring other content.

**Brief record of the fix:** Tim requested the separate column and the
Grouping and Show In headers, then gave GO for W9 on 2026-12-03. The column
and click toggle are implemented, and Group/Ungroup was removed from the Show
In menu. Focused editor tests passed 19/19 and the full Lua 5.1 suite passed
493/493. Independent reviewer `grouping-w9-review` found no significant
issues. The reviewed Lua and XML SHA-256 hashes were
`62CF646F95A95EE171387B78FD4144F2BD6F536A9D88F6D9F4E70B0F7BFEC165` and
`323DD376E8F0D51839F95C3A4701CA009F70E59612CDF5D9DFF59370AA5251D0`,
respectively. In-game layout and interaction checks remain pending.

### 7. AutoCategory action wording and tooltips

**Report - what it is:** Tim reported that tooltips work, but the up/down
tooltips are obvious and unhelpful. Hide/Show is understandable in Display
order, but is misleading in Priority order.

**Solution (plan):** Tim agreed on 2026-12-03 to Exclude/Include in both
orders and these tooltips, with the category and selected area substituted:
"[name] will no longer appear as a category in your [area]." and
"[name] can now appear as a category in your [area]." Update the editor's
explanatory text and manual to match. Tim gave GO to implement this wording.
After testing, Tim preferred action-led text and restoration of the
`AutoCategory: ` prefix for native categories. He approved changing the
tooltips to "Excluding [name] means it will no longer appear as a category in
your [area]." and "Including [name] means it can appear as a category in your
[area]." IC group names do not get the prefix.
The movement tooltip feedback is separate pending work (W11).

**Brief record of the fix:** W10 is implemented. Both order views now use
Exclude/Include and the agreed category- and area-specific tooltips. The
explanatory text and manual use the same terminology. Focused offline tests
passed 4/4; the full Lua 5.1 suite passed 493/493. Independent reviewer
`autocategory-w10-review` found no significant issues. The reviewed Lua and
test SHA-256 hashes were
`A1C3EBFF5B4A117F2C0CFABC89C248484004B379D8B58C7ECFF30386B4CC90C9` and
`D8BB1313EE34999AB1EB82C9F953B1DAC477C1380183260F8A60B2425DA69D6A`,
respectively. In-game verification remains pending.
Tim reported that the first wording change works and is much better, then
requested the action-led revision above. The revision is implemented; its
focused Lua 5.1 test passed 1/1 and `git diff --check` passed. Independent
reviewer `autocategory-w10-revision-review` found no significant issues.
The revised Lua and test SHA-256 hashes were
`20BE23D478E0F26AA3E4E15BF90AF6CA7BF15A636A988D56FBA198C8F37142A1` and
`AF7538F27D11E725E5E161A9C47B38C90D8B56B16D8CDC61CA5226985C718C4B`.
In-game verification of the revision remains pending.

### 8. AutoCategory up/down tooltips

**Report - what it is:** Tim finds the up/down tooltips obvious and unhelpful.

**Solution (plan):** Tim requested removal on 2026-12-03. Remove the tooltips
from the row arrows and the Up 1, Up 5, Down 1 and Down 5 toolbar buttons,
without changing movement or button styling. Retain the selection explanation
for the top and bottom actions.

**Brief record of the fix:** W11 is implemented. Focused offline tests passed
4/4 and the full Lua 5.1 suite passed 494/494. Independent reviewer
`autocategory-w11-review` found no significant issues. The reviewed Lua and
test SHA-256 hashes were
`CF6C5E467A93B9ED943E47057B57022475118FD3EA8B5391727AB3A34E85FCD0` and
`BD6CE9D6B818FB1200396D28ABF796FB8F7063E10212BA0A146A4054C0A65DC1`.
In-game verification remains pending.

### 9. Group rule guidance

**Report - what it is:** Tim wants clearer inclusion and exclusion guidance in
the Groups editor.

**Solution (plan):** Tim agreed on 2026-12-03 to:

- Includes: "Any item matching ANY rule below can be included in this group,
  unless an exclusion rule applies."
- Exclusions: "Any item matching ANY rule below will not be included in this
  group."

The wording uses "rule" because the sections also contain filters and markers.
On 2026-12-03, Tim agreed to always show the Exclusions explanation and to
show "None" underneath either section when that section has no rules. The
current Exclusions divider is only displayed when an Include row precedes it,
even if exclusions exist.

Tim agreed to use larger **Inclusions** and **Exclusions** headings, each
followed by its smaller explanation and then its rules or "None". Check the
layout in game as part of A9.

Tim also requested removing the X tooltips as noise and agreed to short
Include/Exclude action tooltips: "Make this an Exclude rule" and "Make this
an Include rule". Tim gave GO to implement the agreed changes on 2026-12-03.

**Brief record of the fix:** W12 is implemented with two scrollable sections,
empty-state labels, concise switch tooltips and no rule-delete X tooltips.
Focused offline tests passed 30/30 and the full Lua 5.1 suite passed 494/494;
`git diff --check` and the section XML/anchor check passed. Independent reviewer
`group-w12-review` found no significant issues. The reviewed Lua, XML and test
SHA-256 hashes were
`1BE08742CC20D46FE842A3A29DA9CAF068A99A26A3476263B150F3FB996427F0`,
`53EB23B6BB5C97F9C1C380E809088366EF8B1D506D97D65A380E79C96FAA18FE` and
`B5B17342D76C47B9DF23B5A38E299775A5145634E62C5CDA9CCF08AC982A9F8B`.
Tim reported A9 passed on 2026-12-03.

### 10. Group transfer toggle clarity

**Report - what it is:** Tim observed that the On/Off controls beside groups
do not explain what they control. They enable group item transfers at the bank.

**Solution (plan):** Tim proposed **Group** and **Quick Transfer** column
headings, with an information icon explaining that enabled groups appear in
the transfer panel and matching items can be moved between bag and bank.
The tooltip reads: "Groups switched On appear in the Quick Transfers panel,
which you can open at a bank or house chest. Move eligible matching items
between your backpack and storage." Tim gave GO for W13 on 2026-12-03.

**Brief record of the fix:** W13 is implemented. Focused offline tests passed
4/4, and the full offline suite, XML heading and styling checks and `git diff
--check` passed. Independent
reviewer `group-w13-w15-review` found no significant issues. The reviewed Lua,
XML and test SHA-256 hashes were
`B418318F217B807D0E8F5F72F2E56869A9226AF87DB96B53BDAA0FB9AC7806E5`,
`8105B27FFFF4086A63A55F7198A3A07F85CDE9472D55ACC77F78A7624BD795D1` and
`BD05991C22E0BCBB11124C6E2DD450EECC0D4F86A3EA70EA347EDDF0F89D939C`.
Tim reported A11 passed on 2026-12-03.

### 11. Quick Transfers name

**Report - what it is:** Tim prefers the name Quick Transfers to Item
Transfers for the group transfer panel.

**Solution (plan):** Tim approved renaming it consistently on 2026-12-03.
Update the panel title, bank keybind strip, Controls labels, warnings and
current publishing documents. Preserve transfer behavior, identifiers,
saved settings and existing key assignments.

**Brief record of the fix:** W14 is implemented. Panel labels, warnings,
diagnostics and current publishing documents use Quick Transfers; transfer
behavior, identifiers and saved settings are unchanged. The focused panel
test passed 1/1; the panel title and Controls label checks and `git diff
--check` passed. Independent reviewer `quick-transfers-w14-review` found no
significant issues. The reviewed panel XML, panel Lua, init Lua and test
SHA-256 hashes were
`1DD304F31257972DAA99F3B1D0B3427784B9D5063B1834CE6096DE6823BC53FA`,
`0C1262E137971765441A2C4EAEB9AB3869CD593EC0B4182C512D402AAC274D23`,
`AA5EC270DDCDD99E304331F8A78AE2BF1EC02D12F925E0A0DB75FD99F25E8049` and
`B6C6B443CCD13AF8A64D3E2E1C9F0C2536C75A01B4FC2531B0F5F2992541A72F`.
Tim reported A10 passed on 2026-12-03.

### 12. Group section readability

**Report - what it is:** Tim reported after in-game testing that the empty
"None" text looks like the explanatory text and is lost, and that the
explanatory text is too small.

**Solution (plan):** Tim approved normal-sized explanations and bold,
indented "None" text on 2026-12-03.

**Brief record of the fix:** W15 is implemented. Focused offline tests passed
4/4; the full offline suite, XML styling checks and `git diff --check` passed. Initial reviewer
`group-w15-review` flagged tooltip removals from the previously approved W12
change, not W15. Focused reviewer `group-w13-w15-review` found no significant
issues. The reviewed file hashes are recorded under Issue 10. Tim reported A9
passed on 2026-12-03.

### 13. Quick Transfer information tooltip

**Report - what it is:** On 2026-12-03, Tim reported that the information icon
in the Quick Transfer heading does not produce a tooltip in game.

**Solution (plan):** The cause has not been established. On 2026-12-03, Tim
requested removing the icon and placing its tooltip on the Quick Transfer
heading. Verify actual ESO mouse routing before claiming a fix.

**Brief record of the fix:** W16 is implemented with the tooltip on the
heading and no icon. Focused offline tests passed 2/2; the XML target/icon
and `git diff --check` checks passed. Independent reviewer `group-w16-review`
found no significant issues. The reviewed Lua, XML and test SHA-256 hashes
were
`E5DBB4D32335D89033297F34C1F5756509B20C8AF5E6EEE90A3FD93B967617A1`,
`9309DBC2ECB6DCCE93088162A1250D6ACFF3B76868C1FDCF2D66F2525581CA1B` and
`DB83DB3DD0C254F3AFCA6D6AEA9E58D631AC21A21C33EBA69B9D88482A322042`.
The offline test invokes the handler directly and does not prove in-game
mouse delivery. Tim reported on 2026-12-03 that the heading tooltip works and
that A11 passed.

## Deferred to release

- **A8 - Migration:** During release testing, test the staged release with an
  actual older-schema SavedVariables backup, verify preservation and
  persistence, and follow the release procedure's backup, logout, approval and
  recovery safeguards. No duplicate DEV migration test is required. PENDING.

## Process record

- **P1 - Implementation review** (2026-12-03): focused editor tests and the
  full offline suite passed; `tooltip-owner-review` and `tracking-w8-review`
  independently reviewed W1 and W8 and found no significant issues. In-game
  acceptance and the full pre-release review remain pending.
- **P5 - W9 review** (2026-12-03): focused and full offline tests passed;
  `grouping-w9-review` found no significant issues. In-game checks are pending.
- **P6 - W10 review** (2026-12-03): focused and full offline tests passed;
  `autocategory-w10-review` found no significant issues. In-game checks remain
  pending.
- **P7 - W10 wording revision review** (2026-12-03): the focused test passed
  and `autocategory-w10-revision-review` found no significant issues. In-game
  verification remains pending.
- **P8 - W11 review** (2026-12-03): focused and full offline tests passed;
  `autocategory-w11-review` found no significant issues. In-game verification
  remains pending.
- **P9 - W12 review** (2026-12-03): focused and full offline tests and XML
  checks passed; `group-w12-review` found no significant issues. In-game
  verification remains pending.
- **P10 - W14 review** (2026-12-03): the focused test and label checks passed;
  `quick-transfers-w14-review` found no significant issues. Tim subsequently
  reported A10 passed.
- **P11 and P12 - W15 and W13 reviews** (2026-12-03): focused tests and XML
  checks passed, as did the full offline suite; `group-w13-w15-review` found
  no significant issues.
- **P13 - W16 review** (2026-12-03): focused tests and XML checks passed;
  `group-w16-review` found no significant issues. Tim later reported the
  heading tooltip works in game.
- **P3 and A4 - Tooltips and states** (2026-12-03): Tim reported A4 passed.
- **A10 - Quick Transfers name** (2026-12-03): Tim reported A10 passed.
- **A9 - Group rule guidance** (2026-12-03): Tim reported A9 passed.
- **A11 - Group transfer headings** (2026-12-03): Tim reported A11 passed.
- **P2 - In-game testing approval** (2026-12-03): Tim approved starting in-game
  testing. Backup safeguards have not yet been completed.
- **P2 - Backup preference** (2026-12-03): Tim reported that backups were made
  before the work started and said new ones are not needed. No fresh backup was
  created; those earlier backups have not been verified for this testing step.
- **P3 - Tabs and buttons** (2026-12-03): Tim reported checking all tabs and
  buttons; all worked fine and he was happy with how they look and work. The
  remaining detailed acceptance checks are pending. This feedback was reported
  before a fresh pre-test SavedVariables backup was confirmed.
- **A1, A2, A3 and A6** (2026-12-03): Tim reported each check passed.
- **A4 and A5** (2026-12-03): Tim requested more detailed instructions; the
  pending checks above were expanded.
- **A7 preparation** (2026-12-03): At Tim's request, ESO was force-stopped and
  the on-disk DEV SavedVariables file was renamed to
  `InventoryCompanion_DEV-before-first-run-20261203-213728874Z.lua.bak` in the
  live SavedVariables folder. Its DEV global and schema 16 marker were
  verified and its hash matched after renaming. Force-stop does not save
  unsaved in-memory changes. The release file was not renamed.
- **A7 - First run** (2026-12-03): Tim reported the check passed. The original
  DEV file was preserved for restoration.
- **A4 - Button appearance** (2026-12-03): Tim reported all buttons look right
  and that the tooltips work, but their wording is unhelpful (W10). Checks
  for hidden/reused rows and recovery tooltips remain pending.
- **A5 - Notifications** (2026-12-03): Tim reported the check passed.
- **P2 - DEV restoration** (2026-12-03): Tim reported being logged out and
  requested restoration. The preserved file and the first-run DEV file both
  declared the DEV global and contained schema 16 markers. The preserved file
  had SHA-256 `DA18BAA659AC6F47F935105DC6FFAC7939E4A78E4DB4B3BD0B134479C7F149AC`;
  the restored DEV file matched that hash. The preserved source remains in
  place. The first-run file's diagnostic events, test reports and samples were
  empty; it was replaced without making a new backup, as requested. The release
  file was not touched. Earlier pre-work backups were not independently verified.
- **DEV settings after restoration** (2026-12-03): The restored file was later
  written again while ESO was running. This did not alter the preserved source
  and is unrelated to feature acceptance or code closeout; no further
  SavedVariables replacement was attempted.
- **P4 - Feature acceptance and closeout** (2026-12-03): Tim requested
  "restore them please and then close out this work" after the in-game results.
  The feature is accepted and archived on that explicit request. A8 remains
  pending release UAT. No release, staging, commit or merge is implied by
  feature acceptance.
