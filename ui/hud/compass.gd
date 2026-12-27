extends HudDraw
## A strip along the top: which way you look, and where the van and your crew
## are. North is the back yard of every site.

const SHOWS := 130.0
const HALF := 190.0

@export var heist: Node


func _draw() -> void:
	var player := me()
	if player == null or heist.in_hideout():
		return
	var middle := Vector2(size.x / 2.0, 20.0)
	var yaw := rad_to_deg(player.camera.global_rotation.y)
	draw_line(middle + Vector2(-HALF, 14), middle + Vector2(HALF, 14), Color(BONE, 0.22), 1.0)
	for step in range(0, 360, 15):
		var x := _place(step, yaw)
		if is_nan(x):
			continue
		var fade := 1.0 - pow(absf(x) / HALF, 3.0)
		if step % 90 == 0:
			_middle(["N", "E", "S", "W"][step / 90], middle + Vector2(x, -7), 15, Color(BONE, fade))
		else:
			draw_line(middle + Vector2(x, 8 if step % 45 else 4), middle + Vector2(x, 14), Color(BONE, 0.55 * fade), 1.0)
	draw_colored_polygon(PackedVector2Array([middle + Vector2(-4, 21), middle + Vector2(4, 21), middle + Vector2(0, 15)]), AMBER)
	_spot(player, heist.escape_zone.global_position, "VAN", ACID, middle, yaw)
	for mate: Node3D in heist.players.get_children():
		if mate != player and not mate.is_queued_for_deletion():
			_spot(player, mate.global_position, "P%d" % (mate.slot + 1), RED if mate.is_down() or mate.is_arrested() else mate.role().color, middle, yaw)


## Something with a place. What is behind you waits at the end of the strip.
func _spot(player: Node3D, where: Vector3, title: String, color: Color, middle: Vector2, yaw: float) -> void:
	var way := where - player.global_position
	var bearing := rad_to_deg(atan2(way.x, -way.z))
	var x := clampf(wrapf(bearing + yaw, -180.0, 180.0) / (SHOWS / 2.0), -1.0, 1.0) * HALF
	var at := middle + Vector2(x, 14)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)]), color)
	_middle("%s %d" % [title, roundi(way.length())], at + Vector2(0, 5), 11, color)


func _place(bearing: float, yaw: float) -> float:
	var off := wrapf(bearing + yaw, -180.0, 180.0)
	return NAN if absf(off) > SHOWS / 2.0 else off / (SHOWS / 2.0) * HALF


func _middle(text: String, at: Vector2, big: int, color: Color) -> void:
	words(text, at - Vector2(MENU.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x / 2.0, 0), big, color)
