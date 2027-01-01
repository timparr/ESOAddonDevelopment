# InventoryCompanion reviewer reference

This is a navigation and evidence-discovery aid, not a process document, completed review, or additional checklist. Follow the [release checklist](../Release.md) for process and use the [generic ESOUI review template](../Templates/ReleaseReview.md) for review criteria and report layout.

## Fast starting point

1. Use the release checklist to establish the reviewed DEV diff and approved source-review baseline. A prior ZIP or test run alone does not establish an approved baseline.
2. Use the generic template's criteria to locate applicable ESOUI and code-quality review areas, including affected callers and data flows. Use a full review only for the template's escalation cases and record why. This reference does not authorize or direct changes to findings.
3. Use the DEV [test harness](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Tests.lua>) and coverage map to identify relevant test evidence after the source review. Links here point to DEV for navigation. The coverage map explains limitations; it does not replace code inspection or guarantee behavior inside ESO alongside other add-ons.
4. Use the coverage map and hotspots below to identify relevant evidence and risks. Treat them as navigation, not a mandatory test matrix. The release checklist governs the required DEV autotests before Stage, how results are reported, and the release-only checks after candidate deployment.

For design context, start with [Work In Progress](<../../AddOns/InventoryCompanion/Current Plans>) and [existing feature specifications](<../../AddOns/InventoryCompanion/Archived Plans/FeatureSpecs>), including the [AutoCategory contract](<../../AddOns/InventoryCompanion/Archived Plans/FeatureSpecs/AutoCategoryIntegration.md>). Use the [completed-work index](<../../AddOns/InventoryCompanion/Archived Plans/CompletedWork.md>) to locate historical implementation decisions, dependency findings, and failed approaches. Archived plans and prompts are not current requirements or permissions; dated results are not fresh candidate evidence.

## Test access and safety

| Entry point | Purpose and cautions |
|---|---|
| `/ictest verbose copy` | Preferred complete report. Prints the report and records it in diagnostic SavedVariables memory; reload the UI or log out before reading the saved file. The `copy` option remains accepted but does not raise an error window. Retain the whole report and disclose truncation. |
| `/ictest verbose` | Prints and records the complete report in the same way, without the legacy `copy` option. |
| `/ictest veryverbose [copy]` | Includes archived AutoCategory assignment lines and any currently ignored profile mismatches. The full report is printed and recorded in diagnostic SavedVariables memory. |
| `/ictest` | One completion line in chat and on the HUD; the complete report, including discovery, failures/warnings and Quick Transfers diagnostics, is saved in diagnostic memory. Reload or log out before reading the saved named-case evidence. Save failures are explicitly reported. |
| Debug Key | Runs `/ictest copy autocategory` through [the debug endpoint](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Init.lua>), without the long tracker benchmark. Shows one completion line in chat and on the HUD; saves the full report, including AutoCategory and Quick Transfers diagnostics. Verbose chat output is opt-in. |
| `/icbankitems [1-20]` | Optional read-only samples of standard/subscriber bank contents; requires an open bank/chest. Not a transfer test. |
| `/icclean` | **Not a review prerequisite.** Intentionally prunes diagnostic saved data and updates currency-name history. |
| `/icclearoverrides` | **Do not use as a diagnostic test.** Clears rule overrides for the active account/character mode. |

The suite combines read-only real inventory/API queries with synthetic matching, messaging, preference, and event tests. Synthetic tests temporarily substitute runtime tables/helpers; the listener case also changes real event registrations before restoring them. It is not a wholly mocked/offline suite and must run in ESO, not during active transfers or a dual-loaded session. It does not intentionally transfer items or write persistent preferences. Back up saved variables before state-changing human tests; inspect restoration paths and report unexpected errors rather than assuming cleanup succeeded.

For a standard release, run the Release Test Suite in DEV before staging and record the actual rate plus the runtime identity used. Record the author's actual acceptance or concerns about normal DEV use; sustained play counts only for behaviors exercised on that exact runtime. After staging, run the Release Test Suite again in the release installation and retain its complete passing report associated with the candidate identity. Verify release identity/load and release-only SavedVariables behavior. When the staged runtime matches the tested DEV identity, ordinary bank/chest transfers need not be repeated unless a specific risk, unexpected result or release-only behavior warrants it. Real older-schema migration remains a release-only test.

Current discovery includes the Unix UTC timestamp, game build/API, server/language, installation/runtime version, ESO Plus/bank state, enabled add-ons and their integer `AddOnVersion`, and conditional currency coverage. It does not prove candidate identity or newest published versions.

## Existing coverage map

Names below describe the current DEV harness; check which cases and assertions actually exist in the frozen release.

| Review area | Test names/families and scope | Important boundary |
|---|---|---|
| Environment/dependencies | `Runtime and dependency discovery`; `Live currency helper API` | Discovery is absent from the older v1.01 release. Runtime metadata is not a file hash. |
| Rules and overrides | `Case-insensitive substring matching`, `Wildcard matching`, `Literal punctuation and missing names`, `Any-pattern matching`, `Baseline and saved-rule override resolution`, `Display-flag writes preserve other overrides` | Synthetic logic coverage, not editor input/rendering or live transfer selection. |
| Profiles/data preservation | `Profile import copies tracked items and rule overrides`; `Prune known saved-variable diagnostic keys only` | Fixture tests, not live cleanup, disk persistence, or a general schema-migration test. |
| Inventory scope/counting | `Tracked item count respects backpack and craft-bag scope`; `100-item backpack and craft-bag scan`; `Live read-only scan` | Live scans report occupied entries and bank state; inaccessible storage is not proven exercised. |
| Lifecycle/debounce | `Event listener transitions and refresh debounce` | Exercises feature-condition queries and real registry calls, with captured scheduling and synthetic callback invocation. DEV additionally asserts registration/filter success, repeated-call stability, shared-consumer retention, and matching event IDs. Does not prove settings-UI wiring or game filter delivery. |
| Preferences/resources | `Progress bar resource model and preferences`, `Currency panel resource preferences`, `Currency notification preferences and changes`, `Capacity notification preferences` | Models/preferences/API values, not visual layout or persistence after reload. |
| Notifications | All `Currency messages:` and `Capacity messages:` cases | Exact captured chat/HUD formatting, gains/spending/transfers, burst merging/cancellation, suppression, disabled settings, and threshold colours. Synthetic transfer messages do not move inventory. Currency availability/storage/caps affect generated coverage; conditional returns can pass without running assertions. |
| Performance | `Repeated 100-item inventory scan performance`, `100 repeated slot-rule matches`, `100 synthetic tracked-item slot updates`, `Live read-only scan` | Timing samples are not proof of sustained-event responsiveness, transfer-queue safety, or every inventory size. |

Do not hard-code an expected total: currency-dependent cases and harness versions change it. Include missing/conditional coverage rather than treating a reported total as universal proof.

### Performance workloads and version differences

| Workload | Current DEV limit | Older v1.01 limit |
|---|---:|---:|
| 20 synthetic scans of 100 items across 20 rules | 500 ms | 2,000 ms |
| 100 slot-rule matches | 100 ms | 1,000 ms |
| 100 synthetic tracked-item slot updates | 200 ms | 2,000 ms |
| 100 live read-only scans | 500 ms | 1,000 ms |

Timing uses `GetGameTimeMilliseconds`. Record the candidate's actual embedded limits, measured values, occupied entries, bank state, and subscription availability. Preserve timing-only FAIL results and investigate comparable reruns/gameplay impact; do not impose DEV limits retroactively or silently reclassify failures.

## Review hotspots and known coverage limits

These are navigation aids for changed or implicated paths, **not a mandatory per-release sweep or declarations of confirmed bugs**. Inspect all runtime files only when a full review is warranted. Record any newly established defect separately with candidate-relative evidence.

| Location | What to trace | Existing mitigation/evidence and remaining questions |
|---|---|---|
| [Event registry and debounce](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Events.lua>) | Listener ownership/conditions, shared consumers, filter results, repeated calls, stale state, and sustained bursts | Conditional registrations, per-bag filters, keyed refresh coalescing, and a 500 ms trailing delay; suite covers selected transitions and a short burst. Check whether sustained events can postpone work unacceptably and whether disabled features can leave pending refreshes. |
| [Visibility ticker](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Events.lua>) | `SetVisibilityTickerNeeded`, its 100 ms update, and [HUD demand](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Tracking/PanelLayout.lua>) | Check separately from the listener-transition case: it stops when the last HUD consumer goes away and restarts when one returns. A temporarily hidden panel or an open currency settings preview can still need it. |
| [Transfers](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Banking/TransferState.lua>): [chest merging](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Banking/ChestMerging.lua>), [group transfers](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Banking/GroupTransfers.lua>), [item menu](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Banking/ItemMenuTransfers.lua>), [guild bank](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Banking/GuildBankTransfers.lua>) | Eligibility/planning, protected calls and results, queued item/slot validity, repeated invocations, capacity, bank close/reopen, and interruption | Queue checks `IsBankOpen` per step and delays operations by `bankItemDelay` (default 100 ms). Message tests are not execution tests; inspect actual queue identity/cancellation and state revalidation rather than assuming those guards prove all safety. |
| [Matching/count construction](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Tracking/ItemMatching.lua>), [scanner](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/InventoryScanner.lua>) | Compiled rules, saved overrides, per-item/per-rule work, repeated reconstruction and scope | Synthetic functional/burst tests plus live read-only timings. Broader scaling or continuous-load claims need separate evidence only when risk warrants it. |
| [Currency/capacity notifications](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Tracking/Notifications.lua>), [choices](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Tracking/CurrencyChoices.lua>) and [UI](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Tracking/CurrencyPanel.lua>) | Pending timers, baselines, suppression windows, location/reason handling, settings changes, disable/re-enable, and refresh paths | Captured-message scenarios cover many sequences, not rendering or real settings input. Additional human checks require a specific relevant change, finding, or reported problem. |
| [Initialization](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Init.lua>), [settings](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/Settings.lua>), [load collision warning](<../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion/Core/LoadCheck.lua>) | Matching load event, saved-variable scope, defaults, persistence, duplicate installations and warning behavior | Reload/persistence, collision, and migration testing is conditional on specific relevant changes/findings, not routine release testing or deliberate double-loading. |

A specific code comment explaining why instrumentation, debounce, or another mitigation is inappropriate can be recorded as the author's rationale. Cite and assess it against the implementation; it is not measured proof and does not override contradictory evidence. This guide does not assert that every hotspot already has such a comment.

## Short human transfer check

Use this as the DEV pre-stage check: ask the author to report normal transfers between bank and bag, craft bag if available, and house chests that were actually exercised during sustained DEV use on the tested runtime. If a relevant route has not been exercised, ask for a few normal transfers using intended items and supported paths. Record problems and unavailable storage; do not infer success from silence or require an exhaustive matrix. When the staged runtime identity matches the tested DEV identity, do not repeat these ordinary transfers in release. Ask for environment exceptions only: ESO Plus was not enabled, or PTS was tested. Otherwise use ESO Plus enabled and no PTS testing as reporting defaults, not independently verified observations; explicit reports and diagnostics override them. Do not require separate quantity-update, settings-toggle, visual, or reload/persistence checks unless a relevant change, finding, or report warrants them. The [release checklist](../Release.md#short-human-transfer-check) contains the copyable request and evidence-handling rules.

For author-only certifications, [the project checklist](../Release.md) records Tim-P's standing assertion about malicious/stolen code and submission rights. Attribute it correctly and ask one consolidated confirmation only for remaining facts. It is not a substitute for source review or contradictory license evidence.

## Offline packaging checks

Run `.\Project\Publishing\Test-PackageRelease.ps1` from the DEV root when packaging/template integration needs validation. It uses temporary fixtures and does not mutate live installations or saved variables; it is not an in-game functional test. Use [the packaging script](<../../Release Tools/PackageRelease.ps1>) only through the documented workflow: Stage/Cancel change installations and must not be run merely to inspect the existing release.

Keep this reference synchronized when commands, coverage, or architecture change. It remains development-only documentation and is not added to the runtime manifest.
