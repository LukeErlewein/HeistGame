# Tools

Scripts that make files for the game. Godot does not load this folder.

**Vehicles, street lamps and the train** (`assets/vehicles/`):

    godot --headless --path . -s tools/bake_vehicles.gd

A body is a list of curves along its length: half its width, the bottom edge, the line where the windows start, the roof. Change the numbers and run it again.

**Buildings** (`assets/buildings/`):

    godot --headless --path . -s tools/bake_buildings.gd -- <folder with the kits> [names]

It needs these models from polyhaven.com, 1K glTF, each in a folder with its own name: `modular_factory_facade`, `modular_urban_apartments_facade`, `modular_fire_escape`, `rollershutter_window_01`, `rollershutter_door`. The list `all` at the end describes each building: its size in 3 m bays, floors, ground floor, wall, neon color, metal pods, cable bundles and screens. Add names to make only those.
