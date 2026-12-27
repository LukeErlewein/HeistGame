class_name Party
extends Node3D
## The show in the club: music, moving lights and a floor that lights up on the
## beat. Every machine runs its own; it only looks at the alarm and the power.
## While it plays, nobody in the room hears much else (see Site.loudness).

const BEAT := 60.0 / 124.0
const COLORS: Array[Color] = [Color(1.0, 0.45, 0.12), Color(0.5, 1.0, 0.18), Color(1.0, 0.13, 0.06), Color(1.0, 0.72, 0.4)]

@export var floor_mesh: MeshInstance3D
@export var ball: Node3D
@export var beams: Node3D
## Light from the floor on the people who stand on it.
@export var floor_glow: OmniLight3D
@export var fuse_box: Node3D
## The loot case with the DJ's voice. Without it the music drags, and after a
## while someone comes to see why.
@export var voice: Node3D
@export var check_after := 14.0
## Plain white lights. On once the party is over.
@export var house_lights: Node3D
## Where the loudspeakers are, seen from this node.
@export var speakers := Vector3(12.5, 2.0, 5.0)
## Where sound does not get far while the music plays, seen from this node.
@export var loud_room := AABB(Vector3(-7, 0, -1.5), Vector3(21, 5, 11.5))

## How much of a sound gets through to someone in that room.
@export var cover := 0.3

var _music: AudioStreamPlayer3D
var _beat := 0.0
var _was_on := true
var _hoarse_for := 0.0


func _ready() -> void:
	_music = Sound.loop(&"club_loop", self)
	_music.position = speakers
	floor_mesh.mesh = floor_mesh.mesh.duplicate()
	floor_mesh.mesh.material = floor_mesh.mesh.material.duplicate()
	for beam in beams.get_children():
		var cone: MeshInstance3D = beam.get_child(0)
		cone.material_override = cone.mesh.material.duplicate()


## Whether the music plays.
func is_on() -> bool:
	var heist := get_tree().get_first_node_in_group("heist")
	return heist != null and not heist.complete and heist.heat.level != heist.heat.Level.ALARM and not fuse_box.out


## Whether the DJ has lost his voice.
func is_hoarse() -> bool:
	return voice.open


func is_loud(point: Vector3) -> bool:
	return loud_room.has_point(to_local(point))


func is_dance_floor(point: Vector3) -> bool:
	var at := floor_mesh.to_local(point)
	var half: Vector2 = floor_mesh.mesh.size / 2.0
	return absf(at.x) < half.x and absf(at.z) < half.y and absf(at.y) < 1.0


## The beat, for anything that moves along. Whole numbers are beats.
func beat() -> float:
	return _beat


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		if _music.playing:
			_music.stop()
		return
	var on := is_on()
	if on != _music.playing:
		_music.playing = on
	if _was_on and not on:
		Sound.play_at(&"power_down", _music.global_position, 4.0)
	_was_on = on
	house_lights.visible = not on
	_notice_voice(delta)
	var calm: bool = Settings.get_value("reduce_flashing")
	_beat += delta / BEAT * (0.25 if calm else 1.0) * _music.pitch_scale
	var floor_material: ShaderMaterial = floor_mesh.mesh.material
	floor_material.set_shader_parameter("beat", _beat)
	floor_material.set_shader_parameter("power", 1.0 if on else 0.0)
	if on:
		ball.rotate_y(delta * 0.5)
	for i in beams.get_child_count():
		var beam: SpotLight3D = beams.get_child(i)
		beam.visible = on
		var t := _beat * 0.22 + i * 1.9
		beam.rotation = Vector3(-PI / 2.0 + 0.55 * sin(t), 0.0, 0.6 * cos(t * 0.8 + i))
		beam.light_color = COLORS[(int(_beat / 8.0) + i) % COLORS.size()]
		var pulse := 0.6 if calm else 0.4 + 0.6 * exp(-3.0 * fmod(_beat, 1.0))
		beam.light_energy = 16.0 * pulse
		beam.get_child(0).material_override.set_shader_parameter("color", beam.light_color)
		beam.get_child(0).material_override.set_shader_parameter("power", 0.34 * pulse)
	floor_glow.visible = on
	floor_glow.light_color = floor_glow.light_color.lerp(COLORS[int(_beat / 2.0) % COLORS.size()], 1.0 - exp(-6.0 * delta))


func _notice_voice(delta: float) -> void:
	_music.pitch_scale = move_toward(_music.pitch_scale, 0.72 if is_hoarse() else 1.0, delta * 0.12)
	if not is_hoarse():
		_hoarse_for = 0.0
		return
	var before := _hoarse_for
	_hoarse_for += delta
	if before < 2.0 and _hoarse_for >= 2.0 and is_on():
		get_tree().get_first_node_in_group("radio").say("The sound is off without it. Somebody will come and check. Move.")
	if before < check_after and _hoarse_for >= check_after and is_on() and multiplayer.is_server():
		for guard: Node3D in get_tree().get_first_node_in_group("heist").here(&"guards"):
			guard.hear(_music.global_position, 14.0 / cover)
