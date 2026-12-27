class_name SoundSpot
extends Node3D
## Something in the level that can be heard: a room full of people, a phone.
## Only for atmosphere, so guards never hear it and it is not sent to anyone.

## An id from sound.gd. One that ends in "_loop" keeps playing.
@export var sound: StringName
## For the others: seconds between two times, more or less.
@export var every := 40.0
@export var softer := 0.0
## Goes quiet once the alarm is on.
@export var calm_only := true

var _loop: AudioStreamPlayer3D
var _wait := 0.0


func _ready() -> void:
	_wait = randf_range(0.2, 1.0) * every
	if String(sound).ends_with("_loop"):
		_loop = Sound.loop(sound, self)
		_loop.volume_db += softer


func _process(delta: float) -> void:
	var heist := get_tree().get_first_node_in_group("heist")
	var on: bool = heist != null and heist.started and not heist.complete and is_visible_in_tree() \
			and not (calm_only and heist.heat.level == heist.heat.Level.ALARM)
	if _loop:
		if _loop.playing != on:
			_loop.playing = on
	elif on:
		_wait -= delta
		if _wait <= 0.0:
			_wait = every * randf_range(0.6, 1.5)
			Sound.play_at(sound, global_position, softer)
