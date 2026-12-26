class_name UseOption
extends Resource
## One way to use something, such as cracking or forcing the same safe.

@export var id: StringName = &"use"
## The input action: "interact" (E) or "gear" (F).
@export var key: StringName = &"interact"
@export var prompt := "Use"
## Seconds the key must be held. 0 means a single press.
@export var hold_time := 0.0
## Who can do it. Empty means anyone.
@export var roles: Array[StringName] = []
## How far guards hear it, in meters, about once a second while it is held.
@export var noise := 0.0


func allows(role: StringName) -> bool:
	return roles.is_empty() or role in roles
