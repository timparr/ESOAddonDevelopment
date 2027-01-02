# World markers: implementation plan

Status: draft. The way of drawing isn't settled (Q1), so the plan is neither checked nor accepted, and nothing may be built from it
Issue: timparr/Issues#277
Spec: [001 WorldMarkers - Specification](<001 WorldMarkers - Specification.md>)
Owner: @Tim-P
Updated: 2 January 2027

Code: the clone `C:/git/LibTimsUtilities-markers`, branch `feature/world-markers`, from `origin/main` 344a5e2.
Tests and documents: this repo, on the branch it is on.

## Open questions

| ID | Question | What is needed to resolve it |
|---|---|---|
| Q1 | Which way of drawing keeps at least 90% of the frame rate with 600 dots (AC6)? | **Investigation:** a control in the world for each dot fails. Measured on 2 January 2027 in Blackwood: about 119 frames a second without dots, 37 with one texture for each dot and 40 with a texture in a control. The script took only 0.35 ms of the 17 ms that each frame got longer. The second measurement compares turning with drawing, 3D render spaces, and all dots in one `TextureComposite` control in front of the camera. D1, D4, task 1 and the controls it describes change with the answer. |
| Q2 | Do 30 place markers with text (#26) cost little enough as controls of their own? | **Investigation:** the same measurement. |

## Subtasks

- [ ] 0. 600 dots measured in the game. Tested by: a temporary addon. Author tries it: yes, 35 seconds of standing still.
- [ ] 1. Sets and markers, drawn in the world. Tested by: offline tests. Author tries it: in task 4.
- [ ] 2. Map pins. Tested by: offline tests. Author tries it: in task 4.
- [ ] 3. Tests in the game: a unit test in the library, and a temporary walkthrough with the speed test of the real library.
      Tested by: offline, against the Test Project's real code. Author tries it: in task 4.
- [ ] 4. One round in the game, and what it shows put right. Author tries it: about five steps, in one house and at a bank.
- [ ] 5. Changelog and ReadMe of the library. Tested by: reading. Author tries it: no.

## What must stay true

| Rule | How the plan keeps it |
|---|---|
| The library knows nothing about houses, chests or paths. | A marker has a position, a look, a colour and two texts. No other word occurs in the code, and an offline test searches the new files for "house", "chest" and "path". The names of the housing editor's scenes are the one exception. |
| With no marker in any set it does nothing. | The updates, the scene fragment and the pin type are switched on with the first marker that can show, and off with the last. See "Switching on and off". |
| The existing functions and saved data don't change. | Only new files. The existing files that change are the manifest and the unit tests. Nothing is saved. |
| The old names in `OldNames.lua` keep working. | The file isn't touched, and new functions get no old name. |
| LibMapPins is optional. | `## OptionalDependsOn`, and one check for it in `MapPins`. Tested with and without it. |
| No code comes from More Markers. | Written from the game's documentation, and its code isn't opened. |
| The game's folder isn't touched. | Everything is in the clone. The coordinator installs. |

## Scope Creep Check

### No change in scope

| File | Existing responsibilities | Planned changes | Responsibilities added or removed | Changed scope |
|---|---|---|---|---|
| `LibTimsUtilities-markers/LibTimsUtilities.txt` | Manifest | Two new files after `RefreshQueue.lua`, and `## OptionalDependsOn: LibMapPins-1.0` | None | No |
| `LibTimsUtilities-markers/LibTimsUtilities_UnitTests.lua` | The library's tests in the game | One more test | None | No |
| `LibTimsUtilities-markers/Project/Publishing/Source Documents/Changelog.bbcode` | Changelog | One line under `[current version]` | None | No |
| `LibTimsUtilities-markers/Project/Publishing/Source Documents/ReadMe-Body.bbcode` | Listing text | One line in the list for addon authors | None | No |
| [AddOns/LibTimsUtilities/Tests/Run-LibraryTests.py](<../../Tests/Run-LibraryTests.py>) | Offline test runner | The expected manifest, and the new suite | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `LibTimsUtilities-markers/WorldMarkers.lua` | New | Sets, markers and drawing them in the world |
| `LibTimsUtilities-markers/WorldMarkerPins.lua` | New | The same markers as pins on the map, through LibMapPins |
| [AddOns/LibTimsUtilities/Tests/WorldMarkerTests.lua](<../../Tests/WorldMarkerTests.lua>) | New | Offline tests |
| `AddOns/LibTimsUtilities/Tests/TESTWorldMarkers/` | New, from `Templates/Walkthrough` | The temporary try-out addon |

`Run-LibraryTests.py --addon-root C:/git/LibTimsUtilities-markers` tests the clone. Without that option the runner tests the
game's folder. The runner compares the manifest with a fixed list, so after task 1 it reports the released version in the
game's folder as unexpected until the new version is installed there. That is meant: both belong together.

### Shared-library reuse and extraction assessment

| Method/process | Existing library API or addon prior art | Disposition | Rationale / follow-up |
|---|---|---|---|
| Drawing | `TESTMarkers` proved the way | New library code | The test code is throwaway. How growth is measured from the camera is reused as an idea. |
| Combining refreshes | `lib.CreateRefreshQueue` | Not used | A change is marked and drawn on the next frame, and a pin is changed on its own. |
| Pins | LibMapPins | Used | Named by the spec |
| Speed test | `C:/git/World marker speed test` | Stays in the temporary addon | It switches the player's video settings, which a released library shouldn't do. |

## The functions

All in `LibTimsUtilities.WorldMarkers`. This is what InventoryCompanion (#26) uses. Every field has to be given. One that can
be nothing is marked, and a wrong or unknown field raises an error.

```lua
local WorldMarkers = LibTimsUtilities.WorldMarkers

local set = WorldMarkers.CreateSet({   -- shown from the start
    visibleUpTo = 200,      -- metres from the player
    startFadingAt = 5,      -- metres from the player; not smaller than visibleUpTo means no fading
    showTextWithin = 20,    -- metres from the player
    growth = 50,            -- 0 to 100 percent
    textSize = 100,         -- percent, for the first line
    detailSize = 100,       -- percent, for the second line
    showPins = true,
    minMapShare = 0.01,     -- pins only where 10 m is at least this share of the map; 0 for every map
})
set.ChangeOptions({ textSize = 150 })   -- only the ones that change
set.Show()  set.Hide()  set.Remove()

local marker = set.AddMarker({
    look = WorldMarkers.Looks.Place,    -- or Looks.Dot, which can't have text
    x = x, y = y, z = z,                -- as GetUnitRawWorldPosition gives them, in cm
    color = { 1, 0.75, 0 },
    text = "Maps",                      -- may be nil
    detail = "3 deposits",              -- may be nil
    hasPriority = true,
})
marker.Move(x, y, z)
marker.SetColor({ 0.5, 0.5, 0.5 })
marker.SetText("Maps", nil)
marker.SetPriority(false)
marker.Remove()

WorldMarkers.ArePinsPossible()          -- true with LibMapPins
```

- `Hide` keeps the markers, and `Show` brings them back. A removed set or marker raises an error when it is used again.
- As `text` and `detail` may be nil, the check for forgotten fields can't find them missing. All others are required.
- 100% text size is the size that Tim settled on: a label scale of 0.765 for the first line and 0.6 for the second, with the
  font `$(GAMEPAD_BOLD_FONT)|$(GP_42)|thick-outline` at 100 units to the metre.
- A diamond is 0.28 m and a dot 0.2 m, as in the try-out.

## Technical options and decisions

| ID | Alternatives and trade-offs | Choice and why |
|---|---|---|
| D1 | One update for facing and one for distances, or a single one | One, every frame. It checks the distances when 200 ms have passed or something has changed, and then turns the markers. So a change shows on the next frame, and a new marker is never drawn unturned. |
| D2 | Growth with the distance check, as in the try-out, or every frame | Every frame, for place markers that are on the screen. Between two checks a marker at 100% would grow as the player approaches and then jump back, which AC3 forbids. Dots don't grow and don't pay for this. |
| D3 | Listen for the player changing zone, or look at the zone with each distance check | Look: `GetUnitRawWorldPosition` returns the zone with the position, so it costs nothing and needs no listener. |
| D4 | Place a marker once, or again when the game's drawing origin moves | Again when it moves: a marker that was kept while the player was elsewhere has to be right when they come back. The check is one call every 200 ms. |
| D5 | Refresh all pins after each change, or only the pin that changed | Only the one that changed. All of them only when a set is shown, hidden, removed or given other options. |
| D6 | Pins of a marker whose zone the player has left | They go too, as the spec says that the library stops drawing the marker. For #26 it makes no difference, as InventoryCompanion removes its markers on arrival. |
| D7 | Switch the pin type off with `LibMapPins:SetEnabled`, or with the game's own function | The game's own, `ZO_WorldMap_GetPinManager():SetCustomPinEnabled`. LibMapPins does nothing while the map of Tamriel is open. |
| D8 | Priority for pins too | Yes, with the pin's level: a marker with priority is then in front on the map as well. **Not in the spec.** |
| D9 | The size of pins | 24 for both looks, as in the try-out, because the game takes one size for each kind of pin. Hundreds of dots as pins may want smaller ones: that is for PathMarker (#276) to ask for. |

## SavedVariables changes and migration

None. Settings belong to the addon that uses the library.

## Data and failure contracts

- Calls from addons are checked on entry, and raise an error at the caller's line.
- Behind that, nothing is guarded: an error shows where it is.
- From the game: a position outside the map, or one the game can't place, gives no pin.

## Implementation tasks

### Task 0: 600 dots measured

- Spec coverage: AC6.
- `C:/git/World marker speed test/TESTMarkerSpeed`, outside the repos. It measures none, light dots, none, nested dots, none, for
  5 seconds each, with the frame limit and vertical sync off, and puts both back. The dots turn on every frame and their
  distances are checked every 200 ms, as in this plan.
- If neither way reaches 90%, work stops and the coordinator takes it to Tim. If the result isn't clear because a limit stayed on,
  the coordinator gets the next step: higher graphics settings, so that the frame rate without dots is under the limit.

### Task 1: sets and markers

- Depends on: task 0. Spec coverage: AC1 to AC5, AC7, AC9.
- `WorldMarkers.lua`:
  - `WorldMarkers.GrowthAt(metres, percent)`, `WorldMarkers.AlphaAt(metres, startFadingAt, visibleUpTo)`: the sums, on their own so that
    tests can reach them. `GrowthAt` is `1 + max(0, metres / 12 - 1) * percent / 100`.
  - `CreateSet(options)`: checks the options, returns the set with the functions above.
  - `AcquireControls(look)` and `ReleaseControls(marker)`: controls are kept for each look and used again, as the game can't
    destroy them. A released control is hidden.
  - `PlaceMarker(marker)`: writes the position, rounded to whole cm, with `SetTransformOffset(WorldPositionToGuiRender3DPosition(...))`.
  - `CheckDistances()`: for each marker of each shown set: in the player's zone and within `visibleUpTo` or hidden, then alpha
    and whether each line of text shows. Places all markers again when the drawing origin has moved (D4).
  - `OnFrame()`: returns at once while the root window is hidden. Otherwise `CheckDistances` when due, then turns every visible marker to the
    camera, and sets the growth of visible place markers from their distance to the camera.
- Priority: a draw level of 10 instead of 1, on the control and its parts. One root window holds all sets, so it counts across sets.
- Hiding in menus: the root window's fragment is in the scenes `HUD_SCENE`, `HUD_UI_SCENE`, `HOUSING_EDITOR_HUD_SCENE` and
  `HOUSING_EDITOR_HUD_UI_SCENE`.
- **Switching on and off:** `UpdateActivity()` is called after every add, remove, show and hide. When the first marker of a shown set
  appears, it registers the one update and adds the fragment to the four scenes. When the last is gone, it takes both away. The windows are made at the first
  marker.
- Verification, offline with controls that record their calls:
  - AC2: the sums, and that a changed option shows on the next frame.
  - AC3: for growth 0 to 100 in steps of 5, and from 200 m to 1 m in steps of 10 cm, the scale divided by the distance never gets smaller. Also
    through `OnFrame`, with the camera coming closer on every frame.
  - AC4: after adding, moving, recolouring and removing one marker, no other marker's control got a call before the next frame, and after
    it none has another position, colour or text.
  - AC5: two sets, each step on one, with the other compared before and after.
  - AC7: no update, no event and no fragment before the first marker, after the last, and with only hidden sets.
  - Leaving a zone hides its markers, and coming back with another drawing origin shows them in the right place.

### Task 2: pins

- Depends on: task 1. Spec coverage: AC8.
- `WorldMarkerPins.lua`, called only by `WorldMarkers.lua`, through the local functions it hands over in `lib.WorldMarkers.Pins`:
  - `AddPin(marker)`, `RemovePin(marker)`, `UpdatePin(marker)` (remove, then add), and `RefreshAll()`.
  - `Layout()`: what LibMapPins calls on every map change. Adds a pin for each marker of each shown set with `showPins`, in the
    player's zone.
  - `IsOnMap(marker, set)`: `GetNormalizedWorldPosition` within 0 to 1 both ways, and the share of 10 m at least `minMapShare`.
  - The pin type is made with the first marker that wants a pin, and is enabled only while there is one.
  - Colour and level come from the marker. Pointing at a pin shows its lines, one under the other, in the keyboard and the gamepad tooltip.
    `hasTooltip` is false for a marker without text.
- Without LibMapPins every function returns at the start, and `ArePinsPossible()` is false.
- Verification, offline with a stand-in for LibMapPins and the map: colour, text in both modes, no tooltip without text, a pin outside the map, the share
  of the map, another zone, one marker changing only its own pin, and the whole of task 1's suite again without LibMapPins.

### Task 3: tests in the game

- Depends on: tasks 1 and 2.
- One unit test in the library: makes a set with one marker of each look beside the player, changes everything once, removes it, and
  checks that the library has nothing switched on that it hadn't before. Nobody has to look at anything.
- `TESTWorldMarkers`, a walkthrough (R134). It uses only the library's functions. Its steps:
  1. The speed test of task 0, with 600 dots from the library. `CheckStep` fails the step below 90% (AC6).
  2. In a house: a marker behind a wall near the player, seen from several sides (AC1).
  3. The same place: the addon changes distances, sizes and growth one after another, and the player says whether each showed (AC2).
  4. The housing editor open, then a menu and a bank or chest (AC9). The addon records whether the root window was hidden, so that
     `CheckStep` sees it as well.
  5. The map of a house that has its own map: a gold pin with two lines, and one without text (AC8).
- Offline: every step against the Test Project's real code.

### Task 4: one round in the game

- Depends on: task 3. The coordinator installs the clone's version and `TESTWorldMarkers`, asks Tim which house has a map of its own, and sends the
  result back.

### Task 5: texts

- One line in the changelog and one in the ReadMe's list, both for addon authors. The version number stays for the release.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Expected result | Actual result |
|---|---|---|---|---|
| AC1 | 1, 4 | In-game step 2 | Seen from every side and through the wall | not run yet |
| AC2 | 1, 4 | Offline, in-game step 3 | The sums are right, and a change shows at once | not run yet |
| AC3 | 1 | Offline | Never smaller | not run yet |
| AC4 | 1 | Offline | Other markers unchanged | not run yet |
| AC5 | 1 | Offline | The other set unchanged | not run yet |
| AC6 | 0, 4 | In-game, before the build and with the finished library | At least 90% | not run yet |
| AC7 | 1, 2 | Offline | Nothing registered | not run yet |
| AC8 | 2, 4 | Offline with and without LibMapPins, in-game step 5 | Right colour and text, no error | not run yet |
| AC9 | 1, 4 | In-game step 4 | Hidden in menus and at a bank, shown in the editor | not run yet |

Offline: `python AddOns/LibTimsUtilities/Tests/Run-LibraryTests.py --addon-root C:/git/LibTimsUtilities-markers`

## Implementation record and deviations

Nothing is built yet.
