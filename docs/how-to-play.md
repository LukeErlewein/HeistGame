# How to play

You and up to three friends rob Ozmo's Moon Pawn. Get enough bags of loot into the ship, then get everyone out. The game explains itself as you go, and **F1** opens a help screen at any time.

## The job

1. **Pick roles.** There can be one of each, and any number of plain Crew.
2. **Get in.** You start in the back lot by the ship. There is a back door, a front door, and an outside ramp up to a locked roof hatch.
3. **Open the safe** in the office. Its loot is always needed.
4. **Fill the ship.** Drop bags on the mint landing pad with G.
5. **Leave.** Once enough bags are in, everyone stands on the landing pad.

| Players | Bags needed, out of 7 |
|---|---|
| 1 | 3 |
| 2 | 4 |
| 3 | 5 |
| 4 | 6 |

Extra bags are for showing off: try to empty the place.

## Controls

Every key except Esc can be changed under **Settings**.

| Key | Action |
|---|---|
| WASD, mouse | Move, look |
| Shift | Sprint. Loud. |
| Ctrl or C | Crouch. Quiet, and guards notice you more slowly. |
| Space | Jump |
| E | Use what you are looking at |
| F | Your role's special move, when a prompt shows it |
| G | Drop what you carry |
| F1 | Help |
| Esc | Free the mouse, change settings, leave the game |

## Where the loot is

| Loot | Where | Ways in |
|---|---|---|
| Safe | Office, ground floor | See below |
| Guns | Ray gun cabinet behind the counter | Hacker 5 s, Muscle 3 s (loud), charge, anyone 20 s (noisy) |
| Moon clocks, star gems | On the two display cases in the shop | Safecracker or Ghost 3 s, Muscle 1 s (loud), anyone 8 s (noisy) |
| Till money | Till on the counter | Same |
| Savings, heirlooms | Two boxes upstairs | Same |

### Ways into the safe

| How | Who | Time | Noise |
|---|---|---|---|
| Crack it | Safecracker | 6 s | Silent |
| Breaching charge | Safecracker, once | 2 s, then a 4 s fuse | Very loud |
| Tear it out and carry it | Muscle | 4 s | Loud |
| The code, from a note upstairs | Anyone | 3 s | Silent |
| The key, from the guard's belt | Anyone who has it | 3 s | Silent |
| Force it | Anyone | 20 s | Noisy |

## Roles

- **Safecracker:** cracks the safe, picks cases fast, and has one breaching charge for the safe, the ray gun cabinet or the back shutter.
- **Muscle:** tears out the safe, smashes cases and cameras, carries bags fastest, shoves guards, and lifts the shutter.
- **Hacker:** switches the cameras off for 45 seconds, opens the ray gun cabinet silently, and can delay the police once.
- **Ghost:** knocks the guard out from behind for 45 seconds, steals the safe key, picks cases and the roof hatch fast, and frees teammates fast.
- **Crew:** no specialty. Slower and noisier at most things.

## Staying out of trouble

- **The bar in the middle of the screen** fills while a guard or camera sees you. Break their line of sight before it is full.
- **Heat** is in the top right corner. It cools down while nothing happens.

| Heat | What happens |
|---|---|
| Clean | All quiet |
| Suspicious | The guard walks and spots you faster |
| Alarm | The back shutter drops and police come to the front |

- **Shutter down?** Raise it at the security panel by the back door, or leave through the front.
- **Caught by the guard:** you drop your loot and go back to the ship.
- **Arrested by police:** you wait out front until a teammate holds E on you. If everyone is arrested, the heist fails.

## What you hear

- The music builds as heat rises. A guard grunts when something bothers them, and there is a sharp sting when they give chase.
- Fast ticking means someone is about to notice you.
- Teammates' footsteps, bags, locks and banging carry through the shop. So do the guard's boots.

Playing without sound? Turn on **Captions for sounds** in the settings.

## Settings

Open **Settings** from the main menu, the crew screen, or by pressing Esc. Changes work at once and are saved on your computer.

| Tab | What is there |
|---|---|
| Graphics | Window, quality, picture detail, shadows, smooth edges, V-Sync, frame rate, field of view, brightness |
| Controls | Mouse speed, flipped view, hold or press once, every key |
| Sound | Volume for music, effects, background and menus, output device, one-ear sound |
| Accessibility | Text size, captions, dark text boxes, crosshair, color-blind warning colors, plain picture, fewer flashes, hints |

Game slow? Lower **Quality** first, then **Picture detail**.

## Tips for a first heist

- Watch the guard for one lap before you go in.
- Send one person upstairs early. The guard never goes there.
- Decide who carries. Someone with free hands can warn, distract or rescue.
- After a scare, wait outside until the heat drops.

## Joining a game

- **Same network:** the host clicks Host and reads out the address on the crew screen. Friends type it and click Join.
- **Over the internet:** everyone uses a VPN such as Tailscale, or the host forwards UDP port 7777.

| Problem | Try this |
|---|---|
| Joining fails | Check the address. If the host has several, try each one. |
| Still fails on the same network | On the host's computer, allow the game through Windows Firewall. |
| "Could not host" | Another copy is already hosting on that computer. Close it. |
| The game is full | Four people is the limit. |
| Everyone got dropped | The host left. The host's game is the server. |
