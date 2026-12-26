extends Node
## The rules of one heist: open the safe, carry the loot out, escape together.
## The host decides everything here. `result` and `arrested` are synced to
## everyone. Heat and Police are child nodes with their own synced values.

## The heist was won or lost. See `result`.
signal ended
signal restarted
## A guard caught the player on this machine.
signal i_was_caught

enum Result { NONE, ESCAPED, FAILED }

const LOOT_BAG := preload("res://interactables/loot_bag/loot_bag.tscn")

@export var players: Node3D
@export_group("In the level")
@export var safe: Node3D
@export var escape_zone: Node3D
@export var shutter: Node3D
@export var alarm_lights: Node3D
@export var patrol_routes: Node3D
@export var police_spawns: Node3D
## One spot per player slot.
@export var arrest_spots: Node3D

@export_group("Network")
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

var complete: bool:
	get:
		return result != Result.NONE

var _last_seen := Vector3.ZERO
var _bags_spawned := 0

@onready var loot: Node3D = $Loot
@onready var loot_spawner: MultiplayerSpawner = $LootSpawner
@onready var heat: Node = $Heat
@onready var police: Node = $Police


func _ready() -> void:
	loot_spawner.spawn_function = _create_bag
	safe.opened.connect(_on_safe_opened)
	for guard in get_tree().get_nodes_in_group("guards"):
		_watch(guard)
	police.spawn_points = police_spawns
	police.routes = patrol_routes
	police.officer_arrived.connect(_watch)
	heat.level_changed.connect(_on_heat_level_changed)
	Network.session_started.connect(_reset)
	Network.session_ended.connect(func(_reason: String) -> void: _reset())


func _physics_process(delta: float) -> void:
	var running := Network.in_session and multiplayer.is_server() and not complete
	if running:
		_forget_missing_players()
		if _everyone_escaped():
			result = Result.ESCAPED
		elif _everyone_arrested():
			result = Result.FAILED
		running = not complete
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


func objective() -> String:
	if not arrested.is_empty():
		return "Free your arrested teammate out front"
	if not safe.open:
		return "Open the safe"
	if _loot_escaped():
		return "Wait for the crew: %d/%d at the escape zone" % [
				_players_escaped(), players.get_child_count()]
	return "Get the loot to the escape zone"


func _reset() -> void:
	for bag in loot.get_children():
		bag.queue_free()
	safe.open = false
	for guard in get_tree().get_nodes_in_group("guards"):
		if not guard.arrests:
			guard.reset()
	police.reset()
	heat.reset()
	shutter.closed = false
	arrested = []
	result = Result.NONE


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


func _on_player_caught(player: Node3D, guard: Node3D) -> void:
	player.drop_loot()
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
	if multiplayer.is_server() and level == heat.Level.ALARM:
		shutter.closed = true


func _forget_missing_players() -> void:
	var here := arrested.filter(func(id: int) -> bool: return players.has_node(str(id)))
	if here.size() != arrested.size():
		arrested = here


func _everyone_arrested() -> bool:
	return players.get_child_count() > 0 and players.get_children().all(
			func(p: Node) -> bool: return p.is_arrested())


func _on_safe_opened() -> void:
	_bags_spawned += 1
	loot_spawner.spawn({"number": _bags_spawned, "position": safe.bag_spawn.global_position})


## Runs on every machine, like Main's _create_player.
func _create_bag(data: Dictionary) -> Node:
	var bag := LOOT_BAG.instantiate()
	bag.name = "LootBag%d" % data.number
	bag.position = data.position
	return bag


func _everyone_escaped() -> bool:
	return _loot_escaped() and _players_escaped() == players.get_child_count()


func _loot_escaped() -> bool:
	var bags := loot.get_children().filter(func(b: Node) -> bool: return not b.is_queued_for_deletion())
	return not bags.is_empty() and bags.all(
			func(b: Node3D) -> bool: return escape_zone.contains(b.global_position))


func _players_escaped() -> int:
	return players.get_children().filter(
			func(p: Node3D) -> bool: return escape_zone.contains(p.global_position)).size()
