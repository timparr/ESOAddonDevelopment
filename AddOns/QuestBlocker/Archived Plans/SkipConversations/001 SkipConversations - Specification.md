# SkipConversations: feature spec

Status: released in 1.1.0, 29 December 2026.
Issue: timparr/Issues#142 (private)
Owner: @Tim-P
Updated: 2026-12-29

## Overview / proposed changelog text

- **Skip a quest giver's conversation.** QuestBlocker remembers who gives you
  each quest. When a quest on your Auto-Refuse list comes from that person,
  their conversation is skipped, so you can press interact over and over until
  you get a quest you want. Your existing quests need picking up once more
  first. Untick **Skip conversation** beside a quest giver to talk normally to
  them.
- **Skip all dialog.** Choose **PvP only** (Cyrodiil and Imperial City),
  **All** or **None**. It starts on None.
- **Your list is grouped by quest giver.** Click a giver to hide or show their
  quests, or use **Sort by** for one A to Z list.
- **Shared or per-character settings.** The switch for sharing the list now
  covers the skip settings too, and **Copy from** copies them all.

## Scope and non-goals

- In scope: learning quest givers, skipping conversations, the grouped list,
  and making the shared or own profile cover the skip settings.
- Related issues, built with or after this one: the key held to talk normally
  (#143) and skipping books (#145).
- Out of scope: buying riding training, which isn't one of the things Tim uses
  QuestSkipper for; any change to the Current quests list.

## User experience and behavior

### Learning the giver

- When a quest is picked up in a conversation, record the name of whoever the
  player is talking to. Remember this for every quest picked up, so that a quest
  added later with **Drop Always** already has its giver.
- A quest can have several givers; keep them all. They are shared by all
  characters on the account.
- An existing entry has no giver until its next normal pickup. A quest picked up
  outside a conversation has none.
- Record the giver only for a quest that person offered or gave, not one shared
  by another player.
- Givers are still learned while QuestBlocker is disabled.

### Skipping a listed quest's giver

- Each quest giver on the Auto-Refuse list has a **Skip conversation** tick box, on
  by default, also for existing entries. The shared list and each character's own
  list have their own ticks.
- In the Quest giver order, the tick is on the giver's heading. In the Name order
  each quest has one, which changes all givers of that quest, and it shows
  unticked when any of them is unticked.
- A quest whose giver isn't known yet has its tick box greyed out. The tooltip
  says to pick the quest up once more.
- An unticked giver stays unticked when another of their quests is added to the
  list or learned, and when a quest is removed from it, even the last one.
- A giver is skipped when they give at least one quest on the selected list and
  are not unticked.
- The whole conversation is skipped. Each time choices are shown:
  1. If any choice is red (important), it stops and leaves the conversation open.
     A red goodbye counts as a red choice.
  2. Otherwise it picks a hand-in first, then a new quest, even if that choice was
     picked before.
  3. Otherwise, if the conversation offers a service, such as a shop, bank,
     stable or somewhere to travel, it leaves the conversation open so that the player can use it.
  4. Otherwise it picks ordinary talk, each choice once per conversation.
  5. When none of those remain, it goes back to the start of the conversation if
     choices there haven't been picked yet.
  6. Otherwise it leaves the conversation open if a choice of a kind it doesn't
     know is showing, and closes it if not.
- It accepts whatever quest is offered, listed or not. The conversation then
  carries on by the same rules, so that a giver with several quests gives them all
  before it closes.
- It hands in finished quests, but leaves the conversation open where the game
  would warn before a hand-in (a currency at its maximum).
- Listed quests are then dropped as now. A listed quest is still dropped when
  another quest is handed in or dropped at about the same time.
- Nothing is skipped while QuestBlocker is disabled, or while a guard is
  arresting the player.

### Skipping everyone

- **Skip all dialog** is a drop-down: PvP only, All or None (the default). PvP
  only means Cyrodiil and Imperial City.
- Where it applies, every conversation is skipped by the rules above, whether or
  not the giver is on the list.
- With None, only the givers of listed quests are skipped.
- An unticked **Skip conversation** still wins: that giver talks normally everywhere,
  and the tooltip of **Skip all dialog** says so. A giver who isn't known yet can't
  be unticked, so **Skip all dialog** skips them, and the tick box's tooltip says so.

### Shared or per character

- The existing switch becomes "Use shared settings rather than [name]'s own". It
  covers the Auto-Refuse list with its ticks, **Skip all dialog** and **Skip
  books** (#145) together.
- **Copy from** replaces all of those in one go, and its confirmation says so.
- These are the same for all characters: **Currently enabled**, the messages, the
  hold key (#143), the learned givers, the sort order, and which parts of the
  settings and which givers are open.
- A character already using its own list starts with **Skip all dialog** on None
  and **Skip books** on None.

### Expanders in the settings

- **Account-wide options**, **Messages**, **Per-character options**, **Current
  quests** and **Auto-Refuse list** are expanders. LibAddonMenu can't put one inside
  another, so **Messages** is one of its own.
- They all start open. Each stays as the player left it, also after a reload, for
  all characters.

### The Auto-Refuse list

- A **Sort by** drop-down above the list: Name or Quest giver (default).
- Name: one A to Z list, as now, plus the tick boxes.
- Quest giver: a heading for each giver, A to Z, with an arrow, the number of
  quests, and their **Skip conversation** tick. Their quests are beneath, A to Z.
  "Quest giver not known yet" comes last. A quest with several givers is shown under
  each. It is one entry, so **Remove** takes it away everywhere.
- Clicking a heading's arrow or name hides or shows its quests. They all start open,
  and each stays as the player left it, also after a reload, for all characters.

```text
v Auto-Refuse list
  Sort by  [Quest giver  v]

  v GIVER ONE (2)              [x] Skip conversation
      Quest A                                          [Remove]
      Quest C                                          [Remove]
  > GIVER TWO (2)              [ ] Skip conversation
  v QUEST GIVER NOT KNOWN YET (1)
                               (x) Skip conversation               greyed out
      Quest E                                          [Remove]
```

## Preservation and compatibility

- Existing lists load unchanged, with every tick on. `autoRefuse` stays a list of
  plain names, with the givers and ticks kept beside it, so that an older version
  can still read it.
- If QuestSkipper's **Skip dialogues** is on as well, both addons act on the same
  conversation. The ReadMe says to turn it off, or to disable QuestSkipper if its
  riding training isn't wanted.

## Acceptance criteria

Autotests cover these as far as they can, with as few checks by hand in the game
as possible.

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | Pressing interact repeatedly on a known giver accepts and drops listed quests; an unlisted quest stays in the journal. A giver with several quests gives them all in one conversation. A listed quest is dropped even if the same conversation hands one in. | Autotest, and once in the game with a person and with a notice board |
| AC2 | Unticking **Skip conversation** for a giver brings the normal conversation back, also where **Skip all dialog** applies; ticking it skips it again. In the Name order all of the giver's quests follow. The giver stays unticked when their quests are added, learned or removed. | Autotest |
| AC3 | With None, a giver with no listed quest is never skipped. PvP only skips everyone in Cyrodiil and Imperial City and nowhere else. All skips everyone everywhere. The exceptions are unticked givers, and while QuestBlocker is disabled. | Autotest, and in the game for the zones, including a Cyrodiil delve and the Imperial City sewers |
| AC4 | Red choices, a red goodbye included, are never picked, shops and other services stay usable, and a hand-in the game would warn about is left to the player. | Autotest, and a shop in the game |
| AC5 | Existing lists load unchanged with every tick on. | Autotest |
| AC6 | Both sort orders show as described, including a quest with several givers and one with none, whose tick box is greyed out. Quest giver is the default. A giver closes and opens, and stays so after a reload and on another character. | Autotest, and a look in the game |
| AC7 | Switching between shared and own settings changes the list, ticks and **Skip all dialog** together, and **Skip books** with them. Copying replaces them all and leaves the account-wide settings alone. | Autotest |
| AC8 | Nothing is skipped while QuestBlocker is disabled. | Autotest |
| AC9 | Picking up a quest from a person records them, also for a quest not on the list and while disabled. A second giver is added, and another character sees both. A quest shared by another player records nobody. | Autotest |
| AC10 | The ReadMe and changelog describe it. | Review |
| AC11 | The five parts of the settings are expanders. They start open, and each stays as the player left it after a reload and on another character. | Autotest, and a look in the game |

## Options and product decisions

Tim's decisions, 29 December 2026.

| ID | Decision | Why |
|---|---|---|
| D1 | Skipping belongs in QuestBlocker, using QuestSkipper's approach. | "I use it in conjunction with questblocker but it should be part of questblocker really." |
| D2 | A listed quest's giver is always skipped, with a setting per quest, on by default. | "so that the user can just press the interact key over and over again" |
| D3 | One unticked quest stops the skipping for its giver. Replaced by D12. | Otherwise unticking one would seem to do nothing. |
| D4 | **Skip all dialog** with PvP only, All and None. | Tim wants to stop using QuestSkipper altogether, and skips all dialog in Cyrodiil. |
| D5 | The list can be grouped by quest giver, as drawn. | Tim asked for "sort by name OR by giver\|name". |
| D6 | The skip settings follow the shared or own profile. The hold key doesn't. | "I think it unlikely that anyonne would want shift for one alt and ctrl for another" |
| D7 | Proposed by Claude and accepted: the defaults, an unticked giver winning over **Skip all dialog**, leaving services open, and stopping at hand-in warnings. | Other people's games shouldn't change on updating, and nothing should be lost unseen. |
| D8 | A quest being accepted doesn't close the conversation. It runs to its natural end. | A New Life quest giver has a branching conversation that gives several quests: "that needs to complete 'naturally' not close when the first hits the journal". |
| D9 | Added by Claude during the build: travel choices count as a service, and an arresting guard is left alone. | Skipping would otherwise send the player somewhere they didn't choose, or make them flee. |
| D10 | The tick box is called **Skip conversation**. It was built as "Skip talking". | "maybe skip conversation is better" |
| D11 | The hold key's setting is called **Hold to pause QuestBlocker**. It was built as "Hold to talk normally". | It now covers conversations, books and quests. |
| D12 | **Skip conversation** belongs to the quest giver. Unticking it on one quest unticks every listed quest of that giver, and ticking it brings them all back. This replaces D3. | "unticking should untick all of them - its a bit strange otherwise (for that giver only)" |
| D13 | **Account-wide options** and **Per-character options** are expanders as well, and each expander stays as the player left it. | "need to make more expanders. Account wide, per character, etc. ui looks good otherwise" |
| D14 | The list starts in the Quest giver order, and each giver is an expander with one **Skip conversation** tick on its heading. The tick on the heading was proposed by Claude and accepted. | "can we make quest giver the default sort, and offer an expander for each one?" |

## Feasibility notes

- Nothing has been tried in the game. This was read in the code only, with
  QuestBlocker at 5dc3961 (version 1.0.1).
- The game's conversation window takes the speaker's name from
  `GetUnitName("interact")`. Whether notice boards and other objects give a name
  is not known. The game also has a separate `INTERACTION_QUEST` kind, which
  QuestBlocker's wait for the end of a conversation doesn't cover. Check a board in
  the game as the first step of the build. If boards don't work, it goes back to
  Tim before any more is built.
- QuestSkipper 1.4.0 (author helixanon) has no licence in its files, so write our
  own code. It listens for a conversation starting and updating, a quest being
  offered and the hand-in window, and picks choices by their type.
- QuestBlocker holds a drop until the conversation ends. Skipping closes the
  conversation itself, so the quest may be added before or after the end. Either
  way it must be dropped once, and its giver still known. Today any quest leaving
  the journal cancels every waiting drop, which the rule above changes.
- The game has `IsInCyrodiil()` and `IsInImperialCity()`. Check that they hold in
  the delves and the sewers.
- The [original specification](<../../Current Plans/QuestingToolsCore/001 QuestingToolsCore - Specification.md>)
  left quest-giver filtering as a possible future extension. This is that extension.

## Independent spec review

A fresh reviewer read it on 29 December 2026 and found nothing that rules the
design out. Its nine findings are settled in the text above.
