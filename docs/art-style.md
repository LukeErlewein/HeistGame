# Art style: cheap ink on a far-off moon

The game should look like a badly printed poster from a moon colony: eight flat inks, shade carved in black lines, wobbly outlines, and colour that sits a little off its lines. People are painted wooden pegs. Machines are brass, tin and bolts.

**Never:** neon glow, purple-to-blue gradients, holograms, chrome, rounded glassy panels, standard sci-fi fonts, realistic textures.

## The eight inks

| Ink | Hex | Used for |
|---|---|---|
| Pine | 2f6b5e | Road, guards, metal, the safe |
| Mint | 8fc0a0 | Ground floor, landing pad, player 3 |
| Sulfur | e8d95b | Lamps, signs, the ship, player 1 |
| Mustard | d08a1d | Upstairs floor, brass, extra loot bags |
| Salmon | f08a78 | Walls, far rocks |
| Vermilion | de3a22 | Danger, counters, the alarm, player 2 |
| Chalk | dfe6d2 | Paper, trim, police, the safe's loot bag |
| Plum | 7a3f68 | Moon dust, player 4 |

Black (14211f) is for lines and shade. The inks are materials in `assets/materials/`. Those ending in `_lamp` ignore light and shade: use them for things that glow. For a new thing, drag an ink on. Don't make new colours: the print turns everything into the nearest ink anyway.

## How it is made

- `art/print.tscn` is the print effect. It sits in `main.tscn` and covers the whole picture. Its settings are at the top of `art/print.gdshader`: `hatch_density`, `slip` (how far colour is off its lines), `wobble`, `lit` (raise it for more shade), `darkest`.
- `art/lathe_mesh.gd` (`LatheMesh`) turns an outline into a round shape, like a chess piece. Pick it as a mesh in the Inspector and edit `profile`: each point is a width and a height, bottom first.
- `art/sky.gdshader` draws the stars and the ringed planet.
- `assets/fonts/make_font.py` draws both fonts from pen strokes: Ozmo Text for reading, Ozmo Poster for signs. Edit a letter, then run `python assets/fonts/make_font.py`.
- `ui/theme.tres` styles every menu. HUD text uses its `HudLabel` type, titles use `TitleLabel`.
- `levels/pawn_shop/dressing.tscn` holds everything in the level that is only for looks. Nothing in it is needed by the rules. A few big things have a `Solid` child so players can't walk through them.

Each role wears its own thing on its helmet (`Head/Visor/RoleGear` in `player.tscn`), so teammates can tell roles apart by shape as well as by name.
