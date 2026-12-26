extends StaticBody3D
## A shutter that drops over a doorway. The host owns `closed`.
## Guards can only path through the doorway while it is open.
## The collider stays on in the editor so the navigation bake leaves a gap,
## which the NavigationLink3D then bridges.

const OPEN_HEIGHT := 2.1

@export var closed := false:
	set(value):
		closed = value
		if is_node_ready():
			_apply()

@onready var panel: MeshInstance3D = $Panel
@onready var collider: CollisionShape3D = $Collider
@onready var link: NavigationLink3D = $Link


func _ready() -> void:
	_apply()


func _process(delta: float) -> void:
	var height := 0.0 if closed else OPEN_HEIGHT
	panel.position.y = move_toward(panel.position.y, height, 5.0 * delta)


func _apply() -> void:
	collider.set_deferred("disabled", not closed)
	link.enabled = not closed
