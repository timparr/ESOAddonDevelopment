# World markers: implementation plan

Status: planned. Checked by a fresh session on 2 January 2027, and its findings are in. Approved by the coordinator on 2 January 2027
Issue: timparr/Issues#277
Spec: [001 WorldMarkers - Specification](<001 WorldMarkers - Specification.md>)
Owner: @Tim-P
Updated: 2 January 2027

Code: the clone `C:/git/LibTimsUtilities-markers`, branch `feature/world-markers`, from `origin/main` 344a5e2.
Tests and documents: this repo, on the branch it is on.

## What the measurements showed

2 January 2027, in Blackwood, with vertical sync off and the frame limit lifted. Each figure is the share of the frame rate without
markers, which was about 110 to 120 frames a second. The noise is several percent.

| Way of drawing | Standing still |
|---|---|
| 600 dots as 3D textures (a render space each), turned on every frame | 97% |
| The same, never turned | 90% |
| 600 dots in one `TextureComposite` in front of the camera | 92% and 102%, and about 81% while the camera turned |
| 600 dots as controls in the world (`SPACE_WORLD`), turned on every frame | 36% |
| The same, never turned | 92% |
| The same, turned, with those behind the camera hidden | 56% |
| 300 and 150 of them, turned | 65% and 88% |
| 30 place markers with two lines of text, as controls in the world, turned | 100% |

So turning controls in the world is what costs, and it costs the game, not the script.

**The figures for 3D textures don't count.** In all runs, also the later ones (89.4% and 93.5% standing still, 95.0% turning), the dots were turned with
`Set3DRenderSpaceForward` alone. A picture is spanned by its right and up, so it almost certainly kept facing one fixed way. Tim saw that the dots weren't
turned to the camera. AC6 and the choice of 3D textures (D0) stay open until dots that do face the camera have been measured.

## Subtasks

- [x] 0. 600 dots measured in the game, in two runs. The first way of drawing failed. 3D textures weren't turned to the camera, so their figures don't count.
- [ ] 0b. 3D textures measured again with repeats, also while the camera turns, and priority between the two ways of drawing looked at. Tested
      by: the temporary addon. Author tries it: yes, about 2 minutes.
- [ ] 1. Sets and markers, drawn in the world. **Built but for the drawing of dots, which waits for 0b.** Tested by: offline tests. Author tries it: in task 4.
- [x] 2. Map pins. Tested by: offline tests. Author tries it: in task 4.
- [ ] 3. Tests in the game: a unit test in the library (**built**), and a temporary walkthrough with the speed test of the real library.
      Tested by: offline, against the Test Project's real code. Author tries it: in task 4.
- [ ] 4. One round in the game, and what it shows put right. Author tries it: about five steps, in one house and at a bank.
- [x] 5. Changelog and ReadMe of the library. Tested by: reading. Author tries it: no.

## What must stay true

| Rule | How the plan keeps it |
|---|---|
| The library knows nothing about houses, chests or paths. | A marker has a position, a look, a colour and two texts. No other word occurs in the code, and an offline test searches the new files for "house", "chest" and "path". The names of the housing editor's scenes are the one exception. |
| With no marker in any set it does nothing. | The updates, the scene fragment and the pin type are switched on with the first marker that can show, and off with the last. See "Switching on and off". |
| The existing functions and saved data don't change. | New files hold the feature. The existing files that change are the manifest, the unit tests and the texts. Nothing is saved. |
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
| [AddOns/TimsPrivateTestSuite/Tests/Run-HarnessTests.py](<../../../TimsPrivateTestSuite/Tests/Run-HarnessTests.py>) | The private suite's offline tests, which also run the library's unit tests | Loads the two new files when the library has them, and expects 6 unit tests then | None | No |
| `LibTimsUtilities-markers/README.md` | Describes the functions for addon authors | A section on `WorldMarkers` | None | No |
| [AddOns/LibTimsUtilities/Tests/LibraryTests.lua](<../../Tests/LibraryTests.lua>) | Offline tests, which also run the library's unit tests and count them | The count goes from 5 to 6 | None | No |
| `LibTimsUtilities-markers/Project/Publishing/Source Documents/Changelog.bbcode` | Changelog | One line under `[current version]` | None | No |
| `LibTimsUtilities-markers/Project/Publishing/Source Documents/ReadMe-Body.bbcode` | Listing text | One line in the list for addon authors | None | No |
| [AddOns/LibTimsUtilities/Tests/Run-LibraryTests.py](<../../Tests/Run-LibraryTests.py>) | Offline test runner | The expected manifest, and the new suite | None | No |

### New source files

| File | Origin | Intended responsibilities |
|---|---|---|
| `LibTimsUtilities-markers/WorldMarkers.lua` | New | Sets, markers and drawing them in the world |
| `LibTimsUtilities-markers/WorldMarkerPins.lua` | New | The same markers as pins on the map, through LibMapPins |
| [AddOns/LibTimsUtilities/Tests/WorldMarkerTests.lua](<../../Tests/WorldMarkerTests.lua>) | New | Offline tests |
| [AddOns/LibTimsUtilities/Tests/WorldStandIns.lua](<../../Tests/WorldStandIns.lua>) | New | The stand-ins that the library's own unit test needs, for both suites that run it |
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
| D0 | Dots as 3D textures, all dots in one control, or a control in the world for each | 3D textures: they are likely to pass, and are simpler than one control, where each dot's place is worked out on every frame. If task 0b gives less than 90% standing still or while the camera turns, the coordinator hears it, and one control is the other candidate. The code for each look is kept apart, so that this changes only the dots. |
| D1 | One update for facing and one for distances, or a single one | One, every frame. It checks the distances when 200 ms have passed or something has changed, and then turns the markers. So a change shows on the next frame, and a new marker is never drawn unturned. |
| D10 | Place markers as 3D textures as well, or as controls in the world | Controls in the world. Text needs them, the try-out proved them, and 30 cost nothing that could be measured. |
| D11 | What happens with many place markers | A place marker is turned only when it is in range, in front of the camera, and not yet turned as the camera is now. So standing still costs nothing, and those behind the player never do. There is no limit. 150 dots drawn this way and turned on every frame took about 12%, so many more than that in view while the camera turns will be felt. |
| D2 | Growth with the distance check, as in the try-out, or every frame | Every frame, for place markers that are on the screen. Between two checks a marker at 100% would grow as the player approaches and then jump back, which AC3 forbids. Dots don't grow and don't pay for this. |
| D3 | Listen for the player changing zone, or look at the zone with each distance check | Look: `GetUnitRawWorldPosition` returns the zone with the position, so it costs nothing and needs no listener. |
| D4 | Place a marker once, or again when the game's drawing origin moves | Again when it moves: a marker that was kept while the player was elsewhere has to be right when they come back. The check is one call every 200 ms. |
| D5 | Refresh all pins after each change, or only the pin that changed | Only the one that changed. All of them only when a set is shown, hidden, removed or given other options. |
| D6 | Pins of a marker whose zone the player has left | They go too, as the spec says that the library stops drawing the marker. For #26 it makes no difference, as InventoryCompanion removes its markers on arrival. |
| D7 | Switch the pin type off with `LibMapPins:SetEnabled`, or with the game's own function | The game's own, `ZO_WorldMap_GetPinManager():SetCustomPinEnabled`. LibMapPins does nothing while the map of Tamriel is open. |
| D8 | Priority for pins too | No. The spec gives priority only to how markers are drawn. |
| D9 | The size of pins | 24 for both looks, as in the try-out, because the game takes one size for each kind of pin. Hundreds of dots as pins may want smaller ones: that is for PathMarker (#276) to ask for. |

## SavedVariables changes and migration

None. Settings belong to the addon that uses the library.

## Data and failure contracts

- Calls from addons are checked on entry, and raise an error at the caller's line.
- Behind that, nothing is guarded: an error shows where it is.
- From the game: a position outside the map, or one the game can't place, gives no pin.

## Implementation tasks

### Task 0: 600 dots measured (done)

- Spec coverage: AC6.
- `C:/git/World marker speed test/TESTMarkerSpeed`, outside the repos.
- The results are under "What the measurements showed". The second run also had the other ways.

### Task 0b: the open questions of drawing

Three steps in the guided test TEST House markers, in `AddOns/InventoryCompanion/Tests/TESTHouseMarkers/WorldMarkers.lua`:

- One dot, to walk round. It is turned with the camera's whole orientation (`Get3DRenderSpaceOrientation` and `Set3DRenderSpaceOrientation`), or with forward,
  right and up if the game says that the first way fails. The addon compares the dot's right and up with the camera's, and logs what forward alone does.
- Four screenshots, for Claude to judge, one for each mix of dots and diamonds. Each shows gold behind and in front of grey, made first and made last, in four
  ways: with the draw level, changed from grey to gold while shown, in a second window, and in a second window with a higher draw tier. Two diamonds are made by the
  library in the way that InventoryCompanion does it. Known so far: with the draw level, a gold diamond behind a grey one was covered, and one in front wasn't.
- The speed, only if all 600 dots face the camera: standing still, and turning with all dots turned on every frame or a third of them on each.

How dots are drawn is written only after the answer. If priority between place markers can't hold, it is Tim's choice whether it goes.

### Task 1: sets and markers

- Depends on: task 0b, for the drawing of dots only. Spec coverage: AC1 to AC5, AC7, AC9.
- **The two ways of drawing,** under one root window:
  - A dot is one texture with `Create3DRenderSpace()`, `Set3DLocalDimensions(0.2, 0.2)`, `Set3DRenderSpaceUsesDepthBuffer(false)` so that
    walls don't hide it, and the game's round picture `EsoUI/Art/Miscellaneous/Gamepad/pip_active.dds`. It is placed with
    `Set3DRenderSpaceOrigin` and turned with the camera's whole orientation, only when the camera has turned (task 0b). The library's own unit test in
    the game compares its right and up with the camera's, and the offline stand-in keeps forward, right and up apart and has a slanted camera.
  - A place marker is a control with `SetSpace(SPACE_WORLD)`, a diamond and two labels in it. It is placed with `SetTransformOffset`, turned with
    `SetTransformRotation` and grows with `SetTransformScale`.
- `WorldMarkers.lua`:
  - `WorldMarkers.GrowthAt(metres, percent)`, `WorldMarkers.AlphaAt(metres, startFadingAt, visibleUpTo)`: the sums, on their own so that
    tests can reach them. `GrowthAt` is `1 + max(0, metres / 12 - 1) * percent / 100`.
  - `CreateSet(options)`: checks the options, returns the set with the functions above.
  - `AcquireControls(look)` and `ReleaseControls(marker)`: controls are kept for each look and used again, as the game can't
    destroy them. A released control is hidden.
  - `PlaceMarker(marker)`: writes the position, rounded to whole cm, through `WorldPositionToGuiRender3DPosition`, in the way of its look.
  - `CheckDistances()`: for each marker of each shown set: in the player's zone and within `visibleUpTo` or hidden, then alpha
    and whether each line of text shows. When the drawing origin has moved, every kept marker is placed again, those of hidden sets included (D4).
  - `OnFrame()`: returns at once while the root window is hidden. Otherwise `CheckDistances` when due. Then it reads the camera,
    turns the visible dots if the camera has turned, turns the place markers that need it (D11), and sets the growth of the visible place
    markers whose distance to the camera has changed. A marker that has just become visible is always turned and sized first.
- Priority: a draw level of 10 instead of 1, on the control and its parts. Between two place markers that isn't enough, as seen in the game. Task 0b tells what is.
- The root window has the draw layer `DL_BACKGROUND`, so that markers stay behind the rest of the screen, and the fixed name `LibTimsUtilities_WorldMarkersRoot`.
- Hiding in menus: the root window's fragment is in the scenes `HUD_SCENE`, `HUD_UI_SCENE`, `HOUSING_EDITOR_HUD_SCENE` and
  `HOUSING_EDITOR_HUD_UI_SCENE`.
- **Switching on and off:** `UpdateActivity()` is called after every add, remove, show and hide. When the first marker of a shown set
  appears, it registers the one update and adds the fragment to the four scenes. When the last is gone, the next `OnFrame` takes both
  away, if there is still nothing to show. So an addon that removes its markers and adds new ones straight away doesn't make the others blink. For that the
  update runs once more even while the root window is hidden. The windows are made at the first marker.
- Verification, offline with controls that record their calls:
  - AC2: the sums, and that a changed option shows on the next frame.
  - AC3: for growth 0 to 100 in steps of 5, and from 200 m to 1 m in steps of 10 cm, the scale divided by the distance never gets smaller, apart
    from rounding (one part in 10^9). Also
    through `OnFrame`, with the camera coming closer on every frame.
  - AC4: after adding, moving, recolouring and removing one marker, no other marker's control got a call before the next frame, and after
    it none has another position, colour or text.
  - AC5: two sets, each step on one, with the other compared before and after.
  - AC7: no update, no event and no fragment before the first marker, one frame after the last, and with only hidden sets. Removing the
    last marker and adding one in the same frame leaves the fragment where it was.
  - D11: with a camera that stands still nothing is turned after the first frame, and a place marker behind the camera isn't turned until it is in front.
  - A control that is used again has nothing left of its last marker: alpha, scale, draw level, colour, text and turn.
  - Leaving a zone hides its markers, and coming back with another drawing origin shows them in the right place. So does a set that was hidden while
    the origin moved.

### Task 2: pins

- Depends on: task 1. Spec coverage: AC8.
- `WorldMarkerPins.lua`, called only by `WorldMarkers.lua`, through the local functions it hands over in `lib.WorldMarkers.Pins`:
  - `UpdatePin(marker)`: always removes the marker's pin first, and then adds it if it should have one. The game keeps one key for each
    marker, so a second pin for it could never be removed. `RemovePin(marker)` and `RefreshAll()`.
  - `Layout()`: what LibMapPins calls on every map change. Adds a pin for each marker of each shown set with `showPins`, in the
    player's zone.
  - `IsOnMap(marker, set)`: `GetNormalizedWorldPosition` within 0 to 1 both ways, and the share of 10 m at least `minMapShare`.
  - The pin type is made with the first marker that wants a pin, and is enabled only while there is one. LibMapPins calls `Layout` at once when the type is
    made, before it returns the type's number, so `Layout` uses the type's name.
  - Colour comes from the marker. Pointing at a pin shows its lines, one under the other, in the keyboard and the gamepad tooltip.
    `hasTooltip` is false for a marker without text. A line that isn't there is left out, as an empty one clears the game's tooltip.
- Without LibMapPins every function returns at the start, and `ArePinsPossible()` is false.
- Verification, offline with a stand-in for LibMapPins and the map, which calls `Layout` inside `AddPinType` and forgets a pin whose key is used again, as the real
  ones do: exactly one pin for the first marker and none after its removal, colour, text in both modes, no tooltip without text, a pin outside the map, the share
  of the map, another zone, one marker changing only its own pin, and the whole of task 1's suite again without LibMapPins.

### Task 3: tests in the game

- Depends on: tasks 1 and 2.
- One unit test in the library: makes a set with one marker of each look beside the player, changes everything once, and removes it. The tests run without a frame between them, so
  it calls the library's `OnFrame` itself after each step, and at the end checks through `WorldMarkers.IsActive()` that the library is as active as it was before. Both are internal, and the
  README doesn't name them. Nobody has to look at anything.
- `TESTWorldMarkers`, a walkthrough (R134). It uses only the library's functions, and reads the root window by its name. Its steps:
  1. The speed test of task 0b, with 600 dots from the library, made beforehand and switched with `Hide` and `Show`. It lifts the frame limit and vertical sync, and
     puts both back at the end, on a stop, and at the next load. `CheckStep` fails the step when standing still is below 90% (AC6). The turning figure is recorded and reported.
  2. In a house: a place marker and a dot behind a wall near the player, seen from several sides (AC1), and the four pairs of task 0b.
  3. The same place: the addon changes distances, sizes and growth one after another, and the player says whether each showed (AC2).
  4. The housing editor open, then a menu and a bank or chest (AC9). The addon records whether the root window was hidden, so that
     `CheckStep` sees it as well. Both looks are on the screen for this.
  5. The map of a house that has its own map: a gold pin with two lines, and one without text (AC8).
- Offline: every step against the Test Project's real code.

### Task 4: one round in the game

- Depends on: task 3. The coordinator installs the clone's version and `TESTWorldMarkers`, and sends the result back. Grand Gallery of Tamriel (house 114)
  has a map of its own: 10 m is 3.3% of it, in the log of TESTMarkers. House 30 shows the map of The Rift, where it is 0.25%.

### Task 5: texts

- One line in the changelog, one in the ReadMe's list, and a section in README.md with the functions, all for addon authors. The version number stays for the release.

## Verification and acceptance mapping

| Spec criterion | Implementation task | Test / command | Expected result | Actual result |
|---|---|---|---|---|
| AC1 | 1, 4 | In-game step 2 | Seen from every side and through the wall | not run yet |
| AC2 | 1, 4 | Offline, in-game step 3 | The sums are right, and a change shows at once | Offline: passes. In-game: not run yet |
| AC3 | 1 | Offline | Never smaller | Passes |
| AC4 | 1 | Offline | Other markers unchanged | Passes |
| AC5 | 1 | Offline | The other set unchanged | Passes |
| AC6 | 0b, 3, 4 | In-game, before the build and with the finished library | At least 90% | Not measured yet with dots that face the camera |
| AC7 | 1, 2 | Offline | Nothing registered | Passes |
| AC8 | 2, 4 | Offline with and without LibMapPins, in-game step 5 | Right colour and text, no error | Offline: passes. In-game: not run yet |
| AC9 | 1, 4 | In-game step 4 | Hidden in menus and at a bank, shown in the editor | Offline, for the scenes: passes. In-game: not run yet |

Offline: `python AddOns/LibTimsUtilities/Tests/Run-LibraryTests.py --addon-root C:/git/LibTimsUtilities-markers`

## Implementation record and deviations

- What the plan names `GrowthAt`, `AlphaAt`, `IsActive` and `Pins` is in one table, `WorldMarkers.Internal`, so that addon authors see that none of it is for
  them. Its `Draw` is `OnFrame` without the check for a hidden window, for the unit test in the library.
- `Pins` has `Update(marker)`, also after a removal, and `RefreshAll()`. A changed text needs no new pin, as the text is read when the pin is pointed at.
- A position that the game can't place on a map gives the same answer for two places 10 m apart. That counts as not on the map.
- Offline, 21 new tests pass, 86 in all. Eight deliberate mistakes in the code were each noticed by at least one.
- To add for dots: a drawing beside `drawings[Looks.Place]` in `WorldMarkers.lua` with the same eight functions, and `Looks.Dot`. A dot refuses text. The README
  then says so.

### Review round 1, 2 January 2027, without the dots

A fresh session reviewed 0c43a28 and found nothing serious. Mended, each with a test unless it says otherwise:

- The private suite's tests failed, as they loaded a fixed list of library files. Both failures had that cause. They now load what the library's manifest
  has, so they pass against the installed version and against the new one.
- A change to one set remade the pins of all sets. Now that happens only when something about that set's pins changes.
- A marker could stand in the wrong place when the drawing origin moved and came back while nothing was shown. The origin is now followed before each marker is placed.
- The camera was read on every frame even when no marker was visible.
- A marker made before the player has arrived, and a position of 0/0 or infinity, are refused.
- **The interface scale:** nothing is corrected for it. The game's own card game draws cards with text in the world at one fixed scale, `ZO_TRIBUTE_CARD_WORLD_SCALE`, which
  fits them to a board in the world without regard to the interface scale. So controls in the world almost certainly keep their size. That is evidence from the game's
  Lua code, not proof, as the drawing itself isn't in it. CrutchAlerts does correct the text on its 3D drawings, but those are render spaces, which place markers don't use. One short look in the
  game settles it. No test was added for this one.
