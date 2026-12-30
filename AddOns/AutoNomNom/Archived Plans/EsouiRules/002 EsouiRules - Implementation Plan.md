# AutoNomNom, what ESOUI's rules ask for: implementation plan

Status: released as 1.1.0 on 2026-12-30, after the check in the game. Plan checked by a fresh session on 2026-12-30: nothing serious; its findings are worked in.
Issue: timparr/Issues#169, with timparr/Issues#61 and timparr/Issues#4
Spec: the issues' descriptions (no separate spec)
Owner: @Tim-P
Updated: 2026-12-30
Build: quiet. Code on branch `fix/esoui-rules`, in the worktree `C:\git\AutoNomNom-fixes`. The version stays 1.1.0 (10100).

## Subtasks

- [x] 1. `mainlua - old.txt` is removed. Tested by: the offline runner checks that it is gone. Author tries it: no.
- [x] 2. The messaging and snapshot functions are no longer global (#61). Tested by: comparing the globals before and after loading. Author tries it: no.
- [x] 3. The timer has a name, a failed registration is reported, and debug mode keeps feeding (#4). Tested by: offline tests, and a case in the in-game suite. Author tries it: the in-game suite.
- [x] 4. A character's settings are stored under its ID, and nobody loses settings. Tested by: offline tests with the game's own `zo_savedvars.lua` and made-up data. Author tries it: logging in.
- [x] 5. LibCustomMenu is required and its own way of adding menu entries is used; every library has a minimum version. Tested by: offline tests and the manifest check. Author tries it: one right-click on food.
- [x] 6. Proposed texts for the ReadMe header, ReadMe body if needed, and changelog, outside the repo. Tested by: reading them against the code.

## What must stay true

- Nobody loses settings: not a character that first logs in months later, not a renamed one, and not one of two characters with the same name on the European and North American servers.
- A later login never puts old settings over newer ones.
- Going back to the version of 2026-09-30 still works, within the limits below.
- What AutoNomNom eats, when, and what it says to a player with debug mode off does not change.
- The in-game suite never uses food or changes settings.
- The manifest keeps its encoding (ISO-8859-1) and CRLF line ends.

## Decisions

| ID | Alternatives | Choice and why |
|---|---|---|
| D1 | `NewCharacterIdSettings` in the same namespace, `"Character"`: the game then moves the name entry to the ID entry by itself, once per character. Or a namespace of its own, `"CharacterById"`, with a copy made by AutoNomNom. | The copy. The game's move has two gaps. It takes the name entry away, so the second of two characters with the same name on two servers finds nothing (both servers share one settings file and account name). And with ID keys the game doesn't look for the old name of a renamed character. A new namespace also stops the game's move, which would otherwise put the kept name entry over the newer ID entry at every login. |
| D2 | Delete the name entry after copying, or keep it. | Keep it: it is what makes the second server and going back to the older version work. It costs a few lines in the settings file. |
| D3 | Raise the settings version. | No: the shape of a character's settings is the same, and the older version doesn't read the new entries. |
| D4 | In debug mode, print the four "LOOP" lines every second, or only for `/autonomnomloop`. | Only for the command, and the same for the two `AutoEat` lines about waiting a tick. The timer now also runs in debug mode, and lines every second would push everything else out of the chat. "Eating Food" shows when food was really used. |

## Saved settings

`AutoNomNom_SavedVariables`, before and after. `<new>` marks what is added; nothing is removed.

```
["Default"]
  ["@Account"]
    ["$AccountWide"]["Account"] = { version, foodBufferSeconds, ... }       unchanged
    ["Character Name"]["Character"] = { version, isAutoEatFood, foodLink }  kept, no longer read once copied
    ["8796..."]                                                             <new>, the character's ID
        ["CharacterById"] = { version, isAutoEatFood, foodLink }            <new>
        ["$LastCharacterName"] = "Character Name"                           <new>, written by the game
```

At load, before the game's constructor: if the ID has no `CharacterById` entry, copy the `Character` entry of the
character's old name if the game says it was renamed, and otherwise of its present name. If there is neither, the
defaults apply, as for any new character. An entry that isn't a table is reported in the chat and not copied.
A renamed character without an entry under its old name gets the one under its present name, as in the older version.

Limits, all accepted:

- The game tells of a rename only at the first load after it. If AutoNomNom doesn't load then, the settings under the old name are not found. The older version has the same limit. Once the settings are under the ID, renames no longer matter.
- Going back to the older version brings back the settings from before the update. What is changed there isn't carried over when the newer version comes again, which goes on with its own.
- Going back after a rename gives the defaults.
- A new character that takes a name an older character had starts with the settings kept under that name, as it already does when the older character was deleted.
- That IDs differ between the two servers isn't proven. If two were the same, those characters would share settings, as same-named ones do now.

## What already exists

- The game's `ZO_SavedVars` (see D1), `NAME_CHANGE` and `ZO_DeepTableCopy` are used. No other addon here moves from name to ID.
- The offline runner follows `AddOns/QuestBlocker/Tests/Run-QuestBlockerTests.py`.
- InventoryCompanion adds its menu entries through `LibCustomMenu:RegisterContextMenu` in the same way.

## Not in the spec

- D4, and `nn.lastLoopTime`: the time of the last timer run, so that the in-game suite can show by itself that the timer runs.
- "Eating Food" in debug mode only when food was used.
- In-game suite cases for the settings copy and the timer.

## The timer without a name

`nn.name` is nil, in the version of 2026-09-30 too, so `RegisterForUpdate` gets nil as its name.
The game's documentation says only that the name is a string and that a bool comes back. The function is native code, so what
it does with nil can't be read. In that version the food menu is hooked after this call in the same function, so if players see
"NomNom Next", the call doesn't raise an error. Unproven: whether nil counts as an empty name, and whether a second
addon that does the same would then stop one of the two timers.

## Finished when (written from the issues)

| Point | Proved by |
|---|---|
| LibCustomMenu listed as required, 7.3.0 or newer; other libraries with minimum versions | Manifest check in the runner; installed versions 19, 43 and 730 have the functions used |
| "NomNom Next" appears and works through the library | Offline test of the callback; one right-click in the game |
| Libraries with versions at the top of the description | Proposed ReadMe header |
| No general global names | Offline comparison of globals |
| Old file gone | Runner |
| AI disclosure and credits | The header already has the disclosure, and it stays. The author is asked about credits by the session that oversees the build |
| Settings by ID without loss | Offline tests with the game's code: first and second login, late login, same name on two servers, rename, new character, going back |
| Timer named, failure reported, both debug states feed | Offline tests; in-game suite case |

## Implementation record and deviations

- Offline: 19 tests pass, with the game's own `zo_savedvars.lua` and `namechange.lua`. Against the code before (cf9ce43), the tests for the faults fail, as they should.
  Run: `python AddOns/AutoNomNom/Tests/Run-AutoNomNomTests.py --addon-root <checkout>`
- Tried in the game on 2026-12-30: the menu entry, a login with real settings, and the timer, also in debug mode. All passed.
- The ReadMe body needs no change. `readme.txt` goes in the ZIP as well and mostly repeats the body; whether it goes is the author's decision.

Final review, round 1, 2026-12-30, by a fresh session on cf9ce43..40ff012: nothing serious.

- Changed: a changelog sentence about same-named characters on two servers, which isn't proven, is gone; a comment and the name of an in-game test now say what is really so.
- Left: a damaged entry under the ID still stops the addon at loading, as a damaged entry under the name did before. That belongs to timparr/Issues#62.
- For the in-game check: run the suite with debug mode on, as it then proves that the timer runs in debug mode too.

