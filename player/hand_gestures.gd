class_name HandGestures
extends RefCounted
## Short things the player's own hands do for show: a sign for each role's
## power, a shove, a tap on the visor, and what bored hands do. Nothing depends
## on them, so nothing goes over the network.

const LENGTHS := {
	&"tap": 0.5, &"shove": 0.55, &"inspect": 3.2, &"knuckles": 2.2,
	&"safecracker": 1.1, &"muscle": 1.1, &"hacker": 1.3, &"ghost": 1.0, &"grifter": 1.4, &"driver": 1.2,
}
## The weapon goes down for these, because they take both hands.
const BOTH_HANDS: Array[StringName] = [&"shove", &"knuckles", &"muscle", &"ghost"]
## Standing around this long makes the hands bored.
const BORED_AFTER := 14.0

var playing := &""
var _at := 0.0
var _still := 0.0


func play(id: StringName) -> void:
	if id in LENGTHS:
		playing = id
		_at = 0.0
		_still = 0.0


func stop() -> void:
	playing = &""
	_still = 0.0


func takes_both_hands() -> bool:
	return playing in BOTH_HANDS and _at < 0.8


## `busy`: they are doing anything at all.
func update(delta: float, busy: bool, armed: bool) -> void:
	if playing:
		if busy and playing in [&"inspect", &"knuckles"]:
			stop()
			return
		_at += delta / LENGTHS[playing]
		if _at >= 1.0:
			playing = &""
		return
	_still = 0.0 if busy else _still + delta
	if _still > BORED_AFTER:
		play(&"inspect" if armed else &"knuckles")


## Turns the weapon to look at both of its sides.
func weapon_turn() -> Transform3D:
	if playing != &"inspect":
		return Transform3D.IDENTITY
	var left := _bump(0.0, 0.18, 0.42, 0.56)
	var right := _bump(0.45, 0.62, 0.82, 1.0)
	return Transform3D(Basis.from_euler(Vector3(0.25 * left + 0.15 * right, 0.75 * left - 0.55 * right, -0.35 * left + 0.7 * right)),
			Vector3(-0.09 * left - 0.06 * right, 0.05 * left + 0.07 * right, 0.02))


func apply(wrists: Array, curls: Array, shows: Array) -> void:
	if playing == &"" or playing == &"inspect":
		return
	var out := _bump(0.0, 0.25, 0.75, 1.0)
	match playing:
		&"tap", &"safecracker":
			# Two fingers to the side of the visor.
			var press := absf(sin(_at * PI * (2.0 if playing == &"safecracker" else 1.0))) * 0.012
			_left(wrists, curls, shows, Transform3D(FirstPersonArms.palm_in(-1.0), Vector3(-0.2 + press, -0.07, -0.3)), 0.35, out)
		&"shove":
			var push := _bump(0.12, 0.35, 0.5, 0.9)
			for i in 2:
				var way := 1.0 if i == 0 else -1.0
				wrists[i] = Transform3D(FirstPersonArms.palm_out(way), Vector3(0.12 * way, -0.42 + 0.24 * out, -0.2 - 0.36 * push))
				curls[i] = 0.12
				shows[i] = true
		&"muscle":
			# Fists together, twice.
			var bump := absf(cos(clampf((_at - 0.2) / 0.6, 0.0, 1.0) * TAU))
			for i in 2:
				var way := 1.0 if i == 0 else -1.0
				wrists[i] = Transform3D(FirstPersonArms.fist(way) * Basis(Vector3.UP, 0.95 * way), Vector3((0.2 - 0.1 * bump) * way, -0.6 + 0.41 * out, -0.4))
				curls[i] = 1.0
				shows[i] = true
		&"hacker":
			# An open hand that closes on something.
			var close := smoothstep(0.45, 0.6, _at)
			_left(wrists, curls, shows, Transform3D(FirstPersonArms.palm_out(-1.0), Vector3(-0.1, -0.13, -0.5 + 0.06 * close)), lerpf(0.02, 1.0, close), out)
		&"ghost":
			# Both hands wipe down past the face.
			var down := smoothstep(0.2, 0.8, _at)
			for i in 2:
				var way := 1.0 if i == 0 else -1.0
				wrists[i] = Transform3D(FirstPersonArms.palm_in(way), Vector3((0.07 + 0.12 * down) * way, lerpf(0.06, -0.5, down) - 0.4 * (1.0 - smoothstep(0.0, 0.2, _at)), -0.36))
				curls[i] = 0.15
				shows[i] = true
		&"grifter":
			# A friendly wave to somewhere else.
			var wave := sin(_at * TAU * 2.0) * 0.35
			_left(wrists, curls, shows, Transform3D(Basis(Vector3.BACK, wave) * FirstPersonArms.palm_out(-1.0), Vector3(-0.15 + wave * 0.12, -0.13, -0.46)), 0.12, out)
		&"driver":
			# Pulls the horn of a very large truck.
			var pull := absf(sin(clampf((_at - 0.15) / 0.7, 0.0, 1.0) * TAU))
			_left(wrists, curls, shows, Transform3D(FirstPersonArms.palm_out(-1.0), Vector3(-0.15, 0.0 - 0.13 * pull, -0.42)), 1.0, out)
		&"knuckles":
			var press := _bump(0.25, 0.4, 0.5, 0.65)
			for i in 2:
				var way := 1.0 if i == 0 else -1.0
				wrists[i] = Transform3D((FirstPersonArms.fist(way) if i == 0 else FirstPersonArms.palm_in(way)) * Basis(Vector3.UP, 0.8 * way),
						Vector3((0.085 - 0.02 * press) * way, -0.6 + 0.38 * out, -0.4 - 0.03 * press))
				curls[i] = 1.0 if i == 0 else 0.6 + 0.2 * press
				shows[i] = true


func _left(wrists: Array, curls: Array, shows: Array, pose: Transform3D, curl: float, out: float) -> void:
	var near: Transform3D = wrists[1] if shows[1] else Transform3D(FirstPersonArms.palm_out(-1.0), Vector3(-0.22, -0.58, -0.12))
	wrists[1] = near.interpolate_with(pose, out)
	curls[1] = lerpf(curls[1], curl, out)
	shows[1] = true


## Rises between a and b and falls between c and d, over the whole gesture.
func _bump(a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, _at) - smoothstep(c, d, _at)
