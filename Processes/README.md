# Common development process

Use the shared [feature development process](FeatureDevelopment.md) for
discussion, specification, planning, review, implementation, and acceptance.
The [master TODO](../Tasks/TODO.md) is the shared work list. Each addon meets the
[MAS and addon interface](AddonInterface.md), covering its profile, Debug Key
release suite and result line.

Use the [release process](Release.md) for releases and the
[first-release route](FirstRelease.md) for a new ESOUI listing.

Copy the [feature specification](../Templates/FeatureSpec.md),
[implementation plan](../Templates/ImplementationPlan.md), and
[post-implementation wash-up](../Templates/PostImplementationWashUp.md)
templates into the selected project's `Current Plans\<FeatureName>` folder.
Completed feature folders belong in that project's `Archived Plans` folder.

## Review findings

For any review, verify a suspected finding before acting. During the review,
fix confirmed issues that need no decision from Tim without stopping to ask;
record each finding and fix, run relevant checks, and repeat the appropriate
review of the change. Stop for Tim if there is disagreement, uncertainty, or a
product, design, scope, or other decision to make. Do not silently change agreed
behavior or bypass independent-review, acceptance, release, or publication
gates. Present the review results and fixes at the applicable approval gate.
Tim may overrule a review finding or recommendation. Record the finding,
Tim's decision and rationale, and the actual evidence. Warn about the
consequences before asking for the decision. An explicit acceptance resolves
the finding for the review gate without claiming the issue was fixed or an
unperformed check was passed. Review decisions do not replace the applicable
acceptance, release, or publication approvals.
