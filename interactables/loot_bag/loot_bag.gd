extends RigidBody3D
## Loot, either a bag or the whole safe (`is_safe`). One player can carry it on
## their back. The host owns who carries it and runs its physics. Other
## machines glide to the position that arrives.

const FALL_LIMIT := -15.0
## How far guards hear it hit the floor, in meters.
const LANDING_NOISE := 7.0

## The torn-out safe: much slower to carry.
@export var is_safe := false
## What is in it, such as "the guns". Empty means it came from the safe.
@export var contents := ""
@export var carry_offset := Vector3(0, 1.15, 0.38)
@export var drop_reach := 0.8
## Keep this far from walls when dropped.
@export var drop_margin := 0.35

# Sent to everyone by the MultiplayerSynchronizer, including late joiners.
@export var net_position := Vector3.ZERO
## Network id of the player carrying it, or 0.
@export var carrier_id := 0:
	set(value):
		if value != carrier_id and is_inside_tree():
			Sound.play_at(&"bag_up" if value else &"bag_drop", global_position)
			if value:
				Sound.play_at(&"zipper", global_position)
		carrier_id = value
		if is_node_ready():
			interactable.enabled = carrier_id == 0

var _spawn_position := Vector3.ZERO
var _last_safe_spot := Vector3.ZERO
var _falling := false
## Host only. Who had it last.
var moved_by := 0

@onready var interactable: Interactable = $Interactable
@onready var collider: CollisionShape3D = $Collider


func _enter_tree() -> void:
	_spawn_position = position
	net_position = position


func _ready() -> void:
	if contents:
		interactable.options[0].prompt = "Pick up " + contents
		var material: StandardMaterial3D = load("res://assets/surfaces/canvas.tres").duplicate()
		material.albedo_color = Color(0.85, 0.5, 0.2)
		$Mesh.material_override = material
	interactable.enabled = carrier_id == 0
	interactable.condition = func(player: Node3D, _option: StringName) -> bool: return not player.is_carrying()
	interactable.interacted.connect(
			func(player: Node3D, _option: StringName) -> void:
				carrier_id = player.name.to_int()
				moved_by = carrier_id)


func _physics_process(delta: float) -> void:
	var carrier := _find_carrier()
	var is_host := multiplayer.is_server()
	if is_host and carrier_id != 0 and carrier == null:
		# The carrier left the game.
		_release(_last_safe_spot, Vector3.ZERO)

	freeze = not is_host or carrier_id != 0
	collider.disabled = carrier_id != 0
	# The carrier would only see it blocking their view.
	visible = carrier_id == 0 or carrier_id != multiplayer.get_unique_id()

	if carrier:
		global_position = carrier.global_transform * carry_offset
		global_rotation = Vector3(0, carrier.global_rotation.y, 0)
		_last_safe_spot = carrier.global_position + Vector3.UP
	elif not is_host:
		position = position.lerp(net_position, 1.0 - exp(-20.0 * delta))
	if is_host:
		if position.y < FALL_LIMIT:
			_release(_spawn_position, Vector3.ZERO)
		net_position = position
		if linear_velocity.y < -2.5:
			_falling = true
		elif _falling and linear_velocity.y > -0.5:
			_falling = false
			if carrier_id == 0:
				get_tree().call_group("ears", "hear", position, LANDING_NOISE)


func label() -> String:
	return "the safe" if is_safe else contents if contents else "the loot from the safe"


## Host only. Puts the bag down in front of whoever carries it.
func drop() -> void:
	_let_go(Vector3.ZERO)


## Host only.
func throw(direction: Vector3, speed: float) -> void:
	_let_go(direction * speed + Vector3.UP * speed * 0.3)


func _let_go(push: Vector3) -> void:
	var carrier := _find_carrier()
	if carrier == null:
		return
	# Stop short of walls so the bag can't be pushed through them.
	var from := carrier.global_position + Vector3.UP
	var forward := -carrier.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(
			from, from + forward * (drop_reach + drop_margin), collision_mask)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var distance := drop_reach
	if hit:
		distance = maxf(from.distance_to(hit.position) - drop_margin, 0.0)
	if hit:
		push = Vector3.ZERO
	elif push == Vector3.ZERO:
		push = forward * 1.5
	_release(from + forward * distance, push)


func _release(spot: Vector3, push: Vector3) -> void:
	carrier_id = 0
	global_position = spot
	freeze = false
	linear_velocity = push


func _find_carrier() -> Node3D:
	if carrier_id == 0:
		return null
	for player in get_tree().get_nodes_in_group("players"):
		if player.name.to_int() == carrier_id and not player.is_queued_for_deletion():
			return player
	return null
