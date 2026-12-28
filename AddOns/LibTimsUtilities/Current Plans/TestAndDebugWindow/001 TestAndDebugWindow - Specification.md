# Test and debug window: specification

Status: DRAFT, waiting for Tim to read it. No code until it's approved.
To-do item: TPS003
Updated: 28 December 2026

## The goal

When Tim is releasing an addon, a contributor has changed one, or a player has hit a bug, any of them can open one window, run that addon's checks, be told exactly what to do, and get a result they can pass on.

It's working if:

1. Adding a guided test only means describing its steps. An addon never writes code for windows, saving or resuming.
2. Nobody has to look up what to do next.
3. Settings always go back afterwards.
4. It costs players nothing noticeable while it isn't being used.

It isn't a general test framework for other people's addons, and it doesn't repair anything.

## What the window does

One window in LibTimsUtilities, with a chooser for any connected addon.

| What the library provides | What it's for | What an addon supplies |
|---|---|---|
| Buttons that run something | Unit tests, ad hoc debug tests, setting up data such as specific groups, other utilities | A name, a description, what could happen if it's dangerous, and the function to run |
| Guided tests | Walking someone through a test in the game | A list of steps |
| Results and logs | Test results for a release, reading logs, copying a report to send | Its log messages |
| Settings backup and restore | Going back to known settings | Which saved settings are its own |

```text
+--------------------------------------------------------------------------------+
| Test and debug                       Addon: [InventoryCompanion v]  [Min] [X]  |
+----------------------------------+---------------------------------------------+
| GUIDED TESTS         [Run all]   | RESULTS                    [Results] [Log]  |
| [Prices and limits]       passed |                                             |
| [Headings in the bank]    failed | Headings in the bank: failed, 28/12 14:30   |
| [Moving one item]        not run |   Step 2: [Rubedite Ingot] is under         |
|                                  |   "Valuable". It should be under "Jackpot". |
| TESTS                            |                                             |
| [Unit tests]                     |                                             |
| [Tracker timing]                 |                                             |
|                                  |                                             |
| SET UP AND TOOLS                 |                                             |
| [Add test groups]                |                                             |
| ! [Clear group rules]     locked |                                             |
| [ ] Allow dangerous tests/tools  |                                             |
|                                  |                                             |
| SETTINGS                         |                                             |
| [Back up]  [Restore]             |                                             |
| Backup: 28/12 14:05              |                             [Copy report]   |
+----------------------------------+---------------------------------------------+
```

- It opens from one key, a chat command, or a button in an addon's settings. It never opens by itself, except to deal with a guided test that was interrupted.
- Opening it or choosing an addon never runs anything.
- Hovering over a button shows its description, including anything it changes.
- A section only appears if the addon supplies something for it.
- One thing runs at a time. The addon can't be changed while something is running.
- The window's position is remembered.

## Dangerous tests and tools

A test or tool is dangerous if the user could lose something they can't easily put back themselves.

| What it does | Dangerous? | Why |
|---|---|---|
| Moves an item between the backpack, bank and Craft Bag | No | It can be moved back by hand. |
| Changes the addon's own settings during a test | No | The test puts them back. |
| Adds test groups | No | They can be deleted. |
| Clears all group rules, or the AutoCategory data | Yes | It would all have to be set up again. |
| Puts deliberately broken entries into AutoCategory's settings | Yes | Most players wouldn't know how to repair another addon. |
| Sells, destroys, deconstructs or trades an item, or spends currency | Yes | It's gone. Nothing planned does this. |

None of InventoryCompanion's price tests is dangerous. Every test still says what it will change before Start.

- Dangerous ones have a red mark and are locked. Hovering over one says why.
- A tick box, **Allow dangerous tests and tools**, unlocks them. It's off after every login or reload.
- Before one starts, the window says in red exactly what could happen, such as "Deletes all your group rules and goes back to the defaults." Nothing happens until the user presses Start.
- **Run all** leaves out locked tests and lists them as skipped.
- If a dangerous test is interrupted, it can be stopped and cleaned up without unlocking it again.
- The library can't tell what a test will do, so whoever writes it marks it as dangerous and says what could happen.

## Guided tests

Guided tests are ordinary files in each addon, so they're in the ESOUI download and on GitHub. A player can run one you name. Anyone running tests needs the current LibTimsUtilities as well as the addon. If it's missing or too old, the addon still works and its settings say what's needed.


A test has a name, a short description of what it will change, and a list of steps. It can also say what it **needs**, such as TTC with its prices loaded. If something is missing, the window says what before Start, changes nothing, and counts the test as not run. A step can have any of these parts, and they run in this order:

1. **Set up:** change a setting or open a screen.
2. **Tell:** what the user should do, in one or two sentences.
3. **Wait:** the condition that shows it's been done, such as the bank being open and its list filled. The step moves on by itself.
4. **Check:** something the addon can prove. It's retried for a second or two before it counts as failed, because screens take a moment to fill. The reason is recorded.
5. **Ask:** a yes or no question about what the user can see.

The test can also have a **clean up**, which puts everything back.

```lua
{
    name = "Price headings in the bank",
    changes = "Turns on TTC mode and changes your price limits. Both go back afterwards.",
    needs = function() return WhyPriceTestsCannotRun() end,   -- nil when it can run
    setup = function(saved)            -- "saved" survives a reload, and every step gets it
        saved.settings = CopyPriceSettings()
        UseTestLimits()
    end,
    steps = {
        {
            tell = "Go to a banker and open your bank.",
            wait = function() return IsPersonalBankReady() end,
            check = function(saved) return CheckBankHeadings(saved) end,
        },
        {
            ask = function(saved)
                return "Find " .. saved.itemLink .. ". Is it under the heading \"" .. saved.heading .. "\"?"
            end,
        },
    },
    cleanup = function(saved) RestorePriceSettings(saved.settings) end,
}
```

**Rules for questions**
- Name the item, and what should be seen. Never "does it look right?".
- Never ask about something a check can prove.

While a guided test runs, the window shrinks to a small one, so the game stays visible:

```text
+----------------------------------------------------------------------+
| TEST: Price headings in the bank (step 2 of 2)          [Max]   [X]  |
|                                                                      |
| Find [Rubedite Ingot]. Is it under the heading "Jackpot"?            |
|                                                                      |
| Note: [_______________________]   [Yes]  [No]  [Skip]  [Stop test]   |
+----------------------------------------------------------------------+
```

- **The mouse** is never held while the user has to go somewhere, so they can walk and turn as normal. When a question appears outside a game screen, the cursor comes up so they can answer.
- **Before a test starts**, it says what the test will change and waits for Start.
- **While it's waiting for the user**, it shows the instruction and "Waiting for: bank open". Yes and No only appear when there's a question.
- **No** records a failure with the note, then carries on to the next step.
- **Skip** records the step as skipped, never as passed.
- **Stop test** cleans up and keeps the results so far.
- **A failed check** shows the reason, with Try again and Carry on.
- **An error in the test itself** stops the test, cleans up and shows the full error.
- **Closing the window** pauses the test. Nothing is undone until it's stopped.

## Putting things back

- A test records the original settings before it changes anything, and its clean up restores them. If set up fails before they're recorded, nothing has changed and there's nothing to put back.
- The library keeps that record in the addon's own saved file, next to the settings it protects. ESO saves addon files one at a time during play, so after a crash the changed settings and the record could otherwise get separated. The record is removed when the test ends.
- After a reload or crash in the middle of a test, the window offers three choices:
  - **Start again** puts the settings back, then runs the test from step 1.
  - **Stop and clean up** puts the settings back and ends the test.
  - **Leave as it is** shows the original values, changes nothing and ends the test.
- A step can say that it reloads the game on purpose. Only then does the test carry on from the next step by itself.
- An interrupted test is only offered to the character it was run on, on the same server and account. Other characters are told who it belongs to. If the addon has been updated since, the window says so, and if the test no longer exists it shows the original values.
- An item that had been moved stays where it is after a crash or reload, and the test says so before it starts.
- If a clean up fails, the window says so in red, shows the original values and offers to try again. It never reports success.
- A step waiting for a move or an event gives up after a set time and says what it was waiting for. It never repeats an item move by itself. Steps waiting for the user don't time out.

**Settings backup** is a separate safety net for the whole addon, not something each guided test uses. Restoring one reloads the game straight away, so the addon can't write over it, and that would be too disruptive after every test.

- There's one backup per addon, with the time it was taken and the addon's version. Replacing or restoring it asks first, and warns if the version is different now.
- It covers all of the addon's settings for every account and character. It doesn't cover inventory, logs, or other addons.
- A backup is only certain to be on disk after the next reload or logout, and the window says so.

## Results, logs and reports

- The library saves the latest result of each test for every addon, with the addon's version, the game version and the time.
- **Copy report** opens the text ready to copy, for an ESOUI comment or GitHub issue. Addons can't send anything themselves.
- A report has the versions, server, language, enabled addons, latest results and, from part 3, recent log messages. The user's own account name, character names and character IDs are removed from all of it. The user can read it before sending it, in case it mentions anyone else.
- ESO drops very long pieces of saved text, so long errors are saved in parts. If a report is too long to copy whole, it says what was left out.
- Log messages are kept for the current session, up to a fixed number. An addon that already saves its own log, as InventoryCompanion does, can show that here too.

## What it costs players

- Until the window is opened, or a test was interrupted, the library only holds the list of what each addon supplied. It has no listeners or timers for this feature.
- While a guided test is waiting, it checks a few times a second, and stops when the test does.
- The window is only created the first time it's opened.
- The library stays optional for an addon that only uses it for this window. Without it, the addon works as normal and has no debug window.

## What gets built first

**Part 1: prove it on one test.** The window, addon chooser, buttons, guided tests, results and Copy report, with one real test: InventoryCompanion's price headings in the bank. Tim tries it. If it isn't easy to write and to follow, we stop and change the design here.

**Part 2: release InventoryCompanion.** The other eight price tests and a fix for the automatic test that fails on a second run, then a library release, then InventoryCompanion's. Its Debug Key, automatic tests and `/ictest` stay as they are for this release, so it doesn't have to move onto the library first.

**Part 3: the rest, as each addon moves onto the library.** Logs, data setup, settings backup, the library's own two tests, the lock on dangerous tools, and moving each addon's existing tests and debug tools into the window. InventoryCompanion's Debug Key would then open the window.

## InventoryCompanion's price tests

These replace the current guide, which is removed along with its `/icttcguide` command. That guide can't be started at the moment anyway: it waits for the Debug Key, which now goes straight to the automatic tests.

1. **Prices and limits (automatic).** All six price choices, limits that push each other up or down, bad input, and suspend and resume. It also checks the group filters (Trash, Valuable, Jackpot, No Data), including two together and one excluded. Expected values come from TTC's own records, not from InventoryCompanion's answer, and include items that don't stack to 200.
2. **Headings in the inventory.** Turns on TTC mode, opens the inventory, checks every row's heading, then asks about one named item for each heading in use. Then it turns TTC mode off and checks the normal headings, order and group rules come back.
3. **Headings in the bank and back.** The user visits a banker. It checks the rows, asks about one item, then checks the inventory again.
4. **Moving one item.** Takes one item out of the Craft Bag and puts it back, checking its heading changes each time. It needs ESO Plus, a free backpack slot, and an unlocked item that has a different heading on its own and isn't already in the backpack. Without those it skips and says why. For the release it has to actually pass.
5. **Settings screen.** The user looks at the default limits, the warning for bad input, and the TTC mode key's label.
6. **Tracker and Summary.** The user compares named counts, including after a quantity changes, and the price icon.
7. **Other places.** House chest, guild bank, furniture vault, crafting station, deconstruction, shop and trade. Each is one step that can be skipped.
8. **Notification and a bank transfer.** Makes a group named TEST with a price filter, has the user pick up and bank a named item, then removes the group.
9. **After a reload.** Checks that TTC mode is off again and the limits are kept.

**Before InventoryCompanion is released**, tests 1 to 6, 8 and 9 must pass. In test 7, places Tim can't get to can be skipped: they're listed in the release review but don't hold it up. If a place he does test fails, it's fixed or he decides to release with it.

**What the last guide got wrong, and the fix**
- **Nearly everything was "Jackpot":** it built the limits from the three cheapest items. The new test spreads the limits across the prices the user actually has. If their items don't have enough different prices, it says so and skips.
- **It failed a withdrawal that had worked:** it found no matching item in the backpack, probably because the item's link differs once it leaves the Craft Bag. The new test matches by item ID, as the transfer code already does, and records both links if it still fails.
- **Its questions were vague:** the rules above fix that.

**A separate failure to fix:** one of the ordinary automatic tests fails when they're run twice without a reload. It expects two warnings, but each warning is only given once per session. It needs running separately from the real warning list, which the code already has a way to do. It doesn't affect the price tests.

**Not included:** the Turn Off button that clears every profile, updating from an older version's settings, and removing TTC while in use. A test can't put these back safely, so they stay as manual checks with a backup.

## What this changes elsewhere

- **TimsPrivateTestSuite** ends up as Tim's private setup tool, for switching addon sets. Its test half stays until LibTimsUtilities and QuestBlocker, the two addons that use it now, have moved to the new window.
- **LibTimsUtilities'** own messaging and icon picker tests move to the new format in part 3, replacing about 525 lines.
- **QuestBlocker** isn't touched until after its release.
- **The release script** reads results from each addon's own file today. It changes to read the library's file as part of simplifying the release process. Until then, results are checked in the window.
- **If this is approved**, it replaces the Guided Testing, Shared Utilities panel and Debug Panel specs, and to-do items IC034, IC041, NOM007 and FBG004. The testing contract becomes a short page on how to write a test.

**Dropped from the older Debug Panel specs:** the separate walkthrough mode, sending messages to chat while minimised, automatic backup around every walkthrough, and the dropdown of extra tools, which become ordinary buttons.

## Done when

1. InventoryCompanion's price tests run from start to finish in the window, and the user never has to look up what to do.
2. The library's own two tests run in the same window, with no test-running code of their own (part 3).
3. A test interrupted by a reload can be started again, or stopped with settings back as they were. That includes a reload during set up. Logging in on another character first changes nothing.
4. Failing, stopping and an error in a test each put settings back.
5. InventoryCompanion loads and works without the library, and with an older version of it.
6. Before any test has been run, with the window closed and none interrupted, the feature has no listeners or timers.
7. A full-size report can be copied and pasted whole. It has none of the user's account name, character names or character IDs, even when the results or logs contained them.
8. Someone starting from a fresh GitHub download can run the tests. The readme says to rename the folder to match the addon.
9. Two connected addons keep their tests, results and logs separate.
10. A dangerous test or tool can't run until it's unlocked, and the lock is back on after a reload (part 3).

The logic behind 3 to 7, 9 and 10 can be tested offline. Everything except 6 also needs checking in the game.
