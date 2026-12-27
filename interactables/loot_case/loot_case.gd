extends StaticBody3D
## A small locked case with one bag of loot in it. Place as many as you like in
## a level and give each its own `contents`. The host owns `open`.

## Host only.
signal opened

## What the bag is called, such as "the watches".
@export var contents := "the loot"
@export var title := "Case":
	set(value):
		title = value
		if is_node_ready():
			label.text = title
@export var open := false:
	set(value):
		if value and not open:
			Sound.play_at(&"case_open", global_position)
		open = value
		if is_node_ready():
			interactable.enabled = not open
			label.visible = not open

@onready var interactable: Interactable = $Interactable
@onready var lid: Node3D = $Lid
@onready var bag_spawn: Marker3D = $BagSpawn
@onready var label: Label3D = $Label


func _ready() -> void:
	label.text = title
	label.visible = not open
	interactable.enabled = not open
	interactable.interacted.connect(_on_interacted)


## Host only. A shotgun is a key too.
func take_hit(player: Node3D, weapon: Weapon, _where: Vector3) -> int:
	if open or not weapon.opens_cases or player.global_position.distance_to(global_position) > 5.0:
		return 0
	_on_interacted(player, &"shot")
	return 2


func _process(delta: float) -> void:
	lid.rotation.x = move_toward(lid.rotation.x, deg_to_rad(-100.0) if open else 0.0, 5.0 * delta)


func _on_interacted(_player: Node3D, _option: StringName) -> void:
	open = true
	opened.emit()
