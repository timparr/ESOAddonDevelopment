# Group Summaries: post-implementation wash-up

Status: COMPLETE - accepted 2026-12-08; historical record
Spec: [Group Summaries specification](<001 GroupSummaries - Specification.md>)
Plan: [Group Summaries implementation plan](<002 GroupSummaries - Implementation Plan.md>)

## Acceptance and outstanding verification

Tim requested feature completion, archive and merge on 2026-12-08. W8 is
resolved following his visual review of the adjusted grid. Acceptance does
not certify unperformed in-game checks, including comprehensive icon tint and
legibility checks or a current Debug Key report. Actual older-schema backup
migration remains required for release UAT.

## Issue List

### Hidden comparison icons and picker preview

**Report - what it is:** Tim opened the comparison panel and found labels but
no icons. He also reported the selector preview had been missing for several
iterations, while Summary Panel icons still rendered. Direct observation
confirmed blank comparison samples and selector preview, with the selector
grid still visible.

**Brief record of the fix (W13):** The sample textures, preview and color swatch
had no explicit foreground draw layer. Set them to `CONTROLS`, level 2, matching
the working Summary Panel icons, and placed the preview box above the main
background. Added XML regression checks that failed before the correction.
Focused tests passed 15/15, the XML regression passes, and Python syntax
validation found no errors. Independent `icon-size-review` found no significant
issues in the correction and regression test. Tim confirmed both are showing
after reload; direct observation confirmed visible comparison icons and picker
preview. W13 is resolved.
Corrected DEV runtime identity:
`73FED69FEB6ABB9279E5ED6BCC998CAFC1E6A7617F72E93D101B0D050DA295A3`.

### Group icon selection control

**Report - what it is:** Tim wants **Inventory Companion chooses** to be a
checkbox, with the choose-icon button disabled when the checkbox is selected.
The current interface has two buttons, and the automatic button clears the
selected manual icon and color.

**Solution (plan):** Replace the automatic control with a checkbox and reflect
its state in the choose button. Tim confirmed **Q1**: enabling automatic
selection retains the previously selected manual icon and color for later;
use a separate mode flag. For **Q4**, if no manual icon exists and the picker
is closed without a selection, save no manual choice and return to automatic
selection with the checkbox checked.

**Brief record of the fix (W1):** Implemented with a saved automatic-mode flag and
focused toggle, draft-cancel, persistence and consumer-refresh tests.
In-game verification pending. Independent review confirmed that older
schema-17 DEV builds ignore the new flag and can clear retained settings; use
a compatible verified backup before running them.

### Icon picker color reset

**Report - what it is:** Tim requested a reset-color button in the icon picker.

**Solution (plan):** Proposed: reset the draft color to the default white,
updating the grid and preview immediately. Confirming saves the reset;
canceling retains the previously saved color.

**Brief record of the fix (W2):** Implemented as a reset of the picker draft to
white/default; confirmation saves it and cancellation discards it. Offline
picker tests passed; in-game verification pending.

### Icon picker size and opacity

**Report - what it is:** Tim requested a bigger, opaque icon picker. The current
picker is 520 x 610 and uses a default backdrop.

**Solution (plan):** Tim decided **Q2**: make the picker the same size as the
tab controls and show it in the same screen position. Give it an opaque
background and verify its appearance in-game.

**Brief record of the fix (W3):** Picker is 860 x 800, opens at the Groups window
position, and has an opaque backing. Offline tests passed; appearance requires
in-game verification.

### Summary Panel down button

**Report - what it is:** Tim reported that the down button is too far right
and is covered by the scrollbar.

**Solution (plan):** Adjust the list layout to leave room for the scrollbar
and keep the down button visible and accessible. Verify the layout in-game.

**Brief record of the fix (W4):** Shifted the row action controls left to clear the
scrollbar. In-game verification pending.

### Separate counts for Both

**Report - what it is:** Tim wants Both to show the bag and bank counts
separately. The approved specification called for one combined group-summary
value. The earlier statement that gold adds its values together was wrong:
gold already displays separate character and bank values.

**Solution (plan):** Show both location counts separately for group summaries,
with the location icons and order described below.

**Brief record of the fix (W5):** Group summaries now display bank and bag counts
separately. Offline tests cover both and single locations, zero counts, and
updates; in-game verification pending.

### Summary Panel location icons

**Report - what it is:** Tim wants the group icon followed by little bag and
bank icons and their respective counts, in the same order as the Item Tracker.
For **Q3**, Tim confirmed that existing currency entries should also have
location icons.

**Solution (plan):** Follow the Item Tracker's bank-first order and spacing:
`[group icon] [bank icon] bank count  [bag icon] bag count` when Both is
selected. Show the relevant location icon and count for a single location.
Apply location icons to the existing currency entries as well.

**Brief record of the fix (W6):** Location icons are shown for group and currency
counts, bank first; account-wide currencies remain unmarked. Offline tests
passed; in-game verification pending.

### Sell-to-vendor icon

**Report - what it is:** Tim requested another texture in the picker for a
sell-to-vendor group.

**Solution (plan):** Find and add an appropriate sell-to-vendor texture; check
its appearance and legibility in-game.

**Brief record of the fix (W7):** Added ESO's vendor sell-tab texture and FCO's
default sell-marker texture. After viewing alternatives, Tim requested the
coin-bag texture too; it has been added with measured visible bounds for the
Summary preview. In-game appearance and legibility remain to be checked.

### Summary Panel icon sizes

**Report - what it is:** Tim observed that the stolen icon looks the right
size in the Summary Panel, but some other selected group icons look smaller.
He wants currency icons included in the size adjustment too. He subsequently
reported that Summary Panel icons are still inconsistent in size.

**Solution (plan):** Adjust group and currency icons for a more consistent
apparent size, using the stolen icon as the visual reference. Keep the
group-icon picker preview consistent with the panel. Bank and bag location
icons do not need this scaling and may be smaller. Verify the results in-game.

**Quick investigation plan:** Review the existing normalization and prior
evidence, compare representative small icons with the stolen icon using source
dimensions and visible bounds, and trace those examples through picker preview
and Summary rendering. Look for a focused, evidence-backed correction rather
than another broad resizing change. Bank and bag icons are out of scope.
Report any established cause and verify a candidate correction offline and
in-game; if the cause remains uncertain, record the evidence and leave W8 as
a proposed known issue for Tim's decision. "Quick" is a scope guide, not a
fixed timetable. Tim authorized this investigation on 2026-12-06.

**Investigation findings:** Summary cells and the picker preview both use
20 x 20 controls and the same `SetSummaryTexture` helper. Original DDS alpha
bounds show the stolen reference at about 18.75 x 18.44 visible pixels.
Existing normalization gives craft bag 16.80 x 18.75 and crafting tools
18.75 x 15.74: equal longest sides, not equal width, height or visual mass.
The selected bank-gold path had no bounds entry. Its public 64 x 64 preview
has visible bounds (8,9)-(54,56), rendering only 14.38 x 14.69 pixels before
normalization. Added that measured entry; its longest side now reaches 18.75.
This was a focused correction, not evidence that all inconsistent icons were
fixed. At that stage many newer catalog textures remained unmeasured.

**In-game comparison feedback:** On 2026-12-06 Tim confirmed the textures were
visible but reported both columns looked much the same and very small compared
with the transmute-crystal icon in the live Summary bar. Direct observation
confirmed small samples, with modest enlargement for some normalized icons,
and a more prominent transmute crystal. W8 remains unresolved; offline
alpha-bound estimates alone have not established equivalent in-game sizing.

**Temporary visual test:** The initial 20-pair comparison was expanded to
40 x 40 samples, with cyan control-edge outlines and API-sourced transmute
crystals. Tim and direct observation confirmed visible outlines and improved
normalized samples, while some silhouettes still looked lighter/smaller.

Tim then requested more textures, normalized copies only, with manual
fine-tuning from screenshots. The Debug Key now toggles a numbered grid of
all 315 measured textures at 24 x 24, 20 columns, with no original copies.
Cell `1 T` uses `GetCurrencyKeyboardIcon` for the transmute-crystal reference;
that texture is not duplicated in the remaining path-sorted entries. Hover a
cell to identify its full texture path. Legacy choices in this diagnostic do
not reappear in the picker catalog. Cyan outlines lie just outside the texture
controls, so they do not cover artwork. Rows and window height fit all entries.
The actual Summary bar and picker preview controls remain 20 x 20.

The grid used no live inventory or profile mutations. It temporarily
replaced normal Debug Key tests; `/ictest` remained available. On 2026-12-07,
Tim opened the full grid; direct observation confirmed all rows were visible.
Several small-looking textures had faint outer pixels extending much further
than their principal artwork.

**Generated-bounds plan and GO:** Tim approved the proposed generated per-path
bounds table with "make it so" on 2026-12-06. Analyse actual DDS alpha bounds
offline rather than shipping replacement images or analysing pixels at
runtime. Replace the partial maintained tables; keep the shared cropping
helper, the existing control sizes and unknown-path behavior. Validate source
coverage, crop containment, proportion preservation and the reference size.
Keep the magnified comparison available for visual confirmation.

**Opposite-edge target and GO:** Tim clarified that icons must touch at least
two opposite box edges, like transmute crystals, and explicitly requested
implementation on 2026-12-06. Remove the previous 6.25 percent size margin:
the longest measured artwork dimension now fills the whole texture control,
with a square UV crop preserving the existing rendering proportions.
Validate actual left/right or top/bottom contact for every effective bound,
not just a similar-looking pixel size. Use the numbered grid to identify
remaining visual exceptions by texture path; do not hand-edit generated data.

**Brief record of the fix (W8):** Added
`Project\DevDocs\GenerateIconTextureBounds.py` and the generated
`Tracking\IconTextureBounds.lua`, loaded before the picker. Read-only extraction
from the installed `game\client\game.mnf` and `depot\eso.mnf` supplied 315 selected
DDS textures: 241 client entries and 74 depot entries. These include all 283
current picker paths, all 78 armory choices for retained selections, previous
explicit corrections, and extracted currency variants. No images are shipped.
The generated table records the source-set SHA-256.

Bounds include every alpha value greater than zero, including faint edges and
shadows. Coordinates are normalized into 64ths using each file's actual
dimensions (16, 32, 64 and 128 pixel square sources and three non-square
sources). The square UV crop preserves current rendering proportions and
enlarges the longest measured extent to the full control size (20 pixels in
the Summary bar and preview, 24 in the diagnostic grid).
Unknown external paths still reset to full UV coordinates. Capacity and
bank/bag location icons are unchanged. Equal alpha bounds do not guarantee
equal perceived visual mass.

**Manual visual tuning:** After examining Tim's grid and measuring source
alpha, added four explicit overrides separate from generated full-alpha
bounds: grid 131 (unpinned), 174 (inspiration currency), 310 (group leader
crown) and 314 (selected quest highlight). They trim faint outer pixels or
halos while retaining respectively 98.21%, 99.79%, 97.25% and 97.42% of
the total source alpha. The effective bounds still touch opposite edges.
After Tim reloaded, the adjusted grid was visually reviewed and W8 was agreed
complete. The temporary grid was removed and the normal Debug Key restored
as part of feature closeout.

**Offline verification:** Generator source check reproduced all 315 entries.
Three generator tests passed (padding, non-square dimensions, faint pixels,
invalid/empty sources and missing required inputs). Sixteen focused Lua tests
passed, including catalog coverage and crop containment/reference sizing for
every generated entry. Lua 5.1 compilation, Python syntax and diff checks
passed. Independent `icon-size-review` found no significant issues in the
original generation and lookup integration. Updated focused tests passed
16/16, including actual opposite-edge contact for all effective entries, complete
grid coverage, transmute deduplication, layout fit, tooltip cleanup and pooled
control reuse. Independent `icon-size-review` found no significant issues in
the opposite-edge crop or diagnostic grid changes. Independent
`visual-crop-review` found no significant issues in the four manual overrides.

**Regeneration:** Keep a selected extracted `esoui\art` DDS source directory
outside the addon. The original image assets are not repository files.

```powershell
python Project\DevDocs\GenerateIconTextureBounds.py --textures-directory "<selected DDS root>"
python Project\DevDocs\GenerateIconTextureBounds.py --textures-directory "<selected DDS root>" --check
python Project\Tests\IconTextureBoundsGeneratorTests.py
```

The generator requires Pillow (`python -m pip install Pillow` if missing).
It reports missing required sources and does not write partial output.

### FCO marker icons

**Report - what it is:** Tim wants FCO ItemSaver marker icons available as
options in the group icon picker.

**Solution (plan):** Tim requested adding FCO marker icons if they are ZOS
textures. FCO's default markers use ESO textures, which can be included
without requiring FCO or its integration. FCO also permits changing marker
textures; the broader reviewed ESO texture selection is covered by W12, rather
than importing or synchronizing FCO marker settings.

**Brief record of the fix (W9):** Added the 17 distinct ESO textures used by
FCO's default static and dynamic markers. They are always available and saved
as texture paths, with no FCO runtime dependency. Their Summary Panel size and
appearance have not been verified in-game.

### Chosen group icon in the Item Tracker

**Report - what it is:** Tim reported that the Item Tracker still does not use
the chosen icon for groups. The current tracker selects its own group icon;
the original specification limited the chosen icon to the Summary Panel.

**Solution (plan):** Use the group's chosen icon and color in the tracker when
manual selection is active, retaining automatic behavior otherwise. Preserve
the tracker's existing overflow warning behavior.

**Brief record of the fix (W10):** Tracker group headings use the selected
manual texture and color, including heading-only and Miscellaneous. Automatic
selection and overflow warnings retain their prior behavior. Editor changes
refresh the shared snapshot, preserving pending layout actions. Offline
regressions passed; in-game verification remains pending.

### Icon selector positioning

**Report - what it is:** Tim observed the icon selector moving automatically
to avoid other UI. It is intended to appear on top instead.

**Solution (plan):** Open over the Groups editor using screen-relative
coordinates, so dragging does not add the Groups window's position again.

**Investigation:** The picker is anchored to the Groups window's top-left and
brought to the top when opened. Both windows declare the same 860 x 800 size
and screen clamping. The addon's panel-avoidance code does not reference the
picker. These source observations do not establish which control moved or
why; the behavior still needs an in-game reproduction before selecting a fix.
The first Debug Key press temporarily arms the icon picker position
investigation. Open the picker and reproduce the movement before the second
press; subsequent presses run the normal tests. The investigation records
screen, Groups, picker, tracker and Summary geometry before and immediately
after opening and at the Debug Key. It does not modify inventory or profile
settings. Reload or log out after recording to persist the diagnostic report.
Remove the temporary investigation controls and code when the investigation
is complete.

**Brief record of the fix (W11):** Tim's persisted position report shows Groups
unchanged at (530,140), picker opening at (530,140), then picker at (1060,280)
after dragging. Tracker and Summary positions did not change. The picker was
anchored relative to Groups; changed it to anchor to GuiRoot with Groups'
screen coordinates, matching the existing editor geometry pattern. A focused
regression verifies the opening position and screen-relative anchor. Focused
picker and Debug Key tests passed 14/14. Independent reviewer `picker-review`
found no significant correctness issues. Tim confirmed the drag fix worked
on 2026-12-06. Removed the temporary position investigation and restored the
normal Debug Key; the focused cleanup regressions passed 12/12.

### Categorized icon browser

**Report - what it is:** The larger selection of ESO textures makes the icon
picker difficult to browse. Tim requested a category menu down the left and
reviewed the proposed icons visually.

**Solution (plan):** Browse the reviewed selection by category using the
left-hand menu, with icons in the middle and color and preview controls on the
right. List **All** first, followed by categories alphabetically. Select
**All** by default and group its icons by category. Retain the picker's existing
color selection, preview and confirmation behavior. The reviewed categories
and texture paths are recorded
in [Icon Categories](<004 GroupSummaries - Icon Categories.csv>); numbers are
review references, not new saved icon identities. The catalog has 283 unique
texture paths and 290 category entries. A texture can appear in more than one
category: the banking icons appear in both Services and Currency and Trading,
and fishing appears in both Activities and Crafting.

The catalog was assembled from the existing picker and FCO's ESO texture
choices, and is not dependent on FCO at runtime. Tim chose to keep 152 rather
than 139, 295 rather than 294, and 274 rather than 107. Tim also chose 262,
151, 079, 087, 005, 039, 003, 112, 297 and 095 from the remaining reviewed
duplicate groups. The kept icons retain the categories of their removed
equivalents. Removing a choice from the browser must not change an already
saved texture path or color.

**Brief record of the fix (W12):** Implemented the category menu, default All
view with grouped icons, and the reviewed catalog. Existing selected paths and
colors remain intact even when their paths no longer appear in the catalog.
The catalog was checked against all 290 reviewed category entries. The full
offline suite passed 571/571. Independent reviewer `picker-review` found no
significant issues; in-game verification remains pending.

## Process record

- 2026-12-08: Tim requested completion, archive, commit and merge. His earlier
  visual review and the subsequent review of the four adjustments resolved
  W8. The temporary icon grid was removed and the normal Debug Key restored;
  unperformed in-game checks remain unverified, not passed. The full offline
  suite passed 572/572 with Lua 5.1 syntax checks, and the bounds generator
  tests passed 3/3. Independent `debug-cleanup-review` found no significant
  issues in the diagnostic removal and Debug Key restoration.
- 2026-12-06: Tim reported the requests above and said the feature looks very
  cool otherwise. This observation is not feature acceptance or a complete
  in-game test result.
- 2026-12-06: **P1** - Tim resolved Q1-Q4 in discussion; retain manual icon
  settings while automatic mode is active, use the tab-control size and
  position for the picker, add currency location icons, and return to automatic
  selection when the picker closes without a manual icon.
- 2026-12-06: **P2** - Tim requested the corrections be made after the
  discussion.
- 2026-12-06: **P3** - Independent reviewer `washup-review` completed the
  review. The schema-17 older-DEV compatibility risk was confirmed against
  revision `39ba61ac`; the required safeguard is a verified compatible backup
  before running that older build, rather than a second schema bump. The full
  offline suite passed 561/561; in-game checks remain pending.
- 2026-12-06: The DEV runtime identity after these corrections is
  `CE46363B1148A8668077E7B86DC22A4D9C2FAFA0DFA7CD3C5253DF90A937137F`.
  This supersedes the earlier identity recorded in the implementation plan;
  it has not yet been verified by DEV UAT.
- 2026-12-06: Tim authorized the tracker icon correction and adding FCO
  marker textures if they are ESO textures. Independent reviewer
  `tracker-icon-review` found no significant issues in either change. The
  full offline suite passed 566/566, including Lua 5.1 syntax checks. The DEV
  runtime identity is now
  `F1567284DE2F73F183694BDCB36A1638B9B8EFEC4913B8566A809AD47D336A90`;
  DEV UAT remains pending.
- 2026-12-06: Added the requested coin-bag texture. Independent reviewer
  `tracker-icon-review` found no significant issues. Focused picker tests
  passed 10/10 and Summary icon tests passed 2/2; the DEV runtime identity is now
  `09F6AD6BD37F0816A272204A91D1053266DE85C759B5A45D31B3B5B2D5A632F6`.
  In-game verification remains pending.
- 2026-12-06: Tim reviewed the numbered icon cards, agreed the recorded
  categories and requested that the categorized browser be documented.
- 2026-12-06: W9's default icons are implemented; W12 covers the broader
  reviewed selection, so W9 and Q5 are no longer separate remaining work.
- 2026-12-06: Tim selected which icons to retain from the reviewed duplicate
  groups, resolving Q7. The retained icons preserve their groups' category
  memberships.
- 2026-12-06: Tim agreed to All first and selected by default, alphabetical
  categories, grouped icons in All, and the proposed browser layout (Q6).
- 2026-12-06: Tim authorized coding the reviewed browser and a temporary
  position investigation. Reviewer `picker-review` found no significant
  issues. The full offline suite passed 571/571. DEV runtime identity:
  `27322C8BFACB31D6FE4F46111F83034B048C310F8384F5C83AC8EBADD36FC095`.
  The position report and in-game verification remain pending.
- 2026-12-06: Tim requested using the Debug Key instead of a settings button
  for the position investigation. The focused picker and Debug Key tests
  passed 15/15; reviewer `picker-review` found no significant regressions.
  DEV runtime identity:
  `C70DB09EAC8E77457761D2416DB45939372C25F6A1850037C117DB0753FECD6D`.
- 2026-12-06: Read Tim's persisted position report after his completed drag
  test. Q9 is resolved by the doubled Groups-relative offset evidence; applied
  the screen-relative anchor correction. DEV runtime identity:
  `ACABCD4177176477952CCC868292BCB84477E5D8E8D320BE37A022071D58C075`.
- 2026-12-06: Tim confirmed W11 worked in-game. Removed the temporary
  position investigation; picker and normal Debug Key tests passed 12/12.
- 2026-12-06: Added the quick W8 investigation findings, the measured
  bank-gold correction and Tim's requested Debug Key comparison panel.
  Focused tests passed 15/15. DEV runtime identity:
  `94F8F8858578C4E0940A4F88A696D59D02EB6AFE375448D7285A38DC186ACB94`.
  Independent `icon-size-review` found no significant issues. In-game
  comparison is pending.
- 2026-12-06: Tim requested visible comparison-grid bounds. Added thin cyan
  outlines outside each sample's 20 x 20 control, with XML layout regression
  checks. Focused tests passed 4/4; Python syntax and diff checks passed.
  DEV runtime identity:
  `6D352B7004D2178DFE701AF6DB63D32C27AAC03895D62318A4A2E00A7308E509`.
  Independent `icon-size-review` found no significant defects in the outlines
  or XML assertions. In-game verification pending.
- 2026-12-06: In-game observation showed the initial outlines still invisible.
  Changed them to solid-colour textures and added API-sourced transmute crystals
  in place of the gold-currency sample. Focused tests passed 15/15; Python
  syntax and diff checks passed. DEV runtime identity:
  `B374A3EF8FF6A13A8D9CBE8A8FD3CAE7DAC488C8DF776430AF5742BCEE35BC52`.
  Independent `icon-size-review` found no significant defects in the latest
  outline and transmute-sample corrections. In-game verification pending.
- 2026-12-06: Tim's next comparison and direct observation confirmed outlines
  and transmute samples render. At his request, doubled diagnostic samples to
  40 x 40, preserving the actual Summary bar and preview at 20 x 20. Expanded
  row spacing and window height. Focused tests passed 4/4; Python syntax and
  diff checks passed. DEV runtime identity:
  `47361004743442E901C83F5430C427EE1A47714ED643B0A63FCFEF6E7D8A44D0`.
  Independent `icon-size-review` found no significant issues in the 2x
  diagnostic layout changes. Magnified in-game verification pending.
- 2026-12-06: Tim approved generated per-texture bounds. Replaced partial
  mappings with 315 entries measured from his installed ESO DDS files and
  added the repeatable offline generator. Source reproduction, three generator
  tests and sixteen focused Lua tests passed; independent review found no
  significant issues. Cleaned extraction tooling, indices and duplicate exports;
  retained selected source DDS outside the addon for reproduction.
  DEV runtime identity:
  `04DE72400895578442D0AC35A641CB00E5330FC7C88D5D814CB65BD7A4005C0C`.
  Visual comparison and W8 acceptance remain pending.
- 2026-12-06: Tim specified opposite-edge contact like transmute crystals and
  approved a normalized-only numbered grid for manual visual tuning. Removed
  the previous sizing margin and expanded the Debug Key display to all 315
  measured textures at 24 x 24. Focused tests passed 16/16, including actual
  opposite-edge contact and complete grid/layout/lifecycle checks.
  DEV runtime identity:
  `CD36636C76C805AEB6F9CC51DC960CF4A49FAEA4A5066DB47183920658FE90E8`.
  Independent `icon-size-review` found no significant issues in the opposite-edge
  crop or diagnostic grid changes. The next in-game screenshot is pending.
