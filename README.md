# Packybara

A speed-packing puzzle game built in Godot 4. Your adventuring party is heading out, and everything has to fit in the box. Drag, rotate and swap oddly shaped items from two staging areas into the center inventory before the timer runs out. Every round, the box gets bigger.

<!-- TODO: replace with a GIF of one full round (10–15 s, under 10 MB) -->
![Gameplay](docs/gameplay.gif)

**[▶ Play on itch.io](https://grebbeez.itch.io/TODO)** · Godot 4.7 · GDScript · Windows · Keyboard, mouse or gamepad

---

## Controls

| Action | Mouse | Keyboard | Gamepad |
|---|---|---|---|
| Move cursor | move | WASD / arrows | D-pad / left stick |
| Grab / place | left click | Space | A |
| Rotate left / right | — | Z / C (or J / L) | X / B |
| Swap with item under cursor | right click | X (or K) | — |

<!-- TODO: check the gamepad bindings against project.godot; A appears on both grab and swap -->

## How it works

### Every round is guaranteed solvable
Puzzles are generated **backwards from a solved state**. `GameController` first fills the target inventory completely with random pieces. Then it picks every piece back up, removes the 1-cell pieces, and scatters the rest across the two staging grids. Because the pieces came out of a valid packing, there is always at least one way to put them back. Removing the single-cell fillers leaves gaps, so the solution isn't unique.

### Item shapes come from the art
Item collision shapes aren't written by hand. `ItemData.generate_shape_from_texture()` divides each icon into 8×8-pixel cells and marks a cell as solid when enough of its pixels are opaque. The thresholds are configurable for each item. Adding a new item means drawing an icon and creating a `.tres` resource, with no shape data to keep in sync.

### Data, model and view are separate
```
ItemData (Resource)         icon, class, shape derived from the icon
  └─ InventoryItem          one instance of an item + its current rotation
InventoryGrid (RefCounted)  pure placement logic: occupancy map, bounds, can/place/move
  └─ InventoryGridUI        renders one grid, converts mouse ↔ cell coordinates
InventoryDragController     single owner of ALL drag state across every grid
DragPreviewLayer            draws the dragged item and the settle animation on top
```
`InventoryGrid` has no scene-tree dependency. It's a dictionary of occupied cells, so the placement rules don't depend on rendering. Rotation is done as 90° integer transforms on cell offsets, followed by re-normalizing the shape back to a top-left origin.

**Why one drag controller instead of drag logic in each grid?** If each grid owns its own drag state, an item can't leave the grid it was picked up from. With a single controller as the source of truth for "what is being dragged right now", items can cross between grids mid-drag. The controller also remembers the last valid position and rotation, so an invalid drop snaps back instead of losing the item. A swap rolls back the whole chain if the displaced item can't fit anywhere.

### Difficulty curve
Endless mode drives both grid size and time limit from one shared logarithmic progress function. The grid grows quickly early on and levels off at round 20. The time limit rises to a peak at the same round and then decays exponentially toward a floor. Using one function keeps both curves peaking at the same round if the tuning changes. All the knobs are `@export` variables, so the curve can be tuned in the Inspector.

### Game flow
Endless mode and the tutorial are both small state machines: an enum mapped to a dictionary of `Callable`s, with a per-state timer that resets on each transition.

## What I'd do differently

<!-- TODO: edit these into your own words, or replace with your own -->
- `fill_inventory()` tries each rotation with a four-level nested `if`. It should be a loop over rotations.
- `scatter_items()` retries with a full reshuffle until every piece fits. There's no retry limit, so a bad layout could stall a frame. I'd add a cap and a fallback.
- `load_items()` lists every item path by hand. Scanning `items/` with `DirAccess` would let new items appear automatically.

## Running it

1. Install **Godot 4.7** (standard build).
2. Clone the repo and open `project.godot`.
3. Press **F5**. The game renders at 160×90 with integer scaling, so it stays pixel-crisp at any window size.

## Project layout

```
scripts/    grid model, drag controller, game modes, tutorial
scenes/     main menu, tutorial, endless mode, game controller
items/      ItemData resources (one .tres per piece)
icons/      item art; also defines each item's shape
sprites/    characters and backgrounds
music/ sfx/ audio
theme/      UI theme and pixel fonts
```

## Credits

Design, programming, art and music by Avery Grey. <!-- TODO: correct if anyone else contributed -->
Fonts: PixeloidSans, rainyhearts, tinypixel. <!-- TODO: add each font's author/license -->

Code is MIT licensed (see `LICENSE`). Art, music and fonts are not covered by that license.
