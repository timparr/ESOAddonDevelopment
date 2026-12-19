# TimsPrivateTestSuite

The installed checkout is `TimsPrivateTestSuite` under ESO's `live\AddOns`.
Its MAS profile is [TimsPrivateTestSuite.psd1](../../Release%20Profiles/TimsPrivateTestSuite.psd1).

This private addon provides a startup panel and a LibTimsUtilities picker
action using synthetic data. Close the panel with X and reopen it with
`/tptest`. The action is disabled when the optional library picker is
unavailable. The implementation has not yet been tested in-game.

Run the isolated tests from the MAS root with
`python .\AddOns\TimsPrivateTestSuite\Tests\Run-HarnessTests.py`.
The addon is not part of the library release package and has no publishing
target.

- [Test harness specification](<Current Plans/LibraryTesting/001 LibraryTesting - Specification.md>)
- [Implementation plan](<Current Plans/LibraryTesting/002 LibraryTesting - Implementation Plan.md>)
