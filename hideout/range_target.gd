extends StaticBody3D
## A target for the shooting range. Falls over when hit and gets back up.

const UP_AFTER := 1.6

var _down_for := 0.0

@onready var plate: Node3D = $Plate


## Host only, like everything that can be shot.
func take_hit(_player: Node3D, _weapon: Weapon, _where: Vector3) -> int:
	if _down_for > 0.0:
		return 0
	_fall.rpc()
	return 1


@rpc("authority", "call_local", "unreliable")
func _fall() -> void:
	_down_for = UP_AFTER
	Sound.play_at(&"shield_hit", global_position, -6.0)


func _process(delta: float) -> void:
	_down_for -= delta
	plate.rotation.x = lerp_angle(plate.rotation.x, deg_to_rad(-82.0) if _down_for > 0.0 else 0.0, 1.0 - exp(-14.0 * delta))
