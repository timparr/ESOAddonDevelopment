# <Feature name>: implementation plan

Save this document as `002 <FeatureName> - Implementation Plan.md` in
`<Project>\Current Plans\<FeatureName>`.

Status: PROVISIONAL - not approved; coding not authorized
TODO item: <ID and link>
Spec: <relative link and approved revision when available>
Spec review: <record completion and approved revision; if marked PENDING, verify
whether the spec changed after an evidenced approval before keeping that status>
Owner: <author>
Updated: <date>

## Open questions

List only genuinely open, unanswered questions, including choices to be made
and matters requiring investigation. When a question is resolved, incorporate
the answer into the relevant spec or plan section and remove it from this list.
Do not retain answered questions, resolution notes, or question history here.
When present, this must be the first section after the plan metadata. Remove the
entire section, including its heading, when no open questions remain.

Bold the investigation and decision labels so the type of work is easy to scan.

| ID | Question | What is needed to resolve it |
|---|---|---|
| Q1 | <Unanswered question> | **Investigation** / **Behavior decision** / **Logic/data-design decision:** <Specify the evidence or choice needed, including a sequence where necessary, not the blocking phase.> |

## Scope Creep Check

List every existing source file expected to change, including tests. Distinguish
the planned edit from responsibilities added or removed: changing an existing
behavior, such as updating a schema-version value, does not by itself change
the file's role. Write `None` when the edit remains within its current role.
Mark whether its responsibilities change and briefly describe additions,
removals or transfers. List new source paths separately, including rename
destinations, and identify their origin. Keep all three tables aligned with
the implementation tasks and revisit them if scope or file ownership changes.

For the existing-file tables:

- **File:** show the full file path as the link text; do not shorten it to a
  filename or descriptive label. Use a valid Markdown link target relative to
  this plan for repository files. For files outside the repository, use a
  stable target when available; otherwise retain the full path as plain text.
  Show the destination path as well if renamed.
- **Existing responsibilities:** what the file already does, based on the
  current implementation.
- **Planned changes:** the edits this work requires, including changes within
  existing responsibilities.
- **Responsibilities added or removed:** roles the file gains, loses or
  transfers; `None` if its role is unchanged.
- **Changed scope:** `Yes` with a brief description of the role change, or
  `No` if its responsibilities remain the same.

For new source files, **File** is the full new path shown as link text, using
the same link-target guidance above; **Origin** identifies a new module or its
rename source, and **Intended responsibilities** describes its planned role.
Include rename destinations here as well as their existing source files in the
tables above.

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| [AddOns/Example/Example.lua](<../../../../AddOns/Example/Example.lua>) | <Current role> | <Edit required by this work> | <Responsibilities added or removed> | Yes: <Scope change> |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| [AddOns/Example/Example.lua](<../../../../AddOns/Example/Example.lua>) | <Current role> | <Edit within current role> | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| [AddOns/Example/NewModule.lua](<../../../../AddOns/Example/NewModule.lua>) | <New module or rename from existing path> | <Role required by this work> |

### Shared-library reuse and extraction assessment

For each substantial planned method or process, check whether it should use an
existing shared-library API, whether addon code is a candidate to move into a
library, whether a new library API may be useful, or whether it should remain
addon-owned. Compare relevant implementations in other addons and document the
reason for the disposition. Write `None identified` when no candidates exist.

A candidate is an assessment, not authorization to change a library or migrate
an addon. Keep saved-data and domain-specific behavior addon-owned unless a
generic contract can be defined; record unresolved suitability as `PENDING`.
Any proposed library change must identify its owning project, consumers,
dependency/version impact and required approval before implementation.

| Method/process | Existing library API or addon prior art | Disposition | Rationale / follow-up |
|---|---|---|---|
| <Feature component> | <Library API or addon/file/symbol> | <Reuse existing library / candidate to move to library / candidate for new library API / keep addon-owned> | <Why; any separate approval or investigation> |

Use the [feature development process](../Processes/FeatureDevelopment.md). Keep this plan
aligned with the spec during discussion, but do not silently change requirements.
When copied into the feature folder, change this process link to
`../../../Common/Processes/FeatureDevelopment.md` and set the spec link to
`001 <FeatureName> - Specification.md` in the same folder. Enclose relative
Markdown link targets containing spaces in angle brackets.

The spec is authoritative for product behavior. Reference its requirements and
acceptance criteria instead of repeating settled behavior, wireframes, or product
decisions; include only the context needed to explain a technical choice.
Organize implementation into meaningful tasks based on the work: a task may
cover one requirement, several related requirements, or part of a larger one.
Record actual dependencies rather than assuming a one-to-one mapping or that
list order establishes dependencies. Keep detail proportionate to the work.

## Specification review boundary

Record the completed independent spec review and its reviewed revision. Do not
re-review that spec during planning, plan review, implementation, code review or
acceptance unless it is explicitly reopened because a change made during a later
phase affects the specified behavior or requirements. Record the change and
reason for reopening, then review the affected requirements.

The initial review includes resolving findings and any required focused
follow-up before marking it complete. Completed spec review is not spec approval
or a GO to code; those gates remain required. A clear GO to implement also
approves the plan.

## Current implementation and prior art

<Verified files, methods, callers, invariants, related helpers, and relevant
historical decisions. Distinguish inspected facts from assumptions/questions.>

## Technical options and decisions

| ID | Alternatives and trade-offs | Recommendation | Agreed choice and evidence |
|---|---|---|---|
| D1 | <Feasibility, preservation, complexity, risk> | <Proposal> | PENDING |

## SavedVariables changes and migration (when applicable)

<State whether this work changes SavedVariables and whether migration or a
schema-version bump is needed, with evidence from the current and previous
supported readers. Mark the assessment PENDING until investigated; if no
change or migration is needed, say so and explain why.>

<When SavedVariables change, include a dedicated proposed file-shape section:
show the hierarchy from the global through account/character profiles to the
affected fields, including relevant existing surrounding data. Label new,
changed, removed, and retained fields; identify ownership, types, defaults,
sparse/optional values, and placeholders. Distinguish example values from
first-run defaults and mark provisional names or representations. Include a
before shape when useful to explain migration, and state what remains transient
instead of being saved. Never include real user data. If SavedVariables do not
change, say so instead of inventing a shape. Explain migration, preservation,
and downgrade protection, or link to their detailed contracts below.>

## Data, compatibility, and failure contracts

<Boundary validation; migration of all profiles; schema/downgrade safeguards;
internal fail-fast assumptions; external failures, cleanup/rollback, and
preservation. Refer to the SavedVariables section rather than repeating its
structure. Mark irrelevant sections N/A with a reason.>

## New assets (when applicable)

Record whether this work adds assets. If none are added, write `N/A`. For each
asset, identify its source, ownership or license requirements, packaging and
registration needs, and relevant in-environment verification. Leave unfinished
checks `PENDING`.

| Asset | Source / rights | Registration / packaging | Verification |
|---|---|---|---|
| <Asset or N/A> | <Source and rights / N/A> | <Required changes / N/A> | PENDING / N/A |

## Implementation tasks

Describe the shape of the code, not actual implementation code. An outcome such
as "ensure initialization refreshes visibility" may introduce a task, but must
be followed by named methods, contracts, and caller wiring sufficient to implement
it. Use exact file paths with extensions; distinguish existing methods to modify
from proposed methods to create. Scale the detail to the change without inventing
unnecessary helpers or abstractions.

### Task 1: <Outcome>

- Depends on: <Actual prerequisite, or None>.
- Spec coverage: <Acceptance criterion IDs>.
- Files/methods and affected callers: <Exact paths including extensions; existing
  symbols and source locations; proposed new method names and ownership>.
- Changes: <Complete behavior and wiring, including relevant UI/XML, manifest
  load order, settings, events, profiles, and integrations>.
- Method contracts:
  - Create/modify `<method>` in `<path.ext>`: <Responsibility, inputs, outputs,
    state read/written, validation and failure behavior>.
  - Create/modify `<other method>` in `<path.ext>`: <Its contract and relationship
    to the first method; reuse existing helpers where applicable>.
- Caller wiring and execution order: <Name the existing/new callers, what they
  pass, which methods they call, and when. Trace relevant initialization, UI
  callbacks, events, profile changes, rendering, and exit/recovery paths; mark
  unrelated paths N/A rather than merely saying they must be handled>.
- State and data flow: <Who owns state, where values originate, how they reach
  consumers, and how persistence, cleanup or rollback occurs>.
- Preservation/error handling: <Invariants and failure behavior>.
- Verification: <Focused tests tied to named methods/contracts and observable
  expected results>.

<Repeat tasks as needed. Group related work and record real prerequisites; do
not add one task per requirement mechanically or treat list order as a dependency.>

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Required evidence | Actual result |
|---|---|---|---|---|
| AC1 | <Task> | <Existing runner / new regression / in-game action> | <Expected shape, threshold, or observation> | PENDING |

<Separate offline safety checks from agreed in-game tests; record required
backups, migration/downgrade checks, and what synthetic tests cannot establish.
Never use normal saved-data/inventory mutation for synthetic tests.>

## Independent plan review

Reviewer: PENDING
Reviewed plan/spec revision and source identity: PENDING

| Finding | Evidence | Tim's decision (if needed) | Resolution / re-review |
|---|---|---|---|
| <Finding or explicit no-findings result after review> | <Reference> | PENDING | PENDING |

## Approvals

- Explicit spec approval and revision: PENDING
- Clear GO to implement and plan revision: PENDING

## Pre-implementation gate

Before changing runtime code, tests, manifests or release profiles:

1. Complete the independent spec and plan reviews, record their final reviewed
   revisions, resolve findings, and obtain the required spec approval and clear
   GO to implement.
2. Commit the approved spec and implementation plan as a documentation-only
   commit. Do this before implementation so the reviewed baseline is preserved.
   Keep unrelated worktree changes out of the commit.
3. Check the current branch and create/switch to a dedicated feature branch
   from that documentation commit. If already on this feature's branch, remain
   there. Do not start implementation on the base branch or switch branches
   without the author's approval.

## Implementation record and deviations

<Record actual files/methods changed, decisions, deviations, and approval evidence
as work happens. Changes to approved behavior/design return to the process gates.>

## Independent code review and verification

- Reviewer and reviewed diff/source identity: PENDING
- Findings, corrections, decisions where needed, and re-review: PENDING
- Actual test results and retained evidence: PENDING
- Unavailable checks and remaining limitations: PENDING

## Acceptance and handoff

- In-game test scope and readiness: PENDING
- Actual Tim-reported results: PENDING
- Explicit feature acceptance: PENDING
- Current spec, user docs, TODO status, and archive links updated: PENDING
- Commit/merge authorization and outcome: PENDING
- Release: separate process; not authorized by feature acceptance.
