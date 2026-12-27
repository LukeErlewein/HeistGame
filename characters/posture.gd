class_name Posture
extends SkeletonModifier3D
## Small changes on top of the animations: feet and arms closer together while
## standing, and short gestures with the arms while the legs do their own thing.

const ARMS: Array[String] = ["clavicle", "upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"]
const BACK: Array[String] = ["spine", "neck", "head"]
const BLEND := 0.12
## How far the legs and arms turn in, in radians.
const LEGS := 0.13
const SHOULDERS := 0.16

## 0 is the wide stance of the animations, 1 is a normal person waiting.
var calm := 0.0

var _tracks := {}
var _gesture: Animation
var _time := 0.0
var _speed := 1.0
var _until := 0.0
var _kick := 0.0


## Plays the arms of an animation once. `back` bends the body along.
func gesture(animation: Animation, seconds: float, from := 0.0, to := 0.0, back := false) -> void:
	_gesture = animation
	_time = from
	_until = to if to > 0.0 else animation.length
	_speed = (_until - from) / seconds
	_tracks.clear()
	var skeleton := get_skeleton()
	for track in animation.get_track_count():
		if animation.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var bone := skeleton.find_bone(animation.track_get_path(track).get_concatenated_subnames())
			var part := skeleton.get_bone_name(bone).get_slice("_", 0)
			if part in ARMS or (back and part in BACK):
				_tracks[bone] = track


## A shot: the arms jump up a little.
func kick(strength := 1.0) -> void:
	_kick = minf(_kick + 0.16 * strength, 0.4)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if calm > 0.01:
		for side in 2:
			var way := 1.0 if side == 0 else -1.0
			var end := "_l" if side == 0 else "_r"
			_turn(skeleton, "thigh" + end, Basis(Vector3.BACK, -LEGS * way * calm), "foot" + end)
			_turn(skeleton, "upperarm" + end, Basis(Vector3.BACK, -SHOULDERS * way * calm))
	if _gesture:
		_time += delta * _speed
		var left := (_until - _time) / _speed
		var weight := clampf(minf(left / BLEND, 1.0), 0.0, 1.0)
		weight = smoothstep(0.0, 1.0, minf(weight, (_until - left * _speed) / maxf(BLEND * _speed, 0.001))) if _time < BLEND * _speed else weight
		for bone: int in _tracks:
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(
					_gesture.rotation_track_interpolate(_tracks[bone], _time), weight))
		if left <= 0.0:
			_gesture = null
	if _kick > 0.001:
		for bone in ["upperarm_l", "upperarm_r"]:
			_turn(skeleton, bone, Basis(Vector3.RIGHT, -_kick))
		_kick *= exp(-14.0 * delta)


## Turns a bone in the space of the whole body. `keep` is a bone further down
## that should stay the way it was.
func _turn(skeleton: Skeleton3D, bone: String, by: Basis, keep := "") -> void:
	var id := skeleton.find_bone(bone)
	var kept := skeleton.find_bone(keep) if keep else -1
	var before := skeleton.get_bone_global_pose(kept).basis if kept >= 0 else Basis.IDENTITY
	var above := skeleton.get_bone_global_pose(skeleton.get_bone_parent(id)).basis.orthonormalized()
	var now := skeleton.get_bone_global_pose(id).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(id, (above.inverse() * by * now).get_rotation_quaternion())
	if kept >= 0:
		above = skeleton.get_bone_global_pose(skeleton.get_bone_parent(kept)).basis.orthonormalized()
		skeleton.set_bone_pose_rotation(kept, (above.inverse() * before.orthonormalized()).get_rotation_quaternion())
