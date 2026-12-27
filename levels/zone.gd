class_name Zone
extends Node3D
## A box that says who belongs in it. The street is public. Inside a building
## people only belong where a Zone says so.
##
## Give each site one STAFF zone around the whole building, then a PUBLIC zone
## for every room customers may be in. PUBLIC wins where they overlap. The node
## sits in the middle of its box.

enum Kind { PUBLIC, STAFF }

@export var kind := Kind.PUBLIC
@export var size := Vector3(4, 4, 4)


func contains(point: Vector3) -> bool:
	return AABB(-size / 2.0, size).has_point(to_local(point))
