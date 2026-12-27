extends StaticBody3D
## A shutter that drops over a doorway. The host owns `closed` and `broken`.
## Guards can only path through the doorway while it is open.
## The collider stays on in the editor so the navigation bake leaves a gap,
## which the NavigationLink3D then bridges.

## Host only.
signal charge_planted(target: Node3D, where: Vector3)

const OPEN_HEIGHT := 2.1

@export var closed := false:
	set(value):
		if value != closed and is_inside_tree():
			Sound.play_at(&"shutter", global_position)
		closed = value
		_apply()
## Blown apart, so it can't close again.
@export var broken := false:
	set(value):
		broken = value
		_apply()

## Set by the Heist.
var heist: Node

@onready var panel: MeshInstance3D = $Panel
@onready var collider: CollisionShape3D = $Collider
@onready var link: NavigationLink3D = $Link
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	_apply()
	interactable.condition = func(_player: Node3D, option: StringName) -> bool:
		return not heist.has_charge_on(self) and (option != &"charge" or not heist.charge_used)
	interactable.interacted.connect(_on_interacted)


func _process(delta: float) -> void:
	var height := 0.0 if closed else OPEN_HEIGHT
	panel.position.y = move_toward(panel.position.y, height, 5.0 * delta)


## Host only. A breaching charge went off.
func blast() -> void:
	broken = true
	closed = false


## For the Hacker in the cameras.
func net_info() -> Dictionary:
	return {"name": "SHUTTER", "does": "raise the shutter", "time": 4.0, "at": global_position + Vector3.UP * 0.6} if closed else {}


func net_use(_player: Node3D, _camera: Node3D) -> void:
	closed = false


func _apply() -> void:
	if is_node_ready():
		collider.set_deferred("disabled", not closed)
		link.enabled = not closed
		panel.visible = not broken
		interactable.enabled = closed


func _on_interacted(player: Node3D, option: StringName) -> void:
	if option == &"charge":
		var side := signf(to_local(player.global_position).z)
		charge_planted.emit(self, to_global(Vector3(0, 0.1, 0.14 * side)))
	else:
		closed = false
