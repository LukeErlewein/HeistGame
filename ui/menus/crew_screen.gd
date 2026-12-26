extends Control
## Pick a role before the heist. People who join a running heist see it too,
## and go straight in once they pick.

@export var heist: Node

var _buttons: Dictionary[StringName, Button] = {}

@onready var list: VBoxContainer = %RoleList
@onready var start_button: Button = %StartButton
@onready var wait_label: Label = %CrewWaitLabel


func _ready() -> void:
	for id in Roles.ALL:
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 62)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.toggle_mode = true
		button.pressed.connect(func() -> void: heist.choose_role(id))
		list.add_child(button)
		_buttons[id] = button
	start_button.pressed.connect(heist.start)
	%CrewLeaveButton.pressed.connect(Network.leave)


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
	start_button.visible = multiplayer.is_server()
	wait_label.visible = not multiplayer.is_server()
	wait_label.text = "The heist is running. Pick a role to join in." if heist.started \
			else "Waiting for the host to start"
