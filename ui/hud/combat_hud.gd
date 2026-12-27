extends Control
## Health, armor, ammo and hits. Everything here reads the local player.

const HEALTH := Color("ff4a30")
const ARMOR := Color("e6f0ff")

var _player: Node3D
var _hit_for := 0.0
var _pain := 0.0

@onready var health: ProgressBar = $Health
@onready var armor: ProgressBar = $Armor
@onready var ammo: Label = $Ammo
@onready var gun: Label = $Gun
@onready var gadget: Label = $Gadget
@onready var hit_mark: Control = $HitMark
@onready var pain: TextureRect = $Pain


func _ready() -> void:
	health.modulate = HEALTH
	armor.modulate = ARMOR


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("local_player")
	if player != _player:
		_player = player
		if player:
			player.arms.hit.connect(_on_hit)
			player.vitals.hurt.connect(_on_hurt)
	if player == null:
		return
	health.value = player.vitals.health
	health.max_value = player.vitals.MAX_HEALTH
	armor.value = player.vitals.armor
	armor.max_value = player.vitals.MAX_ARMOR
	_show_weapon(player.arms)
	_hit_for -= delta
	hit_mark.visible = _hit_for > 0.0
	_pain = move_toward(_pain, 0.55 if player.is_down() else 0.0, delta * 0.9)
	pain.visible = _pain > 0.01
	pain.modulate.a = _pain * (0.5 if Settings.get_value("reduce_flashing") else 1.0)


func _show_weapon(arms: Node3D) -> void:
	var held: Weapon = arms.weapon()
	gun.visible = held != null
	ammo.visible = held != null
	if held:
		gun.text = held.display_name
		var id: StringName = arms.id_in(arms.net_hands)
		if held.magazine == 0:
			ammo.text = "-"
		elif arms.reloading > 0.0:
			ammo.text = "Reloading"
		else:
			var left: Array = arms.ammo.get(id, [0, 0])
			ammo.text = "%d / %d" % left
			ammo.modulate = Settings.warning_color(1.0) if left[0] * 4 <= held.magazine else Color.WHITE
	gadget.text = "%s  x%d   %s" % [arms.gadget().display_name, arms.gadgets_left, Settings.key_name("gadget")]


func _on_hit(broke: bool) -> void:
	_hit_for = 0.22 if broke else 0.12
	hit_mark.modulate = Settings.warning_color(1.0) if broke else Color.WHITE


func _on_hurt(amount: float) -> void:
	_pain = minf(_pain + 0.2 + amount * 0.015, 0.9)
	Sound.play(&"hurt")
