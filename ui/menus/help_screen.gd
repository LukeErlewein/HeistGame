extends Control
## How to play. Opens from every menu, or with F1. The role page is filled in
## from the role files, so it can't go out of date.

const PAGES := {
	"The hideout": """[b]Everyone starts here, and comes back after each job.[/b]

[b]Table:[/b] the host picks the job. Anyone can buy preparations with the crew's money. They last one job.
[b]Lockers:[/b] pick your role.
[b]Weapon wall:[/b] pick weapons and a gadget. Try them at the shooting range.
[b]Van:[/b] the host starts the job here.

[b]Money:[/b] every bag in the van when you leave pays. The gold, the relic and the safe's bag are worth the most. Harder jobs pay more. A failed job pays nothing. The money is saved on the host's computer.""",
	"The job": """[b]Take what the job asks for and get everyone out.[/b] This page is about Ozmo's Pawn. The bank has its own.

1. Get in. The van and the back door are in the back lot. There is also a front door, a locked staff door down the west lane, and outside stairs to a locked roof hatch.
2. Get what the job asks for: the bag from the office [b]safe[/b], the [b]gold[/b] in the vault, or both.
3. Fill the van with more loot. Every extra bag pays. Look for the [b]gun cabinet[/b], the [b]display cases[/b] and the [b]till[/b] downstairs, and two [b]boxes[/b] upstairs, a case in the [b]workshop[/b], and the [b]vault[/b] in the basement. Bigger crews need more bags.
4. Drop each bag on the [b]green loading pad[/b] by the van.
5. When enough bags are in, everyone stands on the green loading pad to leave.

[b]Ways into the safe:[/b] crack it, blow it open, tear it out, force it, find the code upstairs, or take the key from the guard's belt. Some of these need a certain role.

[b]The vault:[/b] get past the lasers (step over, duck under, or time it), then crack it, hack it, blow it, pry it, or set up the drill. The drill jams: kick it. The Hacker's camera switch turns the lasers off too.

[b]Ozmo[/b] sleeps upstairs. Noise wakes him, and then he calls the police. Threaten him, then tie him up. Shooting him costs you his doctor's bill.
[b]The fuse box[/b] in the back hall cuts the power for a while, once: no cameras, no lasers, and guards see badly. One of them comes to look.""",
	"The bank": """[b]The Last National Bank[/b] is the harder place. The van waits behind it.

[b]Ways in:[/b] the back door, the locked employee door on the west side, the front doors, or the cash machine room beside them.
[b]Lobby:[/b] teller cash and payroll behind the counter. This guard has the safe key.
[b]Manager's office:[/b] the safe and some bonds.
[b]Guard room:[/b] the fuse box. It joins the employee door to the office.
[b]Back rooms:[/b] the security panel and the archive, with the files.
[b]Vault:[/b] behind four sets of lasers. Bullion, diamonds and a stolen painting. Six deposit boxes on the walls hold loose cash that needs no bag.""",
	"Controls": """[b]{move_forward}, {move_left}, {move_back}, {move_right}[/b] and [b]mouse[/b]: move and look
[b]{sprint}[/b]: sprint (loud)
[b]{crouch}[/b]: crouch (quiet, and harder to spot)
[b]{jump}[/b]: jump
[b]{interact}[/b]: use what you are looking at. Hold it if the prompt says Hold.
[b]{gear}[/b]: your role's special move or gear, when a prompt shows it
[b]{drop}[/b]: drop what you carry. Hold it to throw a bag.
[b]{flashlight}[/b]: flashlight on or off. Guards notice it.
[b]{weapon_main}[/b] and [b]{weapon_sidearm}[/b]: take out your main weapon or sidearm. [b]{holster}[/b]: put it away
[b]{fire}[/b], [b]{aim}[/b], [b]{reload}[/b]: shoot, aim, reload
[b]{gadget}[/b]: use your gadget
[b]Esc[/b]: free the mouse, change settings, or leave the game
[b]{help}[/b]: this screen. The game keeps running behind it.

Change any of these keys under [b]Settings[/b], in the main menu or after pressing Esc. That is also where sound, graphics and accessibility are.""",
	"Weapons": """[b]Before the heist,[/b] pick a main weapon, a sidearm and a gadget at the [b]weapon wall[/b] in the hideout. Some belong to one role only.

[b]Quiet or loud.[/b] Darts, bolts, the crowbar and the Ghost's Hush make little noise. Any other gun sets off the alarm, and from then on guards and police shoot back. Each police wave is bigger than the last.

[b]Broken guards.[/b] Another guard who finds one raises the heat. A moment after a guard breaks, their radio calls: hold {gear} next to them to answer it, or the heat rises.

[b]Health and armor[/b] are in the bottom left corner. When health runs out you are down: a teammate can hold {interact} on you within 45 seconds. After that the police take you out front.

You can't shoot while you carry a bag. Shots also open display cases and break cameras.""",
	"Getting caught": """[b]Being noticed.[/b] The bar in the middle of the screen fills while a guard or camera can see you. Get out of sight before it is full. Guards also hear sprinting, forcing and falling loot.

[b]The uniform.[/b] A spare guard uniform hangs in the break room at Ozmo's and in the bank's guard room. One player can wear it, and guards and cameras ignore them. Running, crouching, loot, your light, working on something, or standing right in front of a guard makes them look twice. Once someone recognizes you, or you fire a weapon, it is useless. It never fools the police.

[b]Heat[/b] is in the top right corner.
[b]Clean:[/b] all quiet.
[b]Suspicious:[/b] the guard walks faster and spots you faster. It cools down if you lie low.
[b]Alarm:[/b] the back shutter drops and police come to the front. Raise the shutter at the security panel by the back door.

[b]Caught by the guard:[/b] you drop your loot and go back to the van.
[b]Arrested by police:[/b] you wait out front until a teammate uses {interact} on you. If everyone is arrested, the heist fails.""",
	"Roles": "",
	"Playing together": """[b]Host:[/b] click Host. Your address is in the top left corner.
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
		parts.append("[b]%s[/b]\n%s" % [role.display_name, role.tips])
	return "\n\n".join(parts)


## Everything the crew has read on this job.
func _stories_page() -> String:
	var parts := PackedStringArray(["[b]Every place has a story.[/b] Letters, tapes and photos with a small amber light can be read. Find all the clues of a story and there is something you can do with it: send the guards away, open a vault. The crew shares what it finds. Read everything in one place and a newspaper pays %s for it." % Jobs.money(Stories.SCOOP)])
	var heist := get_tree().get_first_node_in_group("heist")
	for id in heist.clues if heist else []:
		if id in Stories.CLUES:
			parts.append("[b]%s[/b]\n%s" % [Stories.CLUES[id].title, Stories.CLUES[id].text])
	return "\n\n".join(parts)
