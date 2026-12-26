extends Node
## The rules of one heist: open the safe, carry the loot out, escape together.
## The host decides everything here. `complete` is synced to everyone.

signal completed
signal restarted
## A guard caught the player on this machine.
signal i_was_caught

const LOOT_BAG := preload("res://interactables/loot_bag/loot_bag.tscn")

@export var safe: Node3D
@export var escape_zone: Node3D
@export var players: Node3D

@export var complete := false:
	set(value):
		if complete == value:
			return
		complete = value
		if complete:
			completed.emit()
		else:
			restarted.emit()

var _bags_spawned := 0

@onready var loot: Node3D = $Loot
@onready var loot_spawner: MultiplayerSpawner = $LootSpawner


func _ready() -> void:
	loot_spawner.spawn_function = _create_bag
	safe.opened.connect(_on_safe_opened)
	for guard in get_tree().get_nodes_in_group("guards"):
		guard.caught.connect(_on_player_caught)
	Network.session_started.connect(_reset)
	Network.session_ended.connect(func(_reason: String) -> void: _reset())


func _physics_process(_delta: float) -> void:
	var running := Network.in_session and multiplayer.is_server() and not complete
	if running and _everyone_escaped():
		complete = true
		running = false
	for guard in get_tree().get_nodes_in_group("guards"):
		guard.active = running


## Host only. Puts the shop back and sends the crew to their starting spots.
func restart() -> void:
	if not multiplayer.is_server():
		return
	_reset()
	_send_to_spawn.rpc(false)


func objective() -> String:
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
		guard.reset()
	complete = false


# Everyone moves their own player, so the host has to ask them to go back.
@rpc("authority", "call_local", "reliable")
func _send_to_spawn(was_caught: bool) -> void:
	var player := players.get_node_or_null(str(multiplayer.get_unique_id()))
	if player:
		player.respawn()
		if was_caught:
			i_was_caught.emit()


func _on_player_caught(player: Node3D) -> void:
	player.drop_loot()
	_send_to_spawn.rpc_id(player.name.to_int(), true)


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
