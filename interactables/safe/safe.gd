extends StaticBody3D
## A safe that anyone can open by holding the interact key.
## The host owns `open`. The MultiplayerSynchronizer sends it to everyone,
## including late joiners.

## Host only.
signal opened

const OPEN_ANGLE := -100.0

@export var open := false:
	set(value):
		open = value
		if is_node_ready():
			interactable.enabled = not open

@onready var interactable: Interactable = $Interactable
@onready var hinge: Node3D = $Hinge
@onready var bag_spawn: Marker3D = $BagSpawn


func _ready() -> void:
	interactable.enabled = not open
	interactable.interacted.connect(_on_interacted)


func _process(delta: float) -> void:
	var angle := deg_to_rad(OPEN_ANGLE) if open else 0.0
	hinge.rotation.y = move_toward(hinge.rotation.y, angle, 3.0 * delta)


func _on_interacted(_player: Node3D) -> void:
	open = true
	opened.emit()
