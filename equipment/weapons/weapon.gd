class_name Weapon
extends Resource
## One weapon or gadget. Each is a .tres file you can edit in the Inspector.
## The list of them is in weapons.gd.

enum Slot { MAIN, SIDEARM, GADGET }

@export var display_name := ""
@export_multiline var description := ""
@export var slot := Slot.MAIN
## Who can carry it. Empty means anyone.
@export var roles: Array[StringName] = []
## The model. Its grip is at the origin and it points along -Z.
@export var model: PackedScene
## An id from sound.gd.
@export var sound: StringName
@export_group("Hitting")
@export var damage := 20.0
@export var headshot := 2.0
@export var pellets := 1
## How far shots stray, in degrees.
@export var spread := 1.0
## Puts androids to sleep for this many seconds instead of hurting them.
@export var stun_time := 0.0
## For things you swing: how far it reaches. 0 means it shoots.
@export var reach := 0.0
## Shooting a locked case with it opens the case.
@export var opens_cases := false
## Holding it stops shots from the front.
@export var is_shield := false
## Nobody thinks it is a weapon.
@export var harmless := false
@export_group("Firing")
@export var automatic := false
@export var fire_time := 0.15
@export var magazine := 12
@export var spare := 48
@export var reload_time := 1.6
## Loads one round at a time, `reload_time` for each. Firing stops it.
@export var one_by_one := false
## How far guards hear it, in meters. LOUD or more raises the alarm.
@export var noise := 30.0
@export_group("Handling")
@export var recoil := 1.0
## Which way it pulls while firing: -1 is left, 1 is right.
@export var drift := 0.0
## Empty cartridges fly out of it.
@export var throws_casings := false
@export var zoom := 1.2
@export var move_speed := 1.0
@export_group("Gadget")
## How many you bring.
@export var uses := 1
## What the heist puts in the world: an id from heist.gd's GEAR.
@export var gear: StringName

const LOUD := 15.0


func allows(role: StringName) -> bool:
	return roles.is_empty() or role in roles


func is_loud() -> bool:
	return noise >= LOUD
