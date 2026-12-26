extends Control
## Shows the objective, what you can use, and whether you carry loot.

@export var heist: Node

@onready var objective: Label = $Objective
@onready var prompt: Label = $Prompt
@onready var progress: ProgressBar = $Progress
@onready var carrying: Label = $Carrying


func _process(_delta: float) -> void:
	visible = not heist.complete
	var player := get_tree().get_first_node_in_group("local_player")
	objective.text = heist.objective()
	prompt.visible = player != null and player.interactor.target != null
	progress.visible = player != null and player.interactor.progress() > 0.0
	carrying.visible = player != null and player.is_carrying()
	if prompt.visible:
		var target: Interactable = player.interactor.target
		prompt.text = "%s E: %s" % ["Hold" if target.hold_time > 0.0 else "Press", target.prompt]
	if progress.visible:
		progress.value = player.interactor.progress()
