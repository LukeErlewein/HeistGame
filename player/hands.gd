class_name FirstPersonHands
extends Node3D
## The player's own arms: the same body others see, cut off at the shoulder.
## Tell each hand where to be with `reach()`; this works out the elbow and
## shoulder. Everything is in the camera's space: -Z is ahead.

enum Which { RIGHT, LEFT }

const MODELS: Array[String] = [
	"res://assets/characters/Superhero_Male_FullBody.gltf",
	"res://assets/characters/Superhero_Female_FullBody.gltf",
]
const NAMES: Array[String] = ["male", "female"]
const PIECES: Array[String] = ["gloves_l", "gloves_r", "jacket", "forearm_l", "forearm_r"]
## Triangles that hang on other bones than these are left out.
const ARM_BONES: Array[String] = ["upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"]
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]
## Where the shoulders are, for the right side.
const SHOULDER := Vector3(0.21, -0.36, 0.1)

# How a hand is turned. In the bones, Y runs along the fingers, Z to the thumb.
## Around a pistol grip.
const GRIP := Transform3D(Vector3(1, 0, 0), Vector3(0, 0.1, -0.995), Vector3(0, 0.995, 0.1), Vector3(0.026, -0.05, 0.098))
## Under the front of a rifle.
const FORE := Transform3D(Vector3(0, 1, 0), Vector3(0.7, 0, -0.714), Vector3(-0.714, 0, -0.7), Vector3(-0.066, -0.034, 0.066))
## Wrapped around the other hand.
const SUPPORT := Transform3D(Vector3(0.97, 0.05, 0.236), Vector3(0.236, 0.02, -0.97), Vector3(-0.06, 0.998, 0.0), Vector3(-0.042, -0.012, 0.09))

static var _meshes := {}

var skeleton: Skeleton3D
var _mesh: MeshInstance3D
var _bones := {}
var _lengths := {}


func setup(slot: int) -> void:
	var kind := slot % 2
	var model: Node3D = load(MODELS[kind]).instantiate()
	skeleton = model.find_child("Skeleton3D")
	skeleton.get_parent().remove_child(skeleton)
	skeleton.owner = null
	for child in skeleton.get_children():
		child.free()
	model.free()
	add_child(skeleton)
	skeleton.transform = Transform3D.IDENTITY
	if kind not in _meshes:
		_meshes[kind] = _cut(load("res://assets/characters/outfit_%s.res" % NAMES[kind]),
				load("res://assets/characters/skin_%s.res" % NAMES[kind]))
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _meshes[kind]
	_mesh.skin = load("res://assets/characters/skin_%s.res" % NAMES[kind])
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	skeleton.add_child(_mesh)
	_mesh.skeleton = NodePath("..")
	for i in _mesh.mesh.get_surface_count():
		_mesh.set_surface_override_material(i, in_front(_mesh.mesh.surface_get_material(i)))
	for side: String in ["r", "l"]:
		for part: String in ["upperarm", "lowerarm", "hand"]:
			_bones[part + side] = skeleton.find_bone("%s_%s" % [part, side])
		_lengths["upper" + side] = _rest("lowerarm" + side).distance_to(_rest("upperarm" + side))
		_lengths["lower" + side] = _rest("hand" + side).distance_to(_rest("lowerarm" + side))


## The visor of the outfit as a loose thing, seen from the inside.
func make_visor() -> Node3D:
	var kind := _meshes.find_key(_mesh.mesh) as int
	var whole: Mesh = load("res://assets/characters/outfit_%s.res" % NAMES[kind])
	var visor := Node3D.new()
	for surface in whole.get_surface_count():
		if whole.surface_get_name(surface) not in ["visor", "visor_light"]:
			continue
		var from := whole.surface_get_arrays(surface)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for part in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TANGENT, Mesh.ARRAY_INDEX]:
			arrays[part] = from[part]
		var piece := MeshInstance3D.new()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		piece.mesh = mesh
		var box := mesh.get_aabb().get_center()
		if not visor.has_meta("middle"):
			visor.set_meta("middle", box)
		piece.rotation.y = PI
		piece.position = Vector3(visor.get_meta("middle").x, -visor.get_meta("middle").y, visor.get_meta("middle").z)
		var material := in_front(whole.surface_get_material(surface))
		if material is BaseMaterial3D:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visor.add_child(piece)
	return visor


## The tint of the jacket, like the one teammates see.
func tint(color: Color) -> void:
	for i in _mesh.mesh.get_surface_count():
		if _mesh.mesh.surface_get_name(i) == "jacket":
			_mesh.get_surface_override_material(i).albedo_color = Color(1.5, 1.4, 1.3).lerp(color * 2.2, 0.35)


## A copy of a material that is drawn slightly in front of everything, so
## hands and weapons never poke into walls.
static func in_front(material: Material) -> Material:
	if material is not BaseMaterial3D:
		return material
	var copy: BaseMaterial3D = material.duplicate()
	copy.use_z_clip_scale = true
	copy.z_clip_scale = 0.4
	return copy


## Puts a wrist somewhere. `curl` closes the fingers: 0 is flat, 1 is a fist.
func reach(side: Which, wrist: Transform3D, curl := 0.6, trigger := -1.0) -> void:
	var s := "r" if side == Which.RIGHT else "l"
	var mirror := 1.0 if side == Which.RIGHT else -1.0
	var basis_wanted := wrist.basis.orthonormalized()
	var shoulder := SHOULDER * Vector3(mirror, 1, 1)
	var upper: float = _lengths["upper" + s]
	var lower: float = _lengths["lower" + s]
	var to_wrist := wrist.origin - shoulder
	var most := (upper + lower) * 0.965
	if to_wrist.length() > most:
		# The body leans along. The cut end stays out of the picture.
		shoulder = wrist.origin - to_wrist.normalized() * most
		to_wrist = wrist.origin - shoulder
	var far := maxf(to_wrist.length(), 0.08)
	var ahead := to_wrist.normalized()
	var along := clampf((upper * upper - lower * lower + far * far) / (2.0 * far), -upper, upper)
	var out := sqrt(maxf(upper * upper - along * along, 0.0))
	var pole := Vector3(0.55 * mirror, -0.85, 0.15)
	pole = (pole - ahead * pole.dot(ahead)).normalized()
	var elbow := shoulder + ahead * along + pole * out
	var fore := _bone_basis(wrist.origin - elbow, basis_wanted.x)
	_put("upperarm" + s, Transform3D(_bone_basis(elbow - shoulder, fore.x), shoulder))
	_put("lowerarm" + s, Transform3D(fore, elbow))
	_put("hand" + s, Transform3D(basis_wanted, wrist.origin))
	for finger in FINGERS:
		var bend := curl
		if finger == "index" and trigger >= 0.0:
			bend = lerpf(0.28, 0.62, trigger)
		for joint in [1, 2, 3]:
			_bend("%s_0%d_%s" % [finger, joint, s], bend * [1.15, 1.6, 1.1][joint - 1])
	_bend("thumb_02_" + s, curl * 0.5)
	_bend("thumb_03_" + s, curl * 0.7)


func _bone_basis(along: Vector3, side: Vector3) -> Basis:
	var y := along.normalized()
	var x := (side - y * side.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _put(bone: String, pose: Transform3D) -> void:
	skeleton.set_bone_global_pose(_bones[bone], pose)


func _bend(bone: String, angle: float) -> void:
	var id := skeleton.find_bone(bone)
	skeleton.set_bone_pose_rotation(id,
			skeleton.get_bone_rest(id).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, angle))


func _rest(bone: String) -> Vector3:
	return skeleton.get_bone_global_rest(_bones[bone]).origin


## Keeps only the arms of an outfit.
static func _cut(whole: Mesh, skin: Skin) -> ArrayMesh:
	var in_arm := {}
	for i in skin.get_bind_count():
		in_arm[i] = String(skin.get_bind_name(i)).get_slice("_", 0) in ARM_BONES
	var arms := ArrayMesh.new()
	for surface in whole.get_surface_count():
		if whole.surface_get_name(surface) not in PIECES:
			continue
		var arrays := whole.surface_get_arrays(surface)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var each: int = bones.size() / arrays[Mesh.ARRAY_VERTEX].size()
		var keep := PackedByteArray()
		for vertex in arrays[Mesh.ARRAY_VERTEX].size():
			var share := 0.0
			var most := -1
			for i in range(vertex * each, (vertex + 1) * each):
				if in_arm[bones[i]]:
					share += weights[i]
					if most < 0 or weights[i] > weights[most]:
						most = i
			keep.append(int(share > 0.7))
			# The rest of the body is not there to pull on it.
			if share > 0.7:
				for i in range(vertex * each, (vertex + 1) * each):
					if not in_arm[bones[i]]:
						bones[i] = bones[most]
		var kept := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if keep[index[i]] and keep[index[i + 1]] and keep[index[i + 2]]:
				kept.append_array([index[i], index[i + 1], index[i + 2]])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		arrays[Mesh.ARRAY_BONES] = bones
		arms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var at := arms.get_surface_count() - 1
		arms.surface_set_name(at, whole.surface_get_name(surface))
		arms.surface_set_material(at, whole.surface_get_material(surface))
	return arms
