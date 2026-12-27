extends Node3D
## Makes its child lights pulse while the alarm is on.

@export var energy := 3.0

var on := false

var _time := 0.0


func _process(delta: float) -> void:
	visible = on
	_time += delta
	for light: Light3D in get_children():
		light.light_energy = energy * (0.5 if Settings.get_value("reduce_flashing") else 0.5 + 0.5 * sin(_time * 5.0))
