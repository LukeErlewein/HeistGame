extends HudDraw
## What your role can sense through walls: guards for the Ghost, machines for
## the Hacker, loot for the Safecracker. Drawn as marks, so it works in the dark
## and without telling colors apart.

const APPRAISE_RANGE := 60.0

@export var heist: Node


func _draw() -> void:
	var player := me()
	if player == null or heist.in_hideout() or not player.can_act():
		return
	var role: Role = player.role()
	if role.sees_guards > 0.0:
		_mark_all(player, heist.here(&"guards"), role.sees_guards, _guard)
	if role.sees_devices > 0.0:
		_mark_all(player, heist.here(&"cameras") + heist.here(&"lasers") + [heist.security_panel], role.sees_devices, _device)
	if role.sees_loot > 0.0:
		var far := APPRAISE_RANGE if player.vitals.using(Role.Power.APPRAISE) else role.sees_loot
		_mark_all(player, get_tree().get_nodes_in_group("loot_bags").filter(func(l: Node) -> bool: return l.carrier_id == 0)
				+ heist.here(&"loot_cases").filter(func(c: Node) -> bool: return not c.open)
				+ heist.here(&"deposit_boxes").filter(func(b: Node) -> bool: return not b.open)
				+ ([] if heist.safe.open else [heist.safe]), far, _loot)


func _mark_all(player: Node3D, things: Array, far: float, how: Callable) -> void:
	var eye: Camera3D = player.camera
	for thing: Node3D in things:
		if thing == null or not thing.is_visible_in_tree():
			continue
		var at := thing.global_position + Vector3.UP * 1.1
		var distance := at.distance_to(eye.global_position)
		if distance > far or eye.is_position_behind(at):
			continue
		var fade := clampf(1.3 - distance / far, 0.25, 0.9)
		how.call(thing, eye.unproject_position(at) * size / get_viewport_rect().size, fade, clampf(12.0 / maxf(distance, 1.0), 0.5, 1.6))


func _guard(guard: Node3D, at: Vector2, fade: float, big: float) -> void:
	if guard.is_down():
		return
	var color := Color(Settings.warning_color(1.0) if guard.state == guard.State.CHASE else BONE, fade)
	var r := 11.0 * big
	draw_polyline([at + Vector2(0, -r), at + Vector2(r * 0.7, 0), at + Vector2(0, r), at + Vector2(-r * 0.7, 0), at + Vector2(0, -r)], color, 2.0)
	draw_circle(at, 2.0, color)


func _device(_thing: Node3D, at: Vector2, fade: float, big: float) -> void:
	var r := 8.0 * big
	var color := Color(ACID, fade)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		draw_line(at + corner * r, at + corner * r - Vector2(corner.x * r * 0.7, 0), color, 2.0)
		draw_line(at + corner * r, at + corner * r - Vector2(0, corner.y * r * 0.7), color, 2.0)


func _loot(_thing: Node3D, at: Vector2, fade: float, big: float) -> void:
	words("$", at - Vector2(6, 12) * big, roundi(20 * big), Color(AMBER, fade), READOUT)
