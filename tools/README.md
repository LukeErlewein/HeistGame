# Tools

Scripts that make files for the game. Godot does not load this folder.

**Vehicles, street lamps and the train** (`assets/vehicles/`):

    godot --headless --path . -s tools/bake_vehicles.gd

A body is a list of curves along its length: half its width, the bottom edge, the line where the windows start, the roof. Change the numbers and run it again.

**Buildings** (`assets/buildings/`):

    godot --headless --path . -s tools/bake_buildings.gd -- <folder with the kits> [names]

It needs these models from polyhaven.com, 1K glTF, each in a folder with its own name: `modular_factory_facade`, `modular_urban_apartments_facade`, `modular_fire_escape`, `rollershutter_window_01`, `rollershutter_door`. The list `all` at the end describes each building: its size in 3 m bays, floors, ground floor, wall, neon color, metal pods, cable bundles and screens. Add names to make only those.


**Maps** (`levels/pawn_shop`, `levels/bank`, `levels/club`):

    python tools/maps/bank.py

Python 3, nothing to install. Each map has four files that say where things are, and one that runs them:

| File | Makes |
|---|---|
| `bank_shell.py` | Floors, walls, doors, stairs and ducts, for `shell.tscn` |
| `bank_dress.py` | Furniture, signs and lamps, also for `shell.tscn` |
| `bank_out.py` | The street, the neighbors and the yard, for `outside.tscn` |
| `bank_play.py` | Everything that does something: doors, loot, guards, people, clues, for `bank.tscn` |

`kit.py` has the building blocks (walls with holes, stairs, signs, props), `pieces.py` furniture, `street.py` houses and shopfronts, `level.py` what a Site needs. `props.json` holds the size of each prop.

After running, it lists things that stick into a wall, into each other, or block a door. Keep that at 0. Text on a sign shrinks until it fits.

**Don't edit these scenes in Godot:** the next run overwrites them. After moving walls or furniture, bake the navigation again: open `bank.tscn`, select `Navigation`, click Bake NavigationMesh and save.

### Materials per building

`tools/maps/surfaces.py` writes the materials and holds `SKINS`: which building uses which one. The shell scripts keep using general names such as `tiles`, and `kit.py` swaps in the building's own. After a change run `python tools/maps/surfaces.py` and then the map's script.
