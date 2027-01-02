# Keybind Mapper: feature spec

Status: planned on 1/1/27 and 2/1/27. Nothing is built. Reviewed, and accepted by Tim on 2/1/27
Issue: timparr/Issues#5 (KEY001), in a private repo
Owner: Tim, with Claude
Updated: 2/1/27
Mock-ups, to open in a browser (their keys and addons are examples): [our window](Mock-up/index.html) and [the game's own binding screen](<Mock-up/binding screen.html>)
Implementation plan: `002 KeybindMapper - Implementation Plan.md`, written as the first step of the build

## Overview / proposed changelog text

For when your addons have used up your keyboard. *(Draft wording. Tim has not commented on it.)*

- **See your whole keyboard at once.** Keybind Mapper draws your keyboard, number pad and mouse, and colours each key:
  free, used on its own, used only with Shift, Ctrl or Alt, or both. Click a key to see what all eight combinations do.
- **Put any action on any combination.** Pick an action, click a key, and press Bind, Replace, Move here, Add or Swap.
  Undo takes back what you did.
- **Shift, Ctrl and Alt also work on the game's own binding screen.** It gets a menu of your addons, a search and filters as well, and a tick to share
  an action's keys with your other characters.
- **No more limit of 100.** The game saves only 100 changed keys. Keybind Mapper keeps its own copy of all of them, and
  puts back what the game dropped.
- **The same keys on all your characters,** except where you choose otherwise.
- **Keys for your assistants, companions, emotes and other collectibles.** Tap an assistant's key to bring them, and hold any
  assistant's key to send away whoever is out.
- **Coming from Votan's Keybinder?** One button moves everything over, and your TimCollectibles keys with it.

## Scope and non-goals

In scope: a new, standalone addon that replaces TimCollectibles. TimCollectibles stays published, with no more releases.
It is written from scratch, without code from tralce or Votan.

Out of scope:
- **Mounts:** no mount keys, no random mount and no riding with group members. Tim: "don't need any mount stuff". No houses either.
- **A separate Dismiss key.** It costs a key, and can't be found in a hurry.
- **Drawing a controller.** Controller bindings are kept and moved over, but not drawn.
- **One press that does several things.** ZOS staff are quoted on the ESO forum as saying that macros and addons that "perform multiple actions with a
  single keystroke" break the terms. So no key that runs two actions, and no single tap that brings an assistant and sends them away.
- **The mouse wheel or other keys as modifiers.** The game blocks key changes in a fight, and a second set of keys could run only this addon's own actions.
- **Sweeping along the rows to teach it a keyboard.** Built-in layouts took its place.
- **Players sending in their layouts.** Put off.

## Terms

- **Situation:** the set of keys that is active at a time: normal play, menus, pop-up boxes, housing editor, siege,
  battlegrounds, other. One key can do something different in each. Accepting and declining a notification belongs to normal play.
  Sets that addons make for themselves are in Other. Banking shares the menus' set. The keys in conversations are
  fixed by the game, so they are not shown.
- **Combination:** a key with any of Shift, Ctrl and Alt: eight for each key, the plain key included.
- **Set:** one of the game's own groups of keys (it calls them layers). Most situations are one set. Housing editor and Other each hold several. Two actions clash
  only if they are in the same set.
- **Our copy:** the bindings that this addon saves itself, apart from the game's own list.

## User experience and behavior

### 1. The window

The mock-up shows how it looks and works. Tim accepted it: "yes I think its very good". Section 2 lists what was agreed afterwards and
is not in it.

1. **One situation at a time,** chosen along the top.
2. **Shift, Ctrl and Alt** are buttons along the top that stay on. Holding the real key shows the same view for as long as it is held. Unlike in the mock-up, these
   keys on the board are ordinary keys: a click selects one and shows what it does, so that Sprint can be seen and cleared. They list only
   the combinations with the other two modifiers.
3. **How keys look:** free, used on its own, only with modifiers, or both. With no modifier on, the letters S, C and A say which
   modifiers are in use, and a dot means that the key is used in another situation. With a modifier on, a key is either free or used.
4. **Clicking a key** lists its eight combinations on the right, and below them what it does in other situations.
5. **Clicking a binding** there picks its action and makes the list at the bottom jump to it. Picking an action in the bottom list does the same the other way round.
   Each key of an action is a box that can be picked: an action can have four.
6. **With an action picked, click any key** and press a button on the right:
   - **Bind** if the action has no key yet and the combination is free, **Replace** if the combination is in use.
   - **Move here** or **Add** if the action has a key and the combination is free. Add is not offered once it has four.
   - **Swap** if the action has a key and the combination is in use: the two change places.
   Replace, Swap and Clear change only actions in the same set as the one picked. Actions of other sets on that combination are listed and left alone.
7. **Clear** shows on every binding until one is picked, and then only on that one.
8. **Undo** and **Cancel** are at the bottom, beside a line that says what to do next or what just changed. That line names an action
   that lost its key.
9. **The action finder** has a search over name, heading and internal name, a list of areas (the game, each addon's heading, collectibles) with a
   filter of its own, and "Without a key" or "All".
10. **Pressing a real key** or mouse button over the board selects it, and doesn't do its action. In a search box it types. The left button and the wheel work the window, so they are
    selected by a click on the board. Esc cancels first, then closes. Esc itself is selected by a click.
11. **Controller keys** show as boxes on their action and count towards its four. They are never removed without being named.

12. **A name never stands alone.** Authors pick names for a list with headings, so three addons may each have a "Debug Key". Wherever an action shows outside such a list, its heading goes with it:
    - on the right of the board, in small text under the name: "Debug Key", and under it "QuestBlocker";
    - in the bottom line, the clash note, tooltips and chat, in brackets: "Shift + D now does Debug Key (QuestBlocker)";
    - in the game's own binding box, where it says that a key is already bound, if the game allows it (untried).

    An action without a heading shows the addon's internal name for it instead, such as LOOTLOG_LINKTRADE. Every search looks at the heading and the internal name as well.

### 2. Agreed after the mock-up

1. **Share ticks** in both lists (section 4).
2. **The quiet note on clashes.** If Shift, Ctrl or Alt is a key of its own in the situation shown, its key shows as used. When a combination with it
   is chosen, the bottom line adds that the other action goes off as well, and what the plain key stops doing meanwhile. For example: "Sprint is on Shift, so it will go off too. While you hold
   Shift, W won't do Move Forward." It says "will", as the test showed that it always does. It never blocks anything. The exact wording is the builder's, and Tim sees it when trying the addon.
3. **Layouts.** The board picks the layout by itself, or the player chooses from a list. European and American
   layouts come first. It tells layouts apart by what the game calls the keys, and takes the characters on the keys from there too.
4. **Rename** and **Wrong key?** on any key. Rename gives it a label. With Wrong key?, the player presses the real key. If that one was
   already elsewhere on the board, the two change places.
5. **Other keys:** a row with any key that is bound or pressed and isn't on the board, such as F13 to F24. They can be renamed, so
   that a macro key can say "G6".
6. **Hiding parts of the board,** for cut-down keyboards: such as the number pad. The mouse has left, right, middle, 4, 5, both, and wheel up and down.
7. **The collectibles area** in the finder (section 6).

### 3. The game's own binding screen

1. Its binding box accepts Shift, Ctrl and Alt, from every load. There is no setting for it.
2. **The mock-up "binding screen"** shows how it looks and works. Tim accepted it: "looks very good".
3. **A menu on the left** lists Everything, The game, and each addon, with a count beside each. Clicking one filters the list to it. If it has several sections, they open underneath,
   and a click on one filters to that. The groups come from the headings that addons choose, as the game doesn't say which addon an action belongs to. A heading of the form
   "Name - Section" becomes a section of Name. At the end come "Addons under a game heading" and "No heading".
4. **A search box** above it narrows the menu, its counts and the list together. All words typed must match, in the action, the group, the section or the internal name.
5. **Three filters** beside it, which work together with the search and the menu: **Find by key** (press a key, and the list shows what is on it, with any modifiers),
   **Without a key**, and **Only this character** (what isn't shared). Find by key and Without a key switch each other off.
6. **The list** keeps the game's four key columns, made narrower, and its headings. Each row has a share tick, and the tick at the top is for all rows shown.
7. Its Bind button works past the limit of 100.
8. A change made there shows in our window and goes into our copy, and the other way round.
9. Keys that the game keeps fixed are still refused.
10. All this is for the keyboard screen. The controller's screen stays as it is.

### 4. Our copy, and sharing between characters

1. The addon keeps its own copy of every key that was set, for one character or for all. At each load, out of combat, it puts back what
   is missing, and chat says nothing about it.
2. **A new binding is shared** with all characters. "Only this character" is the exception. Sharing covers all four keys of an action, and an action
   whose keys were taken off on purpose: it stays without a key.
3. **The tick:**

   | The action on this character | Tick | A key change here | Other characters |
   |---|---|---|---|
   | Shared | ticked | changes the shared keys | follow at their next load |
   | Own version, while others share one | its own look | stays here | keep the shared keys |
   | Only here | not ticked | stays here | have no keys for it from us |

   Unticking never changes another character: they keep the shared keys. Ticking makes this character's keys the shared ones.
   "Tick or untick all" covers the rows that the filter shows.
4. **Two claims on one combination.** When a shared key and this character's own version want the same one, the character's own wins. The shared action has no key here
   for as long as that lasts, and keeps it everywhere else.
5. **First use without Votan's.** The first character's keys become the shared ones. On another character, at its first load, a key that differs from both the game's
   default and the shared one stays as its own version. A key still at the default gives way to the shared one.
6. **Changes made while our addon was off are kept.** It remembers what it last set on each character. A key that is now something else, and not the game's default,
   is the player's newer choice. One that is missing or back at its default is put back, as the game's limit does the same. An old shared key on a character that
   hasn't loaded since is not a newer choice, as it is what we left there.
7. **An addon that is off.** Its keys stay in our copy and come back with it, also after the game's "clear unused keybinds". If such a key was given to something
   else meanwhile, the newer one keeps it, and chat says so once.
8. **The game's Reset to defaults** affects only the character it is pressed on, and only the kind of keys it is for: keyboard or controller. They become that character's own version, and the shared keys stay.
9. **Undo** covers ticks as well, and everything changed in our window since it was opened. It doesn't cover the game's own screen.

### 5. Together with Votan's Keybinder

1. While Votan's is on, our window shows bindings but changes nothing, and says why. Ours also leaves the game's own binding screen
   alone, but for a button that opens our window. Votan's puts its own copy back at each load, so it would undo our changes, and there would be two search boxes and two sets of ticks.
2. The window then has a button, **Move over from Votan's**. It copies all bindings, which of them are shared, the controller bindings, and the player's
   TimCollectibles keys, which go to the same collectibles in ours. It has to run while Votan's is still on: bindings over the limit are
   gone once it is off.
   The button also shows when only TimCollectibles is on.
3. Afterwards it says what was moved, and to turn Votan's and TimCollectibles off and reload. It lists what was left behind, such as the mount keys. It changes nothing in Votan's own saved data.
4. What Votan's shared then goes to every character. For its other keys each character goes by section 4, point 5, at its first load. A character's unshared keys that the game had already dropped can't be recovered.
5. If Votan's is off and TimCollectibles is still on, the moved keys do ours, and TimCollectibles has none.
6. The readme and the ESOUI page credit Votan for the idea of sharing, and tralce. Tim approves the wording before anything is published.

### 6. Keys for collectibles

1. The finder's area lists everything that the account has unlocked and can use or wear, by kind: assistants, companions, emotes (the game's built-in ones too), mementos,
   tools, pets, costumes, hats, hair, markings, jewellery, skins, polymorphs and personalities. Left out are mounts, houses, and whatever starts a quest or uses something up: fragments, DLCs, chapters,
   account services and upgrades, furniture, outfit styles and tribute patrons. Companions that this character doesn't have are left out too.
2. Any of them can get a key, up to 100 at once for the account. Past that, the window says so. On the game's own screen only those with a key show.
   **Names** are the game's own. An assistant shows as the name with the job after it, without the game's title: "Ezabi (banker)", and likewise merchant, fence, armory and
   deconstructor, in the game's language where the game has the word. An assistant whose job the addon doesn't know, such as a new one, shows the game's full name.
3. If one is on cooldown, chat says how long is left.
4. **Assistants.** A **tap** on an assistant's key brings them, or swaps them for the one who is out. It acts when the key is let go. If they are
   out already, a tap does nothing. A **hold** on any assistant's key sends away whoever is out, as soon as the time is up, and never brings anyone. If nobody is out, chat says so. The
   hold takes half a second, with a setting.
5. **Companions.** Their keys only summon. On a character without that companion the key does nothing, and chat says why: it must not start their quest.
6. **Remembered presses.** A tap while a companion is on the way is remembered, and tried again if the game refuses it. A hold straight after a tap is
   queued: the assistant is sent away as soon as the game allows. Each keeps trying for about 6 seconds, then stops, and chat says so. The time
   that a companion takes to arrive doesn't count. If the tap is still waiting for a companion, the hold cancels the tap.
7. **Companion dead:** tap an assistant's key and then hold it, without waiting, and the companion comes back. Nothing in this looks at whether the companion is dead: "is anyone out" looks at
   assistants only.
8. **One press, one action.** Each tap or hold uses a collectible once. A retry happens only after the game refused.

### 7. Opening it, and when something can't be done

1. **The window opens** with a slash command, a key of its own, or a button on the game's own binding screen.
2. **In a fight** the game allows no changes to keys. The window still shows everything, its buttons are off, and it says why. Putting keys back waits for the end of the fight.
3. **Keys that the game doesn't let addons change** show on the board, without buttons.

## Preservation and compatibility

- Saved data is the addon's own. It touches neither Votan's nor TimCollectibles'.
- Nobody's keys are lost by installing it. Keys that were there before it stay as they are (see section 4, point 5).
- It works on every language of the game. Actions are saved by the game's own names for them, not by the text on the screen.
- Tim's published addons don't need it, and it needs none of them.

## Acceptance criteria

The checks in the game use the player's own keys and ask for no companion to die: Tim tries that in real play. In-game autotests do as much as
possible. Most of this can be checked outside the game against stand-ins for the game's functions.

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | The board shows each key's use rightly, in every situation and with every modifier. | Offline, and a look in the game |
| AC2 | Bind, Replace, Move here, Add, Swap, Clear and Undo each end with the right keys on every action concerned. | Offline and in-game autotest |
| AC3 | With Votan's off and more than 100 changed keys, the game's list is short at load and all keys are there once ours has put them back. | In-game autotest over a reload, which writes down both lists |
| AC4 | A game key moved off its default on one character has moved on another that was still at the default, and on a new one. Unticking there, changing it, and ticking again each do what the table in section 4 says. | Offline for every case; the first in the game on two characters |
| AC5 | The game's own screen accepts Shift with a key, and its ticks work. The menu, the search and the three filters together show the right rows and counts. Its Bind works past 100, the change shows in our window and survives a reload, and a fixed key is still refused. | In the game |
| AC6 | With Votan's on, nothing of ours changes a key, and the game's own screen gets only our button. Moving over gives the same keys after Votan's and TimCollectibles are off, on that character and on a second one. | Offline, then once in the game on Tim's own keys |
| AC7 | UK, US and German boards are picked and labelled rightly. Rename, Wrong key?, Other keys and hidden parts are kept after a reload. | Offline for all layouts; UK in the game |
| AC8 | A collectible can be given a key without a reload, works, and keeps it after one. The 101st is refused with a message. | In the game; the limit offline |
| AC9 | Tap, hold, tap then hold, and a tap while a companion arrives do what section 6 says, with one use for each press. | Offline with the scenarios of the test; tap and hold in the game |
| AC10 | A shared companion key does nothing on a character without that companion, and chat says why. | Offline; in the game if a character of Tim's fits |
| AC11 | Nothing of ours runs all the time in play when nothing waits, and opening the window causes no noticeable pause with several hundred actions. | In-game measurement |
| AC12 | In a fight the buttons are off with the reason, and a load during a fight puts the keys back after it. | Offline; a look in any fight |
| AC13 | Replace, Swap and Clear leave an action of another set on the same key alone. Controller keys are kept. | Offline |
| AC14 | Reset to defaults, changes made while ours was off, and an addon that was off for a while do what section 4 says, and lose no shared key on another character. | Offline |
| AC15 | Two actions with the same name from different addons can be told apart on the board, in the bottom line, in tooltips and in chat. One without a heading shows its internal name. | Offline; a look in the game |
| AC16 | The clash note names both actions, and is absent when there is no clash. | Offline |

## Options and product decisions

Decided by Tim, 1/1/27, unless it says otherwise.

| ID | Decision | Why |
|---|---|---|
| D1 | Stand alone, and share between characters itself, rather than build on Votan's. | Votan's records only changes made on the game's own screen, and puts its own copy back at each load. |
| D2 | Modifiers on the game's own screen are always on. Filtering and ticks stay there. | Tim: "I want to keep the filtering in the 'by category' view as well, and the tick boxes." |
| D3 | A clash gets a quiet note and never blocks. | It may be just what the player wants. |
| D4 | Built-in layouts, with Rename and Wrong key? for the rest. | No setting-up for most players. |
| D5 | A hold on any assistant's key sends away whoever is out. | In a trial someone yells "put that banker away whoever has it", so it must work on the key you know. |
| D6 | A hold never brings anyone, and a tap never dismisses. | An accidental dismissal is costly: the companion takes seconds to come back, and no assistant can be summoned meanwhile. |
| D7 | A hold after a tap is queued. | Tim: "you have to wait until the guy arrives, then do the hold thing, its annoying as hell". |
| D8 | No single tap that does it all for a dead companion (2/1/27, in place of the opposite on 1/1/27). | Tim: "the 1 press idea of summon, wait, unsummon is getting close to macros isn't it? [...] we should stick with the tap to summon, hold to unsummon". |
| D9 | The build tests nothing that needs a companion to die. | Tim tries that in real play. |
| D10 | The menu, the search and the filters on the game's own screen, as in the mock-up (2/1/27). | Tim wanted "a better 'filter' system than Votan", with the addons and the game in a menu on the left. |
| D11 | Assistants are named by name and job (2/1/27). | Tim: "better would be [name] [banker/deconstructor/fence..]". |
| D12 | An action's heading always shows with its name (2/1/27). | Tim: others "may assume that players are looking at a categorised list - I'm going to have a lot of 'debug key' entries". |
| D13 | Everything in sections 1 to 7 that differs from the mock-up or was added after the review (2/1/27): "your 15 look fine". | The review of the first version found gaps. |

Claude's, told to Tim, who raised nothing: shared from the start; a hold cancels a tap that waits for a companion; layouts told apart by key names; the credit to tralce.

## Feasibility notes

**Proved in the game on 1/1/27, with a test addon:**
- Addon code can set, move, take and clear keys with modifiers, out of combat and past the limit of 100.
- When the game saves, its list is cut back to 100, and which keys fall out can't be chosen.
- `KEYBINDINGS_MANAGER:SetChordingAlwaysEnabled(true)` makes the game's binding box accept Shift. It resets at each load. The name without the
  S, `KEYBINDING_MANAGER`, has no effect on the box.
- Key actions must be declared in advance, so the addon declares 100 empty ones. One can be named while playing and then bound on the game's own screen.
  `KEYBINDINGS_MANAGER:InitializeKeybindData()` and a refresh of the list make it show. The name must be given again at each load.
- `GetKeyboardLayout()` gives only the language, so it can't tell UK from US. `GetKeyName` gives the characters of the layout in use. Key numbers
  follow the Windows ones, on German too.
- An action on Shift itself goes off as soon as Shift is pressed. Shift+S then runs only its own action and not the one on S. D, with
  nothing on Shift+D, still works while Shift is held.
- A tap while a companion is on the way can be remembered. The first try may be refused as they arrive, and a later one works.
- With a dead companion in a fight, a tap and then a separate hold works: the companion comes back at full health.
- `IsCollectibleUnlocked` and `IsCollectibleUsable` are both true for a companion that the character doesn't have.
- The game drops a saved text of more than 2000 characters.

**Not proved:**
- The queued hold has passed only outside the game.
- Whether the terms allow the queued hold and the remembered press. Each is still one press for one action. The quote is from forum posts of 2016 to 2020, and the
  current terms could not be opened.
- Telling layouts apart by key names was seen for UK and German only.
- `GetCollectibleBlockReason` has a reason `COLLECTIBLE_USAGE_BLOCK_REASON_COMPANION_INTRO_QUEST`, which may tell which companions a character doesn't have.
  The game itself uses `GetCollectibleAssociatedQuestState` for its "Accept quest" label, which is a better candidate. Both untried.

**The game doesn't say which addon an action belongs to.** It gives only the headings that addons choose. In Tim's addons about 85% of the actions have a heading that names the addon. The mock-up took the
names from files, which an addon can't read.

**The game has no function that gives an assistant's job.** Its text may say it (`GetCollectibleDescription`), so the addon needs a short list by collectible number. Check it against the game's text in the build. The jobs
of Siluruz and Cammio were not found.

**From the game's code, 12.1.6, untested:** `BindKeyToAction` and `UnbindKeyFromAction` are protected, so they go through `CallSecureProtected`. The limit counts keys that differ
from the game's defaults, and a default key that was taken off counts too.

**How to make the built-in layouts:** Windows gives every key's place for a layout without switching to it: `LoadKeyboardLayout` with flag 0x80,
`MapVirtualKeyExW` from scan code to key (type 3) and from key to character (type 2), then `UnloadKeyboardLayout`.

## Before building

Check that the game's version hasn't changed the binding screen since 12.1.6, and that Votan's Keybinder still saves its keys the same way. If
something here no longer fits, it goes back to Tim.
