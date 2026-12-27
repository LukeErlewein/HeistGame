extends HudDraw
## What just happened, line by line, on the left. It only compares things that
## every machine already knows, so it needs no network.

const STAY := 9.0
const MOST := 5

@export var heist: Node

## [text, color, seconds left, number]
var _lines: Array[Array] = []
var _was := {}
var _count := 0
var _look_in := 0.0


func _process(delta: float) -> void:
	super(delta)
	for line in _lines:
		line[2] -= delta
	_lines = _lines.filter(func(l: Array) -> bool: return l[2] > 0.0)
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.25
	if heist.in_hideout() or heist.complete:
		_was = {}
		_lines.clear()
		return
	var now := _look()
	if not _was.is_empty():
		_compare(now)
	_was = now


func add(text: String, color := BONE) -> void:
	_count += 1
	_lines.append([text, color, STAY, _count])
	if _lines.size() > MOST:
		_lines.pop_front()


func _look() -> Dictionary:
	var crew := {}
	for mate: Node3D in heist.players.get_children():
		if not mate.is_queued_for_deletion():
			crew["P%d %s" % [mate.slot + 1, mate.role().display_name]] = \
					"arrested" if mate.is_arrested() else "down" if mate.is_down() else "carrying %s" % mate.carried_loot().label() if mate.is_carrying() else "free"
	return {
		"bags": heist.bags_in_van(), "worth": heist.worth_so_far(), "level": heist.heat.level, "crew": crew,
		"cameras": heist.here(&"cameras").filter(func(c: Node) -> bool: return not c.is_working()).size(),
		"dark": heist.here(&"fuse_boxes").any(func(b: Node) -> bool: return b.out),
		"safe": heist.safe.open, "hostages": heist.hostages(), "dares": heist.dares_lost.size(), "clues": heist.clues.size(),
	}


func _compare(now: Dictionary) -> void:
	if now.bags > _was.bags:
		add("Bag loaded  +%s" % Jobs.money(maxi(now.worth - _was.worth, 0)), ACID)
	if now.level != _was.level:
		add("Heat: %s" % heist.heat.NAMES[now.level].to_lower(), Settings.warning_color(now.level / 2.0) if now.level else BONE)
	if now.cameras > _was.cameras:
		add("Camera offline", ACID)
	elif now.cameras < _was.cameras:
		add("Camera back online", AMBER)
	if now.dark != _was.dark:
		add("Power is out" if now.dark else "Power is back", AMBER)
	if now.safe and not _was.safe:
		add("Safe is open", ACID)
	if now.hostages != _was.hostages:
		add("Hostages: %d" % now.hostages, AMBER)
	if now.dares > _was.dares:
		add("Dare lost", DIM)
	if now.clues > _was.clues:
		add("Lead updated", ACID)
	for who: String in now.crew:
		var before: String = _was.crew.get(who, "")
		if now.crew[who] != before and (now.crew[who] != "free" or before in ["arrested", "down"]):
			add("%s: %s" % [who, now.crew[who]], RED if now.crew[who] in ["arrested", "down"] else BONE)


func _draw() -> void:
	# No room for it with very large text.
	if _lines.is_empty() or size.y < 560.0:
		return
	tilt(28.0, 0.02)
	var y := size.y * 0.5 - _lines.size() * 20.0
	for line in _lines:
		var fade := minf(line[2], 1.0)
		draw_rect(Rect2(30, y + 4, 3, 11), Color(line[1], fade))
		words(stream(line[3], line[0]), Vector2(40, y), 13, Color(line[1], fade))
		y += 20.0
	no_tilt()
