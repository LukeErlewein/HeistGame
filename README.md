# Heist Game prototype

A pawn shop in a rainy cyberpunk city that up to four people can rob together. Open the safe, fill the van with loot, and get everyone out past a guard, cameras and the police. A heist is meant to last about five minutes.

**New here? Read [how to play](docs/how-to-play.md).** The game also has a briefing, hints, and a help screen on F1.

Made for Godot 4.8 (standard version).

## Test it alone

1. Open the project in Godot.
2. Choose **Debug > Customize Run Instances**, turn on **Enable Multiple Instances**, and set the count to 2 or more.
3. Press **F5**. Click **Host** in one window and **Join** in the others.

You start in the hideout: job table, lockers for roles, weapon wall, shooting range. The host starts the job at the van.

To skip the menu, put `-- --host` in one instance's launch arguments and `-- --join=127.0.0.1` in the rest.

## Play with friends

- **Same network:** the host's address is in the top-left corner. Others type it in and click Join. Allow Godot through Windows Firewall if asked.
- **Over the internet:** the host has to forward UDP port 7777, or everyone can use a VPN such as Tailscale. Steam can replace this later.

## Build a copy for friends

In Godot, choose **Project > Export**, pick **Windows**, click **Export Project** and save. By default it goes to `builds/windows/`, next to the project folder. Friends don't need Godot. Everyone needs the same build, so send a new one after each change.

## Controls

| Key | Action |
|---|---|
| WASD, mouse | Move, look |
| Shift | Sprint |
| Ctrl or C | Crouch |
| Space | Jump |
| E | Use what you are looking at |
| F | Your gear or special move, such as a breaching charge or a shove |
| G | Drop the loot |
| T | Flashlight |
| 1, 2, 3 | Main weapon, sidearm, put away |
| Mouse, R | Shoot, aim, reload |
| Q | Gadget |
| F1 | Help |
| Esc | Free the mouse, settings, leave the game |

## Where things are

Files are grouped by feature, so a scene and its script live in the same folder.

| Folder | What goes in it |
|---|---|
| `art/` | Shaders for the wet road, far buildings and screens. See `docs/art-style.md` |
| `main/` | The starting scene: menus and player spawning |
| `autoload/` | Scripts that are always loaded: `network.gd` for joining, `settings.gd` for settings, `sound.gd` for audio |
| `player/` | Movement, camera and syncing shared by every role |
| `roles/` | What makes each role different, one folder per role |
| `equipment/` | Weapons and gear |
| `heist/` | Rules of a heist: heat, objectives, escape |
| `interactables/` | Things players use: safes, doors, loot bags, panels |
| `npcs/` | Guards, civilians and police |
| `levels/` | One folder per heist |
| `ui/` | HUD and menu scenes |
| `assets/` | Art, audio and fonts shared across the game |
| `docs/` | Design notes |

Empty folders hold a hidden `.gitkeep` file so Git keeps them. Delete it once a folder has real files.

## Tune the game

Open the file in Godot, click the node, and change the number in the Inspector.

| To change | Open | Node and setting |
|---|---|---|
| Length of a heist | `heist/heist.tscn` | `Heist`, Extra Bags: bags needed on top of one per player |
| Where loot is | `levels/pawn_shop/pawn_shop.tscn` | `LootCases`: move or duplicate a case, then set its Contents and Title |
| How long things take, and noise | The scene in `interactables/` | `Interactable`, Options |
| Guard sight, speed, knockout time | `npcs/guards/guard.tscn` | `Guard` |
| How fast heat rises and cools | `heist/heist.tscn` | `Heat` |
| When police arrive, and how many | `heist/heist.tscn` | `Police` |
| Role speeds, descriptions, tips | `roles/<role>/<role>.tres` | The file itself |
| How loud a sound is, how far it carries, its caption | `autoload/sound.gd` | `SOUNDS` |
| The sounds and music themselves | `assets/audio/make_sounds.py` | Edit a sound, then run `python assets/audio/make_sounds.py` |
| Which settings there are | `autoload/settings.gd` | `PAGES` |
| Walking and sprinting speed | `player/player.tscn` | `Player` |

If you add loot, also update the words in `ui/menus/crew_screen.gd`, `ui/menus/help_screen.gd` and `docs/how-to-play.md`.

In `levels/pawn_shop/pawn_shop.tscn`, walls and floors are under `Building`. The nodes named `Hole...` cut the doorways and windows, so move one to move a doorway.

**Move or rename files inside Godot's FileSystem dock**, not in File Explorer, so Godot can update the paths for you.
