extends StaticBody3D
## A maintenance socket in the building's network. The Hacker plugs in here and
## leaves their body behind: from then on they see through the cameras and open
## things from there. See player/netrunner.gd.

## Set by the Heist.
var heist: Node


func _ready() -> void:
	$Interactable.options = [Breach._way(&"jack_in", &"interact", "Plug into the building", 0.0, [&"hacker"])] as Array[UseOption]
	$Interactable.for_me_only = true
	$Interactable.used_here.connect(func(_option: StringName) -> void:
		get_tree().get_first_node_in_group("local_player").netrunner.start(self))


func reset() -> void:
	pass
