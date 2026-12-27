extends StaticBody3D
## A deposit box in the bank's vault. Loose cash goes straight into the take,
## no bag needed, but it takes time and forcing one is loud.

const OPEN_ANGLE := deg_to_rad(-115.0)

@export var least := 800
@export var most := 3500

## Sent to everyone.
@export var open := false:
	set(value):
		if value and not open and is_node_ready():
			Sound.play_at(&"case_open", global_position)
		open = value
		if is_node_ready():
			interactable.enabled = not open

## Set by the Heist.
var heist: Node

@onready var interactable: Interactable = $Interactable
@onready var hinge: Node3D = $Hinge


func _ready() -> void:
	interactable.enabled = not open
	interactable.interacted.connect(func(player: Node3D, _option: StringName) -> void: _empty(player.role().cash))


func _process(delta: float) -> void:
	hinge.rotation.y = move_toward(hinge.rotation.y, OPEN_ANGLE if open else 0.0, 5.0 * delta)


func reset() -> void:
	open = false


## Host only.
func _empty(luck: float) -> void:
	open = true
	heist.pocketed += snappedi(int(randi_range(least, most) * luck), 100)
