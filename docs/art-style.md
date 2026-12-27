# Art style: cyberpunk, in amber, acid green and hot red

A wet city at night. Dark steel, worn plates, puddles. Light comes from dirty amber lamps, acid green screens and hot red signs. Ozmo's is a rude junk shop full of second-hand limbs.

**Never:** pink, purple or cyan, clean white sci-fi rooms, standard sci-fi fonts.

| Color | Means |
|---|---|
| Amber | Lamps, trims, things you can open or carry |
| Acid green | Screens, the loading pad, hacking, "open" |
| Hot red | Danger, locks, guards' eyes, cameras |
| Cold white | Work lights and glass cases |

**Crew** wear leather and metal plates. The lights on their clothes and their name are in their own color: amber, green, white or red. Each role wears its own gear, so you can tell roles apart by shape: headphones and a tool roll (Safecracker), aerial and back screen (Hacker), hood and mantle (Ghost), shoulder plates (Muscle), hat and red scarf (Grifter), goggles and a tail light on the back (Driver). They only wear it with the mask on. **Guards** are chrome androids with one red eye. **Police** are black ones with lights on their heads.

## Making new things

- `assets/surfaces/` holds the materials: drag one onto a mesh. `glow_` ones shine. `parts_`, `armor`, `canvas` and `police_shell` are for things that move. The rest are for things that stay put, because their texture is fixed to the world.
- `characters/bevel_box.gd` (`BevelBox`) is a box with soft edges that catch the light. Pick it as a mesh.
- `characters/character_rig.gd` (`CharacterRig`) is a dressed, animated body. Call `move(speed)` every frame and `play_once("Interact")` for actions. To hang something on it, add it as a child with `bone` in its metadata, placed as if the body stood in a T-pose facing +Z.
- `characters/tailor.gd` cuts the jackets, plates and visors out of the bodies. Change its `PIECES` list, run Godot with `--headless --path . -s characters/tailor.gd`, and reopen the project.
- `art/shaders/` holds the wet road, the screens, the wire fence, the glowing model city on the job table (`hologram`), the giant animated adverts (`ad`) and the lit rooms behind windows (`room`), which are painted on flat glass.
- `assets/buildings/` and `assets/vehicles/` hold whole buildings and vehicles as one mesh each: drag one into a scene. Buildings face +Z, vehicles +X. `tools/README.md` says how to change them.
- **Fonts**, each with its own job. Don't mix them up:

| File in `assets/fonts/` | For |
|---|---|
| `ozmo_poster.ttf`, `ozmo_text.ttf` | Titles, role names and Ozmo's signs. Ours, drawn by `make_font.py`. |
| `menu.ttf`, `menu_bold.ttf` | Menus and HUD text |
| `readout.ttf` | Numbers: ammo, money, time |
| `typewriter.ttf`, `handwriting.ttf` | Letters and notes |
| `neon.ttf` | Neon signs in the city |
| `bank.ttf` | The Last National Bank |
| `stencil.ttf` | Warnings painted on walls, doors and crates |

- **The HUD is a display in the crew's eyes**, not a menu: thin lines, slanted panels that lean toward the middle, backs that fade out, text that writes itself. `ui/hud/lens.gd` bends it round the view. Labels on things in the world are not bent, so they stay on their spot.
- `ui/theme.tres` styles every menu. HUD text uses its `HudLabel` type, titles use `TitleLabel`.
- `assets/props/` holds furniture: drag a `.gltf` file into a scene. It has no collision of its own.
- `levels/merge_meshes.gd` on a scene full of small pieces joins them when the level loads, so they draw fast.
- The three maps come from scripts in `tools/maps/`: furniture and signs are in the `*_dress.py` files, the streets in `*_out.py`. Bake the navigation again after moving something solid (see `CLAUDE.md`).

- **Clothes** are cut from the body models by `characters/tailor.gd`, so they move with the body. Run it with `--headless --path . -s characters/tailor.gd` after changing a cut. In code: `CharacterRig.wear()` puts on a kit (`kit_guard`, `kit_police`, `kit_heavy`, `kit_apron_*`, `kit_cap_*`), and `dress_down(coat, trousers, garment, look)` dresses someone from the street, with a face and hair picked by `look`.
- `levels/club/` has its own shaders: the dance floor, the mirror ball and the cones of the moving lights. `party.gd` runs all of them on the beat, slower and softer with Reduce flashing on.

**Lights that cast shadows are the expensive part.** Give a light shadows only when they will be noticed, and turn off Cast Shadow on small things.

`levels/look_test/look_test.tscn` is the small scene where this style was tried out. Open it and press F6 to walk around in third person. It is not part of the game.

## The city

Every place is part of a city that goes on past what you can reach. Old brick and concrete at the bottom, with what the future bolted on: metal pods, cable bundles, neon edges and giant screens. Towers full of lit windows behind that, and flying cars between them. Close a street with something that belongs there, such as a roadblock or a fence, never with a plain wall. Avoid bare boxes: round or bevel them, or use a mesh from `assets/`.

## Where the free art comes from

The fonts other than our own come from Google Fonts and may be used freely in a game, also a sold one: Chakra Petch (`menu`), Share Tech Mono (`readout`), Reenie Beanie (`handwriting`), Tilt Neon (`neon`), Limelight (`bank`) and Big Shoulders Stencil (`stencil`) under the Open Font License, and Special Elite (`typewriter`) under the Apache license. The licenses are in `assets/fonts/licenses/` and have to stay with the game.

Everything below is different:

All of it is CC0: free to use, change and sell, with no credit required.

- Bodies, hair and animations: Quaternius, *Universal Base Characters* and *Universal Animation Library* 1 and 2 (quaternius.com).
- Furniture and clutter in `assets/props/`: Poly Haven (polyhaven.com), 131 models with textures halved to 512 pixels. Each folder is named after its page there.
- Surface photos: ambientCG (ambientcg.com): Asphalt025C, Concrete042C, CorrugatedSteel007A, Leather026, Metal050C, MetalPlates003, MetalPlates013, Rubber004, Tiles133D, Bricks061, Bricks082C, Bricks097, Concrete035, PaintedPlaster006, 010, 016 and 017, and the tower fronts Facade018B, 020B, 022B, 023B and 025B. Per building, listed in `tools/maps/surfaces.py`: Carpet004, Carpet015, Concrete012, Concrete031, DiamondPlate005D, DiamondPlate008D, OfficeCeiling001, PaintedBricks002, PaintedBricks003, PaintedPlaster018, Planks037A, Rubber001, SheetMetal001, Terrazzo001, Terrazzo005, Tiles031, Tiles032, Tiles053, Tiles071, Tiles107, Tiles133C, Tiles136A, Tiles141, Travertine005, Travertine009, Wallpaper002C, WoodFloor041, WoodFloor052, WoodFloor064, WoodFloor070.
- **Each building has its own materials.** The pawn shop is worn wood, green tiles, stained wallpaper and flaking plaster. The bank is travertine, stone blocks, dark wood panels, carpet and terrazzo. The club is mortuary tiles, speckled rubber, painted brick and pressed metal. Do not mix them.
- Walls, windows, shutters and fire escapes of the buildings in `assets/buildings/`: Poly Haven kits, listed in `tools/README.md`. The metal pods, cables, neon and screens on them, and all vehicles, are made by our own scripts.
