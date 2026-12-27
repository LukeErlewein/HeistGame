extends Control
## Shows the objective, what you can use, whether you carry loot, and how
## close a guard or camera is to noticing you.

@export var heist: Node
@export var crosshair: Control

@onready var objective: Label = $Objective
@onready var prompt: Label = $Prompt
@onready var progress: ProgressBar = $Progress
@onready var carrying: Label = $Carrying
@onready var notice: ProgressBar = $Notice
@onready var caught: Label = $Caught
@onready var heat_name: Label = $HeatName
@onready var heat_bar: ProgressBar = $HeatBar
@onready var role: Label = $Role
@onready var bags: Label = $Bags
@onready var tips: PanelContainer = $Tips

var _caught_time := 0.0
var _wants_crosshair := true


func _enter_tree() -> void:
	$Notes.heist = heist


func _ready() -> void:
	heist.i_was_caught.connect(func() -> void: _caught_time = 4.0)
	Settings.changed.connect(func(_id: String) -> void: _show_crosshair())
	_show_crosshair()


func _process(delta: float) -> void:
	var at_home: bool = heist.in_hideout()
	visible = at_home or (not heist.complete and heist.is_playing(multiplayer.get_unique_id()))
	var player := get_tree().get_first_node_in_group("local_player")
	objective.text = "Get ready, then get in the van" if at_home else heist.objective()
	bags.text = "%s    Crew fund: %s" % [heist.contract().display_name, Jobs.money(heist.fund)] if at_home \
			else "Bags in the van: %d/%d    %s" % [heist.bags_in_van(), heist.bags_needed(), clock(heist.elapsed)]
	heat_name.visible = not at_home
	heat_bar.visible = not at_home
	if at_home:
		tips.welcome(delta)
	elif visible and player:
		tips.update(delta, heist, player)
	else:
		tips.clear()
	crosshair.visible = _wants_crosshair and not (player != null and player.arms.aiming)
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
		role.text = player.role().display_name
		if player.role_id() == &"hacker":
			role.text += "\nPolice delay: " + ("used" if heist.police.delay_used else "1")
		if heist.in_uniform(player):
			role.text += "\nIn uniform: " + ("this looks suspicious!" if player.looks_suspicious() else "act normal")
		if heist.safe_key.holder_id == player.name.to_int():
			role.text += "\nYou have the safe key"
		if player.role_id() == &"safecracker":
			role.text += "\nBreaching charge: " + ("used" if heist.charge_used else "1")
	if carrying.visible:
		var in_zone: bool = heist.escape_zone.contains(player.global_position)
		carrying.text = "Carrying %s   %s: %s" % [player.carried_loot().label(), Settings.key_name("drop"),
				"Load the van" if in_zone else "Drop"]
	if progress.visible:
		progress.value = player.interactor.progress()


static func clock(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


func _prompt_text(player: Node3D) -> String:
	var lines := PackedStringArray()
	for key in Interactable.KEYS:
		var option: UseOption = player.interactor.target.option_for(player, key)
		if option:
			lines.append("%s %s: %s" % ["Hold" if option.hold_time > 0.0 and not Settings.get_value("toggle_use") else "Press",
					Settings.key_name(key), option.prompt])
	return "\n".join(lines)


func _show_crosshair() -> void:
	var size: int = Settings.get_value("crosshair")
	_wants_crosshair = size != Settings.Aim.OFF
	crosshair.scale = Vector2.ONE * (2.5 if size == Settings.Aim.LARGE else 1.0)


func _update_notice() -> void:
	var level: float = heist.my_notice()
	notice.visible = level > 0.01
	notice.value = level
	notice.modulate = Settings.warning_color(level)


func _update_heat() -> void:
	var heat: Node = heist.heat
	var color: Color = [Color("ede8db"), Settings.warning_color(0.0), Settings.warning_color(1.0)][heat.level]
	heat_name.text = "Heat: " + heat.NAMES[heat.level]
	if heist.police.arriving_in >= 0:
		heat_name.text += "\nPolice in %d s" % heist.police.arriving_in
	heat_name.modulate = color
	heat_bar.value = heat.value
	heat_bar.modulate = color
