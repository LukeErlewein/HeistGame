class_name Role
extends Resource
## What makes one role different. Each role is a .tres file you can edit in
## the Inspector. The list of them is in roles.gd.
##
## Every number here is a rule of the game, and perks() writes the list players
## read from the same numbers, so the two can't disagree. For times and noise,
## 1 is normal and lower is better.

## A role's power, on the {power} key. See powers.gd.
enum Power { NONE, APPRAISE, BULLDOZE, OVERLOAD, FADE, SWEET_TALK, FLOOR_IT }

## [field, normal value, what to say]. `%s` is the change. Times say "faster".
const NUMBERS := [
	["health", 100.0, "%s health"],
	["armor", 60.0, "%s armor"],
	["armor_delay", 1.0, "Armor starts coming back %s sooner"],
	["bleed_time", 1.0, "Lasts %s longer when down"],
	["walk_speed", 1.0, "%s walking speed"],
	["sprint_speed", 1.0, "%s sprinting speed"],
	["jump", 1.0, "%s jump height"],
	["climb", 1.35, "Climbs %s higher"],
	["crouch_speed", 1.8, "%s sneaking speed"],
	["bag_speed", 2.5, "%s speed with a bag"],
	["safe_speed", 1.5, "%s speed with the whole safe"],
	["throw_speed", 6.0, "Throws bags %s harder"],
	["pick_time", 1.0, "Picks locks %s faster"],
	["type_time", 1.0, "Hacks and types %s faster"],
	["force_time", 1.0, "Pries and breaks things %s faster"],
	["force_noise", 1.0, "%s less noise when forcing things"],
	["tie_time", 1.0, "Ties people up %s faster"],
	["help_time", 1.0, "Revives and frees teammates %s faster"],
	["step_noise", 1.0, "%s quieter footsteps"],
	["guard_visibility", 1.0, "Guards take %s longer to notice them"],
	["camera_visibility", 1.0, "Cameras take %s longer to notice them"],
	["lost_visibility", 0.6, "Looks lost in staff areas: noticed %s slower without a mask"],
	["shout_range", 9.0, "%s shouting range"],
	["damage", 1.0, "%s weapon damage"],
	["spread", 1.0, "%s steadier aim"],
	["recoil", 1.0, "%s less recoil"],
	["reload_time", 1.0, "Reloads %s faster"],
	["swap_time", 1.0, "Draws weapons %s faster"],
	["spare_ammo", 1.0, "%s spare ammo"],
	["cash", 1.0, "%s loose cash"],
	["stall", 1.0, "%s more time for a traded hostage"],
]
## Ones where less is better.
const LESS := ["armor_delay", "pick_time", "type_time", "force_time", "force_noise", "tie_time", "help_time",
	"step_noise", "guard_visibility", "camera_visibility", "lost_visibility", "spread", "recoil", "reload_time", "swap_time"]
## Less is better, but it reads as "takes longer".
const SLOWER := ["guard_visibility", "camera_visibility", "lost_visibility"]

@export var display_name := ""
## One line: what they are for.
@export var motto := ""
@export_multiline var description := ""
## How to play it. Shown at the start of a heist and on the help screen.
@export_multiline var tips := ""
## What only they can do. The numbers below are listed by themselves.
@export var specials: PackedStringArray = []
@export var color := Color("ffb04a")
@export_group("Power")
@export var power := Power.NONE
@export var power_name := ""
@export_multiline var power_about := ""
@export var power_time := 8.0
@export var power_cooldown := 45.0
@export_group("Body")
@export var health := 100.0
@export var armor := 60.0
@export var armor_delay := 1.0
@export var bleed_time := 1.0
@export var walk_speed := 1.0
@export var sprint_speed := 1.0
@export var jump := 1.0
## How high an edge they can pull themselves up to, in meters.
@export var climb := 1.35
@export_group("Sneaking")
@export var crouch_speed := 1.8
## How fast cameras notice them. Lower is slower.
@export var camera_visibility := 1.0
@export var guard_visibility := 1.0
## The same in a staff area without a mask.
@export var lost_visibility := 0.6
@export var step_noise := 1.0
@export_group("Hands")
@export var pick_time := 1.0
@export var type_time := 1.0
@export var force_time := 1.0
@export var force_noise := 1.0
@export var tie_time := 1.0
@export var help_time := 1.0
@export_group("Carrying")
## How hard they throw a bag, in meters per second.
@export var throw_speed := 6.0
@export var bag_speed := 2.5
@export var safe_speed := 1.5
@export_group("Weapons")
@export var damage := 1.0
@export var spread := 1.0
@export var recoil := 1.0
@export var reload_time := 1.0
@export var swap_time := 1.0
@export var spare_ammo := 1.0
## Gadgets on top of what each brings.
@export var extra_gadgets := 0
@export_group("Seeing through walls")
## Meters. 0 is not at all.
@export var sees_guards := 0.0
@export var sees_devices := 0.0
@export var sees_loot := 0.0
@export_group("The job")
@export var shout_range := 9.0
@export var cash := 1.0
@export var stall := 1.0
## Added to what the bags pay, such as 0.05 for 5%.
@export var pay_bonus := 0.0
## Seconds added before the first police arrive.
@export var police_delay := 0.0
## Nobody has to be paid to forget this face.
@export var forgettable := false


## How long a job takes them, compared to normal.
func time_for(option: UseOption) -> float:
	match option.hands_used():
		UseOption.Hands.PICK:
			return pick_time
		UseOption.Hands.TYPE:
			return type_time
		UseOption.Hands.FORCE:
			return force_time
		UseOption.Hands.TIE:
			return tie_time
		UseOption.Hands.HELP:
			return help_time
	return 1.0


## Everything this role is better at, one line each. The best things come first.
func perks() -> PackedStringArray:
	var lines := PackedStringArray()
	if power != Power.NONE:
		lines.append("%s: %s" % [power_name, power_about])
	lines.append_array(specials)
	if sees_guards > 0.0:
		lines.append("Sees guards through walls within %d m" % sees_guards)
	if sees_devices > 0.0:
		lines.append("Sees cameras, lasers and panels through walls within %d m" % sees_devices)
	if sees_loot > 0.0:
		lines.append("Sees loot and safes through walls within %d m" % sees_loot)
	for number: Array in NUMBERS:
		var change := _change(number)
		if change > 0.004:
			lines.append(_say(number, change))
	if extra_gadgets > 0:
		lines.append("Carries %d more of any gadget" % extra_gadgets)
	if pay_bonus > 0.0:
		lines.append("The whole haul pays %d%% more" % roundi(pay_bonus * 100.0))
	if police_delay > 0.0:
		lines.append("The first police come %d s later" % police_delay)
	if forgettable:
		lines.append("Being recognized never costs hush money")
	return lines


## What this role is worse at.
func drawbacks() -> PackedStringArray:
	var lines := PackedStringArray()
	for number: Array in NUMBERS:
		var change := _change(number)
		if change < -0.004:
			var words: String = _say(number, -change)
			for swap: Array in [["faster", "slower"], ["quieter", "louder"], ["less", "more"], ["take", "need"], ["longer", "less time"],
					["sooner", "later"], ["steadier", "shakier"], ["harder", "weaker"]]:
				if words.contains(swap[0]):
					words = words.replace(swap[0], swap[1])
					break
			lines.append(words.replace("+", "-"))
	return lines


func _change(number: Array) -> float:
	var value: float = get(number[0])
	if number[0] in SLOWER:
		return number[1] / value - 1.0
	var change: float = value / number[1] - 1.0
	return -change if number[0] in LESS else change


func _say(number: Array, change: float) -> String:
	if number[0] in ["health", "armor"]:
		return number[2] % ("+%d" % roundi(change * number[1]))
	var sign := "" if number[0] in LESS or number[2].begins_with("Lasts") or number[2].begins_with("Throws") else "+"
	return number[2] % ("%s%d%%" % [sign, roundi(change * 100.0)])
