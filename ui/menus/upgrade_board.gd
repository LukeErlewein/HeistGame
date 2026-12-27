extends VBoxContainer
## What the crew can buy once and keep. Anyone may spend, the host pays.

var heist: Node

var _buttons: Dictionary[StringName, Button] = {}
var _fund: Label
var _pips: Dictionary[StringName, Label] = {}


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_fund = Label.new()
	_fund.add_theme_font_size_override("font_size", 14)
	_fund.modulate = Color("ffb85c")
	add_child(_fund)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for id: StringName in Upgrades.ALL:
		var button := Button.new()
		button.custom_minimum_size = Vector2(300, 78)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(func() -> void: heist.buy_upgrade(id))
		grid.add_child(button)
		_buttons[id] = button
		var pips := Label.new()
		pips.add_theme_font_size_override("font_size", 16)
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
		pips.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		pips.modulate = Color("9cff6a")
		button.add_child(pips)
		_pips[id] = pips


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var money: int = heist.fund - Jobs.price(heist.prep)
	_fund.text = "THE WORKBENCH    Crew fund: %s    Bought once, kept for good, for everyone." % Jobs.money(money)
	for id in _buttons:
		var level := Upgrades.level_of(id, heist.jobs_done)
		var price := Upgrades.price_of(id, heist.jobs_done)
		_buttons[id].text = "%s   %s\n%s" % [Upgrades.ALL[id][0], Jobs.money(price) if price else "As good as it gets", Upgrades.ALL[id][1] + (" per level" if price else ", %d times" % level)]
		_buttons[id].disabled = price == 0 or price > money
		_pips[id].text = "I".repeat(level) + "-".repeat(Upgrades.ALL[id][2].size() - level)
