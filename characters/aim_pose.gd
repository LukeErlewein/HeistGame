class_name AimPose
extends SkeletonModifier3D
## Holds the arms in a shooting pose on top of whatever the legs are doing.

const PARTS: Array[String] = ["clavicle", "upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"]

## Where a weapon goes in the right hand so that it points straight ahead.
var grip := Transform3D.IDENTITY

var _turns := {}


func setup(pose: Animation) -> void:
	var skeleton := get_skeleton()
	var turns := {}
	for track in pose.get_track_count():
		if pose.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var bone := skeleton.find_bone(pose.track_get_path(track).get_concatenated_subnames())
			turns[bone] = pose.rotation_track_interpolate(track, 0.0)
			var part := skeleton.get_bone_name(bone).get_slice("_", 0)
			if part in PARTS:
				_turns[bone] = turns[bone]
	# Work out how the hand is turned in this pose, to undo it for the weapon.
	var at := skeleton.find_bone("hand_r")
	var hand := Transform3D.IDENTITY
	while at >= 0:
		var rest := skeleton.get_bone_rest(at)
		hand = Transform3D(Basis(turns.get(at, rest.basis.get_rotation_quaternion())), rest.origin) * hand
		at = skeleton.get_bone_parent(at)
	# The bone is at the wrist. The palm is a little further on.
	var ahead := Basis(Vector3.UP, PI)
	grip = hand.affine_inverse() * Transform3D(ahead, hand.origin + Vector3(0, 0.02, 0.09))


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	for bone: int in _turns:
		skeleton.set_bone_pose_rotation(bone, _turns[bone])
