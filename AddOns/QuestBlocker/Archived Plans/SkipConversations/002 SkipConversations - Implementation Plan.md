# SkipConversations: implementation plan

Status: released in 1.1.0, 29 December 2026. Not proved in the game: a quest book opening again after it closes.
Issue: timparr/Issues#142 (private)
Spec: [001 SkipConversations - Specification](<001 SkipConversations - Specification.md>)
Owner: @Tim-P
Updated: 2026-12-29

## Subtasks

- [x] 1. A notice board is checked in the game, with no change to any code. Tested by: a listener typed into
  chat. Author tries it: yes, pick up a quest from a board, and all the quests from the New Life quest giver.
- [x] 2. A waiting drop survives another quest being handed in or dropped. Tested by: autotests. Author tries
  it: no.
- [x] 3. The saved settings hold the ticks, **Skip all dialog**, the givers and the sort order, and **Copy
  from** copies the list, the ticks and **Skip all dialog** together. Tested by: autotests, with data from
  1.0.1. Author tries it: no.
- [x] 4. QuestBlocker learns who gives each quest. Tested by: autotests. Author tries it: no.
- [x] 5. Conversations are skipped, and the **Skip all dialog** drop-down is in the settings. Tested by:
  autotests. Author tries it: no.
- [x] 6. The Auto-Refuse list has the tick boxes, **Sort by** and the headings, and the switch and **Copy from**
  have their new wording. Tested by: autotests. Author tries it: no.
- [x] 7. The ReadMe describes it. Tested by: reading. Author tries it: no.

The changelog entry follows the final review. The coordinator runs the try-out of the finished feature.

## What must stay true

- Existing lists load unchanged, and version 1.0.1 can still read the saved settings.
- A quest is dropped only if it is on the selected list, was just picked up, and its name still matches.
- A quest is never dropped while a conversation is open. Dropping one as it reached the journal once caused an
  endless loop: the giver could offer it again at once.
- A quest already in the journal is never dropped by adding it to the list.
- Red choices, and choices that cost gold, are never picked.
- Nothing is skipped while QuestBlocker is disabled, but givers are still learned.
- An unticked giver wins over **Skip all dialog**.
- The list, its ticks and **Skip all dialog** always switch and copy together. **Skip books** (#145) joins them.
- **Currently enabled**, the messages, the givers, the sort order and which expanders are closed are never copied or
  switched.

## Not in the spec

| ID | Proposal | Why |
|---|---|---|
| N1 | Ordinary talk that has never been picked before goes first. | Each press starts a new conversation. Otherwise it would pick the same first choice every time, and never reach a quest behind the second. |
| N2 | When a branch ends, it goes back to the start of the conversation if choices there haven't been picked yet. The game offers the player the same choice. It is rule 5 in the spec's list. | A giver whose first branch has nothing left to give would otherwise close before the branch with a quest. |

## How the spec is read

- Accepting a quest never closes the conversation (D8). The game shows the remaining choices again by itself, and
  the rules carry on from there. A local log shows this for the crafting writ boards, which give several quests.
  It also means that an offer with a second page works: 75 of 480 logged offers had one, the Undaunted pledges
  among them.
- After a conversation is left open, skipping carries on if the player picks something and new choices appear,
  because the spec applies its rules each time choices are shown.
- Whether to skip is decided once, when the conversation starts. #143 relies on this.
- A quest offered without a conversation, such as a sealed writ used from the inventory, is left to the player.
- "Place the goods", as at a writ crate, is neither a hand-in nor ordinary talk. It is a kind the skipping
  doesn't know, so the conversation stays open.
- If the journal is full, no quest arrives, so the conversation stays open.

## Current implementation and prior art

Read in the code of QuestBlocker 5dc3961 and the game's interface source for API 101051.

- `HandleQuestAdded` holds a drop while `GetInteractionType()` is `INTERACTION_CONVERSATION`. `OnChatterEnd`
  makes the held drops. `OnQuestRemoved` cancels all of them, which the spec changes.
- The game takes the speaker's name from `GetUnitName("interact")`. Its conversation window covers both
  `INTERACTION_CONVERSATION` and `INTERACTION_QUEST`.
- Notice boards give a name. Another addon's records hold several Cyrodiil mission boards as quest givers, read
  with the same function when the quest was offered. A log also shows the Heist Board starting a conversation
  with one ordinary "new quest" choice. The interaction kind of a board is not recorded, so subtask 1 is still
  needed.
- The game warns before a hand-in when `WouldCurrencyExceedMax` is true for a reward. The method is on its shared
  interaction object, together with `GetRewardData` and `IsCurrencyReward`.
- `GetChatterFarewell()` says whether the goodbye is red.

| Process | Prior art | Disposition |
|---|---|---|
| Hand-in warning | The game's shared interaction object | Reuse it, so that the rule is the game's own |
| Messages | `LibTimsUtilities.UserWarning`, through `SendMessage` | Reuse |
| Tick boxes | `ZO_CheckButton`, as in InventoryCompanion's item list | Reuse the game's control |
| Skipping | QuestSkipper, which has no licence | Same approach, own code |
| Learning givers | LibQuestData reads the name when a quest is offered | Own code: it would be a large dependency for one name |

## Scope Creep Check

QuestBlocker's own files are in its repo, on the branch `feature/skip-conversations`. The game's folder stays on 1.0.1
until the try-out.

### Changed scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `main.lua` | Loads and checks the saved settings, keeps the Auto-Refuse list, copies between profiles, drops quests, sends messages and runs the hotkeys | Stores the new settings and copies them with the list, holds drops until the conversation is over, passes each new quest on so that its giver is learned | Removed: working out whether a conversation is open | Yes: that moves to the new file |

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `QuestBlocker_Settings.lua` | Builds the settings window and its two quest lists | The two drop-downs, the ticks, the headings, the wording | None | No |
| `QuestBlocker_UnitTests.lua` | Holds the in-game autotests | Tests of the new rules, on made-up data | None | No |
| `QuestBlocker.txt` | Lists the files the game loads | Lists the new file after `main.lua` | None | No |
| `ReadMe-Body.bbcode`, `ReadMe.bbcode`, `Changelog.bbcode` | Describe the addon to players | Describe this feature | None | No |
| `AddOns/QuestBlocker/Tests/QuestBlockerTests.lua`, `Run-QuestBlockerTests.py` (this repo) | Test the addon outside the game | Tests for the feature, and the new file | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `QuestBlocker_Conversations.lua` | New | Knows when a conversation starts and ends, learns who gives each quest, decides who is skipped and picks the choices. It never drops quests or saves settings itself. |

## Saved settings

The schema version stays 1. Version 1.0.1 checks only the fields it knows, so it ignores the new ones. A test
loads the new data with the 1.0.1 code to prove it.

```text
QuestBlocker_SavedVariables.Default[account]
  ["$AccountWide"]
    version = 1, enabled, messages      kept
    autoRefuse = { "Quest A" }          kept, still plain names
    talkNormally = { ["Giver One"] = true }   new: only the unticked givers; default {}
    skipAllDialog = "none"              new: "none", "pvp" or "all"
    questGivers = { ["Quest A"] = { "Giver One", "Giver Two" } }   new; default {}
    listSort = "name"                   new: "name" or "giver"
    closedSections = { messages = true }   new: only the closed expanders; default {}
  [characterId]
    version = 1, useAccountWideList     kept
    autoRefuse                          kept
    talkNormally, skipAllDialog         new, as above
```

- No migration is needed: missing fields get their defaults, so every existing entry is ticked.
- `talkNormally` held the names of quests until the try-out. Nothing of that was released, so a name that isn't a known
  giver is dropped on load.
- Adding a quest to the list or removing one leaves its giver's tick alone.
- Malformed values stop the load with a message and leave the data as it was, as now.
- The current conversation and the waiting drops are never saved.

## Implementation tasks

### Task 1: the notice board check

- Depends on: none. Spec coverage: feasibility notes.
- The listener prints the event, the interaction kind and the name at the start, the offer, the pickup and the
  end. It lasts until the interface is reloaded, and changes nothing.
- The New Life quest giver is included because the event is on now, and this records how a branching conversation
  with several quests runs.
- It also shows whether `EVENT_CHATTER_END` comes only once, after the last quest. Version 1.0.1 already waits
  for it and doesn't loop, so it almost certainly does. If it also comes between two quests, held drops wait until the interaction kind shows that the conversation is really over.
- Pass: a board prints a name, and all four events. If its kind is not the one for conversations, task 5 closes it
  by its own kind. If there is no name or no start, stop and go back to Tim.

### Task 2: drops that survive

- Depends on: 1. Spec coverage: AC1.
- Create `QuestBlocker_Conversations.lua` with `state.conversation`, set by `EVENT_CHATTER_BEGIN`,
  `EVENT_CONVERSATION_UPDATED`, `EVENT_QUEST_OFFERED` and `EVENT_QUEST_COMPLETE_DIALOG`, and cleared by
  `EVENT_CHATTER_END`.
- `HandleQuestAdded` holds the drop while a conversation is set, instead of asking for the interaction kind. This
  covers boards of either kind, and a drop is never held after the end has passed.
- `OnQuestRemoved(_, isCompleted, journalIndex)` cancels only the held drop in that slot, without an error
  message. The game's quest tracker relies on the other quests keeping their slots.
- Tests: a giver who would offer a dropped quest again gives it once per conversation, another quest handed in, another dropped, the held quest itself removed, and a quest arriving before and
  after the end.

### Task 3: saved settings and copying

- Depends on: 2. Spec coverage: AC5, AC7.
- `SelectProfile(account, character)` replaces `SelectAutoRefuseList`, and `GetSelectedAutoRefuseList` uses it.
- `ValidateProfile`, `NormalizeProfile` and both sets of defaults cover the new fields.
- One table lists the fields that switch and copy together. `CopyProfile` replaces `CopyAutoRefuseList` and goes
  through it, so #145 adds **Skip books** in one place.
- New: `SetSkipConversation(name, skip)`, `SetSkipAllDialog(mode)`, `SetListSort(sort)`.
- Tests: 1.0.1 data loads unchanged with every tick on; new data loads in 1.0.1; malformed fields are refused;
  copying replaces the set and leaves the account-wide settings alone.

### Task 4: learning givers

- Depends on: 3. Spec coverage: AC9.
- `ZO_PreHook` on `AcceptOfferedQuest` remembers the speaker, and on `AcceptSharedQuest` remembers that the quest
  is shared. The game's own window and other addons both go through these functions.
- `HandleQuestAdded` calls `LearnGiver(questName)` before it looks at the list, also while disabled. A shared quest
  records nobody. Otherwise it records whoever's offer was accepted, or the current speaker if the quest was given
  without an offer.
- Names are stored as the game gives them and compared exactly.
- Tests: a person, a board, a second giver, a quest given without an offer, a quest picked up outside a
  conversation, a shared quest, a quest arriving after the end, another character, and while disabled.

### Task 5: skipping

- Depends on: 4. Spec coverage: AC1 to AC4, AC8.
- `IsGiverSkipped(giver, profile, questGivers)` and `ShouldSkip(giver, account, character, isPvp)` hold the rules
  for who is skipped. `isPvp` is `IsInCyrodiil() or IsInImperialCity()`.
- `ChooseAction(options, farewellIsRed, picked)` holds the order of the choices, and returns a choice, "back to
  the start", "leave open" or "close". All three take plain values, so the in-game autotests can run them.
- Choice kinds: hand-in, new quest and the two kinds of ordinary talk are known. Shops, banks, stables and the
  like are listed as services. Everything else, paying a bounty included, is unknown.
- A choice at the start of the conversation counts as picked by its text, because the greeting above it can vary.
  Further in, it counts by its text and the text above it, so "Go on." on two pages is two choices.
- What was picked is remembered until `EVENT_CHATTER_END`. The game shows the choices again with
  `EVENT_CHATTER_BEGIN` after each quest, and that must not clear it.
- On an offer: `AcceptOfferedQuest()`, and nothing more. The next choices, or the end, come from the game.
- To go back to the start: `ResetChatter()`. To close: `EndInteraction(GetInteractionType())`.
- On a hand-in: `CompleteQuest()`, unless a currency would go over its maximum.
- The **Skip all dialog** drop-down goes under the per-character options.
- Tests: each rule and its order, red choices and a red goodbye, services, unknown kinds, two-page offers, a
  giver with several quests in different branches, a branch with nothing to give, the hand-in warning, each **Skip all dialog** setting, an unticked quest under All, and disabled.

### Task 6: the list and the wording

- Depends on: 5. Spec coverage: AC2, AC6, AC7.
- `BuildListRows(profile, questGivers, sort)` returns headings and quests in order. The list draws them. A row is
  either a heading, or a name with **Skip conversation** and **Remove**.
- The switch reads "Use shared settings rather than [name]'s own". The copy confirmation names the list, the ticks
  and **Skip all dialog**. Nothing mentions books yet.
- The tick's tooltip says that a giver who isn't known yet is still skipped by **Skip all dialog**.
- Tests: both orders, several givers, no giver, "(not skipped)", and a tick changed under one giver showing under
  the other.

### Task 7: the ReadMe

- Depends on: 6. Spec coverage: AC10.
- Covers the feature, picking existing quests up once more, and turning off QuestSkipper's **Skip dialogues**.

## Verification

| Spec criterion | Task | Offline and in-game autotests | Left for the coordinator's try-out |
|---|---|---|---|
| AC1 | 2, 5 | Order of events, drops, unlisted quests kept | A person and a notice board, pressing interact repeatedly |
| AC2 | 5, 6 | Unticking and ticking | None |
| AC3 | 5 | Each setting and exception | Cyrodiil, a delve there, the Imperial City and its sewers |
| AC4 | 5 | Red, services, hand-in warning | A shop |
| AC5 | 3 | 1.0.1 data | None |
| AC6 | 6 | Both orders | A look at the list |
| AC7 | 3, 6 | Switching and copying | None |
| AC8 | 5 | Disabled | None |
| AC9 | 4 | Every kind of pickup | None |
| AC10 | 7 | None | Reading |

The coordinator should also try an offer with two pages, such as an Undaunted pledge, a hand-in, and a giver of
several quests: the New Life quest giver while the event is on, or a crafting writ board. Outside the
game, tests can't prove how the game answers when an addon picks a choice, or the order in which its events arrive.

## Effect on #143 and #145

- **#143:** the key is read where `ShouldSkip` is called, once per conversation, and again in `HandleQuestAdded`.
- **#145:** **Skip books** is one more field in the table of task 3. The book itself needs its own event.

## Implementation record and deviations

### Task 1: passed, 29 December 2026

A temporary recording addon was used instead of a line typed into chat. It recorded two Cyrodiil mission boards and
three New Life quest givers, with QuestSkipper off and QuestBlocker 1.0.1 on.

- **Boards work.** They have a name, and the conversation starts as `INTERACTION_CONVERSATION` with one new-quest
  choice. While a quest is being offered, or handed in, the kind is `INTERACTION_QUEST`, for boards and people alike.
- **The end comes once,** when the conversation is really over, and never between two quests. The game shows the
  choices again at once after each quest, with `EVENT_CHATTER_BEGIN`.
- **The name can be gone when the quest arrives.** Where the last quest ends the conversation, `EVENT_QUEST_ADDED`
  comes about 1 ms before the end, with no name and no interaction kind. So the giver must be read when the offer is
  accepted, and a drop must be held by our own record of the conversation, as tasks 2 and 4 say.
- **Several quests:** one giver gave eight in one conversation, each behind the same choice text and a two-page
  offer. New-quest choices must therefore never be limited to once per conversation.
- **Slots don't move:** removing quests left the others in their slots, and a freed slot was used again. One
  conversation handed in a quest and gave another in the same slot.
- `IsInCyrodiil()` was true in Cyrodiil. Delves, the Imperial City and its sewers are still to be checked.

### Task 2: built

As planned. Until the game's folder switches to the branch, run the offline tests with
`--addon-root C:\git\QuestBlocker-skipping`.

### Tasks 3 and 4: built

From task 3 on, this is a quiet build, as Tim asked on 29 December 2026.

- The last released code is 1.0.0. The tests read it from the tag `v1.0.0`, to prove that it can still use the new
  settings. Version 1.0.1 differs only in its number.
- An accepted offer that gave no quest is forgotten when the next conversation starts.

### Tasks 5 to 7: built

- **Not in the spec:** nothing is skipped while a guard is arresting the player, because closing that conversation
  means fleeing.
- **Not in the spec:** if a quest was picked and none came or went, the next quest choice is left to the player.
  Otherwise a quest that can't be given, such as with a full journal, would be picked for ever.
- Going back to the start (rule 5) happens only where the game itself offers it. The recorded New Life quest givers
  did not. There, the next press picks the talk that was never picked.
- A choice that costs gold or pays a bounty is of an unknown kind. If there is ordinary talk beside it, that is picked
  first, and the conversation can then close without coming back to it.
- The autotests in the game cover who is skipped, the order of the choices and the list's rows.
- Not proven outside the game: the look of the list, the hand-in warning, picking choices from an addon, and the
  zones.

### Final review, round 1: 29 December 2026

A fresh reviewer found no harm to saved data, no red or paid choice picked, and no endless loop. It ran the tests and
25 deliberate breakages.

| Finding | Outcome |
|---|---|
| Travel choices count as ordinary talk | Fixed: talk with a destination is left open, like a service. Added to the spec as D9. Try a boat or cart in the game. |
| If the choices came before the quest, a giver of several quests would stop after the first | No change: the recording of task 1 shows the quest first, every time, for eight quests in a row and for a hand-in. |
| The ReadMe is wrong about choices that cost gold | Fixed |
| Several breakages passed the tests | Fixed: tests added for all but the least important |
| A conversation cut off without an end would carry over to the next person | Fixed: a different speaker starts a new one |
| An offer that comes back after failing would be accepted again and again | Fixed: the same page twice is left to the player |
| A giver missed or misplaced after a pickup that failed | Left: rare, and the next pickup puts it right or it has no effect unless the quest is listed |
| An empty giver list hides a quest in the Quest giver view | Fixed |

### Final review, round 2: 29 December 2026

A new reviewer found nothing serious, so the review is done.

| Finding | Outcome |
|---|---|
| A two-page offer that comes back was not recognised | Fixed, with tests: any page that comes back is left to the player |
| The value that marks a travel choice isn't documented | Partly settled: the recording of task 1 shows 0 for ordinary talk. A boat or cart still has to be tried in the game. |
| After a conversation is left open, the player's own pick can be followed by the conversation closing | No change: skipping carries on after the player's pick, as the accepted plan says |
| A conversation cut off without an end could hold a drop until the next one ends | Left: unlikely, and it puts itself right |
| The tooltip for an empty giver list | Fixed |

### Left for the try-out

1. A person and a notice board, pressing interact repeatedly, and a giver of several quests.
2. A hand-in with another quest in the same conversation, and an offer with two pages, such as an Undaunted pledge.
3. **Skip all dialog** in Cyrodiil, a delve there, the Imperial City and its sewers.
4. A shop with **All**, and a boat or cart with **All**: both must be left open.
5. A look at the list in both orders, and at the ticks' tooltips.
6. The in-game autotests: 6 of 6.

### The hold key, the next piece on this branch: built, 29 December 2026

A quick issue (timparr/Issues#143) with no plan of its own. Its design is in the issue. The tick box was renamed from
"Skip talking" to **Skip conversation** in a commit of its own (D10). All 75 tests pass.

A fresh reviewer found nothing serious.

| Finding | Outcome |
|---|---|
| A held conversation cut off without an end carries over if the same giver is spoken to next | Left: nothing shows that the game does this, and it puts itself right |
| The test that the giver is still learned proved nothing | Fixed |
| The drop-down's labels weren't tested against their values | Fixed |
| The tick box's label and place, and two checks that the game has the key functions, aren't tested | Left: a look in the game shows the first, and the second is trivial |

Left for the try-out:

1. Hold Shift, talk to a listed quest's giver, let go, and take the quest: it is kept. Again without Shift: it is
   skipped and dropped.
2. Start one conversation with Ctrl held and one with Alt held, each chosen in the settings first.
3. A look at the Auto-Refuse list: "Skip conversation" must fit beside **Remove**.
4. The in-game autotests are now 7 of 7.

### Skip conversation per giver, and more expanders: built, 29 December 2026

Two changes from Tim's try-out (D12 and D13 in the spec), built quietly on the branch `feature/skip-per-giver`. They
replace what tasks 3, 5 and 6 above say about a tick per quest.

- `talkNormally` keeps its place among the settings that switch and copy together, and holds givers now.
- Each row of the list knows which givers its tick is for: the one in its heading, or all of the quest's givers in the
  Name order.
- LibAddonMenu creates every expander closed and doesn't say when one is opened or closed. So QuestBlocker opens those
  that weren't left closed, and listens to clicks on the title and on the strip along the bottom.
- An unticked giver whose last quest is removed from the list is still not skipped, as Tim accepted. To tick them again,
  one of their quests has to go back on the list.
- All 87 offline tests pass.

A fresh reviewer found nothing serious, so the review is done. It ran the code against the real expander and tick box
code of LibAddonMenu and the game, and tried 45 deliberate breakages.

| Finding | Outcome |
|---|---|
| Seven breakages passed the tests, such as the giver's other rows not following a click | Fixed: tests added for all of them |
| The greyed-out tick's tooltip said that only **Skip all dialog** skips the giver, which another listed quest can do too | Fixed |
| A click on a title in the split second while the settings are first being built isn't remembered | Left: hardly possible, and harmless |

Left for the game: a look at the settings. The look, and the list's scroll bar in an expander that starts closed, can't be
proven outside it.

### An expander for each quest giver: built, 29 December 2026

Tim's wish after looking at the settings (D14 in the spec), built quietly on the branch `feature/giver-expanders`.

- The list is drawn by QuestBlocker, so a closed giver's quests are left out of its rows. LibAddonMenu isn't involved.
- `closedGivers` is an account-wide set beside `closedSections`. Quests with no known giver are under `$Unknown` in it.
- The sort order has never been released, so its new default needs no migration.
- All 87 offline tests pass.

A fresh reviewer found nothing serious, so the review is done. It compared 21,037 reused rows with fresh ones, using the
game's own tick box code, and tried 18 deliberate breakages.

| Finding | Outcome |
|---|---|
| No test noticed when a click on a heading didn't draw the list again | Fixed: test added |
| Long headings could lose their quest count | Fixed after the review: the tick moves right on a heading, where a quest has **Remove** |
| The ReadMe described the old list | Already changed, and saved by Tim |
| A saved Name order from a development build stays | No change: only Tim has one, and it is on Quest giver |

Left for the game: whether empty space is left to scroll through when many givers are closed.
