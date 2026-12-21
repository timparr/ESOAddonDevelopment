# Feature development process

Use this process when selecting and specifying TODO work, planning a feature or
behavior change, implementing it, reviewing the code, and obtaining acceptance.
The same gates apply to fixes or refactors needing product/design decisions.
An already-approved spec or plan can be reused only after checking that it
covers the requested work and current implementation; do not repeat settled
discussion without a reason. Small, fully specified fixes need proportionate
documents and review, not unnecessary planning machinery.

Follow the selected project's technical instructions and use the
[review findings workflow](README.md#review-findings).
Discuss decisions with Tim; do not treat silence, a draft, a review finding, or a passed test as approval. Keep product
decisions in the spec and technical sequencing in the plan. Reading source and
recording feasibility are allowed during planning; coding is a separate gate.

## 1. Select and frame the work

1. Agree the item from the [master TODO](../Tasks/TODO.md), its problem, intended
   outcome, scope, and non-goals with Tim. Do not silently select adjacent work.
2. Inspect current behavior and relevant authoritative specs and archived
   decisions. Check the current branch before recommending a separate branch;
   do not switch without approval.
3. Create a linked spec and provisional implementation plan using the
   [spec](../Templates/FeatureSpec.md) and
   [plan](../Templates/ImplementationPlan.md) templates. Record the TODO identity,
   document status, and open questions. Leave approvals and unperformed tests
   pending; do not carry historical results forward as fresh evidence.

### Feature documents

Keep documents for each new feature or change together in the selected
project's `Current Plans\<FeatureName>` folder, rather than separating specs
and plans into different folders. Use sortable, three-digit prefixes:

```text
001 <FeatureName> - Specification.md
002 <FeatureName> - Implementation Plan.md
003 <FeatureName> - Spec Review.md
004 <FeatureName> - Plan Review.md
```

The first two names are for the spec and plan. If separate review, revision,
investigation or other documents are needed, give each the next available
number and a descriptive title; the review names above are examples, not a
requirement to create extra files. Keep links between related documents current.
Do not use a colon in filenames: Windows does not permit it.

When reorganizing existing plans, preserve their approvals and history and
update inbound links. Follow the normal archive and acceptance rules below.

For post-implementation corrections, use one
[wash-up](../Templates/PostImplementationWashUp.md) per feature. Keep unfinished
feature work first and unfinished process and acceptance steps in a separate
grid immediately below. Remove entries as they are completed; retain process
evidence at the bottom and each fix's report, plan and evidence in the issue
list rather than updating the spec and plan for each wash-up correction. The
full body of work is reviewed before release. If follow-up work is large enough
to need the full plan/review/code/review process, make it a separate TODO with
its own spec and plan. If unsure whether it is large enough, ask Tim before
deciding.

## 2. Specify and discuss the product

1. Describe the problem, users' observable behavior, UX, defaults, boundaries,
   preservation/compatibility requirements, non-goals, and measurable acceptance
   criteria. Include examples and wireframes where helpful.
2. Present genuine alternatives and their user impact to Tim. Distinguish
   recommendations from agreed decisions. Some implementation details will arise:
   use them to explain feasibility and risk, not to choose behavior implicitly.
3. Work through open questions. Update the spec's decision register and the
   provisional plan together as choices settle. Do not expand scope silently.
4. Once Tim agrees the proposed behavior and blocking product questions are
   resolved, request an independent spec review.

### Independent spec review and approval

- Use a different agent from the authoring agent, not a self-review. Give it the
  current spec, provisional plan, relevant source/context, and a bounded,
  read-only objective. Identify the reviewer and the document revision/commit
  reviewed. Fix confirmed issues that need no decision under the review findings
  workflow; review does not authorize implementation.
- Assess clarity, consistency, completeness, user-visible edge cases,
  compatibility, scope, feasibility, and whether acceptance criteria are
  measurable. Separate confirmed defects, questions, and optional suggestions.
- Verify findings and fix issues that need no decision under the review
  findings workflow. Present decisions to Tim before changing agreed behavior.
  Record findings and decisions, revise both documents as needed, and repeat
  focused independent review of revisions affecting the assessed requirements.
- Obtain explicit spec approval with no unresolved blocking findings or product
  questions. Plan drafting may continue; spec approval alone does not authorize
  coding.

## 3. Develop and discuss the implementation plan

1. Inspect actual code and prior art. Identify affected files, methods, callers,
   UI/XML, manifest load order, external integrations, and saved-data boundaries.
   Before reviewing a plan, verify the spec's approval and reviewed revision. If
   the spec status appears unapproved, compare it with the agreed revision. If
   it is unchanged and prior approval is evidenced, correct the stale status and
   continue without repeating spec review. If the spec changed or approval
   cannot be verified, stop and ask Tim whether to proceed with plan review.
2. Plan implementation in dependency order with expected results per step.
   Specify representation, validation, migration/downgrade protection, error
   handling, preservation, cleanup/rollback, and verification where applicable.
   Describe the code's shape without writing implementation code: exact file
   paths with extensions, methods to create/modify and their contracts, state
   ownership/data flow, and named callers with execution order. General targets
   such as "ensure initialization refreshes" are introductions, not substitutes
   for concrete wiring. Follow the implementation-plan template's per-step fields.
3. Map every spec acceptance criterion to implementation and tests. Record what
   offline tests can prove and what requires Tim's in-game observations.
4. Discuss technical options, risks, and open questions with Tim. Keep proposals
   separate from decisions. If feasibility requires a product change, return to
   spec discussion and review before finalizing the plan.

### Independent plan review and approval to code

- Use a different agent from the plan author, with the approved spec, current
  plan, and relevant source. The reviewer may have reviewed the spec, but must
  not have authored the plan it now reviews.
- Assess spec coverage, correctness of source assumptions, sequencing,
  integration surfaces, saved-data safety, fail-fast contracts, maintainability,
  explicit method contracts/caller wiring, and adequacy of the verification
  strategy. Do not substitute product redesign
  for assessment of the agreed requirements.
- Verify findings and fix issues that need no decision under the review
  findings workflow. Discuss decisions with Tim, resolve blocking questions,
  update documents, and repeat focused independent review when relevant changes
  are made.
- Record Tim's clear GO to implement and the plan revision. The GO approves the
  plan; a separate plan approval is not needed. It may be given before review
  completes, subject to resolving findings and completing the review gates.
  Do not infer a GO from spec approval or a favorable review.
- Once the spec and plan pass their review and approval gates, commit those
  reviewed documents promptly, separate from implementation changes where
  practical. Do not push without authorization.

## 4. Implement and verify

1. Implement the approved plan in coherent steps, preserving existing behavior
   outside scope. Add directly related regression tests and documentation.
2. Record actual changes, decisions, deviations, and test evidence in the plan.
   Stop for discussion if discoveries change approved scope, behavior, data
   contracts, or design. Revisit the affected spec/plan and review gates.
3. Run focused existing validation commands. Follow the selected project's
   data-migration and downgrade safeguards before testing normal user data.
   Never use live user data as a synthetic test.
4. Keep unperformed checks pending and failed checks explicit. Offline success
   does not prove UI rendering, event delivery, or real transfer behavior.

## 5. Independently review the code

- Give a different agent from the implementer the approved spec/plan, exact diff
  or source identity, relevant callers, and actual test evidence.
- Review implementation against requirements and project rules, including
  behavior preservation, internal/external boundaries, migration, lifecycle,
  performance, and all relevant UX surfaces. Tests support review; they do not
  replace source inspection.
- Verify findings and fix issues that need no decision under the review
  findings workflow. Record corrections, run focused tests, and independently
  re-review material corrections. Product or design changes return to their
  earlier approval gates.
- An exploitable-vulnerability review follows the dedicated security-review
  workflow; ordinary code review is not a substitute for it.

## 6. Accept and close the feature

1. Obtain Tim's approval for the agreed in-game acceptance checks, after required
   backups and offline safety checks. Record actual results, unavailable cases,
   limitations, and observations against the spec's acceptance criteria.
2. Failures or unexpected behavior return to discussion and the affected
   implementation/review gates. Do not claim acceptance from silence.
3. Obtain explicit feature acceptance. Update the current spec to reflect
   delivered behavior, preserving the decision trail. Move the completed
   feature folder to the selected project's `Archived Plans\<FeatureName>` and
   update inbound links and TODO status.
4. Retain actual diagnostic output with the feature's project-owned records.
   Mark retained plans and dated results historical, not current instructions.
   Commit/merge only within the user's authorization; do not switch branches,
   push, publish, or change release versions merely because a feature is done.
5. Feature acceptance does not authorize a release; release work follows its
   separate approval process.
