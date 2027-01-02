# World markers: feature spec

Status: accepted by Tim on 2 January 2027, and being built since. Sets, place markers and map pins are built and tested outside the game.
Dots wait for a measurement. Nothing is released.
Issue: timparr/Issues#277
Owner: @Tim-P
Updated: 2 January 2027

## Overview / proposed changelog text

- **Markers in the world and pins on the map, for addon authors.** An addon can ask the library for a marker at any place
  in the world, and the library draws it, turns it to the camera, fades it with distance and shows its text when the player
  is close. The same marker can also be a pin on the map.

Players see nothing new until an addon uses it. InventoryCompanion's house markers (timparr/Issues#26) are the first. A later
addon that records paths (PathMarker) is meant to reuse it.

## Scope and non-goals

In scope:

- Markers at a position in the world, in two looks: a place marker, which is a diamond that can have text, and a small plain
  dot with no text.
- Sets of markers, map pins, and drawing that stays smooth with many markers.

Out of scope:

- What a marker means. The library knows nothing about houses, chests or paths.
- Hiding markers behind walls. The game gives an addon no line of sight, and seeing them through walls is wanted.
- Merging markers that overlap. Tim tried it without and doesn't need it.
- Recording paths, which is PathMarker's own work.
- Settings or saved data in the library. The addon that uses it has both.

## User experience and behavior

### A set

An addon creates a set of markers and gives it its look and its distances. A set can be shown, hidden and removed as a whole.
Sets from different addons never affect each other. What a set is given:

| What | Meaning |
|---|---|
| Visible up to | Further from the player than this, a marker isn't drawn. |
| Start fading at | From here a marker gets fainter, until it is gone at "visible up to". If this isn't the smaller of the two, nothing fades. |
| Show text within | Text shows when the player is this close. |
| Growth | How much a marker grows with its distance from the camera, as described below. |
| Text sizes | One for the first line, and one for the second. |
| On the map | Whether the set's markers also get map pins. |

Each of these can be changed while the markers are on the screen, and the change shows at once.

### A marker

A marker has a position, a colour, and its look. A place marker can have a first line of text and a smaller second line,
or either one alone.
Single markers can be added, moved, recoloured, given other text and removed, without the others being drawn again. A marker can
be given priority, and is then drawn in front of those without it, whichever set they are in.

### How markers behave

- They show through walls and furniture, and always face the camera.
- **Growth** applies beyond 12 m from the camera. At 0% a marker behaves like a real object. At 100% it keeps its size on the
  screen. At no setting may a marker get smaller on the screen as the player walks up to it: the distance is measured from
  the camera, not from the character. Dots don't grow.
- They show while the player plays and while the housing editor is open. They hide while a menu, a conversation or a bank window
  is open.
- A marker belongs to the zone the player was in when it was made. When the player leaves that zone, the library stops drawing it
  and the addon is free to remove it. A marker that the addon kept is drawn again when the player comes back to that zone.

### Map pins

- A pin has its marker's colour. Pointing at it shows the marker's text, both lines, also in gamepad mode. A pin whose marker has no text
  shows nothing when pointed at.
- Pins need LibMapPins, which is optional. Without it there are no pins and no error, and an addon can ask whether pins are
  possible.
- A pin shows only when its place is on the map being looked at. An addon can also ask for pins only on maps that are detailed
  enough, as the share of the map that 10 m takes up.

### Cost

- Only markers within "visible up to" are drawn.
- 600 dots in range is the target. Dots are made for large numbers. Place markers are drawn in a way that costs more: 30 with text cost
  nothing that could be measured, but 150 dots drawn in that way took about 12% of the frame rate.
- With no markers in any set, the library does no work at all: no updates and no listeners.

## Preservation and compatibility

- The library's existing functions and its saved data don't change.
- It is a new group of functions, as `Messages` and `Geometry` are. The names are settled in the implementation plan.
- LibMapPins is an optional dependency of the library.
- More Markers shows that the way of drawing works. No licence was found in it, so its code must not be copied.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | A marker shows at its position, faces the camera from every side, and shows through a wall. | In-game |
| AC2 | The three distances, the text sizes and growth do what the table says, and a change shows at once. | Offline for the sums, in-game for the look |
| AC3 | At every growth from 0% to 100%, a marker never gets smaller on the screen as the player approaches. | Offline |
| AC4 | Adding, moving, recolouring or removing one marker leaves the others as they were. | Offline |
| AC5 | Two sets can be shown, hidden and removed without affecting each other. | Offline |
| AC6 | With 600 dots within range, the frame rate is at least 90% of what it is without them, standing in the same place. | In-game autotest, which measures 5 seconds of each, with the game's frame limit and vertical sync off, as a limit would hide the cost |
| AC7 | With no markers, no update or event of this feature is registered. | Offline |
| AC8 | Pins have the right colour and text with LibMapPins. Without it there are no pins and no error. | Offline, and one look in-game |
| AC9 | Markers hide in menus and at a bank, and show in the housing editor. | In-game |

AC6 comes first in the build. One sample has passed, as the feasibility notes say, and a repeat is due. If that fails, the way of drawing dots has to
change before anything is built on it. If a limit on the number of dots turns out to be the answer, that goes back to Tim.

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Decision and why |
|---|---|---|---|
| D1 | Draw markers in InventoryCompanion, or in the library | The library | The library, as Tim expects to use it elsewhere |
| D2 | Show markers through walls, or only in view | Through walls | Through walls: they show where to go |
| D3 | Text from afar, or only close by | Only close by | Close by, Tim's idea: a simple marker from far away |
| D4 | Keep a marker's size on the screen, or let it shrink | In between | 50% growth looked right to Tim in the game |
| D5 | Merge markers that overlap | Not at first | Not needed, with 50% growth |
| D6 | How many markers to allow for | 600 in a zone | 600. Tim's busiest hand-made zone in More Markers has 544 |

## Feasibility notes

Proved in the game on 2 January 2027 with a temporary addon: drawing with `SetSpace(SPACE_WORLD)` and the `SetTransform...`
functions, text at a readable size, fading, growth measured from the camera, and the sliders for all of them.

Measured in the game on 2 January 2027, as the share of the frame rate without markers:

- 600 dots drawn in the way above: 36%, which fails AC6. Turning each one to the camera is what costs.
- 600 dots as 3D textures, each with its own render space: 97%, in one sample of 4 seconds. So dots are to be drawn that way, once repeats confirm it.
- 30 place markers with text, drawn in the way above: 100%. So place markers stay as they were.

Not tried: 600 dots while the camera turns, priority between the two ways of drawing, and pins on a map of a house.
