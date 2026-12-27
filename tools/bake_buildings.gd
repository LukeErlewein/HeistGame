extends SceneTree
# Puts whole buildings together from Poly Haven kits, adds the cyberpunk parts
# and saves each as one mesh with simpler versions for far away. See README.md.
const B := "res://assets/buildings/"
const S := "res://assets/surfaces/"
var kit := {}          # piece name -> Array of [Mesh, surface, material name]
var holes := {}
var tools := {}        # material path -> SurfaceTool
var rng := RandomNumberGenerator.new()

func load_kit(path: String) -> void:
	var d := GLTFDocument.new(); var st := GLTFState.new(); var e := d.append_from_file(path, st); assert(e == OK, path)
	var n := d.generate_scene(st)
	for c in n.find_children("*", "", true, false):
		var m: Mesh = c.mesh if c is MeshInstance3D else c.mesh.get_mesh() if c is ImporterMeshInstance3D else null
		if m == null: continue
		var parts := []
		for i in m.get_surface_count(): parts.append([m, i, m.surface_get_material(i).resource_name])
		kit[String(c.name).strip_edges()] = parts
	n.free()

func tool(mat: String) -> SurfaceTool:
	if mat not in tools:
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); tools[mat] = s
	return tools[mat]

func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv0 := Vector2.ZERO, uv1 := Vector2.ONE) -> void:
	# a bottom left, b bottom right, c top right, d top left, seen from the front
	var s := tool(mat); var n := (b - a).cross(d - a).normalized(); var t := (b - a).normalized()
	var p := [a, b, c, d]; var u := [Vector2(uv0.x, uv0.y), Vector2(uv1.x, uv0.y), Vector2(uv1.x, uv1.y), Vector2(uv0.x, uv1.y)]
	for i: int in [0, 2, 1, 0, 3, 2]:
		s.set_normal(n); s.set_tangent(Plane(t.x, t.y, t.z, 1.0)); s.set_uv(u[i]); s.add_vertex(p[i])

func box(mat: String, x: Transform3D, lo: Vector3, hi: Vector3) -> void:
	var v := func(i: int) -> Vector3: return x * Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z)
	for f: Array in [[4,5,7,6],[1,0,2,3],[5,1,3,7],[0,4,6,2],[6,7,3,2],[0,1,5,4]]: quad(mat, v.call(f[0]), v.call(f[1]), v.call(f[2]), v.call(f[3]))

func piece(name: String, x: Transform3D, wall := "", along := 0.0, up := 0.0, room := "rooms") -> void:
	assert(name in kit, name)
	for part: Array in kit[name]:
		var mat: String = part[2]
		if "glass" in mat: glass(part[0], part[1], x, along, up, B + room + ".tres"); continue
		var path := B + mat + ".tres"
		if wall and ("plaster" in mat or mat.ends_with("facade_brick")): path = wall
		var a: Array = part[0].surface_get_arrays(part[1]); var s := tool(path); add(s, a, x)

func add(s: SurfaceTool, a: Array, x: Transform3D) -> void:
	var v: PackedVector3Array = a[0]; var n: PackedVector3Array = a[1]; var u: Variant = a[Mesh.ARRAY_TEX_UV]; var tn: Variant = a[Mesh.ARRAY_TANGENT]
	for i: int in a[Mesh.ARRAY_INDEX]:
		s.set_normal((x.basis * n[i]).normalized())
		var t: Vector3 = x.basis * Vector3(tn[i * 4], tn[i * 4 + 1], tn[i * 4 + 2]) if tn else Vector3.RIGHT
		s.set_tangent(Plane(t.x, t.y, t.z, tn[i * 4 + 3] if tn else 1.0))
		s.set_uv(u[i] if u else Vector2.ZERO); s.add_vertex(x * v[i])

func glass(m: Mesh, i: int, x: Transform3D, along: float, up: float, mat: String) -> void:
	# one flat pane is enough: the room behind it does the rest
	var bb := AABB(); var v: PackedVector3Array = m.surface_get_arrays(i)[0]; bb.position = v[0]
	for p in v: bb = bb.expand(p)
	var z := bb.position.z + bb.size.z * .5; var a := bb.position; var e := bb.end
	quad(mat, x * Vector3(a.x, a.y, z), x * Vector3(e.x, a.y, z), x * Vector3(e.x, e.y, z), x * Vector3(a.x, e.y, z), Vector2(along + a.x, up + a.y), Vector2(along + e.x, up + e.y))

func hole(wall: String) -> Rect2:
	if wall in holes: return holes[wall]
	var c := Vector2(-1.5, 1.4); var lo := Vector2(-99, -99); var hi := Vector2(99, 99)
	for part: Array in kit[wall]:
		var v: PackedVector3Array = part[0].surface_get_arrays(part[1])[0]
		for p in v:
			if absf(p.y - c.y) < .45 and p.x < c.x: lo.x = maxf(lo.x, p.x)
			if absf(p.y - c.y) < .45 and p.x >= c.x: hi.x = minf(hi.x, p.x)
			if absf(p.x - c.x) < .3 and p.y < c.y: lo.y = maxf(lo.y, p.y)
			if absf(p.x - c.x) < .3 and p.y >= c.y: hi.y = minf(hi.y, p.y)
	holes[wall] = Rect2(lo, hi - lo); return holes[wall]

func wall_with(mat: String, x: Transform3D, h: Rect2, w := 3.0) -> void:
	# x at the bay's right edge, like the kit
	var q := func(x0: float, y0: float, x1: float, y1: float) -> void:
		if x1 - x0 > .001 and y1 - y0 > .001: quad(mat, x * Vector3(x0, y0, 0), x * Vector3(x1, y0, 0), x * Vector3(x1, y1, 0), x * Vector3(x0, y1, 0))
	q.call(-w, 0, 0, h.position.y); q.call(-w, h.end.y, 0, 3); q.call(-w, h.position.y, h.position.x, h.end.y); q.call(h.end.x, h.position.y, 0, h.end.y)
	var a := h.position; var e := h.end # the sides of the hole, 25 cm deep
	quad(mat, x * Vector3(a.x, a.y, 0), x * Vector3(a.x, a.y, -.25), x * Vector3(a.x, e.y, -.25), x * Vector3(a.x, e.y, 0)); quad(mat, x * Vector3(e.x, a.y, -.25), x * Vector3(e.x, a.y, 0), x * Vector3(e.x, e.y, 0), x * Vector3(e.x, e.y, -.25))
	quad(mat, x * Vector3(a.x, a.y, 0), x * Vector3(e.x, a.y, 0), x * Vector3(e.x, a.y, -.25), x * Vector3(a.x, a.y, -.25)); quad(mat, x * Vector3(a.x, e.y, -.25), x * Vector3(e.x, e.y, -.25), x * Vector3(e.x, e.y, 0), x * Vector3(a.x, e.y, 0))

func awning(mat: String, x: Transform3D, w: float, y: float) -> void:
	var prof := [Vector2(0, y), Vector2(.3, y - .05), Vector2(.65, y - .17), Vector2(.95, y - .36), Vector2(.97, y - .56)]
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]; var q: Vector2 = prof[i + 1]
		var seg := 8
		for j in seg: # the front edge sags a little between the arms
			var u0 := -w + w * j / seg; var u1 := -w + w * (j + 1) / seg; var k := float(i + 1) / 4.0; var k0 := float(i) / 4.0
			var sg := func(u: float, f: float) -> float: return -absf(sin(u / w * PI * 2.0)) * .05 * f
			quad(mat, x * Vector3(u0, q.y + sg.call(u0, k), q.x), x * Vector3(u1, q.y + sg.call(u1, k), q.x), x * Vector3(u1, p.y + sg.call(u1, k0), p.x), x * Vector3(u0, p.y + sg.call(u0, k0), p.x))
	for sx in [-w + .04, -.04]: box(S + "gunmetal.tres", x, Vector3(sx - .015, y - .4, 0), Vector3(sx + .015, y - .37, .95))

func shop(x: Transform3D, along: float, wall: String, aw: String) -> void:
	var h := Rect2(-2.82, .5, 2.64, 2.05); wall_with(wall, x, h)
	quad(B + "shop_rooms.tres", x * Vector3(-2.82, .5, -.14), x * Vector3(-.18, .5, -.14), x * Vector3(-.18, 2.55, -.14), x * Vector3(-2.82, 2.55, -.14), Vector2(along - 2.82, .5), Vector2(along - .18, 2.55))
	var f := S + "gunmetal.tres"
	for px in [-2.82, -1.94, -1.06, -.18]: box(f, x, Vector3(px - .03, .5, -.18), Vector3(px + .03, 2.55, -.08))
	for py in [.5, 2.1, 2.55]: box(f, x, Vector3(-2.85, py - .03, -.19), Vector3(-.15, py + .03, -.07))
	box(S + "concrete_stained.tres", x, Vector3(-2.95, .4, -.05), Vector3(-.05, .5, .1))
	if aw: awning(B + aw + ".tres", x, 3.0, 2.95)

func plain(wall: String, x: Transform3D) -> void:
	quad(wall, x * Vector3(-3, 0, 0), x * Vector3(0, 0, 0), x * Vector3(0, 3, 0), x * Vector3(-3, 3, 0))

func apt_face(o: Transform3D, bays: int, floors: int, wall: String, g: Array, look: Dictionary) -> void:
	# o at the bottom left corner of the face, +X along it, +Z out of it
	var col := []
	for i in bays: col.append(look.windows[(i if look.get("mirror", true) and i <= bays / 2 else bays - 1 - i) % look.windows.size()])
	for f in floors:
		for i in bays:
			var x := o * Transform3D(Basis(), Vector3((i + 1) * 3.0, f * 3.0, 0)); var al := (i + 1) * 3.0; var up := f * 3.0; var gw: String = look.get("base", wall)
			if f == 0 and g.size() > 0:
				var what: String = g[i % g.size()]
				match what:
					"shop": shop(x, al, gw, look.get("awning", ""))
					"shopx": shop(x, al, gw, "")
					"door": wall_with(gw, x, Rect2(-2.1, 0, 1.2, 2.7)); piece("door_centered_small_01", x, gw, al, up, "shop_rooms")
					"shut", "shutg": plain(gw, x); piece("rollershutter_window_01" + ("_graffiti" if what == "shutg" else ""), x * Transform3D(Basis().scaled(Vector3(1.28, 1.28, 1)), Vector3(-1.5, .02, 0)))
					"gate": plain(gw, x); piece("rollershutter_door_graffiti", x * Transform3D(Basis(), Vector3(-1.5, 0, 0)))
					_: plain(gw, x)
			elif col[i] == "": plain(wall, x)
			else:
				if "double" in col[i]: # two openings, side by side
					var v := "2" if col[i].ends_with("02") else "1"; var one := hole("wall_window_centered_small_0" + v)
					for k: float in [0.0, 1.5]: wall_with(wall, x * Transform3D(Basis(), Vector3(-k, 0, 0)), Rect2(one.position + Vector2(.75, 0), one.size), 1.5)
				else: wall_with(wall, x, hole("wall_" + col[i]))
				piece(col[i], x, wall, al, up)
				# life on the window sills
				var r := rng.randf()
				if r < look.get("ac", .16): ac(x * Transform3D(Basis(), Vector3(-1.5, .28, .12)))
			if f == 1: piece("cornice_standard_standard_01", x * Transform3D(Basis(), Vector3(0, -.1, 0)))
			if f == floors - 1: piece("crown_standard_standard_01", x * Transform3D(Basis(), Vector3(0, 2.72, 0)))
		if f > 0 and look.get("piers", true):
			for i in range(0, bays + 1, look.get("every", bays)):
				var x := o * Transform3D(Basis(), Vector3(clampf(i * 3.0, .15, bays * 3.0 - .15), f * 3.0, 0)); piece("wall_pier_standard_01", x, look.get("pier", wall))
				if f == floors - 1: piece("crown_pier_pedestal_01", x * Transform3D(Basis(), Vector3(0, 2.72, 0)), wall)
	if look.get("gutter", true): box(S + "gunmetal.tres", o, Vector3(.42, .2, .02), Vector3(.52, floors * 3.0 - .3, .12))
	var bx := .52 + 3.0 * (bays / 2)
	if look.get("escape", false): escape(o * Transform3D(Basis(), Vector3(bx + .98, 0, .35)), floors)

func ac(x: Transform3D) -> void:
	box(S + "plaster_plain.tres", x, Vector3(-.38, 0, 0), Vector3(.38, .46, .36)); box(S + "rubber.tres", x, Vector3(-.3, .06, .36), Vector3(.12, .4, .365))
	for i in 5: box(S + "gunmetal.tres", x, Vector3(-.3, .09 + i * .07, .362), Vector3(.12, .1 + i * .07, .375))
	box(S + "gunmetal.tres", x, Vector3(-.3, -.12, .0), Vector3(-.26, 0, .34)); box(S + "gunmetal.tres", x, Vector3(.26, -.12, .0), Vector3(.3, 0, .34))

func escape(o: Transform3D, floors: int) -> void:
	for f in range(1, floors):
		var y := f * 3.0 + .12
		piece("modular_fire_escape_platform_middle", o * Transform3D(Basis(), Vector3(-.08, y, .33 + .3))); piece("modular_fire_escape_railing_middle", o * Transform3D(Basis(), Vector3(-.01, y + .7, .33 + .55)))

func fac_face(o: Transform3D, bays: int, floors: int, g: Array, look: Dictionary) -> void:
	var W: String = look.wall
	for f in floors:
		var i := 0
		while i < bays:
			var x := o * Transform3D(Basis(), Vector3((i + 1) * 3.0, f * 3.0, 0)); var al := (i + 1) * 3.0; var up := f * 3.0; var gw := W
			var what: String = (g[i % g.size()] if f == 0 else look.windows[i % look.windows.size()])
			if what == "garage" and i + 1 < bays:
				var x2 := o * Transform3D(Basis(), Vector3((i + 2) * 3.0, 0, 0)); piece("wall_door_garage_centered_01", x2, W); piece("dado_garage_centered_01", x2)
				piece("door_garage_centered_01", x2)
				i += 1
			elif what == "": plain(gw, x)
			elif what == "door": piece("wall_door_centered_small_01", x, W); piece("fac_door_centered_small_01", x, W, al, up)
			else: piece("wall_" + what, x, W); piece("fac_" + what, x, W, al, up)
			i += 1
		for j in bays:
			var x := o * Transform3D(Basis(), Vector3((j + 1) * 3.0, f * 3.0, 0))
			if f == 0 : pass
			elif f == 1: piece("cornice02_standard_standard_01", x)
			if f == floors - 1: piece("cornice01_standard_standard_01", x * Transform3D(Basis(), Vector3(0, 2.6, 0))); piece("fac_crown_standard_standard_01", x * Transform3D(Basis(), Vector3(0, 3.0, 0)))
	box(S + "gunmetal.tres", o, Vector3(.42, .2, .02), Vector3(.52, floors * 3.0 - .3, .12))
	if look.get("escape", false): escape(o * Transform3D(Basis(), Vector3(bays * 1.5, 0, .35)), floors)

func cyl(mat: String, x: Transform3D, r: float, h: float, r2 := -1.0, seg := 20) -> void:
	if r2 < 0: r2 = r
	var c := CylinderMesh.new(); c.bottom_radius = r; c.top_radius = r2; c.height = h; c.radial_segments = seg; c.rings = 1; add(tool(mat), c.get_mesh_arrays(), x * Transform3D(Basis(), Vector3(0, h / 2, 0)))

func roof(w: float, d: float, h: float, wall: String, tank: bool) -> void:
	var I := Transform3D(); var c := S + "concrete_stained.tres"
	box(c, I, Vector3(-w / 2, h - .1, -d / 2), Vector3(w / 2, h, d / 2))
	for e: Array in [[-w/2, d/2 - .22, w/2, d/2], [-w/2, -d/2, w/2, -d/2 + .22], [-w/2, -d/2, -w/2 + .22, d/2], [w/2 - .22, -d/2, w/2, d/2]]: box(wall, I, Vector3(e[0], h, e[1]), Vector3(e[2], h + .75, e[3])); box(c, I, Vector3(e[0] - .04, h + .75, e[1] - .04), Vector3(e[2] + .04, h + .83, e[3] + .04))
	var X := rng.randf_range(-w / 4, w / 4)
	box(wall, I, Vector3(X - 1.4, h, -1.6), Vector3(X + 1.4, h + 2.5, 1.2)); box(c, I, Vector3(X - 1.55, h + 2.5, -1.75), Vector3(X + 1.55, h + 2.62, 1.35))
	for i in 3:
		var q := Vector3(rng.randf_range(-w / 2 + 1, w / 2 - 1), h, rng.randf_range(-d / 2 + 1, d / 2 - 1)); cyl(S + "steel.tres", Transform3D(Basis(), q), .14, 1.2); cyl(S + "gunmetal.tres", Transform3D(Basis(), q + Vector3.UP * 1.25), .24, .18, .05)
	for i in 2:
		var q := Vector3(rng.randf_range(-w / 2 + 1.5, w / 2 - 1.5), h, d / 2 - 1.2); box(S + "steel.tres", Transform3D(Basis(), q), Vector3(-.55, .15, -.4), Vector3(.55, .95, .4)); cyl(S + "rubber.tres", Transform3D(Basis(), q + Vector3.UP * .95), .32, .04)
	var a := Vector3(-X * 1.2 + 1, h, -1); cyl(S + "steel.tres", Transform3D(Basis(), a), .035, 4.5, .02, 8)
	for i in 5: box(S + "steel.tres", Transform3D(Basis(Vector3.UP, i * .15), a), Vector3(-.75 + i * .1, 2.6 + i * .4, -.012), Vector3(.75 - i * .1, 2.62 + i * .4, .012))
	if tank:
		var t := Vector3(w / 4 * (-1 if X > 0 else 1), h, 0)
		for i in 4:
			var an := i * TAU / 4 + .78; cyl(S + "gunmetal.tres", Transform3D(Basis(), t + Vector3(cos(an) * .95, 0, sin(an) * .95)), .06, 1.8, -1, 8)
		cyl(S + "worn_plates.tres", Transform3D(Basis(), t + Vector3.UP * 1.8), 1.25, 2.3, -1, 28); cyl(S + "gunmetal.tres", Transform3D(Basis(), t + Vector3.UP * 4.1), 1.32, .8, .08, 28)
		for i in 4: cyl(S + "gunmetal.tres", Transform3D(Basis(), t + Vector3.UP * (1.95 + i * .6)), 1.27, .05, -1, 28)

# ---- what the future bolted on
func pod(x: Transform3D, w: float, h: float, d: float, skin: String, glow: String, along: float, up: float) -> void:
	# a living module: a metal shell with cut corners and one wide window. x at its bottom middle, on the wall
	var c := .22; var pr := [Vector2(-w/2, c), Vector2(-w/2 + c, 0), Vector2(w/2 - c, 0), Vector2(w/2, c), Vector2(w/2, h - c), Vector2(w/2 - c, h), Vector2(-w/2 + c, h), Vector2(-w/2, h - c)]
	for i in 8:
		var a: Vector2 = pr[i]; var b: Vector2 = pr[(i + 1) % 8]; var m := Vector2(0, h / 2); var a2 := a + (m - a).normalized() * .1; var b2 := b + (m - b).normalized() * .1
		quad(S + skin, x * Vector3(a.x, a.y, 0), x * Vector3(b.x, b.y, 0), x * Vector3(b.x, b.y, d - .12), x * Vector3(a.x, a.y, d - .12)); quad(S + "steel.tres", x * Vector3(a.x, a.y, d - .12), x * Vector3(b.x, b.y, d - .12), x * Vector3(b2.x, b2.y, d), x * Vector3(a2.x, a2.y, d))
		quad(S + skin, x * Vector3(a2.x, a2.y, d), x * Vector3(b2.x, b2.y, d), x * Vector3(b2.x * .8, h/2 + (b2.y - h/2) * .62, d), x * Vector3(a2.x * .8, h/2 + (a2.y - h/2) * .62, d))
	var wy := h * .5 * .62 - .04; quad(B + "rooms.tres", x * Vector3(-w * .37, h/2 - wy, d - .02), x * Vector3(w * .37, h/2 - wy, d - .02), x * Vector3(w * .37, h/2 + wy, d - .02), x * Vector3(-w * .37, h/2 + wy, d - .02), Vector2(along - w * .37, up + .4), Vector2(along + w * .37, up + .4 + wy * 2))
	box(S + glow, x, Vector3(-w/2 + .3, .1, d), Vector3(w/2 - .3, .16, d + .025)); box(S + "gunmetal.tres", x, Vector3(-w/2 + .2, -.12, 0), Vector3(-w/2 + .32, .02, d * .8)); box(S + "gunmetal.tres", x, Vector3(w/2 - .32, -.12, 0), Vector3(w/2 - .2, .02, d * .8))

func bundle(o: Transform3D, px: float, y0: float, y1: float, n: int) -> void:
	# pipes and cables climbing the wall
	for i in n:
		var r: float = [.09, .035, .055, .03, .12][i % 5]; cyl(S + ["steel.tres", "rubber.tres", "gunmetal.tres", "rubber.tres", "worn_plates.tres"][i % 5], o * Transform3D(Basis(), Vector3(px + i * .17, y0, r + .04)), r, y1 - y0, -1, 10)
	var y := y0 + .8
	while y < y1: box(S + "gunmetal.tres", o, Vector3(px - .14, y, 0), Vector3(px + n * .17, y + .07, .2)); y += 2.1

func swag(o: Transform3D, a: Vector3, b: Vector3, sag: float, r := .025) -> void:
	var last := a
	for i in range(1, 13):
		var t := i / 12.0; var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t); var d := p - last; var z := d.normalized(); var side := Vector3(0, 0, 1) if absf(z.z) < .9 else Vector3(1, 0, 0)
		cyl(S + "rubber.tres", o * Transform3D(Basis(side.cross(z), z, side.cross(z).cross(z)), last), r, d.length(), -1, 6); last = p

func led(o: Transform3D, x0: float, x1: float, y: float, z: float, glow: String) -> void:
	box(S + "gunmetal.tres", o, Vector3(x0, y - .05, z - .05), Vector3(x1, y + .05, z)); box(S + glow, o, Vector3(x0, y - .035, z), Vector3(x1, y + .035, z + .03))

func billboard(o: Transform3D, cx: float, y: float, w: float, h: float, ad: String, glow: String) -> void:
	box(S + "gunmetal.tres", o, Vector3(cx - w/2 - .14, y - .14, .3), Vector3(cx + w/2 + .14, y + h + .14, .52)); quad(B + ad + ".tres", o * Vector3(cx - w/2, y, .53), o * Vector3(cx + w/2, y, .53), o * Vector3(cx + w/2, y + h, .53), o * Vector3(cx - w/2, y + h, .53), Vector2(0, 1), Vector2(1, 0))
	for sx in [-w/2 + .2, w/2 - .3]: box(S + "steel.tres", o, Vector3(cx + sx, y + .3, 0), Vector3(cx + sx + .1, y + .4, .32)); box(S + "steel.tres", o, Vector3(cx + sx, y + h - .4, 0), Vector3(cx + sx + .1, y + h - .3, .32))
	led(o, cx - w/2 - .1, cx + w/2 + .1, y - .2, .5, glow)

func cyber(o: Transform3D, bays: int, floors: int, look: Dictionary) -> void:
	var L := bays * 3.0; var H := floors * 3.0; var glow: String = look.get("glow", "glow_amber.tres")
	led(o, .1, L - .1, 2.98, .12, glow); led(o, .1, L - .1, H + .62, .02, glow)
	if look.get("frame", false): for px in [.06, L - .1]: box(S + glow, o, Vector3(px, 3.2, .14), Vector3(px + .07, H - .4, .19))
	for q: Array in look.get("pods", []): pod(o * Transform3D(Basis(), Vector3(q[0] * 3.0 + 1.5, q[1] * 3.0 + .12, 0)), 2.75 * q[2] + .1 * (q[2] - 1), 2.7, q[3], ["worn_plates.tres", "panels.tres", "siding.tres"][q[4]], glow, q[0] * 3.0 + 1.5, q[1] * 3.0)
	for q: Array in look.get("bundles", []): bundle(o, q[0], .2, H - .3, q[1])
	for q: Array in look.get("ads", []): billboard(o, q[0], q[1], q[2], q[3], q[4], glow)
	for i in look.get("swags", 4): var y := 3.4 + rng.randf() * (H - 5.0); swag(o, Vector3(rng.randf() * L * .3, y, .16), Vector3(L * (.6 + rng.randf() * .4), y + rng.randf_range(-.8, .8), .16), .35 + rng.randf() * .5)

func antennas(w: float, d: float, h: float) -> void:
	for i in 6:
		var q := Vector3(rng.randf_range(-w/2 + .6, w/2 - .6), h, rng.randf_range(-d/2 + .6, d/2 - .4)); var t := rng.randf_range(2.0, 6.5); cyl(S + "gunmetal.tres", Transform3D(Basis(), q), .05, t, .02, 8); box(S + "glow_red.tres", Transform3D(Basis(), q), Vector3(-.05, t, -.05), Vector3(.05, t + .1, .05))
		if i % 2: cyl(S + "steel.tres", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 1.1), q + Vector3.UP * t * .6), .08, .3, .62, 24)

func skyscraper(name: String, w: float, d: float, h: float, skin: String, glow: String, ad: String, shops := false) -> void:
	# stacked, narrowing boxes with light lines, giant screens and a crown
	rng.seed = hash(name); var y := 0.0; var sk := S + skin; var I := Transform3D(); var g := S + glow
	if shops:
		for s in 4:
			var L := w if s % 2 == 0 else d; var o := Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3.ZERO) * Transform3D(Basis(), Vector3(-L / 2, 0, (d if s % 2 == 0 else w) / 2))
			for i in int(L / 3):
				var x := o * Transform3D(Basis(), Vector3((i + 1) * 3.0, 0, 0))
				if i % 4 == 2: wall_with(S + "panels.tres", x, Rect2(-2.1, 0, 1.2, 2.7)); piece("door_centered_small_01", x, S + "panels.tres", i * 3.0, 0, "shop_rooms")
				elif i % 5 == 4: plain(S + "panels.tres", x); piece("rollershutter_window_01_graffiti", x * Transform3D(Basis().scaled(Vector3(1.28, 1.28, 1)), Vector3(-1.5, .02, 0)))
				else: shop(x, (i + 1) * 3.0, S + "worn_plates.tres", "")
			box(S + "gunmetal.tres", o, Vector3(0, 3, -.1), Vector3(L, 3.7, .5)); led(o, .1, L - .1, 3.12, .55, glow); bundle(o, L * .32, 3.7, h * .3, 4)
			pod(o * Transform3D(Basis(), Vector3(L * .72, 4.6, 0)), 4.4, 2.8, 1.8, "worn_plates.tres", glow, 0, 0); pod(o * Transform3D(Basis(), Vector3(L * .72 + .6, 7.6, 0)), 3.2, 2.7, 1.3, "panels.tres", glow, 5, 3)
			if s % 2 == 0: billboard(o, L * .24, 6.0, minf(L * .36, 6.0), 7.5, ad, glow)
		y = 3.0
	var f := [.42, .3, .28]; var a := w; var b := d
	for i in 3:
		var y1: float = y + (h * f[i] if i < 2 else h - y); box(sk, I, Vector3(-a / 2, y, -b / 2), Vector3(a / 2, y1, b / 2)); box(S + "gunmetal.tres", I, Vector3(-a / 2 - .3, y1 - .9, -b / 2 - .3), Vector3(a / 2 + .3, y1 + .5, b / 2 + .3))
		for s in 4:
			var L := a if s % 2 == 0 else b; var o := Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3.ZERO) * Transform3D(Basis(), Vector3(-L / 2, 0, (b if s % 2 == 0 else a) / 2))
			box(g, o, Vector3(-.32, y1 - .3, .3), Vector3(L + .32, y1 - .12, .36))
			for k: float in ([.12, .88] if i != 1 else [.5]): box(S + "gunmetal.tres", o, Vector3(L * k - .35, y, 0), Vector3(L * k + .35, y1, .4)); box(g, o, Vector3(L * k - .07, y + 1, .4), Vector3(L * k + .07, y1 - 1.5, .46))
			if i == 1 and s != 2: billboard(o, L * .26, y + 1.5, L * .4, (y1 - y) * .7, ad, glow)
		y = y1; a *= .74; b *= .74
	for i in 3: var t := h * rng.randf_range(.06, .2); var q := Vector3(rng.randf_range(-a, a) * .4, h, rng.randf_range(-b, b) * .4); cyl(S + "gunmetal.tres", Transform3D(Basis(), q), .25, t, .06, 8); box(S + "glow_red.tres", Transform3D(Basis(), q), Vector3(-.18, t, -.18), Vector3(.18, t + .36, .18))
	save(name)

func save(name: String, dir := B) -> void:
	var im := ImporterMesh.new(); var tris := 0; var names := []
	for mat: String in tools:
		var s: SurfaceTool = tools[mat]; s.index(); var a := s.commit_to_arrays(); if a[0] == null or a[0].is_empty(): continue
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, load(mat), mat.get_file().get_basename()); tris += a[Mesh.ARRAY_INDEX].size() / 3; names.append(mat.get_file().get_basename())
	im.generate_lods(60, 25, []); var m := im.get_mesh(); var e := ResourceSaver.save(m, dir + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print("BAKED %s %d tris %d surfaces %s %s err %d  %s" % [name, tris, m.get_surface_count(), m.get_aabb().position.snapped(Vector3.ONE * .1), m.get_aabb().size.snapped(Vector3.ONE * .1), e, names]); tools.clear()

func block(name: String, kind: String, w: int, d: int, floors: int, sides: Array, look: Dictionary, tank := false) -> void:
	# w, d in bays. sides: ground floors for front (+z), right (+x), back, left; [] = plain wall
	rng.seed = hash(name); var W := w * 1.5; var D := d * 1.5
	var corner := [Transform3D(Basis(), Vector3(-W, 0, D)), Transform3D(Basis(Vector3.UP, PI / 2), Vector3(W, 0, D)), Transform3D(Basis(Vector3.UP, PI), Vector3(W, 0, -D)), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-W, 0, -D))]
	for i in 4:
		var n := w if i % 2 == 0 else d; var o: Transform3D = corner[i]
		if sides[i].is_empty():
			for q in floors * n: plain(look.wall, o * Transform3D(Basis(), Vector3((q % n + 1) * 3.0, (q / n) * 3.0, 0)))
		elif kind == "apt": apt_face(o, n, floors, look.wall, sides[i], look)
		else: fac_face(o, n, floors, sides[i], look)
		if i == 0: cyber(o, n, floors, look)
		elif not sides[i].is_empty():
			if i == 3 and look.has("ads"):
				var q: Array = look.ads[0]; billboard(o, n * 1.5, 4.4, minf(n * 3.0 - 2.4, 6.6), minf(floors * 3.0 - 6.2, 7.4), q[4], look.get("glow", "glow_amber.tres"))
		if i % 2 == 1 and not sides[i].is_empty(): bundle(o, n * 1.5 - .2, .2, floors * 3.0, 4); led(o, .1, n * 3.0 - .1, floors * 3.0 + .62, .02, look.get("glow", "glow_amber.tres"))
	roof(w * 3.0, d * 3.0, floors * 3.0, look.wall, tank); antennas(w * 3.0, d * 3.0, floors * 3.0); save(name)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var P: String = a[0]
	load_kit(P + "/modular_factory_facade/modular_factory_facade.gltf"); var fac := kit; kit = {}
	load_kit(P + "/modular_urban_apartments_facade/modular_urban_apartments_facade.gltf")
	for n: String in fac: # both kits use some of the same names
		if n.begins_with("window_") or n in kit: kit["fac_" + n] = fac[n]
		else: kit[n] = fac[n]
	for n in ["modular_fire_escape", "rollershutter_window_01", "rollershutter_door"]: load_kit(P + "/%s/%s.gltf" % [n, n])
	print("KIT ", kit.size(), " hole ", hole("wall_window_centered_large_02"), hole("wall_window_centered_double_02"))
	print("KIT garage ", kit.keys().filter(func(n): return "garage" in n), kit.keys().filter(func(n): return n.begins_with("fac_door")))
	var want := a.slice(1)
	var all := {
		"tower_block_a": func(n): skyscraper(n, 18, 12, 58, "tower_a.tres", "glow_amber.tres", "ad_eye", true),
		"tower_block_b": func(n): skyscraper(n, 21, 12, 44, "tower_b.tres", "glow_red.tres", "ad_bars", true),
		"tower_block_c": func(n): skyscraper(n, 15, 12, 66, "tower_c.tres", "glow_acid.tres", "ad_bowl", true),
		"spire_a": func(n): skyscraper(n, 24, 24, 130, "tower_d.tres", "glow_red.tres", "ad_eye_red"),
		"spire_b": func(n): skyscraper(n, 30, 20, 95, "tower_e.tres", "glow_amber.tres", "ad_chart"),
		"spire_c": func(n): skyscraper(n, 20, 20, 160, "tower_a.tres", "glow_acid.tres", "ad_eye"),
		"apt_brick": func(n): block(n, "apt", 6, 3, 5, [["shop", "shop", "door", "shutg", "shop", "gate"], [""], [], [""]], {wall = S + "brick_red.tres", windows = ["window_centered_large_02", "window_centered_small_02", "window_centered_large_02"], base = S + "worn_plates.tres", awning = "awning_green", escape = true, glow = "glow_amber.tres", pods = [[0, 2, 1, 1.3, 0], [0, 3, 1, 1.7, 1], [4, 3, 2, 1.2, 0]], bundles = [[8.7, 5]], ads = [[14.9, 4.0, 4.6, 3.2, "ad_eye"]]}, true),
		"apt_plaster": func(n): block(n, "apt", 5, 3, 4, [["shut", "door", "shop", "shop", "shutg"], [""], [], [""]], {wall = S + "concrete_stained.tres", base = S + "panels.tres", windows = ["window_centered_double_02", "window_centered_large_01"], awning = "awning_red", ac = .3, glow = "glow_red.tres", frame = true, pods = [[1, 2, 1, 1.4, 1], [3, 1, 2, 1.1, 0]], bundles = [[5.7, 4]], ads = [[2.0, 6.6, 2.8, 4.0, "ad_bowl"]]}),
		"apt_olive": func(n): block(n, "apt", 4, 3, 6, [["door", "shop", "shop", "shutg"], [""], [], [""]], {wall = S + "plaster_olive.tres", windows = ["window_centered_large_02", "window_centered_double_02"], base = S + "worn_plates.tres", awning = "awning_ochre", ac = .25, glow = "glow_acid.tres", frame = true, pods = [[3, 1, 1, 1.5, 0], [3, 2, 1, 1.1, 2], [3, 4, 1, 1.6, 1], [0, 5, 2, 1.2, 0]], bundles = [[5.75, 5]], ads = [[3.0, 7.0, 3.6, 5.0, "ad_eye_red"]]}, true),
		"apt_rough": func(n): block(n, "apt", 5, 3, 5, [["shop", "shutg", "door", "shutg", "shut"], [""], [], [""]], {wall = S + "plaster_rough.tres", windows = ["window_centered_small_02", "window_centered_small_02", "window_centered_double_01"], base = S + "siding.tres", awning = "awning_red", escape = true, glow = "glow_red.tres", pods = [[4, 1, 1, 1.3, 0], [4, 2, 1, 1.8, 2], [4, 3, 1, 1.2, 1], [0, 4, 2, 1.4, 0]], bundles = [[2.7, 4]], ads = [[2.6, 5.0, 4.2, 2.9, "ad_bars"]]}),
		"apt_corner": func(n): block(n, "apt", 6, 4, 5, [["door", "shop", "shop", "shutg", "shut", "gate"], ["shop", "shutg", "door", "shut"], [], ["shop", "shutg", "gate", "shut"]], {wall = S + "brick_old.tres", windows = ["window_centered_large_02", "window_centered_small_02"], awning = "awning_ochre", ac = .2, glow = "glow_acid.tres", frame = true, pods = [[2, 3, 2, 1.5, 0], [5, 2, 1, 1.3, 1]], bundles = [[8.8, 5]], ads = [[4.2, 4.2, 5.0, 3.6, "ad_chart"]]}, true),
		"factory": func(n): block(n, "fac", 7, 4, 4, [["garage", "", "door", "window_centered_large_02", "window_centered_large_02", "garage", ""], ["window_centered_large_02"], [], ["window_centered_large_02"]], {wall = S + "brick_grey.tres", windows = ["window_centered_large_02", "window_centered_large_02", "window_centered_medium_02"], escape = true, glow = "glow_red.tres", frame = true, pods = [[0, 2, 2, 1.8, 0], [5, 1, 1, 1.4, 2]], bundles = [[8.8, 5], [17.8, 4]], ads = [[15.0, 6.6, 6.2, 4.2, "ad_eye"]]}, true),
		"factory_low": func(n): block(n, "fac", 6, 3, 2, [["window_centered_large_02", "garage", "", "door", "window_centered_large_02"], ["window_centered_large_02"], [], ["window_centered_large_02"]], {wall = S + "brick_old.tres", windows = ["window_centered_medium_02"], glow = "glow_amber.tres", bundles = [[5.7, 5]], pods = [[4, 1, 2, 1.3, 0]]}),
	}
	for n: String in all:
		if want.is_empty() or n in want: all[n].call(n)
	quit()
