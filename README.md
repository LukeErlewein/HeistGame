# Heist Game prototype

A gray-box pawn shop that up to four people can rob together: open the safe, carry out the loot, and get everyone to the escape zone. A guard patrols the ground floor. If they catch you, you drop the loot and go back to the van.

Cameras watch the shop and the back hall. The gun cabinet holds extra loot, which you can leave behind.

Mistakes raise the heat. At Alarm, the back door shutter drops and police arrive at the front. Raise the shutter from the security panel. Police arrest people: hold E on an arrested teammate to free them. If everyone is arrested, the heist fails.
Made for Godot 4.8 (standard version).

## Test it alone

1. Open the project in Godot.
2. Choose **Debug > Customize Run Instances**, turn on **Enable Multiple Instances**, and set the count to 2 or more.
3. Press **F5**. Click **Host** in one window and **Join** in the others.

Everyone picks a role, then the host clicks **Start heist**.

To skip the menu, put `-- --host` in one instance's launch arguments and `-- --join=127.0.0.1` in the rest.

## Play with friends

- **Same network:** the host's address is in the top-left corner. Others type it in and click Join. Allow Godot through Windows Firewall if asked.
- **Over the internet:** the host has to forward UDP port 7777, or everyone can use a VPN such as Tailscale. Steam can replace this later.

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
| Esc | Free the mouse, leave the game |

## Where things are

Files are grouped by feature, so a scene and its script live in the same folder.

| Folder | What goes in it |
|---|---|
| `main/` | The starting scene: menus and player spawning |
| `autoload/` | Scripts that are always loaded, such as `network.gd` for hosting and joining |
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

Movement speeds are in the Inspector when `player/player.tscn` is open.

In `levels/pawn_shop/pawn_shop.tscn`, walls and floors are under `Building`. The nodes named `Hole...` cut the doorways and windows, so move one to move a doorway.

**Move or rename files inside Godot's FileSystem dock**, not in File Explorer, so Godot can update the paths for you.
