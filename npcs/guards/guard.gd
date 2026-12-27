extends CharacterBody3D
## A guard who patrols, sees and hears. All thinking happens on the host.
## Other machines glide to the position that arrives and show the state.

## Host only. The guard reached a player they were chasing.
signal caught(player: Node3D)
## Host only.
signal state_changed(from: State, to: State)
## Host only. The guard kept someone in sight long enough to call it in.
signal radioed
## Host only. Shot to pieces. `quietly` when nobody could have noticed.
signal broke(quietly: bool)
## Host only. Found another guard on the floor.
signal found_body
## Host only. The radio of a quietly broken guard rang out.
signal radio_unanswered

enum State { PATROL, SUSPICIOUS, SEARCH, CHASE, LEAVE, STUNNED, BROKEN, ERRAND }
## Kinds of police. A SHIELD has to be flanked, and a SPARK shocks whoever it
## gets close to, so they can hardly move for a moment.
enum Unit { PATROL, HEAVY, SHIELD, SPARK }

const EYE_HEIGHT := 1.65
const BLOCKS_SIGHT := 1  # World only, so guards see through glass.
const SHOCK_RANGE := 9.0
const SHOCK_TIME := 2.4
const SHOCK_PAUSE := 8.0
const SUSPICIOUS_AT := 0.4
const CATCH_DISTANCE := 1.1
const MARKS := {
	State.PATROL: "", State.SUSPICIOUS: "?", State.SEARCH: "?", State.CHASE: "!",
	State.LEAVE: "", State.STUNNED: "zzz", State.BROKEN: "", State.ERRAND: "...",
}

const SOUNDS := {
	State.SUSPICIOUS: &"guard_hm", State.CHASE: &"guard_alert", State.STUNNED: &"body_fall", State.BROKEN: &"android_break",
}
const STRIDE := 0.95
const GUN := preload("res://equipment/weapons/stub/stub.tscn")
const RIFLE := preload("res://equipment/weapons/clerk/clerk.tscn")
## Seconds to answer the radio of a guard who was broken quietly.
const RADIO_TIME := 18.0

## Each child is one route, made of Marker3D points walked in a loop.
@export var routes: Node3D
## Police arrest people. Guards only throw them out.
@export var arrests := false
@export_group("Movement")
@export var patrol_speed := 1.6
@export var suspicious_speed := 2.2
@export var chase_speed := 4.6
@export_group("Sight")
@export var sight_range := 10.0
## Full width of the cone, in degrees.
@export var sight_angle := 80.0
## Seconds to be fully noticed at arm's length, and at the edge of sight.
@export var notice_time_near := 0.4
@export var notice_time_far := 2.5
@export var crouch_multiplier := 0.5
## How much of the meter drains each second out of sight.
@export var forget_rate := 0.35
## The meter holds this long first, so a glance away does not reset it.
@export var forget_delay := 1.0
@export_group("Timing")
@export var pause_time := 2.5
@export var search_time := 4.0
## After losing sight, the guard still knows where you are for this long.
@export var chase_memory := 1.0
## Seconds of keeping someone in sight before calling it in.
@export var radio_time := 5.0
## How long a shove knocks them down, and how long until the next one works.
@export var stun_time := 8.0
@export var stun_recovery := 5.0
## How long a silent takedown from behind keeps them down.
@export var takedown_time := 45.0
## Part of their sight that is left when the power is out.
@export var sight_in_dark := 0.45
@export_group("Fighting")
@export var max_health := 100.0
@export var unit := Unit.PATROL
@export var shot_damage := 9.0
## Seconds between shots in a burst, shots in a burst, and the pause after it.
@export var shot_time := 0.28
@export var burst := 3
@export var burst_pause := 1.3
@export var shoot_range := 16.0
## How long darts and shocks work, compared to normal.
@export var stun_factor := 1.0
@export_group("When on edge")
## Used from heat level 1 up.
@export var edgy_speed := 1.3
@export var edgy_pause := 0.5
@export var edgy_notice_time := 0.7

# Sent to everyone by the MultiplayerSynchronizer.
@export_group("Network")
@export var net_position := Vector3.ZERO
@export var net_yaw := 0.0
@export var state := State.PATROL:
	set(value):
		if value != state and is_node_ready() and value in SOUNDS:
			Sound.play_at(SOUNDS[value], global_position)
		if value != state and is_node_ready():
			_act_out(value)
		state = value
## How much each player has been noticed: network id -> 0 to 1.
@export var noticed := {}
@export var can_be_shoved := true
## Set with `may_shoot`, for the others to see.
@export var shooting := false
## Seconds left to answer this guard's radio, or -1.
@export var radio_call := -1:
	set(value):
		if value > 0 and value != radio_call and is_node_ready():
			Sound.play_at(&"radio_beep", global_position)
		radio_call = value

## Host only. The Heist turns this on while a heist is running.
var active := false
## Host only. Heat has reached Suspicious or more.
var on_edge := false
## Host only. The power is out.
var in_dark := false
## Host only. Shots have been fired, so this is no longer about throwing people out.
var may_shoot := false
## Host only.
var health := 0.0
## Host only. Another guard has seen them lying here.
var was_found := false
## The safe key, if this guard is the one who starts with it.
var key: Node3D
## Host only. They went down without a fuss, so nobody noticed.
var went_down_quietly := false

var _route: Array[Node] = []
var _point := 0
var _goal := Vector3.ZERO
var _errand_left := 0.0
var _shock_in := 0.0
var _errand_yaw := 0.0
var _target_id := 0
var _visible_ids: Array[int] = []
var _ignored := {}
var _out_of_sight := {}
var _unseen_for := 0.0
var _in_sight_for := 0.0
var _home := Vector3.ZERO
var _recovery := 0.0
var _walking_to := Vector3.INF
var _down_for := 0.0
var _state_time := 0.0
var _look_time := 0.0
## How fast they notice, on top of everything else. Host only, set by the Heist.
var eyes := 1.0
## How much longer than usual they stand still. Host only.
var patience := 1.0
var _look_yaw := 0.0
var _stuck_time := 0.0
var _walked := 0.0
var _real_speed := 0.0
var _shown_speed := 0.0
var _walked_from := Vector3.ZERO
var _radio_left := 0.0
var _aim_time := 0.0
var _next_shot := 0.0
var _shots_left := 0
var _is_holding := false

@onready var agent: NavigationAgent3D = $Agent
@onready var mark: Label3D = $Mark
@onready var rig: CharacterRig = $Body/Rig
@onready var beam: SpotLight3D = $Body/Beam
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	for thing in rig.extras:
		if String(thing).get_slice("_", 0) in ["shield", "spark", "heavy"]:
			rig.extras[thing].visible = String(thing).begins_with(["patrol", "heavy", "shield", "spark"][unit] + "_")
	if arrests:
		rig.wear(preload("res://assets/characters/kit_police.res"))
	else:
		rig.body_mesh().mesh = preload("res://assets/characters/android_dressed.res")
		rig.wear(preload("res://assets/characters/kit_guard.res"), CharacterRig.Kind.MALE)
	if unit == Unit.HEAVY:
		rig.wear(preload("res://assets/characters/kit_heavy.res"))
		# The lettering goes on top of the thicker plates.
		rig.extras[&"Vest"].get_node("Word").position.z += 0.033
		rig.extras[&"Vest"].get_node("Word2").position.z -= 0.041
	_home = global_position
	health = max_health
	interactable.condition = _can_use
	interactable.interacted.connect(_on_interacted)
	if arrests:
		_pick_route()
		net_position = position
	else:
		reset()


## Back to the start of a patrol. On the host this also picks a new route.
func reset() -> void:
	_pick_route()
	_target_id = 0
	_ignored.clear()
	_out_of_sight.clear()
	noticed = {}
	velocity = Vector3.ZERO
	can_be_shoved = true
	eyes = 1.0
	patience = 1.0
	health = max_health
	was_found = false
	radio_call = -1
	may_shoot = false
	shooting = false
	global_position = _route[0].global_position
	net_position = position
	_enter(State.PATROL)


## Host only. Go and look at a place.
func respond(where: Vector3) -> void:
	_goal = where
	_enter(State.SUSPICIOUS)


## Host only. Off to a post, where they look the way it points (-Z) and notice
## nothing. A noise nearby still brings them back.
func send_to(post: Node3D, seconds: float) -> void:
	if not active or state in [State.CHASE, State.LEAVE, State.STUNNED, State.BROKEN]:
		return
	_goal = post.global_position
	_errand_yaw = post.global_rotation.y
	_errand_left = seconds
	noticed = {}
	_enter(State.ERRAND)


## Host only. Someone talked them into looking at something far away.
func charm(player: Node3D, seconds: float) -> void:
	var best: Node3D = null
	for route in routes.get_children():
		for point: Node3D in route.get_children():
			if best == null or point.global_position.distance_to(player.global_position) > best.global_position.distance_to(player.global_position):
				best = point
	if best:
		send_to(best, seconds)


## Host only.
func sees_through_glass(point: Vector3) -> bool:
	return _has_line_to(point)


## Host only. Walk back to where they came from, then disappear.
func leave() -> void:
	if not is_leaving():
		_goal = _home
		noticed = {}
		_enter(State.LEAVE)


func _can_use(player: Node3D, option: StringName) -> bool:
	var is_up := not is_down()
	var has_key: bool = key != null and key.on_guard
	match option:
		&"shove":
			return is_up and can_be_shoved and state != State.LEAVE and not player.is_carrying()
		&"takedown":
			return is_up and can_be_shoved and state not in [State.LEAVE, State.CHASE] \
					and not player.is_carrying() and _is_behind(player)
		&"steal":
			return is_up and has_key and state != State.CHASE and _is_behind(player)
		&"take":
			return not is_up and has_key
		&"answer":
			return radio_call > 0
	return false


func _is_behind(player: Node3D) -> bool:
	var offset := player.global_position - global_position
	offset.y = 0.0
	return (-global_basis.z).angle_to(offset) > deg_to_rad(110.0)


func _on_interacted(player: Node3D, option: StringName) -> void:
	match option:
		&"shove":
			stun()
		&"takedown":
			stun(takedown_time, true)
		&"answer":
			radio_call = -1
		_:
			key.give_to(player)


## Host only. Knocked down for a while.
func stun(seconds := stun_time, quietly := false) -> void:
	went_down_quietly = quietly
	was_found = false
	_down_for = seconds
	can_be_shoved = false
	_recovery = seconds + stun_recovery
	noticed = {}
	_target_id = 0
	_enter(State.STUNNED)


## Host only. Shot, struck or shocked. Returns 0 for nothing, 1 for a hit and
## 2 when it put them on the floor.
func take_hit(player: Node3D, weapon: Weapon, where: Vector3) -> int:
	if not active or is_down():
		return 0
	var unaware := state != State.CHASE
	if weapon.stun_time > 0.0:
		stun(weapon.stun_time * stun_factor, unaware)
		return 2
	var amount: float = weapon.damage * player.role().damage
	if where.y - global_position.y > 1.5:
		amount *= weapon.headshot
	if unaware:
		amount *= 2.0
	if _shield_stops(player.global_position):
		amount *= 0.12
		_show_block.rpc()
	health -= amount
	if health <= 0.0:
		var quietly := unaware and not weapon.is_loud()
		_break(quietly)
		player.heist.tally(player, "guards")
		return 2
	_flinch.rpc()
	_target_id = player.name.to_int()
	noticed[_target_id] = 1.0
	_goal = player.global_position
	if state != State.CHASE:
		_enter(State.CHASE)
	return 1


func _break(quietly: bool) -> void:
	went_down_quietly = quietly
	was_found = false
	can_be_shoved = false
	noticed = {}
	_target_id = 0
	_radio_left = RADIO_TIME if quietly and not arrests else 0.0
	_enter(State.BROKEN)
	broke.emit(quietly)


## Host only. Seconds since they fell.
func down_time() -> float:
	return _state_time


## A bigger, tougher officer. Call before adding them, on every machine.
func make_heavy() -> void:
	make_unit(Unit.HEAVY)


## What an officer is for. Call it before they enter the tree.
func make_unit(kind: Unit) -> void:
	unit = kind
	match kind:
		Unit.HEAVY:
			max_health = 320.0
			chase_speed = 3.6
			shot_damage = 15.0
			burst = 7
			shot_time = 0.14
			burst_pause = 2.0
			stun_factor = 0.2
			$Body.scale = Vector3.ONE * 1.14
		Unit.SHIELD:
			max_health = 110.0
			chase_speed = 3.4
			shot_damage = 8.0
			burst = 2
			shoot_range = 11.0
		Unit.SPARK:
			max_health = 100.0
			chase_speed = 6.0
			shot_damage = 7.0


func is_down() -> bool:
	return state in [State.STUNNED, State.BROKEN]


func is_leaving() -> bool:
	return state == State.LEAVE


## Host only. Leave this player alone for a while.
func ignore(id: int, seconds: float) -> void:
	_ignored[id] = seconds
	noticed[id] = 0.0


## Host only. The network id of whoever they are after.
func target_id() -> int:
	return _target_id


## Where the guard is heading, which is also where they last noticed someone.
func goal() -> Vector3:
	return _goal


func _pick_route() -> void:
	_route = routes.get_children().pick_random().get_children()
	_point = 0


## Host only. Someone called them over. They come, but think nothing of it.
func come_and_look(where: Vector3) -> void:
	if not active or arrests or state in [State.CHASE, State.LEAVE, State.STUNNED, State.BROKEN]:
		return
	_goal = where
	_errand_yaw = rotation.y
	_errand_left = 9.0
	_enter(State.ERRAND)


## For the Hacker in the cameras: an android's radio is on the same network.
func net_info() -> Dictionary:
	return {"name": "ANDROID", "does": "call it over to this camera", "time": 1.4, "at": global_position + Vector3.UP * 1.3} \
			if active and not arrests and state in [State.PATROL, State.SUSPICIOUS, State.SEARCH, State.ERRAND] else {}


func net_use(_player: Node3D, camera: Node3D) -> void:
	come_and_look(camera.global_position - camera.global_basis.z * 1.5)


## Host only. Something made a noise that carries `radius` meters.
func hear(where: Vector3, radius: float) -> void:
	if not active or state in [State.CHASE, State.LEAVE, State.STUNNED, State.BROKEN]:
		return
	# Loud music covers what happens near it.
	radius *= get_tree().get_first_node_in_group("heist").site.hush_at(where)
	if global_position.distance_to(where) <= radius:
		_goal = where
		_enter(State.SUSPICIOUS)


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		if active and NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) > 0:
			if not can_be_shoved:
				_recovery -= delta
				can_be_shoved = _recovery <= 0.0
			_run_radio(delta)
			shooting = may_shoot
			if state not in [State.LEAVE, State.STUNNED, State.BROKEN, State.ERRAND]:
				_look(delta)
				_think(delta)
			_move(delta)
		net_position = position
		net_yaw = rotation.y
	else:
		var weight := 1.0 - exp(-20.0 * delta)
		if position.distance_to(net_position) > 4.0:
			position = net_position
		else:
			position = position.lerp(net_position, weight)
		rotation.y = lerp_angle(rotation.y, net_yaw, weight)
	_make_step_sounds(delta)
	mark.text = MARKS[state] if not arrests else ""
	_animate(delta)
	mark.modulate = Color("ff4a30") if state == State.CHASE else Color("ffb04a")


## A shield covers the front, and only while they stand behind it.
func _shield_stops(from: Vector3) -> bool:
	var way := from - global_position
	return unit == Unit.SHIELD and state != State.STUNNED \
			and (-global_basis.z).angle_to(Vector3(way.x, 0, way.z)) < deg_to_rad(65.0)


@rpc("authority", "call_local", "unreliable")
func _show_block() -> void:
	Sound.play_at(&"shield_hit", global_position + Vector3.UP * 1.2)


@rpc("authority", "call_local", "unreliable")
func _flinch() -> void:
	rig.gesture(&"Hit_Chest", 0.45, 0.0, 0.0, true)


## What a change of mind looks like. Runs on every machine.
func _act_out(now: State) -> void:
	if now == State.CHASE and not shooting:
		rig.gesture(&"Interact", 0.9)
	elif now == State.SUSPICIOUS:
		rig.gesture(&"Idle_Torch", 1.6, 0.2, 1.4)
	elif now == State.SEARCH:
		rig.gesture(&"Idle_TalkingPhone", 2.4, 0.4, 2.4)


## Runs on every machine.
func _animate(delta: float) -> void:
	_shown_speed = lerpf(_shown_speed, _real_speed, 1.0 - exp(-12.0 * delta))
	var down := is_down()
	beam.visible = not down
	var armed := state == State.CHASE and shooting
	if armed != _is_holding:
		_is_holding = armed
		rig.hold((RIFLE if arrests else GUN) if armed else null)
	if down and rig.action.is_empty():
		rig.play_once(&"Death01", 1.4, true)
	elif not down:
		rig.stop_action()
		var idle := &"Idle"
		if state in [State.PATROL, State.ERRAND] and not arrests:
			idle = [&"Idle_FoldArms", &"Idle", &"Idle_Talking"][absi(roundi(position.x * 3.0 + position.z)) % 3] if state == State.PATROL else &"Idle_FoldArms"
		rig.move(_shown_speed, false, false, idle)


## Runs on every machine, from how far they really moved.
func _make_step_sounds(delta: float) -> void:
	var moved := position - _walked_from
	_walked_from = position
	_real_speed = minf(Vector2(moved.x, moved.z).length() / delta, 9.0)
	if moved.length() > 0.5 or is_down():
		return
	_walked += Vector2(moved.x, moved.z).length()
	if _walked > STRIDE:
		_walked = 0.0
		Sound.play_at(&"guard_step", position, 3.0 if state == State.CHASE else 0.0, randf_range(0.94, 1.06))


# --- Senses ---

func _look(delta: float) -> void:
	_visible_ids.clear()
	var updated := {}
	for player in _players():
		var id: int = player.name.to_int()
		var level: float = noticed.get(id, 0.0)
		_ignored[id] = maxf(_ignored.get(id, 0.0) - delta, 0.0)
		if _can_see(player):
			_visible_ids.append(id)
			_out_of_sight[id] = 0.0
			var distance := global_position.distance_to(player.global_position)
			var rate := 1.0 / lerpf(notice_time_near, notice_time_far, minf(distance / sight_range, 1.0))
			if player.crouching:
				rate *= crouch_multiplier
			if player.net_torch:
				rate *= 1.4
			rate *= player.role().guard_visibility * eyes
			if player.looks_innocent():
				rate *= player.role().lost_visibility
			if on_edge:
				rate /= edgy_notice_time
			level += rate * delta
		else:
			_out_of_sight[id] = _out_of_sight.get(id, 0.0) + delta
			if _out_of_sight[id] > forget_delay:
				level -= forget_rate * delta
		updated[id] = clampf(level, 0.0, 1.0)
	noticed = updated
	if not arrests:
		_look_for_bodies()


func _look_for_bodies() -> void:
	for other in get_tree().get_nodes_in_group("guards"):
		if other == self or other.arrests or not other.is_down() or other.was_found:
			continue
		var offset: Vector3 = other.global_position - global_position
		if offset.length() < sight_range and (-global_basis.z).angle_to(offset) < deg_to_rad(sight_angle / 2.0) \
				and _has_line_to(other.global_position + Vector3.UP * 0.4):
			other.was_found = true
			found_body.emit()
			hear(other.global_position, 99.0)


## A broken guard's radio keeps calling until someone answers or it is too late.
func _run_radio(delta: float) -> void:
	if state != State.BROKEN or _radio_left <= 0.0:
		return
	if _radio_left == RADIO_TIME:
		radio_call = int(RADIO_TIME)
	if radio_call < 0:
		_radio_left = 0.0  # Answered.
		return
	_radio_left -= delta
	if radio_call != ceili(_radio_left):
		radio_call = ceili(_radio_left)
	if _radio_left <= 0.0:
		radio_call = -1
		radio_unanswered.emit()


func _can_see(player: Node3D) -> bool:
	# The crew is safe at their own starting spot, so nobody is caught on arrival.
	if player.vitals.using(Role.Power.FADE) or player.is_at_spawn() or player.is_arrested() or player.is_down() or _ignored.get(player.name.to_int(), 0.0) > 0.0:
		return false
	var offset := player.global_position - global_position
	var flat := Vector3(offset.x, 0, offset.z)
	# The police know every guard by name, so a uniform is no use against them.
	if not arrests and state != State.CHASE and player.heist.fools(player, offset.length()):
		return false
	if state != State.CHASE and player.heist.tolerates(player):
		return false
	var dark: bool = in_dark and not player.net_torch
	if offset.length() > sight_range * (sight_in_dark if dark else 1.0):
		return false
	var in_cone := (-global_basis.z).angle_to(flat) <= deg_to_rad(sight_angle / 2.0)
	# Once chasing, the guard keeps track of someone right next to them.
	if not in_cone and not (state == State.CHASE and flat.length() < 2.0):
		return false
	return _has_line_to(player.head.global_position) \
			or _has_line_to(player.global_position + Vector3.UP * 0.6)


func _has_line_to(point: Vector3) -> bool:
	if SmokeBomb.blocks(get_tree(), global_position + Vector3.UP * EYE_HEIGHT, point):
		return false
	var query := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * EYE_HEIGHT, point, BLOCKS_SIGHT)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# --- Decisions ---

func _enter(new_state: State) -> void:
	var old_state := state
	state = new_state
	_in_sight_for = 0.0
	_state_time = 0.0
	_look_time = 0.0
	_stuck_time = 0.0
	_unseen_for = 0.0
	_look_yaw = rotation.y
	if state != old_state:
		state_changed.emit(old_state, state)


func _think(delta: float) -> void:
	_state_time += delta
	var spotted := _most_noticed_visible()
	if state == State.CHASE:
		_chase(spotted, delta)
	elif spotted and noticed[spotted.name.to_int()] >= 1.0:
		_target_id = spotted.name.to_int()
		_goal = spotted.global_position
		spotted.heist.blow_cover(spotted)
		_enter(State.CHASE)
	elif spotted and noticed[spotted.name.to_int()] >= SUSPICIOUS_AT:
		_goal = spotted.global_position
		if state != State.SUSPICIOUS:
			_enter(State.SUSPICIOUS)
	elif state == State.SEARCH and _state_time > search_time:
		_enter(State.PATROL)


func _chase(spotted: Node3D, delta: float) -> void:
	var target := _player(_target_id)
	if _target_id not in _visible_ids and spotted and noticed[spotted.name.to_int()] >= 1.0:
		target = spotted
		_target_id = spotted.name.to_int()
	if target and _target_id in _visible_ids:
		_unseen_for = 0.0
		var was_in_sight_for := _in_sight_for
		_in_sight_for += delta
		if was_in_sight_for < radio_time and _in_sight_for >= radio_time:
			radioed.emit()
		_goal = target.global_position
		var offset := target.global_position - global_position
		if may_shoot:
			_shoot_at(target, delta)
			return
		if Vector2(offset.x, offset.z).length() < CATCH_DISTANCE and absf(offset.y) < 1.4:
			ignore(_target_id, 3.0)
			_enter(State.SEARCH)
			caught.emit(target)
		return
	_unseen_for += delta
	_in_sight_for = 0.0
	_aim_time = 0.0
	if target and not target.is_at_spawn() and _unseen_for < chase_memory:
		_goal = target.global_position
	elif _unseen_for > 6.0:
		_enter(State.SEARCH)


func _shoot_at(target: Node3D, delta: float) -> void:
	var distance := global_position.distance_to(target.global_position)
	_shock_in -= delta
	if unit == Unit.SPARK and distance < SHOCK_RANGE and _shock_in <= 0.0 and _aim_time > 0.9:
		_shock_in = SHOCK_PAUSE
		target.vitals.shock(SHOCK_TIME)
		_show_shock.rpc(target.global_position + Vector3.UP * 1.1)
		return
	_aim_time += delta
	_next_shot -= delta
	if _aim_time < 0.7 or _next_shot > 0.0 or distance > shoot_range:
		return
	if _shots_left <= 0:
		_shots_left = burst
	_shots_left -= 1
	_next_shot = shot_time if _shots_left > 0 else burst_pause * randf_range(0.8, 1.3)
	# Running, crouching and keeping your distance all help.
	var speed: float = Vector2(target.velocity.x, target.velocity.z).length() if target.is_multiplayer_authority() \
			else target.ground_speed()
	var chance := clampf(0.8 - distance * 0.03 - speed * 0.05 - (0.12 if target.crouching else 0.0), 0.12, 0.75)
	var aim: Vector3 = target.head.global_position + Vector3.DOWN * 0.35
	var struck := randf() < chance
	if not struck:
		aim += Vector3(randf_range(-0.7, 0.7), randf_range(-0.2, 0.7), randf_range(-0.7, 0.7))
	_show_shot.rpc(aim)
	if struck:
		target.vitals.take_damage(shot_damage, global_position)


@rpc("authority", "call_local", "unreliable")
func _show_shock(at: Vector3) -> void:
	var from := global_position + Vector3.UP * 1.45 - global_basis.z * 0.5
	Sound.play_at(&"zap", from)
	rig.kick(2.0)
	for i in 3:
		var bend := from.lerp(at, 0.5) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), randf_range(-0.4, 0.4))
		ShotEffects.tracer(get_parent(), from, bend, Color(1, 0.8, 0.4))
		ShotEffects.tracer(get_parent(), bend, at, Color(1, 0.8, 0.4))


@rpc("authority", "call_local", "unreliable")
func _show_shot(at: Vector3) -> void:
	var muzzle := global_position + Vector3.UP * 1.45 - global_basis.z * 0.6
	Sound.play_at(&"shot_rifle" if arrests else &"shot_pistol", muzzle, -2.0, randf_range(0.9, 1.0))
	ShotEffects.flash(rig)
	rig.kick(1.4)
	var beyond := muzzle + (at - muzzle) * 1.6
	ShotEffects.tracer(get_parent(), muzzle, beyond, Color(1, 0.35, 0.25))
	ShotEffects.near_miss(self, muzzle, beyond)


func _most_noticed_visible() -> Node3D:
	var best := 0
	for id in _visible_ids:
		if best == 0 or noticed[id] > noticed[best]:
			best = id
	return _player(best)


# --- Movement ---

func _move(delta: float) -> void:
	match state:
		State.PATROL:
			if _walk_to(_route[_point].global_position, patrol_speed * (edgy_speed if on_edge else 1.0), delta):
				_look_around(delta)
				if _look_time > pause_time * patience * (edgy_pause if on_edge else 1.0):
					_next_point()
			elif _stuck_time > 2.0:
				_next_point()
		State.SUSPICIOUS:
			if _walk_to(_goal, suspicious_speed, delta) or _stuck_time > 2.0:
				_enter(State.SEARCH)
		State.CHASE:
			if may_shoot and _target_id in _visible_ids and global_position.distance_to(_goal) < shoot_range * 0.55:
				_stop(delta)
				_face(_goal - global_position, delta)
			elif _walk_to(_goal, chase_speed, delta):
				if _unseen_for > chase_memory:
					_enter(State.SEARCH)
				else:
					_face(_goal - global_position, delta)
		State.ERRAND:
			_errand_left -= delta
			if _errand_left <= 0.0:
				_enter(State.PATROL)
			elif _walk_to(_goal, suspicious_speed, delta) or _stuck_time > 2.0:
				_stop(delta)
				rotation.y = lerp_angle(rotation.y, _errand_yaw, 1.0 - exp(-6.0 * delta))
		State.SEARCH:
			_stop(delta)
			_look_around(delta)
		State.BROKEN:
			_stop(delta)
			_state_time += delta
		State.STUNNED:
			_stop(delta)
			_state_time += delta
			if _state_time > _down_for:
				_enter(State.SEARCH)
		State.LEAVE:
			if _walk_to(_goal, suspicious_speed, delta) or _state_time > 40.0:
				queue_free()
			_state_time += delta
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _next_point() -> void:
	_point = (_point + 1) % _route.size()
	_look_time = 0.0
	_stuck_time = 0.0


## Returns true once the guard is as close as they can get.
func _walk_to(goal: Vector3, speed: float, delta: float) -> bool:
	# Just after loading, only some levels can be walked on, and the closest
	# floor may be in another building. Then keep asking.
	if _walking_to.distance_to(goal) > 0.2 or agent.target_position.distance_to(goal) > 6.0:
		_walking_to = goal
		# Aim for the floor below. A noise can come from higher up, and the
		# guard would circle under it without ever arriving.
		agent.target_position = NavigationServer3D.map_get_closest_point(
				agent.get_navigation_map(), goal)
	if agent.is_navigation_finished():
		_stop(delta)
		return true
	var direction := agent.get_next_path_position() - global_position
	direction.y = 0.0
	direction = ElbowRoom.around(self, direction.normalized(), global_position.distance_to(goal))
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	_face(direction, delta)
	_look_yaw = rotation.y
	_look_time = 0.0
	_stuck_time = _stuck_time + delta if get_real_velocity().length() < speed * 0.2 else 0.0
	return false


func _stop(_delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _look_around(delta: float) -> void:
	_look_time += delta
	var yaw := _look_yaw + deg_to_rad(60.0) * sin(_look_time * 2.5)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-6.0 * delta))


func _face(direction: Vector3, delta: float) -> void:
	if Vector2(direction.x, direction.z).length() > 0.05:
		var yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-8.0 * delta))


func _players() -> Array[Node]:
	return get_tree().get_nodes_in_group("players").filter(
			func(p: Node) -> bool: return not p.is_queued_for_deletion())


func _player(id: int) -> Node3D:
	for player in _players():
		if player.name.to_int() == id:
			return player
	return null
