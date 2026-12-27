extends StaticBody3D
## The key to the safe. It starts on a guard's belt, and is then either with a
## player or lying on the floor. The host decides which.

@export var guard: Node3D
## From the middle of their hips: right, up and back.
@export var belt_offset := Vector3(0.2, -0.06, -0.03)

# Sent to everyone by the MultiplayerSynchronizer.
@export_group("Network")
@export var on_guard := true
## Network id of the player who has it, or 0.
@export var holder_id := 0:
	set(value):
		if value != holder_id and is_inside_tree():
			Sound.play_at(&"key", global_position)
		holder_id = value
@export var net_position := Vector3.ZERO

var _holder_was_at := Vector3.ZERO

@onready var interactable: Interactable = $Interactable
@onready var collider: CollisionShape3D = $Collider


func _ready() -> void:
	guard.key = self
	interactable.interacted.connect(
			func(player: Node3D, _option: StringName) -> void: give_to(player))


func reset() -> void:
	on_guard = true
	holder_id = 0


## Host only.
func give_to(player: Node3D) -> void:
	on_guard = false
	holder_id = player.name.to_int()
	_holder_was_at = player.global_position


## Host only. Falls to the floor if this player has it.
func drop_from(id: int) -> void:
	if id == 0 or holder_id != id:
		return
	holder_id = 0
	var from := _holder_was_at + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	net_position = (hit.position if hit else _holder_was_at) + Vector3.UP * 0.06


func _physics_process(_delta: float) -> void:
	var on_floor := not on_guard and holder_id == 0
	collider.disabled = not on_floor
	interactable.enabled = on_floor
	visible = on_guard or on_floor
	if on_guard:
		_hang()
	elif on_floor:
		global_transform = Transform3D(Basis(), net_position)
	elif multiplayer.is_server():
		var holder: Node3D = null
		for player in get_tree().get_nodes_in_group("players"):
			if player.name.to_int() == holder_id and not player.is_queued_for_deletion():
				holder = player
		if holder:
			_holder_was_at = holder.global_position
		else:
			drop_from(holder_id)


## Smoother than physics steps, so it does not lag behind their walk.
func _process(_delta: float) -> void:
	if on_guard:
		_hang()


## Flat against the hip, wherever the body goes.
func _hang() -> void:
	var skeleton: Skeleton3D = guard.rig.skeleton
	var hips := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("pelvis"))
	global_transform = Transform3D(guard.global_basis * Basis(Vector3.UP, PI / 2.0),
			hips.origin + guard.global_basis * belt_offset)
