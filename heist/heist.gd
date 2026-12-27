extends Node
## The rules of one heist: open the safe, carry the loot out, escape together.
## The host decides everything here, and the network properties are synced to
## everyone. Heat and Police are child nodes with their own synced values.

## The heist was won or lost. See `result`.
signal ended
signal restarted
## A guard caught the player on this machine.
signal i_was_caught
## On the machine of whoever read a clue.
signal page_opened(clue: StringName)

enum Result { NONE, ESCAPED, FAILED }

const SHOUT_NOISE := 11.0
## What it costs to have a face forgotten.
const HUSH_MONEY := 750
const LOOT_BAG := preload("res://interactables/loot_bag/loot_bag.tscn")
const TORN_SAFE := preload("res://interactables/torn_safe/torn_safe.tscn")
## Things that gadgets and roles put in the world.
const GEAR: Dictionary[StringName, PackedScene] = {
	&"charge": preload("res://equipment/gear/breaching_charge/breaching_charge.tscn"),
	&"decoy": preload("res://equipment/gear/decoy/decoy.tscn"),
	&"smoke": preload("res://equipment/gear/smoke_bomb/smoke_bomb.tscn"),
	&"drone": preload("res://equipment/gear/shock_drone/shock_drone.tscn"),
	&"medic": preload("res://equipment/gear/supply_bag/medic_bag.tscn"),
	&"ammo": preload("res://equipment/gear/supply_bag/ammo_bag.tscn"),
	&"clip": preload("res://equipment/gear/ammo_clip/ammo_clip.tscn"),
}

@export var players: Node3D
## Bags needed on top of what the job asks for.
@export var extra_bags := 0
## One spot per player slot, in the hideout and by the van.
@export var hideout_spawns: Node3D
## Every place the crew can rob. Jobs name one by its node name.
@export var sites: Array[Site] = []

@export_group("Network")
## Bags that got out. Set just before `result`, for the end screen.
@export var bags_out := 0
## Seconds since the heist started.
@export var elapsed := 0
@export var result := Result.NONE:
	set(value):
		if result == value:
			return
		result = value
		if complete:
			ended.emit()
		else:
			restarted.emit()
## What everyone did, network id -> counts. See Score. Sent when it is over.
@export var report := {}
## What was taken off the pay: "fines" and "hush".
@export var bill := {}
## Network ids. Always assign a new array, so the change is noticed and sent.
@export var arrested: Array = []
## False while the crew is in the hideout.
@export var started := false
## The contract on the board. See Jobs.
@export var job: StringName = Jobs.FIRST:
	set(value):
		job = value
		if is_node_ready():
			_use_site()
## How hard tonight is. See Nights.
@export var night := 0
## What is different tonight, or "". See Twists.
@export var twist := &""
## What the crew bought for the next job. Always assign a new array.
@export var prep: Array = []
## The crew's money, kept on the host's computer.
@export var fund := 0
## Job id -> how often it was done. Also what the crew bought, see Upgrades.
@export var jobs_done := {}
## What the bags in the van are worth. Set just before `result` too.
@export var take := 0
## Dares that can't be won anymore. See Dares.
@export var dares_lost: Array = []
## Taken off that: doctor's bills.
@export var fines := 0
## Added to it: loose cash that needs no bag.
@export var pocketed := 0:
	set(value):
		if value > pocketed and is_node_ready():
			Sound.play(&"cash")
		pocketed = value
## Clues someone has read, and "used_" + story for the stories the crew has
## used. See stories.gd. Always assign a new array.
@export var clues: Array = []
## Network id -> role id. Assign a new dictionary to change it.
@export var roles := {}
## Network id -> the weapon and gadget ids they asked for. See loadout_of().
@export var loadouts := {}
## Network ids of crew members whose face the guards know. Always assign a new
## array.
@export var known_faces: Array = []
## Hostages the police got back. Always goes up during a heist.
@export var traded := 0
## Someone fired a loud gun. From here on guards and police shoot back.
@export var gunfire := false
@export var code_known := false:
	set(value):
		if value and not code_known:
			Sound.play(&"paper")
		code_known = value
## The Grifter has a recording of whoever the locks here listen to.
@export var voice := false:
	set(value):
		if value and not voice and is_node_ready():
			Sound.play(&"radio_beep")
		voice = value
## The Safecracker's breaching charges are gone. One per heist, or two.
@export var charge_used := false

var complete: bool:
	get:
		return result != Result.NONE

## The place in play, and what is in it. See levels/site.gd.
var site: Site
var spawn_points: Node3D
var escape_zone: Node3D
var safe: Node3D
var code_note: Node3D
var safe_key: Node3D
var shutter: Node3D
var security_panel: Node3D
var alarm_lights: Node3D
var arrest_spots: Node3D
## Null where there is none.
var gun_cabinet: Node3D

## Whether people without a mask are left alone in public places.
var casing := true

var _here := {}
var _here_when := []
var _last_seen := Vector3.ZERO
var _clock := 0.0
var _counts := {}
var _spawned := 0
## Host only. Network id -> gadgets used.
var _gadgets_used := {}
var _charges_used := 0

@onready var loot: Node3D = $Loot
@onready var loot_spawner: MultiplayerSpawner = $LootSpawner
@onready var gear: Node3D = $Gear
@onready var gear_spawner: MultiplayerSpawner = $GearSpawner
@onready var heat: Node = $Heat
@onready var police: Node = $Police


func _ready() -> void:
	loot_spawner.spawn_function = _create_loot
	gear_spawner.spawn_function = _create_gear
	for place in sites:
		_connect_site(place)
	for case in get_tree().get_nodes_in_group("loot_cases"):
		case.opened.connect(func() -> void:
			_spawn_loot(false, case.bag_spawn.global_position, case.contents))
	# Doors, drills and lasers: anything with a reset() of its own.
	for thing in get_tree().get_nodes_in_group("heist_extras"):
		thing.heist = self
		if thing.has_signal("charge_planted"):
			thing.charge_planted.connect(_on_charge_planted)
		if thing.has_signal("trouble"):
			thing.trouble.connect(heat.add)
	for camera in get_tree().get_nodes_in_group("cameras"):
		camera.spotted.connect(_on_camera_spotted)
	for guard in get_tree().get_nodes_in_group("guards"):
		_watch(guard)
	_use_site()
	police.officer_arrived.connect(_watch)
	heat.level_changed.connect(_on_heat_level_changed)
	Network.session_started.connect(func() -> void:
		if multiplayer.is_server():
			var saved := CrewFund.load_all()
			fund = saved.money
			jobs_done = saved.done
		_reset())
	Network.session_ended.connect(func(_reason: String) -> void:
		roles = {}
		loadouts = {}
		_reset())


func _connect_site(place: Site) -> void:
	for thing in [place.safe, place.shutter, place.code_note, place.gun_cabinet, place.security_panel]:
		if thing:
			thing.heist = self
	place.safe.opened.connect(_on_safe_opened)
	place.safe.torn_out.connect(_on_safe_torn_out)
	place.safe.charge_planted.connect(_on_charge_planted)
	place.shutter.charge_planted.connect(_on_charge_planted)
	if place.gun_cabinet:
		var cabinet := place.gun_cabinet
		cabinet.charge_planted.connect(_on_charge_planted)
		cabinet.opened.connect(func() -> void:
			_spawn_loot(false, cabinet.bag_spawn.global_position, "the guns"))


## Points everything at the place this job is in. Runs on every machine.
func _use_site() -> void:
	site = sites[0]
	for place in sites:
		if place.name == contract().site:
			site = place
	for part in ["spawn_points", "escape_zone", "safe", "code_note", "safe_key", "shutter", "security_panel",
			"alarm_lights", "arrest_spots", "gun_cabinet"]:
		set(part, site.get(part))
	police.spawn_points = site.police_spawns
	police.routes = site.patrol_routes


## Everything in this group, except what is at another site.
func here(group: StringName) -> Array[Node]:
	# Asked many times a frame, so the answer is kept until the next one.
	var now := [Engine.get_process_frames(), Engine.get_physics_frames(), site]
	if now != _here_when:
		_here_when = now
		_here.clear()
	if not _here.has(group):
		_here[group] = get_tree().get_nodes_in_group(group).filter(func(n: Node) -> bool:
			return not sites.any(func(place: Site) -> bool: return place != site and place.is_ancestor_of(n)))
	return _here[group].filter(is_instance_valid)


func _physics_process(delta: float) -> void:
	var hosting := Network.in_session and multiplayer.is_server()
	if hosting:
		_forget_missing_players()
	var running := hosting and started and not complete
	if running:
		_clock += delta
		elapsed = int(_clock)
		bags_out = bags_in_van()
		take = _worth_in_van()
		_watch_dares()
		if _everyone_escaped():
			_get_paid()
			_write_report()
			result = Result.ESCAPED
		elif _everyone_arrested():
			_write_report()
			result = Result.FAILED
		running = not complete
	for camera in get_tree().get_nodes_in_group("cameras"):
		camera.active = running and (site.is_ancestor_of(camera))
	var power_out := here(&"fuse_boxes").any(func(b: Node) -> bool: return b.out)
	var chase_on := false
	var on_site := here(&"guards")
	for guard in get_tree().get_nodes_in_group("guards"):
		guard.active = running and guard in on_site
		guard.on_edge = heat.level >= heat.Level.SUSPICIOUS
		guard.may_shoot = gunfire
		guard.in_dark = power_out
		if running and guard.state == guard.State.CHASE:
			chase_on = true
			_last_seen = guard.goal()
	if running:
		heat.update(delta, chase_on)
		for player in players.get_children():
			if player.is_dancing() and not chase_on:
				heat.ease(heat.dancing * delta)
		police.hostages = hostages()
		police.update(delta, heat.level == heat.Level.ALARM, _last_seen, gunfire)


# --- The hideout ---

func in_hideout() -> bool:
	return Network.in_session and not started and not complete


## Where this crew member starts, and goes back to.
func home_of(slot: int) -> Transform3D:
	return (spawn_points if started else hideout_spawns).get_child(slot).global_transform


func contract() -> Job:
	return Jobs.find(job)


## The numbers of tonight. See Nights.
func tonight() -> Dictionary:
	return Nights.ALL[night]


## What everything is multiplied by: the job and the night.
func pay_rate() -> float:
	return contract().pay * tonight().pay * Twists.pay(self)


## Only the host picks the night, like the job.
func choose_night(level: int) -> void:
	if multiplayer.is_server() and in_hideout() and level >= 0 and level < Nights.ALL.size():
		night = level


func has_prep(id: StringName) -> bool:
	return id in prep


## Only the host picks the job. Works on every machine; the host checks.
func choose_job(id: StringName) -> void:
	if multiplayer.is_server() and in_hideout() and id in Jobs.ALL:
		job = id


## Buy something for the next job, or change your mind. Anyone may.
func toggle_prep(id: StringName) -> void:
	_request_prep.rpc_id(1, id)


@rpc("any_peer", "call_local", "reliable")
func _request_prep(id: StringName) -> void:
	if not multiplayer.is_server() or not in_hideout() or id not in Jobs.PREP:
		return
	if id in prep:
		prep = prep.filter(func(p: StringName) -> bool: return p != id)
	elif Jobs.price(prep) + Jobs.PREP[id][2] <= fund:
		prep = prep + [id]


## Buy something the crew keeps for good. Anyone may.
func buy_upgrade(id: StringName) -> void:
	_request_upgrade.rpc_id(1, id)


@rpc("any_peer", "call_local", "reliable")
func _request_upgrade(id: StringName) -> void:
	if not multiplayer.is_server() or not in_hideout() or id not in Upgrades.ALL:
		return
	var price := Upgrades.price_of(id, jobs_done)
	if price == 0 or price > fund - Jobs.price(prep):
		return
	fund -= price
	var done := jobs_done.duplicate()
	done["up_" + id] = Upgrades.level_of(id, jobs_done) + 1
	jobs_done = done
	CrewFund.store(fund, jobs_done)
	_heard_buying.rpc()


@rpc("authority", "call_local", "reliable")
func _heard_buying() -> void:
	Sound.play(&"cash")


## Host only. Pays for the prep and puts it to work.
func _use_prep() -> void:
	fund -= Jobs.price(prep)
	CrewFund.store(fund, jobs_done)
	police.extra_officers = contract().extra_officers + tonight().officers
	police.heavies_from = tonight().heavies_from
	police.toughness = [tonight().damage, tonight().health]
	for guard in here(&"guards"):
		guard.eyes = tonight().eyes
	police.head_start = -contract().faster_police - tonight().early + (25.0 if has_prep(&"jammer") else 0.0) + _crew_sum("police_delay")
	if contract().on_edge:
		heat.add(heat.suspicious_at)
	if has_prep(&"code"):
		code_known = true
	if has_prep(&"side_door"):
		for door in here(&"staff_doors"):
			door.open = door.name == &"SideDoor"
	if has_prep(&"cameras"):
		for thing in here(&"cameras") + here(&"lasers"):
			thing.switch_off(75.0)


## Host only. Counts something a player did, for the last screen.
func tally(player: Node3D, what: String, amount := 1) -> void:
	if not started or player == null:
		return
	var id := player.name.to_int()
	if id not in _counts:
		_counts[id] = Score.blank()
	_counts[id][what] += amount


func _write_report() -> void:
	for bag in _loot_in_zone():
		var mover := players.get_node_or_null(str(bag.moved_by))
		if mover:
			tally(mover, "bags")
	for player in _crew():
		tally(player, "bags", 0)
	report = _counts.duplicate(true)


## Host only.
func _get_paid() -> void:
	bill = {"fines": fines, "hush": 0, "dares": Dares.won(self, _counts).filter(func(id: StringName) -> bool: return id not in dares_lost)}
	for id: int in known_faces:
		if not Roles.find(roles.get(id, Roles.NONE)).forgettable:
			fines += HUSH_MONEY
			bill.hush += HUSH_MONEY
	take = _worth_in_van()
	fund += take + bill.dares.size() * Dares.pay(self)
	var done := jobs_done.duplicate()
	for id: StringName in bill.dares:
		Dares.mark(id, job, done)
	Nights.mark(job, night, done)
	done[job] = done.get(job, 0) + 1
	if read_everything():
		done["scoop_" + site.name.to_lower()] = 1
	jobs_done = done
	CrewFund.store(fund, jobs_done)


## Host only. A lost dare stays lost.
func _watch_dares() -> void:
	for id: StringName in Dares.lost(self, _counts):
		if id not in dares_lost:
			dares_lost = dares_lost + [id]


## What the crew would be paid if it left now, before fines.
func worth_so_far() -> int:
	return _worth_in_van()


func _worth_in_van() -> int:
	var total := 0
	for bag in _loot_in_zone():
		total += Twists.worth(self, bag.contents)
	return maxi(int(total * pay_rate() * (1.0 + _crew_sum("pay_bonus"))) + pocketed - fines, 0)


## Adds up one number of everyone's role, and what the crew bought.
func _crew_sum(what: String) -> float:
	var sum := Upgrades.crew_bonus(what, jobs_done)
	for id: int in roles:
		sum += Roles.find(roles[id]).get(what)
	return sum


# --- Uniforms ---

func _uniform_on(player: Node3D) -> Node:
	for uniform in here(&"disguises"):
		if uniform.wearer == player.name.to_int():
			return uniform
	return null


func in_uniform(player: Node3D) -> bool:
	return _uniform_on(player) != null


## Host only. Whether someone looking from `distance` meters takes this player
## for a guard.
func fools(player: Node3D, distance: float) -> bool:
	var uniform := _uniform_on(player)
	var close: float = uniform.FACE_TO_FACE * (0.55 if player.role_id() == &"grifter" else 1.0) if uniform else 0.0
	return uniform != null and distance > close and not player.looks_suspicious()


## Host only. The guards know who is in the uniform now.
func blow_cover(player: Node3D) -> void:
	var uniform := _uniform_on(player)
	if uniform:
		uniform.blow()


# --- Faces and masks ---

## Host only. Nobody minds this player where they are now.
func tolerates(player: Node3D) -> bool:
	return casing and started and not gunfire and heat.level != heat.Level.ALARM \
			and player.name.to_int() not in known_faces \
			and player.looks_innocent() and site.is_public(player.global_position)


## Host only. A guard or camera made out who this is.
func recognize(player: Node3D) -> void:
	var id := player.name.to_int()
	if not player.net_masked and id not in known_faces and not in_uniform(player):
		known_faces = known_faces + [id]
		tally(player, "spotted")


# --- Bystanders and hostages ---

func hostages() -> int:
	return here(&"customers").filter(func(c: Node) -> bool: return c.is_hostage()).size()


## Host only. In a mask it puts people on the floor. Without one it only makes
## guards come and look.
func shout(player: Node3D, direction: Vector3) -> void:
	var from: Vector3 = player.head.global_position
	if player.net_masked:
		for person in here(&"customers"):
			var offset: Vector3 = person.global_position + Vector3.UP - from
			if offset.length() < player.role().shout_range and direction.angle_to(offset) < deg_to_rad(50.0):
				person.obey()
		get_tree().call_group("ears", "hear", from, SHOUT_NOISE)
	elif player.role_id() == &"grifter":
		for guard in here(&"guards"):
			if guard.global_position.distance_to(from) < SHOUT_NOISE:
				guard.come_and_look(player.global_position)
	else:
		get_tree().call_group("ears", "hear", from, SHOUT_NOISE)


## The police want something back: a hostage for time, or for a teammate.
func can_trade() -> bool:
	return heat.level == heat.Level.ALARM or not arrested.is_empty()


## Host only.
func trade_hostage(person: Node3D, player: Node3D) -> void:
	traded += 1
	person.let_go()
	if not arrested.is_empty():
		for mate in _crew():
			if mate.name.to_int() == arrested[0]:
				free_player(mate)
				return
	police.stall(30.0 * player.role().stall)


# --- Stories ---

## Host only.
func read_clue(clue: StringName, player: Node3D) -> void:
	if clue not in clues:
		clues = clues + [clue]
		if read_everything():
			pocketed += Stories.SCOOP
	_open_page.rpc_id(player.name.to_int(), clue)


@rpc("authority", "call_local", "reliable")
func _open_page(clue: StringName) -> void:
	page_opened.emit(clue)


## Every clue in the building.
func read_everything() -> bool:
	return Stories.clues_at(site.name).all(func(id: StringName) -> bool: return id in clues)


## The crew has every clue of this story.
func knows(story: StringName) -> bool:
	return Stories.ALL[story].clues.all(func(id: StringName) -> bool: return id in clues)


func has_used(story: StringName) -> bool:
	return StringName("used_" + story) in clues


## Host only.
func use_story(story: StringName) -> void:
	clues = clues + [StringName("used_" + story)]


## The story that gives this site's vault combination, if the crew has it.
func vault_story() -> StringName:
	for id: StringName in Stories.ALL:
		if Stories.ALL[id].site == site.name and Stories.ALL[id].get("vault", false) and knows(id):
			return id
	return &""


# --- Roles ---

## Ask for a role. Works on every machine; the host decides.
func choose_role(id: StringName) -> void:
	_request_role.rpc_id(1, id)


## Host only. Anyone who has not picked goes in as plain Crew.
func start() -> void:
	if not multiplayer.is_server() or started:
		return
	var filled := roles.duplicate()
	for player in players.get_children():
		if player.name.to_int() not in filled:
			filled[player.name.to_int()] = Roles.NONE
	roles = filled
	started = true
	for player in players.get_children():
		player.vitals.reset()
	_use_prep()
	twist = Twists.draw()
	Twists.apply(self)
	_send_to_spawn.rpc(false, true, job)


## Late joiners are not playing until they have picked a role.
func is_playing(id: int) -> bool:
	return started and id in roles


func is_role_free(role: StringName, for_id: int) -> bool:
	return role == Roles.NONE or roles.keys().all(
			func(id: int) -> bool: return id == for_id or roles[id] != role)


@rpc("any_peer", "call_local", "reliable")
func _request_role(role: StringName) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not players.has_node(str(id)) or role not in Roles.ALL \
			or is_playing(id) or not is_role_free(role, id):
		return
	var changed := roles.duplicate()
	changed[id] = role
	roles = changed


# --- Weapons ---

## Ask to carry a weapon or gadget. Works on every machine; the host decides.
func choose_weapon(id: StringName) -> void:
	_request_weapon.rpc_id(1, id)


## What someone carries: main, sidearm and gadget. Always allowed for their role.
func loadout_of(id: int) -> Array[StringName]:
	return Weapons.loadout(roles.get(id, Roles.NONE), loadouts.get(id, []))


@rpc("any_peer", "call_local", "reliable")
func _request_weapon(weapon: StringName) -> void:
	var id := multiplayer.get_remote_sender_id()
	var wanted := Weapons.find(weapon)
	if not multiplayer.is_server() or wanted == null or is_playing(id) \
			or not wanted.allows(roles.get(id, Roles.NONE)):
		return
	var full := loadout_of(id)
	full[wanted.slot] = weapon
	var changed := loadouts.duplicate()
	changed[id] = full
	loadouts = changed


## Host only. A player fired or swung something.
func on_shot(player: Node3D, weapon: Weapon) -> void:
	blow_cover(player)
	if player.vitals.using(Role.Power.FADE):
		player.vitals.end_power()
	get_tree().call_group("ears", "hear", player.global_position, weapon.noise)
	if weapon.is_loud():
		_last_seen = player.global_position
		_go_loud()


func _go_loud() -> void:
	if not gunfire:
		gunfire = true
		heat.raise_alarm()


## Host only. Returns whether they had one left.
func use_gadget(player: Node3D, direction: Vector3) -> bool:
	var id := player.name.to_int()
	var gadget := Weapons.find(loadout_of(id)[Weapon.Slot.GADGET])
	if _gadgets_used.get(id, 0) >= gadget.uses + player.role().extra_gadgets:
		return false
	_gadgets_used[id] = _gadgets_used.get(id, 0) + 1
	_spawned += 1
	var eyes: Vector3 = player.global_position + Vector3.UP * 1.45
	var data := {"number": _spawned, "kind": gadget.gear, "position": eyes + direction * 0.45}
	if gadget.gear in [&"medic", &"ammo"]:
		var ahead := Vector3(direction.x, 0, direction.z).normalized()
		data.position = _floor_below(player.global_position + ahead * 0.9, player.global_position)
	var thing := gear_spawner.spawn(data)
	if gadget.gear in [&"smoke", &"drone", &"decoy"]:
		thing.velocity = direction * 9.0 + Vector3.UP * 1.5
		if thing is RigidBody3D:
			thing.linear_velocity = thing.velocity
		else:
			thing.sender = player
	return true


func _floor_below(wanted: Vector3, fallback: Vector3) -> Vector3:
	var space := players.get_world_3d().direct_space_state
	var chest := fallback + Vector3.UP
	var blocked := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, wanted + Vector3.UP, 1 | 16))
	var from := chest if blocked else wanted + Vector3.UP
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, 1))
	return hit.position if hit else fallback


# --- During the heist ---

## Host only. Shot down. They drop everything and wait for a teammate.
func on_player_down(player: Node3D) -> void:
	tally(player, "downs")
	player.drop_loot()
	safe_key.drop_from(player.name.to_int())


## Host only. The police take them out front.
func arrest(player: Node3D) -> void:
	var id := player.name.to_int()
	if id in arrested:
		return
	player.drop_loot()
	safe_key.drop_from(id)
	arrested = arrested + [id]
	var spot: Node3D = arrest_spots.get_child(player.slot)
	_send_to_arrest_spot.rpc_id(id, spot.global_position, spot.global_rotation.y)



## Whether a breaching charge is about to go off on this.
func has_charge_on(thing: Node3D) -> bool:
	return gear.get_children().any(
			func(c: Node) -> bool: return c.get("target") == thing and not c.is_queued_for_deletion())


## Host only. A teammate freed them.
func free_player(player: Node3D) -> void:
	var id := player.name.to_int()
	arrested = arrested.filter(func(other: int) -> bool: return other != id)
	# A head start, so the police don't grab them again at once.
	for guard in get_tree().get_nodes_in_group("guards"):
		guard.ignore(id, 4.0)


## Host only. Puts the shop back and sends the crew to their starting spots.
func restart() -> void:
	if not multiplayer.is_server():
		return
	_reset()
	_send_to_spawn.rpc(false, false, job)


## How many bags the crew has to get out. Bigger crews need more.
func bags_needed() -> int:
	var crew := _crew().size() if started else players.get_child_count()
	return clampi(crew + contract().extra_bags + extra_bags, 1, bags_in_level())


## Everything worth taking: the safe, the gun cabinet and the cases.
func bags_in_level() -> int:
	return (2 if gun_cabinet else 1) + here(&"loot_cases").size() + (1 if twist == &"parcel" else 0)


## Host only.
func leave_parcel(where: Vector3) -> void:
	_spawn_loot(false, where, "the parcel")


func bags_in_van() -> int:
	return _loot_in_zone().size()


## How close anyone is to noticing the player on this machine, from 0 to 1.
func my_notice() -> float:
	var level := 0.0
	for watcher in get_tree().get_nodes_in_group("guards") + get_tree().get_nodes_in_group("cameras"):
		level = maxf(level, watcher.noticed.get(multiplayer.get_unique_id(), 0.0))
	return level


func objective() -> String:
	if _crew().any(func(p: Node) -> bool: return p.is_down()):
		return "A teammate is down! Patch them up"
	if not arrested.is_empty():
		return "Free your arrested teammate out front"
	if _loot_escaped():
		return "Everyone to the green loading pad: %d/%d there" % [_players_escaped(), _crew().size()]
	for wanted in contract().must_have:
		if wanted and not _has_escaped(wanted):
			var out := loot.get_children().any(func(l: Node) -> bool: return l.contents == wanted)
			if out or "" not in contract().must_have or _has_escaped(""):
				return "Take %s to the van" % wanted if out else Jobs.find_it(wanted)
	if "" in contract().must_have and not safe.open and not safe.taken:
		return "Get into the safe" if not code_known else "Get into the safe (you have the code)"
	if "" in contract().must_have and not _has_escaped(""):
		return "Take the loot from the safe to the van"
	var missing := bags_needed() - bags_in_van()
	return "Get %d more %s to the van" % [missing, "bag" if missing == 1 else "bags"]


func _reset() -> void:
	Sound.hush()
	for thing in loot.get_children() + gear.get_children():
		thing.queue_free()
	started = false
	gunfire = false
	_gadgets_used.clear()
	if multiplayer.is_server():
		for player in players.get_children():
			player.vitals.reset()
	code_known = false
	charge_used = false
	voice = false
	_charges_used = 0
	take = 0
	fines = 0
	pocketed = 0
	dares_lost = []
	twist = &""
	clues = []
	known_faces = []
	traded = 0
	if multiplayer.is_server():
		prep = []
	for place in sites:
		place.safe.open = false
		place.safe.taken = false
		if multiplayer.is_server():
			place.code_note.shuffle()
		place.shutter.broken = false
		if place.gun_cabinet:
			place.gun_cabinet.open = false
		if place.roof_hatch:
			place.roof_hatch.open = false
		place.safe_key.reset()
	for case in get_tree().get_nodes_in_group("loot_cases"):
		case.open = false
	for thing in get_tree().get_nodes_in_group("heist_extras"):
		thing.reset()
	for camera in get_tree().get_nodes_in_group("cameras"):
		camera.reset()
	for guard in get_tree().get_nodes_in_group("guards"):
		if not guard.arrests:
			guard.reset()
	police.reset()
	heat.reset()
	for place in sites:
		place.shutter.closed = false
	arrested = []
	result = Result.NONE
	_counts = {}
	bags_out = 0
	elapsed = 0
	_clock = 0.0


# Everyone moves their own player, so the host has to ask them to go back.
@rpc("authority", "call_local", "reliable")
func _send_to_spawn(was_caught: bool, on_the_job: bool, for_job: StringName) -> void:
	# The job and `started` may arrive a moment after this, so they come along.
	if job != for_job:
		job = for_job
	var player := players.get_node_or_null(str(multiplayer.get_unique_id()))
	if player:
		var home: Node3D = (spawn_points if on_the_job else hideout_spawns).get_child(player.slot)
		player.place(home.global_position, home.global_rotation.y)
		if was_caught:
			i_was_caught.emit()
		else:
			player.net_masked = false


@rpc("authority", "call_local", "reliable")
func _send_to_arrest_spot(where: Vector3, yaw: float) -> void:
	var player := players.get_node_or_null(str(multiplayer.get_unique_id()))
	if player:
		player.place(where, yaw)


## Listens to a guard or officer. Their signals only fire on the host.
func _watch(guard: Node3D) -> void:
	guard.caught.connect(_on_player_caught.bind(guard))
	guard.radioed.connect(heat.raise_alarm)
	guard.broke.connect(_on_guard_broke.bind(guard))
	guard.found_body.connect(func() -> void: heat.add(heat.finding_body))
	guard.radio_unanswered.connect(func() -> void: heat.add(heat.missed_radio))
	guard.state_changed.connect(_on_guard_state_changed.bind(guard))


func _on_guard_state_changed(from: int, to: int, guard: Node3D) -> void:
	if to == guard.State.CHASE:
		heat.add(heat.chasing)
		var seen := players.get_node_or_null(str(guard.target_id()))
		if seen:
			recognize(seen)
	elif to == guard.State.SUSPICIOUS and from == guard.State.PATROL and not guard.arrests:
		_last_seen = guard.goal()
		heat.add(heat.investigating)
	elif to == guard.State.STUNNED and not guard.went_down_quietly:
		heat.add(heat.shoving)


func _on_guard_broke(quietly: bool, guard: Node3D) -> void:
	if not quietly:
		_go_loud()
	_spawned += 1
	gear_spawner.spawn({"number": _spawned, "kind": &"clip", "position": guard.global_position + Vector3.UP * 0.9})


func _on_camera_spotted(player: Node3D) -> void:
	blow_cover(player)
	recognize(player)
	_last_seen = player.global_position
	heat.add(heat.seen_on_camera)


func _on_player_caught(player: Node3D, guard: Node3D) -> void:
	player.drop_loot()
	safe_key.drop_from(player.name.to_int())
	heat.add(heat.catching)
	var id := player.name.to_int()
	if guard.arrests:
		arrest(player)
	else:
		_send_to_spawn.rpc_id(id, true, true, job)


## Runs on every machine. The shutter is synced, so only the host moves it.
func _on_heat_level_changed(level: int) -> void:
	alarm_lights.on = level == heat.Level.ALARM
	if multiplayer.is_server() and level == heat.Level.ALARM and not shutter.broken:
		shutter.closed = true


func _forget_missing_players() -> void:
	var here := arrested.filter(func(id: int) -> bool: return players.has_node(str(id)))
	if here.size() != arrested.size():
		arrested = here
	if roles.keys().any(func(id: int) -> bool: return not players.has_node(str(id))):
		var kept := roles.duplicate()
		for id: int in roles:
			if not players.has_node(str(id)):
				kept.erase(id)
		roles = kept


## Everyone taking part. Late joiners count once they have picked a role.
func _crew() -> Array[Node]:
	return players.get_children().filter(
			func(p: Node) -> bool: return is_playing(p.name.to_int()))


func _everyone_arrested() -> bool:
	return not _crew().is_empty() and _crew().all(
			func(p: Node) -> bool: return p.is_arrested() or p.is_down())


func _on_safe_opened() -> void:
	_spawn_loot(false, safe.bag_spawn.global_position)


func _on_safe_torn_out(player: Node3D) -> void:
	_spawn_loot(true, safe.global_position).carrier_id = player.name.to_int()


func _on_charge_planted(target: Node3D, where: Vector3) -> void:
	_charges_used += 1
	charge_used = _charges_used >= (2 if has_prep(&"charge") else 1)
	_spawned += 1
	gear_spawner.spawn({"number": _spawned, "kind": &"charge", "target": get_path_to(target), "position": where})


func _spawn_loot(is_safe: bool, where: Vector3, contents := "") -> Node3D:
	_spawned += 1
	return loot_spawner.spawn({"number": _spawned, "is_safe": is_safe, "contents": contents,
			"position": where})


## Runs on every machine, like Main's _create_player.
func _create_loot(data: Dictionary) -> Node:
	var thing: Node3D = (TORN_SAFE if data.is_safe else LOOT_BAG).instantiate()
	thing.name = "Loot%d" % data.number
	thing.contents = data.contents
	thing.position = data.position
	return thing


## Runs on every machine.
func _create_gear(data: Dictionary) -> Node:
	var thing: Node3D = GEAR[data.kind].instantiate()
	thing.name = "Gear%d" % data.number
	if "target" in data:
		thing.target = get_node(data.target)
	thing.position = data.position
	return thing


func _everyone_escaped() -> bool:
	return _loot_escaped() and _players_escaped() == _crew().size()


## Enough bags are in the van, and one of them is from the safe.
func _loot_escaped() -> bool:
	return bags_in_van() >= bags_needed() and contract().must_have.all(_has_escaped)


func _has_escaped(contents: String) -> bool:
	return _loot_in_zone().any(func(l: Node) -> bool: return l.contents == contents)


func _loot_in_zone() -> Array[Node]:
	return loot.get_children().filter(func(l: Node) -> bool:
		return not l.is_queued_for_deletion() and escape_zone.contains(l.global_position))


func _players_escaped() -> int:
	return _crew().filter(
			func(p: Node3D) -> bool: return escape_zone.contains(p.global_position)).size()
