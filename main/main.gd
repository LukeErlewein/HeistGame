extends Node3D
## The root of the game. Holds the level, spawns players, and runs the menus.
##
## Only the host spawns players. The MultiplayerSpawner repeats each spawn on
## every other machine, including for people who join late.

const PLAYER_SCENE := preload("res://player/player.tscn")

@onready var players: Node3D = $Players
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var menu: Control = $UI/Menu
@onready var menu_camera: Camera3D = $MenuCamera
@onready var address_field: LineEdit = %Address
@onready var host_button: Button = %HostButton
@onready var join_button: Button = %JoinButton
@onready var status: Label = %Status
@onready var hud: Control = $UI/HUD
@onready var info: Label = %Info
@onready var pause: Control = $UI/Pause
@onready var heist: Node = $Heist
@onready var complete_screen: Control = $UI/Complete
@onready var crew_screen: Control = $UI/CrewScreen
@onready var help_screen: Control = $UI/HelpScreen
@onready var settings_screen: Control = $UI/SettingsScreen


func _ready() -> void:
	spawner.spawn_function = _create_player
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	address_field.text_submitted.connect(func(_text: String) -> void: _on_join_pressed())
	%ResumeButton.pressed.connect(_set_paused.bind(false))
	%LeaveButton.pressed.connect(Network.leave)
	%RestartButton.pressed.connect(heist.restart)
	%CompleteLeaveButton.pressed.connect(Network.leave)
	heist.ended.connect(_on_heist_ended)
	heist.restarted.connect(_on_heist_restarted)
	crew_screen.visibility_changed.connect(_update_mouse)
	help_screen.visibility_changed.connect(_update_mouse)
	settings_screen.visibility_changed.connect(_update_mouse)
	crew_screen.help_requested.connect(help_screen.show)
	crew_screen.settings_requested.connect(settings_screen.show)
	%MenuSettingsButton.pressed.connect(settings_screen.show)
	%PauseSettingsButton.pressed.connect(settings_screen.show)
	%QuitButton.pressed.connect(get_tree().quit)
	Settings.changed.connect(func(_id: String) -> void: _show_keys())
	_show_keys()
	%MenuHelpButton.pressed.connect(help_screen.show)
	%PauseHelpButton.pressed.connect(help_screen.show)
	Network.session_started.connect(_on_session_started)
	Network.session_ended.connect(_on_session_ended)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	players.child_entered_tree.connect(func(_n: Node) -> void: _update_info.call_deferred())
	players.child_exiting_tree.connect(func(_n: Node) -> void: _update_info.call_deferred())
	_show_menu("")
	_apply_launch_arguments()


func _unhandled_input(event: InputEvent) -> void:
	if settings_screen.visible:
		if event.is_action_pressed("pause"):
			settings_screen.hide()
	elif event.is_action_pressed("help"):
		help_screen.visible = not help_screen.visible
	elif help_screen.visible:
		if event.is_action_pressed("pause"):
			help_screen.hide()
	elif crew_screen.open and event.is_action_pressed("pause"):
		crew_screen.close()
	elif Network.in_session and not heist.complete and not crew_screen.visible and event.is_action_pressed("pause"):
		_set_paused(not pause.visible)


# --- Spawning (host only) ---

func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		_spawn_player(id)


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server() and players.has_node(str(id)):
		players.get_node(str(id)).queue_free()


func _spawn_player(id: int) -> void:
	var slot := _first_free_slot()
	spawner.spawn({"id": id, "slot": slot, "home": heist.home_of(slot)})


func _first_free_slot() -> int:
	var taken := players.get_children().map(func(p: Node) -> int: return p.slot)
	for slot in Network.MAX_PLAYERS:
		if slot not in taken:
			return slot
	return 0


## Runs on every machine, so the same player gets the same name, color and spot.
func _create_player(data: Dictionary) -> Node:
	var player := PLAYER_SCENE.instantiate()
	player.name = str(data.id)
	player.slot = data.slot
	player.position = data.home.origin
	player.rotation.y = data.home.basis.get_euler().y
	return player


# --- Menus ---

func _on_host_pressed() -> void:
	var error := Network.host()
	if error != OK:
		status.text = "Could not host. Is another game already using port %d?" % Network.DEFAULT_PORT


func _on_join_pressed() -> void:
	var address := address_field.text.strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
	if Network.join(address) != OK:
		status.text = "That address does not look right."
		return
	status.text = "Connecting to %s..." % address
	_set_menu_enabled(false)


func _on_session_started() -> void:
	menu.hide()
	hud.show()
	_set_paused(false)
	if multiplayer.is_server():
		_spawn_player(multiplayer.get_unique_id())
	_update_info()


func _on_session_ended(reason: String) -> void:
	for player in players.get_children():
		player.queue_free()
	_show_menu(reason)


func _show_menu(message: String) -> void:
	menu.show()
	hud.hide()
	pause.hide()
	complete_screen.hide()
	status.text = message
	_set_menu_enabled(true)
	menu_camera.make_current()
	_update_mouse()


func _set_menu_enabled(enabled: bool) -> void:
	host_button.disabled = not enabled
	join_button.disabled = not enabled


func _process(_delta: float) -> void:
	info.visible = not crew_screen.visible and heist.in_hideout()
	$UI/HUD/HeistHUD.modulate.a = 0.0 if crew_screen.visible else 1.0


## Names the keys the player really uses.
func _show_keys() -> void:
	%PauseHelpButton.text = Settings.with_keys("How to play ({help})")
	%Controls.text = Settings.with_keys("""{move_forward} {move_left} {move_back} {move_right} move   {sprint} sprint
{crouch} crouch   {jump} jump   {interact} use
{gear} special move   {power} role power   {gadget} gadget
{mask} mask   {shout} shout   {drop} drop loot
{fire} shoot   {aim} aim   {reload} reload
{weapon_main} {weapon_sidearm} weapons   {holster} put away""")


## Only frees the mouse. The game keeps running because others are playing.
func _set_paused(paused: bool) -> void:
	pause.visible = paused
	_update_mouse()


## Captured while playing, free while any menu is up.
func _update_mouse() -> void:
	var in_menu := menu.visible or pause.visible or complete_screen.visible or crew_screen.visible \
			or help_screen.visible or settings_screen.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if in_menu else Input.MOUSE_MODE_CAPTURED


func _on_heist_ended() -> void:
	var won: bool = heist.result == heist.Result.ESCAPED
	var time: String = "%d:%02d" % [heist.elapsed / 60, heist.elapsed % 60]
	%ResultTitle.text = "HEIST COMPLETE" if won else "HEIST FAILED"
	if won:
		%ResultDetail.text = "Everyone got out in %s with %d of %d bags.\nThe take: %s. Crew fund: %s." % [
				time, heist.bags_out, heist.bags_in_level(), Jobs.money(heist.take), Jobs.money(heist.fund)]
		%ResultDetail.text += "\nYou cleaned the place out!" if heist.bags_out == heist.bags_in_level() \
				else "\nBack at the hideout you can spend it on the next job."
	else:
		%ResultDetail.text = "The whole crew was arrested after %s, with %d of %d bags in the van.\nTip: free arrested teammates before going back for loot." % [
				time, heist.bags_out, heist.bags_needed()]
	if won and heist.night > 0:
		%ResultDetail.text += "\n%s: everything paid x%s." % [heist.tonight().name, heist.tonight().pay]
	if heist.bill.get("fines", 0) + heist.bill.get("hush", 0) > 0:
		%ResultDetail.text += "\nTaken off: %s for doctors and damage, %s so nobody remembers a face." % [Jobs.money(heist.bill.fines), Jobs.money(heist.bill.hush)]
	var won_dares: Array = heist.bill.get("dares", []) if won else []
	if not won_dares.is_empty():
		%ResultDetail.text += "\nDares: %s. %s extra." % [", ".join(won_dares.map(func(id: StringName) -> String: return Dares.ALL[id][0])),
				Jobs.money(won_dares.size() * Dares.pay(heist))]
	%ResultTable.fill(heist)
	pause.hide()
	complete_screen.show()
	%RestartButton.visible = multiplayer.is_server()
	%WaitLabel.visible = not multiplayer.is_server()
	_update_mouse()


func _on_heist_restarted() -> void:
	complete_screen.hide()
	if Network.in_session:
		_set_paused(false)


func _update_info() -> void:
	if not Network.in_session:
		return
	var text := "Crew: %d/%d" % [players.get_child_count(), Network.MAX_PLAYERS]
	if multiplayer.is_server():
		var addresses := Network.local_addresses()
		text += "\nHosting at: " + (", ".join(addresses) if addresses else "127.0.0.1")
	info.text = text.replace(", ", "\n")
	crew_screen.show_info(text.replace("Hosting at", "Friends can join at"))


## Lets a test window skip the menu: "-- --host" or "-- --join=127.0.0.1".
func _apply_launch_arguments() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument == "--host":
			_on_host_pressed()
		elif argument.begins_with("--join"):
			address_field.text = argument.trim_prefix("--join").trim_prefix("=")
			_on_join_pressed()
