class_name Interactable
extends Node3D
## Add as a child named "Interactable" to any physics body players can use.
## The player's Interactor finds it. The host decides, then emits `interacted`.

## Host only. The player has finished using this.
signal interacted(player: Node3D)

@export var prompt := "Use"
## Seconds the key must be held. 0 means a single press.
@export var hold_time := 0.0

var enabled := true
## Optional extra rule: takes the player, returns whether they may use this.
var condition := Callable()


func can_interact(player: Node3D) -> bool:
	return enabled and (not condition.is_valid() or condition.call(player))
