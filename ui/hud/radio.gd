extends HudDraw
## The voice in the crew's ear. "Moth" sits in a van two streets away, watches
## the same numbers as everyone, and talks. Also shows the big assault banners.
## Everything it reacts to is already sent to everyone, so it needs no network.

const STAY := 5.5
const LETTERS := 42.0
const LINES := {
	"start": ["Moth here. As far as they know you're customers. Keep it that way.", "Radio check. Go in, take your time, find out where everything is.", "Nobody knows you yet. Look around before the masks go on."],
	"mask": ["Masks on. From here on they'll remember you.", "Masks are on. Stay close to each other."],
	"suspicious": ["Somebody noticed something. Slow down a little.", "They are twitchy in there. Let it cool off."],
	"cool": ["They're settling down. Go on."],
	"alarm": ["That's the alarm. Get what we came for and get out.", "Police are on the way. Grab what you can carry.", "Alarm is live. Hostages will slow them down."],
	"hostage": ["A hostage. The police will think twice now.", "Keep them calm and out of the way."],
	"bag": ["First bag is in the van.", "That's one. Keep them coming."],
	"half": ["That's half of it."],
	"enough": ["That's what we came for. Leave now, or stay for more. Your call.", "That covers the job. Engine's running."],
	"arrest": ["They got one of ours. Go and get them back.", "We lost somebody. Trade a hostage or cut them loose."],
	"down": ["Crew member down! Get to them.", "Somebody's hurt. Help them up."],
	"heavy": ["Big one coming in. Aim for the head."],
	"shield": ["Shield coming in. Get around it, the front won't give."],
	"spark": ["Careful, that one has coils on its back. Keep your distance."],
	"dark": ["Lights out. Cameras are blind for a while."],
	"story": ["Hold on to that. We can use it."],
}

@export var heist: Node

var _said := {}
var _line := ""
var _who := "MOTH"
var _time := 0.0
var _banner := ""
var _under := ""
var _banner_time := 9.0
var _was := {}


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	_banner_time += delta
	if heist.in_hideout() or heist.complete:
		_said.clear()
		if not _was.is_empty():
			_line = ""
		_was = {}
		_banner_time = 9.0
		return
	var now := _look()
	if _was.is_empty():
		_was = now
		if heist.elapsed < 5:
			_say("start")
		return
	if heist.twist and "twist" not in _said and heist.elapsed > 7 and is_quiet():
		_said["twist"] = 1
		say(Twists.ALL[heist.twist][1])
	if now.wave > _was.wave:
		_show_banner("POLICE ASSAULT %d" % now.wave, "Hold them off", &"wave_start")
	elif now.police == 0 and _was.police > 0 and now.level == 2:
		_show_banner("THEY PULLED BACK", "Get moving before the next wave", &"wave_end")
	for id: String in ["mask", "hostage", "arrest", "down", "dark", "story"]:
		if now[id] and not _was[id]:
			_say(id)
	if now.level > _was.level:
		_say("alarm" if now.level == 2 else "suspicious")
	elif now.level == 0 and _was.level > 0:
		_say("cool")
	if now.bags > _was.bags:
		if now.bags >= heist.bags_needed():
			_say("enough")
		elif now.bags * 2 >= heist.bags_needed() and now.bags > 1:
			_say("half")
		elif now.bags == 1:
			_say("bag")
	for unit in [1, 2, 3]:
		if unit in now.units and unit not in _was.units:
			_say(["", "heavy", "shield", "spark"][unit])
	_was = now


func _look() -> Dictionary:
	var crew: Array = heist.players.get_children()
	var me_id := multiplayer.get_unique_id()
	return {
		"wave": heist.police.wave, "police": heist.police.present(), "level": heist.heat.level, "bags": heist.bags_in_van(),
		"mask": crew.any(func(p: Node) -> bool: return p.net_masked), "hostage": heist.hostages() > 0,
		"arrest": heist.arrested.any(func(id: int) -> bool: return id != me_id),
		"down": crew.any(func(p: Node) -> bool: return p.vitals.down and p.name.to_int() != me_id),
		"dark": heist.here(&"fuse_boxes").any(func(b: Node) -> bool: return b.out),
		"story": not heist.clues.is_empty(),
		"units": heist.police.officers.get_children().map(func(o: Node) -> int: return o.unit),
	}


## Each kind of line once per heist, except the urgent ones.
func _say(id: String) -> void:
	if _said.get(id, 0) >= (3 if id in ["arrest", "down"] else 1) or not Settings.get_value("hints"):
		return
	_said[id] = _said.get(id, 0) + 1
	_line = LINES[id].pick_random()
	_who = "MOTH"
	_time = 0.0
	Sound.play(&"radio_beep", -8.0)
	Sound.play(&"moth_talk")


## Something said out loud. Whoever says it makes their own sound.
func say(line: String, who := "MOTH") -> void:
	_line = line
	_who = who
	_time = 0.0
	if who == "MOTH":
		Sound.play(&"moth_talk")


## False while there is still something to read.
func is_quiet() -> bool:
	return _line == "" or _time > STAY + _line.length() / LETTERS + 0.5


func is_talking() -> bool:
	return _line != "" and _time < _line.length() / LETTERS + 0.6


func _show_banner(title: String, under: String, sound: StringName) -> void:
	_banner = title
	_under = under
	_banner_time = 0.0
	Sound.play(sound)


func _draw() -> void:
	if _line and _time < STAY + _line.length() / LETTERS:
		var shown := _line.left(int(_time * LETTERS))
		var width := minf(MENU.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 600.0)
		var name_width := POSTER.get_string_size(_who, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14.0
		var at := Vector2(size.x / 2.0 - width / 2.0, 86)
		draw_rect(Rect2(at + Vector2(-name_width - 8, -2), Vector2(width + name_width + 24, 28)), Color(PLATE, 0.5))
		_voice(at + Vector2(-name_width - 34, 12))
		words(_who, at + Vector2(-name_width, 3), 14, ACID if _who == "MOTH" else AMBER, POSTER)
		words(shown, at + Vector2(4, 1), 16)
	if _banner_time < 4.0:
		var show := smoothstep(0.0, 0.25, _banner_time) * (1.0 - smoothstep(3.4, 4.0, _banner_time))
		var color := Settings.warning_color(1.0) if _banner.begins_with("POLICE") else ACID
		var middle := size.y * 0.31
		var half := size.x * 0.5 * show
		draw_rect(Rect2(size.x / 2.0 - half, middle - 30, half * 2.0, 60), Color(0.02, 0.024, 0.028, 0.72 * show))
		for edge in [-30.0, 28.0]:
			draw_rect(Rect2(size.x / 2.0 - half, middle + edge, half * 2.0, 2), Color(color, show))
		_center(_banner, middle - 26, 30, Color(color, show), POSTER)
		_center(_under, middle + 6, 14, Color(BONE, show), MENU)


## A few bars that move while someone talks.
func _voice(at: Vector2) -> void:
	for i in 5:
		var high := 2.0 + (absf(sin(_time * (9.0 + i * 3.1) + i)) * 9.0 if is_talking() else 0.0)
		draw_rect(Rect2(at + Vector2(i * 4.0, -high), Vector2(2.0, high * 2.0)), ACID if _who == "MOTH" else AMBER)


func _center(text: String, y: float, big: int, color: Color, font: Font) -> void:
	words(text, Vector2(size.x / 2.0 - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x / 2.0, y), big, color, font)
