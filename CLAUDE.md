# Heist Game

First-person co-op heist game for 4 players. Godot 4.8 standard, GDScript.
Game design is in `docs/design.md`. Folder layout and controls are in `README.md`.

The owner knows Python and Git but is new to Godot: briefly explain Godot-specific things as they come up.

## Working rules

- One prototype step at a time (list in `docs/design.md`). Agree on a short plan before building a step.
- Each step must work in multiplayer, including for someone who joins late.
- Keep a scene and its script together in its feature folder.
- Follow `docs/art-style.md`: wet cyberpunk city, dark steel, and light in amber, acid green and hot red. No pink, purple or cyan. Each font has its own job, see the list there. Ask before adding plugins or outside assets.
- Run the game and check for errors before saying something works. Say what couldn't be tested.
- Say when to close or reload Godot before changing files it has open. The editor can overwrite outside changes to open scenes and `project.godot`.
- Commit after each working step.
- Allowed since December 2026: weapons, a hideout, bigger maps, money, more jobs. Still not: Steam.

## Multiplayer

- The host is player and server in one (peer id 1). ENet, UDP port 7777.
- `autoload/network.gd` (`Network`) owns hosting, joining and leaving. Use its `session_started` and `session_ended` signals.
- Only the host spawns players, through `PlayerSpawner` in `main/main.tscn`. Player nodes are named after their peer id. `slot` (0-3) sets color and spawn point.
- Each player has authority over their own movement. `MultiplayerSynchronizer` sends the `net_*` properties; other machines glide towards them.
- Shared things (safe, loot, guards, heat, objectives) belong to the host. Clients send a request by RPC. The host checks it (sender, distance, state) and decides.
- Don't send lasting state only by RPC: late joiners miss past RPCs. Use a synchronizer with spawn sync on, or a MultiplayerSpawner.
- `main.tscn` stays loaded between sessions, so shared state must be reset when a session ends.

## Heist

- `heist/heist.gd` (`Heist` in `main.tscn`) runs the objective, the win and the restart. `_reset()` also runs when a session ends: put new shared state back there.
- To make something usable, add an `Interactable` child to a physics body and connect `interacted`, which fires on the host only. `player/interactor.gd` does the aiming, requests and host checks.
- For several ways to use one thing, fill the Interactable's `options` with `UseOption` resources: key (`interact` E or `gear` F), hold time, allowed roles, noise. The first allowed option per key wins. `interacted` passes the option id.
- `Heist.started` is false in the hideout, where players can walk around and shoot too (`Heist.in_hideout()`). Check `player.can_act()` before letting a player do anything.
- `loot_bag.gd` also runs the torn-out safe (`is_safe`).
- `safe.gd` and `loot_bag.gd` are the pattern for synced shared state.
- Physics layers: 1 World, 2 Players, 3 Loot, 4 Guards, 5 Glass (solid, but guards see through it). Players walk through each other, so nobody blocks a doorway.

## Sites

- Each place to rob has `levels/site.gd` (`Site`) on its root, which points at its safe, van, guards and so on. All sites are always loaded, 150 m apart, and listed in `Heist.sites`. A job's `site` is the node name.
- `Heist.safe`, `.shutter`, `.escape_zone` and the rest always mean the site in play. Use `heist.here(group)` instead of `get_nodes_in_group` when the other site must not count.
- **The three maps are written by Python scripts in `tools/maps/`** (see `tools/README.md`). Change the script and run it: edits in the scenes themselves get lost. `python tools/maps/bank.py` prints anything that sticks into a wall or blocks a door. Keep that at 0, then bake the navmesh.
- A site is `shell.tscn` (walls and furniture), `outside.tscn` (street and yard, with the invisible walls) and the scene with everything that does something. `far_city.tscn` is the skyline.
- Positions in the scripts are meters from the middle of the site. +Z is the street, -Z the yard. Things face "S" (+Z), "E", "N", "W" or degrees.
- Every site needs a way into the vault for each role: `WaysIn` (weak wall, grating for the winch, duct, sockets), a camera that sees the vault door, a `Winch` on the van, and one customer with `boss`.
- Signs and papers say what a real one would say. No jokes on walls.
- `levels/shared/traffic.gd` and `passerby.gd` move cars, trains and people nobody can reach. They run on each machine by themselves and are not synced: never let gameplay depend on them. Passers-by run away during an alarm.

## Stories

- All texts are in `story/stories.gd`. A story has clues (`story/clue/clue.tscn`) and one payoff: a `story/lead_prop/lead_prop.tscn`, or the vault's combination.
- `Heist.clues` holds what was read, plus `used_<story>`. It is synced, so clues and props need no synchronizer.
- The plot: Ozmo sells what the bank repossesses. Its manager, Delphine Crake, wants her own vault robbed and Ozmo blamed. She is the client on the crew's job board. New texts must fit that.
- Keep clues where a player can stand and look at them. Check it in the game.

## Uniforms

- Each site has one `interactables/disguise/disguise.tscn` in the group `disguises`. `wearer` and `blown` are the host's.
- Anything that looks for players asks `heist.fools(player, distance)` first, and calls `heist.blow_cover(player)` when it recognizes them. What gives a player away is in `Player.looks_suspicious()`.

## Hideout, jobs and money

- `hideout/hideout.tscn` sits 150 m from the shop in `main.tscn`. `Heist.home_of(slot)` says where a player belongs: hideout, or by the van. Only the place in use is drawn.
- Things there use an Interactable with `for_me_only`, which emits `used_here` on the user's own machine and opens the crew screen on a tab.
- Jobs are `heist/jobs/*.tres`, listed in `jobs.gd` with what each bag is worth (by its `contents`) and the preparations. New loot needs a line in `WORTH`. Preparations take effect in `Heist._use_prep()`, or where something asks `heist.has_prep()`.
- The crew fund is saved by `heist/crew_fund.gd` on the host only. A test must pass `--settings=user://test_x.cfg`, or it changes the player's real money.

## Roles

- Each role is a `Role` resource (`roles/<role>/<role>.tres`), listed in `roles/roles.gd`. Ids: `safecracker`, `muscle`, `hacker`, `ghost`, `grifter`, `driver`, `crew` (no specialty).
- `Heist.roles` maps peer id to role id. Assign a new dictionary to change it. One of each role, any number of `crew`. Late joiners pick before they can play.
- Don't preload role files from `role.gd`: they need that script first, so they load empty.
- `equipment/gear/breaching_charge/` calls `blast()` on whatever it is planted on.

## What only one role can do

- `interactables/breach/` is a weak wall, grating or duct (`kind`). `by_hand` and `by_winch` say who may open it.
- `player/dial.gd`: the Safecracker's dial. `player/netrunner.gd`: the Hacker in the cameras, with `net_use()` on whatever a camera sees. `interactables/winch/`: the Driver's cable. `player.climb_reach()`: how high someone climbs. Customers with `boss` give the Grifter a voice (`Heist.voice`).
- `vault_door.gd` has an emergency release on the inside.

## Weapons and health

- Each weapon or gadget is a `Weapon` resource, `equipment/weapons/<id>/<id>.tres` or in its `equipment/gear/` folder, listed in `equipment/weapons/weapons.gd`. Models hold the grip at the origin, point along -Z, and have the markers `Muzzle`, `Sight` and `Left`.
- `Heist.loadouts` holds what people asked for. Read `Heist.loadout_of(id)`, which is always legal for their role.
- `player/arms.gd` is what a player holds. `net_hands` is synced. The shooter's own machine finds what was hit, the host checks and applies it through `take_hit(player, weapon, point)`. Give anything that can be shot that function.
- `Heist.on_shot()` makes noise. `Weapon.is_loud()` sets `Heist.gunfire`: alarm, guards shoot back, bigger police waves.
- `player/vitals.gd` is health, armor, being down. Host only: `take_damage()`, `heal()`, `revive()`.
- Things that gadgets put in the world are in `Heist.GEAR` and spawn through `GearSpawner`. `SmokeBomb.blocks()` tells whether a cloud is in the way.
- `ui/menus/arsenal.gd` lists it all by itself. `ui/hud/combat_hud.gd` shows health and ammo.

## Guidance for players

- The HUD: panels under `Eye/Lens` in `ui/hud/heist_hud.tscn` are drawn 30 times a second into a SubViewport, and `lens.gdshader` bends them. Draw them with `HudDraw` (`plate`, `blocks`, `tilt`, `stream`). What sticks to something in the world (`marks.gd`, `sight.gd`, `scan.gd`) stays outside the lens. Everything must stay readable with `hud_float` off.
- `ui/hud/tips.gd`: hints shown the first time something happens. `ui/menus/help_screen.gd`: the F1 pages. `crew_screen.gd`: the briefing. Role tips are `tips` in each role file.
- When rules, keys or loot change, update these and `docs/how-to-play.md`.

- Never write a key name in text for players: use `{interact}`, `{gear}`, `{drop}` and so on with `Settings.with_keys()`, because keys can be changed.

## Settings and sound

- `autoload/settings.gd` (`Settings`): per-computer choices, saved in `user://settings.cfg`. Add a line to `PAGES` and the screen builds the control. Read with `get_value()`, react to `changed`, or handle it in `_apply()`.
- It applies shadows, effects and brightness to lights and WorldEnvironments as they enter the tree. Rain and steam are in the group `weather`, which Plain picture hides.
- Launch with `-- --settings=user://other.cfg` to give a test window its own settings.
- `autoload/sound.gd` (`Sound`): `play("id")`, `play_at("id", position)`, `loop("id", parent)`. Every sound is in `SOUNDS` with its volume, range, bus and caption. Give anything that matters a caption.
- Sounds are never sent over the network. Play them where synced state changes (a setter), so every machine makes its own. `Sound.hush()` mutes the level while state is being put in place, such as for late joiners.
- `heist/heist_sounds.gd` runs music, alarm and sirens. Buses are in `default_bus_layout.tres`.
- All audio is made by `assets/audio/make_sounds.py`. Edit that, not the .wav files.

## Cameras, key and loot

- Cameras are in the `cameras` group. The host runs them; `Heist` turns `active` on and adds heat on `spotted`. They share the guards' `noticed` format, so the HUD meter reads both.
- `interactables/safe_key/` is on the guard, with a player (`holder_id`) or on the floor. It drops where its holder was caught or left.
- Winning takes `Heist.bags_needed()` bags (crew size + `extra_bags`), one of them from the safe. A bag's `contents` names it. Empty means it is from the safe.
- `interactables/loot_case/` is a lockable box with one bag. Cases in the `loot_cases` group are found and reset by `Heist`.
- A guard's silent takedown sets `went_down_quietly`, which adds no heat.

- `interactables/vault_door/`, `laser_gate/` and `locked_door/` are in the group `heist_extras`: `Heist` gives them `heist`, calls `reset()`, and listens to `trouble(heat)` and `charge_planted` if they have them. New gadgets in a level only need that group.

## Ozmo, power and noise

- Anything that can hear is in the group `ears` and has `hear(where, radius)`. Make noise with `call_group("ears", "hear", ...)`.
- `npcs/civilians/ozmo/` runs from the bed to `OzmoPhone` in a straight line, so keep that line free of furniture. `Heist.fines` comes off the take.
- `interactables/fuse_box/` turns off every light and `glow_white` tube inside its `inside` box, found when it goes off. Lights under a node with a script look after themselves.

## Heat, police and arrests

- `heist/heat.gd` (`Heist/Heat`): host calls `add()` or `raise_alarm()`. `value`, `level` and `alarm_raised` are synced. After an alarm, heat never drops below Suspicious.
- `Heist` connects guard signals to heat in `_watch()`, and drives the shutter, alarm lights and police from the level.
- `heist/police.gd` spawns officers. `npcs/police/officer.tscn` inherits the guard scene with `arrests` on. Officers are in the `guards` group too.
- `Heist.arrested` holds peer ids. Always assign a new array. `Heist.result` is NONE, ESCAPED or FAILED.
- The back shutter's collider must stay enabled in the editor: the navigation bake leaves a gap there, and the shutter's NavigationLink3D bridges it while open.

## Guard

- `npcs/guards/guard.gd` thinks on the host only, and only while `Heist` sets `active`. `state` and `noticed` (peer id -> 0 to 1) are synced.
- To make a noise, on the host: `get_tree().call_group("guards", "hear", position, radius)`.
- Patrol routes are the children of `PatrolRoutes` in the level. One is picked at random per heist.
- **After moving walls or solid props, bake again:** select `Navigation` in the site's scene, click Bake NavigationMesh, and save.
- Guards ignore players within 2 m of their own spawn point.

## Level

- Each child of a `shell.tscn` is a room, and `merge_meshes.gd` joins its meshes by material when it loads.
- The sky, fog and glow are in `main/night.tres`, for all sites.
- Lamps that belong to a sign only shine away from the wall (`glare()` in `kit.py`), so light doesn't leak through.
- People are a `CharacterRig` at `Body/Rig` in the player and guard scenes. A child of the rig with `bone` in its metadata is worn on that bone. Player gear named `<role id>_...` shows only for that role.
- Bodies are only for show: animations follow how far someone really moved, so nothing about them is synced.

## Running it

- From Godot: F5. Use Debug > Customize Run Instances for several windows.
- Launch arguments that skip the menu: `-- --host` and `-- --join=127.0.0.1`.
- From a terminal, use the `_console.exe` build so output is visible. Add `--headless` for no window. The mouse can't be captured then, so `has_control()` is always false.
- After adding a `class_name` or new script outside the editor, run once with `--headless --import`.
