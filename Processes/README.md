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

For any review, verify each suspected finding and map it to the underlying open
question or questions. Do not assume a one-to-one mapping: a finding can raise
multiple questions, and one question can address multiple findings. Cross-
reference them in the review record and the relevant spec or plan.

Resolve questions from settled requirements, contracts, project rules, and
verified evidence yourself. Record the answers, remove resolved questions from
the open-question list, fix their findings, run relevant checks, and repeat the
appropriate review. Continue the review and any already-authorized work; do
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
