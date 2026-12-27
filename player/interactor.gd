extends Node
## Lets a player use things. The player's own machine finds what they look at
## and asks the host. The host checks and times the request, then decides.

const REACH := 2.5
## Extra distance the host allows, for lag and for the size of objects.
const HOST_SLACK := 1.5
const TIME_SLACK := 0.1
## Hold the drop key this long to throw instead.
const THROW_AFTER := 0.3
const USABLE_LAYERS := 1 | 2 | 4 | 8 | 16

# This player's own machine only. The HUD reads these.
var target: Interactable
## The option being held, or null.
var holding: UseOption
var held_for := 0.0
var _drop_held := -1.0
var _dial: CanvasLayer

# Host only.
var _host_target: Interactable
var _host_option: UseOption
var _host_held_for := 0.0
var _host_noise_time := 0.0

@onready var player: CharacterBody3D = get_parent()
@onready var camera: Camera3D = $"../Head/Camera"


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_update_local(delta)
	if multiplayer.is_server():
		_update_host(delta)


## How long this player takes for something, in seconds.
func time_of(option: UseOption) -> float:
	return option.hold_time * player.role().time_for(option)


func progress() -> float:
	if holding == null or holding.hold_time <= 0.0 or holding.dial > 0:
		return 0.0
	return minf(held_for / time_of(holding), 1.0)


## 0: not busy, 1: a quiet job, 2: a loud one. Everyone hears which.
func working() -> int:
	if player.netrunner.is_in():
		return 1
	if holding == null or holding.hold_time <= 0.0 or holding.innocent:
		return 0
	return 2 if holding.noise > 0.0 else 1


## The lock being cracked by feel, or null.
func dial() -> CanvasLayer:
	return _dial


# --- On the player's own machine ---

func _update_local(delta: float) -> void:
	var can_act: bool = player.has_control() and player.can_act() and not player.netrunner.is_in()
	var looked_at := _find_target() if can_act else null
	var stopped := false
	if holding and (looked_at != target or not _keeps_going() \
			or target.option_for(player, holding.key) != holding):
		holding = null
		stopped = true
		_request_cancel.rpc_id(1)
	target = looked_at

	if holding:
		held_for += delta
	elif target and not stopped:  # The press that stops a job must not start it again.
		for key in Interactable.KEYS:
			if Input.is_action_just_pressed(key) and target.option_for(player, key):
				if target.for_me_only:
					target.used_here.emit(target.option_for(player, key).id)
					break
				holding = target.option_for(player, key)
				held_for = 0.0
				if holding.hold_time <= 0.0:
					player.arms.show_grab(holding.id)
				_request_start.rpc_id(1, target.get_path(), key)
				break
	_update_dial()

	_update_drop(can_act and player.is_carrying(), delta)


func _update_dial() -> void:
	var wanted := holding != null and holding.dial > 0
	if wanted and _dial == null:
		_dial = preload("res://player/dial.gd").new()
		add_child(_dial)
		_dial.start(holding.dial)
		_dial.solved.connect(func() -> void: _request_finish.rpc_id(1))
	elif not wanted and _dial != null:
		_dial.queue_free()
		_dial = null


## A tap drops the bag at your feet, holding the key throws it.
func _update_drop(carrying: bool, delta: float) -> void:
	if not carrying:
		_drop_held = -1.0
	elif Input.is_action_just_pressed("drop"):
		_drop_held = 0.0
	elif _drop_held >= 0.0:
		_drop_held += delta
		var thrown := _drop_held >= THROW_AFTER
		if thrown or not Input.is_action_pressed("drop"):
			_drop_held = -1.0
			_request_drop.rpc_id(1, thrown)


## Holding the key, or not having pressed it again if the player chose that.
func _keeps_going() -> bool:
	if Settings.get_value("toggle_use") and holding.hold_time > 0.0:
		return held_for == 0.0 or not Input.is_action_just_pressed(holding.key)
	return Input.is_action_pressed(holding.key)


func _find_target() -> Interactable:
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(
			from, from - camera.global_basis.z * REACH, USABLE_LAYERS)
	# Look past teammates, so they never block a safe or a bag.
	var skip: Array[RID] = [player.get_rid()]
	for other in get_tree().get_nodes_in_group("players"):
		if not other.is_arrested() and not other.is_down():
			skip.append(other.get_rid())
	query.exclude = skip
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var found := (hit.collider as Node).get_node_or_null("Interactable") as Interactable
	return found if found and found.can_interact(player) else null


# --- On the host ---
# "authority" means Godot only accepts these from the player who owns this node.
# The host works out the option itself, so nobody can claim another role's.

@rpc("authority", "call_local", "reliable")
func _request_start(path: NodePath, key: StringName) -> void:
	if not multiplayer.is_server():
		return
	_host_target = get_node_or_null(path) as Interactable
	_host_option = _host_target.option_for(player, key) if _host_target and not _host_target.for_me_only else null
	_host_held_for = 0.0
	_host_noise_time = 0.0


## A dial was solved. Nobody finds a number quicker than this.
@rpc("authority", "call_local", "reliable")
func _request_finish() -> void:
	if multiplayer.is_server() and _host_option and _host_option.dial > 0 and _host_held_for > _host_option.dial * 0.4:
		var used := _host_option
		_host_option = null
		_host_target.interacted.emit(player, used.id)


@rpc("authority", "call_local", "reliable")
func _request_cancel() -> void:
	_host_option = null


@rpc("authority", "call_local", "reliable")
func _request_drop(thrown := false) -> void:
	if not multiplayer.is_server():
		return
	player.drop_loot(thrown)


func _update_host(delta: float) -> void:
	if _host_option == null:
		return
	if not is_instance_valid(_host_target) or not player.can_act() \
			or _host_target.option_for(player, _host_option.key) != _host_option \
			or _eyes().distance_to(_host_target.global_position) > REACH + HOST_SLACK:
		_host_option = null
		return
	_host_held_for += delta
	_host_noise_time -= delta
	if _host_option.noise > 0.0 and _host_noise_time <= 0.0:
		_host_noise_time = 1.0
		get_tree().call_group("ears", "hear", player.global_position, _host_option.noise * player.role().force_noise)
	if _host_option.dial == 0 and _host_held_for >= time_of(_host_option) - TIME_SLACK:
		var used := _host_option
		_host_option = null
		_host_target.interacted.emit(player, used.id)


func _eyes() -> Vector3:
	return player.global_position + Vector3.UP * 1.5
