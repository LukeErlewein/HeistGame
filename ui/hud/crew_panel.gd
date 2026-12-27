extends HudDraw
## Bottom left: your health, armor, role power and how you look to others,
## with your teammates above.

@export var heist: Node

var _was_ready := true
var _beats := 64.0
var _phase := 0.0


func _draw() -> void:
	var player := me()
	if player == null:
		return
	var role: Role = player.role()
	var vitals: Node = player.vitals
	tilt(28.0, -0.055)
	var y := size.y - 122.0
	plate(Rect2(22, y, 310, 104), role.color)
	var wide := words(stream("role", role.display_name.to_upper()), Vector2(30, y + 5), 24, role.color, POSTER)
	_pulse(player, Rect2(44 + wide, y + 8, 246 - wide, 22))
	_bar(Vector2(30, y + 40), "ARMOR", vitals.armor, vitals.max_armor(), Color("cfe0ee"))
	var low: bool = vitals.health < vitals.max_health() * 0.3
	_bar(Vector2(30, y + 57), "HEALTH", vitals.health, vitals.max_health(), RED if not low or fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.4 else BONE)
	_power(player, role, Vector2(30, y + 76))
	if not heist.in_hideout():
		y -= 30.0
		_status(player, Vector2(24, y))
	for mate in heist.players.get_children():
		if mate != player and not mate.is_queued_for_deletion():
			y -= 34.0
			_mate(mate, Vector2(24, y))
	no_tilt()


## Your heartbeat. It goes up when you run, get noticed or get hurt.
func _pulse(player: Node3D, box: Rect2) -> void:
	var beats: float = 64.0 + Vector2(player.velocity.x, player.velocity.z).length() * 7.0 + heist.heat.level * 14.0 + heist.my_notice() * 22.0
	beats += (1.0 - player.vitals.health / player.vitals.max_health()) * 40.0
	_beats = lerpf(_beats, beats, 0.04)
	_phase += _beats / 60.0 / 30.0
	var line := PackedVector2Array()
	var wide := box.size.x - 34.0
	for i in 28:
		var t := fposmod(_phase - (1.0 - i / 27.0) * 1.6, 1.0)
		var up := exp(-pow((t - 0.3) * 26.0, 2.0)) - 0.35 * exp(-pow((t - 0.38) * 22.0, 2.0)) + 0.16 * exp(-pow((t - 0.62) * 11.0, 2.0))
		line.append(box.position + Vector2(wide * i / 27.0, box.size.y * (0.66 - 0.6 * up)))
	draw_polyline(line, Color(AMBER if _beats < 105.0 else RED, 0.85), 1.5)
	words(str(roundi(_beats)), box.position + Vector2(box.size.x, 2.0), 15, DIM, READOUT, true)


func _bar(at: Vector2, title: String, value: float, most: float, color: Color) -> void:
	words(title, at, 11, DIM)
	blocks(Rect2(at + Vector2(54, 2), Vector2(172, 9)), value / most, color, roundi(most / 10.0))
	words(str(ceili(value)), at + Vector2(272, -3), 16, BONE, READOUT, true)


func _power(player: Node3D, role: Role, at: Vector2) -> void:
	if role.power == Role.Power.NONE:
		words("No specialty", at, 13, DIM)
		return
	var ready: bool = player.vitals.power_wait == 0 and player.vitals.power_left == 0
	if ready and not _was_ready:
		Sound.play(&"power_ready")
	_was_ready = ready
	var x := at.x + key_cap(Settings.key_name("power"), at) + 8.0
	if player.vitals.power_left > 0:
		words("%s  %d" % [role.power_name, player.vitals.power_left], Vector2(x, at.y + 1), 14, ACID)
	elif ready:
		words(role.power_name + " ready", Vector2(x, at.y + 1), 14, BONE)
	else:
		words("%s in %d" % [role.power_name, player.vitals.power_wait], Vector2(x, at.y + 1), 14, DIM)
		blocks(Rect2(at + Vector2(180, 7), Vector2(90, 6)), 1.0 - player.vitals.power_wait / role.power_cooldown, DIM, 6)


## How guards see you right now.
func _status(player: Node3D, at: Vector2) -> void:
	var say := ""
	var color := ACID
	var public: bool = heist.site.is_public(player.global_position)
	if player.is_arrested() or player.is_down():
		return
	if heist.in_uniform(player):
		say = "SUSPICIOUS GUARD" if player.looks_suspicious() else "IN UNIFORM"
		color = AMBER if player.looks_suspicious() else ACID
	elif player.is_carrying():
		say = "CARRYING LOOT"
		color = RED
	elif player.net_masked:
		say = "MASK ON"
		color = RED
	elif player.looks_like_a_robber():
		say = "WEAPON OUT"
		color = RED
	elif not public:
		say = "STAFF ONLY"
		color = AMBER
	elif not player.looks_innocent():
		say = "ACTING STRANGE"
		color = AMBER
	elif player.is_dancing():
		say = "DANCING, HEAT FALLS" if heist.heat.value > 0.5 else "DANCING"
	else:
		say = "JUST A CUSTOMER"
	var width := MENU.get_string_size(say, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var known: bool = player.name.to_int() in heist.known_faces and not player.net_masked
	draw_rect(Rect2(at, Vector2(width + 32, 22)), Color(PLATE, 0.4))
	draw_rect(Rect2(at + Vector2(0, 0), Vector2(3, 22)), color)
	draw_circle(at + Vector2(13, 11), 3.0, color)
	words(stream("seen", say), at + Vector2(24, 2), 13, color)
	var x := at.x + width + 40.0
	if known:
		x += words("FACE KNOWN", Vector2(x, at.y + 2), 13, RED) + 10.0
	if not player.net_masked and not heist.in_uniform(player):
		x += key_cap(Settings.key_name("mask"), Vector2(x, at.y + 1), 12) + 5.0
		words("mask", Vector2(x, at.y + 2), 13, DIM)


func _mate(mate: Node3D, at: Vector2) -> void:
	var role: Role = mate.role()
	draw_rect(Rect2(at, Vector2(196, 28)), Color(PLATE, 0.4))
	draw_rect(Rect2(at, Vector2(3, 28)), role.color)
	words("P%d %s" % [mate.slot + 1, role.display_name], at + Vector2(10, 1), 13)
	if mate.is_arrested():
		words("ARRESTED", at + Vector2(188, 1), 13, RED, MENU, true)
	elif mate.is_down():
		words("DOWN %d" % mate.vitals.bleeding, at + Vector2(188, 1), 13, RED, MENU, true)
	elif mate.is_carrying():
		words("BAG", at + Vector2(188, 1), 13, AMBER, MENU, true)
	draw_rect(Rect2(at + Vector2(10, 19), Vector2(178, 5)), Color(0.2, 0.22, 0.24, 0.75))
	draw_rect(Rect2(at + Vector2(10, 19), Vector2(178 * clampf(mate.vitals.health / mate.vitals.max_health(), 0, 1), 5)), RED)
	draw_rect(Rect2(at + Vector2(10, 19), Vector2(178 * clampf(mate.vitals.armor / mate.vitals.max_armor(), 0, 1), 2)), Color("cfe0ee"))
