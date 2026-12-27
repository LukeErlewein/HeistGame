extends Control
## Pick a role before the heist. People who join a running heist see it too,
## and go straight in once they pick.

signal help_requested
signal settings_requested

const BRIEFING := """Rob Ozmo's Pawn tonight. Get %d of its %d bags of loot to the van, then get everyone out.

- One bag must come from the safe in the office.
- The rest: the gun cabinet, two display cases and the till, two boxes upstairs, parts in the workshop, and three cases in the basement vault.
- One guard walks the shop, another the workshop and basement. Cameras watch both.
- The safe code is written down somewhere upstairs. The guard carries the key.

Bigger crews need more bags. Agree on a plan: who opens the safe, who deals with the guard, and who carries?"""

@export var heist: Node

var _buttons: Dictionary[StringName, Button] = {}

@onready var list: VBoxContainer = %RoleList
@onready var arsenal: Control = %Arsenal
@onready var start_button: Button = %StartButton
@onready var wait_label: Label = %CrewWaitLabel


func _ready() -> void:
	for id in Roles.ALL:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 54)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(func() -> void: heist.choose_role(id))
		list.add_child(button)
		_buttons[id] = button
	arsenal.heist = heist
	%RoleTab.pressed.connect(show_arsenal.bind(false))
	%ArsenalTab.pressed.connect(show_arsenal.bind(true))
	start_button.pressed.connect(heist.start)
	%HelpButton.pressed.connect(help_requested.emit)
	%CrewSettingsButton.pressed.connect(settings_requested.emit)
	%CrewLeaveButton.pressed.connect(Network.leave)


## Swaps between picking a role and picking weapons.
func show_arsenal(on: bool) -> void:
	arsenal.visible = on
	list.visible = not on
	%RoleTab.set_pressed_no_signal(not on)
	%ArsenalTab.set_pressed_no_signal(on)


## Who is here and, for the host, the address friends should type.
func show_info(text: String) -> void:
	%CrewInfo.text = text


func _process(_delta: float) -> void:
	var me := multiplayer.get_unique_id()
	visible = Network.in_session and not heist.complete and not heist.is_playing(me)
	if not visible:
		return
	for id in _buttons:
		var names := PackedStringArray()
		for player in heist.players.get_children():
			if heist.roles.get(player.name.to_int(), &"") == id:
				names.append("Player %d" % (player.slot + 1))
		var role := Roles.find(id)
		_buttons[id].text = role.display_name \
				+ (" (%s)" % ", ".join(names) if names else "") + "\n" + role.description
		_buttons[id].disabled = not heist.is_role_free(id, me)
		_buttons[id].set_pressed_no_signal(heist.roles.get(me, &"") == id)
	%HelpButton.text = Settings.with_keys("How to play ({help})")
	%BriefingText.text = BRIEFING % [heist.bags_needed(), heist.bags_in_level()]
	start_button.visible = multiplayer.is_server()
	wait_label.visible = not multiplayer.is_server()
	wait_label.text = "The heist is running. Pick a role to join in." if heist.started \
			else "Waiting for the host to start"
