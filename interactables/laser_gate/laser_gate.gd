extends Node3D
## Laser beams across a passage. Step over, duck under, or wait for the gap.
## Touching one adds heat. Switching the cameras off switches these off too.

## Host only. Someone touched a beam.
signal trouble(amount: float)

## Heights of the beams, in meters.
@export var beams: Array[float] = [0.45]
@export var width := 3.0
## Seconds on and off. 0 off means always on.
@export var on_time := 2.4
@export var off_time := 0.0
@export var heat_added := 30.0

## Sent to everyone.
@export var on := true:
	set(value):
		on = value
		if is_node_ready():
			light.visible = on
			for beam in beams_shown.get_children():
				beam.visible = on
@export var trips := 0:
	set(value):
		if value > trips and is_node_ready():
			Sound.play_at(&"laser_trip", global_position + Vector3.UP)
		trips = value

## Set by the Heist.
var heist: Node

var _time := 0.0
var _off_for := 0.0
var _rest := 0.0

@onready var beams_shown: Node3D = $Beams
@onready var light: OmniLight3D = $Light


func _ready() -> void:
	var original: MeshInstance3D = $Beams/Beam
	for i in beams.size():
		var beam := original if i == 0 else original.duplicate()
		if i > 0:
			beams_shown.add_child(beam)
		beam.position.y = beams[i]
		beam.scale.y = width
	for end in [$PostLeft, $PostRight]:
		end.position.x = signf(end.position.x) * width / 2.0
	on = on


func reset() -> void:
	_off_for = 0.0
	_time = 0.0
	trips = 0


## Host only.
func switch_off(time: float) -> void:
	_off_for = maxf(_off_for, time)


func is_working() -> bool:
	return _off_for <= 0.0


## For the Hacker in the cameras.
func net_info() -> Dictionary:
	return {"name": "LASER GRID", "does": "cut the lasers for 25 seconds", "time": 2.0, "at": global_position + Vector3.UP * 1.9} if is_working() else {}


func net_use(_player: Node3D, _camera: Node3D) -> void:
	switch_off(25.0)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_time += delta
	_off_for -= delta
	_rest -= delta
	on = is_working() and (off_time <= 0.0 or fmod(_time, on_time + off_time) < on_time)
	if on and _rest <= 0.0 and heist and heist.started and not heist.complete:
		for player: Node3D in heist.players.get_children():
			if _touches(player):
				_rest = 3.0
				trips += 1
				trouble.emit(heat_added)
				return


func _touches(player: Node3D) -> bool:
	var at := to_local(player.global_position)
	if absf(at.z) > 0.24 or absf(at.x) > width / 2.0:
		return false
	var top := at.y + (1.15 if player.net_crouching else 1.75)
	return beams.any(func(height: float) -> bool: return height > at.y and height < top)
