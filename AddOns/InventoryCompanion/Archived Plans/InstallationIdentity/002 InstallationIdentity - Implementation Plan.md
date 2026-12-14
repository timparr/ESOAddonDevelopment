# Installation identity implementation

Status: ACCEPTED; historical implementation record, archived 28 November 2026.
Spec: [Installation identity](<001 InstallationIdentity - Specification.md>).

1. `Core\Init.lua`: replace mode-derived identities with DEV literals, remove
   DEV startup message and conditional slash registration. `/icactest` dispatches
   injection/removal to `AutoCategoryIntegration.ShowTestMutation(action, scenario)`;
   verify directly calls the existing read-only verification method.
2. `Tracking\AutoCategoryIntegration.lua`: register a confirmation dialog using
   the existing integration-dialog pattern. Preview validates external readiness,
   captures current IC profile and `AutoCategory.saved` identity; confirm asserts
   both remain unchanged and invokes actual Inject/Remove routines. Remove mode
   guard from GetTestAssignmentList and missing-group diagnostics. Preserve API
   validators, reserved-row targeting and current failure behavior.
3. `Tracking\ItemDatabase.lua`, `Tracking\ItemTrackerPanel.lua`,
   `Core\Constants.lua`, `Core\Tests.lua`: remove mode-specific diagnostic gates,
   set logging default false, remove DEV report field. Delete bootstrap and
   manifest entry; no replacement mode state.
4. `Project\Publishing\PackageRelease.ps1`: Stage checks literal source identities
   and manifest declaration counts before backups/candidate creation, packages
   all manifest runtime files, substitutes only Init Name/SettingsName assignments
   and manifest identity, verifies candidate identity before hashing. Extend
   `Test-PackageRelease.ps1` for missing/wrong/duplicate source values, packaged
   agreement and unchanged remaining runtime content. Preserve version advancement,
   hash/state/hotfix checks and cancellation.
   Hotfix source and candidate identities must use the same verified canonical
   runtime identity despite the two Init substitutions. Extend the shared
   hotfix identity mechanism and all Stage/Finalize/Publish callers consistently;
   validate/normalize only the exact identity assignments, never arbitrary
   differences. Add successful hotfix Stage/Finalize/publication-verification
   fixture coverage as well as wrong/duplicate identity rejection.
5. Existing offline SavedVariables, AutoCategory and tracker tests: replace current
   runtime mode assumptions with identity/default/confirmation coverage; preserve
   historical mode-based fixtures. Exercise decline, accept and profile change,
   and diagnostics without a flag. Run focused Lua 5.1 tests, packaging fixture
   suite, then full Lua suite.
6. Update contributor/release docs and publishing BBCode for explicit identity
   substitution, shared diagnostics, logging off and confirmed mutation commands.
   Resolve open logging-default question as implemented without changing current
   saved choices. Obtain independent implementation review, record actual results.

No production release commands or live SavedVariables access are required.

## Implementation record

- Runtime bootstrap and mode branches removed. Shared logging defaults false;
  saved choices remain untouched. Shared diagnostic capture and confirmed
  AutoCategory mutation commands are implemented.
- Packaging uses `Convert-InstallationInit` in `ReleaseWaiver.ps1` to validate
  exactly one literal Name and SettingsName assignment and replace only those
  bytes. Latin-1 byte mapping preserves unrelated bytes, including newline/BOM
  forms. Hotfix identity reconstructs the DEV identities only after matching
  actual candidate Init bytes to their frozen hash; candidate/package hashes
  remain hashes of real shipped bytes.
- Offline tests invoke that same converter using installed PowerShell 7, then
  execute transformed release Init in isolated Lua to verify constructors use
  release settings without modifying DEV data.
- Full Lua 5.1/XML suite: **386/386 PASS**. Focused identity/default/confirmation/
  duplicate-load tests: **4/4 PASS**. Pylance Python syntax validation passed.
- Packaging fixtures: **227 assertions PASS**; final publication fixtures:
  **168 assertions PASS**, with no real staging or upload. The review finding
  about actual ZIP identity was corrected: manifest/runtime hashes and entry
  membership are verified before both normal and hotfix publication, while
  approved final documentation retains its existing flow.
- Independent code review: **PASS**, `identity-code-review`, 27 November 2026.
  No runtime issue found; focused re-review found no significant issue in the
  publication correction. Scoped `git diff --check` passed.
- In-game reload/smoke and confirmation UI observation: **PASS**, reported by
  Tim on 27 November: "1/2 pass". This refers to the post-change reload/settings/
  Debug Key smoke check and `/icactest inject` warning followed by Cancel with
  no mutation. Results are author-reported; the new run's persisted report has
  not been independently inspected. Tim separately authorized finished-feature
  closeout and commit on 28 November; no push or release is authorized.

Independent plan review: `identity-plan-review` identified the necessary hotfix
hash consistency work caused by transformed Init content. This is incorporated
above as a directly coupled preservation requirement, not a new product change.
Also retain LoadCheck ordering and test duplicate-install detection; remove
current test flag assumptions while preserving historical fixtures.
