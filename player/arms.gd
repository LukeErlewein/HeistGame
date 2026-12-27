extends Node3D
## What a player holds and shoots. It sits under the camera.
##
## The player's own machine aims, shows the shot at once and tells the host.
## The host checks it, works out what was hit and tells everyone else.

## For the HUD, on the player's own machine.
signal hit(broke: bool)

enum Hands { EMPTY, MAIN, SIDEARM }

const HAND := preload("res://equipment/weapons/hand.tscn")
const HITS := 1 | 8  # World and guards. Shots go through glass and teammates.
const RANGE := 80.0
const HIP := Vector3(0.17, -0.2, -0.36)
const DRAW_TIME := 0.35

# Sent to everyone by the player's MultiplayerSynchronizer.
@export var net_hands := Hands.EMPTY

## This player's own machine only: weapon id -> [in the magazine, spare].
var ammo := {}
var reloading := 0.0
var aiming := false
## Gadgets left. The host has the last word.
var gadgets_left := 0

var _next_shot := 0.0
var _drawn_for := 1.0
var _kick := 0.0
var _swing := 0.0
var _aim := 0.0
var _bob := 0.0
var _view: Node3D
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


## Full magazines and pockets. Runs when a heist starts.
func restock() -> void:
	ammo.clear()
	for id in loadout().slice(0, 2):
		ammo[id] = [Weapons.find(id).magazine, Weapons.find(id).spare]
	gadgets_left = gadget().uses
	net_hands = Hands.EMPTY
	reloading = 0.0


## Called by the host on the player's own machine. `part` of the spare ammo.
@rpc("any_peer", "call_local", "reliable")
func refill(part: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	for id: StringName in ammo:
		var full: int = Weapons.find(id).spare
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
	return player.has_control() and player.can_act()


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
	_drawn_for += delta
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
		elif reloading <= 0.0:
			_finish_reload()
	aiming = false
	if not _can_fight() or player.interactor.holding:
		return
	if Input.is_action_just_pressed("weapon_main"):
		_draw(Hands.MAIN)
	elif Input.is_action_just_pressed("weapon_sidearm"):
		_draw(Hands.SIDEARM)
	elif Input.is_action_just_pressed("holster"):
		_draw(Hands.EMPTY)
	if Input.is_action_just_pressed("gadget") and gadgets_left > 0:
		_request_gadget.rpc_id(1, -camera.global_basis.z)
	if held == null:
		if Input.is_action_just_pressed("fire"):
			_draw(Hands.MAIN)
		return
	aiming = Input.is_action_pressed("aim") and held.zoom > 1.0 and reloading <= 0.0
	if Input.is_action_just_pressed("reload"):
		_start_reload()
	var pulled := Input.is_action_pressed("fire") if held.automatic else Input.is_action_just_pressed("fire")
	if pulled and _next_shot <= 0.0 and reloading <= 0.0 and _drawn_for > DRAW_TIME:
		_fire(held)


func _draw(hands: Hands) -> void:
	var loot: Node3D = player.carried_loot()
	if loot and (loot.is_safe or hands == Hands.MAIN):
		return
	if hands == net_hands:
		return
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
	reloading = held.reload_time
	Sound.play(&"reload")


func _finish_reload() -> void:
	var id := id_in(net_hands)
	var moved := mini(weapon().magazine - ammo[id][0], ammo[id][1])
	ammo[id][0] += moved
	ammo[id][1] -= moved


func _fire(held: Weapon) -> void:
	var id := id_in(net_hands)
	_next_shot = held.fire_time
	if held.reach > 0.0:
		_swing = 1.0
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
	var spread := deg_to_rad(held.spread) * (0.35 if aiming else 1.0) * (0.8 if player.crouching else 1.0)
	for i in held.pellets:
		var stray := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * spread
		directions.append(-camera.global_basis.z.rotated(camera.global_basis.x, stray.y)
				.rotated(camera.global_basis.y, stray.x).normalized())
	var from := camera.global_position
	_show_shots(held, from, directions)
	_request_fire.rpc_id(1, net_hands, from, directions)
	_kick += held.recoil
	player.head.rotation.x = minf(player.head.rotation.x + deg_to_rad(held.recoil * 0.35), deg_to_rad(89))
	player.rotate_y(deg_to_rad(randf_range(-0.2, 0.2) * held.recoil))


## Shows a shot on this machine. Finds what it hits by itself.
func _show_shots(held: Weapon, from: Vector3, directions: PackedVector3Array) -> void:
	Sound.play_at(held.sound, player.head.global_position, 0.0, randf_range(0.95, 1.05))
	var muzzle: Node3D = null
	var model := _view if is_multiplayer_authority() else _held
	if model:
		muzzle = model.get_node("Muzzle")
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
	var held := weapon()
	var id := id_in(net_hands)
	if id != _shown:
		_shown = id
		if _view:
			_view.hide()
		_view = _view_of(id) if id else null
		if _view:
			_view.show()
	_aim = move_toward(_aim, 1.0 if aiming else 0.0, delta * 7.0)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-14.0 * delta))
	_swing = move_toward(_swing, 0.0, delta * 3.2)
	var eased := smoothstep(0.0, 1.0, _aim)
	var view: float = Settings.get_value("field_of_view")
	camera.fov = view / lerpf(1.0, held.zoom if held else 1.0, eased)
	camera.rotation.x = deg_to_rad(_kick * 0.5)
	if _view == null:
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	_bob += delta * speed * 2.6
	var steady := 1.0 - eased * 0.85
	var at := HIP.lerp(Vector3(0, -_view.get_node("Sight").position.y, -0.3), eased)
	at += Vector3(cos(_bob) * 0.006, absf(sin(_bob)) * -0.009, 0) * minf(speed / 3.0, 1.6) * steady
	at.z += _kick * 0.012
	var turn := Vector3(deg_to_rad(_kick * 1.4), 0, 0)
	var rising := 1.0 - clampf(_drawn_for / DRAW_TIME, 0.0, 1.0)
	at.y -= rising * 0.25
	turn.x -= rising * 0.7
	if reloading > 0.0:
		var part := sin(clampf(1.0 - reloading / held.reload_time, 0.0, 1.0) * PI)
		at.y -= part * 0.1
		turn += Vector3(-0.5, 0.25, 0.5) * part
	if _swing > 0.0:
		var arc := sin(_swing * PI)
		at += Vector3(-0.16, 0.05, -0.28) * arc
		turn += Vector3(-0.9, 0.5, 0.2) * arc
	if held.is_shield:
		at += Vector3(0.1, -0.1, 0.0)
	_view.position = _view.position.lerp(at, 1.0 - exp(-30.0 * delta))
	_view.rotation = turn


func _view_of(id: StringName) -> Node3D:
	if id in _views:
		return _views[id]
	var model: Node3D = Weapons.find(id).model.instantiate()
	for place in [Vector3.ZERO, model.get_node("Left").position]:
		var hand := HAND.instantiate()
		hand.position = place
		if place != Vector3.ZERO:
			hand.rotation = Vector3(0.1, -0.5, 0.15) if place.z < -0.1 else Vector3(0, -0.6, 0.3)
		model.add_child(hand)
	# Drawn slightly in front of everything, so it never pokes into walls.
	var copies := {}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := mesh.mesh.surface_get_material(0)
		if material is BaseMaterial3D:
			if material not in copies:
				copies[material] = material.duplicate()
				copies[material].use_z_clip_scale = true
				copies[material].z_clip_scale = 0.4
			mesh.material_override = copies[material]
	add_child(model)
	model.position = HIP + Vector3.DOWN * 0.3
	_views[id] = model
	return model
