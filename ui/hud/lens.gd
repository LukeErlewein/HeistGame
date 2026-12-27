extends TextureRect
## The display in your eye. The panels are drawn flat in the SubViewport below
## this, and a shader bends that picture round your view. It trails a little
## behind when you look around, and tears when you are hurt.
## A SubViewport is a separate picture that Godot draws and hands back as a texture.

## The panels are redrawn this often. That is enough to read and costs half as much.
const REDRAW := 1.0 / 30.0
const MOST_SWAY := 0.02

@export var heist: Node

var _wait := 0.0
var _sway := Vector2.ZERO
var _facing := Vector2.ZERO
var _glitch := 0.0
var _boot := 0.0
var _player: Node3D
var _was_level := 0
var _was_started := false

@onready var view: SubViewport = $Lens


func _ready() -> void:
	texture = view.get_texture()
	_fit()
	get_tree().root.size_changed.connect(_fit)
	Settings.changed.connect(func(id: String) -> void:
		if id == "ui_scale":
			_fit.call_deferred())
	for panel in view.get_children():
		if panel is HudDraw:
			panel.by_lens = true


## As many pixels as the window, and the same measures as the rest of the HUD.
func _fit() -> void:
	view.size = get_tree().root.size.max(Vector2i.ONE)
	view.size_2d_override = Vector2i(get_viewport_rect().size)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_boot = 0.0
		return
	var player := get_tree().get_first_node_in_group("local_player") as Node3D
	if player != _player:
		_player = player
		if player:
			player.vitals.hurt.connect(func(amount: float) -> void: tear(0.25 + amount * 0.015))
	if heist.started != _was_started:
		_was_started = heist.started
		_boot = 0.0
	if heist.heat.level > _was_level:
		tear(0.5)
	_was_level = heist.heat.level
	var floating := HudDraw.floating()
	_boot = minf(_boot + delta * 1.3, 1.0)
	_glitch = move_toward(_glitch, 0.0, delta * 1.8)
	if player:
		_trail(player.camera, delta)
	material.set_shader_parameter("bend", 1.0 if floating else 0.0)
	material.set_shader_parameter("sway", _sway if floating else Vector2.ZERO)
	material.set_shader_parameter("glitch", _glitch)
	material.set_shader_parameter("boot", _boot if floating else 1.0)
	_wait += delta
	if _wait >= REDRAW:
		_wait = fmod(_wait, REDRAW)
		for panel in view.get_children():
			if panel is HudDraw:
				panel.queue_redraw()
		view.render_target_update_mode = SubViewport.UPDATE_ONCE


## A short disturbance, 0 to 1.
func tear(much: float) -> void:
	if HudDraw.floating() and not Settings.get_value("reduce_flashing"):
		_glitch = minf(maxf(_glitch, much), 0.8)


## Turning right leaves the display a little to the left, and so on.
func _trail(eye: Camera3D, delta: float) -> void:
	var facing := Vector2(eye.global_rotation.y, eye.global_rotation.x)
	var turned := Vector2(-angle_difference(_facing.x, facing.x), -angle_difference(_facing.y, facing.y)) / maxf(delta, 0.001)
	_facing = facing
	var time := Time.get_ticks_msec() / 1000.0
	var wanted := (turned * 0.007).limit_length(MOST_SWAY) + Vector2(sin(time * 0.7), cos(time * 0.9)) * 0.0012
	_sway = _sway.lerp(wanted, 1.0 - exp(-9.0 * delta))
