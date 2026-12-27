class_name UseOption
extends Resource
## One way to use something, such as cracking or forcing the same safe.

## What the player's own hands do meanwhile. AUTO goes by the id and the noise.
enum Hands { AUTO, PICK, TYPE, FORCE, TIE, HELP }

const USUAL := {
	&"hack": Hands.TYPE, &"raise": Hands.TYPE, &"delay": Hands.TYPE, &"cameras": Hands.TYPE, &"code": Hands.TYPE,
	&"tie": Hands.TIE, &"release": Hands.TIE, &"revive": Hands.HELP, &"takedown": Hands.HELP,
	&"unjam": Hands.FORCE,
}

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
@export var hands := Hands.AUTO
## A lock with this many numbers, cracked by feel. See player/dial.gd.
@export var dial := 0
## Nobody thinks anything of it, such as having a chat.
@export var innocent := false


func hands_used() -> Hands:
	if hands != Hands.AUTO:
		return hands
	return USUAL.get(id, Hands.FORCE if noise > 0.0 else Hands.PICK)


func allows(role: StringName) -> bool:
	return roles.is_empty() or role in roles
