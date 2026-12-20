# LibTimsUtilities shared utilities: post-implementation wash-up

Status: ACCEPTED - Tim accepted the completed feature on 2026-12-20
Spec: [feature specification](<001 UtilityLibrary - Specification.md>)
Plan: [implementation plan](<002 UtilityLibrary - Implementation Plan.md>)

## Remaining Work

- None.

## Process and acceptance

- None pending.

### Guided in-game checks

The 1.0.0 in-game Debug Key suite passed 5/5; the persisted report was
`1797796991 | 1.0.0 | 5/5 tests passed`. Runtime identity was
`005FDF44F2E742BD23E94924DC8F445E3D17B70D5244810183EF7A4D1FB47A1A`.
The saved guided report records messaging automatic/human passes and a manual
picker-question pass. Tim separately said the picker works fine.

The addon was published on ESOUI as 0.1.0 and automatically updated to 1.0.0;
the [1.0.0 GitHub release](https://github.com/timparr/LibTimsUtilities/releases/tag/v1.0.0)
contains the verified package and release review. Tim explicitly accepted the
feature on 2026-12-20. A standalone-only in-game load and individual picker
selection/cancellation paths were not separately recorded; see the accepted
specification for the evidence limits.

## Issue List

### W4: One paced messaging test

**Report and authorization:** On 2026-12-20 Tim clarified that the goal is to
minimize test count. He requested one messaging test with batches of up to
five numbered messages and pauses, followed by one `TEST OVER`, and said
"good make it like that please." The private tester's inventory action remains
separate. The messaging cases and their expected content belong to the library,
not the test addon.

**Plan:** Preserve the actual normal, warning, error, debug-on/off,
duplicate-on/off and small/medium/large submission checks. Combine them into
one observed definition with one distinctive watch tag and consecutive numbers
across chat and HUD, with four expected batches of at most five submissions.
Suppressed outputs must say `SHOULD NOT APPEAR` if erroneously emitted. Retain
the green marker after the last batch and check the whole ordered chat/HUD
submission sequences and categories. One presentation verdict and feedback
apply to the sequence; numbers identify a problematic message.

Keep the existing test-addon contract. Schedule batches without resetting,
bypassing or altering the shared limiter. Leave at least 3,001 ms after each
batch's final test submission before starting the next, also exceeding 3,000 ms
since the previous accepted limiter message. Within a batch, space the
standalone HUD-size alert 1,500 ms after the paired chat/HUD sends. Send the
marker 1,500 ms after the last batch. An untagged `Wait...` HUD notice signals
an inter-batch pause; it is not a test message and is excluded from automatic
content comparisons. Preserve cancellation and generation checks.

If the real limiter is hit, the existing tester displays `Rate limit hit`,
prevents passing that attempt, and allows a retry. The tester prioritizes that
diagnostic and does not separately report unexpected content during the same
limited attempt; a clean retry is needed for an automatic content verdict.
Tim noted that the rate-limit warning would itself indicate an issue. Do not
change the completed test framework for these library-owned test cases.

Test exact numbering, batch counts and timing, all categories, unrelated
traffic, limiter diagnostics, cancellation/stale callbacks, retry and
real-library integration. Independently review the plan and code; actual HUD
pacing and presentation require an in-game check.

**Plan review:** `tester-cursor-review` found no significant issues with
capture, limiter precedence, batch spacing or the unchanged tester contract.

**Implementation:** One library-owned messaging definition sends 18 numbered
expected outputs in batches of 5, 5, 5 and 3, with three untagged `Wait...`
notices and one final marker. Unexpected suppressed outputs are separately
numbered and say `SHOULD NOT APPEAR`. Each step schedules the next relative to
its actual execution, so delayed callbacks cannot collapse the limiter pauses.
The tester runtime and production messaging are unchanged.

The library suite passed 28/28 and the tester suite 50/50 isolated Lua 5.1
checks, including real-library integration, delayed callbacks, limiter
diagnostics, unrelated output, cancellation, stale callbacks and retry.
Pylance found no Python syntax errors. After the tester closeout commit, the
older-reader regression's `HEAD` reference no longer selected an older
version; it now uses the verified original tester commit instead. Independent
`paced-messaging-review` found no significant issues. It reviewed observed-test
source SHA-256 `BE40213D4E04B0D033CD535061F38BF93D0067C5200E10665B916E0F56FAAF37`,
library tests `2EA9B0D652A9EE503D4ACC39167135DD485B8E40AABA93EC8A7611BF4CA6CF8D`,
and tester runner `850F2FC25B2C46C76E1876EF0429ECC142AFE881EA2A1ABCC1D3CA8F754AD6EE`.
On 2026-12-20 Tim ran the guided tests. The saved tester report, written at
11:29, recorded the messaging test as passed both automatically and manually;
the tester inventory action also passed automatically. No release runtime
identity was recorded for that run, so this is not release UAT evidence.

## Process record

- 2026-12-17: Feature split into an independently publishable library phase and
  a dependent InventoryCompanion migration phase. No runtime code, release
  profile, package, or publication has been changed.
- 2026-12-19: Spec approved and implementation authorized after independent
  plan review. Runtime, offline tests and profile added; offline Lua suite
  passed 23/23 and generator tests passed 4/4. In-game work and publication
  have not been performed.
- Independent code review and focused re-reviews completed; confirmed
  diagnostics and timing findings were fixed and regression-tested. See the
  implementation plan for source identities and evidence.
