class_name Interactable
extends Node3D
## Add as a child named "Interactable" to any physics body players can use.
## The player's Interactor finds it. The host decides, then emits `interacted`.

## Host only. The player has finished using this. `option` is a UseOption id.
signal interacted(player: Node3D, option: StringName)
## Only with `for_me_only`: on the machine of whoever used it.
signal used_here(option: StringName)

const KEYS: Array[StringName] = [&"interact", &"gear"]

## For things with one simple use. Ignored if `options` has anything in it.
@export var prompt := "Use"
@export var hold_time := 0.0
## Opens something on the user's own screen, so the host has no say in it.
@export var for_me_only := false
## For each key, the first option the player is allowed to use wins.
@export var options: Array[UseOption] = []

var enabled := true
## Optional extra rule: takes the player and option id, returns a bool.
var condition := Callable()


func _ready() -> void:
	if options.is_empty():
		var simple := UseOption.new()
		simple.prompt = prompt
		simple.hold_time = hold_time
		options = [simple]


## What this key would do for this player, or null.
func option_for(player: Node3D, key: StringName) -> UseOption:
	if not enabled:
		return null
	for option in options:
		if option.key == key and option.allows(player.role_id()) \
				and (not condition.is_valid() or condition.call(player, option.id)):
			return option
	return null


func can_interact(player: Node3D) -> bool:
	return KEYS.any(func(key: StringName) -> bool: return option_for(player, key) != null)
