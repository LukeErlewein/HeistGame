extends StaticBody3D
## Raises the back shutter. The Hacker can also use it to switch the cameras
## off and, once per heist, to delay the police.

@export var shutter: Node3D
@export var cameras_off_time := 45.0

## Set by the Heist.
var heist: Node

@onready var interactable: Interactable = $Interactable
@onready var light: MeshInstance3D = $Light


func _ready() -> void:
	light.material_override = StandardMaterial3D.new()
	light.material_override.albedo_color = Color.BLACK
	light.material_override.emission_enabled = true
	light.material_override.emission_energy_multiplier = 2.2
	interactable.condition = _can_use
	interactable.interacted.connect(_on_interacted)


func _process(_delta: float) -> void:
	light.material_override.emission = Color(1, 0.12, 0.05) if shutter.closed else Color(0.42, 1, 0.12)


func _can_use(_player: Node3D, option: StringName) -> bool:
	match option:
		&"raise":
			return shutter.closed
		&"delay":
			return heist.police.can_be_delayed()
		&"cameras":
			return (get_tree().get_nodes_in_group("cameras") + get_tree().get_nodes_in_group("lasers")).any(
					func(camera: Node) -> bool: return camera.is_working())
	return false


func _on_interacted(_player: Node3D, option: StringName) -> void:
	match option:
		&"raise":
			shutter.closed = false
		&"delay":
			heist.police.hold_off()
		&"cameras":
			for thing in get_tree().get_nodes_in_group("cameras") + get_tree().get_nodes_in_group("lasers"):
				thing.switch_off(cameras_off_time)
