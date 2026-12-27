extends StaticBody3D
## Optional extra loot behind an electronic lock. The host owns `open`.

# Host only.
signal opened
signal charge_planted(target: Node3D, where: Vector3)

@export var open := false:
	set(value):
		if value and not open:
			Sound.play_at(&"slide", global_position)
		open = value
		if is_node_ready():
			interactable.enabled = not open

## Set by the Heist.
var heist: Node

@onready var interactable: Interactable = $Interactable
@onready var door: MeshInstance3D = $Door
@onready var bag_spawn: Marker3D = $BagSpawn


## For the Hacker in the cameras.
func net_info() -> Dictionary:
	return {} if open else {"name": "CABINET LOCK", "does": "unlock the cabinet", "time": 4.0, "at": global_position + Vector3.UP * 0.4}


func net_use(player: Node3D, _camera: Node3D) -> void:
	interactable.interacted.emit(player, &"hack")


func _ready() -> void:
	interactable.enabled = not open
	interactable.condition = func(_player: Node3D, option: StringName) -> bool:
		return not heist.has_charge_on(self) and (option != &"charge" or not heist.charge_used)
	interactable.interacted.connect(_on_interacted)


func _process(delta: float) -> void:
	# The door slides aside.
	door.position.x = move_toward(door.position.x, -1.5 if open else 0.0, 3.0 * delta)


## Host only. A breaching charge went off.
func blast() -> void:
	if not open:
		open = true
		opened.emit()


func _on_interacted(_player: Node3D, option: StringName) -> void:
	if option == &"charge":
		charge_planted.emit(self, to_global(Vector3(0, 0.1, 0.3)))
	else:
		blast()
