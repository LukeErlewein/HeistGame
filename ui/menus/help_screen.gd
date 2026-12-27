extends Control
## How to play. Opens from every menu, or with F1. The role page is filled in
## from the role files, so it can't go out of date.

const PAGES := {
	"The hideout": """[b]Everyone starts here, and comes back after each job.[/b]

[b]Table:[/b] the host picks the job. Anyone can buy preparations with the crew's money. They last one job.
[b]Lockers:[/b] pick your role.
[b]Weapon wall:[/b] pick weapons and a gadget. Try them at the shooting range.
[b]Workbench:[/b] buy upgrades that last, for the whole crew.
[b]Moth[/b] sits at the desk by the range. Ask them about the job.
[b]Van:[/b] the host starts the job here.

[b]Dares:[/b] each job has three side bets, such as never setting off the alarm. They are in the top right corner during the job, and crossed out once they are lost. Each one you keep pays extra.

[b]Money:[/b] every bag in the van when you leave pays. The bullion, the bearer bonds and chips, the master tapes and the safe's bag are worth the most. Harder jobs pay more. A failed job pays nothing. The money is saved on the host's computer.""",
	"The job": """[b]Take what the job asks for and get everyone out.[/b]

1. Look around first. Without a mask you are a customer, and nobody minds you in public areas.
2. Get what the job asks for. It is in the office [b]safe[/b], in the [b]vault[/b], or somewhere in the building.
3. Every extra bag pays. Bigger crews need more bags.
4. Drop each bag on the [b]green loading pad[/b] behind the van.
5. When enough bags are in, everyone stands on the pad to leave.

[b]The safe:[/b] work the dial, blow it open, tear it out, force it, find the code, or take the key from a guard's belt. Some of these need a certain role.

[b]The vault[/b] has more than one way in, in every building:
[b]Safecracker:[/b] open the door by its dial, or plant a charge on the door, a grating or a weak wall.
[b]Muscle:[/b] find the weak wall and break through it. Look for cracks.
[b]Driver:[/b] pull a grating or a wall out with the van's winch.
[b]Ghost:[/b] crawl through the air duct, drop in, and pull the emergency release.
[b]Hacker:[/b] plug into a network socket, find a camera that sees the vault, and open it from there.
[b]Grifter:[/b] record the owner's voice, then speak to the vault with it.
[b]Anyone:[/b] set up the drill (loud, and it jams), or find the combination in the letters lying around.

[b]Lasers:[/b] step over the low ones, duck under the high ones, and time the ones that blink.
[b]The fuse box[/b] cuts the power for a while, once: no cameras, no lasers, and guards see badly. One of them comes to look.""",
	"Ozmo's Pawn": """[b]A pawn shop on a street corner.[/b] The van waits in the yard behind it.

[b]Ways in:[/b] the corner door, the side door in the market lane, the workshop's roller door, the yard, the storm drain, or over the terrace and the roof.
[b]Shop:[/b] two floors high, with a gallery. The till, the display cases and the gun cabinet.
[b]Back:[/b] hall, office with the safe, store room and a small clinic. The fuse box is here.
[b]Upstairs:[/b] Ozmo's flat. He sleeps lightly. If he wakes, he runs to the phone. Threaten him, then tie him up. Hurting him costs you his doctor's bill.
[b]Workshop:[/b] half a floor lower, on the west side. The stairs to the basement start here.
[b]Basement:[/b] a corridor with lasers, then the vault.
[b]Duct:[/b] between the back hall and the office, down into the vault.
[b]Weak wall:[/b] behind the vault, in the storm drain.
[b]The boss[/b] is the clerk at the counter.""",
	"The bank": """[b]The Last National Bank[/b] is an eight-sided hall with offices around it. The van waits behind it.

[b]Ways in:[/b] the front doors, the cash machine hall, the staff door in the west alley, the back shutter, the truck dock, or the stairs in the east alley up to the terrace.
[b]Hall:[/b] the floor in the middle is glass. The vault is right under it. The guard here has the safe key.
[b]Cash office:[/b] behind the counter, with the cashiers' money and the payroll.
[b]Corridor behind the hall:[/b] security, the server room with the fuse box, and the stairs down.
[b]Upstairs:[/b] the manager's office with the safe, and the boardroom. The gallery is reached from the hall.
[b]Below:[/b] a ring around the vault, with lasers, and an archive of seized goods.
[b]Cash stair:[/b] from the truck dock straight to the grating on the vault's east side. The winch reaches it.
[b]Duct:[/b] in the closet at the east end of the corridor.
[b]Weak wall:[/b] on the south side of the vault, away from the door.
[b]The boss[/b] is the manager, D. Crake, upstairs.""",
	"The Flatline": """[b]A club in the old city mortuary.[/b] The dance floor is the bottom of a round lecture theater. The van waits in the yard behind it.

[b]Loud music:[/b] while it plays, noise in the theater carries less than a third as far. It stops with the alarm or the power.
[b]Dancing:[/b] stand still on the dance floor without a mask. Heat falls faster for everyone who dances.
[b]Ways in:[/b] the door on the corner, the staff door in the west alley, the stage door in the east alley, the loading door in the yard, or the stairs to the roof and the lighting catwalk.
[b]Theater:[/b] three tiers down to the dance floor, with the stage on the far side. The bar is on the east side. The guard here has the safe key.
[b]Foyer:[/b] the cloakroom with the door money and the lost property, and the toilets.
[b]Staff corridor:[/b] security, the office with the safe, and the loading room.
[b]Behind the stage:[/b] a stair goes down to the cold rooms: dressing room, plant room with the fuse box, and the cold store, which is the vault.
[b]Hearse ramp:[/b] in the yard, down to the old gate of the cold store. The winch reaches it.
[b]Duct:[/b] in the closet beside the toilets.
[b]Weak wall:[/b] on the west side of the cold store.
[b]The boss[/b] is the owner, S. Voss, on the balcony above the stage.""",
	"Casing": """[b]You start as a customer.[/b] Your visor is up and nobody minds you in the places where customers belong: the shop floor, the lobby, the street and the lot behind the building. The line above your health says what others think of you.

[b]Staff areas[/b] are different. Without a mask you look lost there: guards take longer to be sure, but they do notice.
[b]What gives you away anywhere:[/b] a mask, a weapon in your hands, loot on your back, crouching, or working on something.
[b]{mask}[/b] puts the mask on or takes it off. Take it off out of sight and you are a customer again, unless your face is known.
[b]Your face:[/b] if they catch you doing something without a mask, they remember you. Guards know you for the rest of the job, and it costs hush money at the end.

[b]Customers and clerks[/b] who see a mask or a weapon freeze, run, and call the police. Hold them up: point yourself at them and press [b]{shout}[/b]. On the floor they stay put for a while. Tie them up with [b]{interact}[/b] and they are hostages.
[b]Hostages[/b] slow the police down. While the alarm is on, hold [b]{gear}[/b] on one to let them go in return for more time, or for an arrested teammate.
Hurting bystanders costs you their doctor's bill.""",
	"Your display": """[b]The display in your eye.[/b] Everyone in the crew has an implant that shows what matters.
[b]Top:[/b] a compass with the van and your crew, and what to do next. The heat is on the left, the take and the dares on the right.
[b]Left:[/b] the last things that happened. [b]Bottom:[/b] your health, your weapon, and how you look to others.
[b]Look at a person, a camera or loot[/b] for a moment to scan it: who they are, what they are doing, and what it is worth.
[b]The ring round the crosshair[/b] closes while someone is noticing you.
If the display moves too much for you, turn off Floating display in the settings.""",
	"Controls": """[b]{move_forward}, {move_left}, {move_back}, {move_right}[/b] and [b]mouse[/b]: move and look
[b]{sprint}[/b]: sprint (loud)
[b]{crouch}[/b]: crouch (quiet, and harder to spot)
[b]{jump}[/b]: jump
[b]{interact}[/b]: use what you are looking at. Hold it if the prompt says Hold.
[b]{gear}[/b]: your role's special move or gear, when a prompt shows it
[b]{power}[/b]: your role's power, such as the Ghost's Fade
[b]{mask}[/b]: mask on or off
[b]{shout}[/b]: shout. With a mask on, people get down.
[b]{mark}[/b]: point out what you look at. The whole crew sees the mark, through walls too.
[b]{drop}[/b]: drop what you carry. Hold it to throw a bag.
[b]{flashlight}[/b]: flashlight on or off. Guards notice it.
[b]{weapon_main}[/b] and [b]{weapon_sidearm}[/b]: take out your main weapon or sidearm. [b]{holster}[/b]: put it away
[b]{fire}[/b], [b]{aim}[/b], [b]{reload}[/b]: shoot, aim, reload
[b]{gadget}[/b]: use your gadget
[b]Esc[/b]: free the mouse, change settings, or leave the game
[b]{help}[/b]: this screen. The game keeps running behind it.

Change any of these keys under [b]Settings[/b], in the main menu or after pressing Esc. That is also where sound, graphics and accessibility are.""",
	"Weapons": """[b]Before the heist,[/b] pick a main weapon, a sidearm and a gadget at the [b]weapon wall[/b] in the hideout. Some belong to one role only.

[b]Quiet or loud.[/b] Darts, bolts, the crowbar and the Ghost's Hush make little noise. Any other gun sets off the alarm, and from then on guards and police shoot back. Each police assault is bigger than the last.

[b]Kinds of police.[/b] The [b]heavy[/b] is slow and tough: aim for the head. The [b]shield[/b] can't be hurt much from the front: get around it. The [b]spark[/b] has glowing coils on its back and shocks anyone within 9 meters.

[b]Recoil[/b] pushes your aim up, and the crosshair opens while you fire. Short bursts, aiming and crouching all help.

[b]Broken guards.[/b] Another guard who finds one raises the heat. A moment after a guard breaks, their radio calls: hold {gear} next to them to answer it, or the heat rises.

[b]Ammo:[/b] broken guards and officers drop some. Walk over it.

[b]Health and armor[/b] are in the bottom left corner. When health runs out you are down: a teammate can hold {interact} on you within 45 seconds. After that the police take you out front.

You can't shoot while you carry a bag. Shots also open display cases and break cameras.""",
	"Getting caught": """[b]Being noticed.[/b] The ring round the crosshair closes while a guard or camera can see you. Get out of sight before it is full. Guards also hear sprinting, forcing and falling loot.

[b]The uniform.[/b] A spare guard uniform hangs in the break room at Ozmo's, by the staff entrance at the bank, and in the security room at The Flatline. One player can wear it, and guards and cameras ignore them. Running, crouching, loot, your light, working on something, or standing right in front of a guard makes them look twice. Once someone recognizes you, or you fire a weapon, it is useless. It never fools the police.

[b]Heat[/b] is in the top left corner.
[b]Clean:[/b] all quiet.
[b]Suspicious:[/b] the guard walks faster and spots you faster. It cools down if you lie low.
[b]Alarm:[/b] the back shutter drops and police come to the front. Raise the shutter at the security panel beside it.

[b]Caught by the guard:[/b] you drop your loot and go back to the van.
[b]Arrested by police:[/b] you wait out front until a teammate uses {interact} on you. If everyone is arrested, the heist fails.""",
	"Roles": "",
	"Playing together": """[b]Host:[/b] click Host. Your address is in the top left corner of the hideout.
[b]Same network:[/b] friends type that address and click Join. If Windows Firewall asks, allow the game.
[b]Over the internet:[/b] everyone uses a VPN such as Tailscale, or the host forwards UDP port 7777.

Up to four people can play, and people can join while a heist is running. There can be one of each role, and any number of plain Crew.

Only the host can pick the job, start it, or go back to the hideout. If the host leaves, the game ends for everyone.""",
}

@onready var tabs: TabContainer = %Tabs


func _ready() -> void:
	for title: String in PAGES.keys() + ["Stories"]:
		var page := RichTextLabel.new()
		page.name = title
		page.bbcode_enabled = true
		page.add_theme_constant_override("line_separation", 4)
		tabs.add_child(page)
	%CloseButton.pressed.connect(hide)
	visibility_changed.connect(_fill_in)
	resized.connect(_fit)
	_fill_in()
	_fit()


## Again each time it opens, because keys can change.
func _fill_in() -> void:
	for title: String in PAGES:
		tabs.get_node(title).text = Settings.with_keys(PAGES[title] if PAGES[title] else _role_page())
	tabs.get_node("Stories").text = _stories_page()


func _fit() -> void:
	tabs.custom_minimum_size = Vector2(820, 490).min(size - Vector2(90, 150))


func _role_page() -> String:
	var parts := PackedStringArray()
	for id in Roles.ALL:
		var role := Roles.find(id)
		parts.append("[b]%s: %s[/b]\n%s" % [role.display_name, role.motto, role.tips])
		if role.perks():
			parts.append(("+ " + "\n+ ".join(role.perks())).replace("+ +", "+"))
	return "\n\n".join(parts)


## Everything the crew has read on this job.
func _stories_page() -> String:
	var parts := PackedStringArray(["[b]Every place has a story.[/b] Letters, tapes and photos with a small amber light can be read. Find all the clues of a story and there is something you can do with it: send the guards away, open a vault. The crew shares what it finds. Read everything in one place and a newspaper pays %s for it." % Jobs.money(Stories.SCOOP)])
	var heist := get_tree().get_first_node_in_group("heist")
	for id in heist.clues if heist else []:
		if id in Stories.CLUES:
			parts.append("[b]%s[/b]\n%s" % [Stories.CLUES[id].title, Stories.CLUES[id].text])
	return "\n\n".join(parts)
