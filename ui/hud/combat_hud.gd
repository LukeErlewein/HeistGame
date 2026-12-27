extends Control
## The red edge of the screen when you are hurt.

var _player: Node3D
var _pain := 0.0
var _armor := 0.0
var _heart: AudioStreamPlayer

@onready var pain: TextureRect = $Pain


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("local_player")
	if player != _player:
		_player = player
		if player:
			player.vitals.hurt.connect(_on_hurt)
	if player == null:
		return
	var vitals: Node = player.vitals
	if vitals.armor != _armor and not player.heist.in_hideout():
		if vitals.armor <= 0.0:
			Sound.play(&"armor_break")
		elif _armor < vitals.max_armor() and vitals.armor >= vitals.max_armor():
			Sound.play(&"armor_back")
	_armor = vitals.armor
	var weak: bool = vitals.health < vitals.max_health() * 0.35 or vitals.down
	if _heart == null:
		_heart = Sound.loop_everywhere(&"heart_loop", self)
	if _heart.playing != weak:
		_heart.playing = weak
	_pain = move_toward(_pain, 0.55 if player.is_down() else 0.0, delta * 0.9)
	pain.visible = _pain > 0.01
	pain.modulate.a = _pain * (0.5 if Settings.get_value("reduce_flashing") else 1.0)


func _on_hurt(amount: float) -> void:
	_pain = minf(_pain + 0.2 + amount * 0.015, 0.9)
	Sound.play(&"hurt")
