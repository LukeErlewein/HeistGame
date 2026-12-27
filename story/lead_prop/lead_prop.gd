extends StaticBody3D
## The thing to do once the crew has every clue of a story. Until then it is
## just part of the furniture.

enum Effect { SEND_GUARDS, SOOTHE_OZMO, CAMERAS_OFF }

@export var story: StringName
@export var effect := Effect.SEND_GUARDS
@export var prompt := "Use"
@export var seconds := 50.0
## SEND_GUARDS: one child per guard. They look the way it points (-Z).
@export var posts: Node3D
@export_enum("Intercom", "Player", "Microphone", "Terminal") var look := "Intercom"

## Set by the Heist.
var heist: Node

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	for kind: Node3D in $Looks.get_children():
		kind.visible = kind.name == look
	interactable.options[0].prompt = prompt
	interactable.condition = func(_player: Node3D, _option: StringName) -> bool:
		return heist.knows(story) and not heist.has_used(story)
	interactable.interacted.connect(func(_player: Node3D, _option: StringName) -> void: _use())


func reset() -> void:
	pass


## Host only.
func _use() -> void:
	heist.use_story(story)
	match effect:
		Effect.SEND_GUARDS:
			var guards: Array = heist.here(&"guards").filter(func(g: Node) -> bool: return not g.arrests)
			for i in guards.size():
				guards[i].send_to(posts.get_child(i % posts.get_child_count()), seconds)
		Effect.SOOTHE_OZMO:
			for ozmo in heist.here(&"civilians"):
				ozmo.soothe()
		Effect.CAMERAS_OFF:
			for thing in heist.here(&"cameras") + heist.here(&"lasers"):
				thing.switch_off(seconds)
