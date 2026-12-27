extends VBoxContainer
## The jobs on offer, and what to spend the crew's money on first.

@export var heist: Node

var _jobs: Dictionary[StringName, Button] = {}
var _nights: Array[Button] = []
var _prep: Dictionary[StringName, Button] = {}

@onready var job_row: GridContainer = $Jobs
@onready var night_row: HBoxContainer = $Nights
@onready var about: Label = $About
@onready var dares: RichTextLabel = $Dares
@onready var fund: Label = $Fund
@onready var prep_grid: GridContainer = $Prep


func _ready() -> void:
	for id in Jobs.ALL:
		var button := _button("%s\n%s" % [Jobs.find(id).display_name, "Bank" if Jobs.find(id).site == &"Bank" else "Ozmo's"], 42)
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(func() -> void: heist.choose_job(id))
		job_row.add_child(button)
		_jobs[id] = button
	for level in Nights.ALL.size():
		var button := _button(Nights.ALL[level].name, 30)
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(func() -> void: heist.choose_night(level))
		night_row.add_child(button)
		_nights.append(button)
	for id in Jobs.PREP:
		var button := _button("%s   %s\n%s" % [Jobs.PREP[id][0], Jobs.money(Jobs.PREP[id][2]), Jobs.PREP[id][1]], 52)
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(func() -> void: heist.toggle_prep(id))
		prep_grid.add_child(button)
		_prep[id] = button


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	for id in _jobs:
		_jobs[id].set_pressed_no_signal(heist.job == id)
		_jobs[id].disabled = not multiplayer.is_server() and heist.job != id
	var left: int = heist.fund - Jobs.price(heist.prep)
	about.text = "%s\nBags: %d of %d.  Pays x%s.%s" % [heist.contract().description, heist.bags_needed(),
			heist.bags_in_level(), snappedf(heist.pay_rate(), 0.01),
			"" if multiplayer.is_server() else "  The host picks."]
	about.text += "\n%s: %s." % [heist.tonight().name, heist.tonight().about]
	var best := Nights.best(heist.job, heist.jobs_done)
	for level in _nights.size():
		_nights[level].set_pressed_no_signal(heist.night == level)
		_nights[level].disabled = not multiplayer.is_server() and heist.night != level
		_nights[level].text = "%s  x%s%s" % [Nights.ALL[level].name, Nights.ALL[level].pay, "  DONE" if level <= best else ""]
	dares.text = "DARES, %s each\n" % Jobs.money(Dares.pay(heist))
	for id: StringName in Dares.BY_JOB[heist.job]:
		dares.text += "%s  %s: %s\n" % ["[color=#a6ff4d]DONE[/color]" if Dares.is_done(id, heist.job, heist.jobs_done) else "[color=#9a9c98]OPEN[/color]",
				Dares.ALL[id][0], Dares.text(id, heist.job)]
	for id in _jobs:
		_jobs[id].text = "%s\n%s  %d/3" % [Jobs.find(id).display_name, "Bank" if Jobs.find(id).site == &"Bank" else "Ozmo's",
				Dares.done_count(id, heist.jobs_done)]
	fund.text = "PREPARE    Crew fund: %s" % Jobs.money(left)
	for id in _prep:
		_prep[id].set_pressed_no_signal(id in heist.prep)
		_prep[id].disabled = id not in heist.prep and Jobs.PREP[id][2] > left


func _button(words: String, height: float) -> Button:
	var button := Button.new()
	button.text = words
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(150, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", 14)
	return button
