extends Node3D
## The look test: walk around in the new style. Nothing here is the real heist.

const HELP := "WASD move   Shift run   Ctrl crouch   E use   F punch   V first person   Esc mouse   O settings"
const SPEEDS := {"walk": 1.9, "run": 6.4, "crouch": 1.2, "carry": 1.3}

@export var use_range := 2.2

var bots: Array[Dictionary] = []
var carried: RigidBody3D
var first_person := false

var _yaw := 0.0
var _pitch := -0.08
var _door_open := 0.0
var _shutter := 0.0
var _shutter_open := false
var _lights_on := true
var _lights_timer := 0.0
var _busy := 0.0
var _walked := {}
var _door_was := 0.0

@onready var walker: CharacterBody3D = $Walker
@onready var rig: CharacterRig = $Walker/Rig
@onready var arm: SpringArm3D = $Arm
@onready var camera: Camera3D = $Arm/Camera
@onready var prompt: Label = $UI/Prompt
@onready var inside_lights: Node3D = $Inside/Lights


func _ready() -> void:
	$UI/Help.text = HELP
	Sound.music({"base": 0.8, "tense": 0.35})
	Sound.loop_everywhere(&"rain_loop", self).play()
	Sound.loop(&"hum_loop", $Inside/Lights).play()
	var settings: Control = load("res://ui/menus/settings_screen.tscn").instantiate()
	settings.name = "Settings"
	$UI.add_child(settings)
	settings.visibility_changed.connect(func() -> void:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if settings.visible else Input.MOUSE_MODE_CAPTURED)
	arm.add_excluded_object(walker.get_rid())
	for bot: CharacterBody3D in get_tree().get_nodes_in_group("look_bots"):
		bots.append({"body": bot, "rig": bot.get_node("Rig"), "path": bot.get_node("Path").get_children().map(
				func(p: Node3D) -> Vector3: return p.global_position), "next": 0, "wait": randf() * 2.0, "down": 0.0})
	var broken: CharacterRig = $Inside/BrokenAndroid
	broken.player.play(&"Sitting_Idle", 0.0)
	broken.player.seek(0.4, true)
	broken.player.pause()
	var dead_eye: Material = load("res://assets/surfaces/dark_glass.tres")
	var broken_mesh: MeshInstance3D = broken.skeleton.find_children("*", "MeshInstance3D", true, false)[0]
	for i in broken_mesh.mesh.get_surface_count():
		if broken_mesh.mesh.surface_get_name(i) in ["eye", "badge"]:
			broken_mesh.set_surface_override_material(i, dead_eye)
	var friend: CharacterRig = $Friend/Rig
	friend.player.play(&"Idle_FoldArms")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if $UI/Settings.visible:
		if event.is_action_pressed("pause"):
			$UI/Settings.hide()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_O:
		$UI/Settings.show()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var speed: float = 0.0025 * Settings.get_value("mouse_sensitivity") / 100.0
		_yaw -= event.screen_relative.x * speed
		_pitch = clampf(_pitch - event.screen_relative.y * speed * (-1.0 if Settings.get_value("invert_y") else 1.0), -1.3, 1.2)
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
				else Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V:
		first_person = not first_person
	elif event.is_action_pressed("interact"):
		use()
	elif event.is_action_pressed("gear"):
		punch()


func _physics_process(delta: float) -> void:
	_busy = maxf(_busy - delta, 0.0)
	if not $UI/Settings.visible:
		_walk(delta)
	for bot in bots:
		_think(bot, delta)
		_step_sounds(bot.body, &"guard_step", 0.8, delta)
	_step_sounds(walker, &"step", 1.5 if walker.velocity.length() > 3.0 else 0.8, delta)
	_animate_things(delta)
	var target := nearest()
	prompt.text = "E: " + target.get_meta("use") if target else "E: Put it down" if carried else ""


func _step_sounds(body: CharacterBody3D, id: StringName, stride: float, delta: float) -> void:
	_walked[body] = _walked.get(body, 0.0) + Vector2(body.velocity.x, body.velocity.z).length() * delta
	if _walked[body] > stride:
		_walked[body] = 0.0
		Sound.play_at(id, body.position)


func _walk(delta: float) -> void:
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var crouching := Input.is_action_pressed("crouch")
	var pace: float = SPEEDS.carry if carried else SPEEDS.crouch if crouching \
			else SPEEDS.run if Input.is_action_pressed("sprint") else SPEEDS.walk
	var way := Basis(Vector3.UP, _yaw) * Vector3(stick.x, 0, stick.y)
	var goal := way * pace if _busy <= 0.0 else Vector3.ZERO
	walker.velocity.x = move_toward(walker.velocity.x, goal.x, 18.0 * delta)
	walker.velocity.z = move_toward(walker.velocity.z, goal.z, 18.0 * delta)
	walker.velocity.y = 0.0 if walker.is_on_floor() else walker.velocity.y - 9.8 * delta
	walker.move_and_slide()
	var flat := Vector2(walker.velocity.x, walker.velocity.z)
	if first_person:
		walker.rotation.y = _yaw
	elif flat.length() > 0.3:
		walker.rotation.y = lerp_angle(walker.rotation.y, atan2(-flat.x, -flat.y), 1.0 - exp(-11.0 * delta))
	rig.move(flat.length(), crouching, carried != null)
	if carried:
		carried.global_transform = walker.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.12, -0.46))
	rig.visible = not first_person
	var eyes := Vector3(0, 1.05 if crouching else 1.68, 0) if first_person else Vector3(0, 1.1 if crouching else 1.55, 0)
	arm.position = arm.position.lerp(walker.position + eyes, 1.0 - exp(-(40.0 if first_person else 14.0) * delta))
	arm.rotation = Vector3(_pitch, _yaw, 0)
	arm.spring_length = lerpf(arm.spring_length, 0.0 if first_person else 2.7, 1.0 - exp(-10.0 * delta))
	camera.position.x = 0.0 if first_person else 0.42
	camera.fov = 78.0 if first_person else 62.0


## The closest thing in front of the walker that can be used.
func nearest() -> Node3D:
	if carried:
		return null
	var best: Node3D
	var closest := use_range
	for thing: Node3D in get_tree().get_nodes_in_group("look_use"):
		var gap := Vector2(thing.global_position.x - walker.position.x, thing.global_position.z - walker.position.z)
		if gap.length() < closest:
			closest = gap.length()
			best = thing
	return best


func use() -> void:
	if _busy > 0.0:
		return
	if carried:
		carried.freeze = false
		Sound.play_at(&"bag_drop", carried.position)
		carried.collision_layer = 1
		carried = null
		return
	var thing := nearest()
	if thing == null:
		return
	var gap := thing.global_position - walker.position
	walker.rotation.y = atan2(-gap.x, -gap.z)
	match thing.get_meta("does"):
		"carry":
			_busy = 0.7
			rig.play_once(&"PickUp_Table", 1.3)
			await get_tree().create_timer(0.35).timeout
			carried = thing
			Sound.play_at(&"bag_up", thing.position)
			carried.freeze = true
			carried.collision_layer = 0
		"lights":
			_busy = 0.9
			rig.play_once(&"Interact", 2.0)
			await get_tree().create_timer(0.4).timeout
			_lights_on = not _lights_on
			Sound.play(&"ui_click", 6.0)
			_lights_timer = 0.6
		"shutter":
			_busy = 2.6
			rig.play_once(&"Fixing_Kneeling", 1.6)
			await get_tree().create_timer(2.5).timeout
			rig.stop_action()
			_shutter_open = not _shutter_open
			Sound.play_at(&"shutter", thing.global_position)


func punch() -> void:
	if _busy > 0.0 or carried:
		return
	_busy = 0.7
	rig.play_once(&"Punch_Cross", 1.5)
	await get_tree().create_timer(0.3).timeout
	for bot in bots:
		if bot.down <= 0.0 and bot.body.position.distance_to(walker.position) < 1.7:
			bot.down = 7.0
			Sound.play_at(&"punch", bot.body.position)
			Sound.play_at(&"body_fall", bot.body.position)
			bot.body.rotation.y = atan2(-(walker.position.x - bot.body.position.x), -(walker.position.z - bot.body.position.z))
			bot.rig.play_once(&"Death01", 1.2, true)
			bot.body.get_node("Eye").hide()


## Androids walk their round, stop to look, and get back up when knocked down.
func _think(bot: Dictionary, delta: float) -> void:
	var body: CharacterBody3D = bot.body
	if bot.down > 0.0:
		bot.down -= delta
		if bot.down <= 0.0:
			bot.rig.stop_action()
			bot.rig.play_once(&"LayToIdle", 0.9)
			bot.wait = 2.4
			body.get_node("Eye").show()
		return
	bot.wait -= delta
	var goal: Vector3 = bot.path[bot.next]
	var gap := Vector3(goal.x - body.position.x, 0, goal.z - body.position.z)
	if bot.wait > 0.0:
		bot.rig.move(0.0)
		body.get_node("Eye").rotation.y = sin(bot.wait * 2.0) * 0.7
		return
	body.get_node("Eye").rotation.y = move_toward(body.get_node("Eye").rotation.y, 0.0, delta)
	if gap.length() < 0.2:
		bot.next = (bot.next + 1) % bot.path.size()
		bot.wait = 3.1
		return
	var turn := atan2(-gap.x, -gap.z)
	body.rotation.y = lerp_angle(body.rotation.y, turn, 1.0 - exp(-4.0 * delta))
	body.velocity = -body.global_basis.z * 1.15 * maxf(cos(angle_difference(body.rotation.y, turn)), 0.0)
	body.move_and_slide()
	bot.rig.move(body.velocity.length())


func _animate_things(delta: float) -> void:
	var near := walker.position.distance_to(Vector3(0, 0, 0)) < 3.0
	for bot in bots:
		near = near or bot.body.position.distance_to(Vector3.ZERO) < 2.2
	_door_open = move_toward(_door_open, 1.0 if near else 0.0, delta * 2.2)
	if _door_was == 0.0 and _door_open > 0.0:
		Sound.play_at(&"slide", Vector3(0, 1.4, 0))
	_door_was = _door_open
	var slide := smoothstep(0.0, 1.0, _door_open) * 0.88
	$Front/DoorLeft.position.x = -0.46 - slide
	$Front/DoorRight.position.x = 0.46 + slide
	_shutter = move_toward(_shutter, 1.0 if _shutter_open else 0.0, delta * 0.5)
	$Inside/Shutter.position.y = 1.35 + smoothstep(0.0, 1.0, _shutter) * 2.1
	$Inside/Fan.rotation.y += delta * 5.0
	$Inside/Fan2.rotation.y -= delta * 3.6
	# Tubes stutter for a moment when switched on.
	_lights_timer = maxf(_lights_timer - delta, 0.0)
	inside_lights.visible = _lights_on and (_lights_timer <= 0.0 or randf() > 0.45)
	# One tired letter in the sign, and a buzzing street lamp.
	$Front/SignBad.modulate.a = 1.0
	$Front/SignBad.visible = Settings.get_value("reduce_flashing") or fmod(Time.get_ticks_msec() / 1000.0, 5.3) > 0.5 or randf() > 0.5
