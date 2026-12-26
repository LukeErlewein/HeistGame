extends StaticBody3D
## Raises the shutter it is linked to. Only usable while the shutter is down.

@export var shutter: Node3D

@onready var interactable: Interactable = $Interactable
@onready var light: MeshInstance3D = $Light


func _ready() -> void:
	light.material_override = StandardMaterial3D.new()
	light.material_override.albedo_color = Color.BLACK
	light.material_override.emission_enabled = true
	interactable.interacted.connect(func(_player: Node3D, _option: StringName) -> void: shutter.closed = false)


func _process(_delta: float) -> void:
	interactable.enabled = shutter.closed
	light.material_override.emission = Color.RED if shutter.closed else Color.GREEN
