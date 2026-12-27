extends Control
## How to play. Opens from every menu, or with F1. The role page is filled in
## from the role files, so it can't go out of date.

const PAGES := {
	"The job": """[b]Rob Ozmo's Moon Pawn and get everyone out.[/b]

1. Get in. The ship and the back door are in the back lot. There is also a front door, and an outside ramp to a locked roof hatch.
2. Open the safe in the office. Its loot is always needed.
3. Fill the ship with more loot. Look for the [b]ray gun cabinet[/b], the [b]display cases[/b] and the [b]till[/b] downstairs, and two [b]boxes[/b] upstairs. Bigger crews need more bags.
4. Drop each bag on the [b]mint landing pad[/b] by the ship.
5. When enough bags are in, everyone stands on the mint landing pad to leave.

[b]Ways into the safe:[/b] crack it, blow it open, tear it out, force it, find the code upstairs, or take the key from the guard's belt. Some of these need a certain role.""",
	"Controls": """[b]WASD[/b] and [b]mouse[/b]: move and look
[b]Shift[/b]: sprint (loud)
[b]Ctrl[/b] or [b]C[/b]: crouch (quiet, and harder to spot)
[b]Space[/b]: jump
[b]E[/b]: use what you are looking at. Hold it if the prompt says Hold.
[b]F[/b]: your role's special move or gear, when a prompt shows it
[b]G[/b]: drop what you carry
[b]Esc[/b]: free the mouse, or leave the game
[b]F1[/b]: this screen. The game keeps running behind it.""",
	"Getting caught": """[b]Being noticed.[/b] The bar in the middle of the screen fills while a guard or camera can see you. Get out of sight before it is full. Guards also hear sprinting, forcing and falling loot.

[b]Heat[/b] is in the top right corner.
[b]Clean:[/b] all quiet.
[b]Suspicious:[/b] the guard walks faster and spots you faster. It cools down if you lie low.
[b]Alarm:[/b] the back shutter drops and police come to the front. Raise the shutter at the security panel by the back door.

[b]Caught by the guard:[/b] you drop your loot and go back to the ship.
[b]Arrested by police:[/b] you wait out front until a teammate holds E on you. If everyone is arrested, the heist fails.""",
	"Roles": "",
	"Playing together": """[b]Host:[/b] click Host. Your address is in the top left corner.
[b]Same network:[/b] friends type that address and click Join. If Windows Firewall asks, allow the game.
[b]Over the internet:[/b] everyone uses a VPN such as Tailscale, or the host forwards UDP port 7777.

Up to four people can play, and people can join while a heist is running. There can be one of each role, and any number of plain Crew.

Only the host can start the heist or play again. If the host leaves, the game ends for everyone.""",
}

@onready var tabs: TabContainer = %Tabs


func _ready() -> void:
	for title: String in PAGES:
		var page := RichTextLabel.new()
		page.name = title
		page.bbcode_enabled = true
		page.text = PAGES[title] if PAGES[title] else _role_page()
		page.add_theme_constant_override("line_separation", 4)
		tabs.add_child(page)
	%CloseButton.pressed.connect(hide)


func _role_page() -> String:
	var parts := PackedStringArray()
	for id in Roles.ALL:
		var role := Roles.find(id)
		parts.append("[b]%s[/b]\n%s" % [role.display_name, role.tips])
	return "\n\n".join(parts)
