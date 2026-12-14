# Selective test isolation implementation

Status: ACCEPTED; historical implementation record, archived 28 November 2026.
Spec: [Selective test isolation](<001 SelectiveTestIsolation - Specification.md>).

1. In the existing explicit-profile-copy test in
   `Project\Tests\AutoCategoryIntegrationTests.lua`, retain `InstallHooks()`'s
   returned scheduler list. After actual `CopyProfile("source")`, assert one
   deferred reconciliation was scheduled and execute it before the fixture ends.
   Then retain existing copied-value/no-aliasing assertions. This consumes the
   private pending-full state through its normal production callback rather than
   adding reset hooks or modifying maintained addon lifecycle logic.
2. Keep the burst's seven-refresh/zero-cache behavior checks. Improve its failure
   message with actual refresh/cache/recovery values so future failures are
   distinguishable without separate tracing.
3. Run the minimal pair and original regex selector with one runner invocation,
   then full Lua 5.1/XML suite. Full suite also covers the burst in its prior
   ordering; the isolated burst already passes before the fix.
4. Independently review the focused change and update PIF.2 with verified results.

Safety: fake schedulers and synthetic saved profiles only. No production Lua
change, in-game test or publication is required.

## Implementation and verification

- Independent spec/plan review: `selective-isolation-review` approved the fix
  without blockers; callbacks execute before destination assertions/mutations.
- Implemented the capture, one-callback assertion and execution in the existing
  copy test. Kept the burst assertions and improved only the failure message.
- Minimal copy/burst selector: **2/2 PASS** (previously 1/2).
- Original `marker|exclusion|pattern` selector: **41/41 PASS** (previously 40/41).
- Full Lua 5.1/XML suite: **386/386 PASS**.
- Burst output retains exactly seven refreshes and zero cache rebuilds; the
  focused runs measured 4-6 ms CPU. These are synthetic observations, not
  in-game performance certifications.
- Independent code review: **PASS**, `selective-isolation-code-review` found
  no significant issues in the focused change.
- No live data access or production code changes.
