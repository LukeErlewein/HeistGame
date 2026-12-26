extends Node3D
## The area the crew and the loot must reach.

@export var size := Vector3(2.8, 3.0, 2.8)


func contains(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) <= size.x / 2.0 and absf(local.z) <= size.z / 2.0 \
			and local.y >= -0.5 and local.y <= size.y
