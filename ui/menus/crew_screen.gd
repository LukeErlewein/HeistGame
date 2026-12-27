extends Control
## Pick a job, a role and weapons. Things in the hideout open it. People who
## join a running heist see it at once, and go straight in once they pick.

signal help_requested
signal settings_requested

enum Tab { JOB, ROLE, ARSENAL, UPGRADES }

const BRIEFING := """Rob %s tonight. Get %d of its %d bags of loot to the van, then get everyone out.

- %s must be among them.
%s

Bigger crews need more bags. Agree on a plan: who opens the safe, who deals with the guard, and who carries?"""

@export var heist: Node

## Whether someone in the hideout wants to see it.
var open := false
var tab := Tab.JOB

var _buttons: Dictionary[StringName, Button] = {}

@onready var list: VBoxContainer = %RoleList
@onready var card: Control = %RoleCard
@onready var arsenal: Control = %Arsenal
@onready var job_board: Control = %JobBoard
@onready var upgrades: Control = %Upgrades
@onready var start_button: Button = %StartButton
@onready var wait_label: Label = %CrewWaitLabel


func _ready() -> void:
	for id in Roles.ALL:
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 52)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(func() -> void:
			heist.choose_role(id)
			card.show_role(Roles.find(id)))
		button.mouse_entered.connect(func() -> void: card.show_role(Roles.find(id)))
		button.focus_entered.connect(func() -> void: card.show_role(Roles.find(id)))
		list.add_child(button)
		_buttons[id] = button
	arsenal.heist = heist
	job_board.heist = heist
	upgrades.heist = heist
	%JobTab.pressed.connect(show_tab.bind(Tab.JOB))
	%RoleTab.pressed.connect(show_tab.bind(Tab.ROLE))
	%ArsenalTab.pressed.connect(show_tab.bind(Tab.ARSENAL))
	%UpgradesTab.pressed.connect(show_tab.bind(Tab.UPGRADES))
	%LookAroundButton.pressed.connect(close)
	Network.session_ended.connect(func(_reason: String) -> void: open = false)
	show_tab(Tab.JOB)
	start_button.pressed.connect(heist.start)
	%HelpButton.pressed.connect(help_requested.emit)
	%CrewSettingsButton.pressed.connect(settings_requested.emit)
	%CrewLeaveButton.pressed.connect(Network.leave)


func open_at(which: Tab) -> void:
	open = true
	show_tab(which)
	_process(0.0)


func close() -> void:
	open = false
	_process(0.0)


func show_tab(which: Tab) -> void:
	tab = which
	job_board.visible = tab == Tab.JOB
	%RolePage.visible = tab == Tab.ROLE
	if tab == Tab.ROLE:
		card.show_role(Roles.find(heist.roles.get(multiplayer.get_unique_id(), Roles.ALL.keys()[0])))
	arsenal.visible = tab == Tab.ARSENAL
	upgrades.visible = tab == Tab.UPGRADES
	%JobTab.set_pressed_no_signal(tab == Tab.JOB)
	%RoleTab.set_pressed_no_signal(tab == Tab.ROLE)
	%ArsenalTab.set_pressed_no_signal(tab == Tab.ARSENAL)
	%UpgradesTab.set_pressed_no_signal(tab == Tab.UPGRADES)


## Who is here and, for the host, the address friends should type.
func show_info(text: String) -> void:
	%CrewInfo.text = text


func _must_have() -> String:
	var parts: Array = heist.contract().must_have.map(func(contents: String) -> String:
		return contents if contents else "the bag from the office safe")
	var words := " and ".join(parts)
	return words.left(1).to_upper() + words.substr(1)


func _process(_delta: float) -> void:
	var me := multiplayer.get_unique_id()
	if heist.started:
		open = false
	visible = Network.in_session and not heist.complete and (open or (heist.started and not heist.is_playing(me)))
	if not visible:
		return
	if heist.started and tab in [Tab.JOB, Tab.UPGRADES]:
		show_tab(Tab.ROLE)
	%JobTab.visible = not heist.started
	%UpgradesTab.visible = not heist.started
	%LookAroundButton.visible = not heist.started
	for id in _buttons:
		var names := PackedStringArray()
		for player in heist.players.get_children():
			if heist.roles.get(player.name.to_int(), &"") == id:
				names.append("Player %d" % (player.slot + 1))
		var role := Roles.find(id)
		_buttons[id].text = role.display_name \
				+ "\n" + (", ".join(names) if names else role.motto)
		_buttons[id].disabled = not heist.is_role_free(id, me)
		_buttons[id].set_pressed_no_signal(heist.roles.get(me, &"") == id)
	%HelpButton.text = Settings.with_keys("How to play ({help})")
	%BriefingText.text = BRIEFING % [heist.site.title, heist.bags_needed(), heist.bags_in_level(), _must_have(), heist.site.briefing]
	start_button.visible = multiplayer.is_server()
	wait_label.visible = not multiplayer.is_server()
	wait_label.text = "The heist is running. Pick a role to join in." if heist.started \
			else "Waiting for the host to start"
