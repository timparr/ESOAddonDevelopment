# TimsPrivateTestSuite

The installed checkout is `TimsPrivateTestSuite` under ESO's `live\AddOns`.
Its MAS profile is [TimsPrivateTestSuite.psd1](../../Release%20Profiles/TimsPrivateTestSuite.psd1).

This private addon provides a startup panel and a LibTimsUtilities picker
action using synthetic data. The panel starts at the top-left. Keep cursor mode
is checked on startup; uncheck it to allow gameplay while the tester stays visible.
Minimise shows a compact, movable guided-test view with a short instruction,
feedback field and Run/Pass/Fail. Max returns to the main panel without ending
an active run.
Close either view with X and reopen or expand it with `/tptest`. Setup ticks
start from ESO's enabled load states, and gold labels show pending changes.
Click a label or checkbox to toggle it. Selecting an addon also ticks its
listed dependencies; unticking a required dependency also unticks its
dependents, but optional dependents remain selected. Unticking a parent does
not untick its dependencies. ReloadUI applies the setup and disables other
addons, including unlisted ones. Mandatory test addons remain included;
unavailable choices stay grey but toggleable and are ignored when applying.
LibTimsUtilities is not automatically included solely for the tester.
Guided Tests switches to the compact view and records the latest report. The
tester compares the submitted chat and HUD content automatically; Tim checks
whether messages are actually visible, readable and correctly presented.
The library defines its messaging scenarios and their expected content.
An automatic failure or a human failure makes the test fail, with both results
and an optional reason retained. Run can repeat the current check.
If a test hits the shared message rate limit, the panel says "Rate limit hit"
instead of reporting a content mismatch. Wait for the limiter to reset and
rerun; the reason is retained, and the affected attempt cannot be passed.
The library's picker question is a manual Pass/Fail check; note any issues on
failure. It does not open or operate the picker. When the guided run finishes,
a visible compact view returns to the full panel; a closed panel stays closed.
The Unit Tests and Guided Tests labels show this session's counts or run status;
after a reload they show "Nothing new", or "Interrupted" for an unfinished
guided run. ReloadUI saves results and applies the chosen addon setup.
The unit report
stores individual outcomes and failure details in the library diagnostics.
The library's picker and release-unit-test actions appear whenever
the optional library is loaded, regardless of the selected addons. A missing
library produces no warning; unavailable APIs disable their actions.
Finished enables Addon Selector, reloads and logs out after confirmation;
configure its per-character logout pack first. Tim reported that Finished and
the guided-test UI work in game and accepted the tester feature as complete.
The archived wash-up distinguishes unverified checks from actual observations.

Run the isolated tests from the MAS root with
`python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py`.
The addon is not part of the library release package and has no publishing
target.

- [Testing Arbitrary Apps: accepted feature](<Archived Plans/TestingArbitraryApps/001 TestingArbitraryApps - Specification.md>)
- [Testing Arbitrary Apps: implementation plan](<Archived Plans/TestingArbitraryApps/002 TestingArbitraryApps - Implementation Plan.md>)
- [Testing Arbitrary Apps: wash-up](<Archived Plans/TestingArbitraryApps/003 TestingArbitraryApps - Post-Implementation Wash-Up.md>)
- [InventoryCompanion tester integration](<../InventoryCompanion/Current Plans/ReviewTestingIntegration/001 ReviewTestingIntegration - Specification.md>)
- [AutoNomNom tester integration](<../AutoNomNom/Current Plans/ReviewTestingIntegration/001 ReviewTestingIntegration - Specification.md>)
- [Flobot's Blame Game tester integration](<../FlobotsBlameGame/Current Plans/ReviewTestingIntegration/001 ReviewTestingIntegration - Specification.md>)
- [Archived Testing All Apps draft](<Archived Plans/TestingAllApps/001 TestingAllApps - Specification.md>)
- [Archived Testing All Apps wash-up](<Archived Plans/TestingAllApps/003 TestingAllApps - Post-Implementation Wash-Up.md>)
- [Test harness specification](<Archived Plans/LibraryTesting/001 LibraryTesting - Specification.md>)
- [Implementation plan](<Archived Plans/LibraryTesting/002 LibraryTesting - Implementation Plan.md>)
- [Post-implementation wash-up](<Archived Plans/LibraryTesting/003 LibraryTesting - Post-Implementation Wash-Up.md>)
