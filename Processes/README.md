# How the addons are developed

What is in this folder:

- [How a feature gets made](FeatureDevelopment.md): what the specifications, plans and wash-ups are, and where to find them.
- [MAS and addon interface](AddonInterface.md): what each addon provides, such as its release profile, Release Test
  Suite and result line.
- [Contract for review testing](ReviewTestingContract.md): how an addon offers its tests to the test suite.
- [Release process](Release.md), and the [first-release route](FirstRelease.md) for a new ESOUI listing.

The coding rules are in [AGENTS.md](../AGENTS.md). The layouts for new documents are in [Templates](../Templates).

The rest of this page belongs to the release process, which links to it.

## Review findings

A release review looks for the problems that matter most first: anything that affects behavior, players' saved data,
safety or compatibility. Verify each finding against the code, fix the confirmed ones, run the relevant checks and
review the correction. Bring Tim only what needs his decision, with the consequences explained. Tim may overrule a
finding: record the finding, his decision and why, without claiming that the issue was fixed or that an unperformed
check passed. Clear a `PENDING` label as soon as its decision or check is done.

## After review

Commit the reviewed work, and continue with the remaining release steps. A review is not approval to publish, and
neither a review nor a commit is permission to merge or push.

## In-game acceptance handoff

Acceptance and release tests that Tim does by hand run in the Test Project, as
[the walkthrough template](../Templates/Walkthrough/README.md) describes.

After review and offline checks, prepare the agreed in-game tests before
handing them to Tim. Verify that the single installed checkout contains the
intended reviewed runtime. Only when the add-on's way of storing
its settings changes, make and verify a SavedVariables backup, as step 1a of
[Release.md](Release.md) says; it needs no logout. Prepare any required migration and recovery safeguards without
restoring or mutating SavedVariables on Tim's behalf. Do not use live data as
a synthetic fixture.

When preparation is complete, tell Tim the tests are ready, with the test
scope, relevant evidence, backup status and runtime identity. Tim runs the
checks when ready; do not request a separate routine GO for UAT. Record his
actual results, observations, unavailable cases and limitations. A test failure
returns to the relevant implementation and review steps. Test results are not
feature acceptance or release approval.
