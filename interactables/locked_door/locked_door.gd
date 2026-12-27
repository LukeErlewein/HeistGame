extends StaticBody3D
## A locked door that stays open once someone gets through it. The host owns
## `open`. Guards can path through it only while it is open, like the shutter.

const OPEN_ANGLE := deg_to_rad(105.0)

@export var open := false:
	set(value):
		if value and not open:
			Sound.play_at(&"door_open", global_position)
		open = value
		_apply()

## Set by the Heist.
var heist: Node

@onready var interactable: Interactable = $Interactable
@onready var collider: CollisionShape3D = $Collider
@onready var hinge: Node3D = $Hinge
@onready var link: NavigationLink3D = $Link


func _ready() -> void:
	_apply()
	interactable.options = interactable.options + ([VaultDoor.voice_option()] as Array[UseOption])
	interactable.condition = func(_player: Node3D, option: StringName) -> bool: return option != &"voice" or heist.voice
	interactable.interacted.connect(func(_player: Node3D, _option: StringName) -> void: open = true)


func _process(delta: float) -> void:
	hinge.rotation.y = move_toward(hinge.rotation.y, OPEN_ANGLE if open else 0.0, 4.0 * delta)


func reset() -> void:
	open = false


## For the Hacker in the cameras. See player/netrunner.gd.
func net_info() -> Dictionary:
	return {} if open else {"name": "DOOR LOCK", "does": "unlock the door", "time": 3.0, "at": global_position + Vector3.UP * 1.1}


func net_use(_player: Node3D, _camera: Node3D) -> void:
	open = true


func _apply() -> void:
	if is_node_ready():
		interactable.enabled = not open
		collider.set_deferred("disabled", open)
		link.enabled = open
