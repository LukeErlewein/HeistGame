extends Node
## How much attention the crew has drawn, from 0 to 100. The host changes it.
## Everyone gets the value, the level and whether the alarm has been raised.

## Runs on every machine.
signal level_changed(level: Level)

enum Level { CLEAN, SUSPICIOUS, ALARM }

const NAMES := ["Clean", "Suspicious", "ALARM"]

@export var suspicious_at := 30.0
@export var alarm_at := 70.0
@export_group("Added by")
@export var investigating := 8.0
@export var chasing := 20.0
@export var catching := 30.0
@export var shoving := 10.0
@export var seen_on_camera := 15.0
@export var finding_body := 25.0
@export var missed_radio := 25.0
@export_group("Cooling")
## Quiet seconds before heat starts to fall.
@export var cool_delay := 10.0
@export var cool_rate := 1.0
## By each player who dances.
@export var dancing := 1.2

# Sent to everyone by the MultiplayerSynchronizer.
@export_group("Network")
@export var value := 0.0
@export var alarm_raised := false
@export var level := Level.CLEAN:
	set(new_level):
		if level == new_level:
			return
		level = new_level
		level_changed.emit(level)

var _quiet_for := 0.0


func reset() -> void:
	value = 0.0
	alarm_raised = false
	_quiet_for = 0.0
	level = Level.CLEAN


## Host only.
func add(amount: float) -> void:
	value = minf(value + amount, 100.0)
	_quiet_for = 0.0
	if value >= alarm_at:
		raise_alarm()
	_update_level()


## Host only.
func raise_alarm() -> void:
	alarm_raised = true
	value = 100.0
	_quiet_for = 0.0
	_update_level()


## Host only. `busy` keeps heat from falling, such as during a chase.
func update(delta: float, busy: bool) -> void:
	_quiet_for = 0.0 if busy else _quiet_for + delta
	if _quiet_for > cool_delay:
		# Once the alarm has gone off, the crew can never be Clean again.
		var lowest := suspicious_at if alarm_raised else 0.0
		value = maxf(value - cool_rate * delta, lowest)
		_update_level()


## Host only. The crew acts normal, so people forget. Works right away.
func ease(amount: float) -> void:
	value = maxf(value - amount, minf(value, suspicious_at if alarm_raised else 0.0))
	_update_level()


func _update_level() -> void:
	if value >= alarm_at:
		level = Level.ALARM
	elif value >= suspicious_at:
		level = Level.SUSPICIOUS
	else:
		level = Level.CLEAN
