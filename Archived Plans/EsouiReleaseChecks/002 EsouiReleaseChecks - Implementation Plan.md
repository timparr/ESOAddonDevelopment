# Release checks for what ESOUI's moderators reported: implementation plan

Status: built on 2026-12-30, and reviewed until nothing serious was left. Accepted by the author on 2026-12-30, as a quiet build.
Issue: timparr/Issues#208. Its description is the spec.
Owner: @Tim-P

## Subtasks

- [x] 1. `Release Tools/Check-EsouiRules.py` finds the six faults in an addon's released files. Tested by: `Test-EsouiRules.py`, and runs on old and current addons.
- [x] 2. `PackageRelease.ps1` has the action `Check`, and Freeze runs the same check. Freeze also refuses a review without all of the template's rows. Tested by: `Test-PackageRelease.ps1`.
- [x] 3. The template's existing rows name the faults, and `Processes/Release.md` starts with the ESOUI comments. No new rows.

## How the check works

It compiles each released Lua file with Lua 5.1 and reads which global names the code uses and sets. A name must be the
game's, the addon's own, or from an addon in `DependsOn` or `OptionalDependsOn`. The game's names come from
`C:\git\EsoUi\esoui`: the API list, and what the game's own code sets and reads. Libraries come from the installed AddOns folder.

A finding that is right as it is passes with a line in the review: ``- ESOUI check `<key>` accepted: <reason>``.

## Limits

- A name that is built while the addon runs isn't seen, nor is a function replaced inside a game table.
- An attribute counts as valid if ESO's documentation or its own files have it for any element.
- A name that a library builds while it runs is known only when it is like the library's own, or is a text (`SI_...`). Another one is reported, and needs a line in the review.
- A library file with more than 200 local variables doesn't compile here, so its names are reported although the library is listed (LibCombat, LibFilters-3.0, LibSets).
- Two listeners in the two halves of an `if` that share one later filter are reported.
- Replacing a game function through another name for `_G` isn't seen.
- A listener that gets the event through a table counts as filtered when its file uses the bag filter anywhere.
- The game source has to be as new as the game, or new functions are reported as unlisted.

## Proof, 2026-12-30

| Version | Result |
|---|---|
| Inventory Companion 1.11.0 | Finds LibCustomMenu's function, the replaced game functions, the three unfiltered listeners, `parentKey` and `inset1` to `inset4`; and the four that the current version still has |
| AutoNomNom before its fixes (cf9ce43) | Finds LibCustomMenu's function, two missing minimum versions and settings by character name |
| AutoNomNom, Flobot's Blame Game, QuestBlocker, LibTimsUtilities, current | Nothing found |
| Inventory Companion, current | Four found, all real: three names that nothing sets, and the measuring command `/ictrackperf...` listening to every bag |

## Reviews

1. 2026-12-30, by a fresh session, on a6e7fc7 and 077f0d2: two serious findings, both fixed. LibCustomMenu's function was not
   found in Inventory Companion 1.11.0, because a listed addon uses it too; and words or brackets in a message could stop the
   check. Five minor ones were fixed as well: listeners that share a variable name, more ways to replace a game function and to
   store settings by name, a clear message without lupa, and template rows that stand in the wrong section.
2. 2026-12-30, by another fresh session, on c0ced2e: one serious finding, fixed. A library that builds its own name, such as
   LibDebugLogger, passed unlisted when a listed library mentions it. The exemption behind both rounds' findings is now narrow.
   Fixed as well: attributes of key bindings that only the game's own files show. Two minor ones are accepted, under Limits.
3. 2026-12-30, by a third fresh session, on 8566d4d: nothing serious. It tried about 75 installed libraries. The names from files
   that don't compile are now under Limits.
