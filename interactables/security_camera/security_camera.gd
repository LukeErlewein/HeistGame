extends StaticBody3D
## A camera that sweeps from side to side. Being seen fills a meter; when it is
## full, the crew gains heat. The host decides, and everyone gets the result.

## Host only. The meter filled up for this player.
signal spotted(player: Node3D)

const BLOCKS_SIGHT := 1  # World only, so cameras see through glass.

@export var sight_range := 8.0
## Full width of the view, in degrees.
@export var sight_angle := 50.0
## How far it turns each way, in degrees, and seconds for a full sweep.
@export var sweep_angle := 45.0
@export var sweep_time := 9.0
@export var notice_time := 1.5
@export var forget_rate := 0.5
## Seconds before it can report the same person again.
@export var report_delay := 6.0

# Sent to everyone by the MultiplayerSynchronizer.
@export_group("Network")
@export var net_yaw := 0.0
## How much each player has been noticed: network id -> 0 to 1.
@export var noticed := {}
@export var off := false:
	set(value):
		if value and not off:
			Sound.play_at(&"power_down", global_position)
		off = value
@export var broken := false:
	set(value):
		if value and not broken:
			Sound.play_at(&"smash", global_position)
		broken = value

## Host only. The Heist turns this on while a heist is running.
var active := false

var _time := 0.0
var _off_for := 0.0
var _reported := {}

@onready var head: Node3D = $Head
@onready var beam: SpotLight3D = $Head/Beam
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	interactable.condition = func(_player: Node3D, _option: StringName) -> bool: return not broken
	interactable.interacted.connect(
			func(_player: Node3D, _option: StringName) -> void:
				broken = true
				noticed = {})


func reset() -> void:
	noticed = {}
	off = false
	broken = false
	_off_for = 0.0
	_reported.clear()


## Host only. Shot. The Hacker's gun only switches it off for a while.
func take_hit(_player: Node3D, weapon: Weapon, _where: Vector3) -> int:
	if broken or (weapon.damage <= 0.0 and weapon.stun_time <= 0.0):
		return 0
	if &"hacker" in weapon.roles:
		switch_off(20.0)
	else:
		broken = true
		noticed = {}
	return 2


func is_working() -> bool:
	return not off and not broken


## Host only.
func switch_off(seconds: float) -> void:
	off = true
	_off_for = maxf(_off_for, seconds)
	noticed = {}


## For the Hacker in another camera.
func net_info() -> Dictionary:
	return {"name": "CAMERA", "does": "freeze its picture for 40 seconds", "time": 1.6, "at": head.global_position} if is_working() else {}


func net_use(_player: Node3D, _camera: Node3D) -> void:
	switch_off(40.0)


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		if active:
			_off_for -= delta
			if off and _off_for <= 0.0:
				off = false
			if is_working():
				_time += delta
				net_yaw = deg_to_rad(sweep_angle) * sin(TAU * _time / sweep_time)
				_look(delta)
		head.rotation.y = net_yaw
	else:
		head.rotation.y = lerp_angle(head.rotation.y, net_yaw, 1.0 - exp(-20.0 * delta))
	head.rotation.x = deg_to_rad(-70.0 if broken else -25.0)
	beam.visible = is_working()


func _look(delta: float) -> void:
	var updated := {}
	for player in get_tree().get_nodes_in_group("players"):
		if player.is_queued_for_deletion():
			continue
		var id: int = player.name.to_int()
		var level: float = noticed.get(id, 0.0)
		_reported[id] = maxf(_reported.get(id, 0.0) - delta, 0.0)
		if _reported[id] <= 0.0 and _can_see(player):
			level += delta * player.role().camera_visibility / notice_time
			if level >= 1.0:
				level = 0.0
				_reported[id] = report_delay
				spotted.emit(player)
		else:
			level -= forget_rate * delta
		updated[id] = clampf(level, 0.0, 1.0)
	noticed = updated


func _can_see(player: Node3D) -> bool:
	if player.is_at_spawn() or not player.can_act() or player.vitals.using(Role.Power.FADE):
		return false
	var target: Vector3 = player.head.global_position
	var offset := target - head.global_position
	if offset.length() > sight_range or player.heist.fools(player, offset.length()) \
			or player.heist.tolerates(player):
		return false
	if SmokeBomb.blocks(get_tree(), head.global_position, target):
		return false
	var forward := -head.global_basis.z
	var angle := Vector2(forward.x, forward.z).angle_to(Vector2(offset.x, offset.z))
	if absf(angle) > deg_to_rad(sight_angle / 2.0):
		return false
	var query := PhysicsRayQueryParameters3D.create(head.global_position, target, BLOCKS_SIGHT)
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()
