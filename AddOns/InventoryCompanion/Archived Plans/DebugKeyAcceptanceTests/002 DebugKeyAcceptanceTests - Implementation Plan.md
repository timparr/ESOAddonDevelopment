# Debug Key acceptance checks: implementation plan

Status: ACCEPTED; historical implementation record, archived 28 November 2026.
Related: [Specification](<001 DebugKeyAcceptanceTests - Specification.md>).

## Concrete wiring

1. Add `Core\AcceptanceTests.lua`, loaded after `Core\FCOItemSaver.lua`.
   Define `InventoryCompanion.RunFeatureAcceptanceTests()` returning a dense
   list of strings beginning PASS, FAIL or WARN. Its live metadata/sample
   checks are read-only. Synthetic FCO cases replace the addon's profile,
   baseline and saved-settings namespace references with fresh private data,
   replace only UI/AC/event side-effect hooks, and restore them unconditionally.
2. `Tracking\ItemDatabase.lua` supplies `RunWithIsolatedRuleState(callback)`,
   a scoped acceptance helper preserving its private counts/cache, diagnostics,
   baseline/profile cache keys and tracker-context revision. This prevents
   synthetic profile/reset operations from invalidating pending live jobs.
   Use the existing actual validators, mutators, profile copier and matcher.
3. `Tracking\EditPanelGroupsTab.lua` supplies
   `RunGroupMarkerAcceptanceTests()`, exercising the actual private marker
   mutation routine and draft lifecycle with private drafts and no rendering.
   Extract only small draft-add/departure helpers shared by the existing UI
   callbacks and these checks; preserve all live draft references afterward.
4. `Tracking\ItemTrackerPanel.lua` supplies `RunTrackerAcceptanceTests()`,
   with private synthetic slot/index/job state, a deterministic scheduler and
   captured render/notification/log output. Exercise the production scan,
   adoption, cancellation and rerun paths; restore all original pending jobs,
   scheduling handles, private state and substituted callbacks before return.
5. `Core\DiagnosticLog.lua` supplies `RunAcceptanceTests()` on the existing
   logger object. Temporarily use private storage/settings/state for actual
   Event/Sample/Clear behavior, restoring the real store, logging revision,
   settings/global references and chat output even after a failed assertion.
   No diagnostic schema change or caller-driven permanent store setter.
6. After the existing synthetic cleanup in `Core\Tests.lua`, collect the
   acceptance strings before calculating totals/building report lines. PASS
   increments passed; WARN is excluded from the test denominator as today.
   Existing Debug Key wiring remains unchanged.
7. Add offline smoke/safety cases in the existing tracker/logger/editor suites
   and an isolated feature-acceptance test runtime where needed. Verify real
   assertions run, injected failures are FAIL and state restores. Test report
   routing, not just result constants. Run focused tests then the full suite.
8. Independently review implementation. Update the open-questions dashboard,
   F16 handoff and manual with named checks and evidence boundaries. Actual
   in-game acceptance stays PENDING until Tim runs Debug Key and reports results.

## Non-goals and safety

No SavedVariables-file edits, inventory transfers, marking actions, new settings
or version bump. Synthetic reports must not occupy live protected F16 evidence.
Do not close logging-default decisions, historical group provenance or the
pre-existing selective-test bug just because these functional checks pass.

## Implementation and validation record

- Independent spec/plan review: `debug-acceptance-plan` approved the scope and
  concrete plan, with restoration, non-vacuous results and final-report-routing
  safeguards; no blocking findings. Tim's explicit implementation GO is recorded
  above.
- Implemented the listed entrypoints, module load order and existing report
  integration. The tracker entrypoint is defined at module load, independent of
  whether its panel is shown. No schema/version/default changes.
- Named synthetic results: five FCO/model checks, two editor checks, five F16
  checks and three evidence checks. Live metadata and slot agreement additionally
  report PASS/FAIL when available, or WARN for missing optional prerequisites.
- Offline acceptance regression selection: **7/7 PASS**. Includes actual
  assertion execution, injected mutation/tracker/logger failures, reference and
  pending-work restoration, enabled metadata/disabled omission, result-group
  rejection/counting, and completed-report routing to the real logger with
  logging disabled and no synthetic events/protected evidence.
- Full offline suite: **382/382 PASS**, including XML structure and Lua 5.1
  syntax checks, 27 November 2026. Scoped source/test/task/publishing
  `git diff --check` passed. Earlier FCO spec/plan Markdown hard-break whitespace
  remains outside this change.
- Independent implementation review: **PASS**, `debug-acceptance-review`
  reviewed the acceptance-specific source and the later live-metadata regression
  on 27 November 2026; no significant issues found.
- Tim's Debug Key run: **PASS**, 27 November 2026. Read-only inspection of
  persisted DEV report #1 (Unix UTC 1795808636) verified **106/106 PASS**,
  including **17/17 acceptance checks**, with no FAIL/WARN results. Retained
  [sanitized evidence](<../../Tests/Evidence/DebugKeyAcceptance-20261127.txt>).
  The report reached disk. Actual marker-edit persistence, rendering and
  mark-change/normal crafting-banking event delivery are not synthetic
  certifications. Tim authorized finished-feature closeout and commit on
  28 November; no push or release is authorized.
