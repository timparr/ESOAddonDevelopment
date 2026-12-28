# Guided testing: specification

Status: REPLACED on 28 December 2026 by the [test and debug window spec](<../../../LibTimsUtilities/Current Plans/TestAndDebugWindow/001 TestAndDebugWindow - Specification.md>). Tim chose to put guided testing in the library. Don't build from this one.
To-do item: TPS003
Updated: 27 December 2026

## What this gives you

- **One window walks you through every addon's tests.** It says exactly what to do, notices when you've done it, checks what it can by itself, and only asks you about things you have to see.
- **An addon's tests are just a list of steps.** The test addon handles saving, resuming, buttons and results, which each addon has to write for itself today.
- **Your settings always go back.** They're restored when a test finishes, fails, is stopped, or is interrupted by a reload.
- **Players never get the tests.** Contributors do, from GitHub.

## Open question

**q5. Where should results be saved?** You decided earlier that each addon keeps its own results in its own saved file. I recommend changing that, so the test addon keeps results for every addon.

- **Why:** each addon's saving code then disappears, results are in one place, and nothing about tests is left in a player's saved file.
- **The catch:** the release script that reads test results looks in the addon's own file, so it needs changing as part of simplifying the release process.
- **If we keep it as it is:** the test addon can still do the writing, but into each addon's file, and players' addons keep carrying an entry for it.

The rest of this spec assumes the change.

## What a test looks like

A test has a name, a short description of what it will change, and a list of steps. A step can have any of these parts, and they run in this order:

1. **Set up:** change a setting or open a screen.
2. **Tell:** what the user should do, in one or two sentences.
3. **Wait:** the condition that shows it's been done, such as the bank being open. The step moves on by itself.
4. **Check:** something the addon can prove. If it fails, the reason is recorded.
5. **Ask:** a yes or no question about what the user can see.

The test can also have a **clean up**, which puts everything back.

```lua
{
    name = "Price headings in the bank",
    changes = "Turns on TTC mode and changes your price limits. Both go back afterwards.",
    setup = function(saved)            -- "saved" survives a reload
        saved.settings = CopyPriceSettings()
        UseTestLimits()
    end,
    steps = {
        {
            tell = "Go to a banker and open your bank.",
            wait = function() return IsBankOpen() end,
            check = function() return CheckBankHeadings() end,
        },
        {
            ask = function()
                return "Find " .. sample.link .. ". Is it under the heading \"" .. sample.heading .. "\"?"
            end,
        },
    },
    cleanup = function(saved) RestorePriceSettings(saved.settings) end,
}
```

A fully automatic test is one with only checks, so automatic and guided tests share one format.

**Rules for questions**
- Name the item, and what should be seen. Never "does it look right?".
- Never ask about something a check can prove.

## The window

The existing small window stays, with clearer buttons and more room for the instruction:

```text
+----------------------------------------------------------------------+
| TEST: Price headings in the bank (step 2 of 4)          [Max]   [X]  |
|                                                                      |
| Find [Rubedite Ingot]. Is it under the heading "Jackpot"?            |
|                                                                      |
| Note: [_______________________]   [Yes]  [No]  [Skip]  [Stop test]   |
+----------------------------------------------------------------------+
```

- **Before a test starts**, it says what the test will change and waits for you to press Start.
- **While it's waiting for you**, it shows the instruction and "Waiting for: bank open". The Yes and No buttons only appear when there's a question.
- **No** records a failure with your note, then carries on to the next step.
- **Skip** records the step as skipped, never as passed. It's for things you can't do right now, such as a house chest.
- **Stop test** cleans up and keeps the results so far.
- **A failed check** shows the reason, with Try again and Carry on.
- **An error in the test itself** stops that test, cleans up and shows the error.
- Closing the window pauses the test. Nothing is undone until you stop it.

The full window lists the addon's tests, each showing passed, failed, skipped or not run, with a button to run it. You can run one test alone or all of them in order. The addon chooser and the setup half of the window stay as they are.

## Saving, resuming and putting things back

- Progress is saved after every step, so after a reload the window offers **Resume** or **Stop and clean up**.
- A test records your original settings before it changes anything. If the reload happened mid-test, those originals are still there to restore. Today's price guide loses them.
- If the game crashes, it saves neither the changed settings nor the record of them, so your old settings come back anyway. An item that had been moved would stay moved, and the test says so before it starts.
- If a clean up fails, the window says so in red, shows the original values, and offers to try again. It never reports success.
- A step waiting for a move or an event gives up after a set time and fails with what it was waiting for. It never repeats an item move by itself. Steps waiting for you don't time out.
- Nothing runs in the background unless a test is running.

## Where the tests live

- Each addon has a nested addon in its own folder, such as `InventoryCompanion/InventoryCompanionTests`. It needs both the main addon and the test addon, and ESO loads it separately.
- The packaging script only includes files the main addon lists, so the tests stay out of the ESOUI download.
- Choosing an addon to test in the setup half also turns on its nested tests.
- The main addon contains no code for the test addon and works the same without it.
- Each GitHub readme says how to install and run the tests, and I'd check that from a fresh download.

## InventoryCompanion's price checks

These replace the current guide, which is removed from InventoryCompanion along with its `/icttcguide` command. That guide can't be started at the moment anyway: it waits for the Debug Key, which now goes straight to the normal automatic tests. The Debug Key stays as it is.

1. **Prices and limits (automatic).** All six price choices, limits that push each other up or down, bad input, and suspend and resume.
2. **Headings in the inventory.** Turns on TTC mode, opens the inventory, checks every row's heading, then asks about one named item for each heading in use.
3. **Headings in the bank and back.** You visit a banker. It checks the rows, asks about one item, then checks the inventory again.
4. **Moving one item.** Takes one item out of the Craft Bag and puts it back, checking its heading changes each time.
5. **Settings screen.** You look at the default limits, the warning for bad input, and the TTC mode key's label.
6. **Tracker and Summary.** You compare named counts, and the price icon.
7. **Other places.** House chest, guild bank, furniture vault, crafting station, deconstruction, shop and trade. Each is one step you can skip.
8. **Notification and a bank transfer.** Makes a group named TEST, has you pick up and bank a named item, then removes the group.
9. **After a reload.** Checks that TTC mode is off again and your limits are kept.

**What the last guide got wrong, and the fix**
- **Nearly everything was "Jackpot":** it built the limits from the three cheapest items. The new test spreads the limits across the prices you actually have, so each heading gets a fair share. If your items don't have enough different prices, it says so and skips.
- **It failed a withdrawal that had worked:** it found no matching item in the backpack, probably because the item's link differs once it leaves the Craft Bag. The new test matches by item ID, as the transfer code already does, and records both links if it still fails.
- **Its questions were vague:** the rules above fix that.

**Not included:** the Turn Off button that clears every profile, updating from an older version's settings, and removing TTC while in use. These can't be put back safely by a test, so they stay as manual checks with a backup.

## What changes for the other addons

- **LibTimsUtilities** is the only addon using today's system. Its messaging and icon picker tests move to the new format in the same piece of work, so there's only ever one system. Players see no difference until its next release.
- **The other addons** get their tests when each one moves onto the library.
- **The current testing contract** is replaced by a short page on how to write a test.
- **The Debug Panel** (IC034) is dropped, and the three separate tester integration items (IC041, NOM007 and FBG004) are covered by this.
- QuestBlocker isn't touched.

## Done when

1. InventoryCompanion's price tests run from start to finish in the window, and you never have to look up what to do.
2. LibTimsUtilities' two tests run in the same window, with no test-running code of their own.
3. A reload in the middle of a test can be resumed, or stopped with your settings back as they were.
4. Failing, stopping and an error in a test each put your settings back.
5. InventoryCompanion loads and works with the test addon and the nested tests turned off.
6. The InventoryCompanion package contains no guided test files.
7. Someone starting from a fresh GitHub download can follow the readme and run the tests.

I can prove 6 fully offline. I can test the logic behind 3, 4 and 5 offline too, but those and the rest need checking in the game.
