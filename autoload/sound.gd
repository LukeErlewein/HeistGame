extends Node
## Autoload ("Sound"). Plays every sound by name. Each machine makes its own
## sounds from what it sees change, so nothing here is sent over the network.
##
## `play` is for menus and for things that happen to you. `play_at` is for a
## place in the level. `loop` gives back a player you start and stop yourself.

## Something was heard nearby, for the captions.
signal captioned(words: String, where: Vector3)

const FOLDER := "res://assets/audio/sfx/%s.wav"
const MUSIC := "res://assets/audio/music/%s.wav"
const LAYERS: Array[String] = ["base", "tune", "tense", "alarm", "assault", "lounge"]

## db: how loud. far: how many meters it carries. bus: which volume slider.
## files: picks one at random. caption: what the captions say.
const SOUNDS := {
	&"ui_hover": {"db": -16.0, "bus": &"Interface"},
	&"ui_click": {"db": -8.0, "bus": &"Interface"},
	&"step": {"files": ["step_1", "step_2", "step_3", "step_4"], "db": -10.0, "far": 14.0},
	&"guard_step": {"files": ["guard_step_1", "guard_step_2"], "db": -3.0, "far": 18.0, "caption": "Heavy footsteps", "every": 4.0},
	&"land": {"db": -6.0, "far": 16.0},
	&"body_fall": {"db": 0.0, "far": 22.0, "caption": "Someone falls over"},
	&"bag_up": {"db": -5.0, "far": 14.0},
	&"bag_drop": {"db": 0.0, "far": 20.0, "caption": "A bag lands"},
	&"safe_open": {"db": 2.0, "far": 25.0, "caption": "The safe opens"},
	&"safe_tear": {"db": 5.0, "far": 40.0, "caption": "Metal tears"},
	&"case_open": {"db": -2.0, "far": 16.0, "caption": "A case opens"},
	&"slide": {"db": 0.0, "far": 18.0, "caption": "Something slides open"},
	&"shutter": {"db": 5.0, "far": 40.0, "caption": "The shutter rattles"},
	&"paper": {"db": -4.0},
	&"key": {"db": -4.0, "far": 12.0, "caption": "Keys jingle"},
	&"smash": {"db": 2.0, "far": 28.0, "caption": "Glass breaks"},
	&"power_down": {"db": -4.0, "far": 22.0, "caption": "A camera switches off"},
	&"work_loop": {"db": -9.0, "far": 10.0},
	&"force_loop": {"db": 0.0, "far": 30.0, "caption": "Banging on metal", "every": 4.0},
	&"fuse_beep": {"db": -6.0, "far": 25.0, "caption": "A fuse beeps", "every": 3.0},
	&"blast": {"db": 10.0, "far": 90.0, "caption": "Explosion"},
	&"notice": {"db": -12.0},
	&"guard_talk": {"files": ["guard_talk_1", "guard_talk_2"], "db": -4.0, "far": 14.0},
	&"person_talk": {"files": ["person_talk_1", "person_talk_2"], "db": -7.0, "far": 12.0},
	&"moth_talk": {"files": ["moth_talk_1", "moth_talk_2"], "db": -10.0},
	&"guard_hm": {"db": 0.0, "far": 22.0, "caption": "A guard heard something"},
	&"guard_alert": {"db": 3.0, "far": 40.0, "caption": "A guard starts chasing"},
	&"caught": {"db": -5.0},
	&"arrested": {"db": -3.0},
	&"freed": {"db": -5.0},
	&"cash": {"db": -6.0},
	&"win": {"db": -4.0},
	&"lose": {"db": -4.0},
	&"alarm_loop": {"db": -12.0, "far": 60.0, "caption": "The alarm rings", "every": 8.0},
	&"siren_loop": {"db": 0.0, "far": 120.0, "caption": "Police sirens", "every": 8.0},
	&"wind_loop": {"db": -14.0, "bus": &"Ambience"},
	&"hum_loop": {"db": -20.0, "far": 9.0, "bus": &"Ambience"},
	&"rain_loop": {"db": -12.0, "bus": &"Ambience"},
	&"city_loop": {"db": -17.0, "bus": &"Ambience"},
	&"car_loop": {"db": -9.0, "far": 45.0, "bus": &"Ambience"},
	&"flyer_loop": {"db": -5.0, "far": 70.0, "bus": &"Ambience"},
	&"train_loop": {"db": 1.0, "far": 70.0, "bus": &"Ambience"},
	&"punch": {"db": -2.0, "far": 14.0},
	&"shot_pistol": {"db": 4.0, "far": 60.0, "caption": "Gunfire", "every": 4.0},
	&"shot_heavy": {"db": 7.0, "far": 80.0, "caption": "Gunfire", "every": 4.0},
	&"shot_hush": {"db": -6.0, "far": 12.0},
	&"shot_dart": {"db": -7.0, "far": 10.0},
	&"shot_smg": {"db": 2.0, "far": 55.0, "caption": "Gunfire", "every": 4.0},
	&"shot_rifle": {"db": 5.0, "far": 70.0, "caption": "Gunfire", "every": 4.0},
	&"shot_mg": {"db": 6.0, "far": 80.0, "caption": "Gunfire", "every": 4.0},
	&"shot_shotgun": {"db": 8.0, "far": 90.0, "caption": "Gunfire", "every": 4.0},
	&"shot_bolt": {"db": -7.0, "far": 10.0},
	&"swing": {"db": -8.0, "far": 10.0},
	&"shield_hit": {"db": 2.0, "far": 25.0},
	&"android_break": {"db": 3.0, "far": 28.0, "caption": "An android breaks", "every": 4.0},
	&"power_up": {"db": -3.0, "far": 18.0},
	&"power_ready": {"db": -9.0},
	&"decoy_loop": {"db": -3.0, "far": 22.0, "caption": "A toy radio plays a terrible song", "every": 6.0},
	&"zap": {"db": 2.0, "far": 26.0, "caption": "Electricity crackles", "every": 4.0},
	&"smoke": {"db": 1.0, "far": 24.0, "caption": "Smoke hisses", "every": 4.0},
	&"drone_loop": {"db": -12.0, "far": 14.0, "caption": "A drone buzzes", "every": 4.0},
	&"door_open": {"db": 0.0, "far": 18.0, "caption": "A door opens", "every": 4.0},
	&"vault_open": {"db": 3.0, "far": 30.0, "caption": "The vault opens", "every": 4.0},
	&"drill_loop": {"db": 1.0, "far": 26.0, "caption": "A drill grinds", "every": 4.0},
	&"drill_jam": {"db": 3.0, "far": 26.0, "caption": "The drill jams", "every": 4.0},
	&"laser_trip": {"db": 3.0, "far": 24.0, "caption": "A laser alarm chirps", "every": 4.0},
	&"ozmo_snore": {"db": -6.0, "far": 13.0, "caption": "Someone snores", "every": 15.0},
	&"ozmo_huh": {"db": 0.0, "far": 18.0, "caption": "Ozmo wakes up"},
	&"ozmo_yell": {"db": 3.0, "far": 30.0, "caption": "Ozmo shouts for help"},
	&"ozmo_whimper": {"db": -2.0, "far": 14.0, "caption": "Ozmo whimpers"},
	&"power_off": {"db": 2.0, "far": 40.0, "caption": "The power goes out"},
	&"power_on": {"db": 0.0, "far": 40.0, "caption": "The power comes back"},
	&"torch": {"db": -14.0, "far": 8.0},
	&"mark": {"db": -9.0},
	&"radio_beep": {"db": -2.0, "far": 16.0, "caption": "A radio calls", "every": 4.0},
	&"draw": {"db": -12.0},
	&"reload": {"db": -9.0},
	&"empty": {"db": -9.0},
	&"hit": {"db": -12.0},
	&"hit_break": {"db": -7.0},
	&"hurt": {"db": -6.0},
	&"mag_out": {"db": -8.0, "far": 10.0},
	&"mag_in": {"db": -6.0, "far": 10.0},
	&"bolt": {"db": -7.0, "far": 10.0},
	&"pump": {"db": -3.0, "far": 16.0},
	&"shell_in": {"db": -8.0, "far": 9.0},
	&"string": {"db": -8.0, "far": 9.0},
	&"casing": {"db": -19.0, "far": 7.0},
	&"casings": {"db": -10.0, "far": 9.0},
	&"mask": {"db": -6.0, "far": 10.0},
	&"throw": {"db": -9.0, "far": 10.0},
	&"tie": {"db": -5.0, "far": 12.0},
	&"shout": {"db": 2.0, "far": 26.0, "caption": "Someone shouts", "every": 3.0},
	&"psst": {"db": -8.0, "far": 12.0},
	&"gasp": {"db": -1.0, "far": 18.0, "caption": "Someone gasps", "every": 3.0},
	&"scream": {"db": 1.0, "far": 34.0, "caption": "Someone screams", "every": 4.0},
	&"whimper": {"db": -6.0, "far": 12.0},
	&"crowd_loop": {"db": -14.0, "far": 15.0, "bus": &"Ambience"},
	&"club_loop": {"db": 1.0, "far": 60.0, "bus": &"Music"},
	&"phone_ring": {"db": -4.0, "far": 24.0, "caption": "A phone rings", "every": 6.0},
	&"whiz": {"db": -7.0, "far": 8.0},
	&"ricochet": {"db": -7.0, "far": 18.0},
	&"armor_break": {"db": -5.0},
	&"armor_back": {"db": -12.0},
	&"heart_loop": {"db": -9.0},
	&"wave_start": {"db": -5.0},
	&"wave_end": {"db": -9.0},
	&"zipper": {"db": -8.0, "far": 10.0},
	&"lever": {"db": -3.0, "far": 16.0},
	&"typing_loop": {"db": -13.0, "far": 9.0},
}

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _last_caption := {}
var _hushed_until := 0
var _music: AudioStreamPlayer
var _mix := AudioStreamSynchronized.new()
var _levels: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _wanted: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 12:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_mix.stream_count = LAYERS.size()
	for i in LAYERS.size():
		_mix.set_sync_stream(i, _repeating(load(MUSIC % LAYERS[i])))
		_mix.set_sync_stream_volume(i, -60.0)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	_music.stream = _mix
	add_child(_music)
	get_tree().node_added.connect(_on_node_added)
	Network.session_started.connect(hush)
	Network.session_ended.connect(func(_reason: String) -> void: hush())


func _exit_tree() -> void:
	_music.stop()


func _process(delta: float) -> void:
	for i in LAYERS.size():
		if _levels[i] != _wanted[i]:
			_levels[i] = move_toward(_levels[i], _wanted[i], delta * 0.7)
			_mix.set_sync_stream_volume(i, linear_to_db(maxf(_levels[i], 0.001)))
	var audible: bool = _levels.any(func(level: float) -> bool: return level > 0.0)
	if audible != _music.playing:
		_music.playing = audible


## Turns layers of the music up or down, such as `music({"base": 1.0})`.
## Layers that aren't mentioned fade out.
func music(layers: Dictionary) -> void:
	for i in LAYERS.size():
		_wanted[i] = layers.get(LAYERS[i], 0.0)


## Nothing in the level makes a sound for a moment. Used while everything is put
## in place, so someone joining late doesn't hear every door at once.
func hush() -> void:
	_hushed_until = Time.get_ticks_msec() + 1000


func play(id: StringName, extra_db := 0.0) -> void:
	for player in _players:
		if not player.playing:
			player.stream = _stream(id)
			player.volume_db = SOUNDS[id].db + extra_db
			player.bus = SOUNDS[id].get("bus", &"Effects")
			player.play()
			return


func play_at(id: StringName, where: Vector3, extra_db := 0.0, pitch := 1.0) -> void:
	if Time.get_ticks_msec() < _hushed_until or not _in_earshot(id, where):
		return
	var player := _player_3d(id)
	player.volume_db += extra_db
	player.pitch_scale = pitch
	player.finished.connect(player.queue_free)
	add_child(player)
	player.global_position = where
	player.play()
	caption(id, where)


## A repeating sound that follows `parent`. Set `playing` on what it returns.
func loop(id: StringName, parent: Node3D) -> AudioStreamPlayer3D:
	var player := _player_3d(id)
	_repeating(player.stream)
	parent.add_child(player)
	return player


## The same, for a sound that is everywhere.
func loop_everywhere(id: StringName, parent: Node) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = _repeating(_stream(id))
	player.volume_db = SOUNDS[id].db
	player.bus = SOUNDS[id].get("bus", &"Effects")
	parent.add_child(player)
	return player


## Loops call this while they play. It limits itself, so every frame is fine.
func caption(id: StringName, where: Vector3) -> void:
	var words: String = SOUNDS[id].get("caption", "")
	var now := Time.get_ticks_msec()
	if words.is_empty() or now < _hushed_until or not _in_earshot(id, where) \
			or now - _last_caption.get(id, -100000) < SOUNDS[id].get("every", 0.3) * 1000:
		return
	_last_caption[id] = now
	captioned.emit(words, where)


func _in_earshot(id: StringName, where: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera == null or camera.global_position.distance_to(where) < SOUNDS[id].get("far", 20.0)


func _player_3d(id: StringName) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = _stream(id)
	player.volume_db = SOUNDS[id].db
	player.max_db = 12.0
	player.unit_size = 4.0
	player.max_distance = SOUNDS[id].get("far", 20.0)
	player.bus = SOUNDS[id].get("bus", &"Effects")
	return player


func _stream(id: StringName) -> AudioStream:
	var file: String = SOUNDS[id].files.pick_random() if "files" in SOUNDS[id] else String(id)
	if file not in _streams:
		_streams[file] = load(FOLDER % file)
	return _streams[file]


func _repeating(stream: AudioStreamWAV) -> AudioStreamWAV:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream


## Every button in the game clicks, without each one having to ask.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(play.bind(&"ui_click"))
		node.mouse_entered.connect(func() -> void:
			if not node.disabled:
				play(&"ui_hover"))
