# MAS and addon interface

This is the common contract between MAS and each addon it develops. MAS starts
every operation; an addon never calls MAS tools, and it installs, loads and
runs without MAS. Addon internals may differ as long as they meet this
contract. Agreed in
[General Planning for Workspace](<../Current Plans/SharedProjectGuidance/General Planning for Workspace.md>).

## Ownership

| Item | Owner and location |
| --- | --- |
| Runtime code, manifest, bindings, runtime-loaded in-game tests | Addon checkout |
| Publishing sources (`Project\Publishing\Source Documents`, `Project\Publishing\Resources`) | Addon checkout |
| Plans, DevDocs, resources, offline tests and fixtures | `MAS\AddOns\<Addon>\` |
| Release working area and SavedVariables backups | `MAS\AddOns\<Addon>\Publish\`, `MAS\AddOns\<Addon>\Saved Variable Backups\` |
| Shared processes, templates, release tools and addon profiles | MAS root (`Processes`, `Templates`, `Release Tools`, `Release Profiles`) |

The development workspace contains only each addon's `<Addon>_DEV`
installation, never the release installation. The DEV copy has its own
installation name, `[DEV]` title and `_dev` SavedVariables, set by literal
`Name`/`SettingsName` lines that packaging substitutes. The release
installation is a separate folder outside the workspace; enable only one of
the two in game. For an older addon, create `<Addon>_DEV` from it, develop
there, and retire the old folder when the DEV copy is ready to release.

Workspace files live in `C:\Git`. Each addon has `ESO-<short name>.code-workspace`
(`ESO-IC`, `ESO-NOM`, `ESO-Flo`, `ESO-TC`, `ESO-LIB`) containing MAS and that
addon's DEV folder; add LibTimsUtilities to an addon's workspace once that
addon depends on it. `InventoryCompanion-Libraries.code-workspace` contains
every DEV folder for cross-addon work. Every workspace must include MAS so
the shared rules and tools apply.

The standard MAS addon folder contains `Current Plans`, `Archived Plans`,
`DevDocs`, `Resources`, `Tests` (with `Fixtures` and `Evidence`), `Publish`
and `Saved Variable Backups`. Folders without content may be absent.

## Addon profile

Each addon has `Release Profiles\<Addon>.psd1`, loaded with
`Get-AddonProfile -Name <Addon>`. It declares:

- the DEV checkout path and manifest file name;
- installation names, runtime `Name`/`SettingsName` substitutions and manifest
  titles and SavedVariables for DEV and release;
- `DiagnosticsSavedVariable`, which must also be listed in the manifest's
  SavedVariables;
- the MAS addon folder, ESOUI target and offline test entry point;
- which capabilities are supported, with a reason for each unsupported one.

The version always comes from the DEV manifest (`## Version`, plus
`## AddOnVersion` where the addon uses it) and the addon's runtime version. The
profile never holds a version.

## Debug Key and release suite

- The addon provides a Debug Key binding that runs its release unit-test suite
  in game. A temporary investigation may take a Debug Key press, but when no
  investigation handles the press, the suite runs.
- The suite contains at least one functional correctness test and at least one
  performance test with a defined limit, plus tests for the addon's important
  behavior and risks. Performance checks count towards the pass/fail total.
  Skipped or incomplete tests are not passes.
- When a run starts, the addon writes `timestamp | version | IN PROGRESS` to
  `releaseSuite.testReports` in its diagnostics SavedVariables. When it
  completes, the addon replaces that with
  `timestamp | version | x/y tests passed`. `timestamp` is
  `GetTimeStamp()`, and `version` is the running addon version. Other history
  and detail may be kept elsewhere.
- The addon validates its own saved result when it loads. It reports
  malformed values and replaces only that field.

## How MAS reads the result

After a reload or logout, run:

```powershell
& '.\Release Tools\Read-ReleaseSuiteResult.ps1' -Addon <Addon> -Installation DEV|Release -ExpectedVersion <version>
```

It reads `SavedVariables\<installation>.lua` and passes only if the selected
addon's diagnostics table contains exactly one `releaseSuite.testReports` line,
the line is complete, every test passed, and its version matches the expected
candidate version. A missing file, table or line, an in-progress or malformed
line, a failed test or a version mismatch fails, exits with code 1 and gives
the reason. The result's age doesn't matter; the candidate identity does.

## Offline tests

When the profile declares `OfflineTestEntryPoint`, MAS runs it against the
profile's DEV checkout. It must not copy the source or touch live
SavedVariables. Release identity conversion uses `Convert-InstallationInit`
with the addon's profile.

## Missing inputs

`Get-AddonProfile` and the release tools reject a missing, unknown, invalid or
conflicting profile field, and an unsupported capability, before changing any
target. An addon that doesn't meet part of this contract records that gap as
pending; MAS doesn't assume it.

## Current compliance

| Addon | Status |
| --- | --- |
| InventoryCompanion | Meets the contract. Offline suite: `AddOns\InventoryCompanion\Tests\Run-RuleTests.py`. Its Debug Key writes the result line; the in-game run is pending. |
| AutoNomNom | Developed in `AutoNomNom_DEV` (title `AutoNomNom [DEV]`, settings `AutoNomNom_SavedVariables_dev`); the live `AutoNomNom` folder is the unchanged pre-split original. Debug Key suite and result line implemented (9 functional checks plus a 100 ms performance limit); the in-game run is pending. Packaging (no load check, release area or version contract), ESOUI ID and offline suite are not set up. The manifest version is `1.01` but the runtime version is `1.00`. |
| LibTimsUtilities | Developed in `LibTimsUtilities_DEV` (public at timparr/LibTimsUtilities); there is no release installation yet. No manifest, code, profile, Debug Key suite or result line. Before an addon depends on it, decide how a dependent's `DependsOn` names the library when the DEV copy has a different installation name. |
| FlobotsBlameGame | Developed in `FlobotsBlameGame_DEV` (title `Flobot's Blame Game [DEV]`, settings `FlobotsBlameGame_SavedVariables_dev`, 4-space `Name`/`SettingsName` lines in `FlobotsBlameGame_Init.lua`); the live `FlobotsBlameGame` folder is unchanged. No profile yet, because it has no diagnostics SavedVariable; no Debug Key suite, result line, packaging, ESOUI ID or offline suite. |
| TimCollectibles | Developed in `TimCollectibles_DEV` (title `[DEV]`, runtime `name = "TimCollectibles_DEV"`); the live `TimCollectibles` folder is unchanged. No SavedVariables, so it does not fit the profile format; no Debug Key suite. A fork of tralce's unlicensed addon (credited in the addon), so it has no licence; public at timparr/TimCollectibles. |
