class_name Traffic
extends Node3D
## Vehicles that pass by for decoration: cars on the far streets, flying cars
## between the towers, the elevated train. Every machine runs its own copy,
## nothing here can be touched, so nothing goes over the network.
## They drive from this node along its +X axis.

## What passes. One is picked per vehicle, in turn.
@export var vehicles: Array[Mesh]

## How many are on the road at once.
@export var count := 4

## Meters from start to end.
@export var length := 120.0

## Meters per second.
@export var speed := 9.0

## Meters added to the gap between vehicles, at most, so they never look like
## beads on a string.
@export var unevenness := 8.0

## Seconds of nothing between two passes. For the train.
@export var pause := 0.0

## Above zero: the vehicles are cars of one train, this many meters apart.
@export var coupled := 0.0

## Up and down drift in meters, for things that fly.
@export var hover := 0.0

var _riders: Array[MeshInstance3D] = []
var _offsets: Array[float] = []
var _way := 0.0


func _ready() -> void:
	var gap := length / count
	for i in count:
		var rider := MeshInstance3D.new()
		rider.mesh = vehicles[i % vehicles.size()]
		rider.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rider)
		_riders.append(rider)
		_offsets.append(i * coupled if coupled > 0.0
				else i * gap + fmod(i * 7.3, 1.0) * unevenness)
	_way = fmod(position.x * 3.7 + position.z, length)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_way += speed * delta
	var lap := length + pause * speed
	for i in _riders.size():
		var at := fmod(_way + _offsets[i], lap)
		_riders[i].visible = at < length
		_riders[i].position = Vector3(at, sin(_way * 0.08 + i * 2.1) * hover, 0.0)
