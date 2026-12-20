# <Feature name>: post-implementation wash-up

Status: <current status>
Spec: [<feature specification>](<relative path>)
Plan: [<implementation plan>](<relative path>)

## Remaining Work

List only unfinished feature work as a numbered list, assigning each item a
stable ID (`W1`, `W2`, and so on). Do not renumber or reuse IDs when items are
removed; assign new items an ID higher than any previously assigned. Remove an
item when it is done and retain its ID, outcome and evidence in the relevant
issue record below. Use `None.` when no work remains. Do not mark unperformed
checks as passed.

1. **W1:** <Pending feature work>
2. **W2:** <Pending feature work>

## Open questions

List unresolved decisions using stable `Q1`, `Q2`, and subsequent IDs, along
with their related work IDs. Do not renumber or reuse question IDs. Remove each
question when resolved, retaining its ID, decision and rationale in the issue
or process record below. Use `None.` when no questions remain.

| ID | Work | Open question |
|---|---|---|
| Q1 | W1 | <Decision needed before this work can proceed> |

## Process and acceptance

List only unfinished process and acceptance steps in a grid, using stable
`P1`, `P2`, and subsequent IDs. Do not renumber or reuse IDs; remove completed
steps and retain their IDs and evidence at the bottom of the document. Use
`None.` when no steps remain.

| ID | Pending step |
|---|---|
| P1 | <Pending review, approval, test, acceptance or closeout step> |

### Guided in-game checks

Where the project has a guided in-environment test mechanism, use it to verify
each step, record actual results, and provide the next instruction. Otherwise,
keep manual checks focused and use the project's normal test interface.
For inventory interactions, select suitable available examples and name the
item, quantity, source and destination instead of requiring a particular holding.

Ask the author only for actions or observations the addon cannot perform
programmatically. Automate supported setup, settings changes, mode switches,
test execution and restoration through normal production APIs. Do not ask the
author to do programmable work merely to advance the guide. Manual interaction
is appropriate for reaching an NPC, protected actions unavailable to addons,
and visual confirmation that cannot be established from runtime state.
Complete non-interactive setup, "set this" and "record that" work at the
beginning; do not spread it across unnecessary steps. Later steps should
verify an environment action or visual observation that actually needs the author.

Use an independent expected result, not the production logic as its own oracle.
Distinguish runtime/API results, displayed data and the author's visual
confirmation. Wrong context should repeat instructions without advancing;
unavailable cases remain pending, and actual mismatches fail explicitly.
Label startup blockers/errors clearly and name only the checks that actually
failed. Do not present failed prerequisites as next-step test instructions
or keep repeating a generic setup message without recording the cause.
Keep progress in memory, retain cumulative reports through the project's
diagnostic mechanism, and state how to cancel, restore any changed settings or
data, and save results. Obtain authorization before inventory moves or
destructive cleanup; inability to automate safely leaves a check pending
rather than bypassing safeguards.
Back up before normal user-data changes, make recovery
instructions available before each change, and do not claim a press alone
proves an unobservable result. Automatically restore temporary settings on
completion, cancellation and failure; report restoration errors explicitly.
Remove the temporary harness afterwards.

Keep stable check numbers in separate tables. Move only verified portions
to Completed; leave unsuitable, destructive or separately gated checks at
the end of Outstanding with the reason they need a different setup.

#### Outstanding checks

| # | Check | Next action or expected result |
|---|---|---|
| 1 | <Outstanding check> | <Guided step, or reason for deferral> |

#### Completed checks

| # | Check | Result and evidence |
|---|---|---|
| <number> | <Completed check or portion> | <Observed result and report reference> |

## Issue List

### <Issue or fix>

**Report - what it is:** <Reported problem, context and impact.>

**Solution (plan):** <Agreed correction and any necessary approval or review.>

**Brief record of the fix:** <What changed, decisions, review and actual test
evidence; identify anything pending.>

Repeat the issue section for each fix. Preserve important decisions, review
findings and evidence even after removing completed items from Remaining Work.
Record wash-up corrections here rather than updating the spec and plan for
each correction. The full body of work is reviewed before release.
If an issue is large enough to require the full plan/review/code/review process,
make it a separate TODO with its own spec and plan rather than expanding this
wash-up. If unsure whether it is large enough, ask Tim before deciding.

## Process record

<Completed process step IDs, outcomes, dates, times and people, as applicable.>
