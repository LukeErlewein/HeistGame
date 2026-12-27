@tool
class_name LatheMesh
extends PrimitiveMesh
## A shape turned on a lathe, like a chess piece. Edit `profile` in the
## Inspector: each point is how wide it is (x) at what height (y), bottom first.

@export var profile := PackedVector2Array([Vector2(0.5, 0), Vector2(0.5, 1)]):
	set(value):
		profile = value
		request_update()
@export_range(3, 48) var sides := 20:
	set(value):
		sides = value
		request_update()
## Flatten or stretch it sideways. 1, 1 is round.
@export var stretch := Vector2.ONE:
	set(value):
		stretch = value
		request_update()


func _create_mesh_array() -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# Close the ends.
	var outline := profile.duplicate()
	if outline[0].x > 0.0:
		outline.insert(0, Vector2(0, outline[0].y))
	if outline[-1].x > 0.0:
		outline.append(Vector2(0, outline[-1].y))
	for i in outline.size() - 1:
		var low := outline[i]
		var high := outline[i + 1]
		var slope := Vector2(high.y - low.y, low.x - high.x).normalized()
		var first := points.size()
		for side in sides + 1:
			var angle := TAU * side / sides
			var around := Vector3(sin(angle) * stretch.x, 0, cos(angle) * stretch.y)
			var normal := Vector3(sin(angle) / stretch.x * slope.x, slope.y, cos(angle) / stretch.y * slope.x).normalized()
			points.append(around * low.x + Vector3.UP * low.y)
			points.append(around * high.x + Vector3.UP * high.y)
			normals.append(normal)
			normals.append(normal)
			uvs.append(Vector2(float(side) / sides, 0))
			uvs.append(Vector2(float(side) / sides, 1))
		for side in sides:
			var a := first + side * 2
			indices.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays
