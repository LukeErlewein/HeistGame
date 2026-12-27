extends Node
## Autoload ("Settings"). What the player chose, saved on their own computer.
## Nothing here is shared with the other players.
##
## To add a setting, add a line to PAGES. The settings screen builds itself from
## that. Read it with `Settings.get_value("id")`, and listen to `changed`.

signal changed(id: String)

enum Aim { OFF, NORMAL, LARGE }

const SAVE_PATH := "user://settings.cfg"
const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440),
]
const FRAME_CAPS: Array[int] = [30, 60, 90, 120, 144, 240, 0]
## What each quality level sets.
const QUALITY := {
	"render_scale": [60, 80, 100, 100],
	"shadows": [1, 2, 3, 4],
	"anti_aliasing": [0, 0, 0, 3],
	"effects": [0, 1, 2, 2],
}
## Everything that can be put on another key, and what it is called.
const KEYS := {
	"move_forward": "Move forward", "move_back": "Move back", "move_left": "Move left", "move_right": "Move right",
	"jump": "Jump", "sprint": "Sprint", "crouch": "Crouch", "interact": "Use", "gear": "Gear or special move",
	"drop": "Drop or throw loot", "fire": "Shoot", "aim": "Aim", "reload": "Reload", "weapon_main": "Main weapon",
	"weapon_sidearm": "Sidearm", "holster": "Put weapon away", "gadget": "Use gadget",
	"flashlight": "Flashlight", "mask": "Mask on or off", "shout": "Shout", "mark": "Point something out", "power": "Role power", "help": "Help",
}

## Choices are saved by their number, starting at 0. Sliders are whole numbers.
const PAGES := {
	"Graphics": [
		{"id": "window_mode", "name": "Window", "choices": ["Windowed", "Borderless fullscreen", "Exclusive fullscreen"], "default": 0},
		{"id": "window_size", "name": "Window size", "choices": ["1152 x 648", "1280 x 720", "1600 x 900", "1920 x 1080", "2560 x 1440"], "default": 0,
				"about": "Only when windowed."},
		{"id": "quality", "name": "Quality", "choices": ["Low", "Medium", "High", "Very high", "Custom"], "default": 2, "unsaved": true,
				"about": "Sets the four settings below."},
		{"id": "render_scale", "name": "Picture detail", "from": 50, "to": 100, "step": 5, "unit": "%", "default": 100,
				"about": "Lower is blurrier and much faster."},
		{"id": "shadows", "name": "Shadows", "choices": ["Off", "Low", "Medium", "High", "Very high"], "default": 3},
		{"id": "anti_aliasing", "name": "Smooth edges", "choices": ["Off", "Fast (FXAA)", "2x MSAA", "4x MSAA"], "default": 0},
		{"id": "effects", "name": "Glow, reflections and fog", "choices": ["Off", "Some", "All"], "default": 2,
				"about": "Turn this down first if the game is slow."},
		{"id": "vsync", "name": "V-Sync", "default": true, "about": "Stops the picture tearing. Adds a little delay."},
		{"id": "frame_cap", "name": "Frame rate limit", "choices": ["30", "60", "90", "120", "144", "240", "None"], "default": 6},
		{"id": "field_of_view", "name": "Field of view", "from": 60, "to": 110, "step": 1, "unit": "°", "default": 80},
		{"id": "brightness", "name": "Brightness", "from": 60, "to": 160, "step": 5, "unit": "%", "default": 100},
		{"id": "show_fps", "name": "Show frame rate", "default": false},
	],
	"Controls": [
		{"id": "mouse_sensitivity", "name": "Mouse speed", "from": 10, "to": 300, "step": 5, "unit": "%", "default": 100},
		{"id": "invert_y", "name": "Flip up and down", "default": false},
		{"id": "toggle_crouch", "name": "Crouch", "choices": ["Hold", "Press once"], "default": 0},
		{"id": "toggle_sprint", "name": "Sprint", "choices": ["Hold", "Press once"], "default": 0},
		{"id": "toggle_use", "name": "Longer jobs", "choices": ["Hold", "Press once"], "default": 0,
				"about": "Such as opening the safe. Press again to stop."},
		{"id": "easy_locks", "name": "Dials turn themselves", "default": false,
				"about": "Cracking a safe only takes time, not a steady hand."},
	],
	"Sound": [
		{"id": "volume_master", "name": "Everything", "from": 0, "to": 100, "step": 5, "unit": "%", "default": 80},
		{"id": "volume_music", "name": "Music", "from": 0, "to": 100, "step": 5, "unit": "%", "default": 60},
		{"id": "volume_effects", "name": "Effects", "from": 0, "to": 100, "step": 5, "unit": "%", "default": 100},
		{"id": "volume_ambience", "name": "Background", "from": 0, "to": 100, "step": 5, "unit": "%", "default": 70},
		{"id": "volume_interface", "name": "Menus", "from": 0, "to": 100, "step": 5, "unit": "%", "default": 70},
		{"id": "output_device", "name": "Play through", "devices": true, "default": "Default"},
		{"id": "mute_in_background", "name": "Mute when in another window", "default": false},
		{"id": "mono", "name": "Same sound in both ears", "default": false},
	],
	"Accessibility": [
		{"id": "ui_scale", "name": "Text and menu size", "from": 80, "to": 140, "step": 10, "unit": "%", "default": 100},
		{"id": "captions", "name": "Captions for sounds", "default": false, "about": "Shows what you hear and where it is."},
		{"id": "hud_float", "name": "Floating display", "default": true,
				"about": "The display in your eye bends, trails behind and flickers. Off: flat and still."},
		{"id": "hud_background", "name": "Dark boxes behind game text", "default": false},
		{"id": "crosshair", "name": "Crosshair", "choices": ["Off", "Normal", "Large"], "default": 1},
		{"id": "meter_colors", "name": "Warning colors", "choices": ["Yellow and red", "Blue and orange"], "default": 0,
				"about": "Blue and orange are easier to tell apart if you are color-blind."},
		{"id": "clear_picture", "name": "Plain picture", "default": false,
				"about": "Turns off rain, fog and glow, so things are easier to make out."},
		{"id": "camera_motion", "name": "Camera movement", "from": 0, "to": 100, "step": 10, "unit": "%", "default": 100,
				"about": "How much steps, landings and shots move the picture."},
		{"id": "reduce_flashing", "name": "Fewer flashes", "default": false, "about": "Steady alarm lights and softer explosions."},
		{"id": "hints", "name": "Show hints", "default": true},
		{"id": "hint_time", "name": "Hints stay for", "from": 5, "to": 30, "step": 1, "unit": " s", "default": 9},
	],
}

var _path := SAVE_PATH
var _values := {}
var _info := {}
## action -> "key:69" or "mouse:2". Only the ones the player changed.
var _keys := {}
var _default_events := {}
var _save_timer := Timer.new()
var _fps: Label


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--settings="):
			_path = argument.trim_prefix("--settings=")
	for page: String in PAGES:
		for info: Dictionary in PAGES[page]:
			_info[info.id] = info
			_values[info.id] = info.default
	for action: String in KEYS:
		_default_events[action] = InputMap.action_get_events(action)
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.5
	_save_timer.timeout.connect(_save)
	add_child(_save_timer)
	get_tree().node_added.connect(_on_node_added)
	_load()
	for id: String in _values:
		# Leave the window and frame rate alone unless the player chose something.
		if id not in ["window_mode", "window_size", "frame_cap", "output_device"] or _values[id] != _info[id].default:
			_apply(id)


func _exit_tree() -> void:
	if not _save_timer.is_stopped():
		_save()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN] and _values:
		_apply("volume_master")


func _process(_delta: float) -> void:
	if _fps:
		_fps.text = "%d fps" % Engine.get_frames_per_second()


# --- Values ---

func get_value(id: String) -> Variant:
	if id == "quality":
		return _quality()
	return _values[id]


func set_value(id: String, value: Variant) -> void:
	value = _checked(id, value)
	if id == "quality":
		if value < QUALITY.shadows.size():
			for part: String in QUALITY:
				set_value(part, QUALITY[part][value])
		return
	if value == _values[id]:
		return
	_values[id] = value
	_apply(id)
	changed.emit(id)
	_save_timer.start()


func reset_page(page: String) -> void:
	for info: Dictionary in PAGES[page]:
		if not info.get("unsaved", false):
			set_value(info.id, info.default)
	if page == "Controls":
		_keys.clear()
		for action: String in KEYS:
			_use_key(action)
		changed.emit("keys")
		_save_timer.start()


## Yellow then red, or blue then orange. `level` goes from 0 to 1.
func warning_color(level: float) -> Color:
	var colors: Array = [Color("ffb04a"), Color("ff4a30")] if _values.meter_colors == 0 \
			else [Color("6cc5ff"), Color("ff8a1f")]
	return colors[0].lerp(colors[1], level)


# A saved file can be edited or old, so nothing from it is trusted as it is.
func _checked(id: String, value: Variant) -> Variant:
	var info: Dictionary = _info[id]
	if typeof(value) == TYPE_FLOAT and typeof(info.default) == TYPE_INT and is_finite(value):
		value = roundi(value)
	if typeof(value) != typeof(info.default):
		return info.default
	if "choices" in info:
		return clampi(value, 0, info.choices.size() - 1)
	if "from" in info:
		return clampi(value, info.from, info.to)
	return value


func _quality() -> int:
	for level in QUALITY.shadows.size():
		if QUALITY.keys().all(func(part: String) -> bool: return _values[part] == QUALITY[part][level]):
			return level
	return QUALITY.shadows.size()


# --- Saving ---

## Where the crew's money is kept: next to the settings, so test windows
## with their own settings have their own money too.
func save_path() -> String:
	return _path.get_basename() + "_crew.cfg" if _path != SAVE_PATH else "user://crew.cfg"


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(_path) != OK:
		return
	for id: String in _values:
		if file.has_section_key("settings", id):
			_values[id] = _checked(id, file.get_value("settings", id))
	for action: String in KEYS:
		var saved: Variant = file.get_value("keys", action, "")
		if saved is String and _to_event(saved):
			_keys[action] = saved
			_use_key(action)


func _save() -> void:
	var file := ConfigFile.new()
	for id: String in _values:
		if not _info[id].get("unsaved", false):
			file.set_value("settings", id, _values[id])
	for action: String in _keys:
		file.set_value("keys", action, _keys[action])
	if file.save(_path) != OK:
		push_warning("Could not save the settings to %s" % _path)


# --- Keys ---

## Puts an action on another key or mouse button. If something else already used
## it, that gets the old key instead. Returns that action, or "".
func set_key(action: String, event: InputEvent) -> String:
	var code := _to_code(event)
	if code.is_empty():
		return ""
	var old := _codes(action)
	var other := ""
	for candidate: String in KEYS:
		if candidate != action and code in _codes(candidate):
			other = candidate
	if other:
		_keys[other] = old[0]
		_use_key(other)
	_keys[action] = code
	_use_key(action)
	changed.emit("keys")
	_save_timer.start()
	return other


## What to call a key on screen, such as "E" or "Right mouse button".
func key_name(action: String) -> String:
	var names := PackedStringArray()
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton:
			names.append({1: "Left mouse button", 2: "Right mouse button", 3: "Middle mouse button"}.get(
					event.button_index, "Mouse button %d" % event.button_index))
		elif event is InputEventKey:
			# Named after what is printed on this keyboard, not the US position.
			var key: Key = event.physical_keycode
			if DisplayServer.get_name() != "headless":
				key = DisplayServer.keyboard_get_keycode_from_physical(key)
			names.append(OS.get_keycode_string(key if key else event.physical_keycode))
	return " or ".join(names)


## Fills in keys: "Press {drop} to drop it" becomes "Press G to drop it".
func with_keys(text: String) -> String:
	for action: String in KEYS:
		if text.contains("{%s}" % action):
			text = text.replace("{%s}" % action, key_name(action))
	return text


func _codes(action: String) -> Array:
	return InputMap.action_get_events(action).map(_to_code)


func _to_code(event: InputEvent) -> String:
	if event is InputEventKey and event.physical_keycode not in [KEY_NONE, KEY_ESCAPE]:
		return "key:%d" % event.physical_keycode
	# The wheel can't be held down, so it is left out.
	if event is InputEventMouseButton and event.button_index not in [4, 5, 6, 7]:
		return "mouse:%d" % event.button_index
	return ""


func _to_event(code: String) -> InputEvent:
	var number := code.get_slice(":", 1).to_int()
	if code.begins_with("key:") and number > 0 and number != KEY_ESCAPE:
		var key := InputEventKey.new()
		key.physical_keycode = number as Key
		return key
	if code.begins_with("mouse:") and number in [1, 2, 3, 8, 9]:
		var button := InputEventMouseButton.new()
		button.button_index = number as MouseButton
		return button
	return null


func _use_key(action: String) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in [_to_event(_keys[action])] if action in _keys else _default_events[action]:
		InputMap.action_add_event(action, event)


# --- Making it happen ---

func _apply(id: String) -> void:
	var value: Variant = _values[id]
	var root := get_tree().root
	match id:
		"window_mode", "window_size":
			_apply_window()
		"render_scale":
			root.scaling_3d_scale = value / 100.0
			root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if value < 100 else Viewport.SCALING_3D_MODE_BILINEAR
		"shadows":
			_apply_shadows(value)
		"anti_aliasing":
			root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if value == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
			root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][value]
		"vsync":
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if value else DisplayServer.VSYNC_DISABLED)
		"frame_cap":
			Engine.max_fps = FRAME_CAPS[value]
		"effects", "brightness":
			for node in root.find_children("*", "WorldEnvironment", true, false):
				_set_up_environment(node)
		"clear_picture":
			get_tree().set_group("weather", "visible", not value)
			for node in root.find_children("*", "WorldEnvironment", true, false):
				_set_up_environment(node)
		"show_fps":
			_show_fps(value)
		"volume_master", "mute_in_background":
			_set_volume("Master", _values.volume_master)
			if _values.mute_in_background and not root.has_focus():
				AudioServer.set_bus_mute(0, true)
		"volume_music":
			_set_volume("Music", value)
		"volume_effects":
			_set_volume("Effects", value)
		"volume_ambience":
			_set_volume("Ambience", value)
		"volume_interface":
			_set_volume("Interface", value)
		"mono":
			AudioServer.set_bus_effect_enabled(0, 0, value)
		"output_device":
			AudioServer.output_device = value if value in AudioServer.get_output_device_list() else "Default"
		"ui_scale":
			root.content_scale_factor = value / 100.0
		"hud_background":
			_set_hud_background(value)


func _apply_window() -> void:
	# The game tab inside the Godot editor can't change its own window.
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	var mode: int = _values.window_mode
	if mode > 0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if mode == 1
				else DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var size := WINDOW_SIZES[_values.window_size].min(screen.size)
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


func _apply_shadows(level: int) -> void:
	var size: int = [1024, 1024, 2048, 4096, 8192][level]
	var quality: int = [
		RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][level]
	get_tree().root.positional_shadow_atlas_size = size
	RenderingServer.directional_shadow_atlas_set_size(size, true)
	RenderingServer.positional_soft_shadow_filter_set_quality(quality)
	RenderingServer.directional_soft_shadow_filter_set_quality(quality)
	for light in get_tree().root.find_children("*", "Light3D", true, false):
		_set_up_light(light)


## Anything that enters the game later gets the same treatment.
func _on_node_added(node: Node) -> void:
	if node is Light3D:
		_set_up_light(node)
	elif node is WorldEnvironment:
		_set_up_environment(node)
	elif node.is_in_group("weather"):
		node.visible = not _values.clear_picture


func _set_up_light(light: Light3D) -> void:
	if not light.has_meta("casts_shadow"):
		light.set_meta("casts_shadow", light.shadow_enabled)
	light.shadow_enabled = light.get_meta("casts_shadow") and _values.shadows > 0
	if light is OmniLight3D:
		# Two pictures of the room per lamp instead of six.
		light.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	if light is DirectionalLight3D:
		# The city's glow: no shadows beyond the end of the street.
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		light.directional_shadow_max_distance = 60.0
		# Tighter than usual, or it shines in between the walls and the roof.
		light.shadow_normal_bias = 0.8
		light.shadow_bias = 0.05
	elif light.distance_fade_enabled:
		light.distance_fade_shadow = 13.0


## Effects can only be turned down here. A level decides which it has.
func _set_up_environment(world: WorldEnvironment) -> void:
	var air := world.environment
	if air == null:
		return
	if not world.has_meta("effects"):
		var had := {"adjustment_brightness": air.adjustment_brightness if air.adjustment_enabled else 1.0}
		for effect: String in ["ssr_enabled", "ssil_enabled", "ssao_enabled", "glow_enabled", "volumetric_fog_enabled"]:
			had[effect] = air.get(effect)
		world.set_meta("effects", had)
	var original: Dictionary = world.get_meta("effects")
	for effect: String in original:
		if effect != "adjustment_brightness":
			var needed := 2 if effect in ["ssr_enabled", "ssil_enabled", "volumetric_fog_enabled"] else 1
			var blurs := effect in ["glow_enabled", "volumetric_fog_enabled"]
			air.set(effect, original[effect] and _values.effects >= needed and not (blurs and _values.clear_picture))
	air.adjustment_brightness = original.adjustment_brightness * _values.brightness / 100.0
	if _values.brightness != 100:
		air.adjustment_enabled = true


func _set_volume(bus: String, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(pow(percent / 100.0, 1.5)))
	AudioServer.set_bus_mute(index, percent == 0)


func _set_hud_background(on: bool) -> void:
	var theme := ThemeDB.get_project_theme()
	if on:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.05, 0.08, 0.08, 0.88)
		box.set_content_margin_all(6)
		theme.set_stylebox("normal", "HudLabel", box)
	elif theme.has_stylebox("normal", "HudLabel"):
		theme.clear_stylebox("normal", "HudLabel")


func _show_fps(on: bool) -> void:
	if on and _fps == null:
		var layer := CanvasLayer.new()
		layer.name = "FrameRate"
		layer.layer = 100
		add_child(layer)
		_fps = Label.new()
		_fps.theme_type_variation = &"HudLabel"
		_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		_fps.position.x = 12
		layer.add_child(_fps)
	elif not on and _fps:
		_fps.get_parent().queue_free()
		_fps = null
