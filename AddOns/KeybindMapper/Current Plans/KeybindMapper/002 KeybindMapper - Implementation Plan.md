# Keybind Mapper: implementation plan

Status: being built. Written on 2/1/27, and checked the same day by a fresh session: 19 findings, all dealt with below
Issue: timparr/Issues#5 (KEY001), in a private repo
Spec: [001 KeybindMapper - Specification.md](<001 KeybindMapper - Specification.md>)
Owner: Tim, with Claude
Updated: 2/1/27

Quiet build. The addon's folder is `KeybindMapper` in the game's `AddOns` folder, a new local git repo on `main`, without a remote.
Its offline tests are in `AddOns/KeybindMapper/Tests` of this repo.

## To prove in the game

Nothing here stops the build: each has a safe answer until it is known. They are gathered in one read-only look (subtask 11), which the addon
does by itself at its first load while Votan's Keybinder is still on, and which changes no key.

| ID | Question | Until then |
|---|---|---|
| G1 | What `GetActionBindingInfo` and `GetActionDefaultBindingInfo` return for an action with `inheritsBindFrom` that isn't hidden (`PREVIEW_NEXT_VARIATION`, `BATTLEGROUND_RECAP_LEAVE`). | The keys of an action are read again just before they are written, and nothing is written if they are already right. |
| G2 | The jobs of Siluruz and Cammio, and the rest of the job list, against `GetCollectibleDescription`. | They show the game's full name. |
| G3 | Which of the game's strings hold the words banker, merchant, fence, armory and deconstructor. | English words. |
| G4 | What `GetCollectibleAssociatedQuestState` gives for a companion that the character doesn't have. The game's own tooltip (`collectionstooltips.lua`) relies on it. | As the tooltip does: `INACTIVE` or `ACCEPTED` means not theirs. |
| G5 | Whether Reset to defaults fires `EVENT_KEYBINDINGS_LOADED` or one event for each key. | Both are handled the same way: see Sync. |
| G6 | Whether `EVENT_KEYBINDINGS_LOADED` always comes before `EVENT_PLAYER_ACTIVATED`. | The load rules run again whenever it comes without a reset. |

## Subtasks

- [x] 1. Repo, `Keys.lua`, `Actions.lua`, `Bindings.xml`, and the stand-in for the game. Tested by: offline. Author tries it: no.
- [x] 2. `Store.lua`: the rules for shared and own keys, and every change to them. Tested by: offline, AC2, AC4, AC13. Author tries it: no.
- [x] 3. `Sync.lua` and saved data: load, put back, notice changes, fights, resets. Tested by: offline, AC3, AC12, AC14. Author tries it: no.
- [x] 4. `Catalogue.lua` and `Slots.lua`: the list of collectibles, their names, and the 100 actions. Tested by: offline, AC8. Author tries it: no.
- [x] 5. `Import.lua`: moving over from Votan's and TimCollectibles. Tested by: offline, with invented keys, AC6. Author tries it: no.
- [x] 6. `Use.lua`: tap, hold and the queue. Tested by: offline, with the scenarios of the test addon, AC9, AC10. Author tries it: no.
- [x] 7. `Layouts.lua`, `Board.lua` and the tool that makes it. Tested by: offline for every layout, AC7. Author tries it: no.
- [x] 8. The window: situations, modifiers, board, right side, buttons, bottom line, Undo. Tested by: offline, and a picture drawn from the controls. AC1, AC2, AC15, AC16. Author tries it: no.
- [x] 9. The finder, Rename, Wrong key?, Other keys, hidden parts and settings. Tested by: as 8. Author tries it: no.
- [x] 10. The game's own binding screen. Tested by: offline against the game's own Lua files, AC5. Author tries it: no.
- [ ] 11. In-game autotests, the read-only look, the readme with the credits, and the manifest. Tested by: offline. Author tries it: one `/reloadui`, so that the look runs. With Votan's on, the autotests that set keys say that they have to wait.
- [ ] 12. The autotests that set TEST keys (AC2, AC3), once Votan's is off, and the try-out in the Test Project, after the final review. Author tries it: yes, with Tim's own keys, after one copy of `SavedVariables/VotansKeybinder.lua`.

**The manifest comes last (subtask 11).** Until then it is named `KeybindMapper.manifest.txt`, which the game ignores, so that a half-built addon can't
load when Tim reloads for something else.

## What must stay true

| Rule | How it is kept |
|---|---|
| While Votan's is on, ours changes no key. | One function, `Sync.WhyReadOnly()`, is asked by the only two functions that write keys, and it looks at `VOTANS_KEYBINDER` itself. An offline test makes every write raise an error while it is on. |
| Nobody's keys are lost by installing it. | The first load only records. While Votan's is on, nothing is even recorded, so that it can't use up a first load. |
| One press, one action. | `UseCollectible` is called in one place. A test counts the uses for each press. |
| Unticking never changes another character. | It writes only to this character's own keys. |
| Changes stay in the same set. | `Store` compares only actions with the same layer. |
| A name never stands alone. | One function, `Actions.FullName`, makes the text for the bottom line, tooltips and chat. |
| Hidden actions are left alone. | They are not read into our copy. Most of the 355 keys that Votan's doesn't share belong to them: they follow another action, or an addon sets them. |
| Nothing private in either repo. | Tests use invented keys. |

## Saved data

New, so there is no migration. `KeybindMapper_SavedVariables`, account-wide, through `ZO_SavedVars`, version 1. Keys and names are examples:

```
shared       = { ["MOVE_FORWARD"] = { keys = "54,,,", at = 1798840077 } }
characters   = { ["<character id>"] = {
                   own  = { ["TOGGLE_MAP"] = { keys = "S44,,,", at = ... } },
                   left = { ["MOVE_FORWARD"] = "54,,," },           -- what we last left in the game, where it isn't the default
                   met  = { ["MOVE_FORWARD"] = true } } }           -- which actions this character has had since ours came
fromVotans   = { ["MOVE_FORWARD"] = true }                          -- shared by Votan's at the move
collectibles = { [1] = "c6376", [2] = "e182" }                      -- action number to collectible or emote
settings     = { layout = "auto", names = { [90] = "G6" }, places = { uk = { ["Q"] = 32 } }, hidden = { numpad = true }, seen = { [88] = true }, holdMs = 500 }
started, importedAt
```

- **Four keys as one text:** the modifiers C, A, S and M (Command) and then the key's number, with commas between. Two sets of keys are equal
  when the texts are.
- **`at`** is when it was last set. It decides only between two claims of equal rank, such as an addon that was off while its key went to another action.
- **An entry is never changed, only replaced.** So Undo can keep a shallow copy.
- **An action's id** is the game's name for it. Where a name is used again in another set, the later ones get `#2`, `#3`. Actions without a name are left alone.
- **Read at the boundary:** entries of the wrong form are moved to `unreadable`, and chat says so once.
- `KeybindMapper_Diagnostics` holds only the results of the tests and of the look in subtask 11.

## The rules for keys

All of it is in `Store.lua`, which knows nothing of the game. It gets the list of actions (id, set, default keys) and the saved data.

- **`Resolve(character)`** returns the keys that every action should have. Claims rank: this character's own, then shared, then the game's default. Among equals
  the later `at` wins, and then the action that comes first in the game's list. The loser has no key there, but its entry keeps it. So a shared key that gives way to an own one comes back by itself.
- **Every change** edits the entries, then `Resolve` runs, and `Sync` writes only the differences. There is no second way to change a key.
- **`Assign(action, slot, combination)`** writes to the own entry if the action has one, and otherwise to the shared one. It takes the combination out of the
  other actions in the same set of the same rank, and out of own entries on this character. An action at its default counts as shared, so it gets an entry without that key.
  When an own action takes a shared action's key, the shared entry stays as it is.
- **Swap between an own and a shared action:** the shared one gets its own version here, and the shared keys stay. Otherwise the other characters would lose a key. The bottom line says so.
- **`Untick`** copies the keys that the action really has here, and not the shared entry, so it can't take a key from another action.
- **Each change** returns which actions lost a key, here or on the other characters, for the bottom line. What it says is free or used comes from `Resolve` afterwards.
- **`Undo`** puts back the tables of before, the list of collectibles included. A change made on the game's own screen clears the list, as Undo doesn't cover it.

**`Sync.lua`:**

- **At the first `EVENT_PLAYER_ACTIVATED`,** out of combat. In combat it waits for `EVENT_PLAYER_COMBAT_STATE`.
  - First character ever: every key that isn't the default becomes shared. Nothing is written.
  - An action that this character meets for the first time, at its first load or when an addon is switched on later: if it differs from both the default and the shared
    keys, it becomes its own version. If Votan's shared it, it takes the shared keys instead (spec, section 5, point 4).
  - Otherwise, for each of the four keys: what is neither the default, nor in `left`, nor what it should be, is the player's newer choice, and is recorded as a change made here.
    Everything else is put back.
- **`EVENT_KEYBINDINGS_LOADED`** without a reset runs the same rules again.
- **Writing:** first all keys that have to go, then those to set, by `CallSecureProtected`. Then the game is read again, and `left` is what is really there.
  What the game refused is tried at the next load or end of a fight, and is never mistaken for a change by the player.
- **Noticing changes:** the events for a key only ask for one look, a frame later. It compares the game with the last look. A key that an action lost
  because another one got it counts as part of that change, and not as a Clear.
- **Reset to defaults:** `ResetKeyboardBindsToDefault` and `ResetGamepadBindsToDefault` are hooked, to say that the next look is a reset. What then differs
  from `Resolve` becomes this character's own version, repeated until nothing differs, as one own version can set free a key that another had.
- **An addon that is off** isn't in the game's list, so its entries are not looked at, `left` included. When it is back, `Resolve` decides by `at`. If it lost to
  an action of the same rank, its entry gives the key up, and chat says so, which is why that happens once. If it lost to an own version, it keeps the key elsewhere.

## The other parts

- **Import** reads `VOTANS_KEYBINDER.account.Keybindings` in memory (layout of version 1.4.6, checked on 2/1/27) and never writes to it. Shared entries become ours, also those of addons that
  are off. This character's other changed keys become its own. TimCollectibles' actions are matched by `timCollectibles.collectibles`, and their own entries become empty.
  Two entries of Votan's for one combination are settled by what the game has now.
  A character that loads later with keys still on TimCollectibles' actions has them moved as well.
- **Slots:** `KEYBINDMAPPER_COLLECTIBLE_1` to `_100` in the general set. A slot is taken at the first key and freed when no character has a key on it. Names are given at each load,
  before the game builds its list, and then by `InitializeKeybindData` and a refresh.
- **Use:** the queue of `TESTKeybindMapper/Play.lua`, without the part for a dead companion. Its 100 ms timer runs only while something waits.
- **Layouts:** `Tools/make_layouts.py` asks Windows for each layout, as the spec says, and writes a table of positions to the game's key constants. The addon picks the layout whose
  characters fit `GetKeyName` best. Shapes: ISO, and ANSI for the US ones.
- **The window** is a scene of its own, so that the cursor and closing work as in the game's menus. Controls are made in Lua, which lets the offline test draw them. The modifiers are read
  by `IsShiftKeyDown` and the like while the window is open, as a key released outside the window sends nothing.
- **The game's screen:** the instance `KEYBOARD_KEYBINDING_MANAGER.list` gets its own `BuildMasterList` and row set-up. After `UpdateCurrentKeyLabel` and `SetupDialog`, the Bind and Unbind buttons and both
  warnings are written again: without the limit, and with the heading behind the name. Bind stays off for fixed keys. Chording is switched on only while this screen shows, as the controller's box would take it too. With Votan's on, only the button is added.

- **Hidden actions** aren't managed. If one alone holds a combination, the window shows it with its internal name and without buttons, so that the key doesn't look free.

## What already exists

| Need | Found | Use |
|---|---|---|
| Queue for tap and hold | `TESTKeybindMapper/Play.lua`, on this PC | Reused |
| Reading, binding and clearing keys | `TESTKeybindMapper/Bindings.lua`, Tim's own | Reused in part |
| Stand-in for the game | `game.lua` beside it | Starting point for the tests |
| Helpers in LibTimsUtilities (refresh queue, dialogs) | The library | Not used: the spec says that it needs none of Tim's addons |
| Votan's Keybinder and tralce's Collectibles | Installed | Read for the data only. No code is taken |

## Not in the spec

Tim can turn any of these down at the try-out.

1. The settings (layout, hidden parts, length of the hold) are a panel in the window, behind a Settings button, so that no settings library is needed.
2. The slash commands are `/keybindmapper` and `/kbmap`.
3. A Debug Key that runs the in-game tests, as in the other addons.
4. The bottom line also says when an action loses a key on the other characters.
5. In a swap with an action that only this character has changed, the other action gets its own version here too.
6. The addon's own texts are in English only. Actions, keys and collectibles are in the game's language.

## Verification

| Criterion | Subtask | Test | Result |
|---|---|---|---|
| AC1, AC15, AC16 | 8 | Offline on invented actions, and a picture | |
| AC2 | 2, 8, 12 | Offline, then an in-game autotest on free keys that are labelled TEST | |
| AC3 | 3, 12 | Offline with a game that keeps 100. In the game over a reload, once Votan's is off | |
| AC4 | 2, 3 | Offline, every case of the table. First case in the game on two characters | |
| AC5 | 10 | Offline, with the game's own `keybindings.lua` loaded. Then in the game | |
| AC6 | 5, 12 | Offline, then once on Tim's own keys | |
| AC7 | 7, 9 | Offline. UK in the game | |
| AC8 | 4, 12 | Offline for the 101st, and in the game | |
| AC9, AC10 | 6, 12 | Offline. Tap and hold in the game | |
| AC11 | 11 | Time measured in the game: the window opens in under 100 ms. Offline: no timer is left when nothing waits | |
| AC12, AC13, AC14 | 2, 3 | Offline | |

The offline tests can't show how the window looks in the game, or that the game accepts a write.

## Review rounds

- **Plan, 2/1/27.** A fresh session found 19 points. Seven could have changed keys on other characters or taken them back later: an addon that returns, characters that load after the move from
  Votan's, loads while Votan's is on, a swap between own and shared, a default key that was replaced, Untick, and a reset. All are in the rules above, and each gets a test. Nothing was turned down.

## Implementation record and deviations

- **Subtasks 1 to 6, 2/1/27.** 31 offline tests pass. Breaking the key rules on purpose in 14 places made the tests fail for 12; the other two got a test each. They prove nothing about the game itself.
- The names in the tests and all keys in them are invented. Importing from Votan's is tested against its layout of 1.4.6, as read from its code.
- **Subtask 7:** all 29 layouts are told apart by the characters that the game gives for the keys. US International was left out, as its board is the same as US. Keys moved with "Wrong key?" are kept for each layout, as a place means another key on another layout.
- **Subtasks 8 and 9:** built together, as they draw in one window. `Window/Editor.lua` holds what is chosen and every change, and draws nothing. `Usage.lua` says what each key does, and the other files in `Window` draw.
  `Tools/draw_window.py` draws the window as a picture outside the game. `Tests/controls.lua` refuses functions that the game's documentation doesn't name for a kind of control. The tests found one crash, with Votan's on.
- Settings and what the move did show on the right, in place of the key. The window has a Close button, which the mock-up didn't have.
- A hidden action that alone holds a combination is named there, without buttons. So is a fixed key.
- **Subtask 10:** tested with the game's own `keybindings_manager.lua` and `keybindings.lua` running in the offline tests. Bind and Unbind in the game's box go through `CallSecureProtected`, as the test in the game proved that way.
  The game's line "x of 100 keys saved" is hidden, as the limit no longer holds. While the screen waits for a key to find, `KeybindMapper_KeyCatcher` lies over it.
- **Subtask 11, written but not yet run in the game:** `Tests/Tests.lua` in the addon is on the Debug Key, and has to wait until Votan's is off. `Tests/Look.lua` is the one look, runs by itself at the first load with Votan's on, and goes before the release.
  G5 (what Reset fires) isn't in it, as a Reset would change keys. The manifest still has the name that the game ignores.
