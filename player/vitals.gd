extends Node
## A player's health. The host owns it, even on other people's players, and the
## Synchronizer below it sends it to everyone.

## Runs on every machine. `amount` is how much was lost.
signal hurt(amount: float)
signal went_down
## Only on the machine of whoever was hit.
signal hurt_from(where: Vector3)

## Seconds without a hit before armor starts to come back, and how fast.
const ARMOR_DELAY := 4.0
const ARMOR_RATE := 20.0
## Seconds a downed player lasts before the police take them.
const BLEED_TIME := 45.0
const REVIVED_HEALTH := 50.0

@export var health := 100.0:
	set(value):
		if value < health:
			hurt.emit(health - value)
		health = value
@export var armor := 60.0:
	set(value):
		if value < armor:
			hurt.emit(armor - value)
		armor = value
@export var down := false:
	set(value):
		if value and not down:
			went_down.emit()
		down = value
## Seconds left, for the HUD.
@export var bleeding := 0
## Seconds left of the role's power, and until it is ready again.
@export var power_left := 0:
	set(value):
		if value > 0 and power_left == 0 and is_node_ready():
			Sound.play_at(&"power_up", player.global_position + Vector3.UP)
		power_left = value
@export var power_wait := 0
## A spark got them: they can hardly move or do anything.
@export var shocked := false
## Someone floored it: faster for a while.
@export var rushing := false

var _bleed := 0.0
var _safe_for := 0.0
var _power := 0.0
var _wait := 0.0
var _rush := 0.0
var _shock := 0.0

@onready var player: CharacterBody3D = get_parent()


func reset() -> void:
	health = max_health()
	armor = max_armor()
	down = false
	bleeding = 0
	_power = 0.0
	_wait = 0.0
	_rush = 0.0
	_shock = 0.0
	power_left = 0
	power_wait = 0
	rushing = false


func max_health() -> float:
	return player.role().health


func max_armor() -> float:
	return player.role().armor


## Whether their role's power is on now.
func using(power: Role.Power) -> bool:
	return power_left > 0 and player.role().power == power


## Host only. The key was pressed.
func use_power() -> void:
	var role: Role = player.role()
	if role.power == Role.Power.NONE or power_wait > 0 or power_left > 0 or not player.can_act() \
			or not player.heist.started or not Powers.use(player):
		return
	_power = role.power_time
	power_left = ceili(_power)


## Host only. Fading ends when they do something about someone.
func end_power() -> void:
	_power = minf(_power, 0.01)


## Host only.
func shock(seconds: float) -> void:
	if not down and player.can_act() and not using(Role.Power.BULLDOZE):
		_shock = seconds
		shocked = true


## Host only.
func rush(seconds: float) -> void:
	_rush = seconds
	armor = max_armor()


## Host only. `from` is where it came from, so a shield can stop it.
func take_damage(amount: float, from: Vector3) -> void:
	if down or not player.can_act() or player.heist.complete:
		return
	if player.arms.blocks(from):
		player.arms.show_block.rpc()
		return
	_safe_for = 0.0
	_tell_from.rpc_id(player.name.to_int(), from)
	if using(Role.Power.BULLDOZE):
		amount *= 0.25
	var soaked := minf(armor, amount)
	if soaked > 0.0:
		armor -= soaked
	# Armor eats the whole hit that breaks it, so there is always a warning.
	elif health > amount:
		health -= amount
	else:
		health = 0.0
		_go_down()


## Host only.
func heal() -> void:
	health = max_health()
	armor = max_armor()


## Host only. A teammate patched them up.
func revive() -> void:
	down = false
	bleeding = 0
	health = REVIVED_HEALTH
	armor = max_armor()
	_safe_for = 0.0


func _go_down() -> void:
	_bleed = BLEED_TIME * player.role().bleed_time
	bleeding = int(_bleed)
	down = true
	player.heist.on_player_down(player)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or player.heist.complete:
		return
	if down:
		_bleed -= delta
		if bleeding != ceili(_bleed):
			bleeding = ceili(maxf(_bleed, 0.0))
		if _bleed <= 0.0:
			revive()
			player.heist.arrest(player)
		return
	_run_power(delta)
	_safe_for += delta
	if armor < max_armor() and _safe_for > ARMOR_DELAY * player.role().armor_delay:
		armor = minf(armor + ARMOR_RATE * delta, max_armor())


func _run_power(delta: float) -> void:
	_rush = maxf(_rush - delta, 0.0)
	_shock = maxf(_shock - delta, 0.0)
	if shocked != (_shock > 0.0):
		shocked = _shock > 0.0
	if rushing != (_rush > 0.0):
		rushing = _rush > 0.0
	if power_left > 0:
		_power -= delta
		if using(Role.Power.BULLDOZE):
			for guard in player.heist.here(&"guards"):
				if not guard.is_down() and guard.global_position.distance_to(player.global_position) < 1.25 \
						and player.ground_speed() > 2.0:
					guard.stun()
		if power_left != maxi(ceili(_power), 0):
			power_left = maxi(ceili(_power), 0)
		if power_left == 0:
			_wait = player.role().power_cooldown
			power_wait = ceili(_wait)
	elif power_wait > 0:
		_wait -= delta
		if power_wait != maxi(ceili(_wait), 0):
			power_wait = maxi(ceili(_wait), 0)


@rpc("any_peer", "call_local", "unreliable")
func _tell_from(where: Vector3) -> void:
	if multiplayer.get_remote_sender_id() == 1:
		hurt_from.emit(where)
