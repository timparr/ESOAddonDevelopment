# Shared utilities and Debug Panel: post-implementation wash-up

Status: PRE-IMPLEMENTATION
Spec: [specification](<001 SharedUtilities - Specification.md>)
Plan: [implementation plan](<002 SharedUtilities - Implementation Plan.md>)
Updated: 2026-12-13

## Remaining work

1. Isolate/extract generic utilities with two-consumer tests.
2. Implement the reusable panel and registration interfaces.
3. Implement InventoryCompanion's separately approved adapter.
4. Plan and approve AutoNomNom migration before changing its runtime.
5. Complete author documentation, compatibility and packaging.

## Process and acceptance

| ID | Pending step |
|---|---|
| P1 | Discuss new library scope/API and independently review new/reopened requirements only. |
| P2 | Explicit spec approval, independent plan review, plan approval and separate GO to code. |
| P3 | Actual implementation tests, code review and finding closure. |
| P4 | Approved independent/together consumer UAT and explicit acceptance. |
| P5 | Public name/license/version decisions, authorized remote and separate release/publication. |

## Issue list

### Shared code must not become consumer-specific

Report: IC panel planning risked coupling a portable utility file to IC features.
Tim clarified one-line namespace portability and requested a protective header.
He then chose a standalone library containing both utilities and panel, with
AutoNomNom as another actual consumer.

Plan: per-consumer factory instances and explicit action/provider callbacks;
consumer-specific diagnostics, settings validation and recovery stay in adapters.
Do not create a new universal test framework.

Evidence: local repository/editor/documents scaffolding only. No runtime code
was moved, no consumer manifest changed and no acceptance tests have run.

## Process record

- 2026-12-13: shared-library direction and setup authorized; current name
  `LibTimsUtilities`, separate local repository, IC/AutoNomNom workspace and trio.
- Tim subsequently selected `LibTimsUtilities`; folder, workspace and document/API
  references renamed without changing runtime behavior or publishing anything.
- Existing IC panel R1 review remains completed for unchanged requirements.
  New library requirements and affected dependency/ownership sections need review.
- No commits, remotes, publication or live SavedVariables changes authorized here.
