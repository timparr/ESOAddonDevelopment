# House markers: feature spec

Status: accepted by Tim on 2 January 2027, nothing is built. Tim decides when it is built.
Issue: timparr/Issues#26
Owner: @Tim-P
Updated: 2 January 2027
Needs: [World markers in LibTimsUtilities](<../../../LibTimsUtilities/Current Plans/WorldMarkers/001 WorldMarkers - Specification.md>),
and the Auto-Merge fix in timparr/Issues#279

## Overview / proposed changelog text

- **Markers over your storage chests.** In your own house, every storage chest now has a marker above it, which you can see
  through walls. It is gold when your backpack has something to add to that chest, and grey when it hasn't. Walk up to it to see
  the chest's name and the number of deposits waiting, such as "3 deposits". Open the chest, and Auto-Merge Chest Stacks
  puts them away.
- **Your assistants and furnishing vault are labelled too,** in light blue.
- **Pins on the map.** In a house that has its own map, each chest also gets a pin with the same colour and text.
- **Make it yours, or turn it off.** Settings has a new House Markers section with one switch for the whole feature, and settings
  for the distances, the text sizes, and whether names and numbers show at all.

## Scope and non-goals

In scope: storage chests, assistants and the furnishing vault, placed in a house that the player owns.

Out of scope:

- Other people's houses.
- Merging markers that overlap, which Tim doesn't need.
- Changing what Auto-Merge moves. Its two known faults are mended first, in timparr/Issues#279.
- Counting deposits for the furnishing vault, as Auto-Merge leaves it alone.
- Pins for assistants and the vault.

## User experience and behavior

### What gets a marker

| What | Colour | Text |
|---|---|---|
| A chest with something to add | Gold, drawn in front of the others | Its name, and under it "1 deposit" or "3 deposits" |
| A chest with nothing to add | Grey | Its name |
| An assistant | Light blue | Its nickname, or else its role, such as "Banker" |
| The furnishing vault | Light blue | Its name |

- A chest's name is its nickname, or else the collectible's name, as InventoryCompanion already does for messages.
- A marker sits just above its chest and goes with it when the chest is moved. Placing or putting away a chest, an assistant or
  the vault adds or removes its marker. An assistant's marker follows it when it walks.
- The game has no function for an assistant's role, so it comes from a fixed list, as in Keybind Mapper's catalogue. An assistant
  that isn't in the list shows its full name.
- A new nickname shows at the latest on the next arrival.
- All markers are removed on every arrival, and made again only in a house that the player owns.

### What counts as a deposit

The number is how many different items Auto-Merge Chest Stacks would move out of the backpack if the player opened that chest now.
Markers and Auto-Merge use the same check, so they can't disagree. An item whose stacks in the chest are all full doesn't count.
The number changes within a second of the backpack or a chest changing.

If Auto-Merge Chest Stacks is off, the markers still show the number, as the player can still move the items by hand.

### Settings

A **House Markers** section in Settings, for the whole account:

| Setting | Default | What it does |
|---|---|---|
| Enable House Markers | On | The switch for the whole feature, pins included. Off means no markers, no pins and no work. |
| Show Map Pins | On | Pins for chests. Greyed out, with the reason in its tooltip, without LibMapPins. |
| Show Names | On | Off leaves out the names of chests, assistants and the vault. |
| Show Deposit Numbers | On | Off leaves out the line with the number. |
| Visible Up To | 200 m | 10 to 200 m, in steps of 5 |
| Start Fading At | 5 m | 5 to 200 m, in steps of 5. Not before Visible Up To means no fading. |
| Show Text Within | 20 m | 2 to 50 m, in steps of 1 |
| Name Size | 100% | 50 to 300%, in steps of 10. 100% is the size Tim settled on. |
| Deposit Number Size | 100% | 50 to 300%, in steps of 10. 100% is the size Tim settled on. |

With names off, the number takes the place of the name, at its own size. With names and numbers both off there are only icons, still gold or grey. Pins follow the same two settings, so a pin may have no
text. All settings but the first are greyed out while the feature is off. A change shows at once.

### Houses without their own map

Some houses show the map of the zone around them, where all the chests would be one spot. There are no pins on a map where 10 m is
less than 1% of the map.

## Preservation and compatibility

- Auto-Merge behaves exactly as it does after timparr/Issues#279, also with markers off.
- The new settings are optional additions to the account's settings with defaults, so no schema change is expected.
- InventoryCompanion needs the version of LibTimsUtilities that has world markers, so that is released first.
- LibMapPins becomes an optional dependency.

## Acceptance criteria

| ID | Required observable result | Verification and environment |
|---|---|---|
| AC1 | In an owned house each placed chest, assistant and the vault has the marker the table describes. In another player's house there are none. | Offline, and a look in one house |
| AC2 | The number equals the number of different items that Auto-Merge then moves, and the marker goes grey once they are in. | Offline with the same cases as Auto-Merge, and once in-game |
| AC3 | Moving, placing and putting away a chest changes its marker without a reload. | Offline, and once in-game |
| AC4 | Each setting does what the table says, at once, and survives a reload. | Offline |
| AC5 | With the feature off, nothing of it is registered or drawn, and Auto-Merge works as before. | Offline |
| AC6 | Away from an owned house, the feature listens only for arriving somewhere. | Offline |
| AC7 | A house with its own map shows a pin for each chest in the right place. One without shows none. | Offline for the rule, in-game in one house with its own map |

## Options and product decisions

| ID | Options and trade-offs | Recommendation | Decision and why |
|---|---|---|---|
| D1 | Only say that there is something, count the items, or list them | Count | Count: short, and shows which chest matters most |
| D2 | Wording of the count | | "3 deposits", Tim's wording |
| D3 | Label assistants and the vault | | Yes, asked for by Tim after the try-out |
| D4 | One switch for the whole feature | | Yes: "IC does so much and someone might not want this" |
| D5 | Names and numbers can be hidden | | Yes, down to just icons, asked for by Tim |
| D6 | On or off for players who update | On, as a feature that starts off is hardly ever found, and one tick turns it off | On |
| D7 | A setting for growth with distance | No, 50% for everyone | 50%, which looked right to Tim in the game |

## Feasibility notes

Proved in the game on 2 January 2027 with a temporary addon, in one house with eight chests:

- Going through the placed furniture finds every chest, and the game gives its position and size. Nothing has to be saved.
- The contents of a closed chest can be read inside the house, and were the same once it was opened.
- That house shows the map of its zone, where 10 m is 0.25% of the map.
- Assistants and the vault can be found and labelled in the same way. Tim saw these labels, but no log of them was kept.

Tim's text sizes: with the font `$(GAMEPAD_BOLD_FONT)|$(GP_42)|thick-outline` at 100 units to the metre, the name has a scale of
0.765 and the number 0.6.

Not tried: pins in a house that has its own map.

InventoryCompanion matches items by name for Auto-Merge. That stays as it is, without stolen items and only as far as there is room
(timparr/Issues#279).
