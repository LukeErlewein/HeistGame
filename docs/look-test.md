# The look test: cyberpunk, in amber, acid green and hot red

A trial of the new style, not the real heist. Until it is approved, the game itself keeps the print style in `art-style.md`.

**Try it:** open `levels/look_test/look_test.tscn` and press F6 (Run Current Scene). WASD move, Shift run, Ctrl crouch, E use, F punch, V first person, Esc frees the mouse. It is for one player and has no networking. O opens the settings.

**Status:** approved as the look of the game. The hub comes next, then the rebuilt shop.

**The look:** wet streets, dark steel, worn plates. Light comes from dirty amber lamps, acid green screens and hot red signs. No pink, purple or cyan. People wear leather jackets and metal plates; guards are chrome androids with one red eye. Ozmo's stays a rude junk shop.

## How it is made

- `characters/character_rig.gd` (`CharacterRig`) is a dressed, animated body. Pick `kind` in the Inspector. Call `move(speed)` every frame and `play_once("Interact")` for actions. It matches the animation to the real speed so feet don't slide.
- `characters/tailor.gd` cuts the jackets, plates and visors out of the bodies. Change its `PIECES` list, then run Godot with `--headless --path . -s characters/tailor.gd`, and reopen the project.
- `characters/bevel_box.gd` (`BevelBox`) is a box with soft edges that catch the light. Pick it as a mesh.
- `assets/surfaces/` holds the materials. Those named `glow_` shine. `suit`, `jacket`, `trousers`, `boots`, `armor`, `android_*` are for bodies; the rest are for things that don't move.
- `art/shaders/` holds the wet road, the far buildings and the screens.

**Lights that cast shadows are the expensive part.** Give a light shadows only when they will be noticed, and turn off Cast Shadow on small things.

## Where the free art comes from

All of it is CC0: free to use, change and sell, with no credit required.

- Bodies, hair and animations: Quaternius, *Universal Base Characters* and *Universal Animation Library* 1 and 2 (quaternius.com).
- Surface photos: ambientCG (ambientcg.com): Asphalt025C, Concrete042C, CorrugatedSteel007A, Leather026, Metal050C, MetalPlates003, MetalPlates013, Rubber004, Tiles133D.
