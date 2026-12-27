extends Node3D
## Ammo a broken android drops. Whoever walks over it takes it. The host
## decides, and the spawner removes it for everyone.

const REACH := 1.3
const STAYS := 75.0
const REFILL := 0.2

var _time := 0.0
var _floor := 0.0
var _speed := 1.5

@onready var body: Node3D = $Body


func _ready() -> void:
	var from := global_position
	var down := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 12.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(down)
	_floor = hit.position.y if hit else from.y - 0.9


func _physics_process(delta: float) -> void:
	_time += delta
	# It hops out and lands.
	_speed -= 9.8 * delta
	global_position.y = maxf(global_position.y + _speed * delta, _floor + 0.02)
	body.rotation.y = _time * 1.2
	body.position.y = 0.12 + sin(_time * 2.6) * 0.03
	if not multiplayer.is_server() or _time < 0.5 or is_queued_for_deletion():
		return
	for player in get_tree().get_nodes_in_group("players"):
		if player.can_act() and player.global_position.distance_to(global_position) < REACH and not player.arms.loadout().is_empty():
			player.arms.refill.rpc_id(player.name.to_int(), REFILL)
			queue_free()
			return
	if _time > STAYS:
		queue_free()
