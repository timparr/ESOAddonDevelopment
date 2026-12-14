# Debug Key acceptance checks

Status: ACCEPTED; archived at Tim's closeout request, 28 November 2026.

Tim requested adding the discussed checks to the Debug Key, running synthetic
checks offline first, then handing over for his in-game run. Passing results
may close the corresponding implementation questions; they do not automatically
approve publication or certify behavior that was not exercised.

## Required behavior

- The existing Debug Key and `/ictest` include named acceptance results in the
  existing chat and saved test report. No separate key or long benchmark.
- Results use PASS, FAIL or WARN. A missing optional FCO dependency or suitable
  live sample is WARN, never a vacuous PASS or a broken-addon failure.
- Exercise maintained production matching/mutation/lifecycle functions, not
  copies of their implementation. Real FCO metadata checks are read-only.
- Synthetic checks cover marker include/exclude precedence and mark changes,
  editing/reset/deduplication, integration state and Turn Off across private
  profiles/backups, draft departure, and saved-condition copy/import.
- Tracker checks cover quiet bulk resync, subsequent unexpected drift,
  cancellation, synchronous replacement and a full update during a yielded
  scan. Logger checks cover quiet-versus-protected evidence and rearming.
- No live transfers, marking/unmarking, group edits, restore/cleanup, or logging
  setting changes. Only the normal completed test report is intentionally saved.
- Run synthetic callbacks synchronously with a private scheduler; never leave
  live timers executing against temporarily substituted state. Restore all
  substituted globals, private caches/context revisions, tracker state and
  logger state on success and failure. Do not alter visible editor drafts.
- An actual UI-rendering or logout/disk-persistence result cannot be certified
  solely by a synthetic test. Keep those evidence boundaries explicit.

## Acceptance mapping

| Check | Required output/evidence |
|---|---|
| Real marker metadata | Enabled/available defaults and custom names have usable labels/icons; disabled markers omitted, or WARN when FCO unavailable. |
| Matching | Known pattern/marker truth cases, exclusion precedence and changing marker answers PASS. Read-only live FCO matching sample check, or WARN if none suitable. |
| Editor mutation | Production selection/move/replace/delete/reset paths preserve patterns and display settings. |
| Lifecycle/profile isolation | Suspend/Resume and Turn Off modify only private data, retain built-in AC positions, and preserve unrelated profiles/backups. |
| Draft/copy semantics | Drafts survive same-context checks, depart without persistence, and saved marker conditions copy/import without aliasing. |
| F16 and evidence | Expected resync is quiet; genuine drift still alerts; temporary logger storage preserves the first genuine incident and can rearm. |
| Safety/reporting | Live references/data restored after success and injected failure; named results merge into the existing report and counts correctly. |

Independent spec/plan review approved without blocking findings. Implementation
and offline validation are recorded in the
[implementation plan](<002 DebugKeyAcceptanceTests - Implementation Plan.md>):
382/382 full-suite tests and 7/7 focused acceptance regressions pass. Independent
implementation review found no significant issues. Tim's in-game Debug Key
run on 27 November passed 106/106 overall and all 17 named acceptance checks,
verified from the persisted report. Tim authorized finished-feature closeout
and commit on 28 November. This is a historical record, not release approval.
