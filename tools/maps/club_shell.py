"""The Flatline: a club in the old city mortuary. The dance floor is the bottom of a
twelve-sided dissecting theater, with tiers around it, a stage on its north side and cold rooms below.
Heights: street and balcony 0, tiers -1 and -2, dance floor -3, cold rooms -4.2, roofs 3.6."""
from kit import *
from bank_shell import door, window, gap, loop

F, C, H, ROOF, TOP = -3.0, -4.2, -1.5, 3.6, 6.6   # dance floor, cold rooms and their ceiling, roofs, theater ceiling
CX, CZ = 3.0, 3.0
R0, R1, R2, RW = 4.1, 5.8, 7.5, 10.2
K, TAN = math.cos(math.radians(15)), math.tan(math.radians(15))
VAULT = [(-8.0, -9.6), (-2.2, -9.6), (-1.0, -10.8), (-1.0, -14.6), (-2.2, -15.8), (-8.0, -15.8), (-9.4, -14.4), (-9.4, -11.0)]


def ring(r):
    """The twelve corners. Side 0 is south, 3 east, 6 north, 9 west."""
    return [(CX + r * math.sin(math.radians(a)), CZ + r * math.cos(math.radians(a))) for a in range(-15, 345, 30)]


def spoke(side, out, along):
    """A point `out` meters from the middle and `along` to its left, seen on that side."""
    a = math.radians(side * 30)
    return CX + out * math.sin(a) + along * math.cos(a), CZ + out * math.cos(a) - along * math.sin(a)


def tier(m, r, side, r1, r2, y, mat, thick, cut=0.0, cut_to=99.0):
    """One slab of a ring. cut: half width of the stairs that go through it, up to `cut_to` from the middle."""
    a1, a2 = r1 * K, r2 * K
    if not cut: m.shape(r, [spoke(side, a1, -a1 * TAN), spoke(side, a1, a1 * TAN), spoke(side, a2, a2 * TAN), spoke(side, a2, -a2 * TAN)][::-1], y, mat, thick); return
    e = min(a2, cut_to)
    for s in (-1, 1):
        pts = [spoke(side, a1, s * min(cut, a1 * TAN)), spoke(side, a1, s * a1 * TAN), spoke(side, e, s * e * TAN), spoke(side, e, s * cut)]
        if a1 * TAN - cut < .05: pts = pts[1:]
        m.shape(r, pts if s < 0 else pts[::-1], y, mat, thick)
    if e < a2: m.shape(r, [spoke(side, e, -e * TAN), spoke(side, e, e * TAN), spoke(side, a2, a2 * TAN), spoke(side, a2, -a2 * TAN)][::-1], y, mat, thick)


def build(m):
    m.dado = "paint_oxblood"
    T, OUT, IN, DARK = "tiles", "brick_grey", "tiles", "worn_plates"
    r = "Theater"
    m.shape(r, ring(R0 + .02), F, "tiles", .3)
    for side in range(12):
        stage = side in (5, 6, 7)
        cut = 1.02 if side in (3, 9) else 0
        tier(m, r, side, R0, R1, -2, "panels" if stage else "tiles", 1.2, cut)
        if stage: tier(m, r, side, R1, RW, 0, DARK, .11)
        else:
            tier(m, r, side, R1, R2, -1, "tiles", 2.2, cut); tier(m, r, side, R2, RW, 0, DARK, 3.2, cut, 8.28)
        # Light along each edge
        for rad, y in ((R0, -2), (R1, -1), (R2, 0)):
            if (side in (3, 9)) or (stage and rad != R0): continue
            a = rad * K - .012; x, z = spoke(side, a, 0)
            m.box(r, (x, y - .06, z), (2 * a * TAN - .02, .035, .02), "glow_red" if rad == R0 else "glow_amber", side * 30, shadow=False)
    for side, up in ((9, "W"), (3, "E")):
        x, z = spoke(side, R0 * K, 0); m.stairs(r, x, z, F, 0, up, 2.0, 4.32, "tiles", rail=(1, -1), edge="glow_amber")
    # Walls of the drum
    loop(m, r, ring(RW), 0, TOP, "plaster_peeling", OUT, .3, {
        0: [window(2.64, 4.2, 1.0, 1.9)], 1: [window(2.64, 3.2, 4.3, 1.4)], 11: [window(2.64, 3.2, 4.3, 1.4)],
        3: [gap(2.64, 4.4, 2.8)], 9: [gap(2.64, 3.4, 2.7)],
        6: [door(2.64, 1.6, 2.4), gap(4.0, 1.3, 2.1, ROOF)], 5: [window(2.64, 2.6, 4.3, 1.4)], 7: [window(2.64, 2.6, 4.3, 1.4)]}, "parts_dark")
    m.shape(r, ring(RW + .12), TOP + .25, "concrete", .25)
    loop(m, r, ring(RW), C, -.4, "concrete_stained", None, .3, {**{i: "none" for i in (0, 1, 2, 3, 4, 8, 9, 10, 11)}, 6: [gap(1.4, 1.9, 2.5)]})
    # The picture wall behind the stage, and the way down behind it
    pts = ring(R1)
    for side in (5, 6, 7):
        a, b = pts[side], pts[(side + 1) % 12]
        m.wall(r, a, b, C, -.1, "parts_plates", "concrete_stained", .16, [door(2.3, .95, 1.89, y=2.2, kind="open")] if side == 6 else [])
    r = "Behind"
    m.shape(r, [pts[5], pts[6], pts[7], pts[8], ring(RW)[8], ring(RW)[7], ring(RW)[6], ring(RW)[5]], C, "concrete_stained", .3)
    for side in (4, 8):   # the ends of the crescent
        q, w = ring(R1)[5 if side == 4 else 8], ring(RW)[5 if side == 4 else 8]
        m.wall(r, *((q, w) if side == 8 else (w, q)), C, -.24, "concrete_stained", None, .12)
    m.floor(r, 1.3, -4.0, 2.75, -2.68, -2, "gunmetal", .12)
    m.stairs(r, 5.95, -3.35, C, -2, "W", 1.2, 3.2, "gunmetal", rail=(1,))
    m.railing(r, (1.32, -2.75), (1.32, -4.0), -2, 1.0); m.railing(r, (1.32, -3.98), (2.75, -3.98), -2, 1.0)
    # The lighting catwalk, from the roof window over the whole hall
    r = "Catwalk"
    m.floor(r, 1.15, -6.9, 2.15, 12.6, ROOF, "gunmetal", .08)
    for x in (1.17, 2.13): m.railing(r, (x, -6.8), (x, 12.6), ROOF, 1.0)
    for z in (-3.5, 1, 5.5, 10):
        for x in (1.17, 2.13): m.rod(r, (x, ROOF, z), (x, TOP, z), .02, "parts_steel")
    # ================= Ground floor =================
    P = "plaster_plain"
    r = "Foyer"
    m.shape(r, [(-15, .5), (-6.8, .5), (-6.8, 5.7), (-4.21, 10.25), (-1.0, 12), (-9, 12), (-15, 6)], 0, T)
    m.wall(r, (-15, -16), (-15, 6), 0, ROOF, IN, OUT, .3, [door(4.6, 1.1), window(14.5, 1.6, 2.3, .7), window(20.6, 1.0, .8, 1.8)])
    m.wall(r, (-15, 6), (-9, 12), 0, ROOF + 1.2, IN, OUT, .3, [door(4.24, 1.9, 2.6, kind="open")])
    m.wall(r, (-9, 12), (-1.1, 12), 0, ROOF, IN, OUT, .3, [window(2.8, 2.4, 2.2, .8)])
    m.wall(r, (-6.85, .5), (-15, .5), 0, ROOF - .2, IN, IN, .2, [door(1.5, 1.0), door(5.4, 1.2, 2.3, kind="open")])
    m.wall(r, (-8.2, 12), (-8.2, 8.3), 0, ROOF - .2, IN, "panels", .2, [gap(1.95, 2.6, 1.3, 1.06)]); m.wall(r, (-8.3, 8.3), (-5.35, 8.3), 0, ROOF - .2, IN, "panels", .2, [door(1.9, 1.1)])
    r = "Toilets"
    m.floor(r, -15, -6.9, -9.3, .5, 0, T); m.wall(r, (-9.4, -6.9), (-9.4, .5), 0, ROOF - .2, IN, P, .2)
    m.wall(r, (-9.4, -6.9), (-15, -6.9), 0, ROOF - .2, P, IN, .2)
    for z in (-6.8, -5.5, -4.2, -2.9): m.wall(r, (-15, z + 1.3), (-13.4, z + 1.3), .15, 2.1, "parts_plates", None, .05); m.wall(r, (-13.4, z + 1.28), (-13.4, z + .85), .15, 2.1, "parts_plates", None, .05)
    r = "Closet"
    m.shape(r, [(-9.4, -5.45), (-5.0, -5.45), (-4.3, -4.2), (-6.9, .3), (-6.9, .5), (-9.4, .5)], 0, "concrete"); m.shape(r, [(-7.35, -6.95), (.4, -6.95), (.4, -6.8), (-4.25, -4.2), (-5.0, -5.4), (-7.35, -5.4)], 0, "concrete")
    m.wall(r, (-1, -6.9), (-9.4, -6.9), 0, ROOF - .2, P, P, .2, [door(3.2, 1.1)])
    m.wall(r, (-7.35, -6.9), (-7.35, -5.45), 0, ROOF - .2, P, None, .12, [gap(.72, .92, 1.12)]); m.wall(r, (-7.35, -5.45), (-9.4, -5.45), 0, ROOF - .2, P, None, .12)
    r = "Staff"
    m.floor(r, -15, -9.2, 17.6, -6.9, 0, "concrete"); m.shape(r, [(5.6, -6.95), (17.6, -6.95), (17.6, -4), (10.0, -4), (10.1, -4.2)], 0, "concrete")
    m.floor(r, -13.0, -16, 13.5, -9.2, 0, "concrete"); m.floor(r, -15, -16, -13.0, -15.3, 0, "concrete"); 
    m.wall(r, (13.5, -16), (-15, -16), C, ROOF, P, OUT, .3, [gap(17.1, 1.9, 2.3), gap(3.6, 1.24, 2.26, 4.2), window(10.5, 1.8, 5.6, 1.3)])
    m.wall(r, (17.6, 8.5), (17.6, -9.2), 0, ROOF, P, OUT, .3, [door(16.6, 1.1), window(4.0, 3.0, 2.2, .8)])
    m.wall(r, (17.6, -9.2), (13.5, -9.2), 0, ROOF, P, OUT, .3); m.wall(r, (13.5, -9.2), (13.5, -16), 0, ROOF, P, OUT, .3)
    m.wall(r, (-13, -9.2), (13.5, -9.2), 0, ROOF - .2, P, "panels", .2, [door(2.0, 1.1), door(6.6, 1.1), door(15.4, 1.1), gap(22.6, 2.4, 2.6)])
    for x in (-8.6, -2.2, 6.4): m.wall(r, (x, -9.2), (x, -16), 0, ROOF - .2, P, P, .2)
    m.wall(r, (-12.95, -9.2), (-12.95, -15.1), C, 1.0, "concrete_stained", P, .14)
    r = "BarRoom"
    m.shape(r, [(12.8, -4), (17.6, -4), (17.6, 8.5), (11.2, 8.5), (12.8, 5.7)], 0, T)
    m.wall(r, (11.1, 8.5), (17.6, 8.5), 0, ROOF, IN, OUT, .3); m.wall(r, (10.25, -4), (17.6, -4), 0, ROOF - .2, P, P, .2, [door(5.6, 1.1)]) ; m.wall(r, (12.9, -.2), (17.6, -.2), 0, ROOF - .2, P, IN, .2, [door(3.9, 1.0)]); m.wall(r, (12.9, -.1), (12.9, -4), 0, ROOF - .2, P, None, .2)
    # ================= Roofs =================
    r = "Tops"
    m.floor(r, -15.2, -16.2, 13.7, -6.8, ROOF, "concrete"); m.floor(r, 13.7, -9.4, 17.8, -6.8, ROOF, "concrete")
    m.shape(r, [(-15.2, -6.8), (.3, -6.8), (-4.3, -4.2), (-6.95, .36), (-6.95, 5.64), (-4.3, 10.2), (-1.0, 12.2), (-9.1, 12.2), (-15.2, 6.1)], ROOF, "concrete")
    m.shape(r, [(5.7, -6.8), (17.8, -6.8), (17.8, 8.7), (11.1, 8.7), (12.95, 5.64), (12.95, .36), (10.3, -4.2)], ROOF, "concrete")
    m.floor(r, -14.85, -15.85, 13.35, -6.95, ROOF - .2, P, .02, solid=False); m.floor(r, 13.35, -9.05, 17.45, -4.1, ROOF - .2, P, .02, solid=False); m.floor(r, 12.95, -4.1, 17.45, 8.35, ROOF - .2, P, .02, solid=False); m.floor(r, -14.85, -6.95, -7.0, 5.9, ROOF - .2, P, .02, solid=False)
    # ================= The cold rooms =================
    r = "Cold"
    S = "concrete_stained"
    m.floor(r, -15, -16.2, 13.6, -6.9, C, "tiles", .3)
    loop(m, r, [(-8.0, -9.6), (-2.2, -9.6), (-1.0, -10.8), (-1.0, -14.6), (-2.2, -15.85), (-8.0, -15.85), (-9.4, -14.4), (-9.4, -11.0)], C, H, "parts_plates", S, .28, {2: [gap(1.9, 1.62, 2.32)], 4: "none", 6: [gap(1.7, 1.6, 2.2)]})
    m.wall(r, (13.4, -9.3), (3.4, -9.3), C, H, "tiles", "tiles", .2, [door(1.6, 1.1), door(7.6, 1.1)]); m.wall(r, (3.4, -9.3), (-1.0, -9.3), C, H, "tiles", "tiles", .2, [gap(2.2, 1.8, 2.4)]); m.wall(r, (-1.0, -9.3), (-1.0, -10.8), C, H, S, None, .2)
    m.wall(r, (-2.1, -9.45), (-1.0, -9.35), C, H, "tiles", None, .1)
    m.wall(r, (3.4, -9.3), (3.4, -16), C, H, "tiles", "tiles", .2); m.wall(r, (8.8, -9.3), (8.8, -16), C, H, "tiles", S, .2); m.wall(r, (13.4, -6.9), (13.4, -16), C, H, S, None, .2)
    m.wall(r, (.3, -6.95), (-15, -6.95), C, H, "tiles", None, .2); m.wall(r, (13.4, -6.95), (5.6, -6.95), C, H, "tiles", None, .2)
    m.wall(r, (-14.95, -16), (-14.95, -6.9), C, 0, S, None, .2)
    m.wall(r, (-11.0, -9.0), (-11.0, -14.6), C, H, S, S, .2); m.wall(r, (-9.4, -9.0), (-11.0, -9.0), C, H, S, S, .2); m.wall(r, (-8.0, -9.5), (-9.4, -9.05), C, H, "tiles", None, .1)
    m.stairs(r, -13.98, -15.1 + .2, C, 0, "S", 1.7, 5.6, "concrete", rail=())
    for q in ((-13, -9.4, .5, -6.9), (.5, -16, 13.4, -6.9), (-1.0, -16, .5, -9.4), (-13, -16, -9.4, -9.4), (-9.4, -16, -8.05, -9.4), (-7.15, -16, -1, -9.4), (-8.05, -16, -7.15, -12.4), (-8.05, -11.4, -7.15, -9.4)): m.ceiling(r, *q, H + .1, "concrete", .1)
    m.floor(r, -15, -9.4, -13, -6.9, -.24, "concrete", .06)
    # The duct: down in the closet, under the staff corridor, to a hole above the cold store
    r = "Duct"
    D = H + .12
    m.floor(r, -8.1, -6.9, -7.1, -5.45, D + .02, "parts_plates", .05); m.floor(r, -9.4, -6.9, -8.1, -5.45, D + .02, "parts_plates", .05)
    for a, b in (((-9.4, -5.45), (-7.35, -5.45)), ((-7.35, -5.45), (-7.35, -6.9)), ((-9.4, -6.9), (-9.4, -5.45)), ((-8.1, -6.9), (-9.4, -6.9))): m.wall(r, b, a, D, 0, "parts_plates", None, .06)
    m.duct(r, (-7.6, -11.4), (-7.6, -6.9), D, .9, 1.2)
    for a, b in (((-8.07, -11.4), (-8.07, -12.4)), ((-8.07, -12.4), (-7.13, -12.4)), ((-7.13, -12.4), (-7.13, -11.4))): m.wall(r, a, b, H, -.2, "parts_plates", None, .06)
    # ================= The old hearse ramp in the yard =================
    r = "Ramp"
    L = math.hypot(9.4, 4.2); a = math.degrees(math.atan2(4.2, 9.4))
    m.box(r, (-9.7, C / 2 - .1, -17.6), (L + .1, .2, 2.7), "wet_road", solid=True, roll=-a)
    m.floor(r, -5.05, -19.0, -1.4, -16.1, C, "concrete_stained", .3)
    m.wall(r, (-1.4, -19.0), (-14.4, -19.0), C, 0, "brick_old", None, .3); m.wall(r, (-1.4, -16.1), (-1.4, -19.1), C, 0, "brick_old", None, .3)
