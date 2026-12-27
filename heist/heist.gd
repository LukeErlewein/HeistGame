extends Node
## The rules of one heist: open the safe, carry the loot out, escape together.
## The host decides everything here, and the network properties are synced to
## everyone. Heat and Police are child nodes with their own synced values.

## The heist was won or lost. See `result`.
signal ended
signal restarted
## A guard caught the player on this machine.
signal i_was_caught

enum Result { NONE, ESCAPED, FAILED }

const LOOT_BAG := preload("res://interactables/loot_bag/loot_bag.tscn")
const TORN_SAFE := preload("res://interactables/torn_safe/torn_safe.tscn")
const CHARGE := preload("res://equipment/gear/breaching_charge/breaching_charge.tscn")

@export var players: Node3D
## Bags needed on top of one for each crew member. One is always from the safe.
@export var extra_bags := 2
@export_group("In the level")
@export var safe: Node3D
@export var escape_zone: Node3D
@export var shutter: Node3D
@export var code_note: Node3D
@export var safe_key: Node3D
@export var gun_cabinet: Node3D
@export var roof_hatch: Node3D
@export var security_panel: Node3D
@export var alarm_lights: Node3D
@export var patrol_routes: Node3D
@export var police_spawns: Node3D
## One spot per player slot.
@export var arrest_spots: Node3D

@export_group("Network")
## Bags that got out. Set just before `result`, for the end screen.
@export var bags_out := 0
## Seconds since the heist started.
@export var elapsed := 0
@export var result := Result.NONE:
	set(value):
		if result == value:
			return
		result = value
		if complete:
			ended.emit()
		else:
			restarted.emit()
## Network ids. Always assign a new array, so the change is noticed and sent.
@export var arrested: Array = []
## False while the crew is still picking roles.
@export var started := false
## Network id -> role id. Assign a new dictionary to change it.
@export var roles := {}
@export var code_known := false:
	set(value):
		if value and not code_known:
			Sound.play(&"paper")
		code_known = value
## The Safecracker has one breaching charge per heist.
@export var charge_used := false

var complete: bool:
	get:
		return result != Result.NONE

var _last_seen := Vector3.ZERO
var _clock := 0.0
var _spawned := 0

@onready var loot: Node3D = $Loot
@onready var loot_spawner: MultiplayerSpawner = $LootSpawner
@onready var gear: Node3D = $Gear
@onready var gear_spawner: MultiplayerSpawner = $GearSpawner
@onready var heat: Node = $Heat
@onready var police: Node = $Police


func _ready() -> void:
	loot_spawner.spawn_function = _create_loot
	gear_spawner.spawn_function = _create_charge
	for thing in [safe, shutter, code_note, gun_cabinet, security_panel]:
		thing.heist = self
	safe.opened.connect(_on_safe_opened)
	safe.torn_out.connect(_on_safe_torn_out)
	safe.charge_planted.connect(_on_charge_planted)
	shutter.charge_planted.connect(_on_charge_planted)
	gun_cabinet.charge_planted.connect(_on_charge_planted)
	gun_cabinet.opened.connect(func() -> void:
		_spawn_loot(false, gun_cabinet.bag_spawn.global_position, "the guns"))
	for case in get_tree().get_nodes_in_group("loot_cases"):
		case.opened.connect(func() -> void:
			_spawn_loot(false, case.bag_spawn.global_position, case.contents))
	for camera in get_tree().get_nodes_in_group("cameras"):
		camera.spotted.connect(_on_camera_spotted)
	for guard in get_tree().get_nodes_in_group("guards"):
		_watch(guard)
	police.spawn_points = police_spawns
	police.routes = patrol_routes
	police.officer_arrived.connect(_watch)
	heat.level_changed.connect(_on_heat_level_changed)
	Network.session_started.connect(_reset)
	Network.session_ended.connect(func(_reason: String) -> void:
		roles = {}
		_reset())


func _physics_process(delta: float) -> void:
	var hosting := Network.in_session and multiplayer.is_server()
	if hosting:
		_forget_missing_players()
	var running := hosting and started and not complete
	if running:
		_clock += delta
		elapsed = int(_clock)
		bags_out = bags_in_van()
		if _everyone_escaped():
			result = Result.ESCAPED
		elif _everyone_arrested():
			result = Result.FAILED
		running = not complete
	for camera in get_tree().get_nodes_in_group("cameras"):
		camera.active = running
	var chase_on := false
	for guard in get_tree().get_nodes_in_group("guards"):
		guard.active = running
		guard.on_edge = heat.level >= heat.Level.SUSPICIOUS
		if running and guard.state == guard.State.CHASE:
			chase_on = true
			_last_seen = guard.goal()
	if running:
		heat.update(delta, chase_on)
		police.update(delta, heat.level == heat.Level.ALARM, _last_seen)


# --- Roles ---

## Ask for a role. Works on every machine; the host decides.
func choose_role(id: StringName) -> void:
	_request_role.rpc_id(1, id)


## Host only. Anyone who has not picked goes in as plain Crew.
func start() -> void:
	if not multiplayer.is_server() or started:
		return
	var filled := roles.duplicate()
	for player in players.get_children():
		if player.name.to_int() not in filled:
			filled[player.name.to_int()] = Roles.NONE
	roles = filled
	started = true


## Late joiners are not playing until they have picked a role.
func is_playing(id: int) -> bool:
	return started and id in roles


func is_role_free(role: StringName, for_id: int) -> bool:
	return role == Roles.NONE or roles.keys().all(
			func(id: int) -> bool: return id == for_id or roles[id] != role)


@rpc("any_peer", "call_local", "reliable")
func _request_role(role: StringName) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not players.has_node(str(id)) or role not in Roles.ALL \
			or is_playing(id) or not is_role_free(role, id):
		return
	var changed := roles.duplicate()
	changed[id] = role
	roles = changed


# --- During the heist ---

## Whether a breaching charge is about to go off on this.
func has_charge_on(thing: Node3D) -> bool:
	return gear.get_children().any(
			func(c: Node) -> bool: return c.target == thing and not c.is_queued_for_deletion())


## Host only. A teammate freed them.
func free_player(player: Node3D) -> void:
	var id := player.name.to_int()
	arrested = arrested.filter(func(other: int) -> bool: return other != id)
	# A head start, so the police don't grab them again at once.
	for guard in get_tree().get_nodes_in_group("guards"):
		guard.ignore(id, 4.0)


## Host only. Puts the shop back and sends the crew to their starting spots.
func restart() -> void:
	if not multiplayer.is_server():
		return
	_reset()
	_send_to_spawn.rpc(false)


## How many bags the crew has to get out. Bigger crews need more.
func bags_needed() -> int:
	var crew := _crew().size() if started else players.get_child_count()
	return clampi(crew + extra_bags, 1, bags_in_level())


## Everything worth taking: the safe, the ray gun cabinet and the cases.
func bags_in_level() -> int:
	return 2 + get_tree().get_nodes_in_group("loot_cases").size()


func bags_in_van() -> int:
	return _loot_in_zone().size()


## How close anyone is to noticing the player on this machine, from 0 to 1.
func my_notice() -> float:
	var level := 0.0
	for watcher in get_tree().get_nodes_in_group("guards") + get_tree().get_nodes_in_group("cameras"):
		level = maxf(level, watcher.noticed.get(multiplayer.get_unique_id(), 0.0))
	return level


func objective() -> String:
	if not arrested.is_empty():
		return "Free your arrested teammate out front"
	if _loot_escaped():
		return "Everyone to the mint landing pad: %d/%d there" % [_players_escaped(), _crew().size()]
	if not safe.open and not safe.taken:
		return "Get into the safe" if not code_known else "Get into the safe (you have the code)"
	if not _safe_loot_escaped():
		return "Take the loot from the safe to the ship"
	var missing := bags_needed() - bags_in_van()
	return "Get %d more %s to the ship" % [missing, "bag" if missing == 1 else "bags"]


func _reset() -> void:
	Sound.hush()
	for thing in loot.get_children() + gear.get_children():
		thing.queue_free()
	started = false
	safe.open = false
	safe.taken = false
	code_known = false
	charge_used = false
	if multiplayer.is_server():
		code_note.shuffle()
	shutter.broken = false
	gun_cabinet.open = false
	for case in get_tree().get_nodes_in_group("loot_cases"):
		case.open = false
	roof_hatch.open = false
	safe_key.reset()
	for camera in get_tree().get_nodes_in_group("cameras"):
		camera.reset()
	for guard in get_tree().get_nodes_in_group("guards"):
		if not guard.arrests:
			guard.reset()
	police.reset()
	heat.reset()
	shutter.closed = false
	arrested = []
	result = Result.NONE
	bags_out = 0
	elapsed = 0
	_clock = 0.0


# Everyone moves their own player, so the host has to ask them to go back.
@rpc("authority", "call_local", "reliable")
func _send_to_spawn(was_caught: bool) -> void:
	var player := players.get_node_or_null(str(multiplayer.get_unique_id()))
	if player:
		player.respawn()
		if was_caught:
			i_was_caught.emit()


@rpc("authority", "call_local", "reliable")
func _send_to_arrest_spot(where: Vector3, yaw: float) -> void:
	var player := players.get_node_or_null(str(multiplayer.get_unique_id()))
	if player:
		player.place(where, yaw)


## Listens to a guard or officer. Their signals only fire on the host.
func _watch(guard: Node3D) -> void:
	guard.caught.connect(_on_player_caught.bind(guard))
	guard.radioed.connect(heat.raise_alarm)
	guard.state_changed.connect(_on_guard_state_changed.bind(guard))


func _on_guard_state_changed(from: int, to: int, guard: Node3D) -> void:
	if to == guard.State.CHASE:
		heat.add(heat.chasing)
	elif to == guard.State.SUSPICIOUS and from == guard.State.PATROL and not guard.arrests:
		_last_seen = guard.goal()
		heat.add(heat.investigating)
	elif to == guard.State.STUNNED and not guard.went_down_quietly:
		heat.add(heat.shoving)


func _on_camera_spotted(player: Node3D) -> void:
	_last_seen = player.global_position
	heat.add(heat.seen_on_camera)


func _on_player_caught(player: Node3D, guard: Node3D) -> void:
	player.drop_loot()
	safe_key.drop_from(player.name.to_int())
	heat.add(heat.catching)
	var id := player.name.to_int()
	if guard.arrests:
		arrested = arrested + [id]
		var spot: Node3D = arrest_spots.get_child(player.slot)
		_send_to_arrest_spot.rpc_id(id, spot.global_position, spot.global_rotation.y)
	else:
		_send_to_spawn.rpc_id(id, true)


## Runs on every machine. The shutter is synced, so only the host moves it.
func _on_heat_level_changed(level: int) -> void:
	alarm_lights.on = level == heat.Level.ALARM
	if multiplayer.is_server() and level == heat.Level.ALARM and not shutter.broken:
		shutter.closed = true


func _forget_missing_players() -> void:
	var here := arrested.filter(func(id: int) -> bool: return players.has_node(str(id)))
	if here.size() != arrested.size():
		arrested = here
	if roles.keys().any(func(id: int) -> bool: return not players.has_node(str(id))):
		var kept := roles.duplicate()
		for id: int in roles:
			if not players.has_node(str(id)):
				kept.erase(id)
		roles = kept


## Everyone taking part. Late joiners count once they have picked a role.
func _crew() -> Array[Node]:
	return players.get_children().filter(
			func(p: Node) -> bool: return is_playing(p.name.to_int()))


func _everyone_arrested() -> bool:
	return not _crew().is_empty() and _crew().all(
			func(p: Node) -> bool: return p.is_arrested())


func _on_safe_opened() -> void:
	_spawn_loot(false, safe.bag_spawn.global_position)


func _on_safe_torn_out(player: Node3D) -> void:
	_spawn_loot(true, safe.global_position).carrier_id = player.name.to_int()


func _on_charge_planted(target: Node3D, where: Vector3) -> void:
	charge_used = true
	_spawned += 1
	gear_spawner.spawn({"number": _spawned, "target": get_path_to(target), "position": where})


func _spawn_loot(is_safe: bool, where: Vector3, contents := "") -> Node3D:
	_spawned += 1
	return loot_spawner.spawn({"number": _spawned, "is_safe": is_safe, "contents": contents,
			"position": where})


## Runs on every machine, like Main's _create_player.
func _create_loot(data: Dictionary) -> Node:
	var thing: Node3D = (TORN_SAFE if data.is_safe else LOOT_BAG).instantiate()
	thing.name = "Loot%d" % data.number
	thing.contents = data.contents
	thing.position = data.position
	return thing


## Runs on every machine.
func _create_charge(data: Dictionary) -> Node:
	var charge := CHARGE.instantiate()
	charge.name = "Charge%d" % data.number
	charge.target = get_node(data.target)
	charge.position = data.position
	return charge


func _everyone_escaped() -> bool:
	return _loot_escaped() and _players_escaped() == _crew().size()


## Enough bags are in the ship, and one of them is from the safe.
func _loot_escaped() -> bool:
	return bags_in_van() >= bags_needed() and _safe_loot_escaped()


func _safe_loot_escaped() -> bool:
	return _loot_in_zone().any(func(l: Node) -> bool: return l.contents.is_empty())


func _loot_in_zone() -> Array[Node]:
	return loot.get_children().filter(func(l: Node) -> bool:
		return not l.is_queued_for_deletion() and escape_zone.contains(l.global_position))


func _players_escaped() -> int:
	return _crew().filter(
			func(p: Node3D) -> bool: return escape_zone.contains(p.global_position)).size()
