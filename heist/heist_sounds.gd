extends Node
## Music, alarm, sirens and the sounds for things that happen to the crew.
## Runs on every machine and only listens, so it never changes the heist.

var _bags := 0
var _was_arrested := false
var _arrests := 0
var _tick := 0.0
var _alarm_for := 0.0
## Moves to wherever the heist is.
var _place: Node3D
var _alarm: AudioStreamPlayer3D
var _siren: AudioStreamPlayer3D
var _rain: AudioStreamPlayer
var _city: AudioStreamPlayer
var _indoors := 0.0

@onready var heist: Node = get_parent()


func _ready() -> void:
	await heist.ready
	_place = Node3D.new()
	add_child(_place)
	_alarm = Sound.loop(&"alarm_loop", _place)
	_alarm.position = Vector3(0, 2.8, 1)
	# Down the street, past where the police arrive.
	_siren = Sound.loop(&"siren_loop", _place)
	_siren.position = Vector3(0, 1.5, 24)
	_rain = Sound.loop_everywhere(&"rain_loop", self)
	_rain.play()
	_city = Sound.loop_everywhere(&"city_loop", self)
	_city.play()
	heist.i_was_caught.connect(Sound.play.bind(&"caught"))
	heist.ended.connect(func() -> void: Sound.play(&"win" if heist.result == heist.Result.ESCAPED else &"lose"))
	heist.restarted.connect(Sound.hush)


func _physics_process(delta: float) -> void:
	if _rain == null:
		return
	_place.global_position = heist.site.global_position
	var running: bool = Network.in_session and heist.started and not heist.complete
	var playing: bool = running and heist.is_playing(multiplayer.get_unique_id())
	_choose_music(playing)
	_muffle_rain(delta)
	_ring_alarm(running, delta)
	if playing:
		_notice_changes()
		_tick_when_seen(delta)
	else:
		_bags = heist.bags_in_van() if running else 0
		_arrests = heist.arrested.size()
		_was_arrested = false


func _choose_music(playing: bool) -> void:
	if heist.complete:
		Sound.music({"base": 0.5})
	elif not playing:
		Sound.music({"lounge": 0.9, "tune": 0.55})
	elif heist.site.party and heist.site.party.is_on():
		# The place has its own music.
		Sound.music({"tense": 0.5} if heist.heat.level == heist.heat.Level.SUSPICIOUS else {})
	elif heist.heat.level == heist.heat.Level.ALARM and heist.police.present() > 0:
		Sound.music({"alarm": 1.0, "assault": 1.0})
	elif heist.heat.level == heist.heat.Level.ALARM:
		Sound.music({"base": 0.5, "tense": 0.6, "alarm": 0.75})
	elif heist.heat.level == heist.heat.Level.SUSPICIOUS:
		Sound.music({"base": 0.9, "tense": 0.9})
	else:
		Sound.music({"base": 0.9})


## Quieter with a roof over your head.
func _muffle_rain(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 12.0, 1)
	var covered := not camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	_indoors = move_toward(_indoors, 1.0 if covered else 0.0, delta * 2.0)
	_rain.volume_db = Sound.SOUNDS[&"rain_loop"].db - 11.0 * _indoors
	_city.volume_db = Sound.SOUNDS[&"city_loop"].db - 9.0 * _indoors


func _ring_alarm(running: bool, delta: float) -> void:
	var on: bool = running and heist.heat.level == heist.heat.Level.ALARM
	# Loud at first, then far enough down to hear each other over it.
	_alarm_for = _alarm_for + delta if on else 0.0
	_alarm.volume_db = Sound.SOUNDS[&"alarm_loop"].db - clampf((_alarm_for - 5.0) * 3.0, 0.0, 9.0)
	_set_playing(_alarm, on)
	var coming: bool = running and heist.police.arriving_in >= 0
	if coming:
		_siren.volume_db = Sound.SOUNDS[&"siren_loop"].db - minf(heist.police.arriving_in, 25) * 0.7
	_set_playing(_siren, coming)
	if on:
		Sound.caption(&"alarm_loop", _alarm.global_position)
	if coming:
		Sound.caption(&"siren_loop", _siren.global_position)


func _set_playing(player: AudioStreamPlayer3D, on: bool) -> void:
	if player.playing != on:
		player.playing = on


func _notice_changes() -> void:
	var bags: int = heist.bags_in_van()
	if bags > _bags:
		Sound.play(&"cash")
	_bags = bags
	var me: bool = multiplayer.get_unique_id() in heist.arrested
	if me and not _was_arrested:
		Sound.play(&"arrested")
	elif heist.arrested.size() < _arrests:
		Sound.play(&"freed")
	_was_arrested = me
	_arrests = heist.arrested.size()


## Ticks faster as a guard or camera gets closer to noticing you.
func _tick_when_seen(delta: float) -> void:
	var level: float = heist.my_notice()
	_tick -= delta
	if level > 0.05 and _tick <= 0.0:
		_tick = lerpf(0.55, 0.1, level)
		Sound.play(&"notice", level * 6.0)
