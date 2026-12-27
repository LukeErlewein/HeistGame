extends HudDraw
## What the crew points out to each other. Everyone has one mark at a time. It
## sticks to what they looked at, shows through walls, and fades after a while.
## player.gd sends them; every machine draws its own.

const STAY := 9.0
const EDGE := 54.0
## The script of a thing -> what the crew calls it.
const NAMES := {
	"safe": "Safe", "torn_safe": "Safe", "vault_door": "Vault", "gun_cabinet": "Gun cabinet", "security_panel": "Security panel",
	"fuse_box": "Fuse box", "shutter": "Shutter", "code_note": "Safe code", "roof_hatch": "Way in", "safe_key": "Safe key",
	"locked_door": "Door", "disguise": "Uniform", "clue": "Something to read", "lead_prop": "Try this", "ozmo": "Ozmo", "supply_bag": "Supplies",
}

@export var heist: Node

## Player -> [thing or null, where, what it is, seconds left].
var _marks := {}


func _ready() -> void:
	add_to_group("marks")


func put(player: Node3D, thing: Node3D, where: Vector3) -> void:
	_marks[player] = [weakref(thing) if thing else null, where, name_of(thing), STAY]
	Sound.play(&"mark", 0.0 if player == me() else 2.0)


func count() -> int:
	return _marks.size()


static func name_of(thing: Node3D) -> String:
	if thing == null:
		return "Here"
	if thing.is_in_group("guards"):
		return ["Police", "Heavy", "Shield", "Spark"][thing.unit] if thing.arrests else "Guard"
	for kind: Array in [["customers", "Civilian"], ["loot_bags", "Loot"], ["loot_cases", "Loot"], ["deposit_boxes", "Loot"], ["cameras", "Camera"],
			["lasers", "Lasers"], ["players", "Crew"]]:
		if thing.is_in_group(kind[0]):
			return kind[1]
	return NAMES.get(thing.get_script().resource_path.get_file().get_basename() if thing.get_script() else "", "Here")


func _process(delta: float) -> void:
	super(delta)
	for player: Variant in _marks.keys():
		_marks[player][3] -= delta
		var thing: Node3D = _marks[player][0].get_ref() if _marks[player][0] else null
		if not is_instance_valid(player) or _marks[player][3] <= 0.0 or heist.complete or (_marks[player][0] and _is_over(thing)):
			_marks.erase(player)


## Nobody needs a mark on a guard who is down, or on a bag that is on someone's back.
func _is_over(thing: Node3D) -> bool:
	return thing == null or not thing.is_inside_tree() or (thing.is_in_group("guards") and thing.is_down()) \
			or ("carrier_id" in thing and thing.carrier_id != 0)


func _draw() -> void:
	var player := me()
	if player == null:
		return
	var eye: Camera3D = player.camera
	for from: Node3D in _marks:
		var mark: Array = _marks[from]
		var thing: Node3D = mark[0].get_ref() if mark[0] else null
		var where: Vector3 = mark[1]
		if thing:
			where = thing.global_position + Vector3.UP * (2.15 if thing is CharacterBody3D else 0.6)
		var color := Color(from.COLORS[from.slot % from.COLORS.size()].lightened(0.25), minf(mark[3], 1.0))
		var at := eye.unproject_position(where) * size / get_viewport_rect().size
		var room := Rect2(Vector2.ONE * EDGE, size - Vector2.ONE * EDGE * 2.0)
		if eye.is_position_behind(where):
			at = size - at
			at.y = room.end.y
		var hidden := not room.has_point(at)
		at = at.clamp(room.position, room.end)
		var pop := 1.0 + 0.8 * maxf(mark[3] - STAY + 0.25, 0.0) * 4.0
		var r := 8.0 * pop
		draw_colored_polygon(PackedVector2Array([at, at + Vector2(-r, -r * 1.3), at + Vector2(r, -r * 1.3)]), color)
		if hidden:
			draw_arc(at + Vector2(0, -r * 0.7), r * 1.7, 0.0, TAU, 20, color, 2.0)
		var text := "%s  %d m" % [mark[2], roundi(eye.global_position.distance_to(where))]
		var who := "You" if from == player else "P%d" % (from.slot + 1)
		var width := MENU.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		words(text, at + Vector2(-width / 2.0, -r * 1.3 - 19), 13, Color(BONE, color.a))
		var small := MENU.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		words(who, at + Vector2(-small / 2.0, -r * 1.3 - 33), 11, color)
