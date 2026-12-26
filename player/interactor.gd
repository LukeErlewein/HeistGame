extends Node
## Lets a player use things. The player's own machine finds what they look at
## and asks the host. The host checks and times the request, then decides.

const REACH := 2.5
## Extra distance the host allows, for lag and for the size of objects.
const HOST_SLACK := 1.5
const TIME_SLACK := 0.1
const USABLE_LAYERS := 1 | 2 | 4 | 16

# This player's own machine only. The HUD reads these.
var target: Interactable
var holding := false
var held_for := 0.0

# Host only.
var _host_target: Interactable
var _host_held_for := 0.0

@onready var player: CharacterBody3D = get_parent()
@onready var camera: Camera3D = $"../Head/Camera"


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_update_local(delta)
	if multiplayer.is_server():
		_update_host(delta)


func progress() -> float:
	if not holding or target == null or target.hold_time <= 0.0:
		return 0.0
	return minf(held_for / target.hold_time, 1.0)


# --- On the player's own machine ---

func _update_local(delta: float) -> void:
	var has_control: bool = player.has_control() and not player.is_arrested()
	var looked_at := _find_target() if has_control else null
	if holding and (looked_at != target or not Input.is_action_pressed("interact")):
		holding = false
		_request_cancel.rpc_id(1)
	target = looked_at

	if holding:
		held_for += delta
	elif target and Input.is_action_just_pressed("interact"):
		holding = true
		held_for = 0.0
		_request_start.rpc_id(1, target.get_path())

	if has_control and Input.is_action_just_pressed("drop") and player.is_carrying():
		_request_drop.rpc_id(1)


func _find_target() -> Interactable:
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(
			from, from - camera.global_basis.z * REACH, USABLE_LAYERS)
	# Look past teammates, so they never block a safe or a bag.
	var skip: Array[RID] = [player.get_rid()]
	for other in get_tree().get_nodes_in_group("players"):
		if not other.is_arrested():
			skip.append(other.get_rid())
	query.exclude = skip
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var found := (hit.collider as Node).get_node_or_null("Interactable") as Interactable
	return found if found and found.can_interact(player) else null


# --- On the host ---
# "authority" means Godot only accepts these from the player who owns this node.

@rpc("authority", "call_local", "reliable")
func _request_start(path: NodePath) -> void:
	if not multiplayer.is_server():
		return
	_host_target = get_node_or_null(path) as Interactable
	_host_held_for = 0.0


@rpc("authority", "call_local", "reliable")
func _request_cancel() -> void:
	_host_target = null


@rpc("authority", "call_local", "reliable")
func _request_drop() -> void:
	if not multiplayer.is_server():
		return
	player.drop_loot()


func _update_host(delta: float) -> void:
	if not is_instance_valid(_host_target):
		_host_target = null
		return
	var eyes := player.global_position + Vector3.UP * 1.5
	if player.is_arrested() or not _host_target.can_interact(player) \
			or eyes.distance_to(_host_target.global_position) > REACH + HOST_SLACK:
		_host_target = null
		return
	_host_held_for += delta
	if _host_held_for >= _host_target.hold_time - TIME_SLACK:
		var used := _host_target
		_host_target = null
		used.interacted.emit(player)
