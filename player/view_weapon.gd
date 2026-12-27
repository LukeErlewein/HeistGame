class_name ViewWeapon
extends Node3D
## A weapon as the player holding it sees it. Moves its own parts: the slide,
## the pump, the magazine. Arms tells it what is going on; it says where the
## left hand should be. Parts are found by the names they have in the model.

enum Style { MAG, SHELLS, DRUM, STRING, DART, BELT, NONE }

const SLIDE: Array[String] = ["Slide", "Cut", "RearSight"]
const MAGS := {Style.MAG: ["Mag"], Style.BELT: ["Box", "Round"]}
## [part of the reload, sound], in order.
const NOISES := {
	Style.MAG: [[0.16, &"mag_out"], [0.6, &"mag_in"], [0.82, &"bolt"]],
	Style.BELT: [[0.12, &"bolt"], [0.24, &"mag_out"], [0.62, &"mag_in"], [0.88, &"bolt"]],
	Style.SHELLS: [[0.45, &"shell_in"]],
	Style.DRUM: [[0.1, &"bolt"], [0.24, &"casings"], [0.6, &"shell_in"], [0.88, &"mag_in"]],
	Style.STRING: [[0.3, &"string"], [0.8, &"shell_in"]],
	Style.DART: [[0.18, &"mag_out"], [0.7, &"shell_in"], [0.88, &"bolt"]],
	Style.NONE: [],
}

var weapon: Weapon
var style := Style.NONE
## Where the left hand holds the weapon, and how.
var left_rest: Transform3D
var two_handed := false

var _slide: Node3D
var _pump: Node3D
var _mag: Node3D
var _drum: Node3D
var _string: Node3D
var _bolt: Node3D
var _vial: Node3D
var _shell: Node3D
var _slide_back := 0.0
var _pump_time := 1.0
var _heard := 0.0
var _turned := 0.0


func setup(held: Weapon) -> void:
	weapon = held
	var model: Node3D = held.model.instantiate()
	add_child(model)
	var left: Vector3 = model.get_node("Left").position
	two_handed = left.z < -0.1
	left_rest = FirstPersonHands.FORE if two_handed else FirstPersonHands.SUPPORT
	if held.is_shield:
		left_rest = FirstPersonHands.GRIP
	left_rest.origin += left if two_handed or held.is_shield else Vector3(0, -0.045, 0)
	_find_style(model)
	var copies := {}
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := mesh.mesh.surface_get_material(0)
		if material not in copies:
			copies[material] = FirstPersonHands.in_front(material)
		mesh.material_override = copies[material]


func marker(id: String) -> Vector3:
	return get_child(0).get_node(id).position


func _find_style(model: Node3D) -> void:
	var has := func(id: String) -> bool: return model.has_node(id)
	if weapon.magazine == 0:
		return
	if has.call("Pump"):
		style = Style.SHELLS
		_pump = _group(model, ["Pump"])
		_shell = _make_round(Color(0.75, 0.12, 0.08), 0.011, 0.06)
	elif has.call("Drum"):
		style = Style.DRUM
		_drum = _group(model, ["Drum", "Chamber"], model.get_node("Drum").position)
		_shell = _make_round(Color(0.8, 0.55, 0.2), 0.014, 0.035)
	elif has.call("String"):
		style = Style.STRING
		_string = _group(model, ["String"])
		_bolt = _group(model, ["Bolt"])
	elif has.call("Vial"):
		style = Style.DART
		_vial = _group(model, ["Vial"])
	elif has.call("Box"):
		style = Style.BELT
		_mag = _group(model, MAGS[style])
	else:
		style = Style.MAG
		if has.call("Mag"):
			_mag = _group(model, ["Mag"])
		else:
			_mag = Node3D.new()
			model.add_child(_mag)
			var box := MeshInstance3D.new()
			box.mesh = BoxMesh.new()
			box.mesh.size = Vector3(0.024, 0.1, 0.034)
			box.mesh.material = load("res://assets/surfaces/gunmetal.tres")
			box.rotation.x = 0.28
			box.position = Vector3(0, -0.055, 0.014)
			_mag.add_child(box)
	if has.call("Slide"):
		_slide = _group(model, SLIDE)


func _group(model: Node3D, starts: Array, at := Vector3.ZERO) -> Node3D:
	var group := Node3D.new()
	model.add_child(group)
	group.position = at
	for part in model.get_children():
		if part != group and part is MeshInstance3D and starts.any(func(s: String) -> bool: return String(part.name).begins_with(s)):
			part.owner = null
			model.remove_child(part)
			group.add_child(part)
			part.position -= at
	return group


func _make_round(color: Color, radius: float, length: float) -> Node3D:
	var thing := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 12
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.4
	material.roughness = 0.4
	mesh.material = material
	thing.mesh = mesh
	thing.rotation.x = PI / 2.0
	thing.hide()
	add_child(thing)
	return thing


## A shot went off. `last` when the magazine is empty now.
func shoot() -> void:
	_slide_back = 1.0
	_turned += 1.0
	if _pump:
		_pump_time = 0.0
	if _bolt:
		_bolt.hide()
	if _vial:
		_vial.scale = Vector3(1, 1, 0.15)


func start_reload() -> void:
	_heard = 0.0


## The left hand's wrist, and how closed it is, for this moment. `reload` goes
## from 0 to 1, or is below 0. `empty` when nothing is loaded.
func update(delta: float, reload: float, empty: bool) -> Array:
	_slide_back = move_toward(_slide_back, 1.0 if empty and style == Style.MAG and _slide and reload < 0.8 else 0.0, delta * 14.0)
	if _slide:
		_slide.position.z = _slide_back * 0.032
	var wrist := left_rest
	var curl := 0.62 if two_handed else 0.75
	if _pump:
		if _pump_time < 1.0:
			var before := _pump_time
			_pump_time = minf(_pump_time + delta / 0.62, 1.0)
			if before < 0.42 and _pump_time >= 0.42:
				Sound.play(&"pump")
			if before < 0.5 and _pump_time >= 0.5:
				Casing.eject(self, Vector3(0.03, 0.03, -0.1), true)
		var back := sin(clampf((_pump_time - 0.38) / 0.5, 0.0, 1.0) * PI) * 0.085
		_pump.position.z = back
		wrist.origin.z += back
	if _drum:
		_drum.rotation.z = lerp_angle(_drum.rotation.z, _turned * TAU / 6.0, 1.0 - exp(-25.0 * delta))
	if reload < 0.0:
		if _shell:
			_shell.hide()
		return [wrist, curl]
	for noise: Array in NOISES[style]:
		if _heard < noise[0] and reload >= noise[0]:
			Sound.play(noise[1])
	_heard = reload
	return _reload(reload, wrist, curl)


func _reload(p: float, rest: Transform3D, curl: float) -> Array:
	var away := Transform3D(FirstPersonHands.FORE.basis, Vector3(-0.12, -0.42, 0.16))
	match style:
		Style.MAG, Style.BELT:
			var held := Transform3D(FirstPersonHands.FORE.basis, FirstPersonHands.FORE.origin + Vector3(0.0, -0.13, -0.02) \
					+ (Vector3(0, 0, -0.1) if two_handed else Vector3(0, 0, 0.02)))
			var gone := Vector3(-0.1, -0.4, 0.14)
			var out := smoothstep(0.16, 0.34, p) - smoothstep(0.4, 0.6, p)
			_mag.position = gone * out
			_mag.rotation = Vector3(0.3, 0, 0.5) * out
			_mag.visible = out < 0.97
			var bolt := Transform3D(FirstPersonHands.SUPPORT.basis, Vector3(-0.07, 0.03, 0.02 + 0.07 * sin(smoothstep(0.76, 0.9, p) * PI)))
			var hand := rest.interpolate_with(held, smoothstep(0.0, 0.13, p))
			hand.origin += gone * out
			hand = hand.interpolate_with(bolt, smoothstep(0.64, 0.76, p))
			return [hand.interpolate_with(rest, smoothstep(0.9, 1.0, p)), 0.7]
		Style.SHELLS:
			var port := Transform3D(FirstPersonHands.FORE.basis, FirstPersonHands.FORE.origin + Vector3(0.01, -0.045, -0.09))
			var hand := away.interpolate_with(port, smoothstep(0.1, 0.42, p) - smoothstep(0.55, 0.95, p))
			_shell.visible = p < 0.5
			_shell.position = hand.origin - FirstPersonHands.FORE.origin + Vector3(0, 0.03, -0.01)
			return [hand, 0.45]
		Style.DRUM:
			var open := smoothstep(0.06, 0.14, p) - smoothstep(0.84, 0.92, p)
			_drum.position.x = -0.05 * open
			var by := Transform3D(FirstPersonHands.SUPPORT.basis, Vector3(-0.1, 0.0, 0.06))
			var hand := rest.interpolate_with(by, smoothstep(0.02, 0.14, p))
			hand = hand.interpolate_with(away, smoothstep(0.24, 0.38, p) - smoothstep(0.42, 0.56, p))
			_shell.visible = p > 0.4 and p < 0.62
			_shell.position = hand.origin + Vector3(0.05, 0.03, -0.09)
			return [hand.interpolate_with(rest, smoothstep(0.9, 1.0, p)), 0.55]
		Style.STRING:
			var pull := smoothstep(0.12, 0.34, p)
			_string.position.z = 0.1 * (1.0 - pull) * -1.0 if p < 0.34 else 0.0
			var hook := Transform3D(FirstPersonHands.FORE.basis, Vector3(-0.05, 0.07, -0.3 + 0.24 * pull))
			var hand := rest.interpolate_with(hook, smoothstep(0.0, 0.1, p))
			hand = hand.interpolate_with(away, smoothstep(0.38, 0.52, p) - smoothstep(0.58, 0.76, p))
			_bolt.visible = p > 0.58
			_bolt.position.y = 0.12 * (1.0 - smoothstep(0.62, 0.8, p))
			return [hand.interpolate_with(rest, smoothstep(0.86, 1.0, p)), 0.6]
		Style.DART:
			var at := Transform3D(FirstPersonHands.SUPPORT.basis, Vector3(-0.07, 0.08, 0.05))
			var hand := rest.interpolate_with(at, smoothstep(0.02, 0.16, p))
			hand = hand.interpolate_with(away, smoothstep(0.22, 0.36, p) - smoothstep(0.42, 0.66, p))
			_vial.scale.z = 0.15 if p < 0.4 else 1.0
			_vial.visible = p < 0.2 or p > 0.42
			_vial.position = Vector3(-0.06, 0.05, 0.0) * (1.0 - smoothstep(0.55, 0.7, p)) if p > 0.42 else Vector3.ZERO
			return [hand.interpolate_with(rest, smoothstep(0.88, 1.0, p)), 0.6]
	return [rest, curl]


## Puts every part back, for when a reload is cut short.
func settle(loaded: bool) -> void:
	for part: Node3D in [_mag, _string, _drum]:
		if part and part != _drum:
			part.position = Vector3.ZERO
			part.rotation = Vector3.ZERO
			part.show()
	if _drum:
		_drum.position.x = 0.0
	if _bolt:
		_bolt.visible = loaded
		_bolt.position = Vector3.ZERO
	if _vial:
		_vial.show()
		_vial.position = Vector3.ZERO
		_vial.scale.z = 1.0 if loaded else 0.15
	if _shell:
		_shell.hide()
