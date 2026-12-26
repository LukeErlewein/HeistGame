extends Node
## Sends police while the alarm is on, and sends them home when it calms down.
## Only the host decides. The MultiplayerSpawner repeats officers for everyone.

signal officer_arrived(officer: Node3D)

const OFFICER := preload("res://npcs/police/officer.tscn")

@export var delay := 20.0
@export var officer_count := 2
@export var hacker_delay := 30.0

## Seconds until they arrive, or -1. Sent to everyone.
@export var arriving_in := -1
## The Hacker has used the one delay. Sent to everyone.
@export var delay_used := false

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
	_countdown = delay
	arriving_in = -1
	delay_used = false


func can_be_delayed() -> bool:
	return arriving_in > 0 and not delay_used


## Host only.
func hold_off() -> void:
	delay_used = true
	_countdown += hacker_delay


## Host only. `last_seen` is where the crew was last spotted.
func update(delta: float, alarm: bool, last_seen: Vector3) -> void:
	var present := officers.get_children().filter(
			func(o: Node) -> bool: return not o.is_queued_for_deletion())
	if not alarm:
		_countdown = delay
		arriving_in = -1
		for officer in present:
			if officer.state != officer.State.STUNNED:
				officer.leave()
		return
	if not present.is_empty():
		arriving_in = -1
		for officer in present:
			if officer.is_leaving():
				officer.respond(last_seen)
		return
	_countdown -= delta
	arriving_in = ceili(maxf(_countdown, 0.0))
	if _countdown <= 0.0:
		_countdown = delay
		arriving_in = -1
		for i in officer_count:
			_sent += 1
			var point: Node3D = spawn_points.get_child(i % spawn_points.get_child_count())
			var officer := spawner.spawn({"number": _sent, "position": point.global_position})
			officer_arrived.emit(officer)
			officer.respond(last_seen)


## Runs on every machine.
func _create_officer(data: Dictionary) -> Node:
	var officer := OFFICER.instantiate()
	officer.name = "Officer%d" % data.number
	officer.position = data.position
	officer.routes = routes
	return officer
