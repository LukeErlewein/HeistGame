extends Node3D
## The Hacker's drone. Flies at the nearest guard in sight and shocks them.
## The host flies it; everyone else follows.

const SPEED := 7.0
const LIFE := 12.0
const SEEK_RANGE := 16.0

@export var net_position := Vector3.ZERO
@export var zapped := false:
	set(value):
		if value and not zapped and is_inside_tree():
			Sound.play_at(&"zap", global_position)
			ShotEffects.flash(self)
		zapped = value

var velocity := Vector3.ZERO
## The player who let it go.
var sender: Node3D
var _time := 0.0
var _hum: AudioStreamPlayer3D

@onready var body: Node3D = $Body


func _ready() -> void:
	net_position = position
	_hum = Sound.loop(&"drone_loop", self)
	_hum.play()


func _physics_process(delta: float) -> void:
	_time += delta
	body.rotation.y += delta * 5.0
	body.visible = not zapped
	if not multiplayer.is_server():
		position = position.lerp(net_position, 1.0 - exp(-20.0 * delta))
		return
	if zapped:
		if _time > 0.4:
			queue_free()
		return
	if _time > LIFE:
		_zap()
		return
	var target := _nearest()
	if target:
		var offset: Vector3 = target.global_position + Vector3.UP * 1.3 - global_position
		velocity = velocity.lerp(offset.normalized() * SPEED, 1.0 - exp(-6.0 * delta))
		if offset.length() < 0.7:
			target.take_hit(sender, preload("res://equipment/gear/shock_drone/shock.tres"), global_position)
			_zap()
			return
	else:
		velocity = velocity.lerp(Vector3.ZERO, 1.0 - exp(-2.0 * delta))
	var ahead := PhysicsRayQueryParameters3D.create(global_position, global_position + velocity.normalized() * 0.4, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(ahead)
	if wall:
		velocity = velocity.slide(wall.normal)
	position += velocity * delta
	net_position = position


func _zap() -> void:
	zapped = true
	_time = 0.0


func _nearest() -> Node3D:
	var best: Node3D = null
	var closest := SEEK_RANGE
	for guard: Node3D in get_tree().get_nodes_in_group("guards"):
		var chest := guard.global_position + Vector3.UP * 1.3
		var distance := chest.distance_to(global_position)
		if guard.is_down() or distance > closest:
			continue
		var line := PhysicsRayQueryParameters3D.create(global_position, chest, 1)
		if get_world_3d().direct_space_state.intersect_ray(line).is_empty():
			best = guard
			closest = distance
	return best
