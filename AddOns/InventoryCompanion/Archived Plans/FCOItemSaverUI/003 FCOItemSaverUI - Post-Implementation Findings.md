# FCO ItemSaver UI: post-implementation findings

Status: Marker editor accepted and archived, 2026-11-28; separate F16 observation remains open.
Related: [Specification](<001 FCOItemSaverUI - Specification.md>) and
[implementation plan](<002 FCOItemSaverUI - Implementation Plan.md>).

## Open questions and remaining checks

This is the retained closeout list. Active F16 follow-up is owned by the
[standalone handoff](<../prehistoric/Find this file when Tim reports an F16 error.md>)
and master TODO. Unconfirmed checks are not failures:
record any checks already performed rather than repeating them unnecessarily.
The numbered sections below retain supporting evidence and history.
This summary does not authorize new fixes, restores or release work.

| No. | Item | What needs answering or confirming | Current status |
|---|---|---|---|
| 1 | F16 tracker drift | Observe normal crafting/banking when available; investigate any new canary alert. | All five F16 and three evidence checks PASS in the 27 November in-game Debug Key report; synthetic correction/retention questions closed. Normal bulk-event delivery remains unverified. On 28 November Tim reaffirmed that F16 can remain monitored, not an editor or release blocker; no need to wait for writs before starting release work. Canary alerts/protected evidence require logging enabled. See the [standalone F16 handoff](<../prehistoric/Find this file when Tim reports an F16 error.md>). Separate release approvals and candidate testing still apply. |

### Completed, not outstanding

- **Selective-test isolation (former PIF.2):** Fixed. The profile-copy test now
  executes its deferred reconciliation instead of leaking pending-full state
  into the next fixture. Minimal pair 2/2, original filter 41/41 and full suite
  386/386 pass; production code and burst thresholds are unchanged. See section 4.
- **Extra FCO groups after restore:** Explained and closed. Tim confirmed on
  27 November that he created the extra groups; they were not created by migration.
- **Logging default:** Tim authorized default-off in both installations and
  shared runtime behavior on 27 November. Implemented without changing existing
  saved choices; fresh/default and existing-enabled regression checks pass.
  See the [installation identity change](<../InstallationIdentity/001 InstallationIdentity - Specification.md>).
- **Real-item matching, editing/reset, lifecycle and persistence:** Passed.
  Production mutation/reset and draft/copy checks passed in the Debug Key run;
  Tim separately confirmed real mark/unmark updates, marker-condition persistence,
  Suspend/Resume filtering with retained AutoCategory positions, and permanent
  group deletion on live Turn Off. See the real-use confirmations below.
- **Marker selector correction:** Verified in game and accepted by Tim on
  26 November 2026; see section 8.
- **Actual schema-11 to schema-15 migration:** Passed. The restored LIVE-schema
  backup was used extensively in game. Read-only verification on 26 November
  confirmed all 11 original profiles migrated, no profiles were lost, and all
  43 original group records remained unchanged. No repeat restore is required.
- **Offline validation:** 369/369 tests passed, including Lua 5.1 syntax/XML
  checks; the dropdown correction passed independent code review.
- **Protected F16 evidence implementation:** Complete; logging continues and
  the first incident survives rollover until explicit Clear. Actual protected
  incident capture was verified and archived on 27 November; repair and safe
  cleanup are tracked above.

### Closeout, 28 November 2026

Tim authorized committing all changes and archiving finished feature documents.
The acceptance matrix, completed-work index, TODO and inbound links are updated.
This record and the finished FCO UI, Debug Key acceptance, installation identity
and selective-test isolation documents are archived. No push or release is authorized.

### Debug Key acceptance run

The [Debug Key acceptance specification](<../DebugKeyAcceptanceTests/001 DebugKeyAcceptanceTests - Specification.md>)
maps the safe checks now included in Debug Key and `/ictest`:

| Report prefix | Questions covered by executable checks |
|---|---|
| `Acceptance FCO` | Live enabled metadata/icons and read-only slot agreement; synthetic include/exclude precedence and changing answers, reset, Suspend/Resume, unavailable markers, character copy/import, and Turn Off across private profiles/backups retaining built-in AC positions. |
| `Acceptance editor` | Actual marker add/replace/deduplicate/move/delete mutation; unsaved drafts retained in the same context and discarded on group/profile departure or close. |
| `Acceptance F16` | Quiet bulk differences and zero differences, cancellation/synchronous adoption, yielded scan rerun, logging disabled, and subsequent genuine drift still alerting. |
| `Acceptance evidence` | Expected resync does not protect/overwrite, first incident survives rollover, explicit Clear rearms, and disabled logging suppresses synthetic capture. |

Offline validation: **382/382 PASS**, including seven focused acceptance
regressions. Independent implementation review found no significant issues.

**In-game run: PASS**, 27 November 2026. Tim reported completion; read-only
inspection of persisted DEV report #1 (Unix UTC 1795808636) verified
**106/106 overall and 17/17 acceptance checks PASS**, with no FAIL/WARN.
[Sanitized evidence](<../../Tests/Evidence/DebugKeyAcceptance-20261127.txt>)
retains only the results, not raw settings/identities. No destructive Turn Off,
marking, transfer, or diagnostics Clear was needed.

Passing named checks can resolve the corresponding implementation questions;
they cannot certify graphics, real mark/unmark polling/event delivery, or actual
logout persistence. Retain those observations separately. Selective-test
isolation and extra-group provenance are resolved below. The logging
default decision is resolved above. Report persistence is verified; marker-edit persistence
was separately confirmed by Tim below. Tim authorized feature closeout on 28 November.

### Real-use confirmations, 27 November 2026

Tim reported: "1,2,3 all pass. also verified that turning fco off deletes the
groups permanently". This confirms the requested real-use checks:

- Mark/unmark changes update the visible tracker without moving the item.
- Configured marker conditions survive reload/logout.
- Suspend hides marker-dependent groups from the editors while retaining their
  AutoCategory positions; Resume restores them.
- Additionally, live Turn Off permanently deletes the FCO groups.

These close the corresponding real-use questions. The additional Turn Off
observation does not separately certify restoration of every built-in override
in every profile; that path has the recorded synthetic coverage. Normal
crafting/merchant/banker observation for F16 is still not reported.

## 1. Diagnostic logging unexpectedly enabled

- **Observation:** After the restored schema-11 DEV data was used in game,
  diagnostic logging was enabled. Tim expected migration to default it to off.
- **Code at the time of observation:** When the account-wide field is absent, migration used the
  account default; that default was on in DEV and off in release. An existing
  explicit value is preserved. The restored schema-11 backup lacked the field.
- **Resolution, 27 November:** Tim subsequently authorized logging default-off
  in both installations while removing runtime DEV-mode branches. Missing
  settings now inherit false; existing explicit true/false values are preserved.
  Debug Key reports still save with background logging off. The earlier note-only
  instruction is superseded by this explicit GO.

## 2. Tracker mismatch during crafting/banking

- **Current investigation:** Start with the
  [F16 tracker mismatch investigation](<../prehistoric/Find this file when Tim reports an F16 error.md>).
  It consolidates all four recorded mismatches, the later verification
  blind spot, diagnostic limitations and the next-recurrence procedure.
  The observations below preserve the initial investigation chronology.
- **Observation:** The F16 alert appeared before logout on 26 November 2026.
  The DEV diagnostic log recorded one `trackerMismatch` at 08:35:25 UTC.
- **Evidence:** Item 44879 was counted as 201 in the backpack and 3164 total
  by the incremental index, versus 200 and 3163 in the fresh scan. The only
  recorded slot difference was bag 1, slot 13: the previous index held one
  item, while the fresh scan and live slot were empty. The bank was open.
  The scan recorded 44 incremental updates across 92 slots, no replayed slots
  and no full-update event during the scan.
- **Repeat evidence:** A second recorded mismatch at 08:39:11 UTC involved
  the same item, 44879: indexed 203 backpack / 3169 total versus fresh
  200 / 3166. Bag 1, slot 58 retained three items in the previous index but
  was empty in both the fresh scan and live inventory. The bank was open;
  43 incremental updates covered 94 slots, with no replayed slots.
- **Reproduction reported by Tim:** Three consecutive occurrences at the end
  of crafting, after opening a merchant for autoselling and then opening the
  banker for automatic deposits. A further attempt with a ten-second pause
  between merchant and banker still produced the alert after the bank step.
  This weakens the hypothesis of a short-lived merchant/banker timing overlap;
  it does not yet rule out stale state originating at the merchant.
  Tim subsequently reported no alert on the last two alternate characters,
  so the reproduction is intermittent rather than universal.
- **Interpretation:** The fresh scan replaced the tracker index before the
  mismatch was logged. The evidence does not establish why the earlier slot
  update was missed or whether this is related to the FCO work.
- **Follow-up:** Investigate the existing [TODO F16](../../../../Tasks/TODO.md)
  tracker drift with the recorded diagnostic evidence; no fix has been chosen.

## 3. Migration verification and FCO state

- **Observation:** After the game session and logout, all 11 saved profiles
  were schema 15. All pre-existing group records from the restored schema-11
  backup remained unchanged. Existing AutoCategory ordering remained in the
  same relative order; three FCO test-group references were added in each
  context, with remembered positions shifted where appropriate.
- The account-wide data now has FCO integration enabled and contains the
  Deconstruct, Sell to vendor and Sell at guild store test groups. The restored
  schema-11 backup had neither the integration-state field nor these groups.
  The earlier DEV backup also had FCO enabled and those test groups. The
  schema-11 migration itself defaults absent FCO state to off and does not
  create these groups; the evidence available at the time did not establish how
  the post-restore state arose.
- **Resolution, 27 November:** Tim confirmed: "extra groups were created by me."
  The group provenance question is answered and closed.
- **Migration acceptance:** Passed on 26 November 2026. Tim confirmed that
  the restored LIVE-schema data had been used extensively in game. A fresh
  read-only comparison with the source backup confirmed 11 schema-11 profiles
  became 11 schema-15 profiles, with all 43 original group records unchanged.
  The additional test groups are confirmed user-created, not a reason to repeat
  or withhold this successful migration test.
  Preserve backups; no further restore is required.

## 4. Selective offline-test interaction

- **Observation:** The `marker|exclusion|pattern` filter fails the synthetic
  AutoCategory burst test (38/39). It fails when run immediately after the
  existing explicit-profile-copy test, but passes alone and in the full suite.
- **Baseline:** The same two-test failure reproduces using the committed
  pre-feature runtime and test sources. The full post-implementation suite
  passed 361/361.
- **Resolution, 27 November:** The explicit-profile-copy test discarded the
  fake scheduler returned by `InstallHooks`. Actual `CopyProfile` scheduled a
  full reconciliation, so its private pending-full flag remained set when the
  next fixture replaced the fake scheduler. Lua runtime tracing confirmed that
  the failing burst took the full-project path instead of refresh-only; there
  was no integration fault, but zero refreshes instead of seven.
- **Correction:** The copy test captures and executes its one queued callback
  before checking copied values and before leaving the fixture. The burst
  assertion now reports actual refresh/cache/recovery values. No production
  code, performance threshold or saved data was changed.
- **Verification:** Minimal pair **2/2 PASS**, original
  `marker|exclusion|pattern` filter **41/41 PASS**, full suite **386/386 PASS**.
  The burst still performs seven refreshes and zero cache rebuilds. See the
  [focused implementation record](<../SelectiveTestIsolation/002 SelectiveTestIsolation - Implementation Plan.md>)
  for independent review status. PIF.2 is resolved.

## 5. In-game checks and acceptance

- The corrected marker selector was accepted in game; see section 8.
- Real-use matching, lifecycle and persistence confirmations are recorded above. The
  [implementation plan](<002 FCOItemSaverUI - Implementation Plan.md>)
  maps the available evidence to specification criteria. Do not treat unrecorded results as
  defects or require repeating tests Tim has already performed.

## 6. F16 diagnostic-only follow-up (historical initial scope)

Tim requested more logging on 26 November 2026 because the cause remains
unknown. This authorizes diagnostic instrumentation, not a tracker repair or a
change to logging defaults.

- Keep a bounded, logging-enabled-only in-memory history of received inventory
  events, queued slots, index writes and scan/listener lifecycle changes.
- Record event reason/delta, raw slot ID/count, previous/new index records,
  bank state and scan generation. On mismatch, save relevant recent history
  through the existing diagnostic log, within its detail limit.
- Do not add verification scans, change event ordering, alter transfer behavior
  or touch saved settings. The history is transient; only a mismatch report
  persists its relevant lines in the existing diagnostics format.
- Add focused tests for trace contents, retention limits and disabled logging.
  Run tracker/event regressions and obtain independent code review before the
  next in-game reproduction.

- Implemented in `Core\Events.lua` and `Tracking\ItemTrackerPanel.lua`: a
  1024-entry ring captures inventory event arguments, raw slot reads, queued
  work, index writes and scan/listener lifecycle. Mismatch details retain the
  newest 50 entries relevant to the differing slots/items, plus lifecycle
  entries and explicit history/truncation counts.
- `Project\Tests\TrackerPanelTests.lua` covers history eviction, report limits,
  disabled raw-read gating, logging-session reset and real event arguments.
  The existing priority-watcher test now checks that disabled diagnostics do
  not query the logging revision, rather than assuming it is the only consumer.
- Validation: tracker/event regressions passed 62/62; the complete offline
  suite passed 363/363 with Lua 5.1 syntax/XML checks. Diagnostic diff whitespace
  checks passed. No saved-variable files or logging defaults were changed.
- Independent code review: `f16-logging-review` reviewed the diagnostic-only
  changes and reported no significant issues.
- In-game verification: diagnostic capture was subsequently verified and archived
  on 27 November. The later correction's normal crafting/banking observation
  remains open in the standalone F16 handoff.

## 7. Protected F16 evidence

Tim approved protecting the next incident while continuing logging, and
instructing the next investigator to archive and verify that evidence before
clearing live diagnostics. The
[F16 investigation record](<../prehistoric/Find this file when Tim reports an F16 error.md>)
owns this follow-up's scope, implementation evidence and safe cleanup procedure.
It advances diagnostic format 3 to 4, not the settings schema, and does not
authorize clearing live data during implementation.

## 8. Test-group marker dropdown empty in the edit pane

- **Reported by Tim, 26 November 2026:** A test group in the edit pane shows
  one marker row, but its selection reads "please select a marker" and the
  dropdown contains no items. The expected question-mark placeholder icon
  also does not appear in the text.
- **Hypotheses, not confirmed causes:** The dropdown's data source may not
  be populated. The missing icon may be related, but no causal connection
  has been established.
- **Follow-up:** Investigate marker-choice population, resolution of the
  group's existing marker selection and placeholder/icon rendering in game.
  This is a reported defect, not merely an unperformed icon check; no fix
  is authorized by recording it here.
- **Fix authorized:** Tim subsequently requested investigation and a fix.
  The existing marker-selector specification remains the behavior contract;
  no new editor behavior or saved-data format is proposed.
- **Confirmed source issues:** Installed FCO `FCOIS_API.lua` implements
  `GetIconText` using a nonempty configured icon name; standard markers can
  lack one. Treating nil as a fatal metadata error empties the entire choice
  list. `GetLAMMarkerIconsDropdown("standard", false, false)` supplies both
  localized default and custom names, and `BuildIconText` supplies their icons.
  The placeholder texture uses nonexistent `help_tabIcon_tutorials_up.dds`
  (plural); the installed texture catalogue includes
  `EsoUI/Art/Miscellaneous/help_icon.dds`. The Lua `id and nil or placeholder`
  expression also always initializes the label to the placeholder, concealing
  saved IDs when metadata is missing.
- **Fix plan:** Use FCO's general dropdown-name API and icon builder, retaining
  enabled/available filtering and sorting; use the verified help texture;
  initialize the draft placeholder only for genuinely unselected rows. Add
  focused adapter and saved-marker regression coverage, run the group/FCO
  tests and full suite, and independently review the correction.
- **Implemented:** The adapter uses the general dropdown API and icon builder,
  validates its returned marker IDs and retains enabled/available filtering
  and name sorting. Drafts use the verified help texture; saved rows without
  metadata show their numeric marker identity rather than an unselected
  placeholder.
- **Regression evidence:** Before the fix, both targeted regressions failed:
  standard/default marker metadata emptied the choice list, and a saved
  marker displayed the draft prompt when metadata was unavailable. After the
  fix, the FCO/group-editor selection passed 41/41, including existing
  selection, replacement, include/exclude and draft behavior.
- **Full-suite validation:** 369/369 passed, including Lua 5.1 syntax and XML
  structure checks. No live SavedVariables were modified.
- **Independent code review:** `fco-dropdown-fix-review` reported no significant
  issues in the correction.
- **In-game retest and acceptance:** Tim confirmed on 26 November 2026:
  "that works. really well. I think its done!" The corrected marker selector
  is accepted and this reported defect is resolved. This confirmation does
  not convert the separate migration, F16 or other outstanding observations
  into passed checks.
