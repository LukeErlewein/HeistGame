# Art style: cyberpunk, in amber, acid green and hot red

A wet city at night. Dark steel, worn plates, puddles. Light comes from dirty amber lamps, acid green screens and hot red signs. Ozmo's is a rude junk shop full of second-hand limbs.

**Never:** pink, purple or cyan, clean white sci-fi rooms, standard sci-fi fonts.

| Color | Means |
|---|---|
| Amber | Lamps, trims, things you can open or carry |
| Acid green | Screens, the loading pad, hacking, "open" |
| Hot red | Danger, locks, guards' eyes, cameras |
| Cold white | Work lights and glass cases |

**Crew** wear leather and metal plates. The lights on their clothes and their name are in their own color: amber, green, white or red. Each role wears its own gear, so you can tell roles apart by shape: headphones and a tool roll (Safecracker), aerial and back screen (Hacker), hood and mantle (Ghost), shoulder plates (Muscle). **Guards** are chrome androids with one red eye. **Police** are black ones with lights on their heads.

## Making new things

- `assets/surfaces/` holds the materials: drag one onto a mesh. `glow_` ones shine. `parts_`, `armor`, `canvas` and `police_shell` are for things that move. The rest are for things that stay put, because their texture is fixed to the world.
- `characters/bevel_box.gd` (`BevelBox`) is a box with soft edges that catch the light. Pick it as a mesh.
- `characters/character_rig.gd` (`CharacterRig`) is a dressed, animated body. Call `move(speed)` every frame and `play_once("Interact")` for actions. To hang something on it, add it as a child with `bone` in its metadata, placed as if the body stood in a T-pose facing +Z.
- `characters/tailor.gd` cuts the jackets, plates and visors out of the bodies. Change its `PIECES` list, run Godot with `--headless --path . -s characters/tailor.gd`, and reopen the project.
- `art/shaders/` holds the wet road, the far buildings and the screens.
- `assets/fonts/make_font.py` draws both fonts. Edit a letter, then run `python assets/fonts/make_font.py`.
- `ui/theme.tres` styles every menu. HUD text uses its `HudLabel` type, titles use `TitleLabel`.
- `assets/props/` holds furniture: drag a `.gltf` file into a scene. It has no collision of its own.
- `levels/merge_meshes.gd` on a scene full of small pieces joins them when the level loads, so they draw fast.
- `levels/pawn_shop/dressing.tscn` holds everything in the level that is only for looks, and the lamps. After adding something solid, bake the navigation again (see `CLAUDE.md`).

**Lights that cast shadows are the expensive part.** Give a light shadows only when they will be noticed, and turn off Cast Shadow on small things.

`levels/look_test/look_test.tscn` is the small scene where this style was tried out. Open it and press F6 to walk around in third person. It is not part of the game.

## Where the free art comes from

All of it is CC0: free to use, change and sell, with no credit required.

- Bodies, hair and animations: Quaternius, *Universal Base Characters* and *Universal Animation Library* 1 and 2 (quaternius.com).
- Furniture and clutter in `assets/props/`: Poly Haven (polyhaven.com), 121 models with textures halved to 512 pixels. Each folder is named after its page there.
- Surface photos: ambientCG (ambientcg.com): Asphalt025C, Concrete042C, CorrugatedSteel007A, Leather026, Metal050C, MetalPlates003, MetalPlates013, Rubber004, Tiles133D.
