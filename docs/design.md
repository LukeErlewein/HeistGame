# Game design

First-person co-op heists: Payday's action, Hitman's freedom of approach, and hero-shooter kits.
Your crew choice should change how a heist plays out.

## Decided

- 4 players, each in a different role. A special mode may allow duplicate roles later.
- Each role super-specializes in one thing. Other roles can dabble in it, but worse.
- Weapons are exclusive to each role.
- Every mission can be finished in several ways, depending on the crew.
- Set in a rainy cyberpunk city. Guards and police are androids. See `art-style.md`.
- Heat rises on a sliding scale, ending in a SWAT-style response.
- Money buys new weapons, new gear, and prep for the next heist.
- At least 7 levels in the final game, starting small and getting more grandiose.

## Suggested (open to change)

### Roles

| Role | Specialty | Weapons and gear |
|---|---|---|
| Hacker | Cameras, alarms, electronic locks | SMG, shock drones |
| Safecracker | Safes, mechanical locks, explosives | Shotgun, breaching charges |
| Grifter | Disguises, distracting and talking past people, hostages | Umbrella shotgun, decoy radios |
| Ghost | Climbing, vents, pickpocketing, silent takedowns | Suppressed pistol, crossbow, knife |
| Muscle | Crowd control, combat, heavy loot | LMG, riot shield |
| Driver | Vehicle, overwatch, escape routes | Marksman rifle |

Possible later roles: Chemist, Inside Man, Engineer, Animal Handler, Forger.

### One verb per role

Every vault can be opened in at least eight ways, and each role has one nobody else has.

| Role | Verb | Needs in the level |
|---|---|---|
| Safecracker | Feels the dial, plants charges | A vault door |
| Muscle | Breaks weak walls | `WeakWall`, on a side guards don't pass |
| Driver | Winches gratings and walls out | A grating within 30 m of the van |
| Ghost | Climbs and crawls | A duct that ends above the vault |
| Hacker | Plugs in and works what cameras see | Sockets, and a camera on the vault door |
| Grifter | Borrows the boss's voice | A person with `boss` on |

A new site needs all six. `docs/playtest.md` asks whether people find them.

### What makes a place

- One big room nobody forgets (the corner shop with its gallery, the hall over the vault, the dissecting theater), and small, crooked rooms around it.
- At least three heights, and a loop on each, so no plan is a straight line.
- Signs say what a real sign there would say. The story is in documents, never in jokes on the wall.

### Design rules

- Dabbling is slower, louder or riskier, not blocked.
- Build obstacles with 3-4 solutions instead of scripting a route per crew. Six roles make 15 possible crews, and all should be able to win.
- Every role needs something useful to do both quietly and loudly.
- Every role has a power on a timer and at least ten numbers or abilities of its own, all in its file in `roles/`. The game writes the lists players read from those numbers.
- Gear is mostly sidegrades.
- Randomize some details each run, such as guard routes and who holds the keycard.

### Heat

| Level | Name | What happens |
|---|---|---|
| 0 | Clean | |
| 1 | Suspicious | Guards investigate. Can fully cool down. |
| 2 | Alarm | Local cops. Can partly cool down. |
| 3 | SWAT | Breaches, power cut. Can only be delayed. |
| 4 | Manhunt | Heavy units. Get out. |

Heat should change the map, not just add enemies.

### Casing

The crew arrives as customers. Public places are safe until someone wears a mask, shows a weapon or acts strangely. Bystanders can call the police, or become hostages that buy time or teammates.

### Money

- Prep is used up on one heist. Weapons and gear are permanent.
- Failing loses the prep and loot, never weapons or gear.
- A shared crew fund pays for prep and for upgrades that help every role.
- Dares are side bets that give a reason to play a job again in another way.
- Most jobs start with one random surprise (`heist/twists.gd`), so the same plan does not work every time.
- The host picks how bad the night is (slow, busy, bad). A worse night means sharper guards and more, tougher police, and pays up to 2.25 times as much. Its numbers are in `heist/nights.gd`.

### Levels

Pawn shop, jewelry store, city bank, art museum, armored train, casino, federal gold reserve.

## Prototype

The question to answer: is robbing the same shop with a different crew actually fun?

1. [x] Gray-box shop and movement
2. [x] Multiplayer
3. [x] A safe that opens, a loot bag you can carry and drop, and an escape zone that ends the heist
4. [x] One guard who patrols, sees and hears
5. [x] Heat levels 0-2
6. [x] Safecracker and Muscle, who solve the same safe differently
7. [x] All six roles, each with a power
8. [x] Enough loot and guidance for a session of about five minutes (see `how-to-play.md`)
9. [x] Arsenal, shooting, health and bigger police waves
10. [x] Bigger pawn shop: workshop, basement, lasers and a vault
11. [ ] Playtest with four people (see `playtest.md`)

Also in: a hideout, money and preparations, seven jobs in three places (Ozmo's, a bank and a nightclub), a civilian who calls the police, a power cut, stories to find in each place that open new ways to do the job, and a guard uniform to sneak around in. Police come in assaults with heavies, shields and sparks. Also in: crew upgrades, dares and dropped ammo. Not yet: SWAT, Steam.
