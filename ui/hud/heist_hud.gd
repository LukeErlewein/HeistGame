extends Control
## Shows the objective, what you can use, whether you carry loot, and how
## close a guard or camera is to noticing you.

@export var heist: Node

@onready var objective: Label = $Eye/Lens/Objective
@onready var prompt: Label = $Prompt
@onready var progress: ProgressBar = $Progress
@onready var carrying: Label = $Eye/Lens/Carrying
@onready var notice: ProgressBar = $Notice
@onready var caught: Label = $Caught
@onready var heat_name: Label = $Eye/Lens/HeatName
@onready var role: Label = $Eye/Lens/Role
@onready var tips: PanelContainer = $Eye/Lens/Tips

var _caught_time := 0.0
var _tip_wait := 0.0
var _was_home := true


func _enter_tree() -> void:
	for part in [$Notes, $Eye, $Eye/Lens/CrewPanel, $Eye/Lens/JobPanel, $Eye/Lens/Radio, $Eye/Lens/Compass, $Eye/Lens/Log, $Sight, $Marks, $Scan, $Chatter]:
		part.heist = heist


func _ready() -> void:
	heist.i_was_caught.connect(func() -> void: _caught_time = 4.0)


func _process(delta: float) -> void:
	var at_home: bool = heist.in_hideout()
	visible = at_home or (not heist.complete and heist.is_playing(multiplayer.get_unique_id()))
	var player := get_tree().get_first_node_in_group("local_player")
	objective.text = "Get ready, then get in the van" if at_home else heist.objective()
	heat_name.visible = not at_home
	if at_home != _was_home:
		_was_home = at_home
		tips.clear()
	if at_home:
		tips.welcome(delta)
	elif visible and player:
		# Hints look at a lot, so five times a second is plenty.
		_tip_wait += delta
		if _tip_wait >= 0.2:
			tips.update(_tip_wait, heist, player)
			_tip_wait = 0.0
	else:
		tips.clear()
	prompt.visible = player != null and player.interactor.target != null
	progress.visible = player != null and player.interactor.progress() > 0.0
	carrying.visible = player != null and player.is_carrying()
	_update_notice()
	_update_heat()
	_caught_time -= delta
	var is_arrested: bool = player != null and player.is_arrested()
	var is_down: bool = player != null and player.is_down()
	caught.visible = _caught_time > 0.0 or is_arrested or is_down
	caught.text = "You are down! A teammate can patch you up. %d" % player.vitals.bleeding if is_down \
			else "Arrested! Wait for a teammate to free you." if is_arrested \
			else "Caught! Back to the van."
	if prompt.visible:
		prompt.text = _prompt_text(player)
	if player:
		var lines := ""
		if player.role_id() == &"hacker":
			lines += "\nPolice delay: " + ("used" if heist.police.delay_used else "1")
		if heist.in_uniform(player):
			lines += "\nIn uniform: " + ("this looks suspicious!" if player.looks_suspicious() else "act normal")
		if heist.safe_key.holder_id == player.name.to_int():
			lines += "\nYou have the safe key"
		if player.role_id() == &"safecracker":
			lines += "\nBreaching charge: " + ("used" if heist.charge_used else "1")
		# Set once: every change makes the label lay out its text again.
		role.text = lines
	if carrying.visible:
		var in_zone: bool = heist.escape_zone.contains(player.global_position)
		carrying.text = "Carrying %s   %s: %s" % [player.carried_loot().label(), Settings.key_name("drop"),
				"Load the van" if in_zone else "Drop"]
	if progress.visible:
		progress.value = player.interactor.progress()


func _prompt_text(player: Node3D) -> String:
	var lines := PackedStringArray()
	for key in Interactable.KEYS:
		var option: UseOption = player.interactor.target.option_for(player, key)
		if option:
			lines.append("%s %s: %s" % ["Hold" if option.hold_time > 0.0 and not Settings.get_value("toggle_use") else "Press",
					Settings.key_name(key), option.prompt])
	return "\n".join(lines)


func _update_notice() -> void:
	var level: float = heist.my_notice()
	notice.visible = level > 0.01
	notice.value = level
	# The scanner draws it round the crosshair instead.
	notice.self_modulate.a = 0.0 if HudDraw.floating() else 1.0
	notice.modulate = Settings.warning_color(level)


func _update_heat() -> void:
	var heat: Node = heist.heat
	var color: Color = [Color("ede8db"), Settings.warning_color(0.0), Settings.warning_color(1.0)][heat.level]
	heat_name.text = heat.NAMES[heat.level].to_upper()
	if heist.police.arriving_in >= 0:
		heat_name.text += "   Police in %d" % heist.police.arriving_in
	heat_name.modulate = color
	heat_name.rotation = 0.055 if HudDraw.floating() else 0.0
