extends Control
## The settings. Builds a tab for each page in the Settings autoload, so new
## settings show up here on their own. Changes work and save at once.

const CONTROL_WIDTH := 290.0

## Setting id -> a function that shows its current value.
var _refresh := {}
var _key_buttons := {}
var _waiting_for := ""

@onready var tabs: TabContainer = %Tabs
@onready var note: Label = %Note
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	for page: String in Settings.PAGES:
		_build_page(page)
	close_button.pressed.connect(hide)
	%ResetButton.pressed.connect(func() -> void:
		var page := tabs.get_current_tab_control().name
		Settings.reset_page(page)
		_say("%s is back to how it was at the start." % page))
	tabs.tab_changed.connect(func(_tab: int) -> void:
		_stop_waiting()
		_say(""))
	Settings.changed.connect(func(_id: String) -> void: _show_values())
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(_fit)
	_fit()


## Catches the next key or mouse button while one is being changed.
func _input(event: InputEvent) -> void:
	if _waiting_for.is_empty() or not (event is InputEventKey or event is InputEventMouseButton) \
			or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	var action := _waiting_for
	_stop_waiting()
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		_say("Nothing changed.")
		return
	var old := Settings.key_name(action)
	var other := Settings.set_key(action, event)
	if other:
		_say("%s used that key, so it is now on %s." % [Settings.KEYS[other], Settings.key_name(other)])
	elif Settings.key_name(action) == old:
		_say("Nothing changed.")
	else:
		_say("%s is now %s." % [Settings.KEYS[action], Settings.key_name(action)])


func _build_page(page: String) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = page
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	tabs.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	scroll.add_child(column)
	for info: Dictionary in Settings.PAGES[page]:
		var control: Control
		if "choices" in info:
			control = _choice(info.id, info.choices)
		elif "from" in info:
			control = _slider(info)
		elif "devices" in info:
			control = _devices(info.id)
		else:
			control = _switch(info.id)
		_add_row(column, info.name, info.get("about", ""), control)
	if page == "Controls":
		for action: String in Settings.KEYS:
			_add_row(column, Settings.KEYS[action], "", _key_button(action))


func _add_row(column: VBoxContainer, words: String, about: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	var title := Label.new()
	title.text = words
	text.add_child(title)
	if about:
		var small := Label.new()
		small.text = about
		small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		small.add_theme_font_size_override("font_size", 13)
		text.add_child(small)
	control.custom_minimum_size = Vector2(CONTROL_WIDTH, 38)
	control.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(text)
	row.add_child(control)
	# Room for the shadow and the scroll bar.
	var edge := Control.new()
	edge.custom_minimum_size.x = 6
	row.add_child(edge)
	column.add_child(row)


func _choice(id: String, choices: Array) -> OptionButton:
	var button := OptionButton.new()
	for choice: String in choices:
		button.add_item(choice)
	button.item_selected.connect(func(index: int) -> void: Settings.set_value(id, index))
	_refresh[id] = func() -> void: button.selected = Settings.get_value(id)
	if id == "quality":
		# Custom is only what it says when the four don't match a level.
		button.set_item_disabled(choices.size() - 1, true)
	return button


func _slider(info: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var slider := HSlider.new()
	slider.min_value = info.from
	slider.max_value = info.to
	slider.step = info.step
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	slider.custom_minimum_size.y = 28
	var number := Label.new()
	number.custom_minimum_size.x = 58
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(slider)
	row.add_child(number)
	if info.id == "ui_scale":
		# Wait until it is let go, or the slider would move under the mouse.
		slider.value_changed.connect(func(value: float) -> void: number.text = "%d%s" % [value, info.unit])
		slider.drag_ended.connect(func(_changed: bool) -> void: Settings.set_value(info.id, int(slider.value)))
		slider.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventKey and not event.is_pressed():
				Settings.set_value(info.id, int(slider.value)))
	else:
		slider.value_changed.connect(func(value: float) -> void: Settings.set_value(info.id, int(value)))
	if info.id in ["volume_master", "volume_effects"]:
		# So you can hear how loud it is.
		slider.drag_ended.connect(func(_changed: bool) -> void: Sound.play(&"bag_drop"))
	_refresh[info.id] = func() -> void:
		slider.set_value_no_signal(Settings.get_value(info.id))
		number.text = "%d%s" % [Settings.get_value(info.id), info.unit]
	return row


func _switch(id: String) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.toggled.connect(func(on: bool) -> void: Settings.set_value(id, on))
	_refresh[id] = func() -> void:
		button.set_pressed_no_signal(Settings.get_value(id))
		button.text = "On" if button.button_pressed else "Off"
	return button


func _devices(id: String) -> OptionButton:
	var button := OptionButton.new()
	button.clip_text = true
	button.item_selected.connect(func(index: int) -> void: Settings.set_value(id, button.get_item_text(index)))
	_refresh[id] = func() -> void:
		button.clear()
		for device in AudioServer.get_output_device_list():
			button.add_item(device)
			if device == Settings.get_value(id):
				button.selected = button.item_count - 1
	return button


func _key_button(action: String) -> Button:
	var button := Button.new()
	button.pressed.connect(func() -> void:
		_stop_waiting()
		# The click itself must not count as the new key.
		_begin_waiting.call_deferred(action))
	_key_buttons[action] = button
	return button


func _begin_waiting(action: String) -> void:
	_waiting_for = action
	_key_buttons[action].text = "Press a key..."
	_say("Press a key or mouse button for %s. Esc cancels." % Settings.KEYS[action])


func _stop_waiting() -> void:
	_waiting_for = ""
	_show_values()


func _show_values() -> void:
	if not visible:
		return
	for id: String in _refresh:
		_refresh[id].call()
	for action: String in _key_buttons:
		if action != _waiting_for:
			_key_buttons[action].text = Settings.key_name(action)


func _on_visibility_changed() -> void:
	_stop_waiting()
	_say("")
	if visible:
		tabs.get_tab_bar().grab_focus()


func _say(words: String) -> void:
	note.text = words


func _fit() -> void:
	tabs.custom_minimum_size = Vector2(800, 480).min(size - Vector2(90, 170))
