extends HudDraw
## Four ticks that spread as far as your shots do, a dot, hit marks, and
## arcs that show where you are being hit from.

const HIT_TIME := 0.18

var _player: Node3D
var _hit := 0.0
var _broke := false
var _gap := 6.0
## [where from, seconds left]
var _hurts: Array[Array] = []


func _process(delta: float) -> void:
	super(delta)
	var player := me()
	if player != _player:
		_player = player
		if player:
			player.arms.hit.connect(func(broke: bool) -> void:
				_hit = HIT_TIME * (2.0 if broke else 1.0)
				_broke = broke)
			player.vitals.hurt_from.connect(func(where: Vector3) -> void: _hurts.append([where, 1.6]))
	_hit -= delta
	for hurt in _hurts:
		hurt[1] -= delta
	_hurts = _hurts.filter(func(h: Array) -> bool: return h[1] > 0.0)
	if player:
		var held: Weapon = player.arms.weapon()
		var wanted := 6.0
		if held and held.reach == 0.0:
			var angle := deg_to_rad(player.arms.spread_now() + player.arms.bloom)
			wanted = 4.0 + tan(angle) / tan(deg_to_rad(player.camera.fov) / 2.0) * size.y / 2.0
		_gap = lerpf(_gap, minf(wanted, 90.0), 1.0 - exp(-18.0 * delta))


func _draw() -> void:
	if _player == null:
		return
	var middle := size / 2.0
	var setting: int = Settings.get_value("crosshair")
	var big := 2.0 if setting == Settings.Aim.LARGE else 1.0
	var held: Weapon = _player.arms.weapon()
	if setting != Settings.Aim.OFF and not _player.arms.aiming and _player.can_act():
		if held and held.reach == 0.0 and not held.is_shield:
			for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var from := middle + side * _gap
				draw_line(from, from + side * 7.0 * big, Color(0.02, 0.024, 0.028, 0.8), 4.0 * big)
				draw_line(from, from + side * 7.0 * big, BONE, 2.0 * big)
		draw_circle(middle, 3.0 * big, Color(0.02, 0.024, 0.028, 0.8))
		draw_circle(middle, 1.7 * big, AMBER)
	if _hit > 0.0:
		var color := Settings.warning_color(1.0) if _broke else Color.WHITE
		var from := 8.0 + (6.0 if _broke else 0.0)
		for turn in 4:
			var side := Vector2.from_angle(PI / 4.0 + turn * PI / 2.0)
			draw_line(middle + side * from, middle + side * (from + 9.0), Color(0.02, 0.024, 0.028, 0.7), 4.0)
			draw_line(middle + side * from, middle + side * (from + 9.0), color, 2.0)
	for hurt in _hurts:
		var offset: Vector3 = _player.head.global_transform.affine_inverse() * hurt[0]
		var angle := Vector2(offset.x, offset.z).angle()
		draw_arc(middle, 120.0, angle - 0.35, angle + 0.35, 16, Color(RED, minf(hurt[1], 1.0) * 0.85), 7.0)
