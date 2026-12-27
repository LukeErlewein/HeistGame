"""Furniture that is built from boxes, for every map."""
from kit import *


def display(m, r, x, z, face, w=2.4, d=.7, goods=()):
    """A glass display case with things in it."""
    t = m.made(r, "display case", x, 0, z, w, .98, d, face)
    m.part(r, t, (0, .24, 0), (w, .48, d), "parts_plates", .012, shadow=True)
    m.part(r, t, (0, .49, 0), (w - .04, .02, d - .04), "felt")
    for sx in (-1, 1):
        for sz in (-1, 1): m.part(r, t, (sx * (w / 2 - .015), .73, sz * (d / 2 - .015)), (.025, .5, .025), "parts_steel")
    m.part(r, t, (0, .73, d / 2 - .01), (w - .05, .46, .008), "glass")
    m.part(r, t, (0, .97, 0), (w, .02, d), "glass")
    for sz in (-1, 1): m.part(r, t, (0, .97, sz * (d / 2 - .012)), (w, .025, .025), "parts_steel")
    m.part(r, t, (0, .945, -d / 2 + .05), (w - .1, .02, .03), "glow_white")
    t.open = True
    for what, right, front, turn, scale in goods:
        gx, gz = t.at(right, front)
        m.prop(r, what, gx, gz, yaw(face) + turn, .5, scale)
    return t


def bed(m, r, x, z, face, y):
    """1.5 x 2.05, headboard at its back."""
    t = m.made(r, "bed", x, y, z, 1.5, .6, 2.05, face)
    m.part(r, t, (0, .16, 0), (1.5, .22, 2.05), "gunmetal", .02, shadow=True)
    m.part(r, t, (0, .4, .02), (1.44, .26, 1.98), "canvas", .08, shadow=True)
    m.part(r, t, (0, .54, .3), (1.5, .07, 1.35), "book_green", .03)
    m.part(r, t, (0, .57, -.72), (.62, .12, .4), "paper", .05)
    m.part(r, t, (0, .55, -1.04), (1.6, 1.1, .06), "parts_dark", .02, shadow=True)
    return t


def table(m, r, x, z, w, d, face="S", y=0, h=.76, top="steel", leg="gunmetal"):
    t = m.made(r, "table", x, y, z, w, h, d, face)
    m.part(r, t, (0, h - .02, 0), (w, .04, d), top, .008, shadow=True)
    for sx in (-1, 1):
        for sz in (-1, 1): m.part(r, t, (sx * (w / 2 - .05), h / 2 - .02, sz * (d / 2 - .05)), (.045, h - .04, .045), leg)
    m.part(r, t, (0, .14, 0), (w - .1, .02, d - .1), leg)
    return t


def lockers(m, r, x, z, face, count=4, y=0):
    ux, uz = way(face)
    w = .42 * count
    t = m.made(r, "lockers", x + ux * .26, y, z + uz * .26, w, 1.9, .5, face)
    m.part(r, t, (0, .95, 0), (w, 1.9, .48), "gunmetal", .01, shadow=True)
    for i in range(count):
        px = -w / 2 + .21 + i * .42
        m.part(r, t, (px, .96, .245), (.39, 1.8, .015), "parts_plates")
        for k in range(3): m.part(r, t, (px, 1.68 - k * .05, .255), (.24, .014, .006), "parts_dark")
        m.part(r, t, (px + .13, 1.0, .26), (.025, .12, .02), "parts_steel")
        tx, tz = t.at(px, .256)
        m.text(r, "%02d" % (i + 1), tx, y + 1.45, tz, face, "stencil", .05, (.1, .1, .1))
    return t


def limb(m, r, p, face, mat="parts_steel", hand=True, roll=0):
    """An artificial forearm hanging from p."""
    x, y, z = p
    m.cyl(r, (x, y - .05, z), .045, .1, "parts_dark", sides=12)
    m.cyl(r, (x, y - .22, z), .04, .26, mat, r2=.052, sides=12)
    m.cyl(r, (x, y - .37, z), .03, .05, "parts_dark", sides=10)
    if hand:
        ux, uz = way(yaw(face) + 90)
        m.box(r, (x, y - .44, z), (.085, .1, .03), mat, face, bevel=.012)
        for i in range(4): m.box(r, (x + ux * (i - 1.5) * .022, y - .53, z + uz * (i - 1.5) * .022), (.016, .09, .016), "parts_dark" if i % 2 else mat, face)


def atm(m, r, x, z, face, y=0, words="CASH  24H"):
    ux, uz = way(face)
    t = m.made(r, "cash machine", x + ux * .32, y, z + uz * .32, .8, 2.0, .6, face)
    m.part(r, t, (0, 1.0, -.05), (.8, 2.0, .5), "parts_dark", .03, shadow=True)
    m.part(r, t, (0, .95, .2), (.7, .08, .2), "parts_steel", .01)
    m.part(r, t, (0, .5, .19), (.7, .8, .06), "parts_plates", .01)
    m.quad(r, (t.at(0, .215)[0], y + 1.32, t.at(0, .215)[1]), .46, .34, "holo_green", t.turn, -8)
    m.part(r, t, (0, 1.84, .2), (.76, .2, .04), "glow_acid")
    tx, tz = t.at(0, .225)
    m.text(r, words, tx, y + 1.84, tz, t.turn, "bold", .08, (.02, .06, .02))
    m.part(r, t, (.2, 1.01, .24), (.16, .012, .1), "gunmetal")
    return t


def bench(m, r, x, z, face, w=1.8, y=0, mat="leather"):
    t = m.made(r, "bench", x, y, z, w, .46, .5, face)
    m.part(r, t, (0, .4, 0), (w, .12, .5), mat, .03, shadow=True)
    for s in (-1, 1): m.part(r, t, (s * (w / 2 - .15), .17, 0), (.06, .34, .42), "parts_steel")
    return t


def desk(m, r, x, z, face, w=1.6, d=.75, y=0, top="panels", screen=True):
    """An office desk; someone sits behind it and looks toward `face`."""
    t = m.made(r, "desk", x, y, z, w, .76, d, face)
    m.part(r, t, (0, .74, 0), (w, .04, d), top, .008, shadow=True)
    for s in (-1, 1): m.part(r, t, (s * (w / 2 - .03), .36, 0), (.04, .72, d - .06), "parts_dark")
    m.part(r, t, (0, .5, d / 2 - .08), (w - .1, .4, .02), "parts_dark")
    if screen:
        m.part(r, t, (w * .22, 1.0, .06), (.56, .34, .025), "parts_dark", .008)
        sx, sz = t.at(w * .22, .046)
        m.quad(r, (sx, y + 1.0, sz), .52, .3, "holo_green", t.turn + 180)
        m.part(r, t, (w * .22, .79, .07), (.05, .1, .04), "parts_dark"); m.part(r, t, (w * .22, .765, -.16), (.42, .02, .14), "parts_plates")
    return t


def chair(m, r, x, z, face, y=0, mat="leather"):
    t = m.made(r, "chair", x, y, z, .5, .9, .5, face)
    m.part(r, t, (0, .45, 0), (.48, .08, .46), mat, .03, shadow=True); m.part(r, t, (0, .74, -.21), (.46, .46, .06), mat, .03, shadow=True)
    m.part(r, t, (0, .22, 0), (.06, .4, .06), "parts_steel"); m.part(r, t, (0, .03, 0), (.5, .04, .07), "parts_dark"); m.part(r, t, (0, .03, 0), (.07, .04, .5), "parts_dark")
    return t


def post(m, r, x, z, y=0):
    m.cyl(r, (x, y + .02, z), .15, .04, "parts_steel"); m.cyl(r, (x, y + .5, z), .025, 1.0, "parts_steel", sides=10); m._collide((x, y + .5, z), (.12, 1, .12))


def rope(m, r, a, b, y=0):
    m.cable(r, (a[0], y + .93, a[1]), (b[0], y + .93, b[1]), .16, .018, "book_red", 6)


def cash(m, r, x, y, z, turn=0, rows=2, cols=3, high=2):
    a = math.radians(turn)
    for i in range(cols):
        for j in range(rows):
            dx, dz = (i - (cols - 1) / 2) * .19, (j - (rows - 1) / 2) * .1
            h = .05 * (1 + (i * 3 + j * 5) % high)
            m.box(r, (x + dx * math.cos(a) + dz * math.sin(a), y + h / 2, z - dx * math.sin(a) + dz * math.cos(a)), (.17, h, .08), "cash", turn, shadow=False)


def boxes_wall(m, r, x, z, face, y, w, rows=6, skip=()):
    """Little steel doors on a wall. skip: (x from the middle, height) where real ones go."""
    ux, uz = way(face)
    t = Thing("", x, y, z, w, 2, .1, yaw(face))
    cols = int(w / .42)
    for i in range(cols):
        for j in range(rows):
            rx, up = (i - (cols - 1) / 2) * .42, .3 + j * .36
            if any(abs(rx - sx) < .5 and abs(up - sy) < .39 for sx, sy in skip): continue
            m.part(r, t, (rx, up, .012), (.4, .34, .024), "parts_steel" if (i * 7 + j * 3) % 5 else "parts_plates")
            m.part(r, t, (rx + .12, up, .028), (.035, .035, .012), "parts_dark")


def stocked(m, r, x, z, face, goods, y=0.0):
    """The worn metal rack against a wall, with things on its three open shelves: a list of (prop, scale) each."""
    t = m.back(r, "worn_metal_rack", x, z, face, y); t.open = True
    a = math.radians(yaw(face)); px, pz = x + .3 * math.sin(a), z + .3 * math.cos(a)
    for high, row in zip((.44, .92, 1.42), goods):
        for i, (name, size) in enumerate(row):
            k = (i - (len(row) - 1) / 2) * .8 / max(len(row), 1)
            m.prop(r, name, px + k * math.cos(a), pz - k * math.sin(a), face, y + high, size, solid=False)
    return t
