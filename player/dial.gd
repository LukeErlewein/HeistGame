extends CanvasLayer
## Cracking a lock by feel, on the Safecracker's own screen. Turn the dial with
## the mouse. The needle climbs as a notch comes close and trembles right on
## it; stay there and that number falls. Then turn the other way for the next.

signal solved

const NUMBERS := 100
const NEAR := 14.0
const ON_IT := 1.6
const REST := 0.42

var _angle := 0.0
var _spin := 0.0
var _notches: Array[float] = []
var _found := 0
var _rested := 0.0
var _last_tick := 0
var _easy := false
var _picture: Control


func start(count: int) -> void:
	layer = 5
	_easy = Settings.get_value("easy_locks")
	var last := 0.0
	for i in count:
		last = fposmod(last + randf_range(28.0, 72.0), NUMBERS)
		_notches.append(last)
	_picture = Control.new()
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.draw.connect(_draw_dial)
	add_child(_picture)


func turn(amount: float) -> void:
	_spin += amount


## How near the dial is to the notch it has to find, 0 to 1.
func warmth() -> float:
	if _found >= _notches.size():
		return 1.0
	return clampf(1.0 - _off() / NEAR, 0.0, 1.0)


func _off() -> float:
	var off := absf(fposmod(_angle, NUMBERS) - _notches[_found])
	return minf(off, NUMBERS - off)


## Turns itself. For the easy setting, and for tests.
func help(delta: float) -> void:
	if _found < _notches.size():
		var way := fposmod(_notches[_found] - _angle + NUMBERS * 0.5, NUMBERS) - NUMBERS * 0.5
		_angle += clampf(way, -30.0 * delta, 30.0 * delta)


func _process(delta: float) -> void:
	if _found >= _notches.size():
		return
	var keys := Input.get_axis("move_left", "move_right") * 16.0 * delta
	_angle += _spin + keys
	var still := absf(_spin + keys) < 0.25
	_spin = 0.0
	if _easy:
		help(delta)
		still = true
	var tick := floori(_angle)
	if tick != _last_tick:
		_last_tick = tick
		Sound.play(&"ui_hover", -9.0 + warmth() * 8.0)
	if _off() < ON_IT and still:
		_rested += delta
		if _rested >= REST:
			_rested = 0.0
			_found += 1
			Sound.play(&"bolt", 2.0)
			if _found >= _notches.size():
				solved.emit()
	else:
		_rested = 0.0
	_picture.queue_redraw()


func _draw_dial() -> void:
	var view := _picture.size
	var middle := Vector2(view.x * 0.5, view.y * 0.5)
	var radius := minf(view.y * 0.2, 190.0)
	var numbers: Font = preload("res://assets/fonts/readout.ttf")
	var amber := Color("ffb04a")
	_picture.draw_circle(middle, radius * 1.32, Color(0.02, 0.02, 0.022, 0.86), true, -1.0, true)
	_picture.draw_arc(middle, radius * 1.32, 0, TAU, 96, Color(0.35, 0.33, 0.3), 3.0, true)
	# The dial, seen straight on, turns under a fixed mark at the top.
	_picture.draw_circle(middle, radius, Color(0.10, 0.10, 0.105), true, -1.0, true)
	for i in 50:
		var spot := i * 2
		var at := TAU * (spot - _angle) / NUMBERS - PI / 2.0
		var out := Vector2.from_angle(at)
		var big := spot % 10 == 0
		_picture.draw_line(middle + out * radius * (0.86 if big else 0.92), middle + out * radius * 0.98, Color(0.85, 0.82, 0.75), 3.0 if big else 1.5, true)
		if big:
			var text := str(spot)
			var wide := numbers.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
			_picture.draw_string(numbers, middle + out * radius * 0.72 + Vector2(-wide.x * 0.5, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.82, 0.75))
	_picture.draw_circle(middle, radius * 0.46, Color(0.17, 0.165, 0.16), true, -1.0, true)
	_picture.draw_arc(middle, radius * 0.46, 0, TAU, 64, Color(0.4, 0.38, 0.35), 2.0, true)
	_picture.draw_colored_polygon([middle + Vector2(0, -radius * 1.0), middle + Vector2(-9, -radius * 1.14), middle + Vector2(9, -radius * 1.14)], amber)
	# What the hand feels: an arc along the outside that trembles on a notch.
	var felt := warmth()
	if _found < _notches.size() and _off() < ON_IT:
		felt = 1.0 - randf() * 0.07
	var from := deg_to_rad(150.0)
	_picture.draw_arc(middle, radius * 1.2, from, from + deg_to_rad(240.0), 64, Color(0.2, 0.2, 0.2), 8.0, true)
	_picture.draw_arc(middle, radius * 1.2, from, from + deg_to_rad(240.0) * felt, 64, amber.lerp(Color("ff3a22"), felt), 8.0, true)
	for i in _notches.size():
		var at := middle + Vector2((i - (_notches.size() - 1) * 0.5) * 26.0, 0)
		_picture.draw_circle(at, 7.0, Color("8dff4a") if i < _found else Color(0.3, 0.3, 0.3), true, -1.0, true)
	var words: Font = preload("res://assets/fonts/menu.ttf")
	var line := "Turn the dial with the mouse. Stop where it trembles"
	var width := words.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_picture.draw_string(words, middle + Vector2(-width * 0.5, radius * 1.32 + 34), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.88, 0.82))
