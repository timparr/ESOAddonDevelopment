# ItemTransferList - Post Implementation

Status: ACCEPTED - historical implementation, feedback and verification record

Started: 2026-11-28

Accepted and archived: 2026-11-29

Tim accepted the finished feature: "its done!" He then authorized committing,
merging into main and checking the changelog. Final full offline validation:
429/429 passed in Lua 5.1, with addon syntax and actual XML assertions checked.
See the [retained output](../../Tests/Evidence/ItemTransferList-20261129-Offline.txt).
Independent code reviews, including the final header/contrast cleanup, are clear.
Earlier PENDING entries below are dated snapshots, not current feature status;
acceptance does not assert that every unrecorded cursor/FCO/storage edge case was
individually exercised. No push, version change or release work is authorized.

Specification: [001 ItemTransferList - Specification.md](<001 ItemTransferList - Specification.md>)

Implementation and build evidence: [002 ItemTransferList - Implementation Plan.md](<002 ItemTransferList - Implementation Plan.md>)

## Purpose

Record post-build observations, investigation, fixes, verification and acceptance.
Keep product decisions in the specification and technical contracts in the plan.
Confirm findings before fixing them; stop for decisions affecting agreed behavior
or scope. Passing checks and positive feedback do not replace explicit acceptance.

## Build baseline

- Branch: `feature/group-storage-transfers`; discussion baseline: `db956d8e`.
- Offline Lua 5.1 regression suite: 410/410 PASS.
- XML/control contracts, manifest ordering and diff hygiene: PASS.
- Independent code review: no significant issues found.
- Implementation is not yet committed or released.
- The temporary Helm of the Veiled Heritance crafted-list exception remains.

## Observations

| Date | Observation | Evidence and interpretation |
|---|---|---|
| 2026-11-28 | Debug Key run followed by UI reload. | Author reported: "pressed debug key and reloaded ui". Read-only persisted diagnostic inspection started; the latest report has not yet been assessed. |
| 2026-11-28 | Positive initial in-game feedback. | Author reported: "this is awesome - it works really nicely indeed". Specific storage contexts/actions were not identified; do not infer that every acceptance check passed. |

## Follow-up work and checks

| Item | Status | Required evidence / next action |
|---|---|---|
| Latest persisted Debug report | PENDING | Inspect the latest DEV report read-only and record actual results, warnings or errors. |
| Bank and subscriber-bank transfers | PENDING | Confirm normal-group Deposit/Withdraw, quantities and completion feedback in applicable bank contexts. |
| House-chest transfers and routing | PENDING | Confirm both directions use the currently open chest; verify withdrawal and cursor/placement timing. |
| Panel and keybind lifecycle | PENDING | Verify both retained keys open/raise without transferring, remembered bank/chest state, dismissal without cancellation and storage-close cancellation. |
| Counts, filters and presentation | PENDING | Check flat two-line cards, zero/inactive ordering, group transfer filters and selection clearing with real data. |
| FCO marker matching | PENDING | Verify Include/Exclude membership and inactive feedback in supported storage. |
| Failed or interrupted transfers | PENDING | Confirm accurate partial totals, one concise warning and safe stopping without disturbing an unrelated cursor. Use explicit real actions, never synthetic mutations of live inventory or saved data. |
| Helm replacement | PENDING | Author must confirm a normal group handles both directions before considering removal of the temporary crafted-list exception. |
| Feature acceptance | PENDING | Explicit author acceptance after the agreed checks; retain unavailable cases and limitations. |

Read-only diagnostics are available through `/ictransferstatus` and the Debug Key.
No finding or failure has been confirmed from the initial feedback.

## Findings, decisions and fixes

### 2026-11-28 - Placement and group title icons

Author approved recording and implementing these changes:

- Place the transfer panel immediately left of the bank window, with bottom
  edges aligned, also for house chests. Reserve the panel's space before arranging
  other displaced IC panels; they move around it rather than taking its position.
  Respect screen edges, the bank backdrop and bottom keybind strip.
- Show one representative icon beside each group name on the card's title row.
  Prefer the first Include FCO marker icon (never an Exclude marker); otherwise
  use a representative matching item icon, with a generic group fallback when
  neither is available.
- Do not display multiple icons or add an icon-hover tooltip.
- Preserve transfer eligibility, action tiles, remembered-open state and X's
  dismissal-only behavior. Placement is automatic, not a new saved layout field.

Technical implementation:

- `Tracking\PanelLayout.lua`: register the transfer control as transient storage
  UI, not as a settings-backed HUD panel. During bank/house-chest obstacle
  collection, place it first beside the effective bank backdrop, bottom-aligned
  and above the keybind strip, then include its rectangle in the obstacles used
  for existing panel correction. Use existing displaced-panel placement when
  the preferred rectangle cannot clear ZOS UI/screen bounds. Do not save these
  automatic positions or change existing panel visibility/settings. Re-anchor
  on opening or changed bank/screen/panel geometry, not on every unchanged tick;
  preserve temporary manual movement and do not interrupt dragging. Its current
  rectangle still has priority after a manual move.
- `Banking\ItemTransfersPanel.lua`: register during initialization; request
  layout updates when opening/hiding and while visible so bank geometry changes
  are followed even when other HUD panels are disabled.
- `Core\FCOItemSaver.lua`: expose validated icon-only markup using FCO's existing
  `BuildIconText` API, preserving configured marker color. Treat unavailable
  external metadata explicitly, without guarding maintained internal functions.
- Reuse the already collected banking candidates for item icons, selecting
  highest quality with item-link ordering as a deterministic tie-break, as the
  tracker does. Do not rescan inventory solely for icons.
- `Banking\ItemTransfersPanel.xml`: one small icon-label before the group-name
  label; existing action columns and card height remain unchanged. No tooltip.
- Extend existing layout and panel tests for bank/chest anchoring, priority
  displacement, footer/backdrop geometry, disabled HUD panels, marker preference,
  representative item choice and empty/recycled-row fallback.

Independent review of these follow-up contracts: PASS; reviewer
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9` found no meaningful spec/plan blockers.
The author's explicit "Record all this ... and then do it" provides GO to code.

Implemented the transient priority obstacle and geometry-aware anchor, one
icon-label per card, validated FCO icon-only markup with color preservation and
deterministic item fallback. Active icon metadata failures warn explicitly once
per unchanged failure rather than silently hiding the problem. Inactive groups
retain their existing inactivity feedback.

Focused placement/icon/existing-layout tests: 31/31 PASS.
Full isolated Lua 5.1 regression suite: 416/416 PASS.
Title-icon XML/action-control contracts and `git diff --check`: PASS.
Independent follow-up code review by
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No significant issues found in the
reviewed changes." No review correction was required.
In-game layout/icon confirmation: PENDING.

For subsequent follow-ups, record the observation, verified cause, decision if
needed, actual correction, focused checks and required independent re-review.

## Closeout

In-game acceptance, final commit/merge authorization and archival remain pending.
Release work follows its separate process and is not authorized by this record.



more observations
the transfer panel doesn't 'snap' to the other panels in the same way as all the others do
it doesn't remember where it was put between reloadui

### 2026-11-28 - Shared snapping and remembered manual positions

The author approved fixing both observations: "make it so".

- Use the same docking/alignment logic as other panels. Shift-release preserves
  the exact dropped position, as it does for existing panels.
- Remember the explicit user position per character, separately for bank
  (including subscriber bank) and house chests. All chests share that position.
- Bottom-left is the default only when no position has been saved. Continue
  reserving the transfer rectangle before correcting other IC panels.
- Restore positions after reopening/reload. Automatic ZOS/screen avoidance must
  not overwrite the saved position; canceled drags must not save.
- These are manual-position fields; the earlier rule against saving automatic
  placement remains in force.

Technical contracts:

- `Tracking\ItemDatabase.lua`: optional character-owned
  `itemTransfersPanelPositions = { bank = { offsetX, offsetY },
  houseBank = { offsetX, offsetY } }`. Validate finite coordinates and context/
  position keys in every profile before constructors; reject account ownership.
  Initialize absent character maps after validation. Expose direct
  `GetItemTransfersPanelPosition` / `SaveItemTransfersPanelPosition` helpers.
  Do not copy positions with group/account profiles or add a settings-backed
  HUD panel type.
- Reuse the existing coordinate validator. Keep schema 15 only if actual
  `v1.9.0` and current-reader preservation tests pass, including profile-copy
  operations. No live saved-variable mutation is permitted by offline tests.
- `Tracking\PanelLayout.lua`: route transfer drops through the existing
  `SnapDrop` implementation using an explicit control parameter; exclude the
  moving control from its own obstacles and include the visible transfer panel
  as a snap target for other panels. On release, resolve context/profile changes
  before saving. Restore saved coordinates in preferred placement, with existing
  temporary avoidance/fallback when blocked. Do not re-anchor on unchanged ticks
  or interfere with a drag.
- Add focused existing-suite tests for snapping/Shift, canceled drags, reopening/
  reconstructed layout state, bank/chest independence, saved-position avoidance
  without writes, malformed inactive saved positions and prior-reader retention.

Independent contract review: PASS; reviewer
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9` found no meaningful blockers.

Implemented shared/reciprocal snapping, Shift drops, character-owned persisted
positions, cancel-before-save and restoration with non-writing avoidance.
Moved transfer registration to module scope while updating its drag handlers.
Reuse of the existing snap engine avoids divergent docking behavior.

Focused layout/transfer/preservation suite: 42/42 PASS.
Full isolated Lua 5.1 suite: 420/420 PASS.
Additional explicit full-profile-copy preservation checks: 4/4 PASS against
actual `v1.9.0` and current readers, in both copy directions. Schema remains 15:
both readers preserve the new positions and copies neither transfer nor erase
them. Malformed inactive positions are rejected before constructors.
`git diff --check`: PASS.

Independent follow-up code review by
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No significant issues found in the
reviewed changes." No review correction was required.
Actual in-game snap/reload confirmation remains PENDING.

### 2026-11-29 - Compact single-row groups

The author found the icon/two-line layout messy and approved trying this layout:

```text
Group name       [icon]  [W(28)]  [D(14)]
Another group    [icon]           [D(10)]
```

- One compact row per group; name, one small group icon, Withdraw on the left,
  Deposit on the right. Long names truncate with an ellipsis without squeezing
  either button.
- Use compact, equal-sized flat buttons labeled `W(quantity)` / `D(quantity)`.
  Remove action icons and the word "items"; preserve full numeric quantities.
- Keep directional columns fixed when a zero-count button is omitted.
- Add one faint full-row divider, not individual button borders.
- Empty/inactive groups retain their existing status text in the action area.
  Keep inactive sorting, icon selection and no icon-hover tooltip.
- Retain current outer window dimensions, saved positioning/snapping, count
  resolution and transfer behavior while trying the row presentation.

Technical contracts:

- `Banking\ItemTransfersPanel.xml`: 400px-wide, 38px-high rows. Name uses 190px;
  20px group icon follows it; fixed 86px-wide, 28px-high Withdraw/Deposit controls
  occupy the right side, with 6px gutters. Align name/icon/actions vertically;
  keep the name ellipsized and the action labels centered in the smaller font.
  Put empty/inactive status across the action area. Remove tile icon textures
  and add a faint bottom divider.
- `Banking\ItemTransfersPanel.lua`: use a shared 38px row pitch for anchors and
  scroll-child height. Format `W(%d)` / `D(%d)` without changing callbacks or
  candidate/count logic.
- Update existing callback/count assertions and add a focused compact-row case
  covering full large quantities, a long name and a missing Withdraw button.
  Validate actual XML direction ordering, non-overlap, ellipsis, same-line
  geometry, removed action icons and divider.

Author GO: "try that." Independent contract review found no meaningful blockers.
The W/D labels were superseded before coding by the revision below.

#### Revised action buttons - configured destination colours

The author superseded the W/D text buttons before implementation and gave GO:
"try that." Use a bag icon plus full quantity for Withdraw (left), and a bank
icon plus full quantity for Deposit (right). Colour both icon and number with
the user's configured normal bag/bank colours, not hard-coded defaults or
capacity-warning colours. Distinct destination icons, fixed columns and
tooltips identify the actions even when the user chooses identical colours.
Button tooltips say "Withdraw N items" / "Deposit N items"; the separate group
icon still has no hover tooltip.

Retain the reviewed 400px row, 38px pitch, 190px ellipsized name, 20px group
icon and fixed 86x28px action controls. Each action contains a 20px destination
texture and a small-font quantity label. Reuse
`GetProgressBarNormalColor("capacity:bag")` / `("capacity:bank")` for tinting,
and existing InformationTooltip conventions. Refresh colours on the visible
ticker without rescanning candidates. Clear owned tooltips on dismissal or
row recycling; update their quantity when a hovered button refreshes.
No candidate, transfer, positioning or saved-data changes.

Original W/D contract review: no meaningful blockers. Revised contract review
by `e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No meaningful contract blockers."

Implemented the compact XML row and shared Lua row pitch. Destination icons
and number labels use configured normal colours on refresh and visible ticks.
Buttons retain hover/pressed feedback and existing group/crafted callbacks.
Owned action tooltips refresh their quantity and clear on mouse exit, hidden
actions, zero counts or dismissal. Group-icon hover remains absent.

Validation:

- Targeted panel suite: **10/10 PASS**, including new long-name/full-quantity,
  configured-colour/no-idle-scan and tooltip-lifecycle regressions.
- Full isolated suite: **422/422 PASS**, including all Lua 5.1 compilation and
  existing XML checks. No live inventory or SavedVariables used.
- Actual XML geometry: **PASS**. Verified 400x38 rows; name x0/width190,
  group icon x196/width20, Withdraw x222/width86, Deposit x314/width86,
  status x222/width178; y3/height28 alignment, name ellipsis, 20px destination
  icons, smaller centered number labels, full-width bottom divider and unchanged
  440x520 outer dimensions. Columns do not overlap or escape the row.
- `git diff --check`: **PASS**.

Independent follow-up code review by
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No significant issues found in the
reviewed changes." No correction was required.
In-game text fitting, rendering and visual acceptance: PENDING.

### 2026-11-29 - Tighter, higher-contrast rows and quieter progress

After inspecting the actual bank screen, the author approved trying these
refinements ("lets see what that looks like"):

- Put the category icon first, then the ellipsized name, then Withdraw/Deposit.
  Give the category icon a dark backing and retain its own marker/item colours;
  it remains non-clickable and has no tooltip.
- Keep action icons and quantities together with a 4px gap. Size both aligned
  action columns from the largest visible quantity instead of the old 86px
  width. Preserve full quantities and room for long names.
- Give action buttons a dark, mostly opaque backing. Keep their existing
  hover/pressed highlights. Use configured bag/bank RGB at full opacity for
  icons, quantities and instruction icons, independently of progress-bar alpha.
  Busy buttons and unusable rows retain their existing dimmed treatment.
- Add the instruction "Click [bag] to withdraw matching items and [bank] to
  deposit them." with the actual coloured destination icons.
- Add a 12px gap before the first unusable row only when usable rows precede it.
  Retain the unusable status text, sorting and faint row dividers.
- Add whole-number percentage to the panel's existing confirmed x/y progress,
  retaining failure count. Floor the percentage; zero-total progress shows 0%.
  Remove the old HUD percentage milestones (0/25/50/75/100%). They originate
  only in the crafted compatibility queue, not normal-group progress. Retain
  normal-group confirmed completion messages and failure warnings; do not
  replace or redesign crafted transfer execution.

Technical contracts:

- `Banking\ItemTransfersPanel.xml`: keep the outer 440x520 panel and 400x38
  rows. Category backing x0/width28, icon x4/width20, name x34; actions retain
  28px height. Number labels use a single x28 anchor, left alignment and
  measured width. Add static dark action backgrounds behind the existing
  highlight Fill. Add a 40px instruction label at y44, move Status to y86 and
  the 394px Rows viewport to y114, preserving the bottom edge.
- `Banking\ItemTransfersPanel.lua`: measure full action quantities using the
  existing `SetWidth(0)` / `GetTextWidth()` convention after configuring rows.
  Shared button width is `max(52, ceil(maximum quantity text width) + 34)`;
  Deposit ends at x400, Withdraw precedes it with a 6px gap. Name ends 6px
  before Withdraw, and empty status spans both action columns. Re-anchor these
  controls only on the existing coalesced refresh, not idle ticks. Add the
  section gap to actual card anchors and scroll-child height.
  `UpdateActionColours` also formats the instruction's coloured icon markup.
  `UpdateStatus` adds floored confirmed/total percent without changing progress
  ownership. Tooltip refresh, candidate collection and callbacks are unchanged.
- `Banking\BankTransfers.lua`: remove `AttachProgressMilestones` and its sole
  call in `QueueCraftedItemTransfers`. Crafted queue entries are already silent
  per item; no replacement notifications or transfer-engine changes.
- Extend existing panel tests for measured compact widths/full quantities,
  category-first geometry, full opacity versus configured bar alpha, live
  instruction tint, conditional section gap/scroll height and percentage.
  Add a crafted-queue regression with enough items to trigger all old
  percentage milestones, proving transfers still execute without HUD messages.
  Validate real XML geometry independently; actual font fitting remains UAT.

Independent contract review by
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No significant contract blockers found."

Implemented all listed refinements without changing transfer execution or
saved data. The old crafted-queue percentage helper and its only call were
removed; normal-group confirmed completion and failure reporting remain intact.

Validation:

- Focused panel, crafted-queue and group-confirmation checks: **16/16 PASS**.
- Full isolated suite: **424/424 PASS**, including Lua 5.1 compilation.
  Offline tests do not touch live inventory or SavedVariables.
- Measured-label fixture verifies six-digit quantities fit 82px shared buttons,
  ordinary two-digit quantities use 52px buttons, columns remain aligned and
  compact buttons release space to long names. This proves sizing logic, not
  actual ESO font rendering.
- Conditional-gap tests cover mixed usable/unusable lists, all unusable,
  only usable and no rows, including exact scroll-child heights.
- Percentage checks verify 3/7 -> 42%, 7/7 -> 100%, and 0/0 -> 0%.
- Eight-item crafted deposit and withdrawal tests verify all transfer calls
  execute with no start/intermediate/final percentage HUD messages.
- Actual XML structure/geometry: **PASS**. Verified category-first ordering,
  dark backing opacity, 4px icon/number gaps, single left-aligned number anchors,
  instruction/status/viewport positions and unchanged outer dimensions.
- `git diff --check`: **PASS**.

Independent review found one confirmed issue: coloured instruction texture
markup must request colour inheritance explicitly. Verified against ESO's
`zo_iconFormat` / `zo_iconFormatInheritColor` implementations in
[globalapi.lua](https://raw.githubusercontent.com/esoui/esoui/51677bbf3d3c0ce0dd0f5aceab415478db451c10/esoui/libraries/globals/globalapi.lua).
Changed the instruction formatter to `zo_iconFormatInheritColor` and strengthened
the regression to require `:inheritcolor` on both destination textures.
After correction, the targeted **16/16** and full **424/424** suites pass.
Independent focused re-review by
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No unresolved issues found in the
correction." The finding is resolved.
Actual in-game font fitting, contrast and acceptance: PENDING.

### 2026-11-29 - Softer buttons, fixed action colours and compact header

The author rejected the preceding appearance after reloading: "that looks -
worse." Read-only inspection confirmed harsh category squares, tiny action/help
text and unused header space. The bank's default purple works in its progress
bar but not these buttons. The author approved the next iteration: "ok - next
iteration with those changes and lets see."

- Use fixed bright blue for Withdraw/bag and amber-gold for Deposit/bank,
  for both icons and quantities at full opacity. Instruction icons use the same
  colours with explicit colour inheritance. Do not read or alter the user's
  progress-bar colours; no new setting or saved field.
- Remove the category-icon backing, retaining the leading non-clickable icon,
  its own colours and no tooltip. Soften action backgrounds to translucent
  charcoal rather than opaque black; retain hover/pressed feedback.
- Increase number and instruction fonts from `ZoFontGameSmall` to `ZoFontGame`.
  Keep measured button widths, full quantities, 4px icon/number gaps, aligned
  direction columns, ellipsized names and the usable/unusable section gap.
- Measure the instruction's actual wrapped height. Show the existing progress
  row only while group or shared transfer progress exists; otherwise the rows
  follow directly after the instruction. Preserve x/y, %, failure messages,
  milestone removal, outer window geometry and remembered positioning.

Technical contracts:

- `Banking\ItemTransfersPanel.lua`: fixed blue RGB `(0.4, 0.75, 1)` and
  amber-gold `(1, 0.82, 0.4)`, alpha 1. `UpdateActionColours` uses these on
  refresh, not configured capacity colours, and no longer runs on idle ticks.
  `UpdateStatus` hides the status label when idle. Add `UpdateHeaderLayout`,
  called after instruction/status updates and before scrollbar refresh:
  instruction height = `ceil(GetTextHeight())`; initial rows top =
  `44 + instruction height + 8`. Visible status anchors there and adds 28px
  (22px status plus 6px gap). Anchor the viewport at the final rows top and
  set height to `508 - rows top`, preserving its bottom edge. All layout changes
  remain within existing coalesced refresh; idle ticks do not re-anchor.
- `Banking\ItemTransfersPanel.xml`: remove only `IconBG`; preserve category
  icon/name positions. Action BG becomes `333333`, alpha `0.65`. Number and
  instruction fonts become `ZoFontGame`; header/viewport have runtime geometry.
  Keep the outer 440x520 panel, 400x38 rows and existing action styles.
- Adapt the existing colour regression to prove fixed action/instruction
  colours ignore capacity colour/alpha changes, without idle scans or anchors.
  Add a focused header regression covering idle/group/shared progress,
  measured wrapped height, no reserved idle progress space and a constant
  viewport bottom. Verify actual XML fonts and backing changes separately.

Independent contract review by
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No significant contract blockers found."

Implemented fixed blue/gold action and instruction colours, softer action
backings, unbacked category icons and larger number/help fonts. The progress
label hides while idle; measured instruction height drives the compact header
and viewport, retaining its bottom edge. No progress-bar settings or transfer
execution changed.

Validation:

- The first focused run exposed `UpdateHeaderLayout` accidentally nested in
  `UpdateStatus`. Corrected the scope at the root; no guard or fallback added.
  Final focused suite: **13/13 PASS**, including Lua 5.1 compilation.
- Full isolated regression suite: **425/425 PASS**.
- The adapted colour regression verifies action and inheriting instruction
  colours stay fixed after capacity colour/alpha changes, without capacity
  colour reads, idle scans or header re-anchors.
- Header regression covers idle/group/shared progress, measured wrapped
  instruction height, no idle progress space, retained percentage and a
  constant viewport bottom at y508.
- Actual XML fonts/backings/geometry: **PASS**. Verified no category backing,
  soft `333333`/0.65 action backgrounds, `ZoFontGame` quantity/instruction fonts,
  4px icon/count gaps and preserved outer dimensions/row pitch.

Independent follow-up code review by
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No significant issues found in the
reviewed changes."
Actual in-game appearance and feature acceptance: PENDING.

#### Completion-alert observation during this iteration

The author supplied a screenshot of "Item transfer confirmed 2 of 2 items."
and reported that the message appeared on a small transfer but not longer ones.
Read-only tracing confirms this is the retained normal-group completion
message, not a percentage milestone. `FinishGroupTransfer` has no size gate;
crafted compatibility actions use a separate, now-silent queue. The common
message helper can also suppress duplicate/rapid HUD messages. The exact cause
for the author's longer case is not established. No completion-message or
message-limiter behavior was changed in this iteration.

### 2026-11-29 - Directional-icon trial and proposed quiet transfer notifications

The author approved the preceding appearance: "that is it - I think it looks
great." This is visual feedback, not acceptance of every storage/transfer test.
The author noted that a bank icon plus quantity can read as an existing bank
balance rather than an action and requested trying the actual deposit/withdraw
icons once. Also considered: paired action/destination icons. Try one action
icon first; retain the now-distinct blue/gold colours and compact layout.
A second icon would add width and clutter and is not part of this first trial.

Trial contracts:

- Deposit button and instruction icon:
  `EsoUI/Art/Bank/bank_tabicon_deposit_up.dds`.
- Withdraw button and instruction icon:
  `EsoUI/Art/Bank/bank_tabicon_withdraw_up.dds`.
- Preserve fixed blue Withdraw / gold Deposit, full quantities, 20px textures,
  measured aligned columns, tooltips, instruction wording, leading category
  icon, header sizing, section gap and all transfer/state behavior.
- Change only the two action textures in `Banking\ItemTransfersPanel.xml`,
  their instruction counterparts in `Banking\ItemTransfersPanel.lua`, and
  existing instruction regression expectations. Verify texture/action mapping
  in actual XML; do not change the group's representative fallback icon.

Author authorization: "Maybe try once". Contract review, implementation,
verification:

- Independent contract review by `e1d919a4-3906-4324-a9cc-2f0d9a3322b9`:
  "No significant contract blockers found."
- Implemented the two button textures and matching instruction textures;
  representative group icons and transfer behavior are unchanged.
- Focused tests: **13/13 PASS**, including Lua 5.1 compilation.
- Actual XML action/texture mapping, 20px icon dimensions and Withdraw-left
  order: **PASS**. `git diff --check`: **PASS**.

Independent follow-up code review by
`e1d919a4-3906-4324-a9cc-2f0d9a3322b9`: "No significant issues found in the
reviewed changes."
Directional-icon visual acceptance: PENDING.

#### Notification investigation - proposal, not yet implemented

The author again reported the 2-item completion HUD message and proposed
suppressing chat/HUD spam during a bulk group transfer, including Notify-enabled
groups. Read-only tracing identifies three separate producers:

- `FinishGroupTransfer` sends the success message after clearing `groupTransfer`;
  simply muting messages while its active flag is set cannot remove this toast.
- `HandleTrackedItemInventoryUpdate` emits rule/item gain notifications through
  `UserWarning`, not `UserMessage`. Its count cache must still update when
  notifications are muted, or later genuine gains can be misreported.
- Capacity notifications are coalesced and can flush after the transfer ends.
  Quieting must happen at the relevant producers/queued data, not by blindly
  muting every `UserWarning` in the shared message helper.

Proposed next scope: remove routine transfer-success chat/HUD output; suppress
transfer-generated item/group-gain and bag/bank-capacity notifications while
preserving tracker/count/baseline updates and normal notifications afterward.
Keep genuine transfer failure warnings and errors visible. Do not introduce
automatic transfers or change notification preferences.
Exact lifecycle contracts, discussion/approval and implementation: PENDING.

### 2026-11-29 - Quiet group and crafted transfers

Author GO on the proposed notification scope: "make the notification change."

Approved behavior:

- Successful normal-group transfers do not announce chat/HUD completion.
  Remove the explicit "Item transfer confirmed x of y" message; retain panel
  progress, refreshed counts and every failure/partial/cancellation warning.
- During normal-group and crafted compatibility bulk runs, quiet routine
  item/group gain and bag/bank-capacity announcements. Notification preferences
  do not change. Tracker events, counts and notification baselines still update.
- Cancel pending coalesced capacity notices before the first move and do not
  queue notices while quiet, so they cannot appear later when the run ends.
  Normal notifications resume as soon as the run finishes or is cancelled.
- Keep genuine warnings/errors, currency-amount notifications, manual banking
  and existing chest-merge behavior unchanged. No global message mute,
  timeout-based grace period, automation, schema or version change.

Technical contracts:

- `Banking\BankTransfers.lua`: add
  `IsItemTransferNotificationSuppressed()` returning true for an active
  `groupTransfer` or an active shared work item marked `quietNotifications`.
  `StartSharedTransferQueue(queue, quietNotifications)` stores the boolean and
  clears pending capacity notices after assigning quiet work, before execution.
  Only `QueueCraftedItemTransfers` passes true; chest merging retains its
  existing queue behavior. `QueueGroupItemTransfers` clears pending notices
  after assigning its operation, before refresh/pickup. Existing completion,
  cancellation, context-change and failure paths already release those
  operation references, so suppression cannot remain stuck.
  Remove only the success `UserMessage` block in `FinishGroupTransfer`;
  retain its warning and panel refresh.
- `Tracking\ItemDatabase.lua`: in `HandleTrackedItemInventoryUpdate`, gate
  only the positive-gain announcement with the suppression predicate.
  Continue resolving Notify rules and updating `itemCountsCache`.
- `Tracking\CurrencyPanel.lua`: expose `ClearPendingCapacityNotifications()`
  using the existing timer-cancel/pending-reset mechanism; reuse it from load
  suppression instead of duplicating cleanup. `NotifyCapacityChange` first
  updates its baseline, then while quiet clears pending capacity notices and
  returns false without queueing. No currency-amount or formatting changes.
- Existing test files: update group success-message expectations while checking
  actual moved quantities and retained partial/failure warnings. Exercise the
  suppression lifecycle for group/crafted success, cancellation and context
  loss, including pending-clear calls before movement.
  Add a focused production item/group notification regression proving a muted
  gain updates the cache and the next genuine gain reports only its own delta.
  Add a capacity regression in the existing standalone CurrencyPanel fixture
  proving pending timer cancellation, no delayed output, quiet baseline updates
  and accurate normal notifications after completion.
  Update fixtures that load maintained modules without their banking/currency
  dependencies; do not add runtime nil guards or change load order.

Independent contract review, implementation, targeted/full validation and code
review: PENDING. Real-game quiet-transfer acceptance: PENDING.

Independent notification contract review: no significant blockers. Implemented
the approved producer/state changes; focused Lua 5.1 validation: **43/43**.
Full-suite integration and independent code review remain PENDING.

### 2026-11-29 - Stacked source-to-destination buttons

Author direction and GO:

> 55 [bag] -> [bank]    33 [bank] -> [bag]
>
> either next to or on top of each other.
>
> implement the 'on top' one

Replace the side-by-side directional-icon trial with two stacked full routes
beside each group name, shown once:

```text
55 [bag]  -> [bank]    Deposit, top
33 [bank] -> [bag]     Withdraw, bottom
```

The quantity belongs to the source. Both routes read left-to-right; clicking
the bag-source route deposits, clicking the bank/chest-source route withdraws.
Tooltips explicitly name the action, quantity, source and destination, using
"house chest" when that is the open context. Fixed blue identifies the bag
icon/count and fixed amber-gold identifies the bank icon/count; each destination
icon retains its own location colour. Arrows remain neutral. This intentionally
replaces the previous Withdraw-left/Deposit-right order and action-colour
meaning; transfer eligibility and endpoints do not change.

Implementation contracts:

- Keep the 440x520 panel, scrolling, opacity/backings, leading group icon,
  ellipsized name, section gap, status/header layout and lifecycle.
- Change cards from 38px to 68px. Deposit occupies y3 and Withdraw y35, each
  28px tall, sharing one right-aligned action column ending at x400. Group
  icon/name and empty/inactive reason are vertically centred over the pair.
  Zero-count actions remain omitted without relocating the other direction.
- Each action has a right-aligned quantity first, then a 20px source icon,
  neutral `->`, and a 20px destination icon. Keep 4px gaps and edge padding.
  Measure the largest visible quantity once per refresh; common width is
  max(90, ceil(measured width) + 78), quantity width is common width - 78,
  and name width is action x - 40.
- XML adds Arrow and TargetIcon children to each existing action. Deposit uses
  bag then bank textures; Withdraw uses bank then bag. Retain action control
  names and click handlers. Update colour assignment, instruction, fixtures
  and directly related current documentation; do not change saved data.
- Extend existing panel tests for stacked order, measured width, names and
  scroll heights, per-location icon/count colours, instruction and contextual
  tooltips, and existing group/crafted click routing. Check actual XML anchors
  and icon mapping, then run focused/full validation and independent code review.

Independent contract review and visual acceptance: PENDING. The taller rows
intentionally trade visible group count for a self-contained action explanation.

Independent stacked-route contract review: no significant blockers.
Notification implementation review: no significant issues.

Implemented the stacked routes, contextual tooltips and location colours exactly
as above. Focused combined panel/notification/regression checks: **57/57**
(Lua 5.1), including the affected notification destination and burst tests.
Actual XML verification confirms quantity/source/arrow/destination anchor chains,
Deposit above Withdraw, correct source/destination textures and the 90px minimum
button geometry. `git diff --check` passed.

The first full notification integration run found **424/427** passing: three
existing synthetic rule tests loaded ItemDatabase without its new banking
dependency. Updated their shared fixture to supply an unmuted predicate and
restore the real predicate after every test, including failures; no production
fallback was added. All three passed in the combined focused rerun.
Added a focused chest-merge regression to verify shared non-quiet work keeps its
existing message and does not clear pending capacity notices.

Full-suite rerun, independent stacked-code/final fixture review and real-game
stacked-layout/quiet-transfer acceptance: PENDING.

Full Lua 5.1 regression rerun: **428/428 passed**, including the new non-quiet
chest-merge check and repaired synthetic rule fixtures. All addon Lua compiled.
Independent final code review and real-game acceptance remain PENDING.

Independent final code review: **no significant issues found**, covering the
stacked panel/XML, contextual tooltips, notification implementation, repaired
rule fixture and non-quiet chest-merge regression. Real-game stacked-layout and
quiet-transfer acceptance remain PENDING. No version/schema change, branch
switch, commit, staging or release action was taken.

### 2026-11-29 - Restore route graphics and fit the instruction

Real-game inspection found only quantities visible in the route buttons; source
icons, arrows and destination icons were missing. The instruction also clipped
at the right edge. This invalidates visual acceptance of the preceding build,
not the previously recorded offline results.

Author notes that most groups live wholly in one location, so fixed top/bottom
slots leave gaps; side-by-side remains a possible alternative. Author GO:
"go for a fix though with top/bottom and we'll give it a chance".
Keep the stacked layout and its fixed zero-count slots unchanged for this trial.

The XML declared each source icon before the quantity label it anchored to.
Corrected creation order to quantity, source icon, arrow, destination icon,
so every sibling anchor targets an already-created control. This uses the same
no-forward-sibling invariant already checked for the item editor and
AutoCategory footer in the offline runner. Added equivalent actual-XML
dependency-order checks for both routes; the earlier syntax/geometry checks
alone did not cover construction order.

Split the instruction explicitly into Deposit and Withdraw lines, each with its
own complete route and "matching items"; permit two label lines and keep
measuring their height before placing status/rows. Updated the panel fixture
and existing instruction/header expectations. No transfer, notification,
colour, row-size or saved-state changes.

Focused validation, independent fix review and real-game rendering check:
PENDING. The game was outside storage during the follow-up observation; no
commands, reload or inventory actions were sent to it.

Focused validation: **13/13 passed** (Lua 5.1), including actual XML anchor
dependency-order assertions before suite selection and compilation of every
addon Lua file. A read-only XML regression probe accepts both corrected routes
and rejects the original Icon-before-Text order in each.
Pylance reported no syntax errors in the updated Python runner.
`git diff --check` passed. Independent fix review and actual post-reload
rendering remain PENDING.

Independent correction review: **no significant issues found**. Ready for the
author's post-reload top/bottom visual trial; actual rendering and broader
feature acceptance remain PENDING.

### 2026-11-29 - Keep the routes, return to side-by-side

Author feedback:

> the buttons are perfect. they say what they mean.
>
> they need to be side by side and maybe we can steal a little more width from
> each of them? (have a look)
>
> the tooltips are too long. withdraw 11 or deposit 23 is fine

Read-only real-game inspection confirms the route graphics now render and both
instruction lines fit. The author approves the route meaning/appearance, not
the stacked arrangement or full feature acceptance.

Keep quantity, coloured source icon, neutral arrow and coloured destination
icon unchanged; put Deposit (bag -> bank) on the left and Withdraw (bank -> bag)
on the right, in 38px rows. Both actions stay 28px tall at y3; restore 28px
group icon/name/reason heights. Preserve fixed direction slots, omitted
zero-count actions, 6px between buttons, the two-line instruction, tooltips'
ownership/refresh and every transfer/notification behavior.

Trim only spacing, not font or icon sizes: change both edge paddings and all
three internal gaps from 4px to 3px. This saves 5px per button. Common width
becomes max(85, ceil(largest visible quantity width) + 73), with quantity width
common width - 73. Deposit starts at 400 - 2*width - 6, Withdraw at 400 - width;
name width is Deposit x - 40, and empty/inactive reason spans both action slots.
Preserve the corrected XML dependency order (Text before Icon before Arrow
before TargetIcon); update actual XML minimum geometry accordingly.

Tooltip text becomes exactly `Deposit <quantity>` / `Withdraw <quantity>` in
both bank and house-chest contexts. Update existing panel expectations and
current spec/publishing/TODO text; retain historical approval/results above.
Validate measured widths, fixed columns, compact scroll heights, refreshed
short tooltips, actual XML geometry/dependency order and click routing.

Independent contract review, implementation/validation and code review:
PENDING. Real-game side-by-side acceptance: PENDING.

The initial side-by-side contract review found no significant blockers.
Before runtime implementation, the author clarified:

> I want the second button to be reversed!
> [bag] <- [bank] 2
>
> or [bag] <- 2 [bank] (not sure yet)
>
> I'll see what looks right when they are next to each other

Use the fully mirrored first variant provisionally, for the next visual trial:
Deposit `55 [bag] -> [bank]`, Withdraw `[bag] <- [bank] 33`.
The author may move the withdrawal quantity before the bank icon after seeing
the pair. Retain all previous compact-row, 5px-spacing reduction and short-tip
contracts; this supersedes only the withdrawal route's visual order.

Keep semantic child names: Icon is the source bank, TargetIcon is the destination
bag. Declare withdrawal children in dependency order TargetIcon, Arrow, Icon,
Text. Anchor the bag at x3, Arrow after the bag, bank after Arrow and quantity
after bank, each with 3px gaps. Left-align the final quantity to keep it next
to its source; Deposit's leading quantity remains right-aligned. Arrow text is
`<-`. Both buttons still measure quantity width plus 73px. Update the second
instruction line to bag <- bank. XML tests must check each direction's own
dependency chain; do not reintroduce forward sibling references.

Mirrored-route contract review and implementation: PENDING.

Mirrored-route contract review: no significant blockers. Implemented both
compact aligned columns, fully mirrored withdrawal graphics/instruction and
short tooltips; preserved all transfer and notification behavior.

Focused validation: **13/13 passed** (Lua 5.1), with every addon Lua compiled.
Actual XML checks confirm both dependency chains, the opposite arrow directions,
quantity alignment beside each source, 85px minimum button widths (5px saved
per button), y3 alignment, 6px column gap and right edge x400.
Pylance found no syntax errors in the updated runner; `git diff --check` passed.
The last full-suite baseline remains **428/428**, before this layout refinement.
Independent implementation review and real-game mirrored-layout acceptance:
PENDING. Quantity-before-bank remains an alternative, not implemented.

Independent mirrored-layout implementation review: **no significant issues
found**. Ready for the author's post-reload side-by-side trial. Real-game
mirrored-layout and quiet-transfer acceptance remain PENDING.

### 2026-11-29 - Header help sentence only

The author approved the mirrored buttons' meaning and colours, then clarified
that only the help sentence at the top should change. The author paused work
for discussion and explicitly confirmed the scope before GO: "carry on".

Use exactly:

```text
Click [bag] <- [bank] to withdraw and [bag] -> [bank] to deposit items.
```

One short line with muted grey text and neutral inline icons, not blue/gold
button colours. Removed colour markup from the instruction only; its 16px
icons inherit the grey label colour. Limit the instruction to one line.
No group-row, button colour/opacity, count, tooltip, transfer or progress-label
changes. Existing header-layout logic remains unchanged.

Updated the existing instruction/header expectations while retaining their
checks for button colours, compact rows and transfer progress. Focused tests,
independent review and the real-game help-line check: PENDING.

Focused verification: **13/13 passed** (Lua 5.1), including the exact single
sentence without blue/gold colour markup, unchanged button colours/rows and
retained transfer progress. Actual XML confirms grey instruction text with the
original font and single-line dimensions. `git diff --check` passed.
Independent review and post-reload visual acceptance remain PENDING.

Independent header-only review: **no significant issues found**. Ready for
the author's post-reload check of the short muted help sentence; actual visual
acceptance and broader feature acceptance remain PENDING.

### 2026-11-29 - Footer help and readable quantities during transfers

Author feedback:

> its too muted now, but a lot better. move it to the bottom and brighten it a bit
>
> during the transfers, the buttons are disabled and you can't see the numbers changing

Keep the agreed single help sentence and neutral icons, move it to the panel's
fixed footer, and brighten only its grey from 999999 to BBBBBB. Keep action
colours, route order, quantities, short tooltips and group-row dimensions.

Keep quantities at full brightness during normal and shared bulk transfers;
continue dimming route graphics/backings and rejecting conflicting clicks.
This fixes the parent action's current 0.45 opacity dimming its quantity too,
without re-enabling transfers or introducing per-group active-row state.

Contracts:

- Anchor Instruction BOTTOMLEFT at x16/y-12. Its width remains 400 and its
  current single-line height is retained. Reserve 8px above it for the list.
- Rename the existing private header-layout helper to UpdateContentLayout;
  status/list start at y44, with the same 28px status allowance while active.
  The viewport ends at `508 - instructionHeight - 8`. Keep the existing
  single-line sizing behavior; no group-row/column layout changes.
- ConfigureTile keeps parent/text opacity 1. Apply the existing busy 0.45
  multiplier only to Icon, TargetIcon, Arrow, BG and Fill, including hover/
  pressed Fill feedback. Restore their idle opacity on the next refresh.
  Retain the live group/shared busy checks and warning before dispatch.
- Extend the existing layout test for reserved footer space and retained group/
  shared progress. Add one focused busy-action regression: changing quantities
  remain fully bright, route graphics remain dim, both clicks remain blocked
  for group/shared work, and idle actions recover normally. Extend only the
  directly dependent BG fixture controls.
- Check actual footer XML anchoring/grey, focused panel tests and independent
  review. No transfer-engine, saved-data, version or schema changes.

Independent contract review found no significant blockers. Implementation
matches the contract; header and row visuals share the same progress snapshot.
Combined targeted checks: 31/31 passed in Lua 5.1, including actual XML fixed-slot
geometry, active normal/crafted identities, wrong-profile/chest-merge dimming,
live quantities, all blocked actions, idle restoration and banking lifecycle.
Python syntax and whitespace checks passed. Independent final code review and
the final shared-snapshot cleanup review found no significant issues.
The final targeted rerun also passed 31/31.
Author feedback: "this is our cleanest ui yet. I particularly like the buttons."
A possible very light button border and broader look-and-feel reuse are deferred
discussion ideas, not authorized changes.
Real-game footer/active-transfer readability acceptance: PENDING.

Independent contract review: no significant blockers. Implemented the footer
placement/brightness and quantity-only opacity protection as specified.
Focused verification: **14/14 passed** (Lua 5.1), with all addon Lua compiled.
The busy-action regression verifies changing full-brightness quantities,
blocked Deposit/Withdraw clicks during both group and shared work, and restored
idle graphics/actions. Existing progress/route/tooltip checks still pass.
Actual XML checks confirm brighter neutral grey, fixed bottom anchoring and
8px separation from the scrolling list. `git diff --check` passed.
Independent implementation review and real-game acceptance remain PENDING.

Independent footer/readability implementation review: **no significant issues
found**. Ready for the author's post-reload check; actual footer appearance and
active-transfer quantity readability remain PENDING.

### 2026-11-29 - Fixed header slot and active-group contrast

Author selected the final proposed arrangement and gave GO: "do that".

- One fixed header line shows instructions while idle, or existing progress
  during a transfer. Keep one blank line below either so the list never moves
  when work starts/finishes. Instruction/progress text is fully bright; only
  instruction icons stay neutral grey.
- Both buttons in the active group stay full contrast, because both quantities
  change. All other groups' buttons dim. Actions remain blocked during work.
- Normal-group identity includes profile as well as rule key; do not highlight
  a same-key group in another profile. The crafted compatibility row is active
  only for its crafted shared queue, never for unrelated chest merging.

Contracts:

- Keep Instruction and Status at y44 in the same 400x22 slot. Toggle their
  visibility in UpdateStatus; preserve existing confirmed x/y/percentage/failure
  and shared-work text. White label text; wrap only instruction icons in BBBBBB
  colour markup. Both labels remain one line.
- Remove the dynamic content-layout helper. XML reserves the slot plus a 22px
  blank line: viewport y88, height420, bottom508 in every idle/active state.
  No other row/column/route/tooltip/placement changes.
- BankTransfers adds the operation profile to GetGroupItemTransferProgress and
  exposes IsCraftedItemTransferRunning. Rename the private shared-work
  quietNotifications flag/parameter to crafted: true only from the existing
  crafted endpoint. Use that identity for the readonly getter and existing
  notification suppression/queue-start pending-clear behavior, unchanged.
- Refresh reads progress and crafted-work identity once. Active normal rows
  match profile/rule key; active crafted row matches the explicit crafted
  getter. ConfigureTile receives whether its row is dimmed. Parent opacity is
  0.45 only for other rows during work; restore child opacity to normal so the
  active row is completely bright, not double-dimmed. Existing live busy checks
  still block every click.
- Update existing tests: actual XML fixed/shared header geometry; no viewport
  re-anchoring across idle/group/shared progress; normal active row versus other
  groups, wrong-profile matching, crafted row versus chest merging, both blocked
  directions and idle restoration. Extend banking lifecycle/chest tests for the
  crafted identity and normal profile ownership. No live inventory/saved-data
  tests or schema/version change.

Independent contract review, implementation and validation: PENDING.
Real-game fixed-header/active-group readability acceptance: PENDING.
