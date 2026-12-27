class_name Role
extends Resource
## What makes one role different. Each role is a .tres file you can edit in
## the Inspector. The list of them is in roles.gd.

@export var display_name := ""
@export_multiline var description := ""
## How to play it. Shown at the start of a heist and on the help screen.
@export_multiline var tips := ""
@export_group("Sneaking")
@export var crouch_speed := 1.8
## How fast cameras notice them. Lower is slower.
@export var camera_visibility := 1.0
@export_group("Carrying")
## How hard they throw a bag, in meters per second.
@export var throw_speed := 6.0
@export var bag_speed := 2.5
@export var safe_speed := 1.5
