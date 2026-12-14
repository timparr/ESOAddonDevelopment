# Debug Panel: post-implementation wash-up

Status: PRE-IMPLEMENTATION - R1 reviewed; R2 library amendment/plan provisional; no GO to code
Spec: [reviewed specification](<001 DebugPanel - Specification.md>)
Plan: [implementation plan for discussion](<002 DebugPanel - Implementation Plan.md>)
TODO: [F17](../../../../Tasks/TODO.md)
Updated: 2026-12-13

## Remaining Work

1. **W1:** Implement approved panel launch/window and relocate debug settings.
2. **W2:** Implement viewer and debug/panel-action message routing.
3. **W3:** Implement agreed setup/permanent/temporary actions and guided presentation.
4. **W4:** Implement independent whole-addon user/automatic snapshots with one
   capture helper, persisted walkthrough active state and safe exit/startup restoration.
5. **W5:** Add focused regressions and delivered user documentation.

These are planned feature tasks, not confirmed defects or authorized code work.

## Process and acceptance

| ID | Pending step |
|---|---|
| P1 | Obtain explicit discussion sign-off; product questions are resolved. |
| P2 | Review reopened R2 library/dependency requirements only, then obtain explicit spec approval; R1 review/finding closure remains complete. |
| P3 | Discuss library API and IC adapter plan; complete remaining verification gates at the appropriate phase. |
| P4 | Independent plan review, explicit plan approval and separate GO to code. |
| P5 | Run actual focused offline tests after implementation. |
| P6 | Independent code review and focused re-review of corrections. |
| P7 | Agree in-game scope and verify backups before normal-profile changes. |
| P8 | Perform approved guided UAT and record actual observations/results. |
| P9 | Obtain explicit acceptance and approved documentation/archive/git closeout. |

### Guided in-game checks

Expanded mode uses panel instructions/messages rather than debug chat/HUD.
Minimised mode also sends full messages/instructions to chat; long steps use
a short actionable strip summary with complete details retained in chat/log.
The Debug Key only opens/closes the panel; it never advances tests. Explicit
Start/Next/Cancel actions control the walkthrough. Compact mode is a single-line
instruction strip with `[Next] | [Expand] [Close]`. Next shares guide execution
and starts an unstarted selected guide after consent; Expand restores the full
view without advancement. Close cancels/restores and waits for successful
cleanup before hiding; Cancel alone leaves the panel open. Failed cleanup keeps
the full panel open with the error and conflicting actions blocked.
Upper-left guided temporary-test launchers select walkthrough
mode, then hide in favour of those controls. Inactive mode shows only the log
viewer on the right; walkthrough mode adds instructions above it and hides
all other test/setup/snapshot sections and mutable debug/logging controls.
Keep only walkthrough controls, read-only log browsing/status and window controls.
Completion or cancellation after required cleanup restores the actions/log-only
layout without clearing results; cleanup failure must not unlock those actions.
One-shot temporary tests do not need walkthrough mode.
Keep temporary launchers separate from permanent diagnostics.
Permanent buttons are Run Diagnostics, Tracker Timing, Bookkeeping Comparison
and Filter Timing. Remaining tools use a friendly-name dropdown, information
pane and Run. Dangerous selections show red information plus an explicit warning
and require confirmation; selection/cancel executes nothing. Hide the entire
section during walkthrough mode and preserve eligibility/confirmation safeguards.

Ask only for actions/observations the addon cannot safely perform. Automate
supported setup, sample selection, settings changes, execution, recording and
restoration on Start after required consent. Do not spread "set this" or
"record that" work across unnecessary steps.

Each Next validates the previous required human action and records actual
evidence. Name selected items/quantities/locations and concrete expected visuals.
Clearly distinguish instructions, BLOCKED, FAIL and PENDING. Wrong context does
not advance; unavailable cases stay pending; no observation means no visual pass.

Step progress stays in memory; cumulative results use the existing diagnostic
store. Walkthrough active state and its independent automatic snapshot are saved
together. Validate/restore interrupted saved walkthrough settings before normal
initialization; do not resume tests. Clear recovery only after successful
restoration, preserving the user-controlled backup and failed recovery evidence.
Both snapshots include all account-wide/character settings profiles, not a
guide-declared field list. Exclude snapshot/recovery/diagnostic/runtime data and
disclose that other settings edits during the guide will also be rolled back.
Disclose reload/logout persistence and cancellation/recovery before mutation.
Restore temporary settings on success, cancellation and failure; report any
remaining item-recovery problem separately. Back up before real settings changes.
Synthetic tests never alter live profiles or inventory.

#### Outstanding checks

| # | Check | Next action or expected result |
|---|---|---|
| 1 | Panel launch, movement and layering: AC1/AC2. | After implementation, inventory/bank scenes; opening must not start tests or change settings. |
| 2 | Guide and action behavior: AC3/AC4/AC5. | Explicit instructions/evidence, safe setup, cancellation and context handling. |
| 3 | Viewer and delivery: AC6/AC7. | Expanded panel-only output; minimised full-text chat and long-step summaries, never HUD. Preserve gameplay notices; bounds/storage failure explicit. |
| 4 | Settings relocation: AC9. | Only toggle/launch remain in Debugging settings; product recovery UI unchanged. |
| 5 | Compact mode/input/persistence: AC10. | Verify single-line controls, first-load open/expanded, remembered position/window state, keyboard/mouse input and safe Close. |
| 6 | Real settings capture/restore: AC8. | LAST: approved scope, synthetic safety/downgrade proof and verified external backups first. |
| 7 | Interrupted walkthrough recovery: AC11. | After synthetic safety checks and approved backups, verify reload/logout restoration without resuming tests; do not force a crash. |

#### Completed checks

None. Prior TTC tests and observations are not Debug Panel acceptance evidence.

## Issue List

### Initial framing: existing command-panel draft expanded

**Report - what it is:** The December 1 draft described a persistent Debug Key
command panel, with logs only a future possibility and no implementation plan.
Tim now requests four uses: guided walkthroughs, quick setup/recovery actions,
permanent tests and a viewer replacing debug chat/HUD. He also requests movable
topmost UI, instruction/messages panes, backup/restore and settings simplification.

**Solution (plan):** Revise the existing F17 specification rather than create a
duplicate feature. Add its linked provisional plan and this wash-up. Keep
the cancel/restore-before-close policy chosen under Tim's delegation.
Position/window persistence and keyboard/mouse-only
interaction are agreed. Both snapshots now
have agreed whole-addon settings scope, using the same capture helper.

**Brief record of the fix:** Documentation only. Independent spec review and
focused finding closure are now complete. No panel implementation, UAT,
release change or schema change has been performed.

### Initial independent spec review: DP1-DP4

**Report - what it is:** The independent reviewer identified recovery ordering,
the missing transfer-status launcher, direct diagnostic output bypasses and
snapshot compatibility verification.

**Solution (plan):** Recover raw settings before preparation/constructors; add
the read-only launcher; specify explicit output-aware exports/dialog/async
callbacks. Select one root metadata record outside `Default` and verify reader
safety independently of product approval.

**Brief record of the fix:** DP1-DP3 were verified, corrected in the documents
and independently closed by the same reviewer. DP4 was clarified as technical
verification, not a product blocker. The spec is marked REVIEWED at R1 with its
reviewed source identity; no routine re-review is authorized. The plan records
two passing isolated Lua 5.1 reader checks, not implementation/UAT passes.

### TTC pause and branch baseline

**Report - what it is:** Tim reports ordinary TTC behavior appears fine, but
guided acceptance has remaining verification/visual-instruction issues and a
repeated diagnostic warning-count failure. Neither observation completes TTC
acceptance.

**Solution (plan):** Checkpoint all TTC work, branch for the panel and resume
TTC checks separately after panel work. Hosting a guide is not fixing its
outstanding acceptance logic.

**Brief record of the fix:** All 33 changed/new TTC files were committed on
`feature/ttc-integration` as `3594eec8`. `feature/debug-panel` was created from
that exact commit. Remaining TTC work is retained in its
[wash-up](<../TTCIntegration/003 TTCIntegration - Post-Implementation Wash-Up.md>);
no W9/W10 correction is included here.

## Process record

- 2026-12-13: Tim chose a standalone utility/panel library and identified
  AutoNomNom as another consumer. Sibling `LibTimsUtilities` setup and multi-root
  workspace prepared; no consumer runtime migrated. R2 reopens dependency/
  ownership/isolation requirements only, preserving completed R1 review.
- IC owns actions/tests/history/snapshots/recovery via adapters; generic utilities
  and panel mechanics belong to the library. Existing runners register as actions.
- 2026-12-13: explicit authorization to commit existing work, create the panel
  branch and prepare the trio. TTC checkpoint and branch creation completed.
- Existing F17 identity retained; older draft history preserved in the revised
  decision register. Spec, plan and wash-up prepared for discussion.
- 2026-12-13: independent spec review and focused DP1-DP3 finding closure
  completed; no confirmed blocking defects remain. R1 is marked REVIEWED,
  with explicit spec approval still pending.
- Source-grounded plan written with root metadata, detached validation,
  initialization/restore order, complete diagnostic caller mapping and tests.
  Two synthetic reader checks passed; implementation and real acceptance
  checks remain pending.
- Implementation-plan template now forbids routine completed-spec re-review
  unless a later-phase change reopens affected requirements.
- Independent plan/code reviews and explicit approvals remain pending.
  Document preparation does not authorize implementation or commit/merge.
