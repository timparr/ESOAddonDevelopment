# MAS and addon interface

This is the common contract between MAS and each addon it develops. MAS starts every operation; an addon never calls MAS tools, and it installs, loads, and runs without MAS. Addon internals may differ if they meet this contract. The design is agreed in [General Planning for Workspace](<../Current Plans/SharedProjectGuidance/General Planning for Workspace.md>).

## Ownership

| Item | Owner and location |
| --- | --- |
| Runtime code, manifest, bindings, runtime-loaded in-game tests, publishing sources | Addon checkout |
| Plans, DevDocs, resources, offline tests and fixtures | `MAS\AddOns\<Addon>\` |
| Release area and SavedVariables backups | `MAS\AddOns\<Addon>\Publish\`, `MAS\AddOns\<Addon>\Saved Variable Backups\` |
| Shared processes, templates, release tools and profiles | MAS root (`Processes`, `Templates`, `Release Tools`, `Release Profiles`) |

## Single installation and checkout

The target is one installed folder per addon: the release-named folder in ESO's `live\AddOns`, which is also the addon's Git checkout. Use the release manifest and runtime literals in that checkout; there is no second development installation, no paired SavedVariables identity, and no packaging name substitution. The profile's `CheckoutPath` points to the repository, not to an old non-repository release copy.

Freeze requires the checkout folder leaf to equal `Name` and `ManifestFileName` to equal `<Name>.txt`.

Workspaces live in `C:\Git` and include MAS plus the add-on checkout. Add LibTimsUtilities to a workspace once the addon depends on it. `InventoryCompanion-Libraries.code-workspace` contains the checkouts needed for cross-addon work. Every workspace must include MAS so shared rules and tools apply.

## Addon profile schema v2

Each addon has `Release Profiles\<Addon>.psd1`, loaded with `Get-AddonProfile -Name <Addon>`. Schema v2 has exactly these top-level fields: `SchemaVersion`, `Name`, `CheckoutPath`, `ManifestFileName`, `InitPath`, `ManifestIdentity`, `RuntimeIdentity`, `DiagnosticsSavedVariable`, `MasAddonFolder`, `ESOUI`, `OfflineTestEntryPoint`, `Capabilities`, and `Unsupported`.

- `CheckoutPath` is the absolute checkout path. `ManifestFileName` is its manifest leaf name; `InitPath` identifies the initialization file.
- `ManifestIdentity` contains the release `Title` and ordered `SavedVariables` identifiers. The first is the settings table; `DiagnosticsSavedVariable` must be a later listed identifier. An addon without settings lists only its diagnostics table.
- `RuntimeIdentity` contains the release literals `Name` and `SettingsName`. `Name` equals the profile `Name`; `SettingsName` equals the first manifest SavedVariables identifier. For an addon without settings it is an explicit `$null`, and the initialization file has no `SettingsName`. Runtime identity hashes the manifest and manifest-listed files; no initialization-file conversion is performed.
- `MasAddonFolder` identifies the MAS add-on data folder. `ESOUI` contains `Supported` and `AddonId`; `Capabilities` declares `PackageRelease` and `Publish`; `Unsupported` gives a reason for unsupported capabilities and offline-test entry points.
- The version comes from the checkout manifest (`## Version`, `## AddOnVersion`) and runtime init version, not from the profile.
- Runtime identity and packaging ignore blank lines and manifest comments beginning with `#`, `--`, or `;` after whitespace.

Each addon profile validates its own structure and external paths/data at the boundary. Unsupported capabilities require a reason. `Publish` must agree with `ESOUI.Supported`.

## Release Test Suite

- The addon provides a Debug Key binding that runs its Release Test Suite in game. A temporary investigation may take a Debug Key press, but when no investigation handles it, the suite runs.
- The suite covers important behavior and risks, including at least one functional test and one performance test with a defined limit. Skipped or incomplete tests are not passes.
- At start, the addon writes `timestamp | version | IN PROGRESS` to `releaseSuite.testReports` in its diagnostics SavedVariables. At completion it records `timestamp | version | x/y tests passed`. `timestamp` is `GetTimeStamp()` and `version` is the running addon version.
- A review-testing report appends `| COMPLETE` to its final `x/y tests passed` line after every declared unit/guided entry has an outcome, including failures. `COMPLETE` means the report finished, not that every test passed; release acceptance still requires `x == y`.
- The addon validates its own saved result on load, reports malformed values, and replaces only that field.

## Reading the result

After reloading or logging out, run:

```powershell
& '.\Release Tools\Read-ReleaseSuiteResult.ps1' -Addon <Addon> -ExpectedVersion <version>
```

The default SavedVariables path is `SavedVariables\<checkout-folder-leaf>.lua`. The tool passes only when the diagnostics table contains exactly one complete result line, all tests passed, and the version matches. Missing, malformed, in-progress, failed, or wrong-version results fail with a reason and exit code 1. Result age alone does not invalidate it.

## Offline tests and release tools

When `OfflineTestEntryPoint` is set, MAS runs it against `CheckoutPath`. It must not copy source or touch live SavedVariables. Release actions use the profile's `CheckoutPath` and `MasAddonFolder`: `Backup`, `RuntimeIdentity`, `Freeze`, `Discard`, and `Advance`. Freeze is the package gate and requires release naming; it packages the checkout without renaming or substituting files.

## Current profile coverage

InventoryCompanion has packaging and ESOUI publishing configured, plus its offline rule-test entry point. FlobotsBlameGame and AutoNomNom have packaging and ESOUI publishing configured for IDs 4920 and 4897 respectively. FlobotsBlameGame has an offline test entry point; AutoNomNom has none. Configuration does not authorize or complete a release. Other addons need a profile before these shared release tools can manage them.
