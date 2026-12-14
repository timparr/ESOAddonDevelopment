# Selective test isolation (PIF.2)

Status: ACCEPTED; archived at Tim's closeout request, 28 November 2026.
Source: [PIF open questions](<../FCOItemSaverUI/003 FCOItemSaverUI - Post-Implementation Findings.md>).

The selective `marker|exclusion|pattern` run fails its synthetic AutoCategory
burst test after the explicit-profile-copy test, although both pass in the full
suite and the burst passes alone. Current reproduction: 40/41 selected tests
pass; the minimal copy/burst pair passes 1/2.

The copy test schedules a full reconciliation but discards its private timer
queue. The next fixture replaces the scheduler; private pending-full state
survives. Runtime tracing confirms the burst callback chooses full reconciliation
only after the copy test (true versus false alone), with zero context refreshes
rather than the expected seven and no integration fault.

Required outcome: each test completes its own queued work; the burst retains
its existing seven-refresh/zero-cache thresholds and production code is unchanged.
No live data, inventory, schema, release, or unrelated fixture refactor is involved.

Acceptance: copy/burst pair, reported regex selection, isolated burst and full
suite pass; independent review verifies the queued production path really runs
and source profile remains unmodified.

Delivered: pair 2/2, original selector 41/41 and full suite 386/386 pass.
Independent plan/code reviews found no blocking/significant issues. See the
[implementation record](<002 SelectiveTestIsolation - Implementation Plan.md>).
