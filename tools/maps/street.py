"""The city around a building: neighbours, shopfronts, stalls, cables, cars."""
from kit import *

ROAD = -.1  # roads lie a little lower than the pavement
HOUSES = {"apt_brick": (21, 21.4, 10.9), "apt_corner": (19.9, 21.4, 13.7), "apt_olive": (13.8, 23.8, 10.8), "apt_plaster": (16, 18.5, 10.6),
          "apt_rough": (18, 19.8, 11), "factory": (24, 18.1, 13.9), "factory_low": (18.4, 12.4, 10.4)}
CARS = {"sedan": (4.6, 1.5, 1.9), "sedan_dark": (4.6, 1.5, 1.9), "sedan_rust": (4.6, 1.5, 1.9), "van": (5.2, 2.4, 2.1)}


# The screen in each house's mesh: which surface, and wide or tall.
SCREENS = {"apt_brick": (19, ""), "apt_corner": (18, ""), "apt_olive": (17, "_tall"), "apt_plaster": (16, "_tall"), "apt_rough": (20, ""), "factory": (14, "")}
ADS = ["halcyon", "koro", "meridian", "corazon", "lnb", "argent"]


def mesh(m, r, path, p, face="S", name="Mesh", shadow=True, more={}):
    m.s.node(name, "MeshInstance3D", m.room(r), {"transform": Raw(xform(p, basis(yaw(face)))), **({} if shadow else {"cast_shadow": 0}), "mesh": m.s.res(path, "ArrayMesh"), **more})


def house(m, r, kind, x, z, face, deep=None):
    """x, z is the middle of its front, which looks toward `face`."""
    w, h, d = HOUSES[kind]
    ux, uz = way(face)
    cx, cz = x - ux * d / 2, z - uz * d / 2
    more = {}
    if kind in SCREENS:  # the next advert in turn, so no two neighbors show the same one
        m.adverts = getattr(m, "adverts", len(kind)) + 1
        more["surface_material_override/%d" % SCREENS[kind][0]] = m.s.res("assets/buildings/ad_%s%s.tres" % (ADS[m.adverts % len(ADS)], SCREENS[kind][1]), "Material")
    mesh(m, r, "assets/buildings/%s.res" % kind, (cx, 0, cz), face, "House", more=more)
    m._collide((cx, 5, cz), (w, 10, d), yaw(face))
    return Thing(kind, cx, 0, cz, w, h, d, yaw(face))


def along(x, z, face, right, out=0.0):
    """A point `right` meters along a front and `out` meters before it."""
    a = math.radians(yaw(face))
    return x + right * math.cos(a) + out * math.sin(a), z - right * math.sin(a) + out * math.cos(a)


def front(m, r, x, z, face, w, words, c=AMBER, door=1, look="shop", font="neon", high=.42, awning=None, h=3.3, lit=True):
    """A shopfront set against a building. look: shop (rooms behind glass), shut or tagged (roller shutter)."""
    turn = yaw(face)
    P = lambda right, up, out: (along(x, z, face, right, out)[0], up, along(x, z, face, right, out)[1])
    glow = {RED: "glow_red", GREEN: "glow_acid"}.get(c, "glow_amber")
    m._collide(P(0, h / 2, .2), (w, h, .4), turn)
    m.box(r, P(0, .2, .2), (w, .4, .42), "concrete", turn)
    m.box(r, P(0, h - .35, .24), (w, .7, .5), "parts_dark", turn, bevel=.02)
    for s in (-1, 1): m.box(r, P(s * (w / 2 - .12), h / 2, .22), (.24, h, .46), "parts_plates", turn)
    dw = 1.05
    dx = door * (w / 2 - .24 - dw / 2)
    ww, wx = w - .48 - dw - .12, -door * (dw + .12) / 2
    if look == "shop":
        m.shopglass(r, P(wx, .4 + (h - 1.1) / 2, .25), ww, h - 1.1, turn)
        for i in range(int(ww / 1.4) + 1):
            m.box(r, P(wx - ww / 2 + ww * i / max(int(ww / 1.4), 1), .4 + (h - 1.1) / 2, .29), (.05, h - 1.1, .08), "parts_dark", turn, shadow=False)
    else:
        m.quad(r, P(wx, .4 + (h - 1.1) / 2, .25), ww, h - 1.1, "assets/buildings/rollershutter_%s.tres" % ("door_graffiti" if look == "tagged" else "door"), turn)
    m.box(r, P(dx, (h - .7) / 2, .12), (dw, h - .7, .1), "parts_plates", turn)
    m.box(r, P(dx, 1.55, .175), (dw - .4, 1.1, .02), "dark_glass", turn, shadow=False)
    m.box(r, P(dx - door * .4, 1.05, .2), (.03, .4, .04), "parts_steel", turn, shadow=False)
    m.box(r, P(dx - door * (dw / 2 + .06), (h - .7) / 2, .2), (.12, h - .7, .3), "parts_dark", turn)
    if words:
        tx, ty, tz = P(0, h - .35, .505)
        m.text(r, words, tx, ty, tz, turn, font, high, tuple(v * (1.5 if look == "shop" else .35) for v in c), True)
        if look == "shop": m.box(r, P(0, h - .04, .5), (w - .1, .03, .04), glow, turn, shadow=False)
    if awning:
        m.box(r, P(0, h - .9, .95), (w - .3, .04, 1.1), "assets/buildings/awning_%s.tres" % awning, turn, tilt=22)
        for s in (-1, 1): m.rod(r, P(s * (w / 2 - .25), h - .7, .45), P(s * (w / 2 - .25), h - 1.1, 1.42), .012, "parts_steel")
    if look == "shop" and lit:
        m.glare(r, P(wx, 2.2, .3), turn, WARM, 5, 7, -38)
        m.glare(r, P(0, h, .6), turn, c, 3, 7, -30)


def car(m, r, kind, x, z, face, y=ROAD):
    """`face` is where its nose points."""
    w, h, d = CARS[kind]
    mesh(m, r, "assets/vehicles/%s.res" % kind, (x, y, z), yaw(face) - 90, "Car")
    t = Thing(kind + " in " + r, x, y, z, w, h, d, yaw(face) - 90)
    t.solid = True
    m._collide((x, y + h / 2, z), (w, h, d), t.turn)
    m.solids.append(t)


def lamp(m, r, x, z, face, c=AMBER, lit=True, high=5.2, energy=3.2):
    """A street lamp reaching out toward `face`."""
    ux, uz = way(face)
    m.cyl(r, (x, high / 2, z), .06, high, "gunmetal", r2=.045, sides=10)
    m.cyl(r, (x, .25, z), .11, .5, "gunmetal", sides=10)
    m._collide((x, 1.5, z), (.2, 3, .2))
    m.rod(r, (x, high, z), (x + ux * 1.2, high + .12, z + uz * 1.2), .035, "gunmetal")
    m.box(r, (x + ux * 1.35, high + .1, z + uz * 1.35), (.24, .08, .6), "parts_dark", face)
    m.box(r, (x + ux * 1.35, high + .055, z + uz * 1.35), (.16, .02, .48), "glow_amber" if c == AMBER else "glow_white", face, shadow=False)
    if lit: m.spot(r, (x + ux * 1.35, high, z + uz * 1.35), face, -88, c, energy * 5, 11, 66, False, 1.2)


def stall(m, r, x, z, face, goods=(), words=None, awning="red", w=2.4, c=AMBER, lit=True):
    """A market stall: x, z is its middle, customers stand toward `face`."""
    t = m.made(r, "stall", x, 0, z, w, .95, .9, face)
    t.open = True
    m.part(r, t, (0, .86, 0), (w, .05, .9), "steel", .01, shadow=True)
    m.part(r, t, (0, .5, .42), (w, .68, .03), "siding", shadow=True)
    for sx in (-1, 1):
        for sz in (-1, 1): m.part(r, t, (sx * (w / 2 - .04), 1.15 + sz * -.08, sz * .4), (.04, 2.3 - sz * .16, .04), "gunmetal")
    m.part(r, t, (0, 2.34, .1), (w + .3, .035, 1.5), "assets/buildings/awning_%s.tres" % awning, tilt=9, shadow=True)
    m.part(r, t, (0, 2.12, .38), (w - .1, .03, .03), {RED: "glow_red", GREEN: "glow_acid"}.get(c, "glow_amber"))
    for what, right, up, scale, turn in goods:
        gx, gz = t.at(right, .02)
        m.prop(r, what, gx, gz, yaw(face) + turn, .885 + up, scale, solid=False)
    if words:
        tx, tz = t.at(0, .438)
        m.text(r, words, tx, .52, tz, face, "poster", .16, (.75, .7, .6))
    if lit:
        lx, lz = t.at(0, .75)
        m.light(r, (lx, 1.85, lz), c, 1.0, 4)
    return t


def bridge(m, r, a, b, y, wide=2.2, words=None):
    """A closed walkway between two buildings, high over the street."""
    dx, dz = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dz)
    turn = math.degrees(math.atan2(-dz, dx))
    c = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
    px, pz = way(turn)
    m.box(r, (c[0], y, c[1]), (L, .3, wide), "parts_plates", turn)
    m.box(r, (c[0], y + 2.6, c[1]), (L, .2, wide + .2), "parts_dark", turn)
    for s in (-1, 1):
        m.box(r, (c[0] + px * s * wide / 2, y + .6, c[1] + pz * s * wide / 2), (L, 1.0, .08), "worn_plates", turn)
        m.shopglass(r, (c[0] + px * s * (wide / 2 - .02), y + 1.8, c[1] + pz * s * (wide / 2 - .02)), L, 1.4, turn + (0 if s > 0 else 180))
        for i in range(int(L / 2) + 1):
            k = -L / 2 + i * L / max(int(L / 2), 1)
            ux, uz = math.cos(math.radians(turn)), -math.sin(math.radians(turn))
            m.box(r, (c[0] + ux * k + px * s * wide / 2, y + 1.35, c[1] + uz * k + pz * s * wide / 2), (.1, 2.5, .12), "gunmetal", turn, shadow=False)
        m.box(r, (c[0] + px * s * (wide / 2 + .06), y - .1, c[1] + pz * s * (wide / 2 + .06)), (L, .04, .04), "glow_amber", turn, shadow=False)
        if words: m.text(r, words, c[0] + px * s * (wide / 2 + .06), y + .6, c[1] + pz * s * (wide / 2 + .06), turn + (0 if s > 0 else 180), "stencil", .6, (.55, .5, .4))


def advert(m, r, x, y, z, face, w, h, motif, words=None, c=GREEN, font="menu", lit=True):
    """A big lit screen on a wall."""
    ux, uz = way(face)
    m.box(r, (x + ux * .12, y, z + uz * .12), (w + .3, h + .3, .24), "parts_dark", face)
    m.quad(r, (x + ux * .25, y, z + uz * .25), w, h, "assets/buildings/ad_%s.tres" % motif, face)
    if words: m.text(r, words, x + ux * .28, y - h * .3, z + uz * .28, face, font, h * .14, tuple(v * 1.8 for v in c), True)
    if lit: m.glare(r, (x + ux * .4, y, z + uz * .4), face, c, 6, 15, -45)


def limit(m, x0, z0, x1, z1, high=14):
    """An invisible wall."""
    m._collide(((x0 + x1) / 2, high / 2 - 1, (z0 + z1) / 2), (max(abs(x1 - x0), .4), high + 2, max(abs(z1 - z0), .4)))


def roadblock(m, r, x, z0, z1, words="ROAD CLOSED"):
    """Barriers across a street that runs along x."""
    k, step = z0 + .8, 1.68
    while k < z1 - .6:
        m.prop(r, "concrete_road_barrier", x, k, "W" if x > 0 else "E", ROAD)
        k += step
    m.box(r, (x, 1.75, (z0 + z1) / 2), (.05, .5, 2.4), "parts_dark")
    for s in (-1, 1):
        m.rod(r, (x, .5, (z0 + z1) / 2 + s), (x, 1.6, (z0 + z1) / 2 + s), .025, "parts_steel")
    m.text(r, words, x + (-.03 if x > 0 else .03), 1.75, (z0 + z1) / 2, "W" if x > 0 else "E", "readout", .22, tuple(v * 1.6 for v in RED), True)
    m.light(r, (x + (-1.2 if x > 0 else 1.2), 1.6, (z0 + z1) / 2), RED, 1.0, 6)


def street(m, r, x0, x1, z0, z1, walk=2.6, dash=True):
    """A road along x with a pavement on both sides."""
    m.floor(r, x0, z0 + walk, x1, z1 - walk, ROAD, "wet_road", .3)
    for a, b, k in ((z0, z0 + walk, z0 + walk), (z1 - walk, z1, z1 - walk)):
        m.floor(r, x0, a, x1, b, 0, "concrete_stained", .4)
        m.box(r, ((x0 + x1) / 2, -.045, k), (x1 - x0, .11, .16), "concrete", shadow=False)
    if dash:
        x = x0 + 1
        while x < x1 - 1:
            m.box(r, (x, ROAD + .004, (z0 + z1) / 2), (1.6, .006, .12), "paper", shadow=False)
            x += 4


def drip(m, r, x, z, w=.9):
    """A grate in the road with light under it."""
    m.box(r, (x, .004, z), (w, .01, .5), "parts_dark", shadow=False)
    for i in range(7): m.box(r, (x - w / 2 + w * (i + .5) / 7, .012, z), (.03, .012, .46), "parts_steel", shadow=False)


def walker(m, x, z, face, length, kind=0, coat=(.2, .2, .22), umbrella=None, y=0.0, stands=False, speed=1.05):
    """Someone who walks `length` meters toward `face` and back, where no player can come."""
    m.s.node("Walker", "Node3D", m.room("People"), {"transform": Raw(xform((x, y, z), basis(yaw(face) - 90))), "script": m.s.res("levels/shared/passerby.gd", "Script"), "kind": kind, "coat": Raw(color(coat)),
        "length": float(length), "speed": float(speed), "stands": stands, **({"umbrella": m.s.res("levels/shared/umbrella_%s.tscn" % umbrella, "PackedScene")} if umbrella else {})})


def crowd(m, x, z0, z1):
    """People at both ends of the street, behind the roadblocks."""
    for s in (-1, 1):
        walker(m, s * (x + 1.6), z0 + 1, "S", z1 - z0 - 2, 0, (.3, .28, .22), "red" if s < 0 else "amber")
        walker(m, s * (x + 2.6), z1 - 1, "N", z1 - z0 - 3, 1, (.36, .1, .07), "acid", speed=.9)
        walker(m, s * (x + 3.4), z0 + 3, "S", z1 - z0 - 5, 2, speed=1.3)
        walker(m, s * (x + 1.2), z0 + 2.2, "W" if s > 0 else "E", 0, 1, (.16, .3, .12), stands=True)
        walker(m, s * (x + 2.1), z0 + 2.4, "E" if s > 0 else "W", 0, 0, (.12, .13, .16), stands=True)
