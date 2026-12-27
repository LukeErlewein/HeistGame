class_name Customer
extends CharacterBody3D
## Someone who is just there: a customer, a clerk. They wander between spots
## until they see a mask, a gun or a robbery. Then they freeze, run for the exit
## and call the police. A shout from someone in a mask puts them on the floor,
## and tying them up makes them a hostage. The host thinks; the rest follows
## from `state`, `net_position` and `net_yaw`.

## Host only.
signal trouble(amount: float)

enum State { CALM, SHOCKED, FLEEING, CALLING, DOWN, TIED, FAINTED, GONE }

const WORDS := {
	State.CALM: "", State.SHOCKED: "!", State.FLEEING: "!", State.CALLING: "Calling the police",
	State.DOWN: "", State.TIED: "", State.FAINTED: "", State.GONE: "",
}
const SOUNDS := {
	State.TIED: &"tie", State.SHOCKED: &"gasp", State.FLEEING: &"scream", State.DOWN: &"whimper", State.FAINTED: &"body_fall",
}
const ARMOR: Array[String] = [
	"chest_plate", "belly_plate", "back_plate", "shoulder_l", "shoulder_r", "forearm_l", "forearm_r",
	"thigh_plate_l", "thigh_plate_r", "knee_l", "knee_r", "shin_l", "shin_r",
	"visor", "visor_light", "chest_light", "back_light",
]
const IDLES: Array[StringName] = [&"Idle", &"Idle_FoldArms", &"Idle_Talking", &"Idle_FoldArms", &"Idle_TalkingPhone"]
const EYE_HEIGHT := 1.6
const SKIN := Color(0.52, 0.34, 0.25)

@export var kind := CharacterRig.Kind.MALE
@export var coat := Color(0.3, 0.3, 0.32)
@export var trousers := Color(0.14, 0.14, 0.16)
## Things they have on: the endings of the names under the rig, like "a".
@export var wears := "a"
## Marker3Ds they walk between. They look the way each points (-Z). With only
## one they stay there, like a clerk.
@export var spots: Node3D
## Where they run to.
@export var exit: Node3D
@export_group("Nerves")
@export var sight_range := 11.0
@export var shock_time := 1.6
@export var walk_speed := 1.0
@export var run_speed := 4.4
@export var call_time := 7.0
## How long a shout keeps them on the floor.
@export var down_time := 30.0
## What the crew pays their doctor.
@export var doctor_bill := 3000

# Sent to everyone by the MultiplayerSynchronizer.
@export_group("Network")
@export var net_position := Vector3.ZERO
@export var net_yaw := 0.0
@export var state := State.CALM:
	set(value):
		if value != state and is_node_ready() and value in SOUNDS:
			Sound.play_at(SOUNDS[value], global_position + Vector3.UP * 1.4, 0.0, _pitch)
		state = value
## Which of IDLES they do while they stand around.
@export var pose := 0

## Set by the Heist.
var heist: Node

var _left := 0.0
var _goal := Vector3.ZERO
var _spot := 0
var _pitch := 1.0
var _speed := 0.0
var _shown_speed := 0.0
var _from := Vector3.ZERO
var _look_left := 0.0

@onready var agent: NavigationAgent3D = $Agent
@onready var interactable: Interactable = $Interactable
@onready var rig: CharacterRig = $Body/Rig
@onready var mark: Label3D = $Mark


func _enter_tree() -> void:
	$Body/Rig.kind = kind


func _ready() -> void:
	_pitch = (1.28 if kind == CharacterRig.Kind.FEMALE else 0.95) + randf_range(-0.08, 0.08)
	_dress()
	interactable.condition = _can_use
	interactable.interacted.connect(_on_interacted)
	reset()


## Street clothes: the crew's outfit without the armor and the visor.
func _dress() -> void:
	var bare := StandardMaterial3D.new()
	bare.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bare.albedo_color.a = 0.0
	rig.recolor(ARMOR, bare)
	for thing in rig.extras:
		rig.extras[thing].visible = String(thing).ends_with("_" + wears)
	for part in [[["jacket", "collar"], coat], [["trousers"], trousers], [["gloves_l", "gloves_r"], SKIN]]:
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = part[1]
		cloth.roughness = 0.85
		var pieces: Array[String] = []
		pieces.assign(part[0])
		rig.recolor(pieces, cloth)
	var garment: String = {"a": "puffer", "b": "apron", "c": "suit", "d": "suit", "teller": "suit"}.get(wears, "")
	if garment:
		rig.wear(load("res://assets/characters/kit_%s_%s.res" % [garment, CharacterRig.NAMES[kind]]))
	if garment == "suit":
		rig.recolor(["collar"], bare)
	if wears == "a":
		rig.wear(load("res://assets/characters/kit_cap_%s.res" % CharacterRig.NAMES[kind]))
		rig.hide_hair()


func reset() -> void:
	state = State.CALM
	velocity = Vector3.ZERO
	_spot = get_index() % spots.get_child_count()
	var start: Node3D = spots.get_child(_spot)
	global_position = start.global_position
	rotation.y = start.global_rotation.y
	net_position = position
	net_yaw = rotation.y
	_goal = global_position
	_left = randf_range(4.0, 14.0)
	pose = randi() % IDLES.size()


func is_hostage() -> bool:
	return state == State.TIED


## Whether they are up and about and could still make trouble.
func is_loose() -> bool:
	return state in [State.CALM, State.SHOCKED, State.FLEEING, State.CALLING]


## Host only. In the group "ears", like the guards. Only a bang scares them.
func hear(where: Vector3, radius: float) -> void:
	if state == State.CALM and radius >= Weapon.LOUD and global_position.distance_to(where) < radius:
		_shock()


## Host only. Someone in a mask shouted at them.
func obey(seconds := down_time) -> void:
	if is_loose() or state == State.DOWN:
		_left = seconds
		velocity = Vector3.ZERO
		state = State.DOWN


## Host only.
func let_go() -> void:
	_run()


## Host only.
func take_hit(_player: Node3D, weapon: Weapon, _where: Vector3) -> int:
	if state in [State.FAINTED, State.GONE]:
		return 0
	state = State.FAINTED
	velocity = Vector3.ZERO
	if weapon.stun_time <= 0.0:
		heist.fines += doctor_bill
	return 1


func _shock() -> void:
	_left = shock_time
	velocity = Vector3.ZERO
	state = State.SHOCKED


func _run() -> void:
	_goal = exit.global_position
	_left = 14.0
	state = State.FLEEING


func _can_use(player: Node3D, option: StringName) -> bool:
	match option:
		&"tie":
			return state in [State.DOWN, State.SHOCKED] or (state == State.CALM and player.net_masked)
		&"release":
			return state == State.TIED and heist.can_trade()
	return false


func _on_interacted(player: Node3D, option: StringName) -> void:
	if not _can_use(player, option):
		return
	if option == &"tie":
		velocity = Vector3.ZERO
		state = State.TIED
		heist.tally(player, "tied")
	else:
		heist.trade_hostage(self, player)


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		if heist and heist.started and not heist.complete and heist.site.is_ancestor_of(self) \
				and NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) > 0:
			_think(delta)
		net_position = position
		net_yaw = rotation.y
	else:
		var weight := 1.0 - exp(-14.0 * delta)
		position = net_position if position.distance_to(net_position) > 4.0 else position.lerp(net_position, weight)
		rotation.y = lerp_angle(rotation.y, net_yaw, weight)
	_show(delta)


func _think(delta: float) -> void:
	_left -= delta
	match state:
		State.CALM:
			_look_left -= delta
			if _look_left <= 0.0:
				_look_left = 0.2
				if heist.gunfire or _sees_trouble():
					_shock()
					return
			_wander(delta)
		State.SHOCKED:
			if _left <= 0.0:
				_run()
		State.FLEEING:
			if _walk_to(_goal, run_speed, delta) or _left <= 0.0:
				_left = call_time
				state = State.CALLING
		State.CALLING:
			_stop()
			if _left <= 0.0:
				trouble.emit(100.0)
				state = State.GONE
		State.DOWN:
			if _left <= 0.0:
				_run()


func _wander(delta: float) -> void:
	var spot: Node3D = spots.get_child(_spot)
	if _walk_to(spot.global_position, walk_speed, delta):
		rotation.y = lerp_angle(rotation.y, spot.global_rotation.y, 1.0 - exp(-5.0 * delta))
		if _left <= 0.0:
			_left = randf_range(9.0, 22.0)
			pose = randi() % IDLES.size()
			_pick_spot()
	else:
		_left = maxf(_left, 4.0)


## Somewhere nobody else is going.
func _pick_spot() -> void:
	var taken := get_parent().get_children().filter(
			func(c: Node) -> bool: return c != self and c is Customer and c.spots == spots).map(func(c: Node) -> int: return c._spot)
	var open := range(spots.get_child_count()).filter(func(i: int) -> bool: return i not in taken)
	if not open.is_empty():
		_spot = open.pick_random()


func _sees_trouble() -> bool:
	for player in get_tree().get_nodes_in_group("players"):
		if not player.is_queued_for_deletion() and heist.is_playing(player.name.to_int()) \
				and not heist.in_uniform(player) and player.looks_like_a_robber() and _sees(player.head.global_position):
			return true
	for guard in get_tree().get_nodes_in_group("guards"):
		if guard.is_down() and not guard.arrests and _sees(guard.global_position + Vector3.UP * 0.4):
			return true
	return false


func _sees(point: Vector3) -> bool:
	var offset := point - global_position
	if offset.length() > sight_range or (-global_basis.z).angle_to(Vector3(offset.x, 0, offset.z)) > deg_to_rad(65.0):
		return false
	var eyes := global_position + Vector3.UP * EYE_HEIGHT
	if SmokeBomb.blocks(get_tree(), eyes, point):
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, point, 1)).is_empty()


## Returns true on arrival.
func _walk_to(goal: Vector3, speed: float, delta: float) -> bool:
	if agent.target_position.distance_to(goal) > 0.2:
		agent.target_position = goal
	if agent.is_navigation_finished():
		_stop()
		return true
	var way := agent.get_next_path_position() - global_position
	way.y = 0.0
	way = way.normalized()
	velocity = Vector3(way.x * speed, velocity.y - 9.8 * delta if not is_on_floor() else 0.0, way.z * speed)
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-8.0 * delta))
	move_and_slide()
	return false


func _stop() -> void:
	velocity = Vector3.ZERO


## Runs on every machine.
func _show(delta: float) -> void:
	var moved := position - _from
	_from = position
	_speed = 0.0 if moved.length() > 1.0 else Vector2(moved.x, moved.z).length() / delta
	_shown_speed = lerpf(_shown_speed, _speed, 1.0 - exp(-10.0 * delta))
	visible = state != State.GONE
	if state == State.FAINTED:
		if rig.action != &"Death01":
			rig.play_once(&"Death01", 1.3, true)
	else:
		if rig.action:
			rig.stop_action()
		var idle: StringName = IDLES[pose]
		if state in [State.DOWN, State.TIED]:
			idle = &"Crouch_Idle"
		elif state == State.SHOCKED:
			idle = &"Idle"
		elif state == State.CALLING:
			idle = &"Idle_TalkingPhone"
		rig.extras[&"phone"].visible = idle == &"Idle_TalkingPhone" and _shown_speed < 0.2
		rig.move(_shown_speed, false, false, idle)
	mark.text = WORDS[state]
	mark.modulate = Settings.warning_color(1.0)
	$Tie.visible = state == State.TIED
	interactable.enabled = state not in [State.FAINTED, State.GONE]
