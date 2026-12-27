extends HudDraw
## Along the top: heat and police on the left, loot and time on the right.

@export var heist: Node

var _shown_worth := 0.0


func _process(delta: float) -> void:
	super(delta)
	var worth: float = heist.worth_so_far()
	_shown_worth = move_toward(_shown_worth, worth, maxf(absf(worth - _shown_worth) * 3.0, 200.0) * delta)


func _draw() -> void:
	var right := size.x - 22.0
	tilt(size.x - 28.0, -0.055)
	if heist.in_hideout():
		plate(Rect2(right - 230, 14, 230, 62), AMBER, true)
		words("CREW FUND", Vector2(right - 216, 20), 12, DIM)
		words(Jobs.money(heist.fund), Vector2(right - 16, 32), 28, ACID, READOUT, true)
		words("Next: %s, %s" % [heist.contract().display_name, heist.tonight().name.to_lower()], Vector2(right - 16, 82), 13, BONE, MENU, true)
		no_tilt()
		return
	plate(Rect2(right - 230, 14, 230, 82), AMBER, true)
	words("BAGS IN THE VAN", Vector2(right - 216, 19), 12, DIM)
	words("%d/%d" % [heist.bags_in_van(), heist.bags_needed()], Vector2(right - 216, 33), 28, BONE, READOUT)
	words(_clock(heist.elapsed), Vector2(right - 16, 33), 28, BONE, READOUT, true)
	words("TAKE", Vector2(right - 216, 69), 12, DIM)
	words(Jobs.money(roundi(_shown_worth)), Vector2(right - 16, 64), 20, ACID, READOUT, true)
	_dares(right)
	tilt(28.0, 0.055)
	_heat()
	no_tilt()


## The side bets, crossed out once they are lost.
func _dares(right: float) -> void:
	var y := 102.0
	if heist.twist:
		words("TONIGHT  " + Twists.ALL[heist.twist][0], Vector2(right - 16, y), 13, AMBER, MENU, true)
		y += 21
	for id: StringName in Dares.BY_JOB[heist.job]:
		var gone: bool = id in heist.dares_lost
		var line := Dares.text(id, heist.job)
		var wide := MENU.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		words(line, Vector2(right - 16, y), 13, Color(BONE, 0.4) if gone else BONE, MENU, true)
		if gone:
			draw_line(Vector2(right - 16 - wide, y + 10), Vector2(right - 16, y + 10), Color(BONE, 0.6), 1.5)
		else:
			draw_rect(Rect2(right - 28 - wide, y + 6, 7, 7), ACID)
		y += 19


func _heat() -> void:
	var heat: Node = heist.heat
	var color: Color = [BONE, Settings.warning_color(0.0), Settings.warning_color(1.0)][heat.level]
	plate(Rect2(22, 14, 240, 82), color)
	words("HEAT", Vector2(30, 19), 12, DIM)
	words("%d%%" % roundi(heat.value), Vector2(232, 16), 15, color, READOUT, true)
	blocks(Rect2(30, 60, 202, 9), heat.value / 100.0, color, 20)
	var hostages: int = heist.hostages()
	var line := "%d hostage%s" % [hostages, "" if hostages == 1 else "s"] if hostages else ""
	var police: int = heist.police.present() as int
	if police:
		line += ("   " if line else "") + "%d police" % police
	words(stream("force", line), Vector2(30, 74), 13, AMBER)



static func _clock(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]
