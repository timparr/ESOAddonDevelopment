# Project Instructions

## Processes

- Before starting any task, check [Processes](Processes/README.md) for an applicable process and follow its discussion, independent-review, and approval gates. Use [FeatureDevelopment.md](Processes/FeatureDevelopment.md) for specification, planning, implementation, and acceptance; use [Release.md](Processes/Release.md) for releases. If no process applies, follow these project rules.
- During reviews, verify findings and fix obvious confirmed issues; stop for decisions or disagreements. Follow the [review findings workflow](Processes/README.md#review-findings) and retain independent-review and approval gates.

## Fail Hard, Fail Fast - All Work

- Do not guard addon-owned functions or required internal state that should exist. Call/use them directly so defects we can fix throw errors as close to the root cause as possible.
- Do not hide broken internal assumptions with nil checks, silent early returns, fallback values/tables, or catches that continue as though the operation succeeded. Validate internal API contracts at entry when useful and throw on violations.
- Defensive guarding starts at the boundary between our maintained code and externally controlled code/data: ZOS APIs, dependent addons/libraries, and other external inputs. ZOS is an example, not the only permitted boundary; this is not permission to guard our own required functions or state.
- Treat our own saved data as externally controlled input because users can modify it outside the addon. Validate/normalize it at the loading/import boundary, preserve unrelated data, and report malformed values rather than silently concealing them. Missing optional fields may inherit documented defaults; recognized legacy data may follow explicit migration rules.
- Use at most one saved-variable schema bump per release, when the new release needs protection from older released builds. Do not bump again for further changes during that release's development. Validate every profile and migrate non-destructively before ZOS constructors; test that older released builds reject incompatible data without changing it. Before reusing saved data, verify its schema and intended SavedVariables file/table; otherwise restore a compatible verified backup.
- When the saved-variable schema version changes from the previous release, step 8 UAT must exercise migration in the single installed checkout using an actual older-schema SavedVariables backup. Follow the release checklist's backup, logout, restore, verification, and recovery safeguards; synthetic migration tests alone are insufficient.
- Standard releases run the selected addon's in-game autotests in its single installed checkout before Freeze and record the tested runtime identity plus Tim's actual functionality report. Run any required older-schema migration UAT here using a real backup. Freeze verifies and packages the same runtime; there is no second release installation or post-Freeze test round.
- After boundary validation, maintained internal code must rely on its established contracts and fail near the root cause when they are violated, rather than repeatedly guarding against defects we can fix.
- Apply this rule to every implementation, refactor, bug fix, and review.
- Use one installed checkout with release identity literals. Do not introduce runtime development-mode flags or development-only behavior; share diagnostics and guard saved-data test mutations with explicit confirmation.
- Addon code and offline Lua test runtimes target Lua 5.1, matching ESO.
- Do not choose a license, create a remote, publish, or move an addon onto a shared library unless the author explicitly asks.

## Instruction Maintenance

- Keep this file concise; move context-specific guidance into scoped instruction files when it grows enough to justify the extra files.
- Decide when accumulated preferences warrant scoped instruction files; keep a concise pointer here stating when each specialized file applies.
- Prefer conversational discussion, including release-test evidence and confirmations. The user does not want question panels or structured forms; keep requests in the conversation.
- For addon load ordering and external integrations, start with the selected project's authoritative feature specification under its `Current Plans` or `Archived Plans` folder, which consolidates final behavior and links archived plans and spike/dependency contracts; consult those contracts before repeating research.

## Git Workflow

- For any release request, do not inspect or change files yet. First give the user a brief outline of the release steps and ask conversationally for approval to begin; then stop and wait. Follow the release checklist's later approval gates as well.
- At the start of each release, update the authoritative working changelog from the actual changes first, then recommend a patch or minor version increment (major only for incompatible changes), with a brief reason and proposed version, before Freeze. Follow [Processes/Release.md](Processes/Release.md) for numbering and release steps.
- Before recommending a release version, verify the current checkout's manifest/runtime version and the selected addon's Freeze/Advance tools. Recommend no lower than the current checkout version. Keep manifest `Version`, `AddOnVersion`, and init-file `Version` synchronized for Freeze; after ESOUI acceptance, tag the Freeze commit and use Advance to move the checkout to the next patch.
- Until the author agrees the next release version, keep all cumulative unreleased changes under a newest `[current version]` changelog heading by itself. This is a placeholder for the next release, not the current checkout or last-published version; never combine it with a numeric version. Once the author agrees the candidate, replace the placeholder with that numeric version. After publication, retain the numeric heading as the baseline and use a new `[current version]` heading for subsequent unreleased changes. At release review, use the matching annotated `v<version>` tag and closeout records as publication evidence; this workflow creates the tag only after ESOUI accepts the upload and reports the intended version. Do not routinely ask again or perform further online checks after that confirmation. Stop to resolve conflicting or incomplete evidence before changing the version heading or release baseline.
- In release reviews, mark not-yet-testable or not-yet-decided criteria (including checkout UAT, Freeze package checks, and an unagreed release version) `PENDING`; do not label them `FAIL` or report results before the relevant gate. Use `FAIL` only for an assessed criterion that actually failed. Before Freeze, the completed review remains `[Not Approved]` with only the three package rows pending.
- Freeze sets the review's top-level `Status` to `[Approved for Release]` only when every check passes, no finding remains unresolved, and Pending items is `- None.`. Before Freeze, keep `[Not Approved]` and only the package checks pending. These statuses do not replace the separate GO for UAT or Tim's single release approval.
- Preserve prefilled review-template results, especially author certifications such as `Certified by @Tim-P`; do not replace, reinterpret, or clear them when populating a report. Update only fields intentionally left blank or explicitly authorized for revision.
- Keep the review Summary concise. In the review's Pending items subsection adjacent to Findings, list only review-form criteria whose result is `PENDING`. Do not list tests, metrics, or process steps/approvals as standalone items; they may be mentioned only as the missing evidence explaining why a review criterion is pending. Remove a criterion when its form result is resolved.
- Before recommending a separate branch for substantial or risky work, check the current branch. If already on a feature branch for that work, continue there; do not suggest another branch merely because the work is substantial. Otherwise, warn the user when a separate branch is advisable and explain why.
- Do not switch branches without the user's approval.
- Keep the initial unit-test work on `main`; reconsider using a branch if testing requires substantial changes to the existing system.
- Prioritize in-game tests for the selected addon's critical rules and overrides, plus safe synthetic performance checks that never mutate live inventory or saved variables.
