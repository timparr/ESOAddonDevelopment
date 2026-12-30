# ESOUI review fixes: implementation plan

Status: built, and released as 1.11.1 on 30/12/26. Accepted by the author on 30/12/26, as a quiet build.
Issue: timparr/Issues#159. Its description is the spec.
Owner: @Tim-P
Updated: 30/12/26

Built in a separate clone on `feature/esoui-review-fixes`, so that the folder the game runs stays on `main`.

## Subtasks

- [x] 1. Require LibCustomMenu 7.3.0 or newer, and add the inventory entries with `LibCustomMenu:RegisterContextMenu` in
  place of the delayed pre-hook. List FCOItemSaver as an optional addon **(not in the spec)**. Files: `InventoryCompanion.txt`,
  `Core/ContextMenus.lua`. Tested by: the offline menu tests. Author tries it: right-click in the backpack, at the bank and
  on both panels.
- [x] 2. Remove the old bank investigation: `Core/AutoCategoryInvestigation.lua`, its dialog in `Core/Settings.lua`, its
  checks in `Banking/BankTransfers.lua` and its hook in `Tracking/AutoCategoryIntegration.lua`. The `acEmptyItemLink`
  diagnostic stays. Tested by: the offline tests. Author tries it: no.
- [x] 3. Filter the two bank listeners by bag. The guild-bank withdrawal needs only the backpack. Quick Transfers needs the
  backpack, the bank, the subscriber bank and the ten house banks, with one registration for each, as `Core/Events.lua` does.
  Tested by: the offline tests, which check every filter. Author tries it: one Quick Transfer.
- [x] 4. Remove `parentKey` and `inset1` to `inset4` from the three layout files. Tested by: a search showing that no code
  reads the keys, and that the files still parse. Author tries it: sees the panels and progress bars as before.
- [x] 5. Move the tests that replace game functions out of the released addon.
  - `Core/RuleTests.lua`, `Core/AcceptanceTests.lua` and the synthetic half of `Core/Tests.lua` go to a private test addon,
    `InventoryCompanionTests`, kept in `Tests/InGame` here. It adds its checks to `/ictest` through `SetExtraTests`.
  - The three runners that need the locals of their file (`Core/DiagnosticLog.lua`, `Tracking/ItemTrackerPanel.lua`,
    `Tracking/EditPanelGroupsTab.lua`) go to `Tests/InFile`. The offline runner adds each to the end of its file.
  - `/ictest` and the Debug Key keep the read-only checks for players.
  - Tested by: the offline tests, with the same number of checks as before apart from those of subtask 2, and a search for
    replaced game functions in the released files. Author tries it: `/ictest` with the test addon on.
- [x] 6. ReadMe header, manual and changelog. The author approves the texts on the text card.

## What must stay true

- The files that are tested in the game are the files that go in the ZIP. The test addon is separate, so the runtime identity
  still covers every file released.
- No change to saved settings: `SettingsVersion` and the diagnostic schema stay as they are.
- The right-click entries keep their wording, their order and their place at the end of the menu.
- `/ictest`, the Debug Key and the saved release-suite result keep working without the test addon.
- Tests put back everything they replace.

## What already exists

- `Core/Events.lua` has the pattern for one registration and filter for each bag.
- `Templates/Walkthrough` has the pattern for a separate test addon, and for the author's try-out.

## Done differently

- The live FCO ItemSaver marker checks moved to the test addon with the rest of the acceptance tests.
- `Core/Tests.lua` shares two small helpers through the addon's table, because the moved tests check them.
- The offline runner now fails if a released file replaces a game function.

## Reviews

1. 30/12/26, `09b33608..ac98e939` with the tests at `7ad3219`: nothing serious. Fixed: `/ictest` without the test addon saved a
   release-suite result, which the release tool would have accepted; the AutoCategory fault check started too late; four leftovers.
   Accepted: a worn item no longer shows "Add to Tracked Items" when the game itself has no entry for it, such as when you are dead.
