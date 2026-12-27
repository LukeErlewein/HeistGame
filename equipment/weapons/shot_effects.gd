class_name ShotEffects
extends Object
## Tracers, sparks and flashes. Only for show, so every machine makes its own.

static var _tracer: StandardMaterial3D
static var _spark: StandardMaterial3D
static var _hole: StandardMaterial3D


static func tracer(world: Node, from: Vector3, to: Vector3, color := Color(1, 0.7, 0.3)) -> void:
	var length := from.distance_to(to)
	if length < 1.0:
		return
	if _tracer == null:
		_tracer = _glowing()
	var line := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.012, minf(length, 3.5))
	var material: StandardMaterial3D = _tracer.duplicate()
	material.albedo_color = color
	mesh.material = material
	line.mesh = mesh
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.get_tree().root.add_child(line)
	var direction := (to - from).normalized()
	line.look_at_from_position(from, to, Vector3.RIGHT if absf(direction.y) > 0.99 else Vector3.UP)
	var half: Vector3 = direction * mesh.size.z / 2.0
	line.global_position = from + half
	var tween := line.create_tween()
	tween.tween_property(line, "global_position", to - half, clampf(length / 160.0, 0.03, 0.2))
	tween.tween_callback(line.queue_free)


## Sparks where a shot lands, and a mark that fades on walls.
static func impact(world: Node, at: Vector3, normal: Vector3, on_android: bool) -> void:
	if _spark == null:
		_spark = _glowing()
		_spark.albedo_color = Color(1, 0.75, 0.4)
	var sparks := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.012, 0.05)
	mesh.material = _spark
	sparks.mesh = mesh
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 14 if on_android else 7
	sparks.lifetime = 0.35
	sparks.direction = normal
	sparks.spread = 50.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 6.0
	sparks.particle_flag_align_y = false
	sparks.scale_amount_min = 0.4
	sparks.emitting = true
	world.get_tree().root.add_child(sparks)
	sparks.global_position = at
	world.get_tree().create_timer(0.8).timeout.connect(sparks.queue_free)
	if on_android:
		return
	if randf() < 0.35:
		Sound.play_at(&"ricochet", at, 0.0, randf_range(0.85, 1.2))
	if _hole == null:
		_hole = StandardMaterial3D.new()
		_hole.albedo_color = Color(0.01, 0.01, 0.01, 0.85)
		_hole.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hole.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hole := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	quad.material = _hole
	hole.mesh = quad
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.get_tree().root.add_child(hole)
	hole.look_at_from_position(at + normal * 0.006, at + normal, Vector3.RIGHT if absf(normal.y) > 0.99 else Vector3.UP)
	world.get_tree().create_timer(20.0).timeout.connect(hole.queue_free)


static func flash(where: Node3D, size := 1.0) -> void:
	var soft: bool = Settings.get_value("reduce_flashing")
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.72, 0.38)
	light.light_energy = 0.6 if soft else 3.5 * size
	light.omni_range = 5.0
	where.add_child(light)
	if not soft:
		var burst := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.035 * size
		mesh.height = 0.16 * size
		mesh.radial_segments = 8
		mesh.rings = 4
		mesh.material = _glowing()
		mesh.material.albedo_color = Color(1, 0.85, 0.5)
		burst.mesh = mesh
		burst.rotation = Vector3(PI / 2.0, 0, 0)
		burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.add_child(burst)
	where.get_tree().create_timer(0.05).timeout.connect(light.queue_free)


static func _glowing() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color.WHITE
	return material


## A bullet that just misses you hisses past.
static func near_miss(world: Node, from: Vector3, to: Vector3) -> void:
	var ears := world.get_viewport().get_camera_3d()
	if ears == null:
		return
	var close := Geometry3D.get_closest_point_to_segment(ears.global_position, from, to)
	if close.distance_to(ears.global_position) < 1.6 and close.distance_to(from) > 1.5:
		Sound.play_at(&"whiz", close, 0.0, randf_range(0.85, 1.25))
