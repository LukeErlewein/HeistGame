extends VBoxContainer
## What everyone did, on the last screen.

const READOUT := preload("res://assets/fonts/readout.ttf")
const HEAD := ["", "BAGS", "GUARDS", "SHOTS HIT", "TIED UP", "RESCUES", "DOWNS"]


func fill(heist: Node) -> void:
	for old in get_children():
		old.queue_free()
	var report: Dictionary = heist.report
	var titles := Score.titles(report)
	var table := GridContainer.new()
	table.columns = HEAD.size()
	table.add_theme_constant_override("h_separation", 22)
	table.add_theme_constant_override("v_separation", 10)
	add_child(table)
	for title: String in HEAD:
		_cell(table, title, 12, Color("9a9c98"))
	for player in heist.players.get_children():
		var id: int = player.name.to_int()
		if id not in report:
			continue
		var counts: Dictionary = report[id]
		var who := VBoxContainer.new()
		who.add_theme_constant_override("separation", 0)
		table.add_child(who)
		_cell(who, "P%d  %s" % [player.slot + 1, player.role().display_name], 17, player.role().color, null, false)
		_cell(who, "%s: %s" % titles[id], 13, Color("ede8db"), null, false)
		var shots := "%d%%" % Score.accuracy(counts) if counts.shots else "-"
		for value: String in [str(counts.bags), str(counts.guards), shots, str(counts.tied), str(counts.saves), str(counts.downs)]:
			_cell(table, value, 22, Color("ede8db"), READOUT)


func _cell(into: Control, words: String, size: int, color: Color, font: Font = null, centered := true) -> void:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if font:
		label.add_theme_font_override("font", font)
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	into.add_child(label)
