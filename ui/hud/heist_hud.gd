extends Control
## Shows the objective, what you can use, whether you carry loot, and how
## close a guard is to noticing you.

@export var heist: Node

@onready var objective: Label = $Objective
@onready var prompt: Label = $Prompt
@onready var progress: ProgressBar = $Progress
@onready var carrying: Label = $Carrying
@onready var notice: ProgressBar = $Notice
@onready var caught: Label = $Caught

var _caught_time := 0.0


func _ready() -> void:
	heist.i_was_caught.connect(func() -> void: _caught_time = 4.0)


func _process(delta: float) -> void:
	visible = not heist.complete
	var player := get_tree().get_first_node_in_group("local_player")
	objective.text = heist.objective()
	prompt.visible = player != null and player.interactor.target != null
	progress.visible = player != null and player.interactor.progress() > 0.0
	carrying.visible = player != null and player.is_carrying()
	_update_notice()
	_caught_time -= delta
	caught.visible = _caught_time > 0.0
	if prompt.visible:
		var target: Interactable = player.interactor.target
		prompt.text = "%s E: %s" % ["Hold" if target.hold_time > 0.0 else "Press", target.prompt]
	if progress.visible:
		progress.value = player.interactor.progress()


func _update_notice() -> void:
	var level := 0.0
	for guard in get_tree().get_nodes_in_group("guards"):
		level = maxf(level, guard.noticed.get(multiplayer.get_unique_id(), 0.0))
	notice.visible = level > 0.01
	notice.value = level
	notice.modulate = Color.YELLOW.lerp(Color.RED, level)
