class_name Roles
extends Object
## Every role in the game, by id. Add new ones here. This is separate from
## role.gd because the .tres files need that script to be loaded first.

const NONE := &"crew"
const ALL: Dictionary[StringName, Role] = {
	&"safecracker": preload("res://roles/safecracker/safecracker.tres"),
	&"muscle": preload("res://roles/muscle/muscle.tres"),
	&"hacker": preload("res://roles/hacker/hacker.tres"),
	&"ghost": preload("res://roles/ghost/ghost.tres"),
	&"grifter": preload("res://roles/grifter/grifter.tres"),
	&"driver": preload("res://roles/driver/driver.tres"),
	&"crew": preload("res://roles/crew.tres"),
}


## Anyone without a role, or with an unknown one, is plain Crew.
static func find(id: StringName) -> Role:
	return ALL.get(id, ALL[NONE])
