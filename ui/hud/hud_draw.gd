class_name HudDraw
extends Control
## What the drawn parts of the HUD share: fonts, colors, plates and bars.

const BONE := Color("ede8db")
const DIM := Color("9a9c98")
const AMBER := Color("ffb04a")
const ACID := Color("7dff3c")
const RED := Color("ff4a30")
const PLATE := Color(0.03, 0.036, 0.042, 0.78)
const POSTER := preload("res://assets/fonts/ozmo_poster.ttf")
const READOUT := preload("res://assets/fonts/readout.ttf")
const MENU := preload("res://assets/fonts/menu_bold.ttf")


const NOISE := "0123456789<>/#=+"

## Set for the panels in the lens, which says itself when they are drawn again.
var by_lens := false
## Name -> [text, when it changed].
var _streams := {}


func _process(_delta: float) -> void:
	if not by_lens:
		queue_redraw()


## False when the player wants a flat and quiet display.
static func floating() -> bool:
	return Settings.get_value("hud_float")


## Text that writes itself again whenever it changes, as if it is being sent.
func stream(id: Variant, text: String) -> String:
	if not floating():
		return text
	var now := Time.get_ticks_msec()
	if id not in _streams or _streams[id][0] != text:
		_streams[id] = [text, now]
	var shown: int = (now - _streams[id][1]) / 16
	if shown >= text.length():
		return text
	return text.left(shown) + NOISE[randi() % NOISE.length()]


## Slants what is drawn next, as if it hangs in front of you at an angle.
## `pivot` is the x that stays where it is.
func tilt(pivot: float, slope: float) -> void:
	slope = slope if floating() else 0.0
	draw_set_transform_matrix(Transform2D(Vector2(1.0, slope), Vector2.DOWN, Vector2(0.0, -pivot * slope)))


func no_tilt() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)


func me() -> Node3D:
	return get_tree().get_first_node_in_group("local_player")


## Text with a dark edge. `at` is its top left, or top right with `right`.
func words(text: String, at: Vector2, size: int, color := BONE, font: Font = MENU, right := false) -> float:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var base := at + Vector2(-width if right else 0.0, font.get_ascent(size))
	draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.02, 0.024, 0.028, 0.7 * color.a))
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return width


## The back of a panel: dark at the outer side, gone at the inner side, with a
## thin line on top. "Dark boxes behind game text" makes it solid.
func plate(box: Rect2, edge := AMBER, mirrored := false) -> void:
	var solid: bool = Settings.get_value("hud_background")
	var near := Color(PLATE, 0.88 if solid else 0.5)
	var far := near if solid else Color(PLATE, 0.0)
	var a := box.position
	var b := box.end
	if mirrored:
		var swap := near
		near = far
		far = swap
	draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([near, far, far, near]))
	var out := b.x if mirrored else a.x
	var inward := -1.0 if mirrored else 1.0
	draw_line(Vector2(out, a.y), Vector2(out + inward * box.size.x * 0.72, a.y), Color(edge, 0.4), 1.0)
	draw_line(Vector2(out, a.y), Vector2(out + inward * 34.0, a.y), edge, 2.0)
	draw_line(Vector2(out, a.y), Vector2(out, a.y + 12.0), edge, 2.0)
	draw_line(Vector2(out, b.y), Vector2(out + inward * 10.0, b.y), Color(edge, 0.6), 1.0)


## A bar cut into slanted pieces, so you can count what is left.
func blocks(box: Rect2, part: float, color: Color, count := 10) -> void:
	var wide := (box.size.x + 2.0) / count
	var lean := Vector2(minf(box.size.y * 0.45, wide * 0.5), 0.0)
	var down := Vector2(0.0, box.size.y)
	for i in count:
		var from := box.position + Vector2(i * wide, 0.0)
		var fill := clampf(part * count - i, 0.0, 1.0)
		if fill < 1.0:
			var all := Vector2(wide - 2.0, 0.0)
			draw_colored_polygon(PackedVector2Array([from + lean, from + lean + all, from + all + down, from + down]), Color(0.75, 0.72, 0.66, 0.16))
		if fill > 0.02:
			var some := Vector2((wide - 2.0) * fill, 0.0)
			draw_colored_polygon(PackedVector2Array([from + lean, from + lean + some, from + some + down, from + down]), color)


func key_cap(key: String, at: Vector2, size := 13, color := AMBER) -> float:
	var width := MENU.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 10.0
	draw_rect(Rect2(at, Vector2(width, size + 6.0)), Color(0.02, 0.024, 0.028, 0.6))
	draw_rect(Rect2(at, Vector2(width, size + 6.0)), Color(color, 0.8), false, 1.0)
	draw_string(MENU, at + Vector2(5.0, size + 1.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return width
