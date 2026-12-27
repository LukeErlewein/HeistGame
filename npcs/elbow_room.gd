class_name ElbowRoom
## Keeps people from walking through each other. Host only, like all walking.

const NEAR := 1.2  ## Starts stepping aside this far away, in meters.
const TOUCHING := 0.6  ## Closer than this they also back off.


## The direction to walk in, bent around anyone in the way. `left` is how far it
## still is: close to the goal they stop caring, or they would circle someone
## who stands on it.
static func around(me: Node3D, way: Vector3, left: float) -> Vector3:
	var care := clampf(left - 0.4, 0.0, 1.0)
	if care == 0.0 or way == Vector3.ZERO:
		return way
	var bent := way
	for group: StringName in [&"guards", &"customers", &"civilians"]:
		for other: Node3D in me.get_tree().get_nodes_in_group(group):
			var apart := me.global_position - other.global_position
			if other == me or absf(apart.y) > 1.0:
				continue
			apart.y = 0.0
			var distance := apart.length()
			if distance > NEAR:
				continue
			var aside := way.cross(Vector3.UP)  # To the right.
			if apart.dot(way) < 0.1:  # In front: pass on the side that is nearer.
				# Straight ahead both keep right, so they never dance.
				bent += aside * (1.0 if apart.dot(aside) > -0.15 else -1.0) * (NEAR - distance) * 1.6 * care
			if distance < TOUCHING and distance > 0.01:
				bent += apart / distance * (TOUCHING - distance) * 3.0 * care
	return bent.normalized() if bent.dot(way) > 0.0 else (bent - way * bent.dot(way) + way * 0.2).normalized()
