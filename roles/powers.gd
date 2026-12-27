class_name Powers
extends Object
## What each role's power does when it is used. Only the host runs this. How
## long it lasts and when it is ready again is kept in vitals.gd.

const OVERLOAD_RANGE := 18.0
const TALK_RANGE := 11.0


## Returns false when there was nothing to use it on, so it is not wasted.
static func use(player: Node3D) -> bool:
	var heist: Node = player.heist
	match player.role().power:
		Role.Power.OVERLOAD:
			var struck := false
			for thing in heist.here(&"cameras") + heist.here(&"lasers"):
				if thing.global_position.distance_to(player.global_position) < OVERLOAD_RANGE:
					thing.switch_off(player.role().power_time)
					struck = true
			for guard in heist.here(&"guards"):
				if not guard.is_down() and guard.global_position.distance_to(player.global_position) < 6.0:
					guard.stun(4.0)
					struck = true
			return struck
		Role.Power.SWEET_TALK:
			var guard := _listener(player)
			if guard == null:
				return false
			guard.charm(player, player.role().power_time)
		Role.Power.FLOOR_IT:
			for mate in heist.players.get_children():
				if mate.can_act():
					mate.vitals.rush(player.role().power_time)
	return true


## The guard they are looking at, if that one can still be talked to.
static func _listener(player: Node3D) -> Node3D:
	var best: Node3D = null
	var closest := deg_to_rad(30.0)
	for guard: Node3D in player.heist.here(&"guards"):
		var offset: Vector3 = guard.global_position + Vector3.UP * 1.4 - player.head.global_position
		var angle: float = (-player.head.global_basis.z).angle_to(offset)
		if not guard.arrests and not guard.is_down() and guard.state != guard.State.CHASE \
				and offset.length() < TALK_RANGE and angle < closest and guard.sees_through_glass(player.head.global_position):
			best = guard
			closest = angle
	return best
