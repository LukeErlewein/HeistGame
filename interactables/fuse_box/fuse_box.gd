extends StaticBody3D
## Cuts the power to the building for a while, once per heist. No lights, no
## cameras, no lasers, and guards see badly. One of them comes to look.

@export var dark_time := 45.0
## The nearest guard within this distance goes to check on it.
@export var lure_radius := 16.0

## Sent to everyone.
@export var out := false:
	set(value):
		if value != out and is_node_ready():
			out = value
			Sound.play_at(&"power_off" if out else &"power_on", global_position)
			_show_lights()
		out = value
@export var used := false

## Set by the Heist.
var heist: Node

var _left := 0.0
var _lights: Array[Node3D] = []

@onready var interactable: Interactable = $Interactable
@onready var lamp: Node3D = $Lamp


func _ready() -> void:
	interactable.condition = func(_player: Node3D, _option: StringName) -> bool: return not used
	interactable.interacted.connect(func(_player: Node3D, _option: StringName) -> void: _cut())


func reset() -> void:
	_left = 0.0
	out = false
	used = false


func _cut() -> void:
	_pull.rpc()
	used = true
	fail(dark_time)
	get_tree().call_group("ears", "hear", global_position, lure_radius)


## Host only. The lights go out by themselves.
func fail(seconds: float) -> void:
	out = true
	_left = seconds
	get_tree().call_group("cameras", "switch_off", seconds)
	get_tree().call_group("lasers", "switch_off", seconds)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not out:
		return
	_left -= delta
	if _left <= 0.0:
		out = false


func _show_lights() -> void:
	if out:
		_lights.assign(_find_lights())
	for light in _lights:
		if is_instance_valid(light):
			light.visible = not out
	lamp.visible = not out


## Ceiling lights, and the glowing tubes that merge_meshes.gd joined per room.
func _find_lights() -> Array:
	var level: Site = heist.site
	var found := []
	for part in level.get_children():
		if part.get_script() == null or part.scene_file_path.is_empty():
			continue
		for thing in part.find_children("*", "Light3D", true, false) + part.find_children("*", "MeshInstance3D", false, false):
			if not thing.visible or thing is DirectionalLight3D:
				continue
			if thing is MeshInstance3D and (thing.material_override == null \
					or not thing.material_override.resource_path.ends_with("glow_white.tres")):
				continue
			var where: Vector3 = thing.global_position if thing is Light3D else (thing.global_transform * thing.get_aabb()).get_center()
			if level.inside.has_point(level.to_local(where)) and not _is_working_part(thing, part):
				found.append(thing)
	return found


## Lights that belong to a camera, a laser or a door look after themselves.
func _is_working_part(thing: Node, part: Node) -> bool:
	var above := thing.get_parent()
	while above and above != part:
		if above.get_script() != null:
			return true
		above = above.get_parent()
	return false


@rpc("authority", "call_local", "unreliable")
func _pull() -> void:
	Sound.play_at(&"lever", global_position)
