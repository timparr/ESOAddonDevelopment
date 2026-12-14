# F16: Tracker mismatch investigation

Status: Bulk-restack/full-update classification corrected and independently
reviewed; monitored follow-up, not a release blocker. Normal crafting/banking
observation remains unverified. Last evidence review: 27 November 2026.
Release disposition confirmed by Tim: 28 November 2026.

## Find this document from the error

Exact emitted messages:

- `Tracker mismatch logged - see TODO F16`
- `Tracker mismatch logged (TODO F16). Reload the UI, then ask Copilot to analyse the diagnostic log.`
- Diagnostic event: `trackerMismatch`
- Diagnostic message: `Incremental tracker differs from a fresh scan`
- Quiet expected-resync event: `trackerResync`, message
  `Tracker resynchronised after a full inventory update`. This is not an F16
  alert and does not create protected evidence.

Search alias: F20, the identifier used when requesting this handoff. The
implemented error and [master TODO](../../../../Tasks/TODO.md) use **F16**;
do not renumber the issue or change the error to match the alias.

This is the investigation entry point, not an approved repair plan. Earlier
observations and instrumentation approval are in the
[FCO UI post-implementation findings](<../FCOItemSaverUI/003 FCOItemSaverUI - Post-Implementation Findings.md>).

## Current assessment and author decision

- The incremental tracker can retain an item in a backpack slot that is
  actually empty. A later fresh scan replaces the stale tracker index.
- The recorded defect concerns tracker counts, not demonstrated inventory
  loss or a destructive transfer. This is not proof of harmlessness: reassess
  if new evidence shows effects beyond the display/index.
- On 26 November Tim accepted leaving the unresolved bug temporarily while
  retaining the improved diagnostic canary. He still wants the cause found.
- On 27 November Tim approved classifying known bulk-update differences as
  quiet resynchronization diagnostics while retaining unexpected-drift
  protection and alerts. No automatic post-burst scan, transfer change or
  logging-default change is included.
- On 28 November Tim reaffirmed that F16 can remain monitored by the canary.
  Resolving it or waiting for crafting writs is not a release prerequisite.
  Normal crafting/merchant/banker observation is additional verification, not
  a release gate; it remains unreported, not passed. With diagnostic logging
  enabled, expected bulk resyncs are quiet and unexpected drift alerts and
  protects evidence. Investigate a new alert using the procedure below.
  This disposition does not authorize staging or publication or waive the
  separate release process.
- HUD visibility is not evidence of recording: the notification can be
  redirected to "check chat for more". Check persisted events directly.

## 27 November 2026: captured banking/restack sequence

The expanded canary captured three further incidents. All concern item 44879,
identified as a repair item by the installed Lazy Writ Crafter reward mapping.
All have an open bank, one stale backpack slot, zero replayed dirty slots and
no full-update event *during* the final scan.

| Incident UTC | Indexed backpack / total | Fresh backpack / total | Stale slot / count | Retained trace entries | Relevant entries omitted |
|---|---|---|---|---|---|
| 08:26:01 | 201 / 3180 | 200 / 3179 | 19 / 1 | 306 of 1024 | 0 |
| 08:30:16 | 203 / 3186 | 200 / 3183 | 36 / 3 | 319 of 1024 | 14 |
| 08:31:48 | 202 / 3187 | 200 / 3185 | 29 / 2 | 311 of 1024 | 0 |

### What the trace establishes

1. The small stack was received and correctly written into the index during
   crafting. The complete first history contains no later received slot event
   clearing that slot; there was no ring eviction or relevant truncation.
2. During banking, a full backpack stack receives a removal event: 200 -> 199,
   197 or 198, respectively. The bank stack simultaneously increases by 1, 3
   or 2. At our queued read, the backpack stack is already back at 200.
   The small stack is subsequently empty in both the fresh scan and live read.
   These readings fit the remaining small stack being consolidated into the
   space just created in the 200-stack.
3. An `EVENT_INVENTORY_FULL_UPDATE` reaches IC after those changes and starts
   the verifying scan. Thus `fullUpdateDuringScan=false` is not evidence that
   there was no bulk-update notification: it occurred immediately *before*
   the scan and caused it.
4. The incremental index retains the small stack while also reading the
   refilled 200-stack and increased bank stack. Its excess equals the now-empty
   small stack, producing the exact mismatch. The fresh scan adopts the
   correct inventory state.

### Corroboration and code-path reproduction

- Installed PersonalAssistant Banking's `_stackBags` calls
  `StackBag(currentBankBag)` and `StackBag(BAG_BACKPACK)` when `autoStackBags`
  is enabled, and records `LastStackBags`. It queues this both before and after
  transfers. Its archived settings have automatic stacking enabled and stack
  timestamps **08:26:00, 08:30:15 and 08:31:47**, each immediately before the
  corresponding mismatch.
- IC's `NoteTrackerFullInventoryUpdate` starts a fresh scan but does not mark
  the old slot-only index as invalidated by that bulk update.
  `AdoptTrackerSlotIndex` then compares it as though slot events had described
  every change. The existing `fullUpdateSeen` assignment is not consulted by
  that comparator.
- An isolated, in-memory addition to the existing Lua 5.1 tracker test harness
  reproduced this: establish an incrementally updated index, change inventory
  without a single-slot event, then call `NoteTrackerFullInventoryUpdate`.
  The current canary emits a mismatch, reports `fullUpdateDuringScan=false`,
  and adopts the correct count. **1/1 investigation reproduction passed.**
  This reproduces the notification/comparison assumption, not the live game
  engine or PersonalAssistant itself. No addon runtime source was changed.

The evidence strongly identifies bulk stacking plus the canary's slot-only
baseline assumption, rather than a failure to process the recorded transfer
events. PersonalAssistant's timing and source corroborate the likely restack
origin; IC does not directly instrument its calls, so do not claim a direct
captured call stack or a demonstrated defect in that addon. No inventory loss
is established. Tim subsequently authorized the classification correction
documented below.

The approved correction distinguishes an expected full-inventory resync from
unexpected slot-only drift without disabling the canary. Its implementation
and regression evidence are recorded below.

### Archived evidence and cleanup state

- First verified DEV archive:
  `SavedVariables\F16-Evidence\20261127T082715174Z-DEV`.
  It contains the protected 08:26:01 event and corroborating banking settings.
- Updated verified DEV archive:
  `SavedVariables\F16-Evidence\20261127T083256776Z-DEV`.
  It includes all three rolling reports, the unchanged first protected event,
  and banking settings with the corresponding stack timestamps.
- Both are local, git-ignored archives; their `archive-metadata.json` files
  record source timestamps and SHA-256 hashes. Do not commit raw evidence.
- **Live diagnostic cleanup completed after Tim's "clean now" instruction.**
  A final verified archive,
  `SavedVariables\F16-Evidence\20261127T083724505Z-DEV-before-clear`, preserves
  the later save with 29 rolling events and protected evidence. Production
  diagnostic validation/Clear semantics were applied offline, with a staged
  atomic replacement. Events, samples, test reports and protected evidence
  were cleared; all settings bytes and unrelated globals/diagnostic fields,
  schema, report sequence and logging enablement were verified unchanged.
  The RELEASE file hash was unchanged. Hashes and verification are recorded
  in that archive's `archive-metadata.json`; capture is rearmed.

## 26 November 2026: earlier confirmed evidence

All times below are UTC on 26 November 2026. All four recorded mismatches
involve item **44879**, one backpack slot (bag 1), and an open bank.
Counts are **backpack / combined total**, not backpack / bank-only.

| Time | Indexed counts | Fresh counts | Stale slot | Previous slot count | Scan wall ms / slices | Previous index updates / slots |
|---|---|---|---|---|---|---|
| 08:35:25 | 201 / 3164 | 200 / 3163 | 13 | 1 | 531 / 12 | 44 / 92 |
| 08:39:11 | 203 / 3169 | 200 / 3166 | 58 | 3 | 553 / 15 | 43 / 94 |
| 08:41:07 | 202 / 3170 | 200 / 3168 | 36 | 2 | 375 / 9 | 1 / 4 |
| 08:43:42 | 202 / 3172 | 200 / 3170 | 35 | 2 | 535 / 14 | 44 / 99 |

In every case, the fresh index and a live read agreed that the stale slot was
empty. Each report recorded zero replayed dirty slots and no full-update event
during that scan. These reports predate the expanded event-history capture;
their four detail lines cannot retrospectively establish the event sequence.

Reported sequence: craft, open merchant for automatic sales, then open banker
for automatic deposits. A ten-second merchant-to-banker pause did not prevent
a recurrence. This weakens a brief overlap explanation; it does not prove
the merchant is uninvolved. Later characters produced no alert. It is not
established that the defect is caused by FCO integration or by banking itself.

### Important negative-result trap

The saved DEV file inspected at 08:59:38 contained 11 session events and the
four mismatches above. The final session began at 08:56:39:

- Last fresh scan sample: approximately 08:56:47, before the bank activity.
- 158 incremental refresh samples had `bankOpen=true`.
- Incremental samples continued through 08:59:22.
- No later fresh scan or new mismatch was recorded in that session.

Therefore "many transfers, no alert" was **not a verified clean result**.
There was no recorded mismatch whose notification alone was swallowed, but
there was also no post-transfer comparison establishing correctness.
The prior in-memory index cannot be recovered after logout/reload.

## What the current canary captures

See [tracker implementation](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/ItemTrackerPanel.lua>),
[event handlers](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/Events.lua>) and
[diagnostic persistence](<../../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Core/DiagnosticLog.lua>).

- Logging-enabled-only, transient ring of 1024 trace entries.
- Slot event receipt before item-notification handling; event reason, delta,
  new-item flag and tracker-enabled state.
- Queueing, index writes, ignored bags, pending cancellation/discard,
  listener changes, full-update events and scan lifecycle.
- Raw slot item ID/count, previous/new indexed ID/count, bank state,
  game time, scan generation, index identity and queue/scan state.
- A mismatch saves count differences, differing slots, scan metrics and
  the newest 50 relevant trace entries, including lifecycle entries.
  Retention/omission counts explicitly describe truncation.
- Diagnostic format 4 additionally deep-copies the first committed mismatch
  into `trackerMismatchEvidence`, with its latest retained session marker if
  available and the newest 50 samples each from `trackerScan` and
  `trackerRefresh`. Later incidents and rolling-history eviction do not
  replace it. Normal logging continues until changed explicitly by the user.
- No per-slot trace is persisted for an apparently clean run.

The fresh index is adopted before the mismatch is logged. Its replacement
explains recovery at detection; it does not explain how the stale index arose.
The mismatch event is recorded before attempting the user notification.
Logging must be enabled and available for recording and the alert.

### Limits: do not overclaim what was checked

- Trace entries are not transfers: receipt, queue and write can each consume
  an entry. Heavy activity can evict the causal history before detection,
  and the final relevant-history selection can truncate it again.
- There is no separate retained last-event/last-write record per slot.
- Comparison occurs in `AdoptTrackerSlotIndex` for an eligible sliced scan:
  a previous index must exist, have incremental updates and still match the
  current rules/context. A completed scan sample alone does not prove that
  comparison ran.
- Synchronous `GetTrackerDisplayList` replaces the index without that
  comparison. Do not equate every full refresh with a verification.
- No automatic verification scan is scheduled solely because a transfer
  burst settled, and explicit compared/skipped outcomes are not persisted.
- Session version identifies the addon version, not necessarily the exact
  diagnostic implementation when several DEV edits share that version.

## Next recurrence: evidence handling and investigation

**First preserve, then clear, then investigate the archived evidence.** Tim
explicitly requested this order on 26 November. The protected snapshot is not
a permanent archive; clearing it rearms capture for the next incident.

1. Follow repository process rules and identify the persisted source without
   altering it. Locate the installation that actually emitted the error. DEV and release
   are separate: DEV uses `live\SavedVariables\InventoryCompanion_DEV.lua`
   and `InventoryCompanion_SavedVariables_dev`; release uses
   `live\SavedVariables\InventoryCompanion.lua` and
   `InventoryCompanion_SavedVariables`. Diagnostics are the separate global
   `InventoryCompanion_Diagnostics`. Repository backup files are not the live
   log; verify the file timestamp and latest session.
2. ESO persists SavedVariables on logout or `/reloadui`. An ordinary logout to
   character select is sufficient; a crash or forced termination does not
   flush the current session. If the file predates the reported event, it
   cannot establish what happened in the still-running session.
3. Before diagnosis or cleanup, archive the complete source file under this
   checkout's git-ignored `SavedVariables\F16-Evidence\<UTC>-DEV` (or
   `<UTC>-RELEASE`) directory. Record the source path, write time and SHA-256;
   verify that the copy's hash matches. Read the copy safely and confirm the
   expected `trackerMismatchEvidence.event` and its details are present
   (or the rolling mismatch events for older diagnostic formats).
   Do not clear if the evidence is absent, stale, malformed or the copy cannot
   be verified. Resolve that problem first. Raw SavedVariables contain personal
   identities: keep the archive local and uncommitted.
4. Once archival is verified, clear the diagnostic logs from the live
   installation's SavedVariables, including the protected snapshot, so the
   next incident can be captured. Prefer the existing confirmed
   **Clear Diagnostic Log** action, then logout/reload to persist it. For
   offline cleanup, first confirm the character is logged off (character
   select is safe) or the client is closed; never edit a file while loaded
   in-game data could overwrite it. Reset only the same diagnostic fields as
   `DiagnosticLog.Clear`: events, samples, test reports and protected evidence.
   Preserve diagnostic schema, report sequence, unrelated diagnostic fields,
   all settings globals and logging enablement. Do not delete the whole file
   or diagnostic global. Verify both cleanup and unrelated-data preservation.
   This is the authorized incident-handling cleanup, not permission to repair
   settings, restore a backup or change inventory. If safe cleanup is blocked,
   retain the archive and report that cleanup remains pending.
5. Diagnose from the verified archived copy, not the now-cleared live file.
   Never restore the archive into live data for analysis. Diagnostic events
   otherwise roll over at 1000 and each sample stream at 2000; neither is
   guaranteed to retain an incident for two weeks. In format 4, start at
   `trackerMismatchEvidence`, then correlate its copied context with the
   archive's rolling history. Existing protected evidence is the first
   incident since the last clear, not necessarily the most recent event.
6. Parse saved Lua as data in an isolated Lua 5.1 environment, with no addon
   loading or access to game APIs/files from the saved chunk, and an
   instruction limit. Do not execute it unrestricted. Do not print account
   or character identities when reporting findings.
7. Inspect `events` for `trackerMismatch` independently of the HUD/chat.
   Read all `details` in order, and correlate the containing `session`,
   `samples.trackerScan` and `samples.trackerRefresh`.
8. Check whether expanded history is actually present and whether it was
   truncated. For each differing slot/item follow `slot-event` ->
   `queue-slot` -> `apply-pending`/`apply-dirty`/`apply-completion-flush`.
   Compare raw values with indexed values; follow generation and target-index
   identities through cancellation, replacement and listener lifecycle.
   Absence from an evicted/truncated history does not prove a missing event.
9. Distinguish an event not received, receipt without queueing, an incorrect
   read/write, and a later overwrite. None is established by the old reports.
   Event trace reads and evaluation reads occur at separate instants; do not
   assume atomicity of external inventory APIs.

For a future controlled reproduction without an alert, after transfers settle
and **before logout, reload, or another action that replaces the index**, the
existing sliced refresh can be requested in game:

```text
/script InventoryCompanion.RefreshItemTrackerPanel("inventory")
```

This is not read-only: it adopts a fresh tracker index and can emit the mismatch
report, but does not intentionally transfer inventory or edit saved settings.
Allow it to finish, then log out/reload to persist the evidence. It cannot
recover a prior session, and no alert still requires checking comparison
eligibility rather than assuming success.

## Bulk-resync correction approved on 27 November 2026

Safe Debug Key / `/ictest` acceptance checks now exercise quiet bulk resync,
zero differences, cancellation/synchronous adoption, full updates during a
yielded scan, and later genuine drift. Separate evidence checks use a private
logger store to test first-incident retention and rearming; they never clear or
occupy live protected evidence. See the
[acceptance specification](<../DebugKeyAcceptanceTests/001 DebugKeyAcceptanceTests - Specification.md>)
and [retained open questions](<../FCOItemSaverUI/003 FCOItemSaverUI - Post-Implementation Findings.md>).
Tim's 27 November in-game Debug Key run passed all five F16 and three evidence
checks (106/106 overall, 17/17 acceptance). Results were verified in persisted
DEV report #1; [sanitized evidence](<../../Tests/Evidence/DebugKeyAcceptance-20261127.txt>)
is retained. Synthetic correction/evidence questions are closed. Normal
crafting/banking observations remain separate; synthetic PASS is not evidence
of real event delivery.

Tim approved keeping the current rescan/correction while distinguishing normal
bulk resynchronization from unexpected drift. He also approved quiet logging
for the former and protected evidence plus an alert for the latter:
"good - do that".

### Behavior contract

- Receiving `EVENT_INVENTORY_FULL_UPDATE` invalidates the slot-only comparison
  baseline. The existing rescan still adopts a fresh index.
- For a comparable baseline invalidated by that event, record `trackerResync`
  with the bulk-update reason, count differences (including zero), and the
  existing bounded scan/slot/history context. Do not emit a visible F16 alert
  or create/replace protected mismatch evidence for this expected resync.
- Without a bulk-invalidated baseline, unexpected count differences retain
  the existing `trackerMismatch` event, protected first-incident snapshot and
  alert. A later real discrepancy after a completed clean resync must still
  trigger this path.
- Logging remains independently gated by the existing diagnostic setting.
  Quiet events use normal rolling retention. Only unexpected mismatches use
  protected retention.
- Bulk invalidation must survive cancellation/restart of the pending scan.
  A full update during a yielded scan also invalidates that scan's result as
  a future comparison baseline until the existing rerun finishes. A clean
  adopted scan must not inherit invalidation indefinitely.
- No extra scans, transfer changes, new settings, saved-schema changes,
  logging-default changes, or automatic diagnostic clearing are included.
  This cannot attribute separate drift inside an already bulk-invalidated
  interval; those differences remain visible in the quiet diagnostic entry.

### Proportionate implementation plan

1. In `Tracking\ItemTrackerPanel.lua`, `NoteTrackerFullInventoryUpdate` marks
   the optional current index's existing transient `fullUpdateSeen` field
   before starting or requesting a scan. Keep existing rerun propagation to
   a result built across a bulk update; cancellation retains the old index's
   invalidation.
2. `AdoptTrackerSlotIndex` classifies the previous comparable index using that
   flag. Include bulk-invalidated indices even without single-slot updates.
   Share bounded comparison details between the two log kinds, record an
   explicit reason and count-difference count, and call `UserError` only for
   a successfully recorded unexpected mismatch. New clean indices are not
   marked merely because the previous index was invalidated. If a settings or
   other synchronous refresh replaces a bulk-invalidated index first,
   `GetTrackerDisplayList` uses that same adopter to preserve the quiet report.
   Ordinary synchronous refresh behavior otherwise remains unchanged.
3. Add focused cases to `Project\Tests\TrackerPanelTests.lua` for a bulk-change
   difference with no alert, zero-difference bulk resync, a later unexpected
   mismatch still alerting, cancellation, synchronous replacement, and a full
   update during a yielded scan followed by the existing rerun. Extend the diagnostic logger test to
   prove `trackerResync` neither arms nor overwrites protected evidence.
4. Run targeted tracker/diagnostic cases and the complete offline suite;
   obtain independent code review. Update the handoff, current findings,
   TODO and directly related publishing text with actual evidence.

Independent plan review: `f16-resync-plan` found no blocking issue and confirmed
the cancellation/rerun lifecycle. Its checks for current-context eligibility,
bounded diagnostic details, clean/no-incremental baselines and restored canary
behavior are included in the regression scope above.

### Implementation and verification

- Implemented bulk invalidation on the current index, quiet `trackerResync`
  reporting for a bulk-invalidated comparable baseline (including zero
  differences), and the unchanged protected/visible `trackerMismatch` path
  for other discrepancies. Detail lists remain bounded to at most 94 lines;
  reported item differences are explicitly limited to 20.
- The four initial tracker regressions failed before the production correction.
  A fifth tracker regression reproduced the synchronous-replacement gap found
  by review before its correction. They cover normal,
  clean, disabled-logging, cancelled and mid-scan bulk updates, correct
  adopted counts, synchronous replacement, no extra bag scans, and later
  genuine mismatch alerts. The logger case verifies that quiet resyncs never
  arm or replace protected mismatch evidence.
- All **6/6 focused tracker/logger cases passed** after the final correction.
- Restored an existing listener test's `NoteTrackerFullInventoryUpdate` stub
  at test exit so the new later tests exercise production behavior in the
  full suite as well as alone.
- Full offline suite: **375/375 passed**, including Lua 5.1 syntax/XML checks.
  Settings remain schema 15 and diagnostics format 4; no format change needed.
- Independent code review: `f16-resync-code` found a synchronous refresh could
  replace a bulk-invalidated index without its quiet diagnostic. Corrected by
  sharing adoption only for that bulk case; the regression uses the actual
  production snapshot builder. Focused re-review reported no significant issues.
- Normal-workflow observation: UNVERIFIED, non-blocking by Tim's 28 November
  decision. Reload/login to load the correction. Expected
  auto-stack resyncs should be quiet and recorded as `trackerResync` when
  logging is enabled. Unexpected F16 alerts retain protected evidence:
  follow archive-before-clear handling, even if an earlier resync was quiet.

## Protected incident snapshot: approved scope and implementation plan

On 26 November Tim approved: "make it like your suggested variant - save the
evidence and continue logging". This approves implementing the protected
snapshot below, not the other instrumentation suggestions or a tracker repair.

### Behavior and acceptance criteria

- The first recorded `trackerMismatch` without an existing protected snapshot
  saves an independent `trackerMismatchEvidence` record in the diagnostic
  global. It contains the complete stored mismatch event (after the existing
  normal-event chunking/detail limit, including any omission marker), the latest session
  marker still in event history if present, and up to 50 recent samples each
  from `trackerScan` and `trackerRefresh`. Missing streams yield empty lists;
  an unavailable historical session marker is explicitly optional.
- Normal logging and its current bounds continue unchanged. Later mismatches,
  log/sample rollover, input mutation and reload must not replace or mutate
  that snapshot. Only the existing explicit Clear diagnostic log action
  deletes it, after which the next incident may be preserved.
- Diagnostic schema advances from 3 to 4, independently of settings schema 15.
  Formats 1-3 migrate without losing existing evidence or mutating the source.
  Malformed protected data is reported and left untouched. Older format-3
  readers must reject format 4 without modifying it.
- The snapshot is still subject to ESO's logout/reload persistence requirement.
  It does not write to disk immediately or survive a crash before persistence.
- On the next investigation, archive and verify the evidence first, then clear
  diagnostics from the live save using the safeguards above. This is manual
  incident handling, not automatic deletion by the addon.
- No extra scans, transfer changes, logging-setting changes, per-slot retention
  changes, new UI, or automatic evidence deletion are included.

### Implementation sequence and verification

1. `Core\DiagnosticLog.lua`: extend `PrepareStore`/`ValidateCurrent` for schema
   4 and the optional protected record. Keep migrations atomic and validate
   the event, optional session and bounded sample lists at the loading boundary.
   Apply report-field initialization only to formats 1-2; format 3 already has
   valid report fields and must retain them. Only older formats may not have
   protected evidence. Malformed diagnostics remain unavailable, so their
   archive/cleanup must use the safe offline route rather than the Clear UI.
2. Share committed-event appending between `log.Event` and the early-event
   flush in `log.Start`. On the first committed mismatch, deep-copy the event,
   available session and bounded sample context into protected storage.
   Keep `log.Event`'s return contract and tracker callers unchanged.
3. Extend `log.Clear` to clear the protected snapshot and accurately state
   that in its notification and existing clear-action confirmation.
4. `Project\Tests\DiagnosticLogTests.lua`: test rollover, independent ownership,
   reload/second-incident preservation, explicit clearing/rearming, disabled
   logging, old-format migration, malformed evidence and historical-reader
   refusal. Pin the pre-change schema-3 source through the existing test runner
   pattern at literal commit `df78101732d2ae97b73a148615131e0357079edc`,
   asserting that the historical reader declares schema 3. Cover enabled and
   disabled early-event flushing; do not read live SavedVariables.
5. Update these investigation instructions and directly related publishing
   text. Run focused diagnostic/tracker tests, then the full offline suite;
   obtain independent code review. No in-game acceptance is claimed by tests.

### Implementation and verification record

Independent spec/plan review: `f16-snapshot-plan` assessed the approved behavior
and identified format-3 migration and immutable historical-source pinning as
implementation requirements. Both are explicitly incorporated above, along
with its early-flush, ownership, detail-limit and clear/rearm checks. No product
decision changed.

- Implemented the sequence above in the diagnostic logger, clear confirmation,
  focused tests and historical-source runner wiring. Main settings remain
  schema 15; diagnostic format is now 4. No live SavedVariables were modified,
  logging defaults changed, extra scans added, or tracker/transfer behavior
  repaired.
- Focused diagnostic regressions: 14/14 passed.
- Complete offline suite: 368/368 passed, including Lua 5.1 syntax/XML checks.
  Migration tests use actual historical format-3 writer/reader source and
  verify formats 1-3 cannot mutate protected format-4 evidence.
- Independent code review: `f16-snapshot-code` identified stale status/test-count
  text in this document, now corrected; no production-code issue was reported.
- In-game verification remains PENDING. Reload/login is required to load the
  new code. On an incident, logout/reload is required to persist the protected
  snapshot; archive and verify it before any diagnostic cleanup.

## Other suggested improvements, not implemented or approved here

- Retain last-event/last-write evidence per slot despite ring churn.
- Persist explicit compared/clean/mismatch/skipped coverage and skip reasons,
  plus an instrumentation revision; this need not add scans.
- Consider post-burst verification only as the separate F16 design decision.
  Do not silently add healing or periodic scans while investigating.

These checks validate protected evidence and instrumentation, not a root-cause
fix or a reproduced in-game mismatch with expanded history.
