extends Node
## The Hacker inside the building's network. Plugged into a socket, they leave
## their body standing there and look out of the cameras, one after another.
## Whatever a camera can see and has a lock or a radio can be opened, switched
## off or fooled from there. The player's own machine shows it all; the host
## checks and does it.

const RANGE := 20.0
const AIM := 11.0
const TURN := 62.0
const TILT := 34.0
const LEASH := 2.8

## The socket in use, or null. Only on this player's own machine.
var socket: Node3D
## What the view is pointed at, and how far along it is, 0 to 1.
var target: Node3D
var progress := 0.0

var _eye: Camera3D
var _which := 0
var _turn := Vector2.ZERO
var _screen: CanvasLayer
var _frames: Control
var _title: Label
var _hint: Label
var _just_in := false

@onready var player: CharacterBody3D = get_parent()


func _ready() -> void:
	set_process(false)
	set_process_unhandled_input(false)


func is_in() -> bool:
	return socket != null


## On this player's own machine.
func start(where: Node3D) -> void:
	if _cameras().is_empty():
		player.arms.show_grab(&"use")
		return
	socket = where
	_just_in = true
	_eye = Camera3D.new()
	_eye.fov = 74.0
	_eye.near = 0.06
	_eye.top_level = true
	player.add_child(_eye)
	_build_screen()
	_which = 0
	_show_camera()
	_eye.make_current()
	Sound.play(&"power_up")
	set_process(true)
	set_process_unhandled_input(true)


func stop() -> void:
	if socket == null:
		return
	socket = null
	target = null
	progress = 0.0
	set_process(false)
	set_process_unhandled_input(false)
	player.camera.make_current()
	_eye.queue_free()
	_screen.queue_free()
	Sound.play(&"power_down")


func _cameras() -> Array[Node]:
	return player.heist.here(&"cameras").filter(func(c: Node) -> bool: return not c.broken)


func _show_camera() -> void:
	var all := _cameras()
	if all.is_empty():
		stop()
		return
	_which = wrapi(_which, 0, all.size())
	var camera: Node3D = all[_which]
	_turn = Vector2(0.0, -18.0)
	_eye.global_transform = Transform3D(camera.global_basis.orthonormalized(), camera.head.global_position)
	_title.text = "CAM %02d/%02d   %s" % [_which + 1, all.size(), _spaced(camera.name)]
	Sound.play(&"radio_beep")


static func _spaced(text: String) -> String:
	return text.to_snake_case().replace("_", " ").to_upper()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn.x = clampf(_turn.x - event.screen_relative.x * 0.06, -TURN, TURN)
		_turn.y = clampf(_turn.y - event.screen_relative.y * 0.06, -TILT - 25.0, TILT)


func _process(delta: float) -> void:
	if socket == null or not player.can_act() or player.global_position.distance_to(socket.global_position) > LEASH \
			or not is_instance_valid(_eye):
		stop()
		return
	if _just_in:
		_just_in = Input.is_action_pressed("interact")
	elif player.has_control():
		if Input.is_action_just_pressed("crouch") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("drop"):
			stop()
			return
		if Input.is_action_just_pressed("move_right"):
			_which += 1
			_show_camera()
		elif Input.is_action_just_pressed("move_left"):
			_which -= 1
			_show_camera()
	if socket == null:
		return
	var all := _cameras()
	if all.is_empty():
		stop()
		return
	var camera: Node3D = all[wrapi(_which, 0, all.size())]
	_eye.global_basis = camera.global_basis.orthonormalized() * Basis.from_euler(Vector3(deg_to_rad(_turn.y), deg_to_rad(_turn.x), 0))
	_eye.global_position = camera.head.global_position - _eye.global_basis.z * 0.24
	_look(delta, camera)
	_frames.queue_redraw()


## Everything a camera can reach: [thing, info].
func devices(camera: Node3D) -> Array:
	var found := []
	for thing: Node3D in _wired():
		if thing == camera:
			continue
		var info: Dictionary = thing.net_info()
		if info and _sees(camera, thing, info.at):
			found.append([thing, info])
	return found


func _wired() -> Array[Node]:
	var heist: Node = player.heist
	var all: Array[Node] = heist.here(&"heist_extras") + heist.here(&"cameras") + heist.here(&"guards")
	all.append_array([heist.safe, heist.shutter, heist.gun_cabinet])
	return all.filter(func(n: Node) -> bool: return n != null and n.has_method("net_info") and n.is_visible_in_tree())


func _sees(camera: Node3D, thing: Node3D, at: Vector3) -> bool:
	var from: Vector3 = camera.head.global_position
	if from.distance_to(at) > RANGE:
		return false
	var query := PhysicsRayQueryParameters3D.create(from, at, 1)
	var skip: Array[RID] = [camera.get_rid()]
	if thing is CollisionObject3D:
		skip.append(thing.get_rid())
	query.exclude = skip
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _look(delta: float, camera: Node3D) -> void:
	var best: Node3D = null
	var closest := deg_to_rad(AIM)
	var wanted := {}
	for pair: Array in devices(camera):
		var angle := (-_eye.global_basis.z).angle_to(pair[1].at - _eye.global_position)
		if angle < closest:
			best = pair[0]
			closest = angle
			wanted = pair[1]
	if best != target:
		target = best
		progress = 0.0
	var busy: bool = target != null and not _just_in and player.has_control() and Input.is_action_pressed("interact")
	if busy and progress < 1.0:
		progress += delta / maxf(wanted.time * player.role().type_time, 0.1)
		if progress >= 1.0:
			_request_use.rpc_id(1, target.get_path(), camera.get_path())
			_just_in = true
			progress = 0.0
	elif not busy:
		progress = 0.0
	_hint.text = Settings.with_keys("{interact} hold: %s\n" % wanted.does if target else "\n") \
			+ Settings.with_keys("{move_left} {move_right} next camera     {crouch} unplug")


## Works on the host. Everything the player's machine claims is checked again.
@rpc("authority", "call_local", "reliable")
func _request_use(what: NodePath, through: NodePath) -> void:
	if not multiplayer.is_server():
		return
	var thing := get_node_or_null(what) as Node3D
	var camera := get_node_or_null(through) as Node3D
	if thing == null or camera == null or player.role_id() != &"hacker" or not player.can_act() \
			or thing not in _wired() or camera not in _cameras() \
			or not player.heist.here(&"net_sockets").any(func(s: Node3D) -> bool:
				return s.global_position.distance_to(player.global_position) < LEASH + 1.0):
		return
	var info: Dictionary = thing.net_info()
	if info and _sees(camera, thing, info.at):
		thing.net_use(player, camera)
		player.heist.tally(player, "hacks")


# --- The screen ---

func _build_screen() -> void:
	_screen = CanvasLayer.new()
	_screen.layer = 0
	add_child(_screen)
	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = preload("res://art/shaders/feed.gdshader")
	look.set_shader_parameter("calm", Settings.get_value("reduce_flashing"))
	tint.material = look
	_screen.add_child(tint)
	_frames = Control.new()
	_frames.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frames.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frames.draw.connect(_draw_frames)
	_screen.add_child(_frames)
	var font: Font = preload("res://assets/fonts/readout.ttf")
	_title = Label.new()
	_title.add_theme_font_override("font", font)
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color("8dff4a"))
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.position.y = 64.0
	_screen.add_child(_title)
	_hint = Label.new()
	_hint.add_theme_font_override("font", font)
	_hint.add_theme_font_size_override("font_size", 20)
	_hint.add_theme_color_override("font_color", Color("d8ffc0"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_bottom = -150.0
	_screen.add_child(_hint)


func _draw_frames() -> void:
	var all := _cameras()
	if socket == null or all.is_empty():
		return
	var font: Font = preload("res://assets/fonts/readout.ttf")
	for pair: Array in devices(all[wrapi(_which, 0, all.size())]):
		var at: Vector3 = pair[1].at
		if _eye.is_position_behind(at):
			continue
		var point := _eye.unproject_position(at)
		var chosen: bool = pair[0] == target
		var color := Color("ffb04a") if chosen else Color(0.55, 1.0, 0.3, 0.75)
		var half := clampf(260.0 / _eye.global_position.distance_to(at), 16.0, 64.0)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var tip := point + corner * half
			_frames.draw_line(tip, tip - Vector2(corner.x * half * 0.45, 0), color, 2.0, true)
			_frames.draw_line(tip, tip - Vector2(0, corner.y * half * 0.45), color, 2.0, true)
		_frames.draw_string(font, point + Vector2(-half, -half - 8.0), pair[1].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, color)
		if chosen and progress > 0.0:
			_frames.draw_arc(point, half * 0.62, -PI / 2.0, -PI / 2.0 + TAU * progress, 40, color, 5.0, true)
