extends StaticBody3D
## A bag the whole crew can use a few times: first aid or ammo.

@export_enum("medic", "ammo") var kind := "medic"
## Uses left. Sent to everyone.
@export var left := 3

@onready var interactable: Interactable = $Interactable
@onready var label: Label3D = $Label


func _ready() -> void:
	interactable.options[0].prompt = "Patch yourself up" if kind == "medic" else "Take ammo"
	interactable.condition = func(player: Node3D, _option: StringName) -> bool:
		return left > 0 and (kind == "ammo" or player.vitals.health < player.vitals.max_health())
	interactable.interacted.connect(_on_used)


func _process(_delta: float) -> void:
	label.text = "%s\n%d left" % ["MEDIC" if kind == "medic" else "AMMO", left]


func _on_used(player: Node3D, _option: StringName) -> void:
	left -= 1
	if kind == "medic":
		player.vitals.heal()
	else:
		player.arms.refill.rpc_id(player.name.to_int(), 1.0)
	if left <= 0:
		get_tree().create_timer(1.0).timeout.connect(queue_free)
