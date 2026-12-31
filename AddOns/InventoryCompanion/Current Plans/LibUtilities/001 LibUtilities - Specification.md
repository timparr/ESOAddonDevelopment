# InventoryCompanion on LibTimsUtilities: feature specification

Status: ACCEPTED by Tim on 30/12/26, and changed in agreement with Tim on 31/12/26: direct calls, the detection, the library's other helpers, and the tracker with a gamepad. Replaces the draft of 17/12/26, whose text is in git.
Issue: timparr/Issues#2
Implementation plan: [002](<002 LibUtilities - Implementation Plan.md>), accepted on 31/12/26, and for the second part [004](<004 LibUtilities Second Part - Implementation Plan.md>)
The library's contracts: [LIB002 specification](<../../../LibTimsUtilities/Archived Plans/UtilityLibrary/001 UtilityLibrary - Specification.md>)

## What it does

InventoryCompanion uses the published LibTimsUtilities instead of its own copies of the same code.

1. **LibTimsUtilities becomes a required dependency.** Without it the game doesn't load InventoryCompanion. There is no fallback to a copy of its own. The changelog and the ESOUI description tell players.
2. **These come from the library, and InventoryCompanion's own copies are deleted:**
   - chat messages, alerts and the message capture for tests;
   - number formatting;
   - the icon picker, with its catalogue and texture bounds;
   - the overlap (`Intersects`) and `Clamp` calculations in `PanelLayout.lua`;
   - escaping "|" in names;
   - in the second part, the helpers that timparr/Issues#28 adds: the confirmation window, cleaning typed text, shortening text, comparing values, the refresh queue, matching with wildcards, moving selected entries, and snapping a panel.
   Code that nothing calls (`FormatTime`, `DebugMessage`, the large and medium alerts, by the audit's search) is deleted, not moved over.
   Every call goes straight to the library, by the names in its groups, such as `LibTimsUtilities.Messages.UserError`. InventoryCompanion registers once, in its start-up file, and `Core/Utils.lua` is deleted, with nothing left under `this.Utils`.
3. **Detecting which place is open comes from the library too,** once it has that function (timparr/Issues#28), so in the second part. `Tracking/PanelLayout.lua`, its only user, keeps the list of places that count for the tracker: bank, store, fence and inventory. With keyboard and mouse the tracker shows and hides exactly as before. With a gamepad it follows the library's answer (decided by Tim on 31/12/26): it now stays visible at the inventory, and the stable and a house preview no longer count. Until the second part the present helpers stay as they are.
4. **These stay in InventoryCompanion:**
   - the diagnostic log;
   - two windows that the library's confirmation window doesn't fit: stowing in the craft bag, which can wait in the game's queue, and the AutoCategory set-up, which has choices to tick;
   - the timing of AutoCategory actions, `TimeAction` and `TimePhase` in `AutoCategoryIntegration.lua`, and the timings in `ScanPerformance.lua` and `Tests.lua`. This departs from the draft: they also record the state at the start, the next frame and a history, which the library's timer doesn't.
5. **Saved settings don't change:** no field, format or version. The library gets a function that reads `accountWide.debugEnabled` when it is needed, and never sees the settings themselves.
6. **The four findings of the release check are mended** (the comment on timparr/Issues#203), in the second part and without a change that a player sees.

## What a player may notice, and nothing else

- With a gamepad, the item tracker stays visible at the inventory. It no longer stays visible at a stable or a house preview.
- With a gamepad, the item tracker moves to the free middle of the screen at a bank, a store, a fence and the inventory, between the item details and the comparison. It stays there while the player browses, and is back at its own place when the window closes. Where it doesn't fit, it is hidden. No saved position changes (decided by Tim on 31/12/26, after it covered the item list in the game).
- Large numbers are right, such as "1.5m" instead of "1.50m". This comes with the library's fix.
- The limit on repeated messages counts all addons that use the library together (agreed on 17/12/26).
- The icon picker keeps its title "Select Group Icon", its layout and its position over the Groups window. Escape, the cursor key and walking close it together with the Groups window, as they do now. For the two keys that needs a small change in the library (decided on 31/12/26). To be checked in the game.

## Releases

One round, decided on 30/12/26: the library is released first, with the number fix (timparr/Issues#200) and its new functions (timparr/Issues#28). Then InventoryCompanion is released, and requires that version. It is never released before that version is on ESOUI. It is built and tested against the library's branch, as 1.1.0 doesn't have the groups.
Using the functions that #28 adds is a separate part, built and reviewed after this one, before the same release.

## Finished when

| ID | Result | Proved by |
|---|---|---|
| AC1 | InventoryCompanion registers with the library before anything uses it, under the name "Inventory Companion". | Offline load-order test; loading in the game |
| AC2 | Messages, alerts, numbers and panel positions are as before, apart from what is listed above. | Offline tests; a short check in the game |
| AC3 | No copy of the code named in point 2 is left in the addon, and the manifest requires the library. | Reading the package and the manifest |
| AC4 | With a gamepad, the tracker shows at a bank, a store, a fence and the inventory, and not at a stable, a house preview or a guild bank. It stands in the free middle there, or is hidden where it doesn't fit. With keyboard and mouse nothing changes. | Offline tests; the inventory with a gamepad in the game |
| AC5 | The offline tests load the library's real source, and stop with a clear error if it is missing. | A run with it and one without |
| AC6 | Saved settings are the same before and after. | Offline comparison with made-up data; reading the diff |
| AC7 | A group icon and colour can be chosen, reset and cancelled as before, and the open and close behaviour is known. | Offline tests; a check in the game |
| AC8 | The library's other helpers give the same windows, names, matches, orders and panel positions as before. | Offline tests; a window in the game |
| AC9 | The release check no longer reports the four findings. | Running the release check; offline tests |

## Not part of this

Changing what the library's functions do, InventoryCompanion's integration with the Test Project, and splitting its big files.
