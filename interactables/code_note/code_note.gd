extends StaticBody3D
## The note with the safe's code. The host puts it in a random spot upstairs.

## Each child is a place the note can be.
@export var spots: Node3D
## Which spot. Sent to everyone.
@export var spot := 0:
	set(value):
		spot = value
		if is_node_ready():
			_apply()

## Set by the Heist.
var heist: Node

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	_apply()
	interactable.condition = func(_player: Node3D, _option: StringName) -> bool:
		return not heist.code_known
	interactable.interacted.connect(
			func(_player: Node3D, _option: StringName) -> void: heist.code_known = true)


## Host only.
func shuffle() -> void:
	spot = randi() % spots.get_child_count()


func _apply() -> void:
	global_position = spots.get_child(spot).global_position
