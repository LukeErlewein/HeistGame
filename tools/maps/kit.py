"""Builds level scenes for Godot out of rooms, walls and furniture.

A map script says where walls, doors and things are, and this writes the .tscn.
It places every prop on what it stands on and turned the right way, because it
knows their real sizes (props.json), and it complains about anything that is
inside a wall, inside another thing, or in the way of a door.

Directions: x is east, z is south, y is up. A thing facing S looks toward +z.
"""
from surfaces import SKINS
import json, math, os
from fonts import measure

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, "..", ".."))
SIZES = json.load(open(os.path.join(HERE, "props.json")))
FACE = {"S": 0.0, "E": 90.0, "N": 180.0, "W": 270.0}
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
FONTS = {"ozmo": "ozmo_text.ttf", "poster": "ozmo_poster.ttf", "menu": "menu.ttf", "bold": "menu_bold.ttf", "readout": "readout.ttf",
         "type": "typewriter.ttf", "hand": "handwriting.ttf", "neon": "neon.ttf", "bank": "bank.ttf", "stencil": "stencil.tres"}
AMBER, GREEN, RED, WHITE = (1, .62, .28), (.55, 1, .3), (1, .2, .1), (.86, .93, 1)
WARM = (1, .78, .52)


def fitted(words, font, high, w, h):
    """The letter height at which the words stay on a board of w x h."""
    a, b = measure(os.path.join(ROOT, "assets/fonts", FONTS[font].replace(".tres", ".ttf")), words, high / .72)
    return high * min(1.0, w * .9 / a, h * .94 / b)


def yaw(f):
    return FACE[f] if isinstance(f, str) else float(f)


def way(f):
    a = math.radians(yaw(f))
    return math.sin(a), math.cos(a)


def n(v):
    s = "%.4f" % v
    s = s.rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def basis(y=0.0, x=0.0, z=0.0, s=(1, 1, 1)):
    """Rotation (degrees) in Godot's order Y * X * Z, with scale, as 9 numbers row by row."""
    cy, sy, cx, sx, cz, sz = (f(math.radians(a)) for a in (y, x, z) for f in (math.cos, math.sin))
    m = [[cy * cz + sy * sx * sz, -cy * sz + sy * sx * cz, sy * cx],
         [cx * sz, cx * cz, -sx],
         [-sy * cz + cy * sx * sz, sy * sz + cy * sx * cz, cy * cx]]
    return [m[r][c] * s[c] for r in range(3) for c in range(3)]


def xform(p, b=None):
    return "Transform3D(%s)" % ", ".join(n(v) for v in (b or basis()) + list(p))


def color(c):
    return "Color(%s, %s, %s, %s)" % tuple(n(v) for v in (tuple(c) + (1,))[:4])


class Raw(str):
    """Written into the scene as it is."""


def value(v):
    if isinstance(v, Raw): return str(v)
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, (int, float)): return n(v) if isinstance(v, float) else str(v)
    if isinstance(v, str): return '"%s"' % v.replace("\\", "\\\\").replace('"', '\\"')
    if isinstance(v, (tuple, list)) and len(v) == 3: return "Vector3(%s)" % ", ".join(n(x) for x in v)
    raise TypeError(v)


class Scene:
    """Text of one .tscn file."""

    def __init__(self, root, script=None, props=None, groups=(), paths=()):
        self.ext, self.sub, self.nodes, self.names, self.sub_lines = {}, {}, [], {}, []
        self.root = root
        props = dict(props or {})
        if script: props = {"script": self.res(script, "Script"), **props}
        self.head = (props, groups, paths)

    def res(self, path, kind):
        path = path if path.startswith("res://") else "res://" + path
        if path not in self.ext: self.ext[path] = (kind, "r%d" % (len(self.ext) + 1))
        return Raw('ExtResource("%s")' % self.ext[path][1])

    def subres(self, kind, props):
        key = (kind, tuple(sorted((k, value(v)) for k, v in props.items())))
        if key not in self.sub:
            self.sub[key] = "s%d" % (len(self.sub) + 1)
            self.sub_lines.append('[sub_resource type="%s" id="%s"]\n%s\n' % (kind, self.sub[key], "\n".join("%s = %s" % (k, value(v)) for k, v in props.items())))
        return Raw('SubResource("%s")' % self.sub[key])

    def node(self, name, kind, parent, props, groups=(), instance=None, paths=()):
        taken = self.names.setdefault(parent, {})
        base = "".join(c for c in name if c.isalnum() or c == "_") or "Node"
        taken[base] = taken.get(base, 0) + 1
        name = base if taken[base] == 1 else "%s%d" % (base, taken[base])
        while taken[base] > 1 and name in taken: taken[base] += 1; name = "%s%d" % (base, taken[base])
        if name != base: taken[name] = 1
        head = '[node name="%s"' % name + (' type="%s"' % kind if kind else "") + ' parent="%s"' % parent
        if paths: head += " node_paths=PackedStringArray(%s)" % ", ".join('"%s"' % p for p in paths)
        if groups: head += " groups=[%s]" % ", ".join('"%s"' % g for g in groups)
        if instance: head += " instance=" + instance
        self.nodes.append(head + "]\n" + "".join("%s = %s\n" % (k, value(v)) for k, v in props.items()))
        return name if parent == "." else parent + "/" + name

    def save(self, path):
        props, groups, paths = self.head
        out = ["[gd_scene format=3]\n"]
        out += ['[ext_resource type="%s" path="%s" id="%s"]' % (k, p, i) for p, (k, i) in self.ext.items()]
        out += [""] + self.sub_lines
        head = '[node name="%s" type="Node3D"' % self.root
        if paths: head += " node_paths=PackedStringArray(%s)" % ", ".join('"%s"' % p for p in paths)
        if groups: head += " groups=[%s]" % ", ".join('"%s"' % g for g in groups)
        out.append(head + "]\n" + "".join("%s = %s\n" % (k, value(v)) for k, v in props.items()))
        out += self.nodes
        with open(os.path.join(REPO, path), "w", encoding="utf8", newline="\n") as f: f.write("\n".join(out))
        print("%s: %d nodes" % (path, len(self.nodes) + 1))


class Thing:
    """Something that was placed: where it is and where its top is."""

    def __init__(self, name, x, y, z, w, h, d, turn):
        self.name, self.x, self.y, self.z, self.w, self.h, self.d, self.turn = name, x, y, z, w, h, d, turn
        self.top = y + h
        self.open = False  # things may stand inside it

    def at(self, right, front=0.0):
        """A spot on it: meters to its own right and to its front."""
        a = math.radians(self.turn)
        return self.x + right * math.cos(a) + front * math.sin(a), self.z - right * math.sin(a) + front * math.cos(a)

    def corners(self, grow=0.0):
        return [self.at(sx * (self.w / 2 + grow), sz * (self.d / 2 + grow)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


def overlap(a, b):
    """How deep two boxes, turned around y, are inside each other. 0 if not."""
    high = min(a.top, b.top) - max(a.y, b.y)
    if high <= 0: return 0.0
    ca, cb, least = a.corners(), b.corners(), high
    for t in (a, b):
        for k in (t.turn, t.turn + 90):
            ux, uz = way(k)
            pa, pb = [x * ux + z * uz for x, z in ca], [x * ux + z * uz for x, z in cb]
            deep = min(max(pa), max(pb)) - max(min(pa), min(pb))
            if deep <= 0: return 0.0
            least = min(least, deep)
    return least


def skinned(part):
    """What is built in here is a floor, a wall or a ceiling of its room."""
    def wrap(build):
        def inside(self, room, *a, **k):
            was, self.part_of = self.part_of, (room, part)
            try: return build(self, room, *a, **k)
            finally: self.part_of = was
        return inside
    return wrap


class Map:
    def __init__(self, name):
        self.s = Scene(name, "levels/merge_meshes.gd")
        self.rooms, self.solids, self.clear, self.walls = {}, [], [], []
        self.solid_node = None
        self.skin, self.part_of = {}, None
        self.dado = None  # paint for the lower part of plain walls
        self.power = 1.0  # makes every lamp brighter or darker

    # --- basics ---

    def room(self, name):
        if name not in self.rooms: self.rooms[name] = self.s.node(name, "Node3D", ".", {})
        return self.rooms[name]

    def mat(self, m):
        # Each building swaps the general materials for its own. See surfaces.py.
        if self.skin and self.part_of:
            room, part = self.part_of
            m = self.skin.get("%s:%s:%s" % (room, part, m)) or self.skin.get("%s:%s" % (part, m)) or m
        return self.s.res("assets/surfaces/%s.tres" % m if "/" not in m else m, "Material")

    def _collide(self, p, size, turn=0.0, tilt=0.0, layer=1, roll=0.0):
        name = "Solid" if layer == 1 else "Glass"
        if self.solid_node is None: self.solid_node = {}
        if layer not in self.solid_node:
            self.solid_node[layer] = self.s.node(name, "StaticBody3D", ".", {"collision_layer": layer, "collision_mask": 0})
        self.s.node("Shape", "CollisionShape3D", self.solid_node[layer], {"transform": Raw(xform(p, basis(turn, tilt, roll))), "shape": self.s.subres("BoxShape3D", {"size": tuple(size)})})

    def box(self, room, p, size, mat, turn=0.0, solid=False, tilt=0.0, roll=0.0, shadow=True, bevel=0.0, name="Box"):
        size = tuple(max(v, .002) for v in size)
        if bevel:
            mesh = self.s.subres("PrimitiveMesh", {"material": self.mat(mat), "script": self.s.res("characters/bevel_box.gd", "Script"), "size": size, "bevel": bevel})
        else:
            mesh = self.s.subres("BoxMesh", {"material": self.mat(mat), "size": size})
        props = {"transform": Raw(xform(p, basis(yaw(turn), tilt, roll)))}
        if not shadow: props["cast_shadow"] = 0
        props["mesh"] = mesh
        self.s.node(name, "MeshInstance3D", self.room(room), props)
        if solid: self._collide(p, size, yaw(turn), tilt, roll=roll)

    def cyl(self, room, p, r, h, mat, solid=False, axis="y", turn=0.0, r2=None, sides=20, shadow=False, name="Round"):
        mesh = self.s.subres("CylinderMesh", {"material": self.mat(mat), "top_radius": float(r if r2 is None else r2), "bottom_radius": float(r), "height": float(h), "radial_segments": sides, "rings": 1})
        b = basis(turn) if axis == "y" else basis(0, 0, 90) if axis == "x" else basis(0, 90, 0)
        self.s.node(name, "MeshInstance3D", self.room(room), {"transform": Raw(xform(p, b)), **({} if shadow else {"cast_shadow": 0}), "mesh": mesh})
        if solid:
            self._collide(p, (2 * r, h, 2 * r))
            if axis == "y" and r > .1:
                t = Thing("round thing in " + room, p[0], p[1] - h / 2, p[2], 1.8 * r, h, 1.8 * r, 0); t.solid = True; self.solids.append(t)

    def rod(self, room, a, b, r, mat, sides=8):
        """A straight pipe or cable between two points."""
        d = [b[i] - a[i] for i in range(3)]
        length = math.sqrt(sum(v * v for v in d)) or .001
        flat = math.hypot(d[0], d[2])
        turn, tilt = math.degrees(math.atan2(d[0], d[2])) if flat > 1e-6 else 0.0, math.degrees(math.atan2(flat, d[1]))
        mesh = self.s.subres("CylinderMesh", {"material": self.mat(mat), "top_radius": float(r), "bottom_radius": float(r), "height": round(length, 2), "radial_segments": sides, "rings": 1})
        self.s.node("Pipe", "MeshInstance3D", self.room(room), {"transform": Raw(xform([(a[i] + b[i]) / 2 for i in range(3)], basis(turn, tilt))), "cast_shadow": 0, "mesh": mesh})

    def pipe(self, room, points, r, mat="parts_steel"):
        for a, b in zip(points, points[1:]): self.rod(room, a, b, r, mat)
        for p in points[1:-1]: self.cyl(room, p, r * 1.35, r * 2.2, mat, sides=10)

    def cable(self, room, a, b, sag=.4, r=.018, mat="rubber", parts=8):
        pts = [[a[k] + (b[k] - a[k]) * i / parts for k in range(3)] for i in range(parts + 1)]
        for i, p in enumerate(pts): p[1] -= sag * 4 * (i / parts) * (1 - i / parts)
        for p, q in zip(pts, pts[1:]): self.rod(room, p, q, r, mat, 5)

    # --- building ---

    @skinned("floor")
    def floor(self, room, x0, z0, x1, z1, y, mat, thick=.2, solid=True):
        """A slab whose top is at y."""
        self.box(room, ((x0 + x1) / 2, y - thick / 2, (z0 + z1) / 2), (abs(x1 - x0), thick, abs(z1 - z0)), mat, solid=solid, name="Floor")

    @skinned("ceiling")
    def ceiling(self, room, x0, z0, x1, z1, y, mat, thick=.2, solid=True):
        self.box(room, ((x0 + x1) / 2, y - thick / 2, (z0 + z1) / 2), (abs(x1 - x0), thick, abs(z1 - z0)), mat, solid=solid, name="Ceiling")

    @skinned("floor")
    def shape(self, room, points, y, mat, thick=.2, solid=True):
        """A slab with any outline, given as x, z corners."""
        self.s.node("Slab", "CSGPolygon3D", self.room(room), {"transform": Raw(xform((0, y - thick, 0), basis(0, 90))), "use_collision": solid,
            "polygon": Raw("PackedVector2Array(%s)" % ", ".join("%s, %s" % (n(x), n(z)) for x, z in points)), "depth": float(thick), "material": self.mat(mat)})

    @skinned("wall")
    def wall(self, room, a, b, y0, y1, mat, back=None, thick=.2, holes=(), skirt=None, trim="parts_dark", solid=True):
        """A wall from a to b. `mat` is on the left side as you walk from a to b,
        `back` on the right. Holes: dict(at, w, h, y=0, kind=door|window|open|gap)."""
        (ax, az), (bx, bz) = a, b
        length = math.hypot(bx - ax, bz - az)
        ux, uz = (bx - ax) / length, (bz - az) / length
        turn = math.degrees(math.atan2(-uz, ux))
        lx, lz = uz, -ux  # to the left
        holes = sorted((dict(h) for h in holes), key=lambda h: h["at"])

        def piece(s0, s1, low, high):
            if s1 - s0 < .004 or high - low < .004: return
            m = (s0 + s1) / 2
            c = (ax + ux * m, (low + high) / 2, az + uz * m)
            if back and back != mat:
                for side, skin in ((1, mat), (-1, back)):
                    self.box(room, (c[0] + lx * side * thick / 4, c[1], c[2] + lz * side * thick / 4), (s1 - s0, high - low, thick / 2), skin, turn, name="Wall")
            else:
                self.box(room, c, (s1 - s0, high - low, thick), mat, turn, name="Wall")
            if solid: self._collide(c, (s1 - s0, high - low, thick), turn)
            self.walls.append(Thing("wall in " + room, c[0], low, c[2], s1 - s0, high - low, thick, turn))
            if skirt and low - y0 < .01 and high - y0 > .35:
                for side in (1, -1):
                    o = side * (thick / 2 + .012)
                    self.box(room, (c[0] + lx * o, y0 + .06, c[2] + lz * o), (s1 - s0, .12, .025), skirt, turn, shadow=False, name="Skirt")
            # The painted lower half that corridors and back rooms have.
            top = min(high, y0 + 1.12)
            if self.dado and top - low > .05:
                for side, skin in ((1, mat), (-1, back or mat)):
                    if skin != "plaster_plain": continue
                    o = side * (thick / 2 + .003)
                    self.box(room, (c[0] + lx * o, (low + top) / 2, c[2] + lz * o), (s1 - s0, top - low, .006), self.dado, turn, shadow=False, name="Dado")
                    if high > y0 + 1.16: self.box(room, (c[0] + lx * o, y0 + 1.14, c[2] + lz * o), (s1 - s0, .04, .008), "parts_dark", turn, shadow=False, name="DadoLine")

        # Cut the wall in columns at the sides of every hole, so holes may be above each other.
        spans = []
        for h in holes:
            s0, s1 = h["at"] - h["w"] / 2, h["at"] + h["w"] / 2
            low = y0 + h.get("y", 0.0)
            assert s0 >= -0.001 and s1 <= length + .001, ("hole outside wall", room, h, length)
            spans.append((max(s0, 0), min(s1, length), low, min(low + h["h"], y1)))
        cuts = sorted({0.0, length, *(q[0] for q in spans), *(q[1] for q in spans)})
        for c0, c1 in zip(cuts, cuts[1:]):
            up = y0
            for q in sorted((q for q in spans if q[0] < (c0 + c1) / 2 < q[1]), key=lambda q: q[2]):
                piece(c0, c1, up, q[2])
                up = q[3]
            piece(c0, c1, up, y1)
        for h, (s0, s1, low, high) in zip(holes, spans):
            kind = h.get("kind", "door")
            cx, cz = ax + ux * h["at"], az + uz * h["at"]
            if kind != "gap":
                deep = thick + .06
                for s in (s0 + .03, s1 - .03):
                    self.box(room, (ax + ux * s, (low + high) / 2, az + uz * s), (.06, high - low, deep), trim, turn, name="Frame")
                self.box(room, (cx, high - .03, cz), (h["w"], .06, deep), trim, turn, name="Frame")
            if kind == "window":
                self.box(room, (cx, low + .03, cz), (h["w"], .06, deep + .08), trim, turn, name="Sill")
                w = h["w"] - .12
                self.box(room, (cx, (low + high) / 2, cz), (w, high - low - .1, .02), "glass", turn, shadow=False, name="Pane")
                self._collide((cx, (low + high) / 2, cz), (h["w"], high - low, .06), turn, layer=16)
                for k in range(1, max(int(w / 1.1), 1)):
                    s = s0 + .06 + w * k / max(int(w / 1.1), 1)
                    self.box(room, (ax + ux * s, (low + high) / 2, az + uz * s), (.035, high - low, .05), trim, turn, name="Mullion")
            elif low - y0 < .5:
                self.clear.append(Thing("doorway in %s at %.1f, %.1f" % (room, cx, cz), cx, low + .05, cz, h["w"] - .1, 1.8, thick + 1.5, turn))

    @skinned("floor")
    def stairs(self, room, x, z, y0, y1, up, width, run, mat="concrete", rail=None, thick=.16, edge="parts_dark"):
        """Steps going up toward `up` from the middle of their lowest edge."""
        ux, uz = way(up)
        rise = y1 - y0
        count = max(round(rise / .19), 1)
        turn = yaw(up)
        for i in range(count):
            d = run * (i + .5) / count
            h = rise * (i + 1) / count
            self.box(room, (x + ux * d, y0 + h - thick / 2, z + uz * d), (width, thick, run / count + .03), mat, turn, name="Step")
            self.box(room, (x + ux * run * i / count, y0 + h - .015, z + uz * run * i / count), (width, .032, .03), edge, turn, shadow=False, name="Nose")
        slope = math.hypot(run, rise)
        tilt = -math.degrees(math.atan2(rise, run))
        a = math.radians(-tilt)
        self._collide((x + ux * (run / 2 + math.sin(a) * .1), y0 + rise / 2 - math.cos(a) * .1, z + uz * (run / 2 + math.sin(a) * .1)), (width, .2, slope + .1), turn, tilt)
        self.clear.append(Thing("stairs in " + room, x + ux * -.5, y0 + .05, z + uz * -.5, width - .1, 1.8, .9, turn))
        self.clear.append(Thing("top of stairs in " + room, x + ux * (run + .5), y1 + .05, z + uz * (run + .5), width - .1, 1.8, .9, turn))
        for side in rail or ():
            o = side * (width / 2 - .03)
            rx, rz = uz * o, -ux * o
            p = lambda d, h: (x + ux * d + rx, y0 + rise * d / run + h, z + uz * d + rz)
            self.rod(room, p(0, .95), p(run, .95), .025, "parts_steel")
            for i in range(0, 5): self.rod(room, p(run * i / 4, 0), p(run * i / 4, .95), .018, "parts_steel")
            self._collide((x + ux * run / 2 + rx, y0 + rise / 2 + .5, z + uz * run / 2 + rz), (.05, 1.0 * math.cos(a), slope), turn, tilt)

    def railing(self, room, a, b, y, high=1.0, mat="parts_steel", fill="bars", solid=True):
        (ax, az), (bx, bz) = a, b
        length = math.hypot(bx - ax, bz - az)
        count = max(int(length / 1.1), 1)
        for h in (high, high * .5, .1) if fill == "bars" else (high,):
            self.rod(room, (ax, y + h, az), (bx, y + h, bz), .025 if h == high else .012, mat)
        for i in range(count + 1):
            t = i / count
            self.rod(room, (ax + (bx - ax) * t, y, az + (bz - az) * t), (ax + (bx - ax) * t, y + high, az + (bz - az) * t), .022, mat)
        turn = math.degrees(math.atan2(-(bz - az), bx - ax))
        if fill == "glass": self.box(room, ((ax + bx) / 2, y + high * .5, (az + bz) / 2), (length, high - .2, .015), "glass", turn, shadow=False)
        if solid:
            self._collide(((ax + bx) / 2, y + high / 2, (az + bz) / 2), (length, high, .06), turn, layer=16)

    def duct(self, room, a, b, y, wide=1.0, high=1.24, mat="parts_plates", ends=(False, False), solid=True):
        """An air duct someone can crawl through, from a to b along x or z. Its floor is at y."""
        (ax, az), (bx, bz) = a, b
        length = math.hypot(bx - ax, bz - az)
        turn = math.degrees(math.atan2(-(bz - az), bx - ax))
        cx, cz, t = (ax + bx) / 2, (az + bz) / 2, .04
        px, pz = way(turn)
        for off, h, size in ((0, -t / 2, (length, t, wide)), (0, high + t / 2, (length, t, wide + 2 * t)),
                             (wide / 2 + t / 2, high / 2, (length, high, t)), (-wide / 2 - t / 2, high / 2, (length, high, t))):
            self.box(room, (cx + px * off, y + h, cz + pz * off), size, mat, turn, solid=solid, name="Duct")
        for i in range(1, int(length / 1.2) + 1):
            s = -length / 2 + i * 1.2
            if s > length / 2 - .1: break
            qx, qz = cx + math.cos(math.radians(turn)) * s, cz - math.sin(math.radians(turn)) * s
            self.box(room, (qx, y + high / 2, qz), (.05, high + .16, wide + .16), "parts_dark", turn, shadow=False, name="Seam") if False else None

    # --- things ---

    def prop(self, room, what, x, z, face="S", y=0.0, scale=1.0, solid=None, tilt=0.0, roll=0.0, name=None):
        """Furniture from assets/props, standing on height y with its middle at x, z."""
        bx, by, bz, w, h, d = SIZES[what]
        f = os.path.join(REPO, "assets", "props", what)
        file = next(g for g in os.listdir(f) if g.endswith(".gltf"))
        turn = yaw(face)
        b = basis(turn, tilt, roll, (scale,) * 3)
        lying = abs(tilt) > 20 or abs(roll) > 20
        mid = (bx + w / 2, by + (h / 2 if lying else 0), bz + d / 2)
        off = [sum(b[r * 3 + c] * mid[c] for c in range(3)) for r in range(3)]
        up = 0.0
        if lying:
            up = sum(abs(b[3 + c]) * (w, h, d)[c] / 2 for c in range(3))
        self.s.node(name or what, None, self.room(room), {"transform": Raw(xform((x - off[0], y + up - off[1], z - off[2]), b))}, instance=self.s.res("assets/props/%s/%s" % (what, file), "PackedScene"))
        w, h, d = w * scale, h * scale, d * scale
        if lying: h = up * 2
        t = Thing("%s in %s" % (what, room), x, y, z, w, h, d, turn)
        t.stands_on = y
        if solid is None: solid = h > .45 and min(w, d) > .24
        if solid: self._collide((x, y + h / 2, z), (w, h, d), turn)
        t.solid = solid
        self.solids.append(t)
        return t

    def back(self, room, what, x, z, face, y=0.0, scale=1.0, gap=.02, **more):
        """Like prop, but x, z is the point on the wall its back touches."""
        d = SIZES[what][5] * scale
        ux, uz = way(face)
        return self.prop(room, what, x + ux * (d / 2 + gap), z + uz * (d / 2 + gap), face, y, scale, **more)

    def made(self, room, name, x, y, z, w, h, d, face, solid=True):
        """Notes something built from boxes, so the checks know about it."""
        t = Thing("%s in %s" % (name, room), x, y, z, w, h, d, yaw(face))
        t.solid = solid
        if solid: self._collide((x, y + h / 2, z), (w, h, d), yaw(face))
        self.solids.append(t)
        return t

    def part(self, room, t, p, size, mat, bevel=0.0, tilt=0.0, shadow=False):
        """A box on a made thing: p is (right, up, front) from its middle at the bottom."""
        x, z = t.at(p[0], p[2])
        self.box(room, (x, t.y + p[1], z), size, mat, t.turn, bevel=bevel, tilt=tilt, shadow=shadow)

    def light(self, room, p, c=WARM, energy=1.2, reach=6.0, shadow=False, fall=1.2, name="Light", fog=.3):
        self.s.node(name, "OmniLight3D", self.room(room), {"transform": Raw(xform(p)), "light_color": Raw(color(c)), "light_energy": float(energy * self.power), "light_volumetric_fog_energy": float(fog / self.power),
            **({"shadow_enabled": True} if shadow else {}), "distance_fade_enabled": True, "distance_fade_begin": 34.0, "distance_fade_length": 8.0, "omni_range": float(reach), "omni_attenuation": float(fall)})

    def spot(self, room, p, face, tilt, c=WARM, energy=4.0, reach=9.0, angle=40.0, shadow=False, fog=1.0):
        self.s.node("Spot", "SpotLight3D", self.room(room), {"transform": Raw(xform(p, basis(yaw(face) + 180, tilt))), "light_color": Raw(color(c)), "light_energy": float(energy), "light_volumetric_fog_energy": float(fog),
            **({"shadow_enabled": True} if shadow else {}), "distance_fade_enabled": True, "distance_fade_begin": 40.0, "distance_fade_length": 10.0, "spot_range": float(reach), "spot_angle": float(angle)})

    def glare(self, room, p, face, c, energy, reach, tilt=-25):
        """Light from a sign: it only goes away from the wall, not through it."""
        self.spot(room, p, face, tilt, c, energy, reach, 72, False, .4)

    def books(self, room, x, z, face, y=0.0, w=1.3, h=2.05, seed=0, mat="book_dark"):
        """A bookcase with books in it; x, z is the point its back touches."""
        t = self.shelf(room, x, z, face, w, h, .32, y, 6, mat, mat, back=True)
        for sx in (-1, 1): self.part(room, t, (sx * (w / 2 - .01), h / 2, 0), (.03, h, .32), mat, shadow=True)
        k = seed
        for row, level in enumerate(t.levels[:-1]):
            at = -w / 2 + .04
            while at < w / 2 - .14:
                k = (k * 73 + 41) % 997
                wide = .05 + (k % 7) * .022
                if k % 6:
                    if at + wide > w / 2 - .03: break
                    tall = .17 + (k % 5) * .022
                    self.part(room, t, (at + wide / 2, level - y + tall / 2, .02 + (k % 3) * .01), (wide - .006, tall, .2), ("book_red", "book_green", "leather", "paper", "canvas")[k % 5])
                at += wide
        return t

    def tube(self, room, x, y, z, turn="S", long=1.2, glow="glow_white", c=WHITE, energy=1.3, reach=6.0, shadow=False, lit=True):
        """A strip light under a ceiling at y."""
        self.box(room, (x, y - .035, z), (long + .08, .07, .16), "parts_plates", turn, shadow=False)
        self.box(room, (x, y - .085, z), (long, .035, .07), glow, turn, shadow=False, name="Tube")
        if lit: self.light(room, (x, y - .32, z), c, energy, reach, shadow)

    def pendant(self, room, x, y, z, drop=.9, c=WARM, energy=1.5, reach=5.5, shadow=False):
        self.rod(room, (x, y, z), (x, y - drop, z), .01, "rubber")
        self.cyl(room, (x, y - drop - .08, z), .2, .16, "parts_dark", r2=.06)
        self.cyl(room, (x, y - drop - .165, z), .075, .02, "glow_amber" if c == WARM or c == AMBER else "glow_white")
        self.light(room, (x, y - drop - .32, z), c, energy, reach, shadow)

    def text(self, room, words, x, y, z, face="S", font="stencil", high=.12, c=(.8, .78, .7), glow=False, roll=0.0, tilt=0.0, wrap=0.0):
        """Letters `high` meters tall, painted on, or shining if glow."""
        size = 64
        props = {"transform": Raw(xform((x, y, z), basis(yaw(face), tilt, roll))), "pixel_size": high / (size * .72), "double_sided": False, "outline_size": 0,
                 "modulate": Raw(color(c)), "text": words, "font": self.s.res("assets/fonts/" + FONTS[font], "FontVariation" if font == "stencil" else "FontFile"), "font_size": size}
        if not glow: props["shaded"] = True
        if wrap: props["width"] = wrap / props["pixel_size"]; props["autowrap_mode"] = 2
        self.s.node("Text", "Label3D", self.room(room), props)

    def sign(self, room, words, x, y, z, face="S", w=.6, h=.3, board="parts_plates", font="stencil", high=.05, c=(.08, .08, .08), thick=.02, glow=False, lines=None, border=None):
        """A board on a wall (x, z is on the wall) with words on it."""
        ux, uz = way(face)
        self.box(room, (x + ux * thick / 2, y, z + uz * thick / 2), (w, h, thick), board, face, shadow=False, name="Board")
        if border:
            for sy in (-1, 1): self.box(room, (x + ux * thick * .55, y + sy * (h / 2 - .008), z + uz * thick * .55), (w, .016, thick * 1.1), border, face, shadow=False)
        self.text(room, words, x + ux * (thick + .004), y, z + uz * (thick + .004), face, font, fitted(words, font, high, w, h), c, glow)

    def paper(self, room, words, x, y, z, face="S", w=.3, h=.42, font="type", high=.018, c=(.1, .09, .08), roll=0.0, mat="paper"):
        ux, uz = way(face)
        self.box(room, (x + ux * .004, y, z + uz * .004), (w, h, .004), mat, face, roll=roll, shadow=False, name="Sheet")
        self.text(room, words, x + ux * .009, y, z + uz * .009, face, font, fitted(words, font, high, w, h), c, roll=roll)

    # --- things of the future ---

    def screen(self, room, x, y, z, face, w=.9, h=.5, look="green", words=None, high=.04, tilt=0.0):
        """A screen on a wall or a desk: the frame, the picture and its shine."""
        ux, uz = way(face)
        self.box(room, (x + ux * .02, y, z + uz * .02), (w + .05, h + .05, .04), "parts_dark", face, tilt=tilt, shadow=False)
        self.quad(room, (x + ux * .043, y, z + uz * .043), w, h, {"green": "holo_green", "amber": "holo_amber"}.get(look, look), face, tilt)
        if words: self.text(room, words, x + ux * .05, y, z + uz * .05, face, "readout", fitted(words, "readout", high, w, h), GREEN if look == "green" else AMBER, True, tilt=tilt)

    def shopglass(self, room, p, w, h, face, high=3.0):
        """Glass with a lit shop behind it."""
        look = self.s.subres("ShaderMaterial", {"shader": self.s.res("art/shaders/room.gdshader", "Shader"), "shader_parameter/lit": 1.0, "shader_parameter/shop": 1.0,
            "shader_parameter/power": 1.25, "shader_parameter/quad": Raw("Vector2(%s, %s)" % (n(max(round(w / 3), 1) * 3.0), n(high)))})
        self.s.node("Shopglass", "MeshInstance3D", self.room(room), {"transform": Raw(xform(p, basis(yaw(face)))), "cast_shadow": 0, "mesh": self.s.subres("QuadMesh", {"material": look, "size": Raw("Vector2(%s, %s)" % (n(w), n(h)))})})

    def quad(self, room, p, w, h, mat, face, tilt=0.0):
        self.s.node("Picture", "MeshInstance3D", self.room(room), {"transform": Raw(xform(p, basis(yaw(face), tilt))), "cast_shadow": 0, "mesh": self.s.subres("QuadMesh", {"material": self.mat(mat), "size": Raw("Vector2(%s, %s)" % (n(w), n(h)))})})

    def rack(self, room, x, z, face, y=0.0, w=.62, h=2.0, d=.8, seed=0):
        """A server cabinet; x, z is the point its back touches."""
        ux, uz = way(face)
        t = self.made(room, "server rack", x + ux * (d / 2 + .02), y, z + uz * (d / 2 + .02), w, h, d, face)
        self.part(room, t, (0, h / 2, 0), (w, h, d), "parts_dark", .02, shadow=True)
        rows = int((h - .24) / .13)
        for i in range(rows):
            up = .16 + i * .13
            k = (i * 7 + seed * 3) % 5
            self.part(room, t, (0, up, d / 2 + .004), (w - .08, .11, .012), "parts_plates" if k < 3 else "gunmetal")
            if k != 2:
                self.part(room, t, (-w / 2 + .1, up, d / 2 + .013), (.03, .014, .008), "glow_acid" if k != 4 else "glow_amber")
                self.part(room, t, (-w / 2 + .16, up, d / 2 + .013), (.03, .014, .008), "glow_acid" if k != 1 else "glow_red")
        return t

    def vending(self, room, x, z, face, y=0.0, words="MEAL-0", glow="glow_amber", c=AMBER, lit=True):
        """A vending machine; x, z is the point its back touches."""
        ux, uz = way(face)
        w, h, d = .95, 1.9, .7
        t = self.made(room, "vending machine", x + ux * (d / 2 + .02), y, z + uz * (d / 2 + .02), w, h, d, face)
        self.part(room, t, (0, h / 2, 0), (w, h, d), "parts_dark", .03, shadow=True)
        self.part(room, t, (-.12, 1.08, d / 2 + .002), (.6, 1.1, .02), "dark_glass")
        for r in range(4):
            self.part(room, t, (-.12, .64 + r * .27, d / 2 + .014), (.56, .012, .02), "parts_steel")
            for q in range(5): self.part(room, t, (-.34 + q * .11, .71 + r * .27, d / 2 + .012), (.07, .12, .014), ("paper", "parts_red", "cash", "book_green")[(q + r * 3) % 4])
        self.part(room, t, (.33, 1.15, d / 2 + .01), (.16, .5, .03), "parts_plates")
        self.part(room, t, (.33, 1.3, d / 2 + .028), (.11, .07, .008), "glow_acid")
        self.part(room, t, (-.12, .3, d / 2 + .01), (.56, .18, .02), "gunmetal")
        self.part(room, t, (0, 1.76, d / 2 + .012), (w - .1, .16, .02), glow)
        tx, tz = t.at(0, d / 2 + .026)
        self.text(room, words, tx, y + 1.76, tz, face, "bold", .09, (.05, .04, .03))
        if lit:
            lx, lz = t.at(0, d / 2 + .5)
            self.glare(room, (lx, y + 1.3, lz), face, c, 1.6, 3.5)
        return t

    def counter(self, room, x, z, w, d, face, y=0.0, h=1.0, front="parts_plates", top="steel", over=.05):
        t = self.made(room, "counter", x, y, z, w, h, d, face)
        self.part(room, t, (0, (h - .05) / 2 + .04, 0), (w - .04, h - .13, d - .08), front, .01, shadow=True)
        self.part(room, t, (0, .04, -.02), (w - .06, .08, d - .16), "parts_dark")
        self.part(room, t, (0, h - .025, 0), (w + over, .05, d + over), top, .01, shadow=True)
        return t

    def shelf(self, room, x, z, face, w=1.8, h=2.1, d=.45, y=0.0, levels=4, mat="gunmetal", board="steel", back=False):
        """Steel shelving; x, z is the point its back touches. Returns it with .levels, the heights of the boards."""
        ux, uz = way(face)
        t = self.made(room, "shelf", x + ux * (d / 2 + .02), y, z + uz * (d / 2 + .02), w, h, d, face)
        for sx in (-1, 1):
            for sz in (-1, 1): self.part(room, t, (sx * (w / 2 - .02), h / 2, sz * (d / 2 - .02)), (.035, h, .035), mat)
        t.levels, t.open = [], True
        for i in range(levels):
            up = .14 + (h - .18) * i / (levels - 1)
            self.part(room, t, (0, up, 0), (w, .03, d), board, shadow=True)
            t.levels.append(y + up + .015)
        if back: self.part(room, t, (0, h / 2, -d / 2 + .01), (w, h, .012), mat)
        return t

    def cooler(self, room, x, z, face, y=0.0):
        """An outdoor air conditioner on its bracket; x, z is on the wall, y its bottom."""
        return self.back(room, "exterior_aircon_unit", x, z, face, y, solid=y < 2.0)

    def neon(self, room, words, x, y, z, face, high=.35, c=AMBER, vertical=False, board=True, both=False, lit=True, font="neon", reach=6.0):
        """Glowing letters standing off a wall at x, z."""
        ux, uz = way(face)
        wide = high * (.72 * len(words) if not vertical else 1.0)
        if board: self.box(room, (x + ux * .03, y, z + uz * .03), (wide + .2 if not vertical else high * 1.4, high * 1.5 if not vertical else high * 1.12 * len(words) + .2, .06), "parts_dark", face, name="Backing")
        self.text(room, "\n".join(words) if vertical else words, x + ux * .075, y, z + uz * .075, face, font, high, tuple(v * 1.6 for v in c), True)
        if lit: self.glare(room, (x + ux * .4, y, z + uz * .4), face, c, 2.4, reach)

    def blade(self, room, words, x, y, z, face, high=.4, c=RED, reach=7.0, lit=True):
        """A tall sign sticking out from a wall, readable from both sides along it. x, z is on the wall."""
        ux, uz = way(face)
        out, tall = .16 + high * .7, high * 1.18 * len(words) + .3
        cx, cz = x + ux * out, z + uz * out
        self.box(room, (cx, y, cz), (.14, tall, high * 1.35), "parts_dark", face, bevel=.02)
        for sy in (-1, 1): self.box(room, (x + ux * out * .3, y + sy * (tall / 2 - .2), z + uz * out * .3), (.05, .05, out * .7), "parts_steel", face)
        for side in (90, -90):
            sx, sz = way(yaw(face) + side)
            self.text(room, "\n".join(words), cx + sx * .078, y, cz + sz * .078, yaw(face) + side, "neon", high, tuple(v * 1.6 for v in c), True)
            for edge in (-1, 1): self.box(room, (cx + sx * .07 + ux * edge * high * .62, y, cz + sz * .07 + uz * edge * high * .62), (.02, tall - .1, .02), {RED: "glow_red", GREEN: "glow_acid"}.get(c, "glow_amber"), face, shadow=False)
        if lit: self.glare(room, (cx, y, cz), face, c, 3.0, reach, -35)

    # --- scenes ---

    def put(self, name, scene, p, face="S", props=None, groups=(), parent=".", paths=()):
        return self.s.node(name, None, parent, {"transform": Raw(xform(p, basis(yaw(face)))), **(props or {})}, groups, self.s.res(scene, "PackedScene"), paths)

    def check(self, slack=.03):
        """Every solid thing against walls, doorways and the others."""
        things = [t for t in self.solids if t.h > .02]
        bad = []
        for i, t in enumerate(things):
            for w in self.walls:
                if abs(w.x - t.x) + abs(w.z - t.z) < w.w + t.w + t.d and overlap(t, w) > slack: bad.append("%s at (%.2f, %.2f) is %.2f m into the %s" % (t.name, t.x, t.z, overlap(t, w), w.name))
            for o in things[i + 1:]:
                if (t.open and o.y > t.y + .1 and o.w * o.d < t.w * t.d) or (o.open and t.y > o.y + .1 and t.w * t.d < o.w * o.d): continue
                if overlap(t, o) > slack: bad.append("%s at (%.2f, %.2f, %.2f) is %.2f m into %s" % (t.name, t.x, t.y, t.z, overlap(t, o), o.name))
            if t.solid or t.h > .3:
                for c in self.clear:
                    if overlap(t, c) > slack: bad.append("%s at (%.2f, %.2f) blocks the %s" % (t.name, t.x, t.z, c.name))
        for b in bad: print("  !!", b)
        print("  checked %d things, %d walls, %d ways: %d problems" % (len(things), len(self.walls), len(self.clear), len(bad)))
        return bad
