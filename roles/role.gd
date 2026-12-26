class_name Role
extends Resource
## What makes one role different. Each role is a .tres file you can edit in
## the Inspector. The list of them is in roles.gd.

@export var display_name := ""
@export_multiline var description := ""
@export_group("Carrying")
@export var bag_speed := 2.5
@export var safe_speed := 1.5
