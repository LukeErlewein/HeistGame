extends StaticBody3D
## A guard's spare uniform on a hook. Whoever wears it is ignored by guards and
## cameras while they act normal (see Player.looks_suspicious). One per site.

## How close a guard has to be to see it is not a colleague, in meters.
const FACE_TO_FACE := 1.7

## Set by the Heist.
var heist: Node

# Decided by the host.
@export var wearer := 0:
	set(value):
		if value != wearer and is_node_ready():
			Sound.play_at(&"paper", global_position)
		wearer = value
## Somebody saw through it, so it is no use to anyone for the rest of the job.
@export var blown := false

@onready var interactable: Interactable = $Interactable
@onready var uniform: Node3D = $Uniform


func _ready() -> void:
	interactable.condition = func(player: Node3D, _option: StringName) -> bool:
		return wearer == 0 and not blown and not player.is_carrying()
	interactable.interacted.connect(func(player: Node3D, _option: StringName) -> void:
		wearer = player.name.to_int())


func _process(_delta: float) -> void:
	uniform.visible = wearer == 0 and not blown
	if wearer != 0 and is_multiplayer_authority() and heist != null \
			and not heist.players.has_node(str(wearer)):
		wearer = 0  # They left the game, so it is back on the hook.


## Host only.
func blow() -> void:
	blown = true
	wearer = 0


func reset() -> void:
	wearer = 0
	blown = false
