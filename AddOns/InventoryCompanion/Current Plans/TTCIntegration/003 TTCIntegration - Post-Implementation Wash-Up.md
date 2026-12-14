# TTC integration: post-implementation wash-up

Status: PAUSED - Debug Panel work next; remaining in-game acceptance pending
Spec: [TTC integration spec](<001 TTCIntegration - Specification.md>)
Plan: [TTC integration plan](<002 TTCIntegration - Implementation Plan.md>)

## Remaining Work

- **W9:** Correct the guided-test withdrawal verification, representative
  threshold selection and explicit visual expectations before resuming it.
- **W10:** Investigate the repeat-run diagnostic warning-count failure.
  Neither item is evidence of a demonstrated TTC product defect.

## Process and acceptance

| ID | Pending step |
|---|---|
| P4 | After Debug Panel work, resume the remaining checks, record results, and obtain explicit TTC feature acceptance. |
| P5 | Complete feature closeout and archival under the feature process. |
| P6 | Remove the temporary guided harness and restore the normal Debug Key after testing. |

### In-game acceptance checks

Status: PARTIALLY COMPLETE; remaining approvals, checks and feature acceptance
are pending. W2, W3 and W5 supersede the
full-slot valuation and Treasure wording in the original spec and plan.
Record actual observations and any unavailable cases; do not infer passes.
Prepared DEV runtime identity:
`145B68B0BBAED34442CE484DB0A99E3D12ACDE0DD3E8EFBD24C416845CF0557D`.
This is not a test result; recalculate if runtime files change.

**Preparation:** Save current settings by logging out or reloading, then run
`.\Project\Publishing\PackageRelease.ps1 -Action Backup` and verify the
timestamped backups, including the DEV global and schema. Resolve missing
source-file warnings before testing. Enable the DEV installation only, with TTC and
AutoCategory available. Do not reuse the previous TTC-enabled DEV build
with changed saved data unless a compatible verified backup is restored.
The Debug Key temporarily runs the guided session below; `/ictest` still
runs normal diagnostics. Keep any test groups and
changed thresholds identifiable so they can be removed or restored.
Changing normal-profile settings or inventory, ordinary transfers, and
the destructive Turn Off check need explicit authorization before execution.

#### Guided session setup

Paused on 13 December 2026. Do not rerun the current guide to chase its known
verification/UX defects while the Debug Panel is being specified. The current
runtime is checkpointed, not accepted as a completed feature.

Tim authorized guided setup on 12 December 2026, then explicitly requested
automatic execution of everything programmable (W7).
After the independent review, `/reloadui` to load it, enable TTC and AutoCategory
with prices available, then press Debug and accept the one-time in-game
confirmation for temporary settings changes and a one-item Craft Bag round trip.
This confirms intent; it is not another setup/test press.
If startup is blocked, the guide now reports `BLOCKED` as an error, names only
the actual failed prerequisites and records their runtime states. It stops
intercepting Debug rather than repeating generic instructions; the next press
runs normal diagnostics. `/icttcguide start` explicitly retries the guide.

On that first press the guide records original settings/mode, tests all six
price choices, threshold crossings and invalid input through production APIs,
tests Suspend/Resume, restores those settings, then selects real items and
applies temporary thresholds automatically. Samples and thresholds are shown
in chat, not just recorded. It activates TTC mode and opens inventory itself.
Later presses request only visual confirmation and an actual personal-bank
visit. Bank closure, reopening inventory, the selected one-item Craft Bag
withdrawal/return, mode deactivation and settings restoration are automatic.
Moves use the existing transfer helpers, verify exact totals asynchronously,
and never resend a timed-out request. No test groups are created. Missing
samples, free slots, safe items or verifiable rows remain PENDING.

Each press retains a cumulative diagnostic report. `/icttcguide cancel`
restores settings/mode and safely returns the selected item, waiting for an
already-requested move to settle. `/icttcguide start` arms a fresh session.
Do not reload/logout mid-session: progress is memory-only. Finish or cancel,
and the guide reloads UI automatically to persist its report after verified
restoration. Failures restore settings and return the item when its state is
known safe. An uncertain timed-out move or restoration failure stops explicitly
with recovery instructions instead of retrying or claiming success. Inventory row-data checks
are distinguished from the author's instructed visual confirmation.
As with an ordinary reload, saving the report resets the transient TTC mode.

On-disk backups were hash-verified before setup:
`SavedVariables\InventoryCompanion_DEV-20261212-205552657Z.lua`
(DEV global, schema 17; SHA-256
`A7A0E5339C409C87C70EF531854DC0D92DC56F3795AA44C524FAC3C6B522B409`)
and `SavedVariables\InventoryCompanion_RELEASE-20261212-205552657Z.lua`
(the release file contains diagnostic data only; SHA-256
`345D13D569688B0E5EC364AD3D837ECACF1AD39913CEDB5C36D66F67F616E0F3`).
These preserve the last on-disk state, not subsequent unsaved gameplay changes.

Fresh W7 backups were also source/hash-verified at 21:57:55 UTC:
`SavedVariables\InventoryCompanion_DEV-20261212-215755070Z.lua`
(DEV global, schema 17; SHA-256
`EB96C5AEAA8E58E6F506F5D1B24F076776F4CC4565697E2663FB74FB660F96DE`)
and `SavedVariables\InventoryCompanion_RELEASE-20261212-215755070Z.lua`
(SHA-256 `574786F1120B4B3AE72C146171BCD4E149A5524DC2D5362F7325BD750B360D9A`).
These are on-disk snapshots, not unsaved in-memory settings.

#### Outstanding checks

| # | Check | Expected result |
|---|---|---|
| 2 | Settings and thresholds | First press: automatic real-item threshold selection, neighbor adjustments, API invalid-input rejection and restoration. Rendered controls/warnings remain below. |
| 3 | Slot values and group filters - remaining cases | Guided: compare capped values and bands with independent TTC records for real slots, all TTC filters, Valuable/Jackpot Include OR and Exclude veto. Select a safe one-item Craft Bag withdrawal/return when it changes the new backpack stack's band. Record unavailable bands and non-200 maxima. |
| 5 | Temporary view | Guided: compare independent expected bands with AutoCategory's matching API and populated active inventory row data; request visual heading confirmation and verify mode-off preserves saved normal order and group rules. |
| 6 (inventory/bank) | Keyboard continuity | Guided: backpack/Craft Bag inventory, personal bank and back, retaining TTC mode; inspect categories in the requested screens. Other contexts/lifecycle cases remain below. |
| 7 | Dependency and prices | Guided: all six price choices against independent TTC records, Unknown/No Data if present, Suspend makes TTC conditions inactive, Resume reactivates them; preserve original settings. Actual dependency loss remains below. |
| 2/5 (visual remainder) | Settings controls, defaults, labels and keybind text | Leave until after guided checks: inspect configurable defaults (50g/1,000g/100,000g), actual edit-box invalid-input warning and `TTC Mode: Activate`/`TTC Mode: Active`. API rejection/stored values do not prove control callbacks, warnings or rendered labels. |
| 4 | Tracker and Summary | Leave until after guided checks: inspect rendered counts and TTC icon, including after quantity changes. Valuation is capped but counts retain full holdings. The guide's classification/row checks do not prove these separate panels. |
| 6 (other cases) | Other contexts and lifecycle | Leave until after guided checks: house chest, guild bank, furniture vault, smithing, universal deconstruction, trade/stores, Quest exclusion, reload/logout/profile and actual dependency loss. These need separate contexts/setup; reload also ends the memory-only guide. |
| 8 | Notifications and bank/chest transfers | Leave until after guided checks and separate authorization: configure a notifying TTC group and verify delivery plus an ordinary bank/chest transfer. The guide creates no normal-profile groups; its manual Craft Bag move is not a bank-transfer test. |
| 9 | Turn Off and migration | Leave until the end: destructive all-profile Turn Off needs separate authorization/verified backups. Actual older-schema migration remains a release-candidate check, not a DEV substitute. |

#### Completed checks

| # | Check | Result and evidence |
|---|---|---|
| 1 | Debug Key | PASS: persisted report sequence 27, 12 December 2026 at 20:42:43 UTC, recorded 118/118 passed on `InventoryCompanion_DEV` 1.10.1 after W5. Both TTC-specific tests passed; no failed tests. |
| 3 (Craft Bag only) | Oversized Craft Bag valuation | Author-confirmed after W5 on 12 December 2026: "craftbag stacks look good." The other slot-value and group-filter cases remain outstanding above. |
| 3 (withdrawal only) | One-item Craft Bag withdrawal | On 13 December 2026 Tim confirmed: "the one item did withdraw." Report 35 recorded the Craft Bag decreasing from 5,454 to 5,453, but the guide reported zero matching backpack items and failed verification. The physical withdrawal is confirmed; item return and category verification are not. |
| 5 (switching only) | TTC/normal mode switching | Tim reported switching between TTC and normal and that it seemed fine. Exact item placement was not established by the vague visual instructions; that portion remains outstanding. |

These results do not imply completion of the remaining manual acceptance
checks or real older-schema migration testing.

## Issue List

### W9: Guided-test verification and visual expectations

**Report:** On 13 December 2026 Tim reported thresholds so low that practically
everything became Jackpot, unclear instructions to decide whether the display
"looked right", and a failed test even though the one item withdrew.
Report 35 contains the failed withdrawal assertion: Craft Bag 5,454 to 5,453,
matching backpack count zero, transfer helper idle. It also records successful
restoration of original TTC settings. The guide's preceding scan counted
513 Jackpot, one Trash and one Valuable among 515 priced slots.

**Pending correction:** Verify resource identity/counting across Craft Bag and
backpack rather than assuming identical item-link strings; the existing
transfer helper already checks backpack counts by item ID. Exact-link mismatch
is a hypothesis, not yet a proven destination-link comparison. Choose
representative thresholds instead of the first three cheapest samples, and
name concrete items, expected headings and values for visual checks.
The physical withdrawal is author-confirmed; the return remains unverified.
No implementation change for W9 is included in this checkpoint.

### W10: Repeat-run diagnostic warning assertion

**Report:** The persisted normal diagnostics include report 36 at 118/118,
followed by repeated failures of "Item filter facts are lazy shared and
preserve unknown results": expected two warnings, observed zero. Investigate
warning-report isolation/repeated-run behavior before treating this as a
runtime filter defect. No W10 fix is included in this checkpoint.

### W8: Startup blockers were disguised as instructions

**Report:** On 13 December 2026 Tim reported repeated instructions to use
"keyboard mode" and enable integrations that were already enabled. The guide
actually used a combined prerequisite-failure branch, not a test step, and
gave no evidence identifying the failing predicate. Keyboard mode means ESO's
keyboard/mouse UI rather than its controller UI; it was mentioned even when
an unrelated predicate failed.

**Correction:** Startup now gathers only failed checks, labels the message
`BLOCKED` using the error notification path, records actual TTC/AutoCategory/
input-mode states in a diagnostic report, and stops the repeating interception.
No settings or items are changed on a blocked start. The next Debug press runs
normal diagnostics; an explicit start command retries. The wash-up template
now distinguishes startup blockers from actionable test instructions.

**Verification:** The guide/Debug routing suite passed 19/19 under Lua 5.1;
addon Lua syntax and `git diff --check` passed. A focused regression exercises
controller mode, AutoCategory's own toggle, missing TTC price data and pending
IC integration independently, including already-enabled TTC and unchanged
settings/items. Independent review (`ttc-w8-startup-review`) found no significant
issues. This corrects the misleading reporting/loop, not an as-yet-unidentified
runtime prerequisite. The subsequent guide ran through inventory, personal-bank
and withdrawal stages, so startup is no longer the observed blocker. Its
original failing prerequisite was not identified; do not invent a root cause.

### Pause and checkpoint decision

On 13 December 2026 Tim reported that the addon appeared to be working fine
and prioritized a dedicated Debug Panel before the next release. His
observations support recording the demonstrated issues as test-guide problems,
not claiming either that TTC has no bugs or that all acceptance checks passed.
He authorized committing all current work on `feature/ttc-integration` and
creating a separate panel branch from that checkpoint. TTC acceptance,
the selected item's return, W9/W10 and release approval remain pending.

### W7: Automate programmable acceptance work

**Report - what it is:** The first guide unnecessarily asked Tim to set
thresholds and repeated other programmable changes across manual steps.
Tim requested that the guide ask only for things the addon cannot perform,
and perform all non-interactive setup/settings/recording on the first press.

**Solution and implementation:** Updated the wash-up template and in-game
test reference first. The guide now uses the TTC setters/lifecycle APIs,
AutoCategory mode API, scene navigation and existing Craft Bag transfer
helpers. It records/restores original settings and mode, shows selected
sample names in chat, and distinguishes API checks from unverified UI controls.
A one-time in-game confirmation protects actual saved-setting/item mutations.
Only the banker interaction and visual observations require the author.
Cancellation/failure restores settings; known-safe item cleanup is automatic,
while uncertain transfer state remains explicitly unresolved without retry.
Successful completion/cancellation reloads UI to persist the reports.

**Verification:** Independent review (`ttc-w7-automation-review`) found a
four-second guide timeout shorter than the transfer helper's ten-second
timeout, plus a full inventory rescan per Craft Bag candidate. Both were
verified and corrected: polling now waits while the helper is busy and
applies its idle grace only afterwards; candidate selection aggregates totals
once from the existing scan. Regressions cover a delayed transfer beyond the
old limit and a 200-candidate scan-count bound. Focused independent re-review
(`ttc-w7-corrections-review`) found no significant residual defects.

The TTC/Debug/Craft Bag suite passed 58/58 under Lua 5.1; all addon Lua syntax
was checked and `git diff --check` passed. Tests include same-first-press
setup, explicit mutation confirmation, original-mode/unrelated-data
preservation, cancellation during a pending move, known-safe failure cleanup,
unsafe-item skips, timeout without retry, row/price evidence and automatic
report persistence. Actual in-game results remain pending.

### W6: Guided multi-press acceptance checks

**Report - what it is:** Tim requested Debug Key checks for the outstanding
acceptance cases, giving HUD/chat instructions on each press and selecting
suitable real items rather than prescribing holdings the author may not have.
Cases unsuitable for this workflow must remain at the end of Outstanding.

**Solution (plan, implementation authorized by Tim):** Add a temporary,
memory-only guide. Read inventory and TTC records independently, instruct
manual context/settings/item changes, verify each measurable result on the
next press, and retain cumulative evidence with explicit pending/failure
states and recovery instructions. Keep inventory movement manual and
separately gate destructive cleanup/migration. Document this setup pattern
in the post-implementation wash-up template and in-game test reference.

**Brief record of the setup:** Added `Core\TTCGuidedTests.lua`, manifest loading
and temporary Debug Key routing. The guide covers the portions listed above;
it does not claim whole-check completion from partial evidence.
Focused TTC/routing tests passed 39/39 under Lua 5.1, with addon Lua syntax
checked. Tests exercise full progression, wrong-context/move retries,
independent valuation and row-data failures, unavailable samples, cancellation,
report-save failures and return to normal Debug Key behavior after completion.
Independent review (`ttc-w6-guide-review`) confirmed two evidence issues:
price-choice passes without preferred-price examples, and move passes that
did not distinguish a missing affected inventory row. Both were corrected.
Unavailable preferred prices now remain PENDING (observed Average fallback
is recorded separately), and move quantity/API checks are separate from
affected-row evidence; a missing row remains PENDING. Focused re-review
(`ttc-w6-evidence-rereview`) also identified stale same-slot rows being
accepted without checking item identity. Rows now need a matching item link;
missing identity remains PENDING and a mismatched identity fails explicitly.
Three regression tests cover these findings. The TTC/Debug routing suite
passed 42/42 under Lua 5.1, including actual AutoCategory readiness and
matching, missing and stale row identities. Final independent re-review
(`ttc-w6-row-identity-review`) confirmed the correction with no findings.
Actual guided-session results remain pending.

### W5: Cap valuation at the maximum sellable stack size

**Report - what it is:** Craft Bag slots can hold more than the item's normal
maximum stack size. Tim reported holdings of approximately 2,500 items being
classified as Jackpot because valuation uses the entire holding, although
only one normal stack can be sold at a time. Valuation must use the actual
quantity capped at the item's maximum stack size, rather than the uncapped
Craft Bag holding.

**Solution (plan, implementation authorized by Tim):** Capture both actual quantity and maximum stack
size from the existing `GetSlotStackSize(bagId, slotIndex)` call and calculate
`unitPrice * math.min(actualQuantity, maxStackSize)`. Prefer the reported
maximum over a hard-coded 200 so items with a different maximum are handled
correctly. Retain the unit-price cache; no extra API call or cached quantity
is needed. Validate both API outputs at the boundary. Apply the shared
valuation consistently to TTC filters and the temporary category view.

Verify quantities below, equal to and above the reported maximum, including
an oversized Craft Bag holding, a non-200 maximum, and quantity changes with
a warm price cache. Update directly related valuation wording and acceptance
checks when implementing.

**Brief record of the fix:** Implemented the shared valuation cap and explicit
validation/reporting for invalid maximum stack sizes. Unit-price caching and
full tracked quantities are unchanged. Updated settings help, the manual,
changelog and acceptance checks. Offline coverage includes below/equal/above
maximum quantities, oversized Craft Bag holdings, non-200 limits, legitimate
Jackpot values, malformed limits, warm-cache changes, prepared/incremental
group matches and the ordinary AutoCategory predicate used by the TTC view.
The focused TTC suite passed 32/32 under Lua 5.1, with addon Lua syntax checked.
Independent review (`ttc-w5-review`) found no significant issues. On
12 December 2026, Tim reported "craftbag stacks look good" after this fix,
confirming the observed Craft Bag behavior. The subsequent persisted Debug
Key report, sequence 27 (12 December 2026, 20:42:43 UTC), passed 118/118 on
DEV 1.10.1, including both TTC-specific tests, with no failed tests.
The remaining acceptance cases are not implied by this Craft Bag confirmation.

### W4: Repair normal Debug Key test isolation

**Report - what it is:** Persisted DEV report sequence 25 (12 December 2026)
recorded 89/118 passed. Both TTC-specific tests passed. The currency-resource
test lacked schema-17 Summary order setup and still tested legacy ordering.
The event diagnostic then tried to deep-copy ESO's SavedVariables interface,
including its methods, rather than its underlying data. This interrupted
restoration of the synthetic profile and caused 27 later notification failures.

**Solution (plan):** Tim authorized harness fixes. Initialize synthetic
Summary order, exercise the appropriate schema's resource ordering, and take
detached snapshots of the account and character data before the event test
changes runtime state. Preserve normal-profile data and fail explicitly for
unsupported interface shapes. Do not edit saved settings to mask test defects.

**Brief record of the fix:** Implemented the harness changes and regression
coverage using ESO-shaped interfaces with methods and backing tables.
Focused diagnostic regressions passed 5/5; the affected event, currency,
capacity, progress-bar and Summary tests passed 42/42 under Lua 5.1, with
addon Lua syntax checked. Independent review (`ttc-w4-harness-review`) found
no significant issues. Persisted in-game Debug Key report sequence 26
(12 December 2026, 20:23:36 UTC) passed 118/118 on DEV 1.10.1, including
the previously failing currency-resource and event-listener tests and both
TTC-specific tests.

Before changes, manually copied the current DEV schema-17 file to
`live\SavedVariables\InventoryCompanion_DEV-schema17-before-debug-fix-20261212-192208053Z.lua.bak`.
Source and copy SHA-256 matched:
`AB34BA947A0488FED5CD9B1E5436A487B64F65F55F2ED7A538FED6AFF5051782`.
No live SavedVariables file was edited or restored.
The genuine DEV backup `SavedVariables\InventoryCompanion_DEV-20261205-001610808Z.lua`
declares `InventoryCompanion_SavedVariables_dev` and schema 16; this identifies
a candidate, not a completed migration test. Tim deferred actual v16-to-v17
migration testing for the other feature to release testing. That release
requirement remains pending; neither the existing v17 data nor offline tests
substitute for restoring and migrating an actual older-schema backup.

### W3: Clarify TTC mode keybind

**Report - what it is:** The On/Off text can be read as a status when it is
intended to communicate activation.

**Solution (plan):** Show `TTC Mode: Active` while the mode is active and
`TTC Mode: Activate` when it can be activated.

**Brief record of the fix:** Updated the inactive and active keybind labels.
The focused keybind tests passed 3/3. Independent review (`ttc-w3-review`)
found that the proposed checklist omitted logout, profile change and the
timestamped backup command; these were added and focused independent
re-review found no significant issues. In-game acceptance is pending.

### W2: Useful inventory valuation

**Report - what it is:** Potential full-slot value can overstate the value of
what the player actually holds, especially for items that are difficult to
obtain in full stacks.

**Solution (plan):**

1. Use actual slot value: the selected TTC unit price multiplied by the
   quantity currently in the slot, rather than its maximum stack size.
   Apply this consistently to TTC group filters and the temporary view,
   including craft-bag holdings.

Keep the existing Trash, middle bands and No Data, their thresholds, ordering
and group-filter behavior. Rename the user-visible Treasure label to
**Valuable** and preserve the existing saved filter identity. Add **Jackpot**
as a separate band and filter with a configurable minimum defaulting to
100,000g. Trash, Valuable and Jackpot thresholds remain configurable and
adjust adjacent thresholds to prevent overlaps. Valuable covers the
sell threshold up to Jackpot. A group can include both filters to match
Valuable or Jackpot; existing Exclude precedence still applies. Update labels
and documentation that say "full slot" to describe actual slot value instead.

Quantity changes can move a slot between bands. The cache and inventory
refresh paths must reflect the current quantity, including when identical item
links appear in different-sized stacks. Verify different quantities, quantity
changes, threshold boundaries and craft-bag quantities offline; actual
in-game updates remain an acceptance check.

**Caching decision:** Tim chose option 2: cache the selected TTC unit price
by item link and calculate the band using the current slot quantity.

The options considered were:

1. Do not cache; look up the TTC price and slot quantity for each match.
2. Cache the per-item price; read the current slot quantity for each match.
3. Cache the resulting slot band and update it during scans or slot updates,
   taking care that matching sees current data.

The temporary read-only Debug Key investigation compared option 1 with
option 2's cold and warm price cache on all occupied slots in the scanner's
accessible bags and any open guild bank, house bank or furniture vault. It
measures one and three passes over the same slots, with ten scans per pass
and three samples, and reports lookup counts and classifications. Each
complete workload is timed synchronously with one start and end reading,
avoiding per-chunk rounding. A cold-start pass begins with an empty cache;
its subsequent scans use the warmed cache.
Tim accepted a possible brief game pause for this one-off investigation.
The timing covers price lookup, slot quantity and the existing band calculation,
not the full matcher or UI refresh. Separately time the current matcher with
one Treasure filter across the same slots, cold and warm. It used the prior
full-slot valuation and link-keyed band cache, so it is a baseline rather than
an implementation of option 3. It detects valuation failures and verifies
that the cold matcher values each distinct link and warm matcher passes have
no cache misses. Jackpot was not yet implemented.
The probe cleared and repopulated the in-memory band cache and wrote a
diagnostic report; it changed neither inventory nor normal settings.
Option 3 was not benchmarked.
The original capped Debug Key probe passed focused independent review
(`ttc-implementation-review`, no significant findings); the offline suite
passed 602/602 tests with Lua 5.1 syntax checked both before and after the
probe was extended. Focused re-review of the extended probe by the same
independent reviewer found no significant issues. Reviewed Git blobs:
`Core\Init.lua` `7038fff6abd74e4f34493e893b2e597d264d0673`;
`Project\Tests\TrackerPanelTests.lua`
`3d5ca4acfed5f9033183adcdcf0c1a07f5368d47`.
Those reviews cover the earlier frame-sliced probe, not the subsequent
synchronous timing change.

The synchronous probe's independent review (`ttc-probe-review`) identified
that a failed offline test could leave its stubs installed for later tests.
The test now restores them before rethrowing failures; focused independent
re-review found no significant issues. The full offline suite passed 602/602
before that test-only fix, and the focused TTC timing test passed afterward.
Reviewed Git blobs: `Core\Init.lua` `0ed044d897047d1bfe8dbc66456a53b029bbf50a`;
`Project\Tests\TrackerPanelTests.lua` `740571517128b78679754b4097ae0f42a9810408`.
The ten-scans-per-pass revision passed its focused offline test and independent
review (`ttc-probe-review`, no significant issues). Reviewed blobs:
`Core\Init.lua` `20b26bb91907fe9a08bfbb7229a6d99cde6ccce2`;
`Project\Tests\TrackerPanelTests.lua` `00f485cf7c75751b9c0406e52c630068edaeedca`.

The latest results are from the synchronous whole-workload probe on
2026-12-12 (diagnostic report 24), using Suggested pricing over 654 occupied
slots and 555 distinct links. Each pass contains ten scans; results are
min / median / max across three samples:

| Workload | TTC lookups or valuation calls | Time |
|---|---:|---:|
| Uncached simulation, one pass | 6,540 | 214 / 221 / 221 ms |
| Uncached simulation, three passes | 19,620 | 646 / 671 / 701 ms |
| Price cache cold-start, one pass | 555 | 18 / 27 / 35 ms |
| Price cache warm, one pass | 0 | 3 / 3 / 3 ms |
| Price cache warm, three passes | 0 | 9 / 9 / 10 ms |
| Current matcher cold-start, one pass | 555 | 60 / 61 / 64 ms |
| Current matcher warm, one pass | 0 | 31 / 34 / 40 ms |
| Current matcher warm, three passes | 0 | 96 / 110 / 115 ms |

Warm price-cache simulation took a median of 3 ms for ten scans, or about
0.3 ms per scan. Cold-start timings include one cold scan and nine warm scans.

The current matcher measures one Treasure filter and uses the existing
full-slot valuation; it is not the proposed slot-keyed option 3. Simulated
figures do not include the full matcher. The probe excluded inventory scanning
and UI refresh. The investigation was removed and the normal Debug Key
restored.

**Accepted trade-off:** Current slot value alone cannot tell how easily an item
is obtained or distinguish an unstackable item from a stack of equal value.
It therefore cannot perfectly decide what to vendor or keep for later.

**Brief record of the fix:** Actual slot quantities now determine bands;
selected unit prices, including No Data, are cached by item link. Added the
configurable Jackpot band and filter and renamed the Treasure label to
Valuable without changing its saved ID. Thresholds adjust to remain ordered;
existing profiles without Jackpot inherit 100,000g or one gold above their
Valuable minimum, whichever is greater. Independent review (`ttc-w2-review`)
found no significant issues; in-game acceptance remains pending. The Lua 5.1 offline suite passed 603/603, including
prepared and incremental slot matching and saved-data checks. The earlier
pre-TTC schema-17 reader rejects TTC filters safely; compatibility with the
immediately preceding TTC-enabled DEV build has not been verified. Do not
reuse that build with updated saved data without a compatible verified backup.

### W1: Additional TTC price choices

**Report - what it is:** Tim requested all available TTC price options,
including Minimum, Maximum and Average. Prefer Suggested and Prefer Suggested
(Upper) retain their Average fallback.

**Solution (plan):** Add TTC's Minimum, Maximum, Average and Sale Average as
global price choices. If the selected price is unusable, fall back to Average;
if Average is also unusable, use No Data. Prefer Suggested (Upper) does not
multiply the Average fallback. Update related tests and user documentation.

**Brief record of the fix:** Implemented the four additional choices and
Average fallback, retaining the existing unmultiplied fallback for both
Suggested choices. Updated the manual and added selection, fallback,
malformed-value, zero-price, cache-invalidation, settings and older-reader
tests. `python Project\Tests\Run-RuleTests.py`: 601/601 isolated tests passed
and addon Lua syntax checked (Lua 5.1). Independent focused review passed;
in-game checks are pending. The tested pre-TTC schema-17 reader preserved
the new choices on initialization without TTC filters; this does not establish
safety for other older DEV builds or editing workflows. Use a compatible
verified backup before returning to an unverified older DEV build.

## Process record

Spec and plan reviewed and approved; Tim gave GO to implement on 2026-12-11.
P3: Initial implementation and independent code review completed; offline
verification is recorded in the implementation plan.
W1: Independent focused review by `ttc-implementation-review` found no
significant issues; the reviewer independently re-ran 601/601 tests. Reviewed
adapter Git blob `0dafdd2fd417cade1505dc26b9542c9873cefed8`; reviewed settings
blob `4aa9d97c49d5e4ed9522d0730831510587f7589f`; reviewed SavedVariables tests
blob `e72e68d6394f3d1f042d2d7f26f89bdecf607646`. In-game acceptance remains
pending.
