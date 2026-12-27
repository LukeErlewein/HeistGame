class_name Passerby
extends Node3D
## Someone who walks up and down the far end of the street. Decoration: every
## machine runs its own, nobody can reach them, and nothing goes over the
## network. When the alarm goes off they run for it, and stay away.
## They walk from this node along its +X axis and back.

@export var kind := CharacterRig.Kind.MALE

## Color of the coat.
@export var coat := Color(0.2, 0.2, 0.22)

## Meters before turning around.
@export var length := 12.0

## Meters per second.
@export var speed := 1.0

## Stand and chat instead of walking.
@export var stands := false

@export var umbrella: PackedScene

const RUN := 5.4

var _rig: CharacterRig
var _at := 0.0
var _way := 1.0


func _ready() -> void:
	_rig = CharacterRig.new()
	_rig.kind = kind
	if umbrella:
		var canopy: Node3D = umbrella.instantiate()
		canopy.set_meta("bone", "spine_03")
		_rig.add_child(canopy)
	add_child(_rig)
	if kind != CharacterRig.Kind.ANDROID:
		var garment: StringName = [&"puffer", &"", &"suit", &"puffer"][get_index() % 4]
		_rig.dress_down(coat, coat.darkened(0.4), garment, get_index() + 1)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_at = randf() * length


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var heist := get_tree().get_first_node_in_group("heist")
	var scared: bool = heist != null \
			and heist.heat.level == heist.heat.Level.ALARM
	if scared:
		# Away, whichever end is outside: that is always the start.
		_at -= RUN * delta
		_way = -1.0
		_rig.visible = _at > -45.0
	elif not stands:
		_rig.visible = true
		_at += speed * _way * delta
		if _at > length or _at < 0.0:
			_at = clampf(_at, 0.0, length)
			_way = -_way
	_rig.position.x = _at
	if scared or not stands:
		_rig.rotation.y = lerp_angle(_rig.rotation.y, PI / 2.0 * _way, 1.0 - exp(-7.0 * delta))
	_rig.move(RUN if scared else 0.0 if stands else speed)

