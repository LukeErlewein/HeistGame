extends StaticBody3D
## Something to read, listen to or look at. The text is in stories.gd. The host
## notes that it was found; the page opens for whoever read it.

@export var clue: StringName
## Which of the children under "Looks" to show.
@export_enum("Paper", "Tape", "Photo", "Plaque") var look := "Paper"

## Set by the Heist.
var heist: Node

@onready var interactable: Interactable = $Interactable
@onready var glint: Node3D = $Glint


func _ready() -> void:
	for kind: Node3D in $Looks.get_children():
		kind.visible = kind.name == look
	interactable.options[0].prompt = Stories.CLUES[clue].prompt
	interactable.interacted.connect(func(player: Node3D, _option: StringName) -> void: heist.read_clue(clue, player))


## A small light marks what nobody has read yet.
func _process(_delta: float) -> void:
	glint.visible = heist != null and clue not in heist.clues


func reset() -> void:
	pass
