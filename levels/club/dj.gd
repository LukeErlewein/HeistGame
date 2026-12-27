extends Node3D
## NULL, the famous DJ, who is not who you think. Only for show: every machine
## runs its own.

@export var party: Party

var _rig: CharacterRig


func _ready() -> void:
	_rig = CharacterRig.new()
	_rig.kind = CharacterRig.Kind.ANDROID
	add_child(_rig)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_rig.move(0.0, false, false, &"Crouch_Idle" if not party.is_on() else &"Zombie_Idle" if party.is_hoarse() else &"Dance")
