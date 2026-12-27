extends VBoxContainer
## Everything about one role: what it is for, its power, every advantage and
## what it is worse at. All of it is read from the role file.

const READOUT := preload("res://assets/fonts/readout.ttf")
const POSTER := preload("res://assets/fonts/ozmo_poster.ttf")
const DIM := Color("9a9c98")
const ACID := Color("7dff3c")
const RED := Color("ff4a30")

var _shown: Role


func show_role(role: Role) -> void:
	if role == _shown:
		return
	_shown = role
	for old in get_children():
		old.queue_free()
	add_theme_constant_override("separation", 5)
	var top := HBoxContainer.new()
	add_child(top)
	_label(top, role.display_name.to_upper(), 28, role.color, POSTER).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(top, role.motto, 14, DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label(self, role.description, 14)
	_bars(role)
	var perks := role.perks()
	if role.power != Role.Power.NONE:
		_label(self, "POWER   %s   %d s, ready again after %d s" % [Settings.key_name("power"), role.power_time, role.power_cooldown], 13, role.color)
		_label(self, perks[0].left(1) + perks[0].substr(1) + ".", 14)
		perks.remove_at(0)
	if perks.is_empty():
		return
	_label(self, "%d MORE REASONS TO BRING ONE" % perks.size(), 13, role.color)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	add_child(columns)
	var all: Array[Array] = []
	for line in perks:
		all.append(["+ ", line, ACID])
	for line in role.drawbacks():
		all.append(["- ", line, RED])
	var half := ceili(all.size() / 2.0)
	for side in 2:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 1)
		columns.add_child(column)
		for line: Array in all.slice(side * half, (side + 1) * half):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 2)
			column.add_child(row)
			_label(row, line[0], 13, line[2], READOUT).custom_minimum_size.x = 14
			_label(row, line[1].trim_prefix("+").trim_prefix("-"), 12).size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Five bars to compare roles by at a glance.
func _bars(role: Role) -> void:
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 2)
	add_child(grid)
	var stats := {
		"Toughness": (role.health + role.armor) / 240.0,
		"Speed": inverse_lerp(0.85, 1.2, role.sprint_speed * role.walk_speed),
		"Stealth": clampf(1.5 - (role.guard_visibility + role.camera_visibility + role.step_noise) / 3.0, 0.05, 1.0),
		"Carrying": inverse_lerp(1.8, 3.6, role.bag_speed),
		"Gunplay": clampf(2.6 - role.recoil - role.spread * 0.5 - role.reload_time * 0.4 + (role.spare_ammo - 1.0), 0.1, 1.0),
		"Locks": clampf(1.6 - minf(role.pick_time, role.type_time), 0.1, 1.0),
	}
	for stat: String in stats:
		_label(grid, stat, 12, DIM)
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.step = 0.01
		bar.value = clampf(stats[stat], 0.05, 1.0)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(88, 8)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.modulate = role.color
		grid.add_child(bar)


func _label(into: Control, words: String, size: int, color := Color("ede8db"), font: Font = null) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if font:
		label.add_theme_font_override("font", font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if into == self or size == 12 and into is HBoxContainer else TextServer.AUTOWRAP_OFF
	into.add_child(label)
	return label
