class_name FirstPersonArms
extends Node3D
## What a player holds and shoots. It sits under the camera.
##
## The player's own machine aims, shows the shot at once and tells the host.
## The host checks it, works out what was hit and tells everyone else.

## For the HUD, on the player's own machine.
signal hit(broke: bool)

enum Hands { EMPTY, MAIN, SIDEARM }

const HITS := 1 | 8  # World and guards. Shots go through glass and teammates.
const RANGE := 80.0
const HIP := Vector3(0.17, -0.2, -0.36)
const DRAW_TIME := 0.35
## Part of a kick the weapon comes back from by itself.
const RECOVERY := 0.65
const MASK_TIME := 0.95
## Uses that take a push instead of a reach.
const ROUGH: Array[StringName] = [&"shove", &"kick", &"smash", &"unjam"]

# Sent to everyone by the player's MultiplayerSynchronizer.
@export var net_hands := Hands.EMPTY

## This player's own machine only: weapon id -> [in the magazine, spare].
var ammo := {}
var reloading := 0.0
var aiming := false
## Gadgets left. The host has the last word.
var gadgets_left := 0

## How far off the next shot may go, on top of the weapon's own spread, in
## degrees. The crosshair shows it.
var bloom := 0.0

var _next_shot := 0.0
var _drawn_for := 1.0
var _swing := 0.0
var _swing_way := 1.0
var _aim := 0.0
var _bob := 0.0
var _view: ViewWeapon
var _hands: FirstPersonHands
# Springs: [value, speed]. Back, up, turn and roll of the weapon after a shot.
var _back := [0.0, 0.0]
var _up := [0.0, 0.0]
var _turn := [0.0, 0.0]
var _roll := [0.0, 0.0]
var _dip := [0.0, 0.0]
## The part of the kick that the camera still has to come back from.
var _climb := Vector2.ZERO
var _lag := Vector2.ZERO
var _last_look := Vector2.ZERO
var _sprint := 0.0
## 1 while they dance.
var _dance := 0.0
var _low := 0.0
var _was_falling := 0.0
var _masking := -1.0
var _mask_on := false
var _visor: Node3D
var _throwing := -1.0
var _thrown: Node3D
var _pointing := -1.0
var _gestures := HandGestures.new()
var _power_was := false
var _torch_was := false
var _grabbing := -1.0
var _busy := 0.0
var _busy_kind := 0
var _tool: Node3D
var _clock := 0.0
var _strap := 0.0
var _views := {}
var _shown: StringName
var _held: Node3D
var _held_id: StringName
var _host_ready_at := 0
var _supplies := []

@onready var player: CharacterBody3D = owner
@onready var camera: Camera3D = get_parent()


func _ready() -> void:
	set_process(is_multiplayer_authority())
	if is_multiplayer_authority():
		_hands = FirstPersonHands.new()
		add_child(_hands)
		_hands.setup(player.slot)
		_hands.tint(player.COLORS[player.slot % player.COLORS.size()])
		_visor = _hands.make_visor()
		add_child(_visor)
		_visor.hide()
		owner.get_node("Vitals").hurt.connect(_flinch)


## [main, sidearm, gadget] ids.
func loadout() -> Array[StringName]:
	return player.heist.loadout_of(player.name.to_int())


func id_in(hands: Hands) -> StringName:
	return &"" if hands == Hands.EMPTY else loadout()[hands - 1]


## The weapon in this player's hands, or null.
func weapon() -> Weapon:
	return Weapons.find(id_in(net_hands))


func gadget() -> Weapon:
	return Weapons.find(loadout()[Weapon.Slot.GADGET])


## Whether a shield stops something coming from there.
func blocks(from: Vector3) -> bool:
	var held := weapon()
	if held == null or not held.is_shield:
		return false
	var offset := from - player.global_position
	offset.y = 0.0
	return (-player.global_basis.z).angle_to(offset) < deg_to_rad(75.0)


func move_speed() -> float:
	var held := weapon()
	return 1.0 if held == null else held.move_speed * (0.65 if aiming else 1.0)


func spare_of(id: StringName) -> int:
	return roundi(Weapons.find(id).spare * player.role().spare_ammo)


## How long this player takes to load what they hold.
func reload_time(held: Weapon) -> float:
	return held.reload_time * player.role().reload_time


## Full magazines and pockets. Runs when a heist starts.
func restock() -> void:
	ammo.clear()
	for id in loadout().slice(0, 2):
		ammo[id] = [Weapons.find(id).magazine, spare_of(id)]
	gadgets_left = gadget().uses + player.role().extra_gadgets
	net_hands = Hands.EMPTY
	reloading = 0.0
	bloom = 0.0
	for view: ViewWeapon in _views.values():
		view.settle(true)


## Pulls the visor over their face, or off again.
func show_mask(on: bool) -> void:
	_masking = 0.0
	_mask_on = on
	player.act_out.rpc(player.Act.MASK)


## A quick use of something: the left hand goes out and closes.
func show_grab(what := &"") -> void:
	if what in ROUGH:
		_gestures.play(&"shove")
	else:
		_grabbing = 0.0
	player.act_out.rpc(player.Act.GRAB)


## They called out: the left hand points.
func show_shout() -> void:
	_pointing = 0.0
	player.act_out.rpc(player.Act.SHOUT)


## Called by the host on the player's own machine. `part` of the spare ammo.
@rpc("any_peer", "call_local", "reliable")
func refill(part: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	for id: StringName in ammo:
		var full := spare_of(id)
		ammo[id][1] = mini(ammo[id][1] + ceili(full * part), full)
	Sound.play(&"reload")


# --- On the player's own machine ---

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or not _can_fight():
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_draw(Hands.SIDEARM if net_hands == Hands.MAIN else Hands.MAIN)


func _can_fight() -> bool:
	return player.has_control() and player.can_act() and not player.vitals.shocked


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_update_local(delta)
	else:
		_update_held()


func _update_local(delta: float) -> void:
	var playing: bool = player.can_act() or player.heist.is_playing(player.name.to_int())
	# Full pockets on every new heist, and in the hideout after every new pick.
	var supplies := [playing, player.heist.started, loadout() if player.heist.in_hideout() else []]
	if supplies != _supplies:
		_supplies = supplies
		restock()
	_next_shot -= delta
	_drawn_for += delta / player.role().swap_time
	var loot: Node3D = player.carried_loot()
	if not playing or not player.can_act() or (loot and loot.is_safe):
		net_hands = Hands.EMPTY
	elif loot and net_hands == Hands.MAIN:
		_draw(Hands.SIDEARM)  # A bag only leaves one hand free.
	var held := weapon()
	if reloading > 0.0:
		reloading -= delta
		if held == null:
			reloading = 0.0
			_view_of(id_in(net_hands)).settle(true) if net_hands != Hands.EMPTY else null
		elif reloading <= 0.0:
			_finish_reload()
	aiming = false
	bloom = maxf(bloom - delta * (5.0 + bloom * 3.0), 0.0)
	if not _can_fight() or player.interactor.holding or _masking >= 0.0:
		return
	if Input.is_action_just_pressed("weapon_main"):
		_draw(Hands.MAIN)
	elif Input.is_action_just_pressed("weapon_sidearm"):
		_draw(Hands.SIDEARM)
	elif Input.is_action_just_pressed("holster"):
		_draw(Hands.EMPTY)
	if Input.is_action_just_pressed("gadget") and gadgets_left > 0 and _throwing < 0.0:
		_throwing = 0.0
		Sound.play(&"throw")
		player.act_out.rpc(player.Act.THROW)
		_request_gadget.rpc_id(1, -camera.global_basis.z)
	if held == null:
		if Input.is_action_just_pressed("fire"):
			_draw(Hands.MAIN)
		return
	aiming = Input.is_action_pressed("aim") and held.zoom > 1.0 and reloading <= 0.0
	if Input.is_action_just_pressed("reload"):
		_start_reload()
	var pulled := Input.is_action_pressed("fire") if held.automatic else Input.is_action_just_pressed("fire")
	if pulled and reloading > 0.0 and held.one_by_one and ammo[id_in(net_hands)][0] > 0:
		reloading = 0.0  # Enough shells for now.
		_view.settle(true)
	if pulled and _next_shot <= 0.0 and reloading <= 0.0 and _drawn_for > DRAW_TIME:
		_fire(held)


func _draw(hands: Hands) -> void:
	var loot: Node3D = player.carried_loot()
	if loot and (loot.is_safe or hands == Hands.MAIN):
		return
	if hands == net_hands:
		return
	if reloading > 0.0 and _view:
		_view.settle(ammo.get(_shown, [1])[0] > 0)
	net_hands = hands
	reloading = 0.0
	_drawn_for = 0.0
	if hands != Hands.EMPTY:
		Sound.play(&"draw")


func _start_reload() -> void:
	var id := id_in(net_hands)
	var held := weapon()
	if reloading > 0.0 or held.magazine == 0 or ammo[id][0] >= held.magazine or ammo[id][1] <= 0:
		return
	reloading = reload_time(held)
	player.act_out.rpc(player.Act.RELOAD, reloading)
	if _shown == id and _view:
		_view.start_reload()


func _finish_reload() -> void:
	var id := id_in(net_hands)
	var moved := mini(weapon().magazine - ammo[id][0], ammo[id][1])
	if weapon().one_by_one:
		moved = mini(moved, 1)
	ammo[id][0] += moved
	ammo[id][1] -= moved
	if _view:
		_view.settle(true)
	if weapon().one_by_one:
		_start_reload()


func _fire(held: Weapon) -> void:
	var id := id_in(net_hands)
	_next_shot = held.fire_time
	if held.reach > 0.0:
		_swing = 1.0
		player.act_out.rpc(player.Act.SWING)
		_swing_way = -_swing_way
	elif ammo[id][0] <= 0:
		if ammo[id][1] > 0:
			_start_reload()
		else:
			Sound.play(&"empty")
			_next_shot = 0.3
		return
	else:
		ammo[id][0] -= 1
	var directions := PackedVector3Array()
	var spread := deg_to_rad(spread_now())
	for i in held.pellets:
		var stray := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * spread
		directions.append(-camera.global_basis.z.rotated(camera.global_basis.x, stray.y)
				.rotated(camera.global_basis.y, stray.x).normalized())
	var from := camera.global_position
	_show_shots(held, from, directions)
	_request_fire.rpc_id(1, net_hands, from, directions)
	if held.reach <= 0.0:
		_recoil(held)


## How far a shot may stray now, in degrees.
func spread_now() -> float:
	var held := weapon()
	if held == null:
		return 0.0
	var moving := Vector2(player.velocity.x, player.velocity.z).length() / 3.5
	var wide := held.spread * (1.0 + 0.5 * minf(moving, 1.5)) + bloom
	if not player.is_on_floor():
		wide += 2.5
	return wide * player.role().spread * (0.35 if aiming else 1.0) * (0.8 if player.crouching else 1.0)


## Kicks the weapon and the view. Most of it comes back by itself.
func _recoil(held: Weapon) -> void:
	var steady := (0.7 if aiming else 1.0) * (0.8 if player.crouching else 1.0)
	var power: float = held.recoil * steady * player.role().recoil
	_back[1] += 0.55 + power * 0.42
	_up[1] += 0.9 + power * 1.15
	_turn[1] += randf_range(-0.5, 0.5) * power
	_roll[1] += randf_range(-1.0, 1.0) * (0.5 + power * 0.8)
	bloom = minf(bloom + held.recoil * 0.45 * player.role().recoil, 4.0)
	var kick: Vector2 = Vector2(randf_range(-0.28, 0.28) + held.drift * 0.3, 0.55) * power
	_climb += kick * RECOVERY
	_turn_view(kick)
	if _view:
		_view.shoot()
	if held.throws_casings:
		Casing.eject(_view, Vector3(0.025, 0.045, -0.05))


## In degrees: right and up.
func _turn_view(by: Vector2) -> void:
	player.head.rotation.x = clampf(player.head.rotation.x + deg_to_rad(by.y), deg_to_rad(-89), deg_to_rad(89))
	player.rotate_y(-deg_to_rad(by.x))


## Shows a shot on this machine. Finds what it hits by itself.
func _show_shots(held: Weapon, from: Vector3, directions: PackedVector3Array) -> void:
	Sound.play_at(held.sound, player.head.global_position, 0.0, randf_range(0.95, 1.05))
	var muzzle: Node3D = null
	var model := _view if is_multiplayer_authority() else _held
	if model:
		muzzle = model.find_child("Muzzle", true, false)
	if not is_multiplayer_authority() and held.reach <= 0.0:
		player.rig.kick(clampf(held.recoil * 0.5, 0.4, 1.6))
	if held.reach <= 0.0 and muzzle and held.is_loud():
		ShotEffects.flash(muzzle, 1.6 if held.pellets > 1 else 1.0)
	for direction in directions:
		var found := cast(from, direction, held.reach if held.reach > 0.0 else RANGE)
		var end: Vector3 = found.position if found else from + direction * RANGE
		if held.reach <= 0.0 and muzzle:
			ShotEffects.tracer(player.get_parent(), muzzle.global_position, end)
		if found:
			ShotEffects.impact(player.get_parent(), end, found.normal, found.collider.is_in_group("guards"))


## What a shot hits first. Guards on the floor don't stop it.
func cast(from: Vector3, direction: Vector3, reach: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * reach, HITS)
	var skip: Array[RID] = [player.get_rid()]
	for guard in get_tree().get_nodes_in_group("guards"):
		if guard.is_down():
			skip.append(guard.get_rid())
	query.exclude = skip
	return get_world_3d().direct_space_state.intersect_ray(query)


# --- On the host ---

@rpc("authority", "call_local", "reliable")
func _request_fire(hands: Hands, from: Vector3, directions: PackedVector3Array) -> void:
	if not multiplayer.is_server() or hands not in [Hands.MAIN, Hands.SIDEARM] or not player.can_act():
		return
	var held := Weapons.find(id_in(hands))
	var now := Time.get_ticks_msec()
	if directions.is_empty() or directions.size() > held.pellets or not from.is_finite() \
			or from.distance_to(player.global_position + Vector3.UP * 1.2) > 3.0 or now < _host_ready_at:
		return
	# A little slack, because messages bunch up on the way here.
	_host_ready_at = maxi(_host_ready_at, now - 150) + int(held.fire_time * 850.0)
	var struck := {}
	for direction in directions:
		if not direction.is_finite() or direction.length() < 0.5:
			continue
		var found := cast(from, direction.normalized(), held.reach if held.reach > 0.0 else RANGE)
		if found and found.collider.has_method("take_hit"):
			var worked: int = found.collider.take_hit(player, held, found.position)
			struck[found.collider] = maxi(struck.get(found.collider, 0), worked)
	var best := 0
	for thing in struck:
		best = maxi(best, struck[thing])
	if best > 0:
		_confirm_hit.rpc_id(player.name.to_int(), best > 1)
	if player.heist.started:
		if held.reach <= 0.0:
			player.heist.tally(player, "shots")
			player.heist.tally(player, "hits", mini(best, 1))
		player.heist.on_shot(player, held)
	for id in multiplayer.get_peers():
		if id != player.name.to_int():
			_show_others.rpc_id(id, hands, from, directions)
	if not is_multiplayer_authority():
		_show_shots(held, from, directions)


@rpc("any_peer", "call_remote", "unreliable")
func _show_others(hands: Hands, from: Vector3, directions: PackedVector3Array) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		_show_shots(Weapons.find(id_in(hands)), from, directions)


@rpc("any_peer", "call_local", "unreliable")
func _confirm_hit(broke: bool) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		Sound.play(&"hit_break" if broke else &"hit")
		hit.emit(broke)


@rpc("any_peer", "call_local", "unreliable")
func show_block() -> void:
	if multiplayer.get_remote_sender_id() == 1:
		Sound.play_at(&"shield_hit", player.global_position + Vector3.UP)


@rpc("authority", "call_local", "reliable")
func _request_gadget(direction: Vector3) -> void:
	if not multiplayer.is_server() or not player.can_act() or not direction.is_finite():
		return
	if player.heist.use_gadget(player, direction.normalized()):
		_used_gadget.rpc_id(player.name.to_int())


@rpc("any_peer", "call_local", "reliable")
func _used_gadget() -> void:
	if multiplayer.get_remote_sender_id() == 1:
		gadgets_left -= 1


# --- What it looks like ---

## Others see the weapon in the player's hand.
func _update_held() -> void:
	var id := id_in(net_hands)
	if player.is_arrested() or player.is_down():
		id = &""
	if id == _held_id:
		return
	_held_id = id
	_held = player.rig.hold(Weapons.find(id).model if id else null)


## The player sees their own hands and weapon.
func _process(delta: float) -> void:
	_clock += delta
	var held := weapon()
	var id := id_in(net_hands)
	if id != _shown:
		_shown = id
		if _view:
			_view.hide()
		_view = _view_of(id) if id else null
		if _view:
			_view.show()
	_aim = move_toward(_aim, 1.0 if aiming else 0.0, delta * 6.0)
	var eased := smoothstep(0.0, 1.0, _aim)
	var view: float = Settings.get_value("field_of_view")
	camera.fov = view / lerpf(1.0, held.zoom if held else 1.0, eased) + _sprint * 4.0
	_come_back(delta)
	_move_view(delta)
	for spring: Array in [_back, _up, _turn, _roll]:
		_spring(spring, 190.0, 17.0, delta)
	_spring(_dip, 120.0, 15.0, delta)
	_gesture(delta)
	_show_all(held, eased, delta)


## Recoil the player has not pulled down wears off.
func _come_back(delta: float) -> void:
	if _next_shot > 0.0 and weapon() and weapon().automatic and Input.is_action_pressed("fire"):
		return
	var back := _climb * (1.0 - exp(-7.0 * delta))
	_climb -= back
	_turn_view(-back)


static func _spring(spring: Array, pull: float, drag: float, delta: float) -> void:
	var step := minf(delta, 0.033)
	spring[1] += (-pull * spring[0] - drag * spring[1]) * step
	spring[0] += spring[1] * step


## Steps, landings and turning.
func _move_view(delta: float) -> void:
	var motion: float = Settings.get_value("camera_motion") / 100.0
	var speed := Vector2(player.velocity.x, player.velocity.z).length() if player.is_on_floor() else 0.0
	_bob += delta * minf(speed, 7.0) * 1.85
	if player.is_on_floor() and _was_falling < -3.0:
		_dip[1] += maxf(_was_falling, -9.0) * 0.16
	_was_falling = 0.0 if player.is_on_floor() else player.velocity.y
	var running: float = 1.0 if speed > 4.6 and not aiming else 0.0
	_sprint = move_toward(_sprint, running, delta * 5.0)
	_dance = move_toward(_dance, 1.0 if player.is_dancing() else 0.0, delta * 2.5)
	var side: float = player.velocity.dot(player.global_basis.x)
	var amount := minf(speed / 3.5, 1.7) * motion * (1.0 - _aim * 0.8)
	camera.position = Vector3(cos(_bob) * 0.012 * amount, (-absf(sin(_bob)) * 0.022) * amount + _dip[0] * motion, 0)
	if _dance > 0.0:
		var beat: float = player.heist.site.party.beat() if player.heist.site.party else 0.0
		camera.position += Vector3(sin(beat * PI / 2.0) * 0.022, -absf(sin(beat * PI)) * 0.03, 0) * _dance * motion
	camera.rotation.x = deg_to_rad(_up[0] * 9.0 * motion) + _dip[0] * 0.35 * motion
	player.sway = -side * 0.0045 * motion + _roll[0] * 0.05 * motion + sin(_bob) * 0.004 * _sprint * motion
	var look := Vector2(player.rotation.y, player.head.rotation.x)
	var turned := Vector2(angle_difference(_last_look.x, look.x), look.y - _last_look.y)
	_last_look = look
	_lag = (_lag + turned * 0.55).limit_length(0.09)
	_lag *= exp(-9.0 * delta)


func _show_all(held: Weapon, eased: float, delta: float) -> void:
	var at := _weapon_pose(held, eased, delta)
	var down: bool = player.is_down()
	var arrested: bool = player.is_arrested()
	var shows := [false, false]
	var wrists := [Transform3D(FirstPersonHands.GRIP.basis, Vector3(0.24, -0.62, 0.0)), Transform3D(FirstPersonHands.SUPPORT.basis, Vector3(-0.24, -0.62, 0.0))]
	var curls := [0.55, 0.55]
	var trigger := -1.0
	if _view:
		_view.transform = at
		var reload := 1.0 - clampf(reloading / reload_time(held), 0.0, 1.0) if reloading > 0.0 else -1.0
		var left := _view.update(delta, reload, ammo.get(_shown, [1])[0] == 0)
		wrists = [at * FirstPersonHands.GRIP, at * left[0]]
		curls = [0.85, left[1]]
		trigger = 1.0 if _next_shot > 0.0 and held.reach <= 0.0 else 0.0
		shows = [true, true]
	elif _dance > 0.02 and player.heist.site.party:
		# Fists that go up and down on the beat, one after the other.
		var beat: float = player.heist.site.party.beat()
		for i in 2:
			var way := 1.0 if i == 0 else -1.0
			var pump := absf(sin((beat + i) * PI / 2.0))
			var up := Vector3(way * 0.21, lerpf(-0.62, -0.3 + pump * 0.13, smoothstep(0.0, 1.0, _dance)), -0.42 - pump * 0.05)
			wrists[i] = Transform3D(fist(way) * Basis(Vector3.RIGHT, 0.5 - pump * 0.45), up)
			curls[i] = 1.0
			shows[i] = true
	elif _sprint > 0.02:
		# Arms that pump while running.
		for i in 2:
			var way := 1.0 if i == 0 else -1.0
			var pump := sin(_bob + (PI if i else 0.0))
			wrists[i] = Transform3D(fist(way) * Basis(Vector3.RIGHT, pump * 0.35),
					Vector3(0.21 * way, -0.27 - (1.0 - _sprint) * 0.35 + pump * 0.06, -0.37 - pump * 0.08))
			curls[i] = 0.95
		shows = [true, true]
	_carry(wrists, curls, shows, delta)
	_work(wrists, curls, shows, delta)
	_act(wrists, curls, shows, delta)
	_gestures.apply(wrists, curls, shows)
	if arrested:
		for i in 2:
			var way := 1.0 if i == 0 else -1.0
			wrists[i] = Transform3D(palm_out(way), Vector3(0.06 * way, -0.24 + sin(_clock * 1.4) * 0.004, -0.4))
			curls[i] = 0.35
		shows = [true, true]
	elif down:
		wrists[1] = Transform3D(FirstPersonHands.FORE.basis * Basis(Vector3.RIGHT, 0.5), Vector3(-0.12, -0.2 + sin(_clock * 2.2) * 0.012, -0.36))
		curls[1] = 0.25
		shows = [false, true]
	_hands.visible = shows[0] or shows[1]
	if _hands.visible:
		_hands.reach(FirstPersonHands.Which.RIGHT, wrists[0] if shows[0] else Transform3D(Basis.IDENTITY, Vector3(0.3, -1.4, 0.4)), curls[0], trigger)
		_hands.reach(FirstPersonHands.Which.LEFT, wrists[1] if shows[1] else Transform3D(Basis.IDENTITY, Vector3(-0.3, -1.4, 0.4)), curls[1])


static func fist(way: float) -> Basis:
	# Knuckles ahead, thumb up.
	return Basis(Vector3(way, 0, 0), Vector3(0, 0.35, -0.94).normalized(), Vector3(way, 0, 0).cross(Vector3(0, 0.35, -0.94).normalized()))


static func palm_out(way: float) -> Basis:
	var fingers := Vector3(-0.25 * way, 0.95, -0.15).normalized()
	var back := Vector3(0, 0.15, 1).slide(fingers).normalized()
	return Basis(back * way, fingers, (back * way).cross(fingers))


## Beside the face, palm towards it, fingers up.
static func palm_in(way: float) -> Basis:
	var fingers := Vector3(-0.35 * way, 0.9, -0.25).normalized()
	var back := Vector3(0.55 * way, 0.1, -0.85).slide(fingers).normalized()
	return Basis(back * way, fingers, (back * way).cross(fingers))


## The small gestures nothing depends on.
func _gesture(delta: float) -> void:
	var on: bool = player.vitals.power_left > 0 or player.vitals.power_wait > 0
	if on and not _power_was and player.can_act():
		_gestures.play(player.role_id())
		player.act_out.rpc(player.Act.POWER)
	_power_was = on
	if player.net_torch != _torch_was and _gestures.playing == &"":
		_gestures.play(&"tap")
	_torch_was = player.net_torch
	var busy: bool = player.velocity.length() > 0.3 or aiming or reloading > 0.0 or _next_shot > 0.0 or _lag.length() > 0.02 \
			or player.interactor.holding != null or player.is_carrying() or not player.can_act() or player.vitals.health < 40.0 \
			or _grabbing >= 0.0 or _pointing >= 0.0 or _throwing >= 0.0 or _masking >= 0.0 or _drawn_for < 1.0
	_gestures.update(delta, busy, _view != null)
	if (aiming or _next_shot > 0.0 or reloading > 0.0) and _gestures.playing:
		_gestures.stop()


## Being hit knocks the weapon aside.
func _flinch(amount: float) -> void:
	var hard := clampf(amount / 20.0, 0.35, 1.4)
	_roll[1] += (3.2 if randf() < 0.5 else -3.2) * hard
	_turn[1] += randf_range(-2.0, 2.0) * hard
	_back[1] += 1.1 * hard
	_dip[1] -= 0.35 * hard


## Where the weapon is this moment.
func _weapon_pose(held: Weapon, eased: float, delta: float) -> Transform3D:
	if held == null:
		return Transform3D.IDENTITY
	var motion: float = 0.4 + 0.6 * Settings.get_value("camera_motion") / 100.0
	var steady := 1.0 - eased * 0.88
	var speed := minf(Vector2(player.velocity.x, player.velocity.z).length() / 3.5, 1.7)
	var at := HIP.lerp(Vector3(0, -_view.marker("Sight").y, -0.3), eased)
	var turn := Vector3.ZERO
	# Walking swings it in an eight. Standing still it breathes.
	at += Vector3(cos(_bob) * 0.011, -absf(sin(_bob)) * 0.013, 0) * speed * steady * motion
	turn += Vector3(sin(_bob * 2.0) * 0.008, cos(_bob) * 0.016, cos(_bob) * 0.022) * speed * steady * motion
	at += Vector3(sin(_clock * 0.9) * 0.0016, sin(_clock * 1.7) * 0.0026, 0) * steady
	# It trails behind when they turn.
	at += Vector3(_lag.x * 0.22, -_lag.y * 0.16, 0) * steady
	turn += Vector3(-_lag.y * 1.1, -_lag.x * 1.3, _lag.x * 1.5) * steady
	var side: float = player.velocity.dot(player.global_basis.x) / 3.5
	turn.z -= side * 0.05 * steady
	at.y += _dip[0] * 0.35
	# The shot.
	at.z += _back[0] * 0.55
	at.y += _up[0] * 0.05 * steady
	turn += Vector3(_up[0] * (0.95 - 0.5 * eased), _turn[0] * 0.7, _roll[0] * 0.55)
	# Across the chest while running.
	var run := smoothstep(0.0, 1.0, _sprint) * (0.0 if reloading > 0.0 else 1.0)
	at += Vector3(-0.07 if _view.two_handed else -0.02, -0.06, 0.08) * run
	at += Vector3(cos(_bob) * 0.03, absf(sin(_bob)) * -0.02, 0) * run * motion
	turn += (Vector3(-0.35, 0.75, 0.3) if _view.two_handed else Vector3(-0.75, 0.1, 0.0)) * run
	# Out of the way for whatever else the hands do.
	var aside: bool = (player.interactor.holding != null and player.interactor.holding.hold_time > 0.0) or _masking >= 0.0 or _throwing >= 0.0 or _gestures.takes_both_hands()
	_low = move_toward(_low, 1.0 if aside else 0.0, delta * 5.5)
	var rising := 1.0 - smoothstep(0.0, DRAW_TIME, _drawn_for)
	var hidden := maxf(smoothstep(0.0, 1.0, _low), rising)
	at += Vector3(0.05, -0.34, 0.06) * hidden
	turn += Vector3(-0.95, 0.25, 0.35 * rising) * hidden
	if reloading > 0.0:
		var p := 1.0 - reloading / reload_time(held)
		var tilt := 1.0 if held.one_by_one else smoothstep(0.0, 0.12, p) - smoothstep(0.88, 1.0, p)
		at += Vector3(-0.045, 0.05, 0.02) * tilt
		turn += Vector3(0.28, 0.2, -0.42) * tilt
		if _view.style in [ViewWeapon.Style.MAG, ViewWeapon.Style.BELT]:
			at.y += (sin(clampf((p - 0.58) / 0.09, 0.0, 1.0) * PI) * 0.025)
			turn.z += sin(clampf((p - 0.78) / 0.12, 0.0, 1.0) * PI) * 0.12
		elif _view.style == ViewWeapon.Style.DRUM:
			turn.z += sin(clampf((p - 0.82) / 0.14, 0.0, 1.0) * PI) * 0.7
	if held.is_shield:
		at += Vector3(0.1, -0.1, 0.0)
	_swing = move_toward(_swing, 0.0, delta * 2.6)
	if _swing > 0.0:
		var t := 1.0 - _swing
		var wind := smoothstep(0.0, 0.22, t) - smoothstep(0.22, 0.4, t)
		var hit := smoothstep(0.2, 0.42, t) - smoothstep(0.55, 1.0, t)
		if held.is_shield:
			at += Vector3(-0.12, 0.06, -0.38) * hit + Vector3(0, 0, 0.1) * wind
			turn += Vector3(-0.15, 0.2, 0) * hit
		else:
			at += Vector3(0.1 * _swing_way, 0.14, 0.05) * wind + Vector3(-0.3 * _swing_way, 0.02, -0.26) * hit
			turn += Vector3(0.6, -0.5 * _swing_way, 0.3) * wind + Vector3(-1.5, 0.75 * _swing_way, 0.5) * hit
	return Transform3D(Basis.from_euler(turn), at) * _gestures.weapon_turn()


## One hand on the strap of a bag, or both under the safe.
func _carry(wrists: Array, curls: Array, shows: Array, delta: float) -> void:
	var loot: Node3D = player.carried_loot()
	_strap = move_toward(_strap, 1.0 if loot else 0.0, delta * 4.0)
	if loot == null:
		return
	var in_ := smoothstep(0.0, 1.0, _strap)
	var step := Vector3(cos(_bob) * 0.012, -absf(sin(_bob)) * 0.016, 0)
	if loot.is_safe:
		for i in 2:
			var way := 1.0 if i == 0 else -1.0
			var under := Basis(Vector3(0, way, 0), Vector3(-0.5 * way, 0, -0.866), Vector3(0, way, 0).cross(Vector3(-0.5 * way, 0, -0.866)))
			under = Basis(Vector3(0, -way, 0).slide(under.y).normalized(), under.y, Vector3(0, -way, 0).cross(under.y))
			wrists[i] = Transform3D(under, Vector3(0.2 * way, -0.34 - 0.3 * (1.0 - in_), -0.38) + step)
			curls[i] = 0.35
		shows[0] = true
		shows[1] = true
	else:
		# The left hand holds the strap at the shoulder.
		wrists[1] = Transform3D(fist(-1.0) * Basis(Vector3.RIGHT, 0.7), Vector3(-0.17, -0.25 - 0.3 * (1.0 - in_), -0.27) + step)
		curls[1] = 0.95
		shows[1] = true


## Longer jobs: picking, typing, prying.
func _work(wrists: Array, curls: Array, shows: Array, delta: float) -> void:
	var job: UseOption = player.interactor.holding
	if job:
		_busy_kind = job.hands_used()
	var working := job != null and job.hold_time > 0.0
	_busy = move_toward(_busy, 1.0 if working else 0.0, delta * 5.0)
	_show_tool(_busy > 0.0 and _busy_kind in [UseOption.Hands.PICK, UseOption.Hands.FORCE])
	if _busy <= 0.0:
		return
	var in_ := smoothstep(0.0, 1.0, _busy)
	var rise := Vector3(0, -0.36 * (1.0 - in_), 0.08 * (1.0 - in_))
	shows[0] = true
	shows[1] = true
	var t := _clock
	match _busy_kind:
		UseOption.Hands.FORCE:
			# Leaning on a bar: a slow push, then a jerk.
			var push := pow(absf(sin(t * 3.1)), 3.0)
			wrists[0] = Transform3D(fist(1.0) * Basis(Vector3.RIGHT, -0.3 - push * 0.35), Vector3(0.09, -0.17 - push * 0.05, -0.36 - push * 0.09) + rise)
			wrists[1] = Transform3D(fist(-1.0) * Basis(Vector3.RIGHT, -0.2 - push * 0.3), Vector3(-0.05, -0.23 - push * 0.03, -0.42 - push * 0.09) + rise)
			curls[0] = 0.95
			curls[1] = 0.95
			_tool.transform = Transform3D(Basis.from_euler(Vector3(-1.05 - push * 0.4, 0.12, 0.45)), Vector3(0.05, -0.18 - push * 0.04, -0.5 - push * 0.08) + rise)
		UseOption.Hands.TYPE:
			for i in 2:
				var way := 1.0 if i == 0 else -1.0
				var tap := maxf(sin(t * (15.0 if i else 17.0) + i * 2.0), 0.0) * (1.0 if fmod(t + i * 0.7, 2.3) < 1.7 else 0.0)
				wrists[i] = Transform3D(_flat(way), Vector3(0.085 * way + sin(t * 1.7 + i) * 0.02, -0.17 - tap * 0.012, -0.36) + rise)
				curls[i] = 0.32 + tap * 0.16
		UseOption.Hands.TIE:
			for i in 2:
				var way := 1.0 if i == 0 else -1.0
				var pull := absf(sin(t * 4.0))
				wrists[i] = Transform3D(fist(way) * Basis(Vector3.UP, 0.4 * way), Vector3((0.05 + 0.07 * pull) * way, -0.24, -0.4) + rise)
				curls[i] = 0.8
		UseOption.Hands.HELP:
			for i in 2:
				var way := 1.0 if i == 0 else -1.0
				var press := sin(t * 5.0 + i * PI) * 0.02
				wrists[i] = Transform3D(_flat(way), Vector3(0.06 * way, -0.24 + press, -0.42) + rise)
				curls[i] = 0.2
		_:
			# Two small tools in a lock.
			var turn := sin(t * 2.3) * 0.2 + sin(t * 9.0) * 0.05
			wrists[0] = Transform3D(_flat(1.0) * Basis(Vector3.UP, turn), Vector3(0.075, -0.15 + sin(t * 9.0) * 0.003, -0.34) + rise)
			wrists[1] = Transform3D(_flat(-1.0) * Basis(Vector3.UP, 0.1), Vector3(-0.075, -0.17, -0.34) + rise)
			curls[0] = 0.62
			curls[1] = 0.66
			_tool.transform = Transform3D(Basis.from_euler(Vector3(0.12, 0.35, turn * 2.0)), Vector3(0.02, -0.135, -0.5) + rise)


## Palm down, fingers ahead and slightly in.
static func _flat(way: float) -> Basis:
	var fingers := Vector3(-0.3 * way, 0.1, -0.95).normalized()
	var back := Vector3.UP.slide(fingers).normalized()
	return Basis(back * way, fingers, (back * way).cross(fingers))


func _show_tool(on: bool) -> void:
	if _tool:
		if on and _tool.get_meta("kind") == _busy_kind:
			_tool.show()
			return
		_tool.queue_free()
		_tool = null
	if not on:
		return
	_tool = Node3D.new()
	_tool.set_meta("kind", _busy_kind)
	add_child(_tool)
	if _busy_kind == UseOption.Hands.FORCE:
		var bar: Node3D = Weapons.find(&"crowbar").model.instantiate()
		_tool.add_child(bar)
	else:
		for i in 2:
			var pin := MeshInstance3D.new()
			pin.mesh = BoxMesh.new()
			pin.mesh.size = Vector3(0.004, 0.004, 0.13)
			pin.mesh.material = load("res://assets/surfaces/parts_steel.tres")
			pin.position = Vector3(0.01 - i * 0.03, -i * 0.012, 0.03)
			pin.rotation.y = 0.25 - i * 0.6
			_tool.add_child(pin)
	for mesh: MeshInstance3D in _tool.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.material_override = FirstPersonHands.in_front(mesh.mesh.surface_get_material(0))


## Short things: a throw, a grab, a shout, the visor.
func _act(wrists: Array, curls: Array, shows: Array, delta: float) -> void:
	if _grabbing >= 0.0:
		_grabbing += delta / 0.38
		var out := sin(clampf(_grabbing, 0.0, 1.0) * PI)
		var near: Transform3D = wrists[1] if shows[1] else Transform3D(_flat(-1.0), Vector3(-0.2, -0.5, -0.15))
		wrists[1] = near.interpolate_with(Transform3D(_flat(-1.0), Vector3(-0.06, -0.13, -0.52)), out)
		curls[1] = lerpf(0.15, 0.8, smoothstep(0.35, 0.6, _grabbing))
		shows[1] = true
		if _grabbing >= 1.0:
			_grabbing = -1.0
	if _pointing >= 0.0:
		_pointing += delta / 0.75
		var out := smoothstep(0.0, 0.18, _pointing) - smoothstep(0.7, 1.0, _pointing)
		var near: Transform3D = wrists[1] if shows[1] else Transform3D(_flat(-1.0), Vector3(-0.22, -0.55, -0.1))
		wrists[1] = near.interpolate_with(Transform3D(_flat(-1.0), Vector3(-0.13, -0.1, -0.5)), out)
		curls[1] = 0.12 if out > 0.5 else 0.5
		shows[1] = true
		if _pointing >= 1.0:
			_pointing = -1.0
	if _throwing >= 0.0:
		_throwing += delta / 0.6
		var wind := smoothstep(0.0, 0.35, _throwing) - smoothstep(0.35, 0.55, _throwing)
		var out := smoothstep(0.35, 0.58, _throwing) - smoothstep(0.75, 1.0, _throwing)
		var pose := Transform3D(palm_out(-1.0) * Basis(Vector3.BACK, 0.2), Vector3(-0.2, -0.45, -0.15))
		pose.origin += Vector3(-0.06, 0.36, 0.06) * wind + Vector3(0.14, 0.32, -0.42) * out
		pose.basis = Basis(Vector3.RIGHT, 0.5 * wind - 0.9 * out) * pose.basis
		wrists[1] = pose
		curls[1] = 0.7 if _throwing < 0.45 else 0.1
		shows[1] = true
		if _throwing >= 1.0:
			_throwing = -1.0
	if _masking >= 0.0:
		_masking += delta / MASK_TIME
		var p := _masking if _mask_on else 1.0 - _masking
		# Up from the hip, in front of the face, and over the top of the view.
		var up := smoothstep(0.0, 0.45, p)
		var on := smoothstep(0.5, 0.85, p)
		var at := Vector3(0, -0.5, -0.36).lerp(Vector3(0, -0.09, -0.4), up).lerp(Vector3(0, 0.36, -0.3), on)
		_visor.visible = p > 0.02 and p < 0.98
		_visor.transform = Transform3D(Basis(Vector3.RIGHT, -0.9 * (1.0 - up) + 0.8 * on), at)
		for i in 2:
			var way := 1.0 if i == 0 else -1.0
			var hold := Basis(Vector3(way, 0, 0), Vector3(0, 0.5, -0.866), Vector3(way, 0, 0).cross(Vector3(0, 0.5, -0.866)))
			wrists[i] = Transform3D(hold, Vector3(0.125 * way, minf(at.y, 0.02) - 0.08, minf(at.z, -0.3) + 0.06) + Vector3(0.14 * way, -0.6, 0.05) * smoothstep(0.66, 1.0, p))
			curls[i] = 0.5
			shows[i] = true
		if _masking >= 1.0:
			_masking = -1.0
			_visor.hide()


func _view_of(id: StringName) -> ViewWeapon:
	if id not in _views:
		var view := ViewWeapon.new()
		add_child(view)
		view.setup(Weapons.find(id))
		view.hide()
		_views[id] = view
	return _views[id]
