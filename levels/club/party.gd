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
## Plain white lights. On once the party is over.
@export var house_lights: Node3D
## Where sound does not get far while the music plays, seen from this node.
@export var loud_room := AABB(Vector3(-7, 0, -1.5), Vector3(21, 5, 11.5))

## How much of a sound gets through to someone in that room.
@export var cover := 0.3

var _music: AudioStreamPlayer3D
var _beat := 0.0
var _was_on := true


func _ready() -> void:
	_music = Sound.loop(&"club_loop", self)
	floor_mesh.mesh = floor_mesh.mesh.duplicate()
	floor_mesh.mesh.material = floor_mesh.mesh.material.duplicate()
	for beam in beams.get_children():
		var cone: MeshInstance3D = beam.get_child(0)
		cone.material_override = cone.mesh.material.duplicate()


## Whether the music plays.
func is_on() -> bool:
	var heist := get_tree().get_first_node_in_group("heist")
	return heist != null and not heist.complete and heist.heat.level != heist.heat.Level.ALARM and not fuse_box.out


func is_loud(point: Vector3) -> bool:
	return loud_room.has_point(to_local(point))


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
	var calm: bool = Settings.get_value("reduce_flashing")
	_beat += delta / BEAT * (0.25 if calm else 1.0)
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
