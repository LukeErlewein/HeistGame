class_name CharacterRig
extends Node3D
## A dressed, animated body. Tell it how it moves with `move()` and what it
## does with `play_once()`; it picks and blends the animations.

signal action_finished(action: StringName)

enum Kind { MALE, FEMALE, ANDROID }

const MODELS: Array[String] = [
	"res://assets/characters/Superhero_Male_FullBody.gltf",
	"res://assets/characters/Superhero_Female_FullBody.gltf",
	"res://assets/characters/moves_1.glb",
]
const NAMES: Array[String] = ["male", "female", "android"]
const HAIR: Array[String] = [
	"res://assets/characters/hair/Hair_SimpleParted.gltf",
	"res://assets/characters/hair/Hair_Buns.gltf",
]
const MOVES: Array[String] = ["res://assets/characters/moves_1.glb", "res://assets/characters/moves_2.glb"]
## What only the crew wears.
const ARMOR: Array[String] = [
	"chest_plate", "belly_plate", "back_plate", "shoulder_l", "shoulder_r", "forearm_l", "forearm_r",
	"thigh_plate_l", "thigh_plate_r", "knee_l", "knee_r", "shin_l", "shin_r",
	"visor", "visor_light", "chest_light", "back_light",
]
const SKIN := Color(0.52, 0.34, 0.25)
## Skin and hair for people who aren't crew: [tint, hair].
const LOOKS := [
	[Color(1, 1, 1), Color(0.16, 0.12, 0.1)], [Color(0.62, 0.52, 0.47), Color(0.05, 0.045, 0.04)],
	[Color(1, 0.96, 0.92), Color(0.42, 0.2, 0.09)], [Color(0.8, 0.7, 0.62), Color(0.1, 0.08, 0.07)],
	[Color(1, 1, 1), Color(0.5, 0.5, 0.48)], [Color(0.45, 0.36, 0.32), Color(0.03, 0.03, 0.03)],
]
## How fast each walk covers ground, in meters per second, so feet don't slide.
const PACE := {
	&"Walk": 0.97, &"Walk_Formal": 0.95, &"Jog_Fwd": 5.36, &"Sprint": 8.25,
	&"Crouch_Fwd": 0.75, &"Walk_Carry": 0.65,
}

@export var kind := Kind.MALE
## Another skin for an android, such as the police's black one.
@export var shell: Material
## Strolls like someone with nothing to hide.
@export var relaxed := false

var skeleton: Skeleton3D
var player: AnimationPlayer
## The one-off action being played, or empty.
var action := &""

static var _library: AnimationLibrary

## Gear by name. Any child with a `bone` in its metadata is hung on that bone.
## Place it as if the body stood in a T-pose with its feet at 0, facing +Z.
var extras: Dictionary[StringName, Node3D] = {}

var _speed := 0.0
var _hand: BoneAttachment3D
var _body: MeshInstance3D
var _aim: AimPose
var _posture: Posture


func _ready() -> void:
	var gear := get_children().filter(func(child: Node) -> bool: return child.has_meta("bone"))
	var model: Node3D = load(MODELS[kind]).instantiate()
	add_child(model)
	for old in model.find_children("*", "AnimationPlayer"):
		old.free()
	skeleton = model.find_child("Skeleton3D")
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", false):
		if mesh.mesh.get_aabb().size.y > 1.0:
			mesh.mesh = load("res://assets/characters/%s.res" % ("android" if kind == Kind.ANDROID else "outfit_" + NAMES[kind]))
			mesh.skin = load("res://assets/characters/skin_%s.res" % NAMES[kind])
			_body = mesh
		elif mesh.name == &"Eyebrows":
			mesh.hide()
	if kind != Kind.ANDROID:
		var hair: Node3D = load(HAIR[kind]).instantiate()
		for mesh: MeshInstance3D in hair.find_children("*", "MeshInstance3D"):
			var skin := mesh.skin
			mesh.owner = null
			mesh.reparent(skeleton, false) if mesh.is_inside_tree() else _adopt(mesh)
			mesh.skin = skin
			mesh.skeleton = NodePath("..")
			mesh.material_override = _hair_material(mesh)
		hair.free()
	if shell:
		body_mesh().set_surface_override_material(0, shell)
	for thing: Node3D in gear:
		var at := thing.transform
		var id := thing.name
		remove_child(thing)
		attach(thing, thing.get_meta("bone"), at)
		extras[id] = thing
	player = AnimationPlayer.new()
	model.add_child(player)
	player.add_animation_library(&"", _moves())
	player.playback_default_blend_time = 0.22
	player.animation_finished.connect(_on_finished)
	player.play(&"Idle")
	player.seek(randf() * 2.0)
	_posture = Posture.new()
	skeleton.add_child(_posture)
	# Nobody sees people on a site that is not in play, so they stand still.
	var rest := func() -> void: player.active = is_visible_in_tree()
	visibility_changed.connect(rest)
	rest.call()


## The skinned mesh of the body and its clothes.
func body_mesh() -> MeshInstance3D:
	return _body


## Dresses every piece whose name is in `pieces` in another material.
func recolor(pieces: Array[String], material: Material) -> void:
	var mesh := body_mesh()
	for i in mesh.mesh.get_surface_count():
		if mesh.mesh.surface_get_name(i) in pieces:
			mesh.set_surface_override_material(i, material)


func _adopt(mesh: Node) -> void:
	mesh.get_parent().remove_child(mesh)
	skeleton.add_child(mesh)


func _hair_material(mesh: MeshInstance3D) -> Material:
	var material: StandardMaterial3D = mesh.mesh.surface_get_material(0).duplicate()
	material.albedo_color = Color(0.16, 0.12, 0.1)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.55
	return material


static func _moves() -> AnimationLibrary:
	if _library:
		return _library
	_library = AnimationLibrary.new()
	for path in MOVES:
		var scene: Node = load(path).instantiate()
		var source: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
		for id in source.get_animation_list():
			if not _library.has_animation(id):
				var animation: Animation = source.get_animation(id).duplicate()
				_library.add_animation(id, animation)
		scene.free()
	return _library


## Call every frame with the speed over the ground.
func move(speed: float, crouching := false, carrying := false, idle := &"Idle") -> void:
	if action:
		return
	_speed = speed
	var id := idle
	if carrying:
		id = &"Walk_Carry"
	elif crouching:
		id = &"Crouch_Fwd" if speed > 0.2 else &"Crouch_Idle"
	elif speed > 6.2:
		id = &"Sprint"
	elif speed > 2.6:
		id = &"Jog_Fwd"
	elif speed > 0.2:
		id = &"Walk_Formal" if relaxed else &"Walk"
	_posture.calm = move_toward(_posture.calm, 1.0 if id == idle and id not in [&"Dance", &"Zombie_Idle"] and not String(id).begins_with("Crouch") and not String(id).begins_with("Fix") else 0.0, 0.06)
	if player.current_animation != id:
		player.play(id, 0.25)
	player.speed_scale = speed / PACE[id] if id in PACE else 1.0


## Plays one animation, then goes back to moving. `hold` stays on the last frame.
func play_once(id: StringName, speed := 1.0, hold := false) -> void:
	action = id
	player.speed_scale = speed
	player.play(id, 0.15)
	if not hold and player.get_animation(id).loop_mode != Animation.LOOP_NONE:
		push_warning("%s loops: call stop_action() to end it" % id)


## A short movement of the arms while the legs go on. See posture.gd.
func gesture(id: StringName, seconds: float, from := 0.0, to := 0.0, back := false) -> void:
	_posture.gesture(player.get_animation(id), seconds, from, to, back)


## The weapon they hold went off.
func kick(strength := 1.0) -> void:
	_posture.kick(strength)


func stop_action() -> void:
	action = &""


func _on_finished(id: StringName) -> void:
	if id == action:
		action_finished.emit(id)
		if action == id and id != &"Death01":
			action = &""


## Clothes cut by `tailor.gd`, such as `kit_police.res`. Name the body they were
## cut for if it is another one.
func wear(clothes: Mesh, cut_for := kind) -> MeshInstance3D:
	var worn := MeshInstance3D.new()
	worn.mesh = clothes
	worn.skin = load("res://assets/characters/skin_%s.res" % NAMES[cut_for])
	skeleton.add_child(worn)
	worn.skeleton = NodePath("..")
	return worn


## Street clothes: the crew's outfit without the armor and the visor, and perhaps
## a `garment` from `tailor.gd` over it. `look` picks skin and hair.
func dress_down(coat: Color, trousers: Color, garment := &"", look := 0) -> void:
	var bare := StandardMaterial3D.new()
	bare.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bare.albedo_color.a = 0.0
	recolor(ARMOR, bare)
	var tint: Color = LOOKS[look % LOOKS.size()][0]
	for part: Array in [[["jacket", "collar"], coat], [["trousers"], trousers], [["gloves_l", "gloves_r"], SKIN * tint]]:
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = part[1]
		cloth.roughness = 0.85
		var pieces: Array[String] = []
		pieces.assign(part[0])
		recolor(pieces, cloth)
	var face: StandardMaterial3D = _body.mesh.surface_get_material(0).duplicate()
	face.albedo_color = tint
	recolor(["head"], face)
	for mesh: MeshInstance3D in skeleton.find_children("Hair*", "MeshInstance3D", false, false):
		mesh.material_override = mesh.material_override.duplicate()
		mesh.material_override.albedo_color = LOOKS[look % LOOKS.size()][1]
	if garment:
		wear(load("res://assets/characters/kit_%s_%s.res" % [garment, NAMES[kind]]))
	if garment == &"suit":
		recolor(["collar"], bare)


func put_on_cap() -> void:
	wear(load("res://assets/characters/kit_cap_%s.res" % NAMES[kind]))
	hide_hair()


func hide_hair() -> void:
	for mesh: MeshInstance3D in skeleton.find_children("Hair*", "MeshInstance3D", false, false):
		mesh.hide()


## Something to hang on a bone, placed as if the body stood in its T-pose.
func attach(thing: Node3D, bone: String, at: Transform3D) -> void:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	skeleton.add_child(holder)
	holder.add_child(thing)
	thing.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * at


## Puts something in the right hand and raises both arms to aim it. The thing's
## grip is at its origin and it points along -Z. Null empties the hands.
func hold(scene: PackedScene) -> Node3D:
	if _aim == null:
		_aim = AimPose.new()
		skeleton.add_child(_aim)
		skeleton.move_child(_posture, -1)
		_aim.setup(player.get_animation(&"Pistol_Aim_Neutral"))
		_hand = BoneAttachment3D.new()
		_hand.bone_name = "hand_r"
		skeleton.add_child(_hand)
	for old in _hand.get_children():
		old.queue_free()
	_aim.active = scene != null
	if scene == null:
		return null
	var thing: Node3D = scene.instantiate()
	_hand.add_child(thing)
	thing.transform = _aim.grip
	return thing
