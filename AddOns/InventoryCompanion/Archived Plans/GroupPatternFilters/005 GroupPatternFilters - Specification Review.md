# Additional Group Filters: independent specification review

Status: REVIEWED - scope revision approved
Date: 2026-11-29
Reviewer: Copilot, independent read-only review by `spec-review` agent
Source baseline: `e6d71f68145bacb7fa12585b099e632f21f892b7` on `main`

Reviewed documents and SHA-256:

- [001 Specification](<001 GroupPatternFilters - Specification.md>):
  `156EA17491C1040417D581FC0CBC693D3DCCB76CD8B5046EAEA96838B9205149`
- [002 Implementation Plan](<002 GroupPatternFilters - Implementation Plan.md>):
  `5942C0172AC5AFA31A04DC0661E87C4583D4F96BC6019BE7915A48876BC884F0`
- [003 Local Feasibility Research](<003 GroupPatternFilters - Local Feasibility Research.md>):
  `C3030094BADF1C6B87DAACA27FF5D6507A460BD7876DE198DBFB24BDD7C39611`

The [004 feasibility spike](<004 GroupPatternFilters - Feasibility Spike.md>)
was created after the reviewed documents were submitted and was not part of this
review.

## Findings

1. **Unknown facts and unavailable capabilities: WITHDRAWN as a spec finding.**
   Tim clarified on 2026-11-29 that this is an existing general concern, not a
   problem unique to this spec. Preserve existing behavior for existing
   conditions; investigating external fact availability and non-broadening
   behavior for the new filters remains technical work in spike S5-S6. No
   group-wide redesign or new product decision is implied.
2. **Cross-item readiness design: OPEN for the implementation plan.** Per-item
   matching alone does not describe the required aggregate across available
   storage or how changes invalidate a different writ's result. Spike S3-S5
   investigates the evidence needed for that design; complete the plan and
   review it before plan approval.

## Investigation-dependent clarifications

- Identify which storage contexts ESO actually makes available and how their
  lifecycle is observed. The agreed behavior is to use current inventory and
  currently accessible bank or storage, not inaccessible cached contents.
- Verify which sealed-writ requirements can be read independently for every
  craft. If the agreed scope is not implementable, bring the limitation to Tim
  rather than silently narrowing it.

## Review outcome and next step

The reviewer found the agreed independent writ checks, exclusion of accepted
quests, 42 alliance IDs, Include OR / Exclude veto, and saved-schema safeguards
represented in the reviewed draft. This is not spec approval.

On focused re-review, the same independent reviewer identified one wording issue:
the unqualified unknown-Exclude rule could imply a change to existing marker
behavior. The spec now scopes that rule to new filters and explicitly preserves
marker behavior. The re-reviewed spec SHA-256 before this correction was
`15D4EC98373234F53ADC9F483893B441191FF1DBE4106D4B718325F276BB36E4`;
the spike SHA-256 was
`51D0F31C89EE0684961625DB4608BBF2FDDB2CBE394149ACB221CD202E214F75`.
The reviewer found no other spec-blocking issues.

The independent reviewer re-reviewed the corrected wording and found no
remaining material spec defect in it. The final reviewed spec SHA-256 was
`E0DE812D1F518946D00C23E58F905FE20D3E6D0E2957D8C4428BBD90CC0B309E`.
The clarification preserves existing marker behavior; it does not imply a
change to supported-bag handling. The review does not itself approve the spec.

## Focused review after spike

Independent reviewer: Copilot `spec-spike-review` agent, 2026-11-29.
Reviewed current specification SHA-256:
`82518E148BFF1B10AEEDDA7699EA520DD1E46230B2BC52B0C74EC3DE0DBE7340`.
The reviewer found no material specification defect or unresolved product
decision blocking spec approval. Daily-writ consumable coverage, IC's own
master-writ comparisons and partner-specific trade eligibility are planning or
implementation matters; established addon behavior does not need another
in-game spike test. This review is not spec approval.

Tim approved the reviewed specification on 2026-11-29. He subsequently requested
craft-specific Daily Writ Items filters, with both master-writ filters unchanged.
That revision supersedes the earlier approval.

## Focused review of daily-writ split

Independent reviewer: Copilot `spec-spike-review` agent, 2026-11-29.
Reviewed specification SHA-256:
`8F817D4DDCC6B601BEB161D6EFC201E18C279AC8716056CB565F38A2ED451D87`.
The reviewer found no blockers: the seven independent craft checks and unsplit
master-writ filters match the decision, and the acceptance criteria cover craft
combinations, exclusions, levels and creator independence. No further product
decision was identified. Implementation verification remains pending.

Tim approved the revised specification on 2026-11-29. Resolve the
implementation-plan finding before independent plan review and plan approval;
spec approval does not authorize coding.

On 2026-11-30, Tim chose an optional WritWorthy integration in place of the
independent stock-readiness design, then deferred both master-writ filters to a
separate TODO idea. The earlier approval did not cover this revision.

## Focused review of scope reduction

An independent Copilot reviewer found no blockers in the scope-reduced spec.
The reviewed specification SHA-256 was
`69223A445CAC37DD069AD5A52812A52543BF470818270E98AAA7DF6955419925`.
Tim approved this revision on 2026-11-30. Plan approval and coding remain
separate gates.

On 2026-11-30, Tim agreed that filter rows use the existing pattern/marker
Include/Exclude swap button. Independent focused reviewer `d9-control-recheck`
found no significant blockers in that clarification. Reviewed specification
SHA-256:
`80B8A40AE3841BD498839A97F1BFEA97CFADCBD62E47AAF10EABE29B48583828`.

During implementation, independent reviewer `d9-cycle-review` found that a
factual clarification of the regular daily-writ cycles left six rows saying
"three-day". The rows were corrected to describe each craft's regular daily
cycle. Focused independent reviewer `d9-cycle-recheck` found no significant
issues. Reviewed specification SHA-256:
`6782DC65B151CAA41E079CF0998A098BE7A86C58A6DAFFE1BD6317AD8E1703E9`.
