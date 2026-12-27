@tool
class_name Breach
extends StaticBody3D
## A weak spot that becomes a way through: a cracked wall, a steel grating or
## the cover of an air duct. Who can open it depends on what it is. The host
## owns `open`. Its front is +Z. Shown the same in the editor.

## Host only.
signal charge_planted(target: Node3D, where: Vector3)

enum Kind { WALL, GRATING, DUCT }

const DUCT_HEIGHT := 1.2

@export var kind := Kind.WALL:
	set(value):
		kind = value
		_build()
@export var size := Vector3(1.6, 2.2, 0.24):
	set(value):
		size = value
		_build()
## Of a wall. The patch is painted over, but the bricks give it away.
@export var surface: Material = preload("res://assets/surfaces/brick_old.tres"):
	set(value):
		surface = value
		_build()
## The Muscle can break it by hand, or just run through it while Bulldozing.
@export var by_hand := true
@export var by_charge := true
## The Driver can pull it out with the van's winch.
@export var by_winch := false
## Guards use the way through too.
@export var walkable := true

@export_group("Network")
@export var open := false:
	set(value):
		if value and not open and is_node_ready() and not Engine.is_editor_hint():
			Sound.play_at(&"slide" if kind == Kind.DUCT else &"blast" if kind == Kind.WALL else &"safe_tear", global_position + Vector3.UP, 0.0 if kind != Kind.WALL else -8.0)
			if kind != Kind.DUCT:
				_dust()
		open = value
		_apply()

## Set by the Heist.
var heist: Node

var _whole: Node3D
var _broken: Node3D


func _ready() -> void:
	_build()
	if Engine.is_editor_hint():
		return
	var ways: Array[UseOption] = []
	if kind == Kind.DUCT:
		ways.append(_way(&"unscrew", &"interact", "Slip the duct cover off", 1.0, [&"ghost"]))
		if by_hand:
			ways.append(_way(&"pry", &"interact", "Pry the duct cover off", 7.0, [], 7.0))
	if by_winch:
		ways.append(_way(&"hook", &"interact", "Hook the winch cable on", 1.2, [&"driver"]))
	if by_hand and kind != Kind.DUCT:
		ways.append(_way(&"smash", &"gear", "Break through", 1.6, [&"muscle"], 16.0))
	if by_charge and kind != Kind.DUCT:
		ways.append(_way(&"charge", &"gear", "Plant breaching charge", 2.0, [&"safecracker"]))
	var interactable: Interactable = $Interactable
	interactable.options = ways
	interactable.condition = _can_use
	interactable.interacted.connect(_on_interacted)
	interactable.position = Vector3(0, minf(size.y * 0.5, 1.2), 0)
	_apply()


static func _way(id: StringName, key: StringName, prompt: String, time: float, who: Array, noise := 0.0) -> UseOption:
	var option := UseOption.new()
	option.id = id
	option.key = key
	option.prompt = prompt
	option.hold_time = time
	option.roles.assign(who)
	option.noise = noise
	return option


func reset() -> void:
	open = false


## Host only. A breaching charge went off.
func blast() -> void:
	open = true


## Host only. Broken by hand or torn out: everyone near hears it.
func smash() -> void:
	if not open:
		open = true
		get_tree().call_group("ears", "hear", global_position, 17.0)


## Where the winch hook holds on.
func hook_point() -> Vector3:
	return to_global(Vector3(0, minf(size.y * 0.55, 1.3), size.z * 0.5 + 0.05))


## A Muscle at full speed does not stop for a wall.
func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or open or not by_hand or kind == Kind.DUCT or heist == null \
			or not heist.started or not multiplayer.is_server():
		return
	for player: Node3D in heist.players.get_children():
		if player.vitals.using(Role.Power.BULLDOZE):
			var at := to_local(player.global_position)
			if absf(at.x) < size.x * 0.5 + 0.2 and absf(at.z) < 0.95 and at.y > -0.6 and at.y < size.y:
				smash()


func _can_use(player: Node3D, option: StringName) -> bool:
	if open or heist.has_charge_on(self):
		return false
	match option:
		&"charge":
			return not heist.charge_used
		&"hook":
			return heist.here(&"winches").any(func(w: Node) -> bool: return w.holder_id == player.name.to_int())
	return true


func _on_interacted(player: Node3D, option: StringName) -> void:
	match option:
		&"charge":
			var side := signf(to_local(player.global_position).z)
			charge_planted.emit(self, to_global(Vector3(0, 0.9, (size.z * 0.5 + 0.05) * side)))
		&"hook":
			for winch in heist.here(&"winches"):
				if winch.holder_id == player.name.to_int():
					winch.hook_onto(self)
		&"smash":
			smash()
		_:
			open = true


func _apply() -> void:
	if not is_node_ready():
		return
	$Collider.set_deferred("disabled", open)
	$Link.enabled = open and walkable and kind != Kind.DUCT
	if not Engine.is_editor_hint():
		$Interactable.enabled = not open
	if _whole:
		_whole.visible = not open
		_broken.visible = open


# --- What it looks like ---

func _build() -> void:
	if not is_node_ready() and not is_inside_tree():
		return
	for old in [_whole, _broken]:
		if old:
			old.queue_free()
	_whole = Node3D.new()
	_broken = Node3D.new()
	add_child(_whole)
	add_child(_broken)
	var shape := BoxShape3D.new()
	shape.size = size
	$Collider.shape = shape
	$Collider.position = Vector3(0, size.y * 0.5, 0)
	$Link.start_position = Vector3(0, 0.1, -size.z * 0.5 - 0.6)
	$Link.end_position = Vector3(0, 0.1, size.z * 0.5 + 0.6)
	match kind:
		Kind.WALL: _build_wall()
		Kind.GRATING: _build_grating()
		Kind.DUCT: _build_duct()
	_broken.visible = open
	_whole.visible = not open


func _box(parent: Node3D, dims: Vector3, at: Vector3, material: Material, turn := Vector3.ZERO) -> void:
	var piece := MeshInstance3D.new()
	var box := BevelBox.new()
	box.size = dims
	box.bevel = minf(minf(dims.x, dims.y), dims.z) * 0.12
	piece.mesh = box
	piece.material_override = material
	piece.position = at
	piece.rotation = turn
	parent.add_child(piece)


func _build_wall() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var dark: Material = preload("res://assets/surfaces/parts_dark.tres")
	_box(_whole, size - Vector3(0, 0, 0.02), Vector3(0, size.y * 0.5, 0), surface)
	# Cracks that run out from one point, on both sides.
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(-0.1 * side, size.y * 0.52, size.z * 0.5 * side)
		for i in 7:
			var from := middle
			var angle := TAU * i / 7.0 + dice.randf_range(-0.3, 0.3)
			for step in 3:
				var length := dice.randf_range(0.14, 0.34)
				var to := from + Vector3(cos(angle), sin(angle), 0) * length
				if absf(to.x) > size.x * 0.46 or to.y > size.y - 0.06 or to.y < 0.06:
					break
				_box(_whole, Vector3(length, 0.026 - step * 0.007, 0.012), (from + to) * 0.5, dark, Vector3(0, 0, angle))
				from = to
				angle += dice.randf_range(-0.7, 0.7)
	# What is left: a ragged edge and bricks on the floor.
	for i in 18:
		var side := -1.0 if i % 2 else 1.0
		var high := dice.randf_range(0.05, size.y - 0.1)
		_box(_broken, Vector3(dice.randf_range(0.08, 0.2), dice.randf_range(0.1, 0.24), size.z * 0.96),
				Vector3(side * (size.x * 0.5 - 0.05), high, 0), surface, Vector3(0, 0, dice.randf_range(-0.2, 0.2)))
	for i in 22:
		var chunk := Vector3(dice.randf_range(0.08, 0.26), dice.randf_range(0.05, 0.11), dice.randf_range(0.08, 0.18))
		_box(_broken, chunk, Vector3(dice.randf_range(-0.5, 0.5) * size.x, chunk.y * 0.5, dice.randf_range(-0.9, 0.9)),
				surface, Vector3(0, dice.randf_range(0, TAU), 0))


func _build_grating() -> void:
	var steel: Material = preload("res://assets/surfaces/parts_steel.tres")
	var plates: Material = preload("res://assets/surfaces/parts_plates.tres")
	var deep := minf(size.z, 0.12)
	for side: float in [-1.0, 1.0]:
		_box(_whole, Vector3(0.09, size.y, deep), Vector3(side * (size.x * 0.5 - 0.045), size.y * 0.5, 0), plates)
		_box(_whole, Vector3(size.x, 0.09, deep), Vector3(0, size.y * (0.5 + 0.5 * side) - 0.045 * side, 0), plates)
	var bars := maxi(int(size.x / 0.14), 2)
	for i in range(1, bars):
		_box(_whole, Vector3(0.03, size.y - 0.1, 0.03), Vector3(-size.x * 0.5 + size.x * i / bars, size.y * 0.5, 0), steel)
	for i in range(1, maxi(int(size.y / 0.6), 2)):
		_box(_whole, Vector3(size.x - 0.1, 0.05, 0.045), Vector3(0, i * 0.6, 0), steel)
	# The eye the winch hook goes through.
	if by_winch:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.07
		torus.outer_radius = 0.11
		ring.mesh = torus
		ring.material_override = preload("res://assets/surfaces/glow_amber.tres")
		ring.position = Vector3(0, minf(size.y * 0.55, 1.3), size.z * 0.5)
		ring.rotation.x = PI / 2.0
		_whole.add_child(ring)
	for i in 3:
		_box(_broken, Vector3(0.03, size.y * 0.7, 0.03), Vector3(-size.x * 0.3 + i * size.x * 0.3, 0.03, 0.5 + 0.12 * i),
				steel, Vector3(PI / 2.0, 0.4 * i, 0))


func _build_duct() -> void:
	var plates: Material = preload("res://assets/surfaces/parts_plates.tres")
	var steel: Material = preload("res://assets/surfaces/parts_steel.tres")
	for side: float in [-1.0, 1.0]:
		_box(_whole, Vector3(0.06, size.y, 0.05), Vector3(side * (size.x * 0.5 - 0.03), size.y * 0.5, 0), plates)
		_box(_whole, Vector3(size.x, 0.06, 0.05), Vector3(0, size.y * (0.5 + 0.5 * side) - 0.03 * side, 0), plates)
	var slats := int(size.y / 0.09)
	for i in range(1, slats):
		_box(_whole, Vector3(size.x - 0.1, 0.075, 0.012), Vector3(0, i * size.y / slats, 0), steel, Vector3(0.6, 0, 0))
	# Taken off, it leans against the wall next to the hole.
	_box(_broken, Vector3(size.x, size.y, 0.03), Vector3(size.x * 1.05, size.y * 0.48, size.z * 0.5 + 0.16), steel, Vector3(-0.2, 0, 0))


func _dust() -> void:
	var cloud := CPUParticles3D.new()
	cloud.one_shot = true
	cloud.emitting = true
	cloud.amount = 40
	cloud.lifetime = 1.6
	cloud.explosiveness = 0.95
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(size.x * 0.5, size.y * 0.5, 0.1)
	cloud.spread = 180.0
	cloud.initial_velocity_min = 0.4
	cloud.initial_velocity_max = 2.2
	cloud.damping_min = 1.0
	cloud.damping_max = 2.0
	cloud.gravity = Vector3(0, -0.8, 0)
	cloud.scale_amount_min = 0.5
	cloud.scale_amount_max = 1.6
	var puff := QuadMesh.new()
	puff.size = Vector2(0.5, 0.5)
	var look := StandardMaterial3D.new()
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.42, 0.38, 0.34, 0.28)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	look.albedo_texture = soft
	puff.material = look
	cloud.mesh = puff
	cloud.position = Vector3(0, size.y * 0.5, 0)
	add_child(cloud)
	get_tree().create_timer(3.0).timeout.connect(cloud.queue_free)
