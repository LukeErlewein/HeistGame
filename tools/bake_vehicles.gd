extends SceneTree
# smooth vehicle bodies, made by drawing cross sections along the length. +X is forward.
const S := "res://assets/surfaces/"
var tools := {}
func tool(m: String) -> SurfaceTool:
	if m not in tools: var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(0); tools[m] = s
	return tools[m]
func cur(keys: Array, x: float) -> float: # smooth curve through [x, y] keys
	for i in keys.size() - 1:
		if x <= keys[i + 1][0]:
			var a: Array = keys[i]; var b: Array = keys[i + 1]; var p: Array = keys[maxi(i - 1, 0)]; var q: Array = keys[mini(i + 2, keys.size() - 1)]
			return clampf(cubic_interpolate_in_time(a[1], b[1], p[1], q[1], (x - a[0]) / (b[0] - a[0]), b[0] - a[0], p[0] - a[0], q[0] - a[0]), minf(a[1], b[1]), maxf(a[1], b[1])) if p != a and q != b else lerpf(a[1], b[1], smoothstep(0, 1, (x - a[0]) / (b[0] - a[0])) * .5 + .5 * (x - a[0]) / (b[0] - a[0]))
	return keys[-1][1]
func tri(m: String, a: Vector3, b: Vector3, c: Vector3, g := 0) -> void:
	if (b - a).cross(c - a).length() < 1e-9: return
	var s := tool(m); s.set_smooth_group(g)
	for p: Vector3 in [a, b, c]: s.set_uv(Vector2(p.x, p.y)); s.add_vertex(p)
func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, g := 0) -> void: tri(m, a, b, c, g); tri(m, a, c, d, g)
func ring(m: String, at: Vector3, r0: float, r1: float, z0: float, z1: float, a0 := 0.0, a1 := TAU, n := 28, g := 1) -> void:
	for i in n:
		var t0 := lerpf(a0, a1, float(i) / n); var t1 := lerpf(a0, a1, float(i + 1) / n); var p := func(t: float, r: float, z: float) -> Vector3: return at + Vector3(cos(t) * r, sin(t) * r, z)
		if z1 < 0: quad(m, p.call(t0, r0, z0), p.call(t1, r0, z0), p.call(t1, r1, z1), p.call(t0, r1, z1), g)
		else: quad(m, p.call(t1, r0, z0), p.call(t0, r0, z0), p.call(t0, r1, z1), p.call(t1, r1, z1), g)
func wheel(x: float, w: float, r: float) -> void:
	for s: float in [-1, 1]:
		var c := Vector3(x, r, 0); var o := s * w; var i := s * (w - .22)
		ring(S + "rubber.tres", c, r - .015, r, i, o - s * .04, 0, TAU, 32, 2); ring(S + "rubber.tres", c, r, r - .035, o - s * .04, o, 0, TAU, 32, 2); ring(S + "rubber.tres", c, r - .035, r * .66, o, o - s * .012, 0, TAU, 32, 3)
		ring(S + "steel.tres", c, r * .66, r * .6, o - s * .012, o - s * .03, 0, TAU, 32, 4); ring(S + "rubber.tres", c, r * .6, 0.0, o - s * .1, o - s * .1, 0, TAU, 24, 5)
		for k in 7: # spokes
			var a := k * TAU / 7; var d := Vector3(cos(a), sin(a), 0); var e := Vector3(-sin(a), cos(a), 0) * .035
			var q := [c + d * .05 - e * 1.3 + Vector3(0, 0, o - s * .02), c + d * .05 + e * 1.3 + Vector3(0, 0, o - s * .02), c + d * r * .62 + e + Vector3(0, 0, o - s * .045), c + d * r * .62 - e + Vector3(0, 0, o - s * .045)]
			if s < 0: quad(S + "steel.tres", q[3], q[2], q[1], q[0], 6)
			else: quad(S + "steel.tres", q[0], q[1], q[2], q[3], 6)
		ring(S + "steel.tres", c, .075, 0.0, o - s * .012, o, 0, TAU, 16, 7)
func hull(d: Dictionary) -> void:
	# d: x0 x1 n, half(x) width, low(x), belt(x), top(x) roof line, inset(x) roof half width; glass where top is well over the belt
	var rows := []; var n: int = d.n; var xs := []
	for i in n + 1: xs.append(lerpf(d.x0, d.x1, float(i) / n))
	for x: float in xs:
		var w := cur(d.half, x); var lo := cur(d.low, x); var be := cur(d.belt, x); var top := maxf(cur(d.top, x), be + .012); var ri := minf(cur(d.inset, x), w - .02); var h := be - lo
		# up one side: sill, bulging flank, shoulder, glass, roof edge, roof middle
		var pr := [[w * .86, lo], [w * .965, lo + h * .06], [w * .985, lo + h * .2], [w * .965, lo + h * .48], [w, lo + h * .72], [w * .985, lo + h * .84], [w * .915, be]]
		var up := top - be; var gx: float = w * .915
		for k: float in [.12, .4, .7, .88]: pr.append([lerpf(gx, ri, k * .92 + .08 * k * k), be + up * k])
		pr.append([ri * .93, be + up * .965]); pr.append([ri * .7, be + up * .99]); pr.append([ri * .35, top]); pr.append([0.0, top])
		var row := PackedVector3Array()
		for p: Array in pr: row.append(Vector3(x, p[1], p[0]))
		for k in range(pr.size() - 2, -1, -1): row.append(Vector3(x, pr[k][1], -pr[k][0]))
		rows.append(row)
	for i in n:
		var a: PackedVector3Array = rows[i]; var b: PackedVector3Array = rows[i + 1]; var x: float = (xs[i] + xs[i + 1]) / 2; var gl := cur(d.top, x) - cur(d.belt, x)
		for k in a.size() - 1:
			var kk := mini(k, a.size() - 2 - k); var m: String = d.paint
			var slope: float = absf(cur(d.top, xs[i + 1]) - cur(d.top, xs[i])) / (xs[i + 1] - xs[i])
			if gl > .1 and kk >= 7 and kk <= 9: m = S + "dark_glass.tres"
			if gl > .1 and slope > .28 and kk >= 7: m = S + "dark_glass.tres"
			for px: float in d.get("pillars", []): if gl > .1 and kk >= 7 and kk <= 9 and absf(x - px) < .045: m = S + "rubber.tres"
			if kk == 0: m = S + "gunmetal.tres"
			for px: float in d.get("seams", []): if kk in range(1, 7) and absf(x - px) < .02: m = S + "rubber.tres"
			if kk == 1 and absf(x) < .95: m = d.get("glow", m)
			quad(m, a[k + 1], b[k + 1], b[k], a[k])
	for e: Array in [[rows[0], -1.0], [rows[-1], 1.0]]: # close the ends
		if e[1] < 0 and d.get("open", false): continue
		var r: PackedVector3Array = e[0]; var c := Vector3(r[0].x + e[1] * .05, (r[0].y + r[6].y) / 2, 0)
		for k in r.size() - 1:
			if e[1] < 0: tri(d.paint, c, r[k + 1], r[k], 0)
			else: tri(d.paint, c, r[k], r[k + 1], 0)
		tri(d.paint, c, r[0] if e[1] < 0 else r[-1], r[-1] if e[1] < 0 else r[0], 0)
	for i in n: quad(S + "gunmetal.tres", rows[i][0], rows[i + 1][0], rows[i + 1][-1], rows[i][-1], 9)
func strip(m: String, x: float, y: float, z0: float, z1: float, h: float, out: float, bow := .05) -> void:
	# a light that follows the curve of the nose or tail
	var n := 12; var f := signf(out)
	for i in n:
		var a := lerpf(z0, z1, float(i) / n); var b := lerpf(z0, z1, float(i + 1) / n); var bx := func(z: float) -> float: return x + out - f * bow * pow(absf(z), 2.4) * 4.0
		var q := [Vector3(bx.call(a), y - h, a), Vector3(bx.call(b), y - h, b), Vector3(bx.call(b), y + h, b), Vector3(bx.call(a), y + h, a)]
		if f < 0: quad(m, q[1], q[0], q[3], q[2], 8)
		else: quad(m, q[0], q[1], q[2], q[3], 8)
func arches(x: float, w: float, r: float) -> void:
	for s: float in [-1, 1]:
		ring(S + "rubber.tres", Vector3(x, r, 0), r + .055, 0.0, s * (w + .004), s * (w + .004), -.12, PI + .12, 30, 10)
		ring(S + "gunmetal.tres", Vector3(x, r, 0), r + .1, r + .05, s * (w - .03), s * (w + .022), -.1, PI + .1, 30, 11)
func save(name: String) -> void:
	var im := ImporterMesh.new(); var t := 0
	for m: String in tools:
		var s: SurfaceTool = tools[m]; s.index(); s.generate_normals(); s.generate_tangents(); var a := s.commit_to_arrays(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, load(m), m.get_file().get_basename()); t += a[Mesh.ARRAY_INDEX].size() / 3
	im.generate_lods(60, 25, []); print("BAKED ", name, " ", t, " tris ", im.get_mesh().get_aabb(), " err ", ResourceSaver.save(im.get_mesh(), "res://assets/vehicles/%s.res" % name, ResourceSaver.FLAG_COMPRESS)); tools.clear()
func tube(m: String, pts: Array, radii: Array, seg := 14, g := 1) -> void:
	var rings := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var side := Vector3(0, 0, 1); var up := side.cross(d).normalized(); var r := []
		for k in seg + 1: var t := k * TAU / seg; r.append(pts[i] + (side * cos(t) + up * sin(t)) * float(radii[i]))
		rings.append(r)
	for i in rings.size() - 1: for k in seg: quad(m, rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k], g)
func bx(m: String, lo: Vector3, hi: Vector3) -> void:
	var v := func(i: int) -> Vector3: return Vector3(hi.x if i & 1 else lo.x, hi.y if i & 2 else lo.y, hi.z if i & 4 else lo.z)
	for f: Array in [[4,5,7,6],[1,0,2,3],[5,1,3,7],[0,4,6,2],[6,7,3,2],[0,1,5,4]]: quad(m, v.call(f[3]), v.call(f[2]), v.call(f[1]), v.call(f[0]), 20)
func _initialize() -> void:
	for v: Array in [["sedan", "armor"], ["sedan_rust", "car_rust"], ["sedan_dark", "police_shell"]]:
		hull({n = 180, seams = [-.98, -.1, .86], glow = S + {"sedan": "glow_amber.tres", "sedan_rust": "gunmetal.tres", "sedan_dark": "glow_red.tres"}[v[0]], x0 = -2.25, x1 = 2.25, paint = S + v[1] + ".tres", pillars = [-.18, -1.02, .82],
			half = [[-2.25, .66], [-2.05, .82], [-1.5, .91], [0, .92], [1.4, .9], [2.0, .8], [2.25, .6]], low = [[-2.25, .38], [-1.9, .27], [0, .22], [1.9, .24], [2.25, .34]],
			belt = [[-2.25, .84], [-1.9, .94], [-1.2, .95], [0, .9], [1.0, .86], [1.8, .72], [2.25, .56]], top = [[-2.25, .84], [-1.78, .96], [-1.3, 1.2], [-.6, 1.36], [.1, 1.36], [.6, 1.16], [1.12, .86], [2.25, .56]],
			inset = [[-2.25, .5], [-1.4, .56], [-.5, .64], [.3, .62], [1.1, .7], [2.25, .4]]})
		for x: float in [-1.38, 1.4]: arches(x, .905 if x < 0 else .89, .34); wheel(x, .93, .34)
		strip(S + "glow_white.tres", 2.25, .5, .34, .6, .022, .075, .1); strip(S + "glow_white.tres", 2.25, .5, -.6, -.34, .022, .075, .1); strip(S + "glow_red.tres", -2.25, .72, -.62, .62, .018, -.075, .08); strip(S + "rubber.tres", 2.25, .4, -.45, .45, .05, .068, .05)
		save(v[0])
	# a flying car: the same idea without wheels, with a wider belly and four lift rings
	for v: Array in [["flyer", "police_shell", "glow_amber"], ["flyer_red", "gunmetal", "glow_red"]]:
		hull({n = 120, x0 = -2.5, x1 = 2.4, paint = S + v[1] + ".tres", pillars = [-.3], seams = [-1.1, .9], glow = S + v[2] + ".tres",
			half = [[-2.5, .5], [-2.1, .85], [-1.2, 1.02], [0, .96], [1.4, .86], [2.1, .6], [2.4, .3]], low = [[-2.5, .5], [-1.8, .28], [0, .2], [1.6, .3], [2.4, .46]],
			belt = [[-2.5, .8], [-1.8, .95], [0, .86], [1.4, .74], [2.4, .56]], top = [[-2.5, .8], [-1.6, 1.0], [-.8, 1.28], [.1, 1.3], [1.0, .92], [1.5, .74], [2.4, .56]], inset = [[-2.5, .4], [-.8, .6], [.4, .52], [1.4, .4], [2.4, .2]]})
		for x: float in [-1.45, 1.3]:
			for z: float in [-1.12, 1.12]:
				var c := Vector3(x, .42, z)
				for k in 20:
					var t0 := k * TAU / 20; var t1 := (k + 1) * TAU / 20; var e := func(t: float, r: float, y: float) -> Vector3: return c + Vector3(cos(t) * r, y, sin(t) * r)
					quad(S + "gunmetal.tres", e.call(t1, .42, -.1), e.call(t0, .42, -.1), e.call(t0, .42, .1), e.call(t1, .42, .1), 12); quad(S + "steel.tres", e.call(t1, .42, .1), e.call(t0, .42, .1), e.call(t0, .3, .06), e.call(t1, .3, .06), 13); quad(S + v[2] + ".tres", e.call(t0, .1, -.04), e.call(t1, .1, -.04), e.call(t1, .42, -.1), e.call(t0, .42, -.1), 14)
		strip(S + "glow_white.tres", 2.4, .52, -.34, .34, .03, .08, .1); strip(S + "glow_red.tres", -2.5, .7, -.5, .5, .035, -.07, .08); save(v[0])
	# one elevated train car, 17 m
	hull({n = 170, x0 = -8.5, x1 = 8.5, paint = S + "steel.tres", pillars = [-7.4, -5.2, -4.2, -2.1, 0, 2.1, 4.2, 5.2, 7.4], seams = [-4.7, 4.7], glow = S + "glow_red.tres", half = [[-8.5, 1.36], [-8.2, 1.42], [8.2, 1.42], [8.5, 1.36]], low = [[-8.5, .7], [8.5, .7]], belt = [[-8.5, 1.75], [8.5, 1.75]], top = [[-8.5, 3.3], [8.5, 3.3]], inset = [[-8.5, 1.05], [8.5, 1.05]]})
	for z: float in [-1, 1]:
		for i in 8:
			var a := -7.3 + i * 1.86; var q := [Vector3(a, 1.98, z * 1.42), Vector3(a + 1.6, 1.98, z * 1.42), Vector3(a + 1.6, 2.75, z * 1.3), Vector3(a, 2.75, z * 1.3)]
			if z > 0: q = [q[1], q[0], q[3], q[2]]
			quad(S + "glow_amber.tres" if i != 3 else S + "dark_glass.tres", q[0], q[1], q[2], q[3], 15)
	for x: float in [-6, 6]: bx(S + "gunmetal.tres", Vector3(x - 1.2, .2, -.9), Vector3(x + 1.2, .75, .9))
	save("train")
	# parked delivery van
	hull({n = 150, x0 = -2.7, x1 = 2.7, paint = S + "car_rust.tres", pillars = [1.25], seams = [-1.6, .2, 1.3], half = [[-2.7, .94], [-2.6, 1.0], [1.8, 1.0], [2.4, .92], [2.7, .7]], low = [[-2.7, .3], [2.2, .24], [2.7, .36]], belt = [[-2.7, 2.1], [.95, 2.1], [1.1, 1.2], [1.8, 1.05], [2.5, .92], [2.7, .74]], top = [[-2.7, 2.18], [-2.5, 2.25], [.6, 2.25], [1.0, 2.2], [1.6, 1.6], [2.2, 1.06], [2.7, .74]], inset = [[-2.7, .8], [1.0, .82], [2.7, .6]]})
	for x: float in [-1.75, 1.75]: arches(x, .985, .38); wheel(x, .985, .38)
	strip(S + "glow_white.tres", 2.7, .62, .36, .66, .035, .15, .08); strip(S + "glow_white.tres", 2.7, .62, -.66, -.36, .035, .15, .08); strip(S + "glow_red.tres", -2.7, 1.0, .7, .86, .16, -.05, 0); strip(S + "glow_red.tres", -2.7, 1.0, -.86, -.7, .16, -.05, 0); save("van")
	# the getaway van: open at the back, so it needs an inside too
	hull({n = 160, open = true, x0 = -1.75, x1 = 2.95, paint = S + "panels.tres", pillars = [1.12], seams = [-1.7, .15, 1.2], half = [[-1.75, 1.0], [2.0, 1.0], [2.6, .92], [2.95, .7]], low = [[-1.75, .42], [2.4, .36], [2.95, .46]],
		belt = [[-1.75, 2.2], [.9, 2.2], [1.05, 1.36], [1.9, 1.2], [2.7, 1.04], [2.95, .82]], top = [[-1.75, 2.42], [.75, 2.42], [1.05, 2.34], [1.7, 1.72], [2.2, 1.2], [2.7, 1.05], [2.95, .82]], inset = [[-1.75, .84], [1.0, .84], [2.95, .6]]})
	for q: Array in [[Vector3(-1.75, .45, .93), Vector3(1.0, .45, .93), Vector3(1.0, 2.3, .8), Vector3(-1.75, 2.3, .8)], [Vector3(1.0, .45, -.93), Vector3(-1.75, .45, -.93), Vector3(-1.75, 2.3, -.8), Vector3(1.0, 2.3, -.8)], [Vector3(-1.75, 2.3, .8), Vector3(1.0, 2.3, .8), Vector3(1.0, 2.3, -.8), Vector3(-1.75, 2.3, -.8)], [Vector3(1.0, .45, .93), Vector3(1.0, .45, -.93), Vector3(1.0, 2.3, -.8), Vector3(1.0, 2.3, .8)]]: quad(S + "panels.tres", q[0], q[1], q[2], q[3], 16)
	for z: float in [-1, 1]: bx(S + "gunmetal.tres", Vector3(-1.79, .42, minf(z * .8, z * .99)), Vector3(-1.72, 2.2, maxf(z * .8, z * .99))) # the door frame
	bx(S + "gunmetal.tres", Vector3(-1.79, 2.2, -.93), Vector3(-1.72, 2.4, .93)); bx(S + "car_rust.tres", Vector3(2.62, .36, -.86), Vector3(2.98, .56, .86))
	for z: float in [-1, 1]: bx(S + "glow_amber.tres", Vector3(-.4, .6, minf(z * .96, z * 1.004)), Vector3(1.35, .625, maxf(z * .96, z * 1.004))) # a light along the sill
	for x: float in [-1.0, 1.95]: arches(x, .985, .42); wheel(x, 1.0, .42)
	strip(S + "glow_white.tres", 2.95, .74, .36, .68, .045, .12, .06); strip(S + "glow_white.tres", 2.95, .74, -.68, -.36, .045, .12, .06); strip(S + "rubber.tres", 2.95, .66, -.32, .32, .1, .04, .04); save("getaway_van")
	# street lamp: a tapered pole that bends over the road, light bar along the arm. arm toward +X
	var pts := []; var rad := []
	for i in 8: pts.append(Vector3(0, i * .68, 0)); rad.append(lerpf(.1, .065, i / 7.0))
	for i in range(1, 11): var t := i / 10.0; pts.append(Vector3(1.9 * (1 - cos(t * PI / 2)), 4.76 + .75 * sin(t * PI / 2), 0)); rad.append(lerpf(.065, .035, t))
	tube(S + "gunmetal.tres", pts, rad); tube(S + "steel.tres", [Vector3(0, 0, 0), Vector3(0, .5, 0), Vector3(0, .62, 0)], [.17, .15, .1], 14, 2); tube(S + "glow_amber.tres", [Vector3(0, 2.6, 0), Vector3(0, 2.68, 0)], [.092, .092], 14, 3)
	hull({n = 24, x0 = 1.5, x1 = 2.75, paint = S + "steel.tres", half = [[1.5, .05], [1.8, .15], [2.5, .15], [2.75, .06]], low = [[1.5, 5.44], [2.75, 5.44]], belt = [[1.5, 5.5], [2.1, 5.56], [2.75, 5.49]], top = [[1.5, 5.5], [2.75, 5.5]], inset = [[1.5, .03], [2.75, .03]]})
	quad(S + "glow_amber.tres", Vector3(1.85, 5.43, .1), Vector3(2.6, 5.43, .1), Vector3(2.6, 5.43, -.1), Vector3(1.85, 5.43, -.1), 5); save("lamp")
	quit()
