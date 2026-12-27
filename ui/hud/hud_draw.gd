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


func _process(_delta: float) -> void:
	queue_redraw()


func me() -> Node3D:
	return get_tree().get_first_node_in_group("local_player")


## Text with a dark edge. `at` is its top left, or top right with `right`.
func words(text: String, at: Vector2, size: int, color := BONE, font: Font = MENU, right := false) -> float:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var base := at + Vector2(-width if right else 0.0, font.get_ascent(size))
	draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0.02, 0.024, 0.028, 0.9 * color.a))
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return width


## A dark plate with one cut corner and a colored edge.
func plate(box: Rect2, edge := AMBER, mirrored := false) -> void:
	var cut := 12.0
	var a := box.position
	var b := box.end
	var points := PackedVector2Array([a, Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), b, Vector2(a.x, b.y)])
	if mirrored:
		points = PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x, a.y), b, Vector2(a.x, b.y), Vector2(a.x, a.y + cut)])
	draw_colored_polygon(points, PLATE)
	draw_rect(Rect2(Vector2(b.x - 3.0 if mirrored else a.x, a.y), Vector2(3.0, box.size.y)), edge)


## A bar cut into blocks, so you can count what is left.
func blocks(box: Rect2, part: float, color: Color, count := 10) -> void:
	var wide := (box.size.x + 2.0) / count
	for i in count:
		var cell := Rect2(box.position + Vector2(i * wide, 0), Vector2(wide - 2.0, box.size.y))
		draw_rect(cell, Color(0.2, 0.22, 0.24, 0.75))
		var fill := clampf(part * count - i, 0.0, 1.0)
		if fill > 0.0:
			draw_rect(Rect2(cell.position, Vector2(cell.size.x * fill, cell.size.y)), color)


func key_cap(key: String, at: Vector2, size := 13, color := AMBER) -> float:
	var width := MENU.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 10.0
	draw_rect(Rect2(at, Vector2(width, size + 6.0)), Color(0.02, 0.024, 0.028, 0.9))
	draw_rect(Rect2(at, Vector2(width, size + 6.0)), color, false, 1.0)
	draw_string(MENU, at + Vector2(5.0, size + 1.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return width
