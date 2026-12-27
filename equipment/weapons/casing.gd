class_name Casing
extends MeshInstance3D
## An empty cartridge that flies out, bounces once or twice and disappears.
## Only for show, on the machine that made it.

static var _brass: StandardMaterial3D
static var _plastic: StandardMaterial3D
static var _meshes: Array[CylinderMesh] = []

var _speed := Vector3.ZERO
var _spin := Vector3.ZERO
var _bounces := 0
var _age := 0.0


## `at` is in the space of the weapon.
static func eject(weapon: Node3D, at: Vector3, is_shell := false) -> void:
	if _brass == null:
		_brass = StandardMaterial3D.new()
		_brass.albedo_color = Color(0.85, 0.6, 0.22)
		_brass.metallic = 0.9
		_brass.roughness = 0.3
		_plastic = StandardMaterial3D.new()
		_plastic.albedo_color = Color(0.7, 0.1, 0.06)
		_plastic.roughness = 0.5
		for size: Vector2 in [Vector2(0.0048, 0.026), Vector2(0.01, 0.055)]:
			var mesh := CylinderMesh.new()
			mesh.top_radius = size.x
			mesh.bottom_radius = size.x
			mesh.height = size.y
			mesh.radial_segments = 8
			mesh.rings = 0
			mesh.material = _plastic if size.x > 0.008 else _brass
			_meshes.append(mesh)
	var casing := Casing.new()
	casing.mesh = _meshes[int(is_shell)]
	casing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	weapon.get_tree().root.add_child(casing)
	casing.global_transform = Transform3D(weapon.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2.0), weapon.to_global(at))
	casing._speed = weapon.global_basis.orthonormalized() * Vector3(randf_range(1.3, 2.1), randf_range(1.2, 2.0), randf_range(0.0, 0.7))
	casing._spin = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > 6.0:
		queue_free()
		return
	if _bounces > 2:
		return
	_speed.y -= 9.8 * delta
	var step := _speed * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position, global_position + step * 1.2, 1))
	if hit:
		_bounces += 1
		_speed = _speed.bounce(hit.normal) * 0.35
		_spin *= 0.4
		global_position = hit.position + hit.normal * 0.006
		if _bounces == 1:
			Sound.play_at(&"casing", global_position, 0.0, randf_range(0.9, 1.15))
		if _bounces > 2:
			rotation = Vector3(0, rotation.y, PI / 2.0)
	else:
		global_position += step
		rotation += _spin * delta
