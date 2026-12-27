extends SceneTree
## Cuts clothes and armour out of the free body models and saves them. Run:
##   godot --headless --path . -s characters/tailor.gd
##
## Bodies stand in a T-pose, so a piece is described by simple limits: how far
## out along the arms (x), how high (y) and how far forward (z), in meters.
## Each piece is that part of the skin, smoothed and pushed outwards.

const BODIES := {
	"male": ["res://assets/characters/Superhero_Male_FullBody.gltf", Vector3.ONE],
	"female": ["res://assets/characters/Superhero_Female_FullBody.gltf", Vector3(0.9, 0.972, 1.0)],
}
const FAR := 9.0
# name: [min, max, push out, thickness, smoothing, material, one per side]
const PIECES := [
	["gloves", Vector3(0.66, 1.2, -FAR), Vector3(FAR, 1.6, FAR), 0.004, 0.0, 0, "suit", true],
	["trousers", Vector3(-FAR, 0.14, -FAR), Vector3(FAR, 1.03, FAR), 0.014, 0.0, 14, "trousers", false],
	["boots", Vector3(-FAR, -1.0, -FAR), Vector3(FAR, 0.3, FAR), 0.026, 0.014, 18, "boots", false],
	["jacket", Vector3(-0.7, 0.96, -FAR), Vector3(0.7, 1.565, FAR), 0.022, 0.016, 12, "jacket", false],
	["collar", Vector3(-0.1, 1.5, -FAR), Vector3(0.1, 1.585, FAR), 0.036, 0.014, 10, "jacket", false],
	["chest_plate", Vector3(-0.155, 1.2, 0.03), Vector3(0.155, 1.43, FAR), 0.045, 0.02, 12, "armor", false],
	["belly_plate", Vector3(-0.115, 1.035, 0.03), Vector3(0.115, 1.17, FAR), 0.042, 0.018, 12, "armor", false],
	["back_plate", Vector3(-0.13, 1.08, -FAR), Vector3(0.13, 1.42, -0.03), 0.045, 0.02, 12, "armor", false],
	["shoulder", Vector3(0.19, 1.3, -FAR), Vector3(0.33, 1.6, FAR), 0.044, 0.02, 14, "armor", true],
	["forearm", Vector3(0.47, 1.2, -FAR), Vector3(0.665, 1.6, FAR), 0.038, 0.016, 10, "armor", true],
	["thigh_plate", Vector3(0.09, 0.62, -FAR), Vector3(FAR, 0.84, FAR), 0.03, 0.014, 12, "armor", true],
	["knee", Vector3(0.0, 0.47, -0.03), Vector3(FAR, 0.58, FAR), 0.036, 0.018, 10, "armor", true],
	["shin", Vector3(0.0, 0.17, -0.055), Vector3(FAR, 0.43, FAR), 0.032, 0.014, 10, "armor", true],
	["visor", Vector3(-FAR, 1.668, 0.0), Vector3(FAR, 1.738, FAR), 0.02, 0.012, 30, "dark_glass", false],
	["visor_light", Vector3(-FAR, 1.7, 0.02), Vector3(FAR, 1.706, FAR), 0.022, 0.004, 30, "glow_amber", false],
	["chest_light", Vector3(0.06, 1.385, 0.03), Vector3(0.125, 1.393, FAR), 0.048, 0.006, 12, "glow_amber", false],
	["back_light", Vector3(-0.012, 1.12, -FAR), Vector3(0.012, 1.38, -0.03), 0.048, 0.006, 12, "glow_amber", false],
]
# Extra parts for the android, cut from its own shell.
const ANDROID_PIECES := [
	["eye", Vector3(-FAR, 1.7, 0.03), Vector3(FAR, 1.718, FAR), 0.003, 0.003, 0, "glow_red", false],
	["face", Vector3(-FAR, 1.6, 0.02), Vector3(FAR, 1.76, FAR), 0.0015, 0.0015, 0, "dark_glass", false],
	["chest_plate", Vector3(-0.13, 1.24, 0.0), Vector3(0.13, 1.44, FAR), 0.014, 0.014, 2, "armor", false],
	["badge", Vector3(0.05, 1.38, 0.0), Vector3(0.11, 1.39, FAR), 0.017, 0.004, 2, "glow_red", false],
	["spine", Vector3(-0.035, 1.05, -FAR), Vector3(0.035, 1.5, 0.0), 0.02, 0.02, 4, "armor", false],
	["forearm", Vector3(0.5, 1.2, -FAR), Vector3(0.66, 1.6, FAR), 0.012, 0.012, 0, "armor", true],
	["shin", Vector3(0.0, 0.14, -FAR), Vector3(FAR, 0.4, FAR), 0.012, 0.012, 0, "armor", true],
]
const HEAD_FROM := 1.46

var _bone_count := 4


func _initialize() -> void:
	for id: String in BODIES:
		var model: Node3D = load(BODIES[id][0]).instantiate()
		var body: MeshInstance3D
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
			if mesh.mesh.get_aabb().size.y > 1.0:
				body = mesh
		var skin := _read(body.mesh, 0)
		var scale: Vector3 = BODIES[id][1]
		var outfit := ArrayMesh.new()
		# The head keeps its own skin and texture layout.
		var head := _cut(skin, 1, HEAD_FROM * scale.y, false)
		_save_surface(outfit, "head", _corners(head), [], body.mesh.surface_get_material(0), false)
		_add_pieces(outfit, skin, PIECES, scale)
		ResourceSaver.save(outfit, "res://assets/characters/outfit_%s.res" % id, ResourceSaver.FLAG_COMPRESS)
		ResourceSaver.save(body.skin, "res://assets/characters/skin_%s.res" % id)
		print("outfit_", id, ": ", outfit.get_surface_count(), " pieces")
	_android()
	quit()


func _add_pieces(out: ArrayMesh, skin: Array, pieces: Array, scale: Vector3) -> void:
	for piece: Array in pieces:
		var smooth := _smoothed(skin, piece[5])
		for side: int in ([1, -1] if piece[7] else [1]):
			var part := smooth
			for axis in 3:
				var low: float = piece[1][axis]
				var high: float = piece[2][axis]
				if axis == 0 and side < 0:
					low = -piece[2].x
					high = -piece[1].x
				if absf(low) < FAR:
					part = _cut(part, axis, low * scale[axis], false)
				if absf(high) < FAR:
					part = _cut(part, axis, high * scale[axis], true)
			var material: Material = load("res://assets/surfaces/%s.tres" % piece[6])
			_save_surface(out, piece[0] + ("" if not piece[7] else "_l" if side > 0 else "_r"),
					_corners(part, piece[3]), _rim(part, piece[3], piece[4]), material, true)


## The mannequin, with its texture layout replaced so metal has the right scale.
func _android() -> void:
	var model: Node3D = load("res://assets/characters/moves_1.glb").instantiate()
	var body: MeshInstance3D = model.find_children("*", "MeshInstance3D")[0]
	var out := ArrayMesh.new()
	for i in body.mesh.get_surface_count():
		var skin := _read(body.mesh, i)
		_save_surface(out, ["shell", "joints"][i], _corners(skin), [],
				load("res://assets/surfaces/%s.tres" % ["android_shell", "android_joints"][i]), true)
	_add_pieces(out, _read(body.mesh, 0), ANDROID_PIECES, Vector3.ONE)
	ResourceSaver.save(out, "res://assets/characters/android.res", ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(body.skin, "res://assets/characters/skin_android.res")
	print("android: ", out.get_surface_count(), " parts")


# A "skin" is a list of triangles, each three points of
# [position, normal, uv, {bone: weight}, group]. Points with one group are one spot.

func _read(mesh: Mesh, surface: int) -> Array:
	var arrays := mesh.surface_get_arrays(surface)
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / spots.size()
	var points := []
	for i in spots.size():
		var pull := {}
		for k in each:
			if weights[i * each + k] > 0.0:
				pull[bones[i * each + k]] = pull.get(bones[i * each + k], 0.0) + weights[i * each + k]
		points.append([spots[i], normals[i], uvs[i] if uvs else Vector2.ZERO, pull])
	var triangles := []
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, indices.size(), 3):
		triangles.append([points[indices[i]], points[indices[i + 1]], points[indices[i + 2]]])
	return triangles


func _key(at: Vector3) -> Vector3i:
	return Vector3i((at * 20000.0).round())


## Rounds off muscles so cloth hangs over them.
func _smoothed(skin: Array, rounds: int) -> Array:
	if rounds == 0:
		return skin
	var at := {}
	var near := {}
	for triangle: Array in skin:
		for i in 3:
			var a := _key(triangle[i][0])
			at[a] = triangle[i][0]
			if a not in near:
				near[a] = {}
			near[a][_key(triangle[(i + 1) % 3][0])] = true
			near[a][_key(triangle[(i + 2) % 3][0])] = true
	for round in rounds:
		var next := {}
		for a: Vector3i in at:
			var middle := Vector3.ZERO
			for b: Vector3i in near[a]:
				middle += at[b]
			next[a] = at[a].lerp(middle / near[a].size(), 0.5)
		at = next
	var facing := {}
	for triangle: Array in skin:
		var keys := [_key(triangle[0][0]), _key(triangle[1][0]), _key(triangle[2][0])]
		var normal: Vector3 = (at[keys[2]] - at[keys[0]]).cross(at[keys[1]] - at[keys[0]])
		for key: Vector3i in keys:
			facing[key] = facing.get(key, Vector3.ZERO) + normal
	var out := []
	for triangle: Array in skin:
		var fresh := []
		for point: Array in triangle:
			var key := _key(point[0])
			fresh.append([at[key], facing[key].normalized(), point[2], point[3]])
		out.append(fresh)
	return out


## Keeps what is above (or below) a limit, cutting triangles cleanly in two.
func _cut(skin: Array, axis: int, limit: float, keep_below: bool) -> Array:
	var side := -1.0 if keep_below else 1.0
	var out := []
	for triangle: Array in skin:
		var kept := []
		for i in 3:
			var a: Array = triangle[i]
			var b: Array = triangle[(i + 1) % 3]
			var da: float = (a[0][axis] - limit) * side
			var db: float = (b[0][axis] - limit) * side
			if da >= 0.0:
				kept.append(a)
			if da * db < 0.0:
				# Always cut an edge from the same end, so neighbours match exactly.
				if _key(a[0]) < _key(b[0]):
					kept.append(_between(a, b, da / (da - db)))
				else:
					kept.append(_between(b, a, db / (db - da)))
		for i in range(1, kept.size() - 1):
			out.append([kept[0], kept[i], kept[i + 1]])
	return out


func _between(a: Array, b: Array, t: float) -> Array:
	var pull := {}
	for bone: int in a[3]:
		pull[bone] = a[3][bone] * (1.0 - t)
	for bone: int in b[3]:
		pull[bone] = pull.get(bone, 0.0) + b[3][bone] * t
	return [a[0].lerp(b[0], t), a[1].lerp(b[1], t).normalized(), a[2].lerp(b[2], t), pull]


func _corners(skin: Array, push := 0.0) -> Array:
	var out := []
	for triangle: Array in skin:
		for point: Array in triangle:
			out.append([point[0] + point[1] * push, point[1], point[2], point[3]])
	return out


## The cut edge, folded back towards the body so the piece looks thick.
func _rim(skin: Array, push: float, thickness: float) -> Array:
	if thickness <= 0.0:
		return []
	var count := {}
	for triangle: Array in skin:
		for i in 3:
			var pair := [_key(triangle[i][0]), _key(triangle[(i + 1) % 3][0])]
			pair.sort()
			count[pair] = count.get(pair, 0) + 1
	var out := []
	for triangle: Array in skin:
		for i in 3:
			var a: Array = triangle[i]
			var b: Array = triangle[(i + 1) % 3]
			var pair := [_key(a[0]), _key(b[0])]
			pair.sort()
			if count[pair] != 1 or pair[0] == pair[1]:
				continue
			var middle: Vector3 = (triangle[0][0] + triangle[1][0] + triangle[2][0]) / 3.0
			var away: Vector3 = (a[0] + b[0]) / 2.0 - middle
			away = (away - (b[0] - a[0]).normalized() * away.dot((b[0] - a[0]).normalized())).normalized()
			var quad := []
			for end: Array in [[a, push], [b, push], [b, push - thickness], [a, push - thickness]]:
				quad.append([end[0][0] + end[0][1] * end[1], away, end[0][2], end[0][3]])
			var facing: Vector3 = (quad[2][0] - quad[0][0]).cross(quad[1][0] - quad[0][0])
			if facing.dot(away) < 0.0:
				quad.reverse()
			for k: int in [0, 1, 2, 0, 2, 3]:
				out.append(quad[k])
	return out


func _save_surface(mesh: ArrayMesh, title: String, corners: Array, rim: Array, material: Material, lay_out: bool) -> void:
	if corners.is_empty():
		push_error("Nothing left of " + title)
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var all := corners + rim
	for i in range(0, all.size(), 3):
		var flat: Vector3 = (all[i][1] + all[i + 1][1] + all[i + 2][1]).abs()
		for k in 3:
			var point: Array = all[i + k]
			var uv: Vector2 = point[2]
			if lay_out:
				var at: Vector3 = point[0]
				uv = Vector2(at.z, -at.y) if flat.x > flat.y and flat.x > flat.z \
						else Vector2(at.x, at.z) if flat.y > flat.z else Vector2(at.x, -at.y)
			var order: Array = point[3].keys()
			order.sort_custom(func(a: int, b: int) -> bool: return point[3][a] > point[3][b])
			var bones := PackedInt32Array()
			var weights := PackedFloat32Array()
			var total := 0.0
			for n in _bone_count:
				bones.append(order[n] if n < order.size() else 0)
				weights.append(point[3][order[n]] if n < order.size() else 0.0)
				total += weights[n]
			for n in _bone_count:
				weights[n] /= total
			tool.set_normal(point[1])
			tool.set_uv(uv)
			tool.set_bones(bones)
			tool.set_weights(weights)
			tool.add_vertex(point[0])
	tool.index()
	tool.generate_tangents()
	tool.commit(mesh)
	mesh.surface_set_name(mesh.get_surface_count() - 1, title)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
