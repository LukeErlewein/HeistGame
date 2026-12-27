class_name SmokeBomb
extends RigidBody3D
## Thrown, then a cloud nobody can see through: guards, cameras or players.
## The host moves it. `burst` tells everyone when the cloud starts.

const FUSE := 0.9
const CLOUD_TIME := 14.0
const RADIUS := 2.8

@export var net_position := Vector3.ZERO
@export var burst := false:
	set(value):
		if value and not burst and is_inside_tree():
			Sound.play_at(&"smoke", global_position)
		burst = value

var velocity := Vector3.ZERO
var _time := 0.0

@onready var cloud: GPUParticles3D = $Cloud


## Whether a cloud is in the way between two places.
static func blocks(tree: SceneTree, from: Vector3, to: Vector3) -> bool:
	for bomb: Node3D in tree.get_nodes_in_group("smoke"):
		if bomb.burst and Geometry3D.get_closest_point_to_segment(bomb.global_position + Vector3.UP, from, to) \
				.distance_to(bomb.global_position + Vector3.UP) < RADIUS:
			return true
	return false


func _ready() -> void:
	net_position = position
	if multiplayer.is_server():
		linear_velocity = velocity
	else:
		freeze = true


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		net_position = position
		_time += delta
		if not burst and _time > FUSE:
			burst = true
			freeze = true
		if _time > FUSE + CLOUD_TIME + 4.0:
			queue_free()
		elif _time > FUSE + CLOUD_TIME:
			remove_from_group("smoke")
	else:
		position = position.lerp(net_position, 1.0 - exp(-20.0 * delta))
		if burst:
			_time += delta
	cloud.emitting = burst and _time < FUSE + CLOUD_TIME - 2.0
