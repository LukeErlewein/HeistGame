extends StaticBody3D
## The safe. Every role gets into it differently: see the options on the
## Interactable node. The host owns `open` and `taken`. The
## MultiplayerSynchronizer sends them to everyone, including late joiners.

# Host only.
signal opened
signal torn_out(player: Node3D)
signal charge_planted(target: Node3D, where: Vector3)

const OPEN_ANGLE := -100.0

@export var open := false:
	set(value):
		if value and not open:
			Sound.play_at(&"safe_open", global_position)
		open = value
		_apply()
## The Muscle has carried the whole safe off.
@export var taken := false:
	set(value):
		if value and not taken:
			Sound.play_at(&"safe_tear", global_position)
		taken = value
		_apply()

## Set by the Heist.
var heist: Node

@onready var interactable: Interactable = $Interactable
@onready var hinge: Node3D = $Hinge
@onready var bag_spawn: Marker3D = $BagSpawn
@onready var collider: CollisionShape3D = $Collider


func _ready() -> void:
	_apply()
	for i in interactable.options.size():
		if interactable.options[i].id == &"crack":
			interactable.options[i] = interactable.options[i].duplicate()
			interactable.options[i].dial = 3
	interactable.condition = _can_use
	interactable.interacted.connect(_on_interacted)


func _process(delta: float) -> void:
	var angle := deg_to_rad(OPEN_ANGLE) if open else 0.0
	hinge.rotation.y = move_toward(hinge.rotation.y, angle, 3.0 * delta)


## Host only. A breaching charge went off.
func blast() -> void:
	if not open and not taken:
		open = true
		opened.emit()


func _apply() -> void:
	if is_node_ready():
		interactable.enabled = not open and not taken
		visible = not taken
		collider.set_deferred("disabled", taken)


func _can_use(player: Node3D, option: StringName) -> bool:
	if heist.has_charge_on(self):
		return false
	match option:
		&"key":
			return heist.safe_key.holder_id == player.name.to_int()
		&"code":
			return heist.code_known
		&"charge":
			return not heist.charge_used
		&"tear":
			return not player.is_carrying()
	return true


func _on_interacted(player: Node3D, option: StringName) -> void:
	match option:
		&"charge":
			charge_planted.emit(self, to_global(Vector3(0.15, 0.1, 0.52)))
		&"tear":
			taken = true
			torn_out.emit(player)
		_:
			open = true
			opened.emit()
