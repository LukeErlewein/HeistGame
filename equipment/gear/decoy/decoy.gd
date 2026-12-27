extends RigidBody3D
## The Grifter's decoy: a toy radio that plays a terrible song. Guards go and
## see what it is. The host moves it.

const FUSE := 1.2
const PLAY_TIME := 16.0
const NOISE := 13.0

@export var net_position := Vector3.ZERO
@export var playing := false:
	set(value):
		playing = value
		if is_node_ready() and _song.playing != value:
			_song.playing = value

var velocity := Vector3.ZERO
var _time := 0.0
var _noise_in := 0.0
var _song: AudioStreamPlayer3D

@onready var body: Node3D = $Body


func _ready() -> void:
	_song = Sound.loop(&"decoy_loop", self)
	_song.playing = playing
	net_position = position
	if multiplayer.is_server():
		linear_velocity = velocity
	else:
		freeze = true


func _physics_process(delta: float) -> void:
	_time += delta
	if playing:
		body.scale = Vector3.ONE * (1.0 + absf(sin(_time * 9.0)) * 0.08)
	if not multiplayer.is_server():
		position = position.lerp(net_position, 1.0 - exp(-20.0 * delta))
		return
	net_position = position
	if playing != (_time > FUSE and _time < FUSE + PLAY_TIME):
		playing = not playing
	if playing:
		_noise_in -= delta
		if _noise_in <= 0.0:
			_noise_in = 3.0
			get_tree().call_group("ears", "hear", global_position, NOISE)
	if _time > FUSE + PLAY_TIME + 1.0:
		queue_free()
