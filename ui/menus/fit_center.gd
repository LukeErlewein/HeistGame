extends CenterContainer
## Shrinks what is in it when it would not fit in the window, so a large text
## size can never push a button out of reach.

## The part of the screen it may use, taken from the anchors in the scene.
var _area := Rect2()


func _ready() -> void:
	_area = Rect2(anchor_left, anchor_top, anchor_right - anchor_left, anchor_bottom - anchor_top)
	set_anchors_preset(PRESET_TOP_LEFT)
	get_viewport().size_changed.connect(_fit)
	minimum_size_changed.connect(_fit)
	get_parent_control().resized.connect(_fit)
	_fit()


func _fit() -> void:
	var room := get_parent_control().size * _area.size
	var needed := get_combined_minimum_size() + Vector2(16, 16)
	var shrink := minf(1.0, minf(room.x / needed.x, room.y / needed.y))
	scale = Vector2.ONE * shrink
	position = get_parent_control().size * _area.position
	size = room / shrink
