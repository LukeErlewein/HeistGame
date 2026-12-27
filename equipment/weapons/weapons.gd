class_name Weapons
extends Object
## Every weapon and gadget in the game, by id. Add new ones here.
## The first one a role is allowed in each slot is what it starts with.

const ALL: Dictionary[StringName, Weapon] = {
	&"static": preload("res://equipment/weapons/static/static.tres"),
	&"doorbell": preload("res://equipment/weapons/doorbell/doorbell.tres"),
	&"needle": preload("res://equipment/weapons/needle/needle.tres"),
	&"lullaby": preload("res://equipment/weapons/lullaby/lullaby.tres"),
	&"frontdoor": preload("res://equipment/weapons/frontdoor/frontdoor.tres"),
	&"parasol": preload("res://equipment/weapons/parasol/parasol.tres"),
	&"toll": preload("res://equipment/weapons/toll/toll.tres"),
	&"clerk": preload("res://equipment/weapons/clerk/clerk.tres"),
	&"crowbar": preload("res://equipment/weapons/crowbar/crowbar.tres"),
	&"hush": preload("res://equipment/weapons/hush/hush.tres"),
	&"stub": preload("res://equipment/weapons/stub/stub.tres"),
	&"nod": preload("res://equipment/weapons/nod/nod.tres"),
	&"loudmouth": preload("res://equipment/weapons/loudmouth/loudmouth.tres"),
	&"drone": preload("res://equipment/gear/shock_drone/shock_drone.tres"),
	&"decoy": preload("res://equipment/gear/decoy/decoy.tres"),
	&"smoke": preload("res://equipment/gear/smoke_bomb/smoke_bomb.tres"),
	&"medic": preload("res://equipment/gear/supply_bag/medic_bag.tres"),
	&"ammo": preload("res://equipment/gear/supply_bag/ammo_bag.tres"),
}


static func find(id: StringName) -> Weapon:
	return ALL.get(id)


## What a role may carry in a slot, its own things first.
static func choices(role: StringName, slot: Weapon.Slot) -> Array[StringName]:
	var found: Array[StringName] = []
	for id in ALL:
		if ALL[id].slot == slot and ALL[id].allows(role):
			found.append(id)
	return found


## A full loadout for a role: main, sidearm, gadget. Keeps whatever in `wanted`
## the role is allowed, and fills in the rest.
static func loadout(role: StringName, wanted: Array = []) -> Array[StringName]:
	var full: Array[StringName] = []
	for slot in Weapon.Slot.size():
		var allowed := choices(role, slot)
		var pick := allowed[0]
		for id: StringName in wanted:
			if id in allowed:
				pick = id
		full.append(pick)
	return full
