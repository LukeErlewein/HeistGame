@tool
class_name BevelBox
extends PrimitiveMesh
## A box with softened edges, so metal catches the light along them.

@export var size := Vector3.ONE:
	set(value):
		size = value
		request_update()
@export var bevel := 0.02:
	set(value):
		bevel = value
		request_update()

# Every box has the same corners and triangles, only stretched. There are
# thousands of them, so this is worked out once. Filled in by _prepare().
static var _corners := PackedVector3Array()
static var _normals := PackedVector3Array()
static var _tangents := PackedFloat32Array()
static var _indices := PackedInt32Array()


func _create_mesh_array() -> Array:
	if _indices.is_empty():
		_prepare()
	var half := size / 2.0
	var cut := minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.95)
	var inner := half - Vector3.ONE * cut
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	points.resize(24)
	uvs.resize(24)
	for i in 24:
		var at := _corners[i] * inner + _normals[i] * cut
		points[i] = at
		# Three points per corner: facing X, Y and Z.
		var axis := i % 3
		uvs[i] = Vector2(at.z if axis == 0 else at.x, -at.z if axis == 1 else -at.y)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TANGENT] = _tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	return arrays


static func _prepare() -> void:
	var corners := PackedVector3Array()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var indices := PackedInt32Array()
	var ids := {}
	# Each corner has three points, one per side. The bevels join them up.
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			for z: int in [-1, 1]:
				var corner := Vector3i(x, y, z)
				for axis in 3:
					var normal := Vector3.ZERO
					normal[axis] = corner[axis]
					ids[[corner, axis]] = corners.size()
					corners.append(Vector3(corner))
					normals.append(normal)
					points.append(Vector3(corner) * 0.8 + normal * 0.2)
					var along := Vector3.BACK if axis == 0 else Vector3.RIGHT
					tangents.append_array([along.x, along.y, along.z, 1.0])
	var add := func(shape: Array) -> void:
		var middle := Vector3.ZERO
		for i: int in shape:
			middle += points[i]
		var facing := (points[shape[1]] - points[shape[0]]).cross(points[shape[2]] - points[shape[0]])
		if facing.dot(middle) > 0.0:
			shape.reverse()
		for i in range(1, shape.size() - 1):
			indices.append_array([shape[0], shape[i], shape[i + 1]])
	for axis in 3:
		var b := (axis + 1) % 3
		var c := (axis + 2) % 3
		for side: int in [-1, 1]:
			var face := []
			for turn: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var corner := Vector3i.ZERO
				corner[axis] = side
				corner[b] = turn[0]
				corner[c] = turn[1]
				face.append(ids[[corner, axis]])
			add.call(face)
			for other: int in [-1, 1]:
				# The edge that runs along `axis`.
				var low := Vector3i.ZERO
				low[axis] = -1
				low[b] = side
				low[c] = other
				var high := low
				high[axis] = 1
				add.call([ids[[low, b]], ids[[high, b]], ids[[high, c]], ids[[low, c]]])
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			for z: int in [-1, 1]:
				var corner := Vector3i(x, y, z)
				add.call([ids[[corner, 0]], ids[[corner, 1]], ids[[corner, 2]]])
	_corners = corners
	_normals = normals
	_tangents = tangents
	_indices = indices
