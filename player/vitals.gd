extends Node
## A player's health. The host owns it, even on other people's players, and the
## Synchronizer below it sends it to everyone.

## Runs on every machine. `amount` is how much was lost.
signal hurt(amount: float)
signal went_down

const MAX_HEALTH := 100.0
const MAX_ARMOR := 60.0
## Seconds without a hit before armor starts to come back, and how fast.
const ARMOR_DELAY := 4.0
const ARMOR_RATE := 20.0
## Seconds a downed player lasts before the police take them.
const BLEED_TIME := 45.0
const REVIVED_HEALTH := 50.0

@export var health := MAX_HEALTH:
	set(value):
		if value < health:
			hurt.emit(health - value)
		health = value
@export var armor := MAX_ARMOR:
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

var _bleed := 0.0
var _safe_for := 0.0

@onready var player: CharacterBody3D = get_parent()


func reset() -> void:
	health = MAX_HEALTH
	armor = MAX_ARMOR
	down = false
	bleeding = 0


## Host only. `from` is where it came from, so a shield can stop it.
func take_damage(amount: float, from: Vector3) -> void:
	if down or not player.can_act() or player.heist.complete:
		return
	if player.arms.blocks(from):
		player.arms.show_block.rpc()
		return
	_safe_for = 0.0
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
	health = MAX_HEALTH
	armor = MAX_ARMOR


## Host only. A teammate patched them up.
func revive() -> void:
	down = false
	bleeding = 0
	health = REVIVED_HEALTH
	armor = MAX_ARMOR
	_safe_for = 0.0


func _go_down() -> void:
	_bleed = BLEED_TIME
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
	_safe_for += delta
	if armor < MAX_ARMOR and _safe_for > ARMOR_DELAY:
		armor = minf(armor + ARMOR_RATE * delta, MAX_ARMOR)
