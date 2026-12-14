# SharedProjectGuidance: implementation plan

Status: APPROVED for execution; acceptance pending
Work item: SharedProjectGuidance
Owner: @Tim-P
Updated: 2026-12-14
Related: [general plan](<General Planning for Workspace.md>), [MAS and addon interface](../../Processes/AddonInterface.md)

This record replaces the earlier implementation plan, which is no longer on
disk. Scope, decisions D1–D24 and acceptance criteria AC1–AC13 are in the
[general plan](<General Planning for Workspace.md>). Tim approved the plan and
its execution: "I approve everything / execute the plan".

## Open questions

| ID | Question | Status |
|---|---|---|
| Q5 | License coverage and when to create a remote. | Open; not blocking (see the general plan). |

## Implementation tasks and record

### Task 1: Profile-driven MAS release tools

- Added `Release Profiles\InventoryCompanion.psd1` and `AutoNomNom.psd1`, plus
  `Release Tools\AddonProfile.ps1` (`Get-AddonProfile`,
  `Convert-InstallationInit` with a required profile, `Get-ReleaseSuiteResult`).
- `PackageRelease.ps1` and the ESOUI publish script take a required `-Addon`.
  Their working area is `AddOns\<Addon>\Publish` and backups go to
  `AddOns\<Addon>\Saved Variable Backups`. `Processes\Release.md` commands
  were updated to match.
- AutoNomNom packaging and publishing are disabled, with reasons recorded in
  its profile. Its DEV/release runtime identity is enabled (Task 5).

### Task 2: IC offline tests in MAS

- Moved IC `Project\Tests` (53 files) to `AddOns\InventoryCompanion\Tests`, and
  moved the two developer utilities and the DevDocs README to
  `AddOns\InventoryCompanion\DevDocs`. The runner tests the profile's IC
  checkout and uses its Git history, with `Convert-InstallationInit` loaded
  from MAS.
- Updated IC `.github\copilot-instructions.md` commands. Removed the obsolete
  IC `Project\Processes\README.md`. Empty IC folders remain because Windows
  refused to delete them. They contain no files.

### Task 3: Common release-suite result

- IC: `Core\DiagnosticLog.lua` adds `BeginReleaseSuite`/`CompleteReleaseSuite`,
  validates `releaseSuite.testReports` on load, resets only a malformed field,
  and `Clear` clears it. `Core\Tests.lua` writes the in-progress marker and
  final line. Release-suite totals now include `WARN` results, so skipped or
  pending checks prevent a passing result.
- NOM: the manifest declares `AutoNomNom_Diagnostics`; the Debug Key runs the
  release suite (9 functional checks plus a 1,000-iteration performance check
  limited to 100 ms). `DoLoop` is still available as `/autonomnomloop`. The
  original files are backed up in the session's files folder.
- MAS: `Read-ReleaseSuiteResult.ps1` reads the installation's SavedVariables
  and passes only a complete, all-passing line for the expected version.

### Task 4: Documentation

- Added [AddonInterface.md](../../Processes/AddonInterface.md) (AC12) and linked
  it from the Processes README.
- Preserved the ESO API setup instructions from the obsolete IC
  `DeveloperSetup.md` in
  [ESOApiSetup.md](../../AddOns/InventoryCompanion/DevDocs/ESOApiSetup.md), and
  restored the historical
  [AddonLoadBehaviour.md](../../AddOns/InventoryCompanion/DevDocs/AddonLoadBehaviour.md).
- Repaired 629 broken relative links after the moves. Links from MAS to IC
  code use relative paths across the two roots (`C:\Git` and the OneDrive
  AddOns folder on the same drive), so they depend on this machine's layout.
  Fourteen links to records or code deleted in earlier IC commits are now plain
  text naming the deleting commit.

### Task 5: NOM DEV/release split (Tim's workspace pattern)

- The workspace holds only `_DEV` installations. Created `AutoNomNom_DEV` from
  the changed NOM: manifest `AutoNomNom_DEV.txt`, title `AutoNomNom [DEV]`,
  SavedVariables `AutoNomNom_SavedVariables_dev AutoNomNom_Diagnostics`, and
  literal `Name = "AutoNomNom_DEV",` / `SettingsName =
  "AutoNomNom_SavedVariables_dev",` lines in `AutoNomNom.lua`.
- Restored the live `AutoNomNom` from the backup (hashes match) and removed the
  `AGENTS.md` pointer added on 2026-12-13, so it matches its 3 October state.
- The NOM profile now has the DEV split and runtime identity, with `InitPath`
  `AutoNomNom.lua`. The workspace root now points at `AutoNomNom_DEV`.
- Both copies share the global `AutoNomNom` table and binding names, so only
  one may be enabled at a time, as with IC.

### Task 6: LibTimsUtilities DEV folder

- LIB had no manifest or code, only docs and an empty git repository. Copied
  it to `AddOns\LibTimsUtilities_DEV` (954 files, all hashes match, same git
  status), moved the workspace root to it, and removed the old
  `LibTimsUtilities` folder. The release folder will be created by the first
  release.

## Deviations

- The IC-tests worker removed the temporary TTC guided-test hook from IC
  `Debug()` and added a test asserting that the Debug Key is never intercepted.
  The investigation was not shown to be finished, so the hook was restored and
  the test now checks both behaviors: an unhandled press runs the suite, and a
  handled press does not.
- NOM's in-progress marker and performance timing were changed to match IC:
  `IN PROGRESS`, and `GetGameTimeMilliseconds()` instead of the per-frame
  `GetFrameTimeSeconds()`, which cannot measure a synchronous loop.
- Added a required `DiagnosticsSavedVariable` field to the profiles so MAS can
  find each addon's result.

## Verification (actual results, 2026-12-14)

| Check | Result |
|---|---|
| `Release Tools\Test-PackageRelease.ps1` | PASS, 209 assertions |
| `Release Tools\Test-PublishESOUI.ps1` | PASS, 171 assertions; no network or credentials |
| `Release Tools\Test-ReleaseSuiteResult.ps1` | PASS, 32 assertions (complete, in progress, failed, malformed, oversized, missing, mismatched version, duplicate, other addon's result, profile rejection, script exit codes) |
| `python .\AddOns\InventoryCompanion\Tests\Run-RuleTests.py` from MAS | PASS, 628/628, including the v1.10.0/v1.9.0 diagnostic-reader tests |
| NOM Lua 5.1 syntax (`luaparser`) | PASS for all three `AutoNomNom_DEV` files; no Lua runtime available |
| NOM runtime identity substitution | DEV→release gives `AutoNomNom` / `AutoNomNom_SavedVariables`; round trip is byte-identical |
| Read-only check of the real IC DEV SavedVariables | Reader found the diagnostics table; no result yet (expected); file unchanged |
| IC deleted-file inventory | All 178 deleted files found in MAS except `.vscode\tasks.json` (removed at Tim's request) and `DeveloperSetup.md` (obsolete; ESO API section preserved) |

## Pending

- In-game Debug Key runs for IC and NOM in DEV, followed by
  `Read-ReleaseSuiteResult.ps1` against the saved result.
- AC11 load check without MAS, and staged-release runs, at the next release.
- NOM: manifest `1.01` vs runtime `1.00`, no packaging setup, no ESOUI ID,
  no offline suite.
- TimCollectibles: still a non-DEV workspace root; not set up.
- LibTimsUtilities: no code yet; decide how dependents name a library whose
  DEV copy has a different installation name.
- Q5.

## Independent code review and verification

Independent code review completed 2026-12-14:

- **F-1 (fixed):** `Get-ReleaseSuiteResult` threw on oversized numbers in
  the user-editable result line instead of returning a failed result. It now
  uses bounded parsing; two tests were added (32 assertions pass).
- **F-2 (decided by Tim, kept):** counting IC `WARN` lines in the release-suite
  total means any warning blocks a passing result. Tim (2026-12-14): "we do
  need to test that it works with autocategory loaded ... otherwise we could
  pass something that breaks when an integration is turned on". The release
  test setup must meet each warning's condition: AutoCategory loaded and
  started, FCO integration active with a backpack sample, and currency message
  checks available. Informational warnings, such as a localized currency name
  change, also block until investigated.

## Acceptance and handoff

Not yet accepted. Acceptance requires the pending in-game checks and Tim's
approval.
