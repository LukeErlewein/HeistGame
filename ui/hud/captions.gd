extends VBoxContainer
## Says what can be heard and from which side, for anyone who can't hear it.
## Turned on in the settings.

const SHOW_TIME := 2.5
const MOST := 4

## Words -> {label, time left}.
var _lines := {}


func _ready() -> void:
	Sound.captioned.connect(_on_captioned)
	Settings.changed.connect(func(id: String) -> void:
		if id == "captions":
			_clear())


func _process(delta: float) -> void:
	for words: String in _lines.keys():
		_lines[words].time -= delta
		if _lines[words].time <= 0.0:
			_remove(words)


func _on_captioned(words: String, where: Vector3) -> void:
	if not Settings.get_value("captions"):
		return
	if words not in _lines:
		if _lines.size() >= MOST:
			_remove(_lines.keys()[0])
		var label := Label.new()
		label.theme_type_variation = &"HudLabel"
		label.size_flags_horizontal = SIZE_SHRINK_END
		add_child(label)
		_lines[words] = {"label": label, "time": 0.0}
	_lines[words].label.text = "%s (%s)" % [words, _side(where)]
	_lines[words].time = SHOW_TIME


func _side(where: Vector3) -> String:
	var camera := get_tree().root.get_camera_3d()
	if camera == null:
		return "nearby"
	var offset := camera.global_basis.inverse() * (where - camera.global_position)
	if Vector2(offset.x, offset.z).length() < 1.5:
		return "above" if offset.y > 2.0 else "below" if offset.y < -2.5 else "right here"
	if absf(offset.x) > absf(offset.z):
		return "right" if offset.x > 0.0 else "left"
	return "behind" if offset.z > 0.0 else "ahead"


func _remove(words: String) -> void:
	_lines[words].label.queue_free()
	_lines.erase(words)


func _clear() -> void:
	for words: String in _lines.keys():
		_remove(words)
