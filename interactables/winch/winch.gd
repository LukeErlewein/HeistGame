class_name Winch
extends StaticBody3D
## The winch on the back of the van. The Driver walks its cable to something
## marked with a hook ring, comes back and lets it pull. The host owns all of
## it; the cable is drawn from what is synced.

## How far the cable reaches, in meters.
const REACH := 30.0
const PULL_TIME := 3.0

@export_group("Network")
## Who is carrying the hook, or 0.
@export var holder_id := 0:
	set(value):
		if value != holder_id and is_node_ready():
			Sound.play_at(&"zipper", global_position)
		holder_id = value
## What it is hooked onto, as a path from here. Empty if nothing.
@export var hooked := NodePath():
	set(value):
		if value != hooked and is_node_ready() and not value.is_empty():
			Sound.play_at(&"lever", global_position)
		hooked = value
@export var pulling := false:
	set(value):
		if value and not pulling and is_node_ready():
			Sound.play_at(&"drill_jam", global_position)
		pulling = value

## Set by the Heist.
var heist: Node

var _pulled := 0.0
var _rope: MeshInstance3D

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	interactable.options = [
		Breach._way(&"take", &"interact", "Take the winch cable", 0.0, [&"driver"]),
		Breach._way(&"back", &"interact", "Put the cable back", 0.0, [&"driver"]),
		Breach._way(&"pull", &"interact", "Start the winch", 0.6, []),
	] as Array[UseOption]
	interactable.condition = _can_use
	interactable.interacted.connect(_on_interacted)
	_rope = MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = 0.018
	line.bottom_radius = 0.018
	line.height = 1.0
	line.radial_segments = 6
	_rope.mesh = line
	_rope.material_override = preload("res://assets/surfaces/parts_steel.tres")
	_rope.top_level = true
	add_child(_rope)


func reset() -> void:
	holder_id = 0
	hooked = NodePath()
	pulling = false
	_pulled = 0.0


## Host only.
func hook_onto(thing: Breach) -> void:
	holder_id = 0
	hooked = get_path_to(thing)


func _can_use(player: Node3D, option: StringName) -> bool:
	match option:
		&"take":
			return holder_id == 0 and hooked.is_empty() and not player.is_carrying()
		&"back":
			return holder_id == player.name.to_int()
		&"pull":
			return not hooked.is_empty() and not pulling
	return false


func _on_interacted(player: Node3D, option: StringName) -> void:
	match option:
		&"take":
			holder_id = player.name.to_int()
		&"back":
			holder_id = 0
		&"pull":
			_pulled = 0.0
			pulling = true
			get_tree().call_group("ears", "hear", global_position, 7.0)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if holder_id != 0:
		var holder: Node3D = heist.players.get_node_or_null(str(holder_id)) if heist else null
		if holder == null or not holder.can_act() or holder.is_carrying() \
				or holder.global_position.distance_to(global_position) > REACH:
			holder_id = 0
	if pulling:
		_pulled += delta
		if _pulled >= PULL_TIME:
			var thing := get_node_or_null(hooked) as Breach
			pulling = false
			hooked = NodePath()
			if thing:
				thing.smash()


func _process(_delta: float) -> void:
	var end := Vector3.INF
	if holder_id != 0 and heist and heist.players.has_node(str(holder_id)):
		var holder: Node3D = heist.players.get_node(str(holder_id))
		end = holder.global_position + Vector3.UP * 0.95 - holder.global_basis.z * 0.25
	elif not hooked.is_empty() and has_node(hooked):
		end = get_node(hooked).hook_point()
	_rope.visible = end != Vector3.INF
	if _rope.visible:
		var from: Vector3 = $Drum.global_position
		if pulling:
			end += Vector3(randf_range(-0.01, 0.01), randf_range(-0.015, 0.015), 0)
		var way := end - from
		var length := maxf(way.length(), 0.01)
		_rope.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way / length)).scaled_local(Vector3(1, length, 1)), (from + end) * 0.5)
	$Drum.rotation.x += (_delta * 5.0) if pulling else 0.0
