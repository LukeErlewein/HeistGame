extends Node
## Sends police while the alarm is on, and sends them home when it calms down.
## Only the host decides. The MultiplayerSpawner repeats officers for everyone.

signal officer_arrived(officer: Node3D)

## More hostages than this make no difference.
const MOST_HOSTAGES := 4.0
const OFFICER := preload("res://npcs/police/officer.tscn")

@export var delay := 20.0
@export var officer_count := 2
@export var hacker_delay := 30.0
## Once shots are fired, each wave is bigger, up to this many more officers.
@export var most_extra := 3
## From this wave on, one officer per wave is a heavy.
@export var heavies_from := 2
## Seconds a broken officer lies there.
@export var clear_after := 12.0

## Host only, set by the Heist for each job: seconds added before the first
## wave, and officers added to every wave.
var head_start := 0.0
var extra_officers := 0
## Host only, set by the Heist: how hard officers hit and how much they take.
var toughness := [1.0, 1.0]
## Host only, set by the Heist. The police take it slower with hostages inside.
var hostages := 0

## Seconds until they arrive, or -1. Sent to everyone.
@export var arriving_in := -1
## The Hacker has used the one delay. Sent to everyone.
@export var delay_used := false
## How many waves have come. Sent to everyone.
@export var wave := 0

## Set by the Heist.
var spawn_points: Node3D
var routes: Node3D

var _countdown := 0.0
var _sent := 0

@onready var officers: Node3D = $Officers
@onready var spawner: MultiplayerSpawner = $Spawner


func _ready() -> void:
	spawner.spawn_function = _create_officer
	_countdown = delay


func reset() -> void:
	for officer in officers.get_children():
		officer.queue_free()
	head_start = 0.0
	extra_officers = 0
	toughness = [1.0, 1.0]
	heavies_from = 2
	_countdown = delay
	arriving_in = -1
	delay_used = false
	wave = 0


func can_be_delayed() -> bool:
	return arriving_in > 0 and not delay_used


## Host only.
func hold_off() -> void:
	delay_used = true
	_countdown += hacker_delay


## Host only. A hostage came out, so they wait a little longer.
func stall(seconds: float) -> void:
	_countdown += seconds


## Host only. `last_seen` is where the crew was last spotted.
func update(delta: float, alarm: bool, last_seen: Vector3, gunfire := false) -> void:
	for officer in officers.get_children():
		if officer.state == officer.State.BROKEN and officer.down_time() > clear_after:
			officer.queue_free()
	var standing := officers.get_children().filter(
			func(o: Node) -> bool: return not o.is_queued_for_deletion() and o.state != o.State.BROKEN)
	if not alarm:
		_countdown = maxf(delay + (head_start if wave == 0 else 0.0), 6.0)
		arriving_in = -1
		for officer in standing:
			if officer.state != officer.State.STUNNED:
				officer.leave()
		return
	if not standing.is_empty():
		arriving_in = -1
		for officer in standing:
			if officer.is_leaving():
				officer.respond(last_seen)
		return
	_countdown -= delta / (1.0 + 0.2 * minf(hostages, MOST_HOSTAGES))
	arriving_in = ceili(maxf(_countdown, 0.0))
	if _countdown <= 0.0:
		_countdown = delay
		arriving_in = -1
		wave += 1
		var count := officer_count + extra_officers + (clampi(wave - 1, 0, most_extra) if gunfire else 0)
		for i in count:
			_sent += 1
			var point: Node3D = spawn_points.get_child(i % spawn_points.get_child_count())
			var officer := spawner.spawn({"number": _sent, "unit": _unit_for(i) if gunfire else 0, "tough": toughness,
					"position": point.global_position + Vector3(0, 0, floorf(i / 2.0) * 1.1)})
			officer_arrived.emit(officer)
			officer.respond(last_seen)


## The first of each wave is a heavy. Later waves bring a shield, then a spark.
func _unit_for(i: int) -> int:
	if wave < heavies_from:
		return 0
	return [1, 2, 3 if wave > heavies_from else 0][i] if i < 3 else 0


## Officers who are still standing. Works on every machine.
func present() -> int:
	return officers.get_children().filter(func(o: Node) -> bool: return not o.is_queued_for_deletion() and not o.is_down()).size()


## Runs on every machine.
func _create_officer(data: Dictionary) -> Node:
	var officer := OFFICER.instantiate()
	officer.name = "Officer%d" % data.number
	officer.position = data.position
	officer.routes = routes
	officer.make_unit(data.unit)
	officer.shot_damage *= data.tough[0]
	officer.max_health *= data.tough[1]
	return officer
