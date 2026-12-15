# General Planning for Workspace

Status: APPROVED for execution; acceptance pending
Work item: SharedProjectGuidance
Owner: @Tim-P
Updated: 2026-12-14
Related: [implementation plan](<002 SharedProjectGuidance - Implementation Plan.md>)
Process: [feature development](../../Processes/FeatureDevelopment.md)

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

## Current progress (2026-12-15)

Done: MAS holds the shared processes, templates, release tools and addon
profiles. The single-installation release tools were reworked in `dfe59a3`;
PackageRelease, Publish-ESOUI, and Read-ReleaseSuiteResult pass (42, 18,
and 11 assertions). IC's offline tests and docs are in MAS (628/628 pass). The MAS/addon interface is written
([AddonInterface.md](../../Processes/AddonInterface.md)). IC and
NOM have a Debug Key release suite that writes the common result line. The
workspace holds only `_DEV` folders: `InventoryCompanion_DEV`,
`AutoNomNom_DEV`, `LibTimsUtilities_DEV`, `FlobotsBlameGame_DEV` and `TimCollectibles_DEV`. The live `AutoNomNom` is
restored to its original state. Details are in the
[implementation plan](<002 SharedProjectGuidance - Implementation Plan.md>).

Still to do before this work can be accepted:

- [ ] **Switch to single installations.** For each addon (with ESO closed, a
  verified backup and Tim's go): move the repository into the release-named
  folder, commit the release names in the manifest and init file, update the
  workspaces. Settings: NOM, FBG and TC keep their release settings (their
  `_DEV` folders are new, so their `_dev` data is only test data). IC keeps
  Tim's `_dev` settings: with ESO closed and both files backed up, copy
  `SavedVariables\InventoryCompanion_DEV.lua` to `InventoryCompanion.lua`,
  renaming the `InventoryCompanion_SavedVariables_dev` table to
  `InventoryCompanion_SavedVariables` (`InventoryCompanion_Diagnostics` keeps
  its name); keep the replaced release file as a backup. Move IC's git-ignored
  `generated-eso-api` folder (the editor's ESO function reference) into MAS,
  git-ignored there too, and point the update script, its setup doc and every
  addon's editor settings at it, which also fixes LIB's link through
  `InventoryCompanion_DEV`. Drop the Python project entry from IC's editor
  settings (it created an empty `.venv`, since deleted). Then turn the
  redesigned release process above into `Release.md` and rework the release
  tools, review template, AddonInterface and the `AGENTS.md` DEV rules to match.
- [ ] **In-game Debug Key runs (Tim).** Press the Debug Key in IC DEV and in
  `AutoNomNom [DEV]` (with AutoCategory, FCO and TTC loaded for IC, because
  warnings count as failures), reload, then check the saved result with
  `Read-ReleaseSuiteResult.ps1 -Installation DEV`. Evidence for AC12/AC13.
- [ ] **AC11 load without MAS and a staged release run.** Confirm each addon
  loads with MAS absent, and run the MAS release tools end to end at IC's next
  release.
- [x] **TimCollectibles.** In scope; `TimCollectibles_DEV` created and in the
  workspace. Still open: how it fits the interface without SavedVariables.
- [x] **TimCollectibles licence.** Tim's decision: no licence, public
  repository. It forks tralce's unlicensed tralceCollectibles (itself a fork
  of code65536's addon), already credits tralce, and its source is already
  published on ESOUI. Public at
  [timparr/TimCollectibles](https://github.com/timparr/TimCollectibles).
- [ ] **Flobot's Blame Game gaps.** `FlobotsBlameGame_DEV` is in the workspace
  and public at [timparr/FlobotsBlameGame](https://github.com/timparr/FlobotsBlameGame)
  (MIT). Still needs a diagnostics SavedVariable and Debug Key release suite,
  then a profile, packaging and ESOUI ID; retire the old folder when ready.
- [ ] **AutoNomNom gaps.** Reconcile manifest version `1.01` with runtime `1.00`;
  set up packaging (load check, release working area, version handling);
  record the ESOUI ID; decide whether it needs an offline suite. Retire the old
  `AutoNomNom` folder when the DEV copy is ready to release.
- [ ] **LibTimsUtilities.** Independent review and approval of the
  [SharedUtilities spec](<../../AddOns/LibTimsUtilities/Current Plans/SharedUtilities/001 SharedUtilities - Specification.md>)
  and plan before any code. Decide how dependents' `DependsOn` names the
  library while its DEV copy is installed as `LibTimsUtilities_DEV`. Add a
  profile, Debug Key suite and result line once code exists.
- [x] **Empty IC folders.** `Project\Processes`, `Tasks` and `Resources`
  removed 2026-12-15. `Project\Publishing` stays: it holds IC's authoritative
  publishing sources.
- [x] **Q5.** MIT for all: MAS, InventoryCompanion, LibTimsUtilities,
  AutoNomNom and Flobot's Blame Game each have an MIT `LICENSE`, confirmed by
  Tim 2026-12-14 ("mit for all!"). TimCollectibles is excluded until its
  upstream licence question is settled.
- [x] **Version control.** All public: MAS, IC (`feature/debug-panel`),
  [LibTimsUtilities](https://github.com/timparr/LibTimsUtilities),
  [AutoNomNom](https://github.com/timparr/AutoNomNom) and
  [FlobotsBlameGame](https://github.com/timparr/FlobotsBlameGame). Each local
  repository commits with the GitHub no-reply email.
- [ ] **Acceptance.** Tim reviews the evidence against AC1–AC13 and accepts.

## Overview / proposed changelog text

Draft, not a claim that the work is finished:

- **One development home.** Use MAS (`ESOAddonDevelopment`) to work on the ESO
  addons: shared processes, addon plans and records, offline tests, and release
  tools are maintained and run from MAS. MAS selects an addon and works with
  its development checkout; the addon does not call MAS tools.
- **Reusable release workflow.** A single release process and configurable
  tools support each addon independently, including DEV/release identities,
  testing, staging, review, packaging and publication safeguards.

Addons must run independently of MAS. The previous drafts also assumed that
the maintainer's development and tests must work without MAS; that approach
was abandoned. Other contributors may use their own development process.
This revision does not imply that the migration or generic tools are complete.

## Open questions

| ID | Question | Blocking phase and why |
|---|---|---|
| Q5 | RESOLVED 2026-12-14: MIT for MAS and every addon ("mit for all!"). | None. |

Preserve uncertain material and bring a genuine change or unresolved
disposition to Tim rather than assuming it is approved.

### Checks completed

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
        AutoNomNom_DEV.txt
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

## Current state, preservation and compatibility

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
