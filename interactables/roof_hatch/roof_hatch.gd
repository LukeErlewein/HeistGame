extends StaticBody3D
## The locked way in from the roof. The host owns `open`.

@export var open := false:
	set(value):
		if value and not open:
			Sound.play_at(&"slide", global_position)
		open = value
		_apply()

@onready var interactable: Interactable = $Interactable
@onready var collider: CollisionShape3D = $Collider
@onready var lid: MeshInstance3D = $Lid


func _ready() -> void:
	_apply()
	interactable.interacted.connect(
			func(_player: Node3D, _option: StringName) -> void: open = true)


func _process(delta: float) -> void:
	lid.position.x = move_toward(lid.position.x, 1.3 if open else 0.0, 3.0 * delta)


func _apply() -> void:
	if is_node_ready():
		interactable.enabled = not open
		collider.set_deferred("disabled", open)
