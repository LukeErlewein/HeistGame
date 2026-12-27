extends HudDraw
## Look at someone or something for a moment and your eye tells you what it
## knows. Also draws the frame round what you can use, and the ring that closes
## while you are being noticed. Only on your own machine.

const FAR := 16.0
const DWELL := 0.3
const EVERY := 0.1
const NAMES := ["Okafor", "Lindqvist", "Moreau", "Castellan", "Drozd", "Ferreira", "Haddad", "Ibarra", "Juhasz", "Kowalczyk", "Larsen", "Mbeki",
	"Novak", "Ossowski", "Petrov", "Quiroga", "Rahman", "Salonen", "Tanaka", "Ueda", "Vargas", "Wren", "Yilmaz", "Zeller"]
const WORK := ["Night courier", "Welder", "Tram driver", "Nurse", "Dock clerk", "Cook", "Rider", "Cable fitter", "Student", "Cleaner",
	"Machinist", "Insurance clerk", "Barber", "Out of work", "Crane operator", "Translator"]
const FIRMS := {"PawnShop": "Ozmo's Pawn & Loan", "Bank": "Last National Security", "Club": "Flatline door staff"}
## The one person everybody there knows by name.
const BOSSES := {"PawnShop": ["The clerk", "Runs the counter"], "Bank": ["D. Crake", "Branch manager"], "Club": ["S. Voss", "Owner"]}
const GUARD_DOES := ["On patrol", "Heard something", "Searching", "Chasing", "Leaving", "Stunned", "Knocked out", "Off their route"]
const CIVILIAN_DOES := ["Calm", "Frightened", "Running away", "Calling the police", "On the floor", "Tied up", "Fainted", "Gone"]

@export var heist: Node

var _thing: Node3D
var _for := 0.0
var _look_in := 0.0


func _process(delta: float) -> void:
	super(delta)
	_look_in -= delta
	_for += delta
	if _look_in <= 0.0:
		_look_in = EVERY
		var seen := _look()
		if seen != _thing:
			_thing = seen
			_for = 0.0
			_streams.clear()


func _look() -> Node3D:
	var player := me()
	if player == null or heist.in_hideout() or not player.can_act() or player.netrunner.is_in():
		return null
	var eye: Camera3D = player.camera
	var from := eye.global_position
	var ray := PhysicsRayQueryParameters3D.create(from, from - eye.global_basis.z * FAR, 1 | 2 | 4 | 8, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	var thing: Node = hit.get("collider")
	# Some things have their solid part a step or two further down.
	for i in 3:
		if thing is Node3D and _knows(thing):
			return thing
		thing = thing.get_parent() if thing else null
	return null


func _knows(thing: Node) -> bool:
	return ["guards", "customers", "cameras", "loot_bags", "loot_cases", "players"].any(func(g: String) -> bool: return thing.is_in_group(g))


## Title, color, and the lines below it.
func _about(thing: Node3D) -> Array:
	var luck := absi(hash(String(thing.get_path())))
	var who := "%s. %s" % [String.chr(65 + luck / 24 % 26), NAMES[luck % NAMES.size()]]
	if thing.is_in_group("guards"):
		var known := roundi(thing.noticed.get(multiplayer.get_unique_id(), 0.0) * 100.0)
		var lines := ["City police" if thing.arrests else FIRMS.get(String(heist.site.name), "Security"), GUARD_DOES[thing.state]]
		if known > 0:
			lines.append("Notices you: %d%%" % known)
		return [("OFFICER " if thing.arrests else "GUARD ") + who, Settings.warning_color(1.0) if thing.state in [1, 2, 3] else AMBER, lines]
	if thing.is_in_group("customers"):
		var boss: Array = BOSSES.get(String(heist.site.name), [who, "Works here"])
		var lines := [boss[1] if thing.boss else WORK[luck / 600 % WORK.size()], CIVILIAN_DOES[thing.state]]
		return [boss[0] if thing.boss else who, AMBER if thing.boss or thing.state in [1, 2, 3] else BONE, lines]
	if thing.is_in_group("cameras"):
		return ["CAMERA", ACID, ["Recording" if thing.is_working() else "Offline"]]
	if thing.is_in_group("players"):
		return ["P%d %s" % [thing.slot + 1, thing.role().display_name], thing.role().color, ["Health %d" % ceili(thing.vitals.health)]]
	if thing.is_in_group("loot_cases") and thing.open:
		return []
	return ["LOOT", ACID, [thing.contents.capitalize() if thing.contents else "From the safe", Jobs.money(Jobs.worth(thing.contents))]]


func _draw() -> void:
	var player := me()
	if player == null:
		return
	_ring(player)
	_frame(player)
	if not is_instance_valid(_thing) or _for < DWELL or player.arms.aiming or not _thing.is_inside_tree() or not _knows(_thing):
		return
	var about := _about(_thing)
	if about.is_empty():
		return
	var eye: Camera3D = player.camera
	var where := _thing.global_position + Vector3.UP * (1.4 if _thing.is_in_group("customers") else 1.62 if _thing is CharacterBody3D else 0.25)
	if eye.is_position_behind(where):
		return
	var share := size / get_viewport_rect().size
	var at := eye.unproject_position(where) * share
	var show := clampf((_for - DWELL) * 6.0, 0.0, 1.0)
	var color := Color(about[1], show)
	# Four corners round the head, a line, and the text beside it.
	var r := clampf(170.0 / maxf(eye.global_position.distance_to(where), 1.0), 14.0, 56.0) * (1.6 - 0.6 * show)
	_corners(Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0), color)
	var knee := at + Vector2(r + 22.0, -r - 14.0)
	knee = knee.clamp(Vector2(60, 196), size - Vector2(240, 220))
	draw_polyline(PackedVector2Array([at + Vector2(r, -r), knee, knee + Vector2(150.0 * show, 0)]), Color(color, 0.7 * show), 1.0)
	words(stream("title", about[0]), knee + Vector2(6, -21), 15, color)
	var y := knee.y + 4.0
	for line: String in about[2]:
		words(stream(y - knee.y, line), Vector2(knee.x + 6, y), 13, Color(BONE, show))
		y += 17.0
	words("%.1f m" % eye.global_position.distance_to(where), Vector2(knee.x + 6, y), 12, Color(DIM, show), READOUT)


## Closes round the crosshair while a guard or camera is working out what you are.
func _ring(player: Node3D) -> void:
	var level: float = heist.my_notice()
	if level <= 0.01 or not floating():
		return
	var color := Settings.warning_color(level)
	for side in 2:
		draw_arc(size / 2.0, 46.0, side * PI - PI / 2.0 * 0.86, side * PI + PI / 2.0 * 0.86, 24, Color(BONE, 0.16), 3.0)
		draw_arc(size / 2.0, 46.0, side * PI - PI / 2.0 * 0.86 * level, side * PI + PI / 2.0 * 0.86 * level, 24, color, 3.0)
	var text := "%d%%" % roundi(level * 100.0)
	words(text, size / 2.0 + Vector2(-READOUT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2.0, -72), 14, color, READOUT)


## What you can use gets a frame, joined to the words that say what it does.
func _frame(player: Node3D) -> void:
	var target: Node3D = player.interactor.target
	if target == null or not target.is_inside_tree():
		return
	var eye: Camera3D = player.camera
	var where := target.global_position
	if eye.is_position_behind(where):
		return
	var at := (eye.unproject_position(where) * size / get_viewport_rect().size).clamp(size * 0.2, size * 0.8)
	var text := size / 2.0 + Vector2(56.0, 44.0)
	_corners(Rect2(at - Vector2.ONE * 15.0, Vector2.ONE * 30.0), AMBER)
	draw_line(text, text + Vector2(0, 22), AMBER, 2.0)
	if at.distance_to(text) > 30.0:
		draw_line(at + (text - at).normalized() * 22.0, text, Color(AMBER, 0.45), 1.0)


func _corners(box: Rect2, color: Color) -> void:
	var long := box.size.x * 0.24
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var at := box.position + box.size * corner
		var inward := Vector2(1.0 - corner.x * 2.0, 1.0 - corner.y * 2.0)
		draw_polyline(PackedVector2Array([at + Vector2(inward.x * long, 0), at, at + Vector2(0, inward.y * long)]), color, 1.5)
