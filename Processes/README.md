# Common development process

Use the shared [feature development process](FeatureDevelopment.md) for
discussion, specification, planning, review, implementation, and acceptance.
The [master TODO](../Tasks/TODO.md) is the shared work list. Each addon meets the
[MAS and addon interface](AddonInterface.md), covering its profile, Release
Test Suite and result line.

Use the [release process](Release.md) for releases and the
[first-release route](FirstRelease.md) for a new ESOUI listing.

Copy the [feature specification](../Templates/FeatureSpec.md),
[implementation plan](../Templates/ImplementationPlan.md), and
[post-implementation wash-up](../Templates/PostImplementationWashUp.md)
templates into the selected project's `Current Plans\<FeatureName>` folder.
Completed feature folders belong in that project's `Archived Plans` folder.

## Review findings

Reviews are risk-first, not exhaustive. Look for problems that could force a
change to approved behavior, major architecture, data shape or core logic, or
that could compromise safety, compatibility or acceptance. Defer minor
refinements to implementation or wash-up unless they affect behavior, safety
or an acceptance criterion. Follow the stage-specific review focus in
[FeatureDevelopment.md](FeatureDevelopment.md); do not expand a review into
low-impact implementation details just because they are discoverable.
Implementation and wash-up may address refinements that preserve approved
scope, architecture, data shape and core logic. If a correction would change
those, return to the relevant spec or plan gate instead of treating it as
minor wash-up work.

Timebox each review to five minutes. If it has not reached a result by then,
pause and tell Tim what major risk or question remains, what evidence is
established, and why it cannot be resolved quickly. Wait for direction before
expanding the review; already-authorized implementation may proceed using the
best available evidence. If no material issue is found, report that and defer
minor or directly testable uncertainties to implementation or wash-up.

For each reported material finding, verify it and map it to the underlying
open question or questions. Do not assume a one-to-one mapping: a finding can
raise multiple questions, and one question can address multiple findings.
Cross-reference them in the review record and the relevant spec or plan.

Resolve questions from settled requirements, contracts, project rules, and
verified evidence yourself. Record the answers, remove resolved questions from
the open-question list, fix their findings, run relevant checks, and repeat the
appropriate independent review for material corrections. Continue the review
and any already-authorized work; do
not stop merely because a finding or answerable question arose. Pause for Tim
only when an open question still requires his decision, or there is
disagreement or uncertainty. Explain the consequences before asking. Do not
silently change agreed behavior or bypass independent-review, acceptance,
release, or publication gates. Present review results and fixes at the
applicable approval gate.

As soon as a decision or approval is agreed, clear its `PENDING` label and
record the outcome. Keep `PENDING` only for genuinely unresolved decisions or
checks that have not yet been performed.

Tim may overrule a review finding or recommendation. Record the finding,
Tim's decision and rationale, and the actual evidence. An explicit acceptance
resolves the finding for the review gate without claiming the issue was fixed
or an unperformed check was passed. Review decisions do not replace the
applicable acceptance, release, or publication approvals.

## After review

- When a document passes its required review and approval gates, commit it
  promptly, separately from implementation changes where practical. Do not
  wait for a later phase to commit it.
- After code review, commit the reviewed implementation within the existing
  authorization. Release preparation has additional runtime-identity and
  commit requirements in the [release process](Release.md).
- After a release review, continue through the remaining release steps; the
  review itself is not approval to publish.
- Do not infer authorization to merge or push from a review or commit.

## In-game acceptance handoff

After review and offline checks, prepare the agreed in-game tests before
handing them to Tim. Verify that the single installed checkout contains the
intended reviewed runtime. Make and verify the required SavedVariables backups;
ensure they reflect the state to protect, coordinating a reload or logout only
if needed. Prepare any required migration and recovery safeguards without
restoring or mutating SavedVariables on Tim's behalf. Do not use live data as
a synthetic fixture.

When preparation is complete, tell Tim the tests are ready, with the test
scope, relevant evidence, backup status and runtime identity. Tim runs the
checks when ready; do not request a separate routine GO for UAT. Record his
actual results, observations, unavailable cases and limitations. A test failure
returns to the relevant implementation and review steps. Test results are not
feature acceptance or release approval.
