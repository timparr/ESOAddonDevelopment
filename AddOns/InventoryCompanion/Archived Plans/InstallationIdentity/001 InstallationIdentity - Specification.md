# Installation identity without DEV-mode behavior

Status: ACCEPTED; archived at Tim's closeout request, 28 November 2026.

## Agreed behavior

- DEV and release differ only in addon identity and saved-settings global name.
  DEV source defines literal `InventoryCompanion_DEV` and
  `InventoryCompanion_SavedVariables_dev` values in `Core\Init.lua`.
  Packaging substitutes their release equivalents, matching the manifest.
- Remove `Core\Development.lua`, its manifest entry, and runtime
  `IsDevelopment` state/branches. Do not introduce a replacement mode flag.
- Diagnostic logging defaults off in both installations. Preserve existing
  explicit saved settings; Debug Key reports continue to save with logging off.
- Existing rule-cache, missing-group and FCO-priority diagnostic capture is
  available identically in both installations, retaining current logging gates.
  Test reports identify installation by its name, without a DEV-mode field.
- AutoCategory saved-data test commands are available in both installations.
  Injection and removal require explicit in-game confirmation, scoped to the
  original IC and AutoCategory profiles; verify remains read-only without
  confirmation. Existing reserved-row cleanup and validation remain unchanged.
- Stage validates exact expected source identity assignments and manifest
  declarations before side effects, changes only those identities, and verifies
  candidate agreement. Unexpected/missing/duplicate values fail explicitly.

## Safety and acceptance

No schema/version change, saved-file edits, release staging/publication, branch
switch or changes to banking/matching logic are authorized. Packaging tests use
temporary fixtures only. Actual released/historical reader fixtures must remain
unchanged for downgrade tests.

Acceptance: no runtime mode references; fresh defaults off and existing true
preserved; DEV/release globals isolated; confirmation decline has no mutation
and profile departure rejects confirmation; production candidate has exactly
the two runtime identity changes and matching manifest; full offline and fixture
packaging suites pass. Independent review required before completion.

Implementation and independent review passed; see the
[implementation record](<002 InstallationIdentity - Implementation Plan.md>).
Validation: 386/386 Lua tests, 227 packaging assertions and 168 publication
assertions pass. Tim reported the in-game reload/smoke and confirmation/Cancel
checks passed on 27 November. Tim authorized finished-feature closeout
and commit on 28 November. This is a historical record, not release approval.
No actual release was staged or published.
