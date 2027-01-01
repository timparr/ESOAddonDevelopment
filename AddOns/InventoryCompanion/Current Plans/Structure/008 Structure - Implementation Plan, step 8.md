# InventoryCompanion structure: implementation plan for step 8

Status: approved by the coordinator on 1/1/27, with two changes that are worked in here: D5 and the try-out. Built, and the code is reviewed clean (8840d00). The try-out is reviewed clean too, with one small mend since (1.2.1), and waits for Tim's yes.
Issue: timparr/Issues#240
Spec: [001 Structure - Specification](<001 Structure - Specification.md>)
Pattern and check scripts: [002 Structure - Implementation Plan](<002 Structure - Implementation Plan.md>)
Code: branch `feature/structure`, after step 7. Line numbers, the trial and all numbers are from 2e479ea.
Mode: quiet build. Tim is asked before it goes into his game, and does one short try-out there.
Owner: @Tim-P
Updated: 1/1/27

Panels and windows sign up for what they show. Data and background code only says what has changed. Panels redraw as often as today. In three places the order changes: see "Choices, as the coordinator approved them".

## Subtasks

Each is a commit of its own and leaves the whole addon working.

- [x] 1. The tests: 15 new ones in `ChangesTests.lua`, one for the AutoCategory windows and one for transfers, and the shared helper. Tested by: the whole suite on the unchanged addon.
- [x] 2. The order, still with direct calls: D1 to D3 below, and the bars after a changed currency limit (pair N). The expected lists of those tests change in the same commit, so that the change of order can be seen by itself. Tested by: all checks.
- [x] 3. `Core/Changes.lua`, and the pairs about the profile, groups, integrations and the tracked list: A to E, K and O. Tested by: all checks.
- [x] 4. The Summary panel and the counts: F to J, and the marker check asks `PanelLayout` (P). Tested by: all checks.
- [x] 5. Quick Transfers: L. Tested by: all checks.
- [x] 6. AutoCategory's state: M. Tested by: all checks.
- [x] 7. The script that counts what remains (AC5), and the new file in the addon's notes for Claude. Tested by: running it, and the faults.
- [ ] 8. The try-out, run outside the game first (done). Then **stop** and report the exact commits. Author tries it: yes, once, after the review and when Tim has said yes to step 8.

## What must stay true

- Everything under "Preservation and compatibility" in the spec. Saved settings aren't touched.
- Every panel redraws when it does today, and no more often. A double redraw of today stays.
- Every panel has redrawn before `Events` decides which game events to follow.
- The AutoCategory lists that don't refresh today (#215) stay as they are.

## How signing up works

One new file, `Core/Changes.lua`, about 50 lines, before every file that uses it:

```lua
this.Changes.SignUp("Groups", function() this.RefreshGroupsEditor() end)   -- in the panel's file, below the function
this.Changes.Announce("Groups")                                            -- in the code that changes something
```

- **It uses the game's own `ZO_CallbackObject`,** and adds one thing: a name that isn't in its list of topics, or signing up without a function, stops with an error. The game's object ignores both without a word. LibTimsUtilities has nothing of the kind, and the addon uses the game's own only for the game's scenes and for LibAddonMenu.
- **Panels are told in the order in which they signed up,** which is the order of the manifest. The settings page signs up in `CreateSettingsPanel`, so it comes last, and nobody tells it anything before it exists.
- **The function is looked up when it is called,** as with a direct call today.
- **`UpdateEventRegistry` and `PanelLayout` stay direct calls,** after the announcement. That gives the fixed order without anything more. Both direct the panels, which the spec allows.

| Topic | Who signed up, in order | Announced in |
|---|---|---|
| `ProfileSettings` | progress bars, Summary panel, tracker, settings page with the editor's tabs | A |
| `Integrations` | editor (forgets its undo), tracker (forgets what it watched) | B, C |
| `Groups` | Items tab, Groups tab, AutoCategory tab | B, C, D |
| `MarkerAvailability` | Groups tab, AutoCategory tab | K |
| `TrackedList` | tracker | B, D, E, G |
| `TrackerSnapshot` | tracker, with what it has to draw | J |
| `Summary` | Summary panel | F, G, H, I, J |
| `SummaryEntries` | Summary panel (the highest number of columns) | G |
| `Transfers` | Quick Transfers, with what is in storage if that was just read | L |
| `TransferProgress` | Quick Transfers | L |
| `AutoCategoryStatus` | settings page with the editor's tabs | M |
| `AllPanelsHidden` | settings page | O |

`Groups` doesn't include the tracker, because C doesn't redraw it today. `MarkerAvailability` is a topic of its own, because K doesn't redraw the Items tab.

## Every call to a panel today, and what becomes of it

"Tabs" are the Items, Groups and AutoCategory tabs, in that order. "Settings UI" is `RefreshAutoCategoryUI`: the settings page, then the Currencies, AutoCategory, Items and Groups tabs. Each redraw happens once unless it says otherwise.

| | Where and when | Redraws today, in order | Afterwards |
|---|---|---|---|
| A | `RefreshProfileSettings` (ListsAndUndo 22): a choice on the settings page that changes the profile, in 7 places | bars, Summary, tracker, layout, events, settings UI | Ends. The settings UI comes before layout and events (D1). |
| B | `InvalidateFCOChanges` (FCOItemSaver 369): the integration goes on, off or is suspended | tracker and editor forget, tabs, tracker, events | Ends. Same order, apart from who forgets first, which has no effect. |
| C | `InvalidateTTCChanges` (TamrielTradeCentre 230): the same, or its prices change | tracker and editor forget, tabs, events | Ends. The same. |
| D | `/icclearoverrides` (Init 123) | tabs, tracker | Ends. Same order. It doesn't ask `Events` today, and still doesn't. |
| E | The item menu's entry that tracks an item (ContextMenus 96) | events, tracker | Ends. The tracker comes before events (D2). |
| F | Undo in the Currencies tab (ListsAndUndo 234) | columns, Summary, events | Ends. Summary, events (D4). |
| G | Undo in the other tabs (ListsAndUndo 310) | columns, events, tracker, and for the Groups tab Summary | Ends. Columns, tracker, Summary, events (D2). |
| H | `SetCurrencyEditorShow` (CurrencyChoices 406) | columns (only for a group), Summary, events | Ends. Summary, events (D4). |
| I | `SaveCurrencyEditorOrder` (CurrencyChoices 456) | Summary, events | Ends. Same order. |
| J | A finished scan, whole or of some slots (TrackingSnapshot 611 and 719) | tracker if it is shown, Summary if it shows groups | Ends. Same order. The conditions stay in `TrackingSnapshot`, which decides them from the settings. |
| K | `PollTrackerMarkers` (TrackingSnapshot 818): a marker of FCO ItemSaver comes or goes | Groups tab, AutoCategory tab, events | Ends. Same order. |
| L | Transfers: ChestMerging 159, 215 and 245, GroupTransfers 263, 309 and 430 | Quick Transfers at the start, after each step and at the end. 215 only updates its progress. | Ends. Same order and number. |
| M | AutoCategory: State 40 and 359, Sync 755, Windows 105, 243, 311, 322, 348 and 350 | settings UI. A retry, repair, reset or set-up does it twice. | Ends. Same number. |
| N | `RefreshProgressBarResourceDiscovery` (ProgressBarResources 165), which only `Events` calls | bars. Then `Events` redraws Summary, and the bars again. | Ends: that function only makes the list, and `Events` redraws the bars straight after it. No topic is needed, as `Events` may call panels. |
| O | `ToggleAllPanels` (Init 97), a key | layout, settings page | Ends. Same order. |
| P | `MarkerPollAllowed` (TrackingSnapshot 799) asks whether the tracker and the Summary panel are hidden | nothing | Ends. It asks `PanelLayout.IsPanelHidden(key)`, a new small function (D5). |

`panelcalls2.py` counts 65 uses of a panel's function or window by other files in 2e479ea, leaving out `Events`, `PanelLayout` and the two test tools. In the trial 12 are left. Two of those were P, so 10 remain after the build:

| What remains | Why |
|---|---|
| `Initialize` makes the panels and sets the first number of columns: 6 uses | Start-up. It doesn't tell anyone about a change. |
| `ToggleEditPanel` opens the editor (Init 86) | It is the player's key for that window. |
| `ShowAutomaticItemTransfers` (ChestMerging 230) | The exception that the spec names. |
| `ProgressBarResources` asks `IsProgressBarVisible`, twice | The same panel: that file holds the bars' own list, and only `Events` uses those answers. |

Also not ended: panels that call panels, which the spec doesn't limit, and `Core/Tests.lua` and `Core/ScanPerformance.lua`, which only read and measure. The one name that is put together while the addon runs, `this[target.refresh]()` in `EditPanelTabManager`, is the editor calling its own tabs. `Notifications` asks `ProgressBarResources` for colours: neither is a panel.

## What could go wrong, and what prevents it

| Risk | Answer |
|---|---|
| Two redraws where there was one | No change redraws a panel through two topics, apart from the double redraws of today in M and N. The tests compare the whole list of redraws. |
| A redraw before the data is complete | Each announcement stands where the first direct call stood, after the data was changed. In A the notifications' starting balances are now set before the redraws instead of between them. They only read balances, and no panel reads them. F already has that order. |
| Another order | A test holds the order for each pair. Two faults change the manifest's order, and are noticed. |
| An error in one panel | It stops the next ones and goes on to the caller, as today: the game's object doesn't catch errors. Only `integration.Fail` catches it today, and still does. In A, E and G an error while drawing now also stops `UpdateEventRegistry`, which ran first until now. That follows from the fixed order. In A, an error in the settings page or a tab of the editor now also skips `PanelLayout.OnProfileChanged`. After a switch to another list, the panels then go to their new places about 0.1 seconds later, if one is visible. After copying a profile over the one in use, they stay in their old places until the player opens or closes a window or reloads. No saved setting differs. The code stays as it is, as such an error shows itself and the real mistake would be in the tab. |
| After such an error | The game's object counts one level too many from then on. That only keeps it from clearing those who signed off, and nobody signs off. A test announces again after an error. |
| Announced while loading, or before a panel exists | `SetStatus` can do that. The settings page signs up when it is made, which replaces the "if it exists" of today. All other announcements can only happen after start-up, as today. |
| One announcement sets off another | The game's object allows it. It happens where panels already call each other today, such as the tracker asking for a scan. No sign-up announces the topic that it was called for. |
| Many changes at once | Nothing is collected or put off, and nothing was. A transfer tells Quick Transfers once for each step, as today, and a profile switch is one announcement. |
| A misspelt topic | An error at once, for both functions. |
| The marker check before a panel is registered | `StartTrackerMarkerPolling` asks it while the addon starts, when the Summary panel isn't registered with `PanelLayout` yet. So `IsPanelHidden` looks at the window itself, which exists from the start, and not at the list of registered panels. |

## Tests

**`ChangesTests.lua`** loads all files in the order of the manifest and starts the addon. Each function that draws is replaced by one that notes its name. Then the tests do what the player or the game does, and compare the whole list: what was redrawn, how often, and in which order. They run on the old and on the new code. A to K and M to O are covered there.

Two more tests go where a transfer and the AutoCategory windows are already played through:
- **"Group transfers and chest merging tell Quick Transfers about each step, and pass what was just read"** (L)
- **"AutoCategory retry, repair, reset and setup redraw the settings page and the editor as often as they should"** (M)

Added after the approval:
- The marker check runs, or doesn't, for each combination of tracker and Summary panel hidden or shown, with and without groups in the Summary panel, and also before the Summary panel is registered.
- The settings page signs up only once: one announcement gives one redraw of it. An announcement before it exists redraws neither the settings page nor any tab of the editor, as the "if it exists" of today does.

**The shared helper.** Most other tests load only some files and put their own functions in the place of redraws. `AddChanges(addon)` in `addon_source.py` gives such a test the real `Core/Changes.lua`, with the real sign-up lines of all panels, read from their files. So no list is kept twice. For older versions of the addon it does nothing. `ZO_CallbackObject` gets a small stand-in. The new tests also pass with the game's own file in its place, which isn't copied into the repo.

**One test that exists changes what it expects:** "Event listeners retain shared consumers ..." replaces `RefreshProgressBarResourceDiscovery`, so the redraw that moves from there to `Events` (N) now counts in it: 2 and 1 instead of 1 and 0. `ChangesTests.lua` proves that the real number is the same.

**Faults.** I put 64 into copies of the trial: each announcement and each sign-up taken out in turn, wrong orders, a lost argument and a lost `pcall`. All are noticed.

## The try-out in the game

A TEST addon in the Test Project, with six steps in two places. Before each step it sets up what is needed and names the exact item or group. It notes each change that it or its step makes, and undoes only those.

**By itself, as its unit tests:** InventoryCompanion's own in-game tests, and two new checks with the real panels: a change of profile settings and a marker change redraw each panel as often as the table above says. Also that the game loaded every file of the manifest, and that AutoCategory calls each of the addon's hooks once.

**AutoCategory's own saved data.** Steps 1 and 2 change it, as the code stands today:
- **Before:** for each of its seven inventory areas, AutoCategory's active profile has a list of assignments (`bags[type].rules`). It holds AutoCategory's own categories and one line for each group of the addon, marked `icOwned`, with its matching and display priority and whether it is hidden.
- **After step 1:** the addon's lines are out of all seven lists. A copy of each is beside the list, in `icAssignmentTemplates`. AutoCategory's own lines stay, with the priorities that they had.
- **After step 2:** the addon's lines are put back from those copies and the addon's own saved order.

Before step 1 the walkthrough copies, for all seven areas, every assignment and the addon's display and matching order. The copy is only for comparing, and is never written back. After step 2 it compares both, and records each difference. Step 2 only passes if there is none. The copies in `icAssignmentTemplates` aren't compared, as they may stay there. Whether everything is the same after off and on is first tried outside the game.

**Step 5** picks a small group whose items are all in the backpack and may be banked, and checks that the bank has room. If nothing fits, the step says so, and asks for nothing.

**What it undoes.** Each change is one entry in its saved variables: what it is, the value before, and the value that the try-out or its step gave it. There are four kinds: Enable, whether the tracker shows, whether all panels are hidden, and the one item that step 4 names.
- An entry is used once. The old value is written only if the setting still has the value of the entry, and the entry goes whatever happens. So nothing that Tim changed is overwritten, and nothing is written twice.
- This happens when a step starts afresh, at the end of a list, at a reload or logout, and at the next start.
- At the next start nothing is written when the entry is over an hour old, or when the item list or the addon's version is another one. The chat then names what may be left.
- At a reload, a logout, a quit or a forced quit the values go back at once, so that they are right on disk. If Tim cancels it, or the game still runs 5 seconds after a reload, the open step gets its changes again.
- Closing the step's window tells the try-out nothing. So it takes Tim's changes for the step's own only for 10 minutes after the step was opened. In step 5 these start again when the bank is first opened during the step, as the way there can take long. What he changes later stays. If he is still at the step then, Pass and Fail work as usual, and the chat names what won't be put back.
- Whenever it puts something back, the chat says what, by its name on the screen. What happened while leaving is said at the next start.

**Steps 5 and 6** remember the group that was moved, also over a reload, and the chat names it if it is still in the bank at the end.

**Before steps 1 to 3** it checks that the integration is on, set up and available, that AutoCategory itself is on, and that Tamriel Trade Centre's price view is off. Otherwise these steps say why, and ask for nothing.

The coordinator also copies the saved settings of both addons before the try-out.

| | Place | What Tim does | What it proves |
|---|---|---|---|
| 1 | Anywhere | Turn AutoCategory off under the addon's settings, which open by themselves. The backpack then opens by itself. Did the addon's groups leave it? | Turning off (step 5), M |
| 2 | The same | Turn it on again. Are the groups back in the same order? | Turning on, the order, the hooks (steps 5 and 7) |
| 3 | The same | The set-up window opens by itself. Press Cancel. Did it close, with nothing changed? | The set-up window (step 7) |
| 4 | The same | In the menu of the named item, choose Add to Tracked Items. Is it in the tracker at once? | E |
| 5 | A bank | In Quick Transfers, move the named group into the bank. Did the progress and the row follow? | L, real transfers (step 4) |
| 6 | The same | Move it back. Did the row and the tracker's count follow? | L and J |

Step 3 only cancels, as choosing would replace the order that Tim has in AutoCategory. What a choice does is covered outside the game only.

It first runs with `walkthrough outside the game`.

## Choices, as the coordinator approved them

I found nothing that a player would see differently in normal use. D1 to D4 are the places where the order or a call changes.

| ID | Choice | Why, and what a player could notice |
|---|---|---|
| D1 | In A, the settings page and the editor's tabs redraw before the layout and `Events`, instead of after both. | One topic for one change, and the spec's fixed order. Neither the page nor the tabs read positions or listeners. Nothing to notice. |
| D2 | In E and G, `Events` decides after the redraws. | The spec's fixed order. It can only mend something: after an undo in the Groups tab, `Events` now decides from the Summary panel as it was just drawn, and not as it was before. |
| D3 | In A, the starting balances for notifications are set before the redraws. | They stood between two redraws. Nothing to notice. |
| D4 | F and H no longer work out the number of columns separately. | Drawing the Summary panel begins with exactly that, from the same entries. Nothing to notice. |
| D5 | `PanelLayout` answers `MarkerPollAllowed`'s question, with one small function. | The coordinator's decision: the spec lets only `Events` and `PanelLayout` ask panels what they show. Nothing to notice. |
| D6 | The script for AC5 goes into the Tests folder as `List-PanelCalls.py`, and ends with 1 when a use isn't on its list of allowed ones. **Not in the spec.** | The proof can be repeated, and new code that breaks the rule shows up. |

## Scope check

| File | Change |
|---|---|
| `Core/Changes.lua`, the manifest | New, and one line. |
| `PanelLayout` | `IsPanelHidden`. |
| `Init`, `ContextMenus`, `FCOItemSaver`, `TamrielTradeCentre`, `ListsAndUndo`, `CurrencyChoices`, `TrackingSnapshot`, `ChestMerging`, `GroupTransfers`, `AutoCategoryState`, `AutoCategorySync`, `AutoCategoryWindows` | Announce instead of calling. |
| `ResourceProgressBars`, `CurrencyPanel`, `ItemTrackerPanel`, `ItemTransfersPanel`, `EditPanelTabManager`, the Items, Groups and AutoCategory tabs, `Settings` | One to four sign-up lines each. |
| `ProgressBarResources`, `Events` | Pair N. |
| `.github/copilot-instructions.md` in the addon | Names the new file and the rule. |
| Tests | `ChangesTests.lua`, the helper, one line in each place where a test makes its own addon table, and the one changed number. `GAME`, the stand-in for the rest of the game, moves from `Check-Loading.py` to `game_stand_ins.py`, as both use it. |

**Shared library:** nothing moves there. Only this addon would use it so far. **Saved settings:** no change.

## Acceptance criteria

| Criterion | Proof | In the trial |
|---|---|---|
| AC2 | The whole suite. Before: 629. After: 646, and those added after the approval. | 646 of 646 |
| AC3 | `Compare-Upgrade.py` and `Test-RealFileMigration.py`. Step 8 doesn't touch parts 1 to 4, so this only shows that nothing slipped in. | The 306 made-up cases and the 32 saved files give the same result. |
| AC4 | The review. `Core/Changes.lua` has one job. | Reviewed clean |
| AC5 | `List-PanelCalls.py`, before and after, with the tables above. `Count-Calls.py` as well. | 65 uses become 12, and 10 after the build. Two-way pairs: 46 become 36. |
| AC6 | The tests and faults above, then the try-out. | 17 new tests pass. On the unchanged addon they pass with today's order. |
| AC7 | `Check-Loading.py`. It reports one thing, as planned: `Core/Changes.lua` uses the global `ZO_CallbackObject`, which is new and is the game's. | As planned, 48 files |

**The trial** is all of step 8 at once, on scratch copies of 2e479ea and of the tests. The commits will be made one by one from the same changes.

**What stays unproven until the game runs it:** that the game loads the new manifest and that its callback object is there when `Core/Changes.lua` loads, the six steps above, and real announcements of gained items and currency, which step 8 doesn't touch.

## Implementation record and deviations

**Built on 1/1/27,** on 2e479ea. Each subtask is a commit of its own. The tests for it are in the development repo, with the same title.

| Subtask | Addon | Tests | The whole suite | Functions changed, missing and new |
|---|---|---|---|---|
| 1 | none | 9bcf6e9 | 650 of 650 | 0, 0 and 0 |
| 2 | 22da8f6 | 5712ed2 | 650 of 650 | 5, 0 and 0 |
| 3 | 3eed188 | 5b3702f | 651 of 651 | 8, 0 and 16 |
| 4 | 878cb1b | 7294913 | 651 of 651 | 7, 0 and 4 |
| 5 | cb568f2 | none | 651 of 651 | 7, 0 and 2 |
| 6 | 70f09d9 | c903823 | 652 of 652 | 9, 0 and 0 |
| 7 | 8840d00 (only the notes for Claude) | b04e988 | as subtask 6 | 0, 0 and 0 |

- **The suite was 629 before.** Four tests came from the review of step 7, and 19 are new in this step: the 17 of the trial and two added after the approval.
- After each of subtasks 1 to 6, `Compare-Upgrade.py` shows no difference in 306 made-up cases and 32 saved files, and `Test-RealFileMigration.py` gives the same output for 7 real files.
- `Check-Loading.py` against 2e479ea: 48 files, 216 fetched names, and the one planned problem, `ZO_CallbackObject`.
- `List-PanelCalls.py`: 65 uses in 2e479ea, and 10 now, all of them allowed.
- All 64 faults of the trial are noticed in the built code. Ten more, for what was added after the approval, are noticed in the trial, which is the same code.

**What differs from the plan:**
- Two-way pairs go from 46 to 37, and not to 36: `TrackingSnapshot` now asks `PanelLayout` (D5), which already used it. One-way pairs go from 342 to 337. The files in the knot stay 43.
- `Check-Loading.py` keeps its own two functions. Only the stand-in for the game moved.
- The game's own callback object tells those who signed up in the order of signing up, as long as nobody gives a priority. I read that in its code.

**The try-out** is the addon `TESTPanels`, in `C:\git\InventoryCompanion structure tools\step 8\try-out`. It isn't installed. `Walkthrough.lua` in the template can now show a text with names in it, and can fail a step by what the addon itself sees.

Outside the game it ran with the built addon, the installed AutoCategory 4.7.2, the game's own callback object, the real Test Project, and copies of Tim's saved settings:
- All 110 automatic tests pass, and all six steps.
- Turning the integration off and on leaves no difference in the seven lists and the addon's orders, also a second time, and also with 2e479ea.
- Six runs with something wrong on purpose, such as Enable left on, a changed priority, or Confirm instead of Cancel: the five real mistakes fail the right step, and Confirm changes nothing.
- Stopped in each step, before and after the player's action, with a reload and without any tidying up: in all 24 cases the settings are the same after the next start. Items already moved into the bank stay there.
- A failed comparison of the lists only leads to a message in the chat. The walkthrough never writes AutoCategory's lists itself.

**Mended after the first review of the try-out** (`C:\git\InventoryCompanion structure review 8 try-out.md`), which found 3 serious and 9 minor things. All 12 are dealt with:
- It used to write a copied list back, and could overwrite what Tim changed since. Now it undoes single changes, as described above.
- The stand-in for the game has real waiting times now. `run cases.py` plays 35 cases, among them playing on after a stop, a reload with Enable off, a start without TESTPanels, a start days later, a lasting difference in AutoCategory's lists, and a cancelled logout. All 35 are right. With the earlier version 32 go wrong, some only because it kept no entries.
- The run straight through, the 24 stops and the six runs with something wrong on purpose were done again. The settings are as they were, apart from the changed priority in AutoCategory, which is now left alone and reported.

**Mended after its second review** (`C:\git\InventoryCompanion structure review 8b try-out.md`), which found 1 serious and 5 minor things. All 6 are dealt with in 1.2.0:
- After a stop it went on watching for the step's action without a limit, and could undo what Tim did himself hours later. Now it stops after 10 minutes, and says what it puts back.
- `run cases.py` now has 53 cases, and all are right. 1.1.0 gets 21 of them wrong. All the other runs were done again, with the same outcome.

**Third review of the try-out, of 1.2.0** (`C:\git\InventoryCompanion structure review 8c try-out.md`): nothing serious, and four minor findings.
- If the items were moved more than 10 minutes after step 5 was opened, and Tim stopped there, nothing reminded him that they were in the bank. That is mended in 1.2.1. `run cases.py` has 57 cases now, and all are right. 1.2.0 gets three of them wrong.
- The other three stay as they are: a message about a late change that can be said twice, a few rare cases in which the chat is silent or says something that is no longer true, and the named item staying tracked when Tim changes its options after the 10 minutes.

**Review of the code of step 8, 1/1/27,** by a fresh session, of 8840d00 (`C:\git\InventoryCompanion structure review 8.md`): nothing serious, and three minor findings. The addon's code stays as it is.
- The table of risks didn't say that an error while drawing also skips `PanelLayout.OnProfileChanged`. Now it does.
- The tests missed three faults, in 2e479ea as well. Each is now noticed by one test, and only with its fault put in: "Chest merging that is cancelled or loses its chest doesn't tell Quick Transfers at its end", "Group transfers have left a move before they tell Quick Transfers about it", and "Change of currency limits makes their new list first, ...", which existed and now also notes when the list is made. The whole suite gives 654 of 654.
- `List-PanelCalls.py` missed more forms of a call than it said. It now also sees a name in square brackets or in a list, any mention of a window, the addon's table under another local name, a file that isn't a panel's and signs up, and `CALLBACK_MANAGER`. I tried 13 forms in a copy, and it sees them all. Its first lines say what it still misses. In 8840d00 it still finds 10 uses, all allowed, and in 2e479ea still 65.

**What stays unproven until the game runs it:** that the game reports a cancelled logout and a forced quit to the try-out, that the backpack opens over the settings, that the game loads the new manifest and that `ZO_CallbackObject` is there then, what the panels look like, real transfers, AutoCategory's headings in the real inventory, and real announcements of gained items and currency.
