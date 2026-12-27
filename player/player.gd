extends CharacterBody3D
## First-person player. Each machine controls its own player and sends the
## result to everyone else. Other people's players just glide to what arrives.

const COLORS: Array[Color] = [
	Color("ff8c1f"), Color("6dff2e"), Color("e6f0ff"), Color("ff3a22"),
]
const LIGHTS: Array[String] = ["visor_light", "chest_light", "back_light"]
const PLATES: Array[String] = [
	"chest_plate", "belly_plate", "back_plate", "shoulder_l", "shoulder_r", "forearm_l", "forearm_r",
	"thigh_plate_l", "thigh_plate_r", "knee_l", "knee_r", "shin_l", "shin_r", "visor",
]
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.1
const EYE_OFFSET := 0.15
const TELEPORT_DISTANCE := 4.0
const FALL_LIMIT := -15.0
const SPAWN_RADIUS := 2.0

# How far guards hear each kind of movement, in meters. Crouching is silent.
const WALK_NOISE := 3.0
const SPRINT_NOISE := 9.0
const LANDING_NOISE := 6.0

@export_group("Movement")
@export var walk_speed := 3.5
@export var sprint_speed := 6.0
@export var jump_velocity := 4.5
@export var acceleration := 12.0
@export var air_acceleration := 3.0
@export_group("Look")
@export var mouse_sensitivity := 0.002

# Sent to everyone by the MultiplayerSynchronizer.
@export_group("Network")
@export var net_position := Vector3.ZERO
@export var net_yaw := 0.0
@export var net_pitch := 0.0
@export var net_crouching := false
## 0: not busy, 1: a quiet job such as a lock, 2: a loud one.
@export var net_working := 0
## Crew members look like anyone else until they put their visor down.
@export var net_masked := false:
	set(value):
		if value != net_masked and is_node_ready():
			Sound.play_at(&"mask", head.global_position)
		net_masked = value
@export var net_torch := false:
	set(value):
		if value != net_torch and is_node_ready():
			Sound.play_at(&"torch", head.global_position)
			$Head/Torch.visible = value
		net_torch = value

var slot := 0
var crouching := false
var _capsule: CapsuleShape3D
var _last_position := Vector3.ZERO
var _shown_speed := 0.0
var _real_speed := 0.0
var _stood_for := 0.0
var _ground_speed := 0.0
var _falling := false
var _step_time := 0.0
var _walked := 0.0
var _walked_from := Vector3.ZERO
var _dropping := false
var _uniformed := false
var _dressed_as := []
var _next_shout := 0.0
var _next_mark := 0.0
var _work_sounds: Array[AudioStreamPlayer3D] = []
## Only used when these are set to "Press once".
var _crouch_on := false
var _sprint_on := false
var _tilt := 0.0
## Pulling up onto something, 0 to 1. Below 0 is not at all.
var _climb_time := -1.0
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
## Extra roll of the view, from the arms.
var sway := 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var body: Node3D = $Body
@onready var rig: CharacterRig = $Body/Rig
@onready var collider: CollisionShape3D = $Collider
@onready var interactor: Node = $Interactor
@onready var netrunner: Node = $Netrunner
@onready var arms: Node3D = $Head/Camera/Arms
@onready var vitals: Node = $Vitals
@onready var heist: Node = get_tree().get_first_node_in_group("heist")
@onready var interactable: Interactable = $Interactable


func _enter_tree() -> void:
	# The node is named after its owner's network id.
	set_multiplayer_authority(name.to_int())
	# Health belongs to the host, so nobody can heal themselves by cheating.
	$Vitals.set_multiplayer_authority(1)
	$Body/Rig.kind = CharacterRig.Kind.FEMALE if slot % 2 else CharacterRig.Kind.MALE
	net_position = position
	net_yaw = rotation.y
	_last_position = position


func _ready() -> void:
	$Head/Torch.visible = net_torch
	if not is_multiplayer_authority():
		vitals.hurt.connect(func(_amount: float) -> void: rig.gesture(&"Hit_Chest", 0.4, 0.0, 0.0, true))
	# Shapes are shared between copies of a scene, so crouching needs its own.
	_capsule = collider.shape.duplicate()
	collider.shape = _capsule

	_dress()

	# Teammates use this to free an arrested player.
	interactable.condition = func(rescuer: Node3D, option: StringName) -> bool:
		return rescuer.can_act() and (is_down() if option == &"revive" else is_arrested())
	interactable.interacted.connect(func(rescuer: Node3D, option: StringName) -> void:
		heist.tally(rescuer, "saves")
		if option == &"revive":
			vitals.revive()
		else:
			heist.free_player(self))
	vitals.went_down.connect(func() -> void: Sound.play_at(&"body_fall", global_position))

	_work_sounds = [Sound.loop(&"work_loop", self), Sound.loop(&"force_loop", self)]
	_walked_from = position

	if is_multiplayer_authority():
		Settings.changed.connect(_on_setting_changed)
		add_to_group("local_player")
		camera.make_current()
		body.hide()
		body.process_mode = Node.PROCESS_MODE_DISABLED
		$NameTag.hide()


func _on_setting_changed(id: String) -> void:
	if id in ["toggle_crouch", "toggle_sprint"]:
		_crouch_on = false
		_sprint_on = false


func role_id() -> StringName:
	return heist.roles.get(name.to_int(), Roles.NONE)


func role() -> Role:
	return Upgrades.on(Roles.find(role_id()), heist.jobs_done)


## Whether they can do anything: in the heist, on their feet, not under arrest.
func can_act() -> bool:
	return (heist.is_playing(name.to_int()) or heist.in_hideout()) and not is_arrested() and not is_down()


func is_down() -> bool:
	return vitals.down


## The bag or safe this player carries, or null.
func carried_loot() -> Node3D:
	var id := name.to_int()
	for loot in get_tree().get_nodes_in_group("loot_bags"):
		if loot.carrier_id == id:
			return loot
	return null


func is_carrying() -> bool:
	return carried_loot() != null


## Host only.
func drop_loot(thrown := false) -> void:
	var loot := carried_loot()
	if loot and thrown and not loot.is_safe:
		loot.throw(-head.global_basis.z, role().throw_speed)
	elif loot:
		loot.drop()


func is_arrested() -> bool:
	return heist != null and name.to_int() in heist.arrested


func is_at_spawn() -> bool:
	return position.distance_to(heist.home_of(slot).origin) < SPAWN_RADIUS


## Only call this on the machine that owns the player.
func respawn() -> void:
	var home: Transform3D = heist.home_of(slot)
	place(home.origin, home.basis.get_euler().y)


## Only call this on the machine that owns the player.
func place(where: Vector3, yaw: float) -> void:
	position = where
	rotation.y = yaw
	head.rotation.x = 0.0
	velocity = Vector3.ZERO
	_climb_time = -1.0


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or not has_control():
		return
	if event is InputEventMouseMotion:
		if interactor.dial():
			interactor.dial().turn(event.screen_relative.x * 0.05)
			return
		if netrunner.is_in():
			return
		var speed: float = mouse_sensitivity * Settings.get_value("mouse_sensitivity") / 100.0
		var flip := -1.0 if Settings.get_value("invert_y") else 1.0
		rotate_y(-event.screen_relative.x * speed)
		head.rotation.x = clampf(
				head.rotation.x - event.screen_relative.y * speed * flip,
				deg_to_rad(-89), deg_to_rad(89))


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_move(delta)
		net_position = position
		net_yaw = rotation.y
		net_pitch = head.rotation.x
		net_crouching = crouching
		net_working = interactor.working()
	else:
		_follow_network(delta)
	_update_height(delta)
	_make_sounds(delta)
	$NameTag.text = "P%d %s" % [slot + 1, role().display_name]
	_animate(delta)
	if multiplayer.is_server():
		_make_noise(delta)


func _move(delta: float) -> void:
	if _climb(delta):
		return
	var has_control: bool = has_control() and can_act() and not netrunner.is_in() and interactor.dial() == null
	if has_control and Input.is_action_just_pressed("flashlight"):
		net_torch = not net_torch
	if has_control and Input.is_action_just_pressed("mask"):
		wear_mask(not net_masked)
	if has_control and Input.is_action_just_pressed("power"):
		_request_power.rpc_id(1)
	_next_mark -= delta
	if has_control and Input.is_action_just_pressed("mark") and _next_mark <= 0.0:
		_next_mark = 0.6
		_point_out()
	_next_shout -= delta
	if has_control and Input.is_action_just_pressed("shout") and _next_shout <= 0.0:
		_next_shout = 0.9
		arms.show_shout()
		_request_shout.rpc_id(1, -camera.global_basis.z)
	var wants_crouch: bool = has_control and Input.is_action_pressed("crouch")
	if Settings.get_value("toggle_crouch"):
		if has_control and Input.is_action_just_pressed("crouch"):
			_crouch_on = not _crouch_on
		wants_crouch = _crouch_on and can_act()
	if wants_crouch or is_down():
		crouching = true
	elif crouching and _has_room_to_stand():
		crouching = false

	if not is_on_floor():
		velocity += get_gravity() * delta
		if has_control and Input.is_action_pressed("jump") and velocity.y < 1.5:
			_grab_ledge()
	elif has_control and Input.is_action_just_pressed("jump") and not _grab_ledge():
		velocity.y = jump_velocity * sqrt(role().jump)

	var input := Vector2.ZERO
	if has_control:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var hurry := 1.3 if vitals.rushing else 1.0
	var speed := walk_speed * role().walk_speed * hurry
	var loot := carried_loot()
	if loot:
		speed = role().safe_speed if loot.is_safe else role().bag_speed
		speed *= hurry
		if crouching:
			speed = minf(speed, role().crouch_speed)
		elif _runs_with_loot() and has_control and _wants_sprint(input):
			speed = sprint_speed * 0.8 * hurry
	elif crouching:
		speed = role().crouch_speed
	elif has_control and not arms.aiming and _wants_sprint(input):
		speed = sprint_speed * role().sprint_speed * hurry
	speed *= arms.move_speed()
	if vitals.shocked:
		speed *= 0.15

	var target := basis * Vector3(input.x, 0, input.y) * speed
	var rate := acceleration if is_on_floor() else air_acceleration
	var weight := 1.0 - exp(-rate * delta)
	velocity.x = lerpf(velocity.x, target.x, weight)
	velocity.z = lerpf(velocity.z, target.z, weight)
	move_and_slide()

	if position.y < FALL_LIMIT:
		position = heist.home_of(slot).origin
		velocity = Vector3.ZERO


## How high above their feet they can still get hold of an edge.
func climb_reach() -> float:
	return minf(role().climb, 0.9) if is_carrying() else role().climb


## Looks for an edge right in front to pull up onto. Returns whether there is one.
func _grab_ledge() -> bool:
	var space := get_world_3d().direct_space_state
	var ahead := -global_basis.z
	var reach := climb_reach()
	for far: float in [0.55, 0.8]:
		var over := position + ahead * far + Vector3.UP * (reach + 0.05)
		var up := PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.6, position + Vector3.UP * (reach + 0.3), 1 | 16)
		if not space.intersect_ray(up).is_empty():
			return false
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * (reach - 0.45), 1 | 16))
		if hit.is_empty() or hit.normal.y < 0.8 or not hit.collider.is_class("PhysicsBody3D") and not hit.collider is CSGShape3D:
			continue
		var room := PhysicsShapeQueryParameters3D.new()
		var small := CapsuleShape3D.new()
		small.radius = 0.26
		small.height = CROUCH_HEIGHT - 0.06
		room.shape = small
		room.collision_mask = 1 | 16
		var top: Vector3 = hit.position + ahead * 0.12
		room.transform.origin = top + Vector3.UP * (CROUCH_HEIGHT * 0.5 + 0.04)
		if not space.intersect_shape(room, 1).is_empty():
			continue
		_climb_from = position
		_climb_to = top + Vector3.UP * 0.03
		_climb_time = 0.0
		velocity = Vector3.ZERO
		arms.show_grab(&"use")
		Sound.play_at(&"bag_up", position, -6.0)
		return true
	return false


## Pulls up: first the height, then over the edge. Returns whether it is busy.
func _climb(delta: float) -> bool:
	if _climb_time < 0.0:
		return false
	_climb_time += delta / (0.3 + 0.16 * (_climb_to.y - _climb_from.y))
	var up := smoothstep(0.0, 0.72, _climb_time)
	var over := smoothstep(0.55, 1.0, _climb_time)
	position = Vector3(lerpf(_climb_from.x, _climb_to.x, over), lerpf(_climb_from.y, _climb_to.y, up), lerpf(_climb_from.z, _climb_to.z, over))
	crouching = crouching or not _has_room_to_stand()
	if _climb_time >= 1.0:
		_climb_time = -1.0
		position = _climb_to
	return true


## Most people can only trudge along with a bag.
func _runs_with_loot() -> bool:
	return vitals.using(Role.Power.BULLDOZE) or (role_id() == &"driver" and not carried_loot().is_safe)


func _wants_sprint(input: Vector2) -> bool:
	if not Settings.get_value("toggle_sprint"):
		return Input.is_action_pressed("sprint")
	if Input.is_action_just_pressed("sprint"):
		_sprint_on = not _sprint_on
	# Standing still ends it.
	_sprint_on = _sprint_on and not input.is_zero_approx()
	return _sprint_on


func _follow_network(delta: float) -> void:
	var weight := 1.0 - exp(-20.0 * delta)
	if position.distance_to(net_position) > TELEPORT_DISTANCE:
		position = net_position
	else:
		position = position.lerp(net_position, weight)
	rotation.y = lerp_angle(rotation.y, net_yaw, weight)
	head.rotation.x = lerp_angle(head.rotation.x, net_pitch, weight)
	crouching = net_crouching


## Only call this on the machine that owns the player.
func wear_mask(on: bool) -> void:
	if on != net_masked:
		net_masked = on
		arms.show_mask(on)


## Whether anyone can see at a glance what they are here for.
func looks_like_a_robber() -> bool:
	return net_masked or is_carrying() or (arms.net_hands != 0 and not arms.weapon().harmless)


## Nothing about them stands out, so in a public place nobody minds them.
func looks_innocent() -> bool:
	return not looks_like_a_robber() and net_working == 0 and not crouching


## Standing around on a dance floor is dancing.
func is_dancing() -> bool:
	var party: Party = heist.site.party if heist.started else null
	return party != null and party.is_on() and _stood_for > 1.2 and looks_innocent() \
			and party.is_dance_floor(global_position)


@rpc("authority", "call_local", "reliable")
func _request_shout(direction: Vector3) -> void:
	if multiplayer.is_server() and can_act() and heist.started and direction.is_finite():
		heist.shout(self, direction.normalized())
		_hear_shout.rpc(net_masked)


## Shows the crew what is in the middle of the view.
func _point_out() -> void:
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * 70.0, 1 | 2 | 4 | 8, [get_rid()])
	var seen := get_world_3d().direct_space_state.intersect_ray(query)
	if seen.is_empty():
		return
	arms.show_shout()
	var thing: Node = seen.collider
	while thing and not (thing is Node3D and _is_worth_a_mark(thing)):
		thing = thing.get_parent() if thing != heist.site else null
	_show_mark.rpc(get_path_to(thing) if thing else ^"", seen.position + Vector3.UP * 0.15)


func _is_worth_a_mark(thing: Node) -> bool:
	return thing.has_node("Interactable") or ["guards", "customers", "loot_bags", "loot_cases", "deposit_boxes", "cameras", "lasers", "players"].any(
			func(group: String) -> bool: return thing.is_in_group(group))


@rpc("authority", "call_local", "reliable")
func _show_mark(path: NodePath, where: Vector3) -> void:
	if where.is_finite():
		get_tree().call_group("marks", "put", self, get_node_or_null(path) as Node3D if path else null, where)


@rpc("authority", "call_local", "reliable")
func _request_power() -> void:
	if multiplayer.is_server():
		vitals.use_power()


@rpc("any_peer", "call_local", "unreliable")
func _hear_shout(angry: bool) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		Sound.play_at(&"shout" if angry else &"psst", head.global_position, 0.0, 1.22 if slot % 2 else 0.98)


## What a guard would not do. Gives a uniform away (see disguise.gd).
func looks_suspicious() -> bool:
	var speed := _ground_speed if multiplayer.is_server() else _real_speed
	return is_carrying() or crouching or net_torch or net_working > 0 \
			or speed > (walk_speed + sprint_speed) / 2.0


## What everyone hears of this player. Runs on every machine.
func _make_sounds(delta: float) -> void:
	for i in _work_sounds.size():
		var busy := net_working == i + 1
		if _work_sounds[i].playing != busy:
			_work_sounds[i].playing = busy
	if net_working == 2:
		Sound.caption(&"force_loop", global_position)

	var moved := position - _walked_from
	_walked_from = position
	_real_speed = minf(Vector2(moved.x, moved.z).length() / delta, 9.0)
	_stood_for = _stood_for + delta if _real_speed < 0.3 else 0.0
	if moved.length() > 0.5:
		return  # Teleported, for example back to spawn.
	if moved.y / delta < -2.5:
		_dropping = true
	elif _dropping and moved.y / delta > -0.5:
		_dropping = false
		Sound.play_at(&"land", position)
	if _dropping:
		return
	_walked += Vector2(moved.x, moved.z).length()
	var speed := Vector2(moved.x, moved.z).length() / delta
	var running := speed > (walk_speed + sprint_speed) / 2.0
	if _walked > (2.1 if running else 1.6):
		_walked = 0.0
		Sound.play_at(&"step", position, -14.0 if crouching else 5.0 if running else 0.0, randf_range(0.92, 1.08))


## How fast they move, as the host sees it.
func ground_speed() -> float:
	return _ground_speed


## Host only. Works from how the player moves, so clients can't skip it.
func _make_noise(delta: float) -> void:
	var moved := (position - _last_position) / delta
	_last_position = position
	var speed := Vector2(moved.x, moved.z).length()
	if speed > 12.0:
		return  # Teleported, for example back to spawn.
	_ground_speed = lerpf(_ground_speed, speed, 1.0 - exp(-10.0 * delta))

	if moved.y < -2.5:
		_falling = true
	elif _falling and moved.y > -0.5:
		_falling = false
		get_tree().call_group("ears", "hear", position, LANDING_NOISE * role().step_noise)

	_step_time += delta
	if _step_time < 0.4 or crouching or _ground_speed < 1.2:
		return
	_step_time = 0.0
	if heist.tolerates(self) or (heist.in_uniform(self) and not looks_suspicious()):
		return  # Just a customer, or a colleague, walking by.
	var radius := SPRINT_NOISE if _ground_speed > (walk_speed + sprint_speed) / 2.0 else WALK_NOISE
	get_tree().call_group("ears", "hear", position, radius * role().step_noise * Twists.step_noise(heist))


func _update_height(delta: float) -> void:
	var height := CROUCH_HEIGHT if crouching else STAND_HEIGHT
	if not is_equal_approx(_capsule.height, height):
		_capsule.height = height
		collider.position.y = height / 2.0
	var eyes := 0.45 if is_down() else height - EYE_OFFSET
	head.position.y = move_toward(head.position.y, eyes, 5.0 * delta)
	_tilt = move_toward(_tilt, 0.5 if is_down() else 0.0, 2.0 * delta)
	camera.rotation.z = _tilt + sway


## The lights on a player's clothes and the tint of their jacket show who it is.
func _dress() -> void:
	var color := COLORS[slot % COLORS.size()]
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color.darkened(0.8)
	glow.emission_enabled = true
	glow.emission = color
	glow.emission_energy_multiplier = 2.2
	rig.recolor(LIGHTS, glow)
	var jacket: StandardMaterial3D = load("res://assets/surfaces/jacket.tres").duplicate()
	jacket.albedo_color = Color(3.4, 3.2, 2.8) if _uniformed else Color(1.5, 1.4, 1.3).lerp(color * 2.2, 0.35)
	rig.recolor(["jacket", "collar"], jacket)
	$NameTag.modulate = color.lightened(0.4)
	# Without the visor and the armor they pass for a customer.
	var plain := not net_masked or _uniformed
	var bare: StandardMaterial3D = null
	if plain:
		bare = StandardMaterial3D.new()
		bare.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		bare.albedo_color.a = 0.0
	rig.recolor(PLATES, bare)
	if plain:
		rig.recolor(LIGHTS, bare)


## Small things others should see this player do.
enum Act { RELOAD, THROW, SHOUT, SWING, MASK, GRAB, POWER }


@rpc("authority", "call_remote", "unreliable")
func act_out(what: Act, seconds := 0.0) -> void:
	match what:
		Act.RELOAD:
			rig.gesture(&"Pistol_Reload", clampf(seconds, 0.4, 6.0))
		Act.THROW:
			rig.gesture(&"OverhandThrow", 0.9, 0.0, 0.0, true)
		Act.SHOUT:
			rig.gesture(&"Interact", 0.9)
		Act.SWING:
			rig.gesture(&"Melee_Hook", 0.6, 0.0, 0.0, true)
		Act.MASK:
			rig.gesture(&"Idle_TalkingPhone", 0.7, 0.4, 0.9)
		Act.GRAB:
			rig.gesture(&"PickUp_Table", 0.7, 0.0, 0.0, true)
		Act.POWER:
			rig.gesture(&"Interact", 1.1)


## What others see of this player. Works from how far they really moved.
func _animate(delta: float) -> void:
	if is_multiplayer_authority():
		return
	var clothes := [heist.in_uniform(self), net_masked]
	if clothes != _dressed_as:
		_dressed_as = clothes
		_uniformed = clothes[0]
		_dress()
	# Each role wears gear of its own, named after the role. A uniform hides it.
	var id := "" if _uniformed or not net_masked else String(role_id())
	for gear in rig.extras:
		rig.extras[gear].visible = id != "" and String(gear).begins_with(id + "_")
	_shown_speed = lerpf(_shown_speed, _real_speed, 1.0 - exp(-12.0 * delta))
	if is_down():
		if rig.action.is_empty():
			rig.play_once(&"Death01", 1.4, true)
		return
	rig.stop_action()
	var idle := &"Idle"
	if is_arrested():
		idle = &"Crouch_Idle"
	elif net_working > 0:
		idle = &"Push" if net_working == 2 else &"Fixing_Kneeling"
	elif is_dancing():
		idle = &"Dance"
	rig.move(_shown_speed, crouching and net_working == 0, false, idle)


func _has_room_to_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (STAND_HEIGHT - CROUCH_HEIGHT))


func has_control() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
