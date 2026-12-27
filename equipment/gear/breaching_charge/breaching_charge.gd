extends Node3D
## A planted charge. The host runs the fuse, then blasts whatever it is on.

const FUSE := 4.0
const NOISE := 30.0
const FLASH_TIME := 0.6

# Sent to everyone by the MultiplayerSynchronizer.
@export var fuse := FUSE
@export var exploded := false:
	set(value):
		if value and not exploded and is_inside_tree():
			Sound.play_at(&"blast", global_position)
		exploded = value

## What it is stuck to. Set when spawned, on every machine.
var target: Node3D

var _flash := 0.0
var _beeped := 0

@onready var body: MeshInstance3D = $Body
@onready var flash: MeshInstance3D = $Flash
@onready var light: OmniLight3D = $Light
@onready var countdown: Label3D = $Countdown


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		if not exploded:
			fuse -= delta
			if fuse <= 0.0:
				exploded = true
				target.blast()
				get_tree().call_group("guards", "hear", global_position, NOISE)
		elif _flash > FLASH_TIME + 0.3:
			queue_free()
	if exploded:
		_flash += delta
	body.visible = not exploded
	countdown.visible = not exploded
	countdown.text = str(maxi(ceili(fuse), 0))
	if not exploded and ceili(fuse) != _beeped:
		_beeped = ceili(fuse)
		Sound.play_at(&"fuse_beep", global_position)
	var soft: bool = Settings.get_value("reduce_flashing")
	flash.visible = exploded and _flash < FLASH_TIME and not soft
	flash.scale = Vector3.ONE * (0.3 + _flash * 4.0)
	flash.transparency = clampf(_flash / FLASH_TIME, 0.0, 1.0)
	light.light_energy = (1.0 if soft else 8.0) * maxf(1.0 - _flash / FLASH_TIME, 0.0) if exploded else 0.0
