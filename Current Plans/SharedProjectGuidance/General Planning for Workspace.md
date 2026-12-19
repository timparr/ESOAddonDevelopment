# General Planning for Workspace

Status: APPROVED for execution; acceptance pending
Work item: SharedProjectGuidance
Owner: @Tim-P
Updated: 2026-12-16
Related: [implementation plan](<002 SharedProjectGuidance - Implementation Plan.md>)
Process: [feature development](../../Processes/FeatureDevelopment.md)

## Outstanding checklist

Release-only work does not block continued development. Draft publishing
files and profiles are preparation, not release authorization.

### Development readiness

1. [ ] **TimCollectibles:** Agree the missing SavedVariables/diagnostics
   interface, Debug Key suite and profile, then follow the feature review and
   implementation gates. It currently has no settings SavedVariables; the
   shared profile contract requires one. Eight safe offline tests already
   cover its cooldown, assistant and mount decisions.
2. [ ] **LibTimsUtilities:** When library work resumes, finish discussing the
   [SharedUtilities spec](<../../AddOns/LibTimsUtilities/Current Plans/SharedUtilities/001 SharedUtilities - Specification.md>),
   complete the independent spec and plan reviews, and obtain the required
   approvals and separate GO before implementation. Its profile, diagnostics
   and tests depend on a runtime and do not block other addons.
3. [ ] **TTC:** When this work resumes, settle the paused guide's Debug Key
   routing and perform approved checks after its known defects are fixed. See
   the [TTC wash-up](<../../AddOns/InventoryCompanion/Current Plans/TTCIntegration/003 TTCIntegration - Post-Implementation Wash-Up.md>).

### Later: releases and workspace acceptance

- When each addon is actually released, follow the normal review, test and
  approval gates; a first review needs no previous approved review. Confirm
  the uploaded version is accepted. Tim has agreed to assume the FBG
  date-to-`1.2.0` transition is acceptable for now.
- Record NOM's dependency versions and assess supported minimums as part of
  its release work; they do not block development.
- Verify Debug Key bindings and the current runtime's suite during each
  approved release test. The recorded FBG 6/6 was for `1.0.0`, not `1.2.0`.
- Workspace acceptance remains pending. AC3 and AC5 need their old
  split-installation wording mapped to the current workflow; the original AC6
  scratchpad list is missing. These evidence gaps do not block development.

The [master TODO](../../Tasks/TODO.md) tracks each addon's next release
process verification. No extra release is required just to exercise it.

The earlier planning sections retain pre-switch DEV/release assumptions as
historical context. They are not current operating instructions; use the
[release process](../../Processes/Release.md) and
[addon interface](../../Processes/AddonInterface.md) for the single-installation
workflow. AC3 and AC5 still need the acceptance clarification listed above.

## Acceptance evidence and limitations

This is a preliminary evidence snapshot, not an assessment of acceptance.
The [implementation record](<002 SharedProjectGuidance - Implementation Plan.md>)
contains earlier results and provenance; the current checks below do not
replace its historical evidence.

| Criterion | Evidence | Still pending or limited |
|---|---|---|
| AC1 | Shared release tools and IC offline tests are run from MAS; the [IC runner](../../AddOns/InventoryCompanion/Tests/Run-RuleTests.py) obtains its checkout from the MAS profile. A static search found no named MAS-tool or repository references in the four installed addons' Lua, XML or text files. | Static search is not an exhaustive caller audit. |
| AC2 | IC offline tests and fixtures are in MAS and use the selected checkout and Git history. The current offline run passed 625/625 with Lua 5.1 syntax checks. | The earlier 628/628 result predates removal of three DEV-only tests. Offline tests do not prove in-game behavior. |
| AC3 | The historical implementation record describes the shared identity conversion used by IC tests. | **Blocked:** agree how this split-installation criterion applies to the single installation before assessing it. |
| AC4 | Synthetic packaging tests cover two addon identities, separate backup paths and rejection of an invalid second profile without changing the first addon's data. | Synthetic fixtures do not establish every live addon configuration. |
| AC5 | Package, publisher and result-reader tests passed 46, 18 and 11 assertions respectively. | **Blocked:** agree how the criterion's release-conversion wording applies now. End-to-end release verification remains pending. |
| AC6 | The [process index](../../Processes/README.md), [addon interface](../../Processes/AddonInterface.md), [release process](../../Processes/Release.md) and implementation record are present. The record reports earlier link repairs. | A complete current audit of every listed document is not recorded. |
| AC7 | The implementation record records the IC deleted-file inventory and dispositions, including two documented exceptions. Two relocated documents were compared with their pre-switch IC revisions; their text matches after normalizing Markdown link destinations. | This is not an exhaustive review of inbound links or retained material, nor a byte-identical comparison. |
| AC8 | The installation switch, backups and historical test results are recorded. Current work includes modified FBG identity files and untracked FBG/NOM publishing drafts; the comparisons below distinguish these from published sources. | No exhaustive audit of every actual change and test input has been recorded. |
| AC9 | The [master TODO](../../Tasks/TODO.md) retains addon-specific IDs and separate future release tests. Two stale IC task links, for the unapproved settings mockup and the F16 investigation, were repaired to point to the matching archived documents. | The trace is representative; it does not establish that every historical reference and release record is complete. |
| AC10 | This checklist distinguishes recorded results, pending checks, unavailable configurations and acceptance. | Keep the evidence current as outstanding work progresses. |
| AC11 | IC, NOM and FBG loaded to run suites while MAS was not installed as an ESO addon; Tim confirmed TimCollectibles works. Static searches supplement those observations. | Package-level independence and the end-to-end release workflow remain to be verified; the library has no runtime yet. |
| AC12 | The [addon interface](../../Processes/AddonInterface.md) defines ownership, profiles, Debug Key suites and the common result. Result-reader tests cover valid and invalid results. | Complete verification across all addons and interface cases is not recorded. |
| AC13 | Chat-launched in-game suites passed IC 118/118, NOM 10/10 and FBG 6/6. | Debug Key bindings and dependency coverage are not established. FBG's result is from 1.0.0, not the current 1.2.0; TimCollectibles and the library lack the required interface. |

## AutoNomNom dependency feedback

The [ESOUI listing comment](https://www.esoui.com/downloads/info4897) flags
missing dependency version checks and visible dependency information.
The draft ReadMe header now names both required libraries; publication is
still pending. The comment also raises server-dependent SavedVariables as
optional, not as a required change.

The [LibAddonMenu listing](https://www.esoui.com/downloads/info7-LibAddonMenu.html)
documents minimum-version syntax such as `LibAddonMenu-2.0>=30`; it lists
version 2.0 r43. The
[LibFoodDrinkBuff listing](https://www.esoui.com/downloads/info1902-LibFoodDrinkBuff.html)
lists version 19. These published versions do not prove which versions were
used in the recorded NOM test, or the oldest versions NOM supports. Do not
invent minimums: record tested dependency versions, then update the manifest
and publishing header consistently using supported evidence.

NOM calls `LIB_FOOD_DRINK_BUFF:IsFoodBuffActiveAndGetTimeLeft("player")`
and uses its three returns. The library's published history says its global
appeared in version 8, but does not establish when that particular method
appeared. NOM also uses `LibAddonMenu2:RegisterAddonPanel` and
`RegisterOptionControls`, including header, slider, checkbox, divider and
description controls. LAM's history records the divider in r22 and the
`LibAddonMenu2` global in r28; it does not establish compatibility of every
option NOM uses. The installed libraries were observed at AddOnVersion 19
and 43 respectively, but their loaded versions were not recorded for NOM's
10/10 test. Neither observation establishes a tested minimum.
[ESOUI dependency guidance](https://www.esoui.com/forums/showthread.php?t=10790)
describes `>=` in terms of the dependency's integer `AddOnVersion`.

## Proposed first-release review scopes and change summaries

The [review template](../../Processes/Templates/ReleaseReview.md) permits
`Baseline review: NONE` and `Review mode: FULL` when no approved baseline is
available. For both addons, review the entire manifest-listed runtime and
tests, plus publishing material, under that standard. Compare against the
verified published ZIP backup as historical evidence, not as an approved
source-review baseline. These comparisons are not release reviews; the
reviews remain subject to release authorization.

- **FBG:** Review runtime behavior, Debug Key routing, diagnostics, the
  release suite and publishing documents. Compared with the published backup,
  the manifest changes from `2026-09-26` to `1.2.0`, adds AddOnVersion
  `10200`, diagnostics and the test file; the init file adds the runtime
  version. The main runtime adds diagnostics and suite execution in place of
  the former debug group listing. Bindings, variables and utils were unchanged
  in this comparison. The `1.2.0` manifest and init changes are uncommitted;
  the publishing body and header are untracked drafts. ESOUI's published
  listing says `2026-10-06`, not the ZIP manifest's `2026-09-26`; the header
  reflects that listing. The prior 6/6 test used `1.0.0`.
- **NOM:** Review warning and state behavior, dependency API use, Debug Key
  routing, diagnostics, the release suite and publishing documents. Compared
  with the published backup, the manifest changes from `1.01` to `1.1.0` and
  adds AddOnVersion `10100` and diagnostics. Runtime changes include
  synchronized versioning, testable food detection and warning intervals,
  diagnostics, `/autonomnomloop` and suite execution. The tests were
  substantially revised, including warning timing and bounded synthetic
  performance checks. Bindings and utils were unchanged in this comparison.
  The publishing body and header are untracked drafts. The listing says
  `2026-09-30`, unlike the ZIP manifest's `1.01`; the header reflects the
  listing. The 10/10 result does not establish dependency minima.

These are historical comparison summaries, not required baselines or
completed release reviews. FBG and NOM have initial source Changelogs under
`[current version]`. Their old listing/manifest differences do not block
development.

## TimCollectibles interface inventory and proposed scope

The installed manifest lists `timCollectibles.lua` and `bindings.xml`, version
`2026-08-30`, API `101046` and optional `VotansKeybinder`. It has no
SavedVariables, AddOnVersion, Debug Key or suite. Its runtime has a lowercase
`name`, but not the interface's `Name`, `SettingsName` and `Version` identity
literals. It handles collectible cooldowns, assistant tap/hold and mount
behavior. There is no MAS profile or common diagnostics result.

The [shared review template](../../Processes/Templates/ReleaseReview.md)
contains prefilled author certifications, including submission rights and
fork/takeover permission. Preserve those fields; check their applicability and
supporting evidence with Tim for each addon rather than assuming an IC
certification resolves a different addon's provenance.

The addon's existing `readme.txt` identifies
[tralce's Collectible Keybinds](https://github.com/tralce/tralceCollectibles)
as its source, itself a fork of
[code65536's addon](https://www.esoui.com/downloads/info2309-KeybindingMiscellaneousMementos.html).
That README credits [RidinDirty](https://www.esoui.com/downloads/info3560-RidinDirty.html)
for mount code; `timCollectibles.lua` also credits Essential Housing Tools for
key-chording code. Both source-code credit comments were already present in
tralce's upstream code. The draft publishing body now names these sources.
On the original addon's ESOUI page, code65536 encouraged tralce to create an
independent version; that exchange does not by itself establish the rights for
every subsequent use. No licence file was visible in the root of tralce's
repository during this check. The upstream ESOUI listing was last updated on
2025-06-03. Tim reports contacting the author without a response, requesting
permission and offering to remove his addon if requested; he says permission
has not been granted. The existing
[Tim's Collectibles listing](https://www.esoui.com/downloads/fileinfo.php?id=4822)
explicitly attributes the original work and is public; Tim reports it was
accepted by ESOUI moderators with that attribution. A moderator also commented
on the listing about general upload guidance, and sinnereso suggested posting
it as a patch to tralce's addon. This history does not itself establish
permission for a further release. This is not a completed review.

For discussion, scope the missing identity and version declarations, profile,
Debug Key suite and diagnostics result, preserving existing behavior. Cover the
cooldown, assistant and mount decisions with safe synthetic functional tests
and a bounded synthetic performance case; tests must not invoke live
collectible actions. Lua 5.1 and the normal in-game suite requirements apply.
The current profile contract requires a settings SavedVariables identifier
followed by diagnostics, but this addon has no settings. Whether to add an
otherwise unnecessary settings table or change the shared contract is an open
design decision, not approval of either approach. Specification, independent
review and implementation gates still apply.

## LibTimsUtilities dependency-name research

[LibManifest](https://www.esoui.com/downloads/info2357-LibManifest.html)
documents a standalone installation and `DependsOn: LibManifest`, and
describes its file name as the folder and manifest file name. The
[LibAddonMenu listing](https://www.esoui.com/downloads/info7-LibAddonMenu.html)
gives `LibAddonMenu-2.0>=30` as a dependency example.
[ESOUI author guidance](https://www.esoui.com/forums/showthread.php?t=11595)
describes required dependencies as controlling load order and disabling an
addon when a dependency is unmet.

A consistent proposed identity is folder `LibTimsUtilities`, manifest
`LibTimsUtilities.txt`, and eventual `DependsOn: LibTimsUtilities` with a
tested integer minimum when one exists. These examples do not prove all ESO
loader naming rules or load order for this library. Verify those in game when
a runtime exists; leave the unfinished SharedUtilities specification and its
design decisions for their normal discussion and approval gates.

## Basic setup (2026-12-16)

- IC, NOM and FBG already declare diagnostics SavedVariables and have
  in-game test suites. Their existing results and limitations are recorded
  above; no new in-game run was performed.
- NOM now has an initial source Changelog and its profile enables packaging
  and publishing for ESOUI ID 4897. Its ReadMe remains a draft.
- TimCollectibles now has draft ReadMe body and Changelog sources. Its new
  [offline tests](../../AddOns/TimCollectibles/Tests/TimCollectiblesTests.lua)
  passed 8/8 under Lua 5.1 using stubs; no live collectible action or
  SavedVariables was touched. They do not replace the required in-game
  Debug Key suite.
- LibTimsUtilities has placeholder ReadMe body and Changelog sources; they do
  not claim the unimplemented library is available.

Run the TimCollectibles offline tests from MAS with the existing `lupa`
Lua 5.1 runtime:

```powershell
$addon = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\TimCollectibles\timCollectibles.lua'
$test = '.\AddOns\TimCollectibles\Tests\TimCollectiblesTests.lua'
python -c "from lupa.lua51 import LuaRuntime; import sys; r=LuaRuntime(); r.globals().arg=r.table_from({1:sys.argv[1]}); r.execute(open(sys.argv[2], encoding='utf-8').read())" $addon $test
```

## FBG publishing preparation (2026-12-16)

The source Changelog records the changes since the verified published ZIP
under `[current version]`; it does not assert an approved review baseline.
The profile now enables packaging and ESOUI publication for listing 4920.
The profile, capabilities and three nonempty publishing sources were checked;
the isolated packaging and publisher suites passed 46 and 18 assertions.
The ReadMe header still identifies the published date-style version and must
be updated for the agreed release. No package or upload was produced.

## Current progress (2026-12-15)

Done: MAS holds the shared processes, templates, release tools and addon
profiles. The single-installation release tools were reworked in `dfe59a3`
and the process docs in `c678bc1`; PackageRelease, Publish-ESOUI and
Read-ReleaseSuiteResult pass (46, 18 and 11 assertions). IC's offline tests
and docs are in MAS (625/625 pass, after removing three DEV-only tests). The
MAS/addon interface is written
([AddonInterface.md](../../Processes/AddonInterface.md)). IC, NOM and FBG
have a Debug Key release suite that writes the common result line. On
2026-12-15 every addon repository was committed with release names, the old
release folders and all settings files were backed up to
`live\SingleInstallSwitch-backup-20261215-013341`, and IC's `_dev` settings
became `InventoryCompanion.lua`. Details are in the
[implementation plan](<002 SharedProjectGuidance - Implementation Plan.md>).

Completed on 2026-12-15:

- An AC1–AC13 evidence and limitations snapshot is assembled above; it is
  not an acceptance decision. IC's offline suite was rerun and passed
  625/625 with Lua 5.1 syntax checks.
- NOM's ESOUI dependency feedback was assessed and linked above; tested
  dependency minimum versions remain unestablished.
- The switch to single installations is complete: every addon repository is
  committed with release names, the old release folders and settings files are
  backed up, IC's `_dev` settings became `InventoryCompanion.lua`, and all five
  `_DEV` folders were renamed to their release names and reopened in the
  workspaces.
- In-game release suites invoked by chat and saved after reload, verified
  using the standard result reader: IC 1.10.1 118/118, NOM 1.1.0 10/10, and
  FBG 1.0.0 6/6. These results do not verify Debug Key bindings or dependency
  coverage.
- FBG has a MAS profile and its ESOUI listing ID is 4920. Its source Changelog
  is prepared under `[current version]`, and packaging and publishing are
  configured. This does not constitute a release review or authorization.
- FBG's published ZIP was downloaded in memory and its MD5 matched ESOUI's
  API (`dbc3cb49f14300ef1dd3f1a5aa971612`). Every file matched the old
  local release backup byte-for-byte; the ZIP manifest reports `2026-09-26`
  although the ESOUI listing reports `2026-10-06`.
- FBG's checkout was deliberately moved to `1.0.0` in commit `80c890f`.
  A draft publishing ReadMe body has been added; it is not release approval.
- Tim subsequently selected `1.2.0` for FBG's checkout; its manifest version,
  numeric AddOnVersion, and runtime version have been updated together. The
  prior 1.0.0 in-game result does not test this changed runtime.
- Each addon project now has a publishing ReadMe header with the same AI
  disclosure. Published-version and dependency text is specific to each addon;
  the library header is marked unreleased.
- The release tools now ignore semicolon-prefixed manifest comments when
  identifying runtime files. The package test suite passed 46 assertions,
  the result-reader suite passed 11, and RuntimeIdentity succeeded for FBG
  and NOM. Independent review found no significant issues.
- Synthetic package tests now exercise two distinct addon identities and
  backup paths, including rejection of an invalid second profile without
  changing the first addon's data. Independent review found no significant
  issues.
- NOM now has a draft publishing ReadMe body. Its published ESOUI ZIP was
  checked in memory against ESOUI's MD5
  (`5fa34332f1ed58b75a7eff27bcb10e16`); every ZIP file matches the
  pre-switch NOM backup. The listing reports `2026-09-30`, but the shipped
  manifest reports `1.01` and has no AddOnVersion. No release tag or
  approved source-review baseline was found in the checkout.
- Comparing those verified published files with the current checkouts shows
  FBG added release diagnostics and a test suite in place of its former Debug
  action. NOM added release diagnostics and tests, moved its prior Debug loop
  to `/autonomnomloop`, and synchronized its version declarations. These are
  preliminary change summaries, not completed release reviews.
- NOM does not need a separate offline suite for this workspace migration:
  its in-game release suite passed 10/10. That result does not establish
  coverage of all behavior; future changes may warrant offline tests.
- Tim confirmed TimCollectibles loads and works normally. MAS is not installed
  as an ESO addon; IC, NOM and FBG loaded to run their in-game suites.
- A static search of IC, NOM, FBG and TimCollectibles Lua, XML and text files
  found no references to named MAS release tools or the MAS repository. This
  supplements, rather than replaces, package and independent-load checks.
- TimCollectibles is in scope; `TimCollectibles_DEV` was created and added to
  the workspace.
- TimCollectibles is public at
  [timparr/TimCollectibles](https://github.com/timparr/TimCollectibles).
  Tim decided not to add a licence: it forks tralce's unlicensed
  tralceCollectibles (itself a fork of code65536's addon), already credits
  tralce, and its source is already published on ESOUI.
- `Project\Processes`, `Tasks` and `Resources` were removed from IC.
  `Project\Publishing` remains and holds IC's authoritative publishing sources.
- MIT applies to MAS, InventoryCompanion, LibTimsUtilities, AutoNomNom and
  Flobot's Blame Game; each has an MIT `LICENSE`. Tim confirmed this for all
  on 2026-12-14. TimCollectibles remains unlicensed, as Tim decided above.
- All repositories are public or are in the process of being reconciled:
  MAS, IC (`feature/debug-panel`),
  [LibTimsUtilities](https://github.com/timparr/LibTimsUtilities),
  [AutoNomNom](https://github.com/timparr/AutoNomNom) and
  [FlobotsBlameGame](https://github.com/timparr/FlobotsBlameGame).
  Local repositories use the GitHub no-reply email.

## Release process redesign

Current steps summarised from [Release.md](../../Processes/Release.md).
**[split]** marks parts that exist only because of the separate DEV and
release installations. The New column is for the single-installation design.

| Current step | Purpose | New |
|---|---|---|
| 0. **Outline and wait.** Outline the release steps to Tim; wait for a go. | Tim controls when a release starts and knows what's coming. | No change |
| 1. **Agree the version.** Find the last published baseline (latest `v<version>` tag), update the `[current version]` changelog from cumulative changes, check the DEV manifest/runtime version and staging tool **[split: Stage packages the DEV version then advances DEV a patch, so never recommend below DEV]**, recommend a version, wait for agreement. | Version reflects what actually changed since the last real release; Tim decides. | As current, but check the version in the addon folder's manifest and init file. It is already one patch past the last release (step 13), so never recommend a version below it. |
| 2. **Finalize release documents.** Agree wording, replace the changelog placeholder, sync `Version`/`AddOnVersion`/init version. Prepare `Publishing\Current release` (after confirming the previous ZIP is on GitHub), create `ReleaseReview.md` (or an authorized hotfix waiver), build `ReadMe.bbcode` from header + body, copy `Changelog.bbcode`. | Freeze what users will read before review, so the review covers the real text; don't lose the previous package. | As current, except the publishing documents (ReadMe header/body and `Changelog.bbcode`) are authoritative in the addon folder; the MAS `Publishing\Source Documents` copies are dropped. `Current release` in MAS still holds the review draft and, later, the ZIP. |
| 3. **Diff the baseline and agree the change summary.** Committed DEV source vs the last approved review; draft **Changes reviewed**; stop for agreement. | Agree exactly what is being reviewed before judging it. | As current, using the committed source in the addon folder instead of "committed DEV source". |
| 4. **Review the code against the standards.** Fill the standards grid; fix obvious confirmed findings. | Catch defects and rule breaches before anything reaches users. | No change |
| 5. **Run synthetic/offline tests.** Record the pass rate only. | Cheap, safe regression check without touching live data. | No change |
| 6. **Review documentation** (header, body, changelog) and complete the report. | Listing and changelog are accurate for this version. | No change |
| 7. **Present findings; GO for UAT.** | Tim sees the evidence and authorizes in-game testing. | No change |
| 8. **DEV test round [split].** `-Action Backup` of release and DEV SavedVariables, `-Action RuntimeIdentity` of DEV, Debug Key autotests in DEV, Tim's DEV functionality report (UAT transfer prompt). Failure blocks staging. | Last check before staging: catch failures early so we don't have to backtrack (cancel the stage, fix, re-stage) later. Backup in case testing damages settings. | **Test round (the real test).** In the addon folder: back up its SavedVariables, record its runtime identity, run the Debug Key autotests, reload and check with `Read-ReleaseSuiteResult.ps1 -ExpectedVersion <version>`, get Tim's functionality report. If the schema changed, run the older-schema migration UAT here with a real backup. Failure: fix, commit, retest. |
| 8a. *(new step)* | Settle every document that ships before the freeze, so the frozen ZIP is final and never rebuilt. | Complete the review report with the step 8 test results and Tim's report. Put `ReleaseReview.md`, `ReadMe.bbcode` and `Changelog.bbcode` in the addon folder and commit. Present the commit, report, documents, ESOUI ID and compatibility target for **Tim's single release approval**; it authorizes steps 9 and 12 for that exact commit. |
| 9. **Stage [split]. GO to stage.** `-Action Stage` copies program files + `ReadMe.bbcode` into the release folder, substitutes `Name`/`SettingsName` and manifest identity, checks the runtime matches tested DEV, records the candidate identity, advances DEV's patch version. | Produce the release-named copy users will get, and prove it is the code that was tested. | **Freeze** (runs under the 8a approval; no separate GO). The tool assembles the exact file set from the 8a commit (runtime files, ReadMe, Changelog, review), refusing if the runtime differs from the identity tested in step 8. It runs the ESOUI package checks on that set, writes the results into the review's package rows (so the ESOUI reviewer sees them), commits that review update, builds the ZIP into MAS `Publishing\Current release`, verifies it byte for byte against the set, and records its SHA-256 for the tag and GitHub Release. No copy into another folder, no renaming, no version advance. |
| 10. **Test the staged candidate [split].** Enable only the release copy; confirm version, identity and SavedVariables name; Debug Key suite again in release; reload; `Read-ReleaseSuiteResult.ps1 -Installation Release`; second backup; release-only checks; older-schema migration UAT using the release SavedVariables only. A defect means fix in DEV, retest, cancel stage, restore the agreed version, stage again. | Prove the renamed copy loads and works with release names and real release data, including migration from users' older settings. | **Removed.** No renamed copy to check; the freeze proves the ZIP runtime equals what step 8 tested. Result check and migration UAT moved to step 8. |
| 11. **Finalize the package.** Verify ReadMe/Changelog, complete the report (only the three package checks may stay pending), `-Action Finalize` (validates report, verifies candidate and ZIP, records SHA-256). Present links, ZIP name, hash, ESOUI ID and compatibility; one explicit final approval. | The ZIP contains exactly the tested files and approved documents; Tim approves one exact, identifiable package. | **Removed.** Docs settled at 6/8a, report completed at 8a, ZIP built and verified at 9, approval given once at 8a. |
| 12. **Upload.** `Publish-ESOUI.ps1 -Action Publish` (non-saving test, then live); confirm ESOUI reports the version. | Publish safely, and know for certain it went live with the right version. | Runs straight after a successful freeze, under the 8a approval: non-saving test upload, then live; report the ZIP name and SHA-256; confirm ESOUI reports the version. Any freeze or upload failure stops; a changed commit needs a new approval. |
| 13. **Clean up, commit, tag.** Archive completed plans, release commit **[split: keep DEV's advanced version]**, annotated `v<version>` tag with ZIP name and hash. | Permanent record of what was released, and the baseline for the next release. | No release commit needed: the 8a commit **is** the release. Tag it `v<version>` (annotated, with ZIP name and SHA-256). Then advance `Version`, `AddOnVersion` and the init version to the next patch (so development code never reports a released version), start a new `[current version]` changelog section, and archive completed plans in MAS, each as ordinary commits. |
| 14. **Push and GitHub Release (separate approval).** Push commit and tag; publish the verified ZIP as the GitHub Release asset. | Durable public copy of source and package; frees the working folder for next time. | Covered by the 8a approval (no separate GO): push the addon repo and tag, push MAS, publish the verified ZIP and the review as the GitHub Release assets. |
| Other split-only items: the DEV/release naming table, backups labelled DEV/RELEASE, the "don't enable both copies" rule, the hotfix waiver's DEV UAT evidence, the `AGENTS.md` DEV rules. | Keep two installations of the same addon from interfering. | |

## Overview / proposed changelog text

Draft, not a claim that the work is finished:

- **One development home.** Use MAS (`ESOAddonDevelopment`) to work on the ESO
  addons: shared processes, addon plans and records, offline tests, and release
  tools are maintained and run from MAS. MAS selects an addon and works with
  its development checkout; the addon does not call MAS tools.
- **Reusable release workflow.** A single release process and configurable
  tools support each addon independently, including single-installation
  identity, testing, review, freeze, packaging and publication safeguards.

Addons must run independently of MAS. The previous drafts also assumed that
the maintainer's development and tests must work without MAS; that approach
was abandoned. Other contributors may use their own development process.
This revision does not imply that the migration or generic tools are complete.

## Open questions

| ID | Question | Blocking phase and why |
|---|---|---|
| Q5 | RESOLVED: MIT for MAS and the addons covered by Tim's confirmation; TimCollectibles remains unlicensed at Tim's direction. | None. |

Preserve uncertain material and bring a genuine change or unresolved
disposition to Tim rather than assuming it is approved.

### Earlier checks (historical)

These observations predate the switch and may have been superseded by the
current progress and checklist above.

- IC's Debug Key runs its in-game tests, including performance checks, and
  saves detailed reports. Its existing diagnostic `testReports` is a history
  of structured entries. Preserve that history; put the common one-line
  result at `releaseSuite.testReports` in the diagnostic SavedVariables.
  Verify older readers and saved-data compatibility before using the change.
- NOM has a Debug Key binding and functional timing tests, but the key
  currently runs `DoLoop`, not those tests. The tests print individual
  results; no common saved result or performance check was found. NOM's
  manifest says version `1.01`, while its runtime declares `1.00`; it has
  no `AddOnVersion` or demonstrated DEV/release split. These are source
  findings, not test results.
- The four IC-local ESOUI shortcuts have been removed. The remaining VS Code
  settings support the editor. IC's Copilot instructions still list the old
  local test and release commands; update those entry-point instructions as
  the corresponding tools are adapted to MAS. Keep the existing multi-root
  workspace and needed editor settings; do not recreate the shortcuts.
- The remaining IC `Project` inventory has been checked. Keep the offline
  test runners, suites and fixtures under MAS `Tests`, along with the test
  evidence; keep the two developer utilities and their instructions in MAS.
  Move useful in-game test guidance to MAS, preserving addon-specific
  details. Place the two existing task documents under
  `Archived Plans\prehistoric`, and move the existing design history,
  reference and screenshot resources to their corresponding MAS folders.
  Keep runtime-loaded tests and necessary editor configuration in the
  addon. Do not retain duplicate copies merely because they existed before.
- For deleted tracked IC `Project` files, a comparison against same-named
  files in MAS found 61 with a content-identical candidate, 41 with only
  different candidates, and two without a same-named candidate:
  `DeveloperSetup.md` and `AddonLoadBehaviour.md`. This is a comparison with
  IC's committed versions, not proof that all uncommitted content was
  preserved. Verify differences before removing or overwriting anything
  further. `DeveloperSetup.md` was intentionally deleted; preserve the
  still-needed ESO API setup instructions without restoring the obsolete
  guide. Recover the referenced addon-load notes from Git as historical
  material, not current schema guidance, and repair their inbound link.

## Scope and non-goals

- MAS is the maintainer's development workspace for InventoryCompanion (IC),
  LibTimsUtilities (LIB), AutoNomNom (NOM), and future addons. Contributors may
  use MAS or their own development process; no separate contributor
  offline-test workflow is required now.
- Centralize the shared TODO, processes, templates, release tooling, offline
  test tooling and useful development documentation in MAS. Keep
  addon-specific plans, archives, generated release material, evidence and
  references identifiable by addon in MAS. Authoritative publishing sources
  remain in the addon checkout.
- Keep what is needed to continue developing IC and the other addons with the
  same processes and tools, starting from MAS and supporting work on one or
  multiple projects. Remove what is not needed after its purpose and safe
  disposition are established; preserve uncertain material until assessed.
- Remove the four IC-local VS Code ESOUI task shortcuts without replacing
  them. Keep the underlying publishing functionality available from MAS.
- Move the remaining useful non-addon-code material out of IC into MAS, or
  remove it only after establishing that it is no longer needed. Inspect
  dependencies, links, history and existing uncommitted changes first.
- Keep addon runtime code, manifests, required runtime assets and in-game tests
  with their addon. Necessary editor configuration may remain with the addon.
  Do not remove a file merely because it looks like a test: check whether its
  manifest or another runtime file loads it.
- Each addon must install, load and run without MAS or its tools. This runtime
  independence is separate from the maintainer's MAS-based development,
  offline testing and release process.
- Each addon must support the common MAS development interface, including a
  unit-test suite and whatever standard folders, files, identity/version
  declarations and other inputs the agreed interface requires. Follow the
  agreed layout and test requirements below; do not assume existing addons
  already comply.
- Move IC's offline tests, runners and required fixtures to MAS. Shared
  release-tool tests also live and run in MAS. MAS starts offline tests and
  tools and reads the selected addon's code, Git history or other inputs as
  needed. No addon code, test, script or task may invoke a tool in MAS.
- Generalize the release process, review and waiver templates, reviewer and
  formatting references, how-to guides and tools so they can be used for any
  addon. Retain addon-specific instructions or examples, clearly identified,
  where they are needed. Do not lose IC-specific testing knowledge while
  making the shared guidance generic.
- Except for this general plan and the related implementation plan, do not rewrite, summarize or
  restructure `.md` or `.txt` files. Make only small changes needed to
  generalize paths and examples, correct links, or keep the material usable
  after a move. Preserve content, history, approvals, findings and evidence.
- The work does not itself authorize a release, a live upload, a remote
  creation, a push, a commit, a branch switch, changes to live inventory or
  SavedVariables, or unrelated addon functionality changes. Addon setup or
  runtime changes needed for a future release require their own agreed scope.
- Repository licensing, NOM repository setup, addon-specific functionality
  and library implementation are not automatically included. Retain existing
  notices and third-party terms; do not assume rights to relicense material.

## User experience and behavior

### MAS and addon boundaries

- Start offline development tests and release operations from MAS. MAS selects
  one addon and locates its source checkout and MAS-owned records; it reports
  missing or invalid configuration instead of guessing another target.
- Addons are not required to invoke MAS tools. MAS can depend on the selected
  addon checkout and its Git history; offline testing is a MAS-side maintainer
  workflow, not a standalone addon-contributor requirement. Contributors can
  choose their own development process without imposing it on the maintainer.
- Players can install, load and use a packaged addon without MAS. MAS must not
  be a runtime dependency or appear as a required addon dependency.
- Keep one master TODO in MAS, including clearly identified unapproved
  proposals and cross-addon work. Follow IC's existing prefix and three-digit
  numbering convention: use `NOM` for AutoNomNom and `MAS` for workspace or
  multi-addon items. Assign the next unused number for the applicable prefix;
  preserve existing item IDs, references and section grouping.
- Put material that would otherwise go in an addon's `Tasks` folder under
  that addon's `Archived Plans\prehistoric` instead. Keep the master TODO as
  the active work list, and preserve each document's actual status: its
  location alone does not make an active investigation complete or an
  unapproved proposal approved.
- Keep feature specifications, plans, review records, archives, useful
  development resources and generated release materials in MAS under the
  appropriate addon, with shared material at the MAS level. Existing locations
  are an inventory, not proof that every move has been verified. (The former
  planning scratchpad is no longer on disk.)
- Keep each addon's authoritative README header and body BBCode, current
  changelog, user manual and their source assets in its addon checkout for
  contributors. MAS reads these sources to prepare a release; do not maintain
  competing authoritative copies.

### Agreed addon layout

Use the following common layout, illustrated with AutoNomNom. This is the
target, not a claim that NOM already has a DEV installation:

```text
ESO AddOns\
    AutoNomNom_DEV\
        AutoNomNom.txt
        AutoNomNom.lua
        AutoNomNom_UnitTests.lua
        Utils.lua
        bindings.xml
        Project\
            Publishing\
                Source Documents\
                Resources\

MAS\
    AddOns\
        AutoNomNom\
            Current Plans\
            Archived Plans\
                prehistoric\
            DevDocs\
            Resources\
                Reference\
                DesignHistory\
                Screenshots\
            Tests\
                Fixtures\
                Evidence\
            Publish\
                Current release\
            Saved Variable Backups\
```

Runtime filenames and folders may differ by addon. Runtime-loaded in-game
tests remain in the addon; MAS owns offline tests and their runners under
`Tests`. Shared processes, release tools and addon profiles are at the MAS
level. `Source Documents` contains the addon's authoritative README BBCode,
changelog and manual sources; `Publishing\Resources` contains their source
assets. `Current release` contains working release outputs, including the
verified ZIP. Some folders may have no content; Git does not track empty
directories. Do not treat the example runtime filenames as a universal
requirement.

### Offline and in-game tests

- Each addon must have a unit-test suite accessible through the agreed MAS
  interface. Specify its required entry point, invocation and result reporting
  when the interface is agreed; do not assume every addon uses IC's test
  commands or that all suites have the same internals.
- Use IC's existing tests as the primary reference for the intended testing
  approach. NOM's current tests are more primitive and must not set a lower
  common standard; assess and address its gaps separately.
- Every addon must provide a Debug Key that runs its release unit-test suite
  and records the result at `releaseSuite.testReports` in that installation's
  diagnostic SavedVariables. This leaves IC's existing `testReports` history
  untouched. The minimum common result is one readable line:
  `timestamp | version | x/y tests passed`. MAS reads the timestamp, running
  version and passed/total counts from that line. The selected installation's
  SavedVariables identifies the addon; the release review associates the
  result with the candidate identity. Missing, malformed, failed or
  incomplete results cannot pass.
- One result is sufficient for MAS; addons may retain history, other test
  results or detailed diagnostic output separately. Performance checks
  contribute to the pass/fail count; separate structured performance fields
  are not required.
- Each addon defines its own release unit-test suite. As a minimum, it
  includes at least one functional correctness test and at least one
  performance test with a defined limit. This is not an exhaustive list:
  the suite must also cover the addon's important behavior and risks.
  Every test in the release suite must pass before release; skipped or
  incomplete tests are not passes. Define applicable performance tests and
  limits for each addon rather than assuming IC's thresholds apply unchanged.
- The Debug Key runs in ESO; MAS reads the resulting SavedVariables from
  outside the game. Results held only in game memory are not available in
  the on-disk file until ESO persists them, such as on reload or logout.
  Verify that the release result is associated with the unchanged candidate
  identity; do not impose an age limit on an otherwise valid result.
- The MAS-side IC suite must test the selected IC checkout, not a copied or
  stale source tree. It must retain the existing checks, fixtures, Git-history
  inputs, focused selectors and meaningful failure reporting.
- The IC saved-data test that currently uses `Convert-InstallationInit` must
  continue to test the release identity. Resolve the conversion from MAS,
  with addon-specific identity inputs, rather than copying the function into
  each addon or making the addon invoke MAS.
- In-game tests remain in the addon when they are runtime-loaded. Their
  execution and evidence are separate from synthetic tests; each release must
  use the selected addon's own in-game test entry point, not assume IC's Debug
  Key or `/ictest` applies to every addon.
- Existing or future tests for other addons use the same MAS-first direction;
  do not claim a suite exists or passes where it has not been established.

### Common addon interface

- Define a common, documented contract for how MAS finds and works with an
  addon: required standard addon and MAS-side folders/files, unit-test access,
  DEV/release identity and version information, and any additional inputs
  necessary for the agreed development and release workflows.
- Specify which items belong in the addon and which in MAS, how the selected
  addon supplies them, and how MAS validates and reports missing or invalid
  items. Addon implementations may differ internally as long as they satisfy
  the agreed contract.
- MAS initiates these operations; the addon does not call MAS tools. Interface
  compliance must not introduce a MAS runtime dependency. Other contributors
  may develop the addon using their own process.
- Inventory each existing addon's compliance and gaps. Do not claim a suite,
  folder or interface exists before checking it; agree any addon changes needed
  to meet the contract before making them.

### Release process and tools

- The same documented workflow applies to one selected addon per release.
  Other addons are not staged, tested, versioned or released as a side effect.
  Cross-addon features may be released independently.
- MAS-owned addon profiles provide the selected checkout, names, paths and
  other differing inputs. Invalid, missing, ambiguous or mismatched inputs
  fail visibly before a destructive or release operation.
- Profiles identify paths, DEV/release identities, publication targets and
  addon-specific offline test entry points where needed. Read versions and
  other reliably available information from the addon instead of duplicating
  it. Credentials stay outside the profile; missing publication targets
  matter when the corresponding operation needs them. Profile field names
  and serialization are implementation details, not new addon behavior.
- Prepare the combined release README from the addon's authoritative BBCode
  sources in MAS, and copy it to the staged release installation. Keep the
  working changelog, release review and verified ZIP in that addon's MAS
  release working area. Package and verify the intended staged files and
  release documents; do not blindly ZIP unrelated contents.
- After ESOUI publication is confirmed, commit the relevant MAS and addon
  changes under the applicable authorizations. Tag the addon release commit
  with the ZIP filename and hash; after separate push/GitHub approval, attach
  the exact ZIP to its matching GitHub Release and verify the published asset.
  A Git tag identifies the package but does not contain it.
- Retain the local ZIP in the current-release working area through publication
  and until that area is prepared for the next release. Before clearing it,
  confirm the matching GitHub Release asset is published and its hash matches
  the release record. Do not delete the local ZIP immediately after upload.
- All addons are intended to have distinct `_DEV` and release installation
  identities, including distinct settings SavedVariables names. Staging
  creates the release candidate programmatically from the selected DEV addon;
  it does not rename the DEV checkout. The profile must describe the actual
  identity locations and values, and staging must validate them. Existing
  addons should adopt IC's existing DEV/release and versioning approach.
  Assess each addon's actual differences and protect its data; do not silently
  convert an existing runtime, installation, saved data or version.
- Versions use `major.minor.patch`; `AddOnVersion` is
  `major * 10000 + minor * 100 + patch`, with minor and patch in `0..99`
  and a positive 32-bit result. The manifest and runtime version must agree.
  Stage packages the agreed DEV version and advances DEV to the next patch;
  it must fail before staging if the next patch cannot be represented.
- Preserve the established gates: discuss and agree the version and release
  wording; review and run applicable synthetic tests; obtain separate GO for
  DEV UAT and GO to stage; test the selected addon's DEV runtime and record
  actual results; run the release suite in the staged installation and
  verify the staged identity, load and release-only saved-data behavior;
  verify the final package and obtain approval of its exact bytes and target
  before upload; obtain separate approval for GitHub push and publication.
  A hotfix waiver only skips the explicitly authorized review scope, not
  the other gates.
- Preserve runtime-identity and candidate/hash verification, version
  synchronization, safe handling of existing installations, saved-variable
  backup and migration safeguards, package verification, token protection,
  explicit failures and cancellation/recovery. Synthetic validation must
  never stage or upload an actual release or alter live user data.
- Generalize the existing release and test checks for the selected addon
  rather than redesigning them. Investigate actual differences and report a
  genuine incompatibility or required behavior change for decision.

## Pre-switch state, preservation and compatibility

The state described here is the pre-switch planning snapshot, not a current
inventory. Refer to Current progress above for completed work.

- `C:\Git\ESOAddonDevelopment` exists as MAS. Shared process files, templates,
  release scripts, IC plans and publishing materials have already been moved
  there; the agreed authoritative publishing sources need to be returned to
  the addon checkout. MAS currently has no commits; IC has uncommitted changes, including
  moved-file deletions and unrelated work. Preserve all of them.
- IC still contains development docs, tools, tests, fixtures, test evidence,
  resources, instructions and editor configuration. Some moved files have
  broken old references. The inventory and dispositions must be verified
  against the actual workspace, not assumed from the old draft.
- The IC offline runner currently locates its source relative to itself,
  reads addon files and historical Git revisions, and calls the former
  `Project\Publishing\ReleaseWaiver.ps1` path. That script has moved to MAS;
  the current runner is therefore not yet adapted to the new layout.
- The release tools currently in MAS still contain IC-specific names and old
  relative paths. Their presence in MAS does not establish that they work
  there or support other addons.
- LIB currently has planning/scaffolding but no addon manifest or runtime;
  NOM currently has a release-named installation rather than the intended DEV
  layout. Do not claim either is ready for generic staging.
- Preserve file content and relevant provenance, historical records,
  third-party notices and inbound links. Verify a destination before removing
  a source. Do not overwrite or delete uncertain material, release packages,
  private backups, credentials, or unrelated uncommitted changes.
- Maintain the distinction between the release and DEV SavedVariables global
  names and disk files. When schema changes, actual older-schema migration
  evidence and the release process's backup, logout, restore and recovery
  safeguards remain required. This migration of development tooling does not
  itself change saved-data schema.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | MAS is the entry point for offline tests and release tools; addon code, tests, scripts and tasks do not call MAS tools. | Inspect affected callers and run the MAS entry points against configured addon inputs. |
| AC2 | IC offline tests and required fixtures are in MAS and exercise the selected IC source and required Git history; in-game/runtime-loaded tests remain in IC. | Compare test/fixture inventory and test results, trace selected checkout and historical inputs, and inspect IC's manifest and callers. |
| AC3 | IC saved-data tests exercise the converted release identity using the shared MAS conversion, without an addon-side MAS call or duplicated conversion. | Run focused saved-data tests and conversion tests, including invalid or missing identity declarations. |
| AC4 | A selected addon can be processed independently with its own configured identities and paths; invalid, absent or conflicting inputs fail visibly before changing targets. | Run synthetic fixtures for at least two distinct addon identities and negative cases; verify unrelated targets remain unchanged. |
| AC5 | Release conversion, version progression, review/waiver and approval safeguards, candidate and ZIP verification, recovery and publishing safeguards are preserved. | Run existing adapted packaging and uploader tests plus focused identity, version, failure and safety cases using synthetic fixtures only. |
| AC6 | Shared release and how-to material is usable across addons without erasing addon-specific knowledge or changing document structure unnecessarily. | Inspect each scratchpad-listed document and its links against the selected-addon workflow and the editing constraints. |
| AC7 | Each remaining IC non-runtime item has a verified disposition; retained or moved material and inbound references remain usable, with no unexplained loss. | Compare inventories and contents, inspect destination links and record decisions for uncertain items. |
| AC8 | No unintended addon runtime, live SavedVariables or inventory changes, release, upload, commit, push or branch switch occurred. | Inspect the actual changes and test inputs; record any separately authorized action and evidence. |
| AC9 | The master TODO and addon-specific records remain discoverable, preserve IDs and proposal status, and cross-addon work does not require simultaneous releases. | Trace representative IC and cross-addon entries, plans and release records. |
| AC10 | Actual results, unavailable addon configurations and any work still pending are reported without claiming unperformed tests or acceptance. | Review recorded evidence and outstanding items. |
| AC11 | Each addon installs, loads and runs without MAS; contributors may use a different development process. | Inspect manifests, runtime callers and package contents for MAS dependencies; verify addon load independently of MAS when an approved in-game check is available. |
| AC12 | The common MAS/addon interface explicitly defines required folders and files, the Debug Key and unit-test entry points, the SavedVariables result key and line, performance coverage, identity/version inputs, ownership and missing-input behavior. | Review the agreed contract and validate complete, incomplete, malformed and mismatched-candidate synthetic results and addon examples. |
| AC13 | Each in-scope addon meets the agreed interface, including a Debug Key and a release unit-test suite with at least one functional correctness test and one performance test with a defined limit, or its specific missing implementation remains explicitly pending. Every test in the release suite must pass before release. | Check each addon against the contract and run applicable suites where implemented; inspect persisted results and record actual results and gaps. |

## Options and product decisions

The earlier DEV/release split decisions below are retained for history and
superseded by the single-installation workflow described above.

| ID | Decision | Evidence |
|---|---|---|
| D1 | MAS is the development starting point; addons must not call MAS tools. | Tim: \"nothing is going to be allowed to use a tool in mas. that means the offline tests have to START from mas and call into the addons for their data (if needed)\". |
| D2 | Contributors may use MAS; independent contributor offline tests are not required at present. | Tim: \"I will always have mas and develop from it. contributers don't need to worry about the offline tests etc. (at the moment), but they could also have access to mas if they wanted to\". |
| D3 | All addons are intended to have DEV and release identities; staging performs the identity conversion. | Tim: \"all addons are going to have a _dev and releast identity\". |
| D4 | Move useful remaining non-addon material to MAS, update tests and release tools, and generalize how-to guides. | Tim: \"move it to mas, update the tests and release tools, and also update any how to guides to make them generic.\" |
| D5 | Preserve other Markdown and text documents' structure and content; only small generalization/link changes are allowed. This spec and plan were subsequently explicitly authorized for rewriting. | Tim: \"Don't rewrite any .md or .txt. files - don't summarize thinks, or restructure them\" and then \"please rewrite them both - mainly the spec\". |
| D6 | The former standalone-contributor drafts were abandoned in favor of proceeding and learning from the actual workspace. | Tim: \"they were abandoned in favour of a 'lets just do it and see what happens approach\". |
| D7 | One central TODO and independent addon releases remain the direction. | Earlier recorded decisions in this document: one shared backlog; one selected addon per release. |
| D8 | Addons must run independently of MAS; the maintainer's development process uses MAS, while others may use their own process. | Tim: "they need to RUN independently of mas - just not dev independently (using my dev process). others might have their own dev process". |
| D9 | The previously selected repository owner is `timparr`, with public visibility and MIT terms for material the project has rights to license. | Earlier recorded direction; actual licensing, rights checks and remote creation are separate work and are not authorized by this plan alone. |
| D10 | Every addon must support a common MAS interface, including a unit-test suite and whatever standard folders or other inputs are needed. | Tim: "every addon must also support mas via an 'interface' of sorts ... They must all have a unit test suite ... they must all have an 'xxx' folder ... whatever we need". |
| D11 | Keep authoritative user-facing publishing sources in each addon checkout; MAS holds release working files and reads those sources. Use per-addon MAS folders and profiles for development material and inputs. | Agreed in discussion after the proposed addon/MAS split. |
| D12 | Keep the current local ZIP retention process rather than deleting the ZIP immediately after GitHub publication. | Tim: "keep the current process - lets not change too much at once". |
| D13 | Put addon task-folder material in `Archived Plans\prehistoric`, rather than retaining a separate addon `Tasks` folder. | Tim: "anything that would go into the tasks can go into a subfolder of archived plans called 'prehistoric'". |
| D14 | Use the common MAS addon and addon-checkout layout shown above, with addon-specific runtime files. | Tim approved the illustrated NOM layout: "thats neat I think?" and "record that". |
| D15 | Use IC's tests as the reference when defining the desired testing approach, rather than NOM's more primitive current tests. | Tim: "nom will be very primitive. IC will have the sort of tests we want for this". |
| D16 | Each addon provides a Debug Key to run its release unit tests and write their results to a common defined SavedVariables key; each suite includes performance testing. | Tim: "every addon needs to define, in its sv file a place to dump test results and it must be in a defined key in there, then mas can access the result"; "every addon needs to define a debug key" and "every addon mush include, in its unit tests performace testing". |
| D17 | Initially proposed common structured test results with readable diagnostic text and IC's report history as a starting point; simplified by D19. | Tim asked which was better and said "record that" after the structured-results-plus-text recommendation. |
| D18 | Each addon defines its own release suite; every test must pass before release. At least one test checks functional correctness and at least one checks performance against a defined limit. These are minimum requirements, not an exhaustive list. Performance results need not have separate structured fields. | Tim: "each addon defines a set of tests, each test must pass before we can release. at least one test must be a performace test" and "this is not an exhaustive list, its a minimum requirement. record it". |
| D19 | The common result needs only one line with timestamp, version and passed/total tests. Store it at `releaseSuite.testReports` so IC's existing history remains unchanged. Addons may retain other reports; candidate identity, not report age, establishes the association with the release. | Tim: "It might be enough just to have a single line timestamp, version number, x/y tests passed" and "write it"; earlier: "it could be a week old if its the correct version and the code is the same". The nested location preserves IC's existing `testReports`. |
| D20 | Use one MAS-owned profile per addon for needed paths, identities, publication targets and offline test inputs; derive reliably available values rather than duplicate them. The exact representation is an implementation detail. | Tim agreed the proposed inputs, then clarified: "We are trying to keep what we have already, not redesign the whole thing." |
| D21 | Preserve and generalize existing checks and workflows for multiple addons. Remove a question only when it is answered, not merely because it concerns implementation. | Tim: "just make it work for multiple addons" and "don't remove questions because they are implementation detail, only remove them if they are answered by 'do it the way ic does it now'". |
| D22 | Follow IC's existing TODO numbering convention for other work: `NOM` for AutoNomNom and `MAS` for workspace or multi-addon items, each followed by the next unused three-digit number. | IC's master TODO uses the `IC` prefix, three-digit numbers and the next unused ID; Tim directed: "resolve the questions you can with the answer 'the way ic does it now'". |
| D23 | Keep the processes and tools needed to continue addon development from MAS; remove what is not needed. Remove the IC-local VS Code ESOUI shortcuts, but retain their underlying publishing functionality. | Tim: "if we don't need them, bin them" and "KEEP anything we need to carry on dev in ic (and the other addons) with the same processes and tools that we used to, but starting from mas" and "GET RID OF everything else". |
| D24 | Bring existing addons into the workflow using IC's DEV/release and versioning approach, assessing each addon's actual gaps and migration needs before making changes. | Tim: "resolve the questions you can with the answer 'the way ic does it now'" and preserve the same processes and tools for multiple addons. |

## Independent review

Reviewer: `workspace-plan-review` (independent rubber-duck agent)
Reviewed document revision/source identity: earlier draft; exact source hash
not recorded. Focused re-reviews addressed the path contract and common
result; the implementation plan records the reviewed revision and outcomes.

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| Moved release tools need explicit source paths. | Existing scripts still use the former IC-local layout. | None; preserve the existing workflow. | Added MAS/addon path ownership; the focused reviewer found the design addressed. |
| IC's existing `testReports` is not a single line. | The diagnostic store validates it as a list of reports. | None; preserve IC's history and the agreed single-line result. | Use the separate `releaseSuite.testReports` location; the focused reviewer found no confirmed current-reader contradiction. Older-reader tests remain PENDING. |

## Approvals and acceptance

- Product discussion agreement: APPROVED; licensing is separate from local planning
- Explicit general plan approval: APPROVED by Tim, 2026-12-14
- Acceptance: PENDING
- Actual acceptance evidence and disclosed limitations: PENDING

Tim approved the plans and authorized execution on 2026-12-14.
