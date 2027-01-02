# Walkthrough: an in-game try-out in the Test Project

For acceptance and release testing that Tim does by hand. The steps show in TimsPrivateTestSuite, one at a time, with
Pass, Fail and a note. They live in a small temporary addon, so nothing extra goes into the addon that is released.

## Making one

1. Make a folder `TEST<Name>` in the game's `AddOns` folder, with a copy of `Walkthrough.lua`, a manifest, the steps and
   a file that starts it. In the manifest, put `## DependsOn:` the addon under test, `## OptionalDependsOn:
   TimsPrivateTestSuite` and `## SavedVariables: TEST<Name>_Diagnostics`, plus any of its own.
2. Fill the global table `TEST<Name>` as the top of `Walkthrough.lua` describes, call `TESTWalkthrough_Create(TEST<Name>)`,
   and call `TEST<Name>.reviewtests.Initialize()` from its `EVENT_ADD_ON_LOADED`.
3. Add `{ name = "TEST<Name>", label = "..." }` to `own` in the Test Project's `SetupProfiles.lua`, so that Tim can tick it.
   Don't commit that line.
4. Run every step outside the game against the Test Project's real code before handing it over.

## Writing the steps

- Keep it to a handful of steps in one or two places. Leave out what Tim already tried, and what an autotest or a
  recording shows.
- Group them into lists by place or subject, so that Tim can do them in any order. A list's name is its button: keep it to
  about ten characters. A step has room for about 400 characters, and ends with the question that Pass or Fail answers.
- R134 says how to word a step: one action, with the exact item or group named. Let the addon find one that fits in Tim's
  bags, bank and settings. `BeforeStep` returns the step's text with those names in it.
- Everything Tim has to read stands in the test window itself: nothing in the chat or elsewhere on the screen.
- `CheckStep` returns what the addon itself sees wrong. Pass then doesn't count: the window says why, and the step stays open
  until Tim puts it right and passes it, or presses Fail. The reason is saved with a failed step. `CheckStep` must not raise an
  error: Tim would see a line of code, and the step couldn't be passed.
- The window stands above the game's own windows. `reviewtests.KeepClearOf(controls)` moves it when it covers one of them, such
  as the bag, the item menu or a pin that the step is about. Call it while the step is open.
- When something isn't ready yet, `BeforeStep` can return a text that says to wait. `reviewtests.ShowStepText(text)` then shows
  the real one.
- Let `BeforeStep` set up what the step needs, such as the addon's settings, and `AfterList` put Tim's own back.
- Undo only what the try-out or its step changed. Note each change as it is made: what it is, the value before and the value it
  got. Undo it once, and only if it still has that value. Never write back a copy of a whole list or of all settings: Tim may
  stop halfway and play on, and would lose what he changed since.
- A step stays open when Tim closes its window, as nothing tells the addon. So stop taking his changes for the step's own after
  a few minutes, and say in the chat what you put back.
- He can also cancel a logout, and a try-out can be loaded again days later. Run both outside the game, with real waiting times.
- Record what the game does in saved variables, so that a failed step can be explained without asking Tim about it.
- `RunUnitTests` runs the addon's own automatic tests.
- Raise `Version` when the steps change. That clears the earlier results.

## What Tim does

Tell Tim only what to tick and which addon to select (R134). The rest is here for you, not to repeat to Tim.

Switch to the pack for testing and `/reloadui`. In the Test Project, tick the TEST addon and press its ReloadUI button,
which loads only what is ticked and what that needs. Pick it as the test target, press Start Review, then Unit Tests and
each list. **Finished** puts the usual pack back and logs out, which also saves the results.

## Afterwards

Read the results in `SavedVariables\TEST<Name>.lua`. When the try-out is over, remove the addon, its saved variables and
its line in `SetupProfiles.lua`.
