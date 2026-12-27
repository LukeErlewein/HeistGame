"""Ozmo's Pawn & Loan: walls, floors, stairs. See kit.py. Heights: street 0,
workshop -0.9, upstairs 3.2, roof 6.4, basement -3.6."""
from kit import *

U, R, W, B = 3.2, 6.4, -.9, -3.6
OUT = "brick_old"


def door(at, w=1.1, h=2.24, **k): return dict(at=at, w=w, h=h, **k)
def window(at, w, y, h): return dict(at=at, w=w, y=y, h=h, kind="window")
def gap(at, w, h, y=0): return dict(at=at, w=w, h=h, y=y, kind="gap")


def build(m):
    m.dado = "paint_umber"
    P = "plaster_olive"
    # --- The shop: a corner building with its corner cut off, open up to the roof ---
    r = "Shop"
    m.shape(r, [(-4, -1.5), (9, -1.5), (9, 4.2), (5.2, 8), (-4, 8)], 0, "tiles")
    m.wall(r, (-4.1, 8), (5.2, 8), 0, 6.9, P, OUT, .3, [window(2.6, 3.2, .75, 2.15), window(6.7, 3.2, .75, 2.15), window(2.6, 1.5, 4.0, 1.5), window(6.7, 1.5, 4.0, 1.5)])
    m.wall(r, (5.2, 8), (9, 4.2), 0, 6.9, P, OUT, .3, [door(2.69, 1.5, 2.3, kind="open"), window(2.69, 1.8, 3.9, 1.7)])
    m.wall(r, (9, 4.2), (9, -9.5), 0, 6.9, P, OUT, .3, [window(3.4, 1.6, .9, 1.7), window(8.6, 1.4, 4.2, 1.2)])
    m.wall(r, (-4.1, -9.5), (-4.1, 8), -.9, 6.9, P, "plaster_peeling", .3,
           [door(16.1, 1.2, 2.3, y=.9), door(6.0, 1.1, 2.24, y=4.1), gap(11.1, 1.2, .5, 7.5)], None)
    m.wall(r, (9, -1.5), (-3.95, -1.5), 0, U - .2, "plaster_rough", P, .2, [door(5.3, 1.1), window(10.2, 1.5, 1.05, 1.1)])
    m.shape(r, [(-4.2, -1.6), (9.1, -1.6), (9.1, 4.25), (5.25, 8.1), (-4.2, 8.1)], 6.6, "concrete")
    m.shape(r, [(-3.94, -1.4), (8.84, -1.4), (8.84, 4.1), (5.1, 7.84), (-3.94, 7.84)], 6.39, "wood_ceiling", .02, solid=False)
    # --- The gallery round the shop, and the stairs up to it ---
    r = "Gallery"
    m.floor(r, -3.95, -1.4, 8.85, .1, U, "worn_plates", .16)
    m.floor(r, -3.95, .1, -2.5, 7.85, U, "worn_plates", .16)
    m.stairs(r, 8.2, 4.0, 0, U, "N", 1.1, 3.95, "gunmetal", rail=(-1,))
    m.railing(r, (-2.5, .1), (7.6, .1), U)
    m.railing(r, (-2.5, .1), (-2.5, 7.85), U)
    for x in (-2.5, 1.2, 4.9): m.box(r, (x, U / 2 - .08, .05), (.1, U - .16, .1), "gunmetal", solid=True)
    for z in (4.0, 7.6): m.box(r, (-2.5, U / 2 - .08, z), (.1, U - .16, .1), "gunmetal", solid=True)
    # --- Behind the shop ---
    r = "Back"
    m.floor(r, -3, -9.5, 9, -1.6, 0, "tiles")
    m.wall(r, (9.0, -9.5), (-4.1, -9.5), 0, 6.9, OUT, P, .3, [gap(4.7, 1.24, 2.26), gap(12.55, .9, 1.16, 1.5), window(2.0, .8, 4.3, .9), window(10.6, 1.4, 4.1, 1.3)])
    m.wall(r, (3, -9.4), (3, -1.6), 0, U - .2, P, "plaster_plain", .2, [door(1.5, 1.1), door(6.4, 1.1)])        # store and office | hall
    m.wall(r, (4.5, -5.4), (4.5, -1.6), 0, U - .2, "tiles", P, .2, [door(1.7, 1.1)])                    # hall | clinic
    m.wall(r, (4.5, -5.4), (9, -5.4), 0, U - .2, P, "tiles", .2)                                       # stairs | clinic
    m.wall(r, (-3, -6.0), (3, -6.0), 0, U - .2, "plaster_rough", "plaster_plain", .2)                                        # store | office
    m.wall(r, (-3, -9.4), (-3, -1.6), 0, U - .2, P, "concrete_stained", .16, [gap(1.0, .9, 1.16), gap(7.0, .9, 1.16)])
    m.stairs(r, 8.7, -6.1, 0, U, "W", 1.2, 4.2, "worn_plates", rail=(-1,))
    # Upstairs slab, with holes for the stairs (x 4.5..8.8, z -6.75..-5.4)
    m.floor(r, -4.1, -9.5, 9, -6.75, U, "concrete_stained")
    m.floor(r, -4.1, -6.75, 4.5, -1.5, U, "concrete_stained")
    m.floor(r, 4.5, -5.4, 9, -1.5, U, "concrete_stained")
    m.floor(r, 8.8, -6.75, 9, -5.4, U, "concrete_stained")
    # --- Between two walls: a crawlspace full of pipes, with a hole down to the vault ---
    r = "Void"
    m.floor(r, -4.0, -9.4, -3.05, -5.1, 0, "concrete_stained")
    m.floor(r, -4.0, -4.1, -3.05, -1.6, 0, "concrete_stained")
    # --- Upstairs ---
    r = "Upper"
    Q = "plaster_plain"
    m.wall(r, (9, -1.5), (-3.95, -1.5), U, 6.4, Q, P, .2, [door(2.6, 1.1), door(9.4, 1.1), window(11.6, 1.3, .9, 1.2)])
    m.wall(r, (1.6, -9.4), (1.6, -5.2), U, 6.4, Q, None, .16, [door(3.3, 1.0)])                      # bedroom | landing
    m.wall(r, (-3.95, -5.2), (1.6, -5.2), U, 6.4, Q, None, .16, [door(4.4, 1.0)])                    # bedroom | living
    m.wall(r, (4.5, -9.4), (4.5, -6.9), U, 6.4, "tiles", Q, .16, [door(1.4, 1.0)])                    # landing | bath
    m.wall(r, (4.5, -6.9), (8.9, -6.9), U, 6.4, Q, "tiles", .16)                                     # bath | stairs
    m.wall(r, (3.4, -4.9), (3.4, -1.6), U, 6.4, Q, None, .16, [door(1.0, 1.0)])                       # living | study
    m.wall(r, (3.4, -5.3), (8.9, -5.3), U, 6.4, Q, None, .16, [door(.5, .9)])                         # stairs | study
    m.ceiling(r, -4.2, -9.6, 2.4, -1.5, 6.6, "concrete")
    m.ceiling(r, 3.7, -9.6, 9.1, -1.5, 6.6, "concrete")
    m.ceiling(r, 2.4, -9.6, 3.7, -8.9, 6.6, "concrete")
    m.ceiling(r, 2.4, -7.6, 3.7, -1.5, 6.6, "concrete")
    # --- The west wing: a sunken workshop with a slanted wall, and the break room ---
    r = "Workshop"
    G = "brick_grey"
    m.shape(r, [(-11.5, 1), (-4.1, 1), (-4.1, 8), (-13.5, 8)], W, "concrete")
    m.wall(r, (-13.5, 8), (-4.1, 8), W, 3.7, G, OUT, .3, [dict(at=4.3, w=3.2, h=2.9, y=.9, kind="open")])
    m.wall(r, (-11.5, .9), (-13.5, 8), W, 3.7, G, OUT, .3, [window(5.2, 1.3, 2.3, .9)])
    m.wall(r, (-4.1, 1), (-11.5, 1), W, 3.0, "plaster_rough", G, .2, [door(2.3, 1.1, 2.3, y=.9), door(6.7, 1.1, 2.24)])
    m.shape(r, [(-11.8, .8), (-3.95, .8), (-3.95, 8.15), (-13.75, 8.15)], U, "concrete_stained")
    # Ramp from the street, steps from the shop and from the break room
    m._collide((-9.2, W + .36, 6.4), (3.0, .2, 3.15), 180, -16.7)
    m.box(r, (-9.2, W + .36, 6.4), (3.0, .2, 3.15), "concrete_stained", 180, tilt=-16.7)
    m.stairs(r, -5.7, 6.75, W, 0, "E", 1.4, 1.3, "gunmetal", rail=(-1,))
    m.box(r, (-4.32, -.08, 6.75), (.2, .16, 1.4), "gunmetal", solid=True)
    m.stairs(r, -6.4, 2.4, W, 0, "N", 1.2, 1.3, "gunmetal", rail=(-1, 1))
    r = "Break"
    m.floor(r, -9.7, -5, -4.1, 1, 0, "tiles")
    m.floor(r, -11.5, -5, -9.7, -3.3, 0, "tiles")
    m.wall(r, (-4.1, -5), (-11.5, -5), 0, 3.7, OUT, "plaster_plain", .3, [door(2.6, 1.1), window(5.0, 1.2, 1.1, 1.0)])
    m.wall(r, (-11.5, -5), (-11.5, .9), 0, 3.7, OUT, "plaster_plain", .3, [window(1.2, .8, 1.5, .8)])
    m.wall(r, (-9.7, -3.2), (-9.7, .9), 0, 3.0, "brick_grey", "plaster_plain", .2)
    m.floor(r, -11.8, -5.15, -3.95, .85, U, "concrete_stained")
    # --- The basement ---
    r = "Basement"
    H = -1.12
    S = "concrete_stained"
    m.stairs(r, -10.6, -3.5, B, W, "S", 1.5, 3.9, "concrete", rail=(1,))
    m.box(r, (-10.6, (B + W) / 2, .7), (1.76, W - B, .62), S, solid=True)
    m.floor(r, -11.6, -9.8, 2.6, -.5, B, "concrete")
    m.wall(r, (-11.5, -5.2), (-11.5, .9), B, 0, "brick_grey", None, .24)
    m.wall(r, (-9.7, .9), (-9.7, -3.2), B, 0, "brick_grey", None, .24)
    m.wall(r, (-11.5, -5.2), (-10.6, -5.2), B, H, S, None, .2)
    m.wall(r, (-10.6, -5.2), (-4.4, -5.2), B, H, S, None, .2, [door(1.2, 1.1, 2.2)])                  # unsold store | passage
    m.wall(r, (-9.6, -3.3), (-6.3, -3.3), B, H, S, None, .2)
    m.wall(r, (-6.3, -3.3), (-6.3, -.5), B, H, S, None, .2)
    m.wall(r, (-6.3, -.5), (2.6, -.5), B, H, S, None, .24)
    m.wall(r, (2.6, -.5), (2.6, -9.8), B, H, S, None, .24)
    m.wall(r, (2.6, -9.8), (-4.3, -9.8), B, H, S, None, .24, [gap(3.1, 1.6, 2.2)])
    m.wall(r, (-4.3, -9.8), (-4.3, -3.1), B, H, S, "gunmetal", .24)
    m.wall(r, (-4.3, -3.1), (2.6, -3.1), B, H, "gunmetal", S, .3, [gap(3.4, 1.62, 2.32)])
    m.wall(r, (-4.4, -9.6), (-11.5, -9.6), B, H, S, None, .24)
    m.wall(r, (-11.5, -9.6), (-11.5, -5.2), B, H, S, None, .24)
    # Ceilings, with a hole under the crawlspace
    m.ceiling(r, -11.6, -9.8, -4.3, -3.3, H + .2, S)
    m.ceiling(r, -9.7, -3.3, -4.3, -.4, H + .2, S)
    m.ceiling(r, -3.0, -9.8, 2.7, -.4, H + .2, S)
    m.ceiling(r, -4.3, -9.8, -3.0, -5.1, H + .2, S)
    m.ceiling(r, -4.3, -4.1, -3.0, -.4, H + .2, S)
    for a, b in (((-4.02, -5.1), (-3.06, -5.1)), ((-4.02, -4.1), (-3.06, -4.1)), ((-4.02, -5.1), (-4.02, -4.1)), ((-3.06, -5.1), (-3.06, -4.1))):
        m.wall(r, a, b, H, 0, "gunmetal", None, .05)
    # --- The old storm drain behind the vault, and the shed over its stairs ---
    r = "Drain"
    K = "brick_old"
    m.floor(r, -9, -13.4, 9.8, -9.9, B, "concrete_stained")
    m.wall(r, (9.9, -13.4), (-9, -13.4), B, -.3, K, None, .3)
    m.wall(r, (-9, -13.4), (-9, -9.9), B, -.3, K, None, .3)
    m.wall(r, (-9, -10.04), (-4.3, -10.04), B, -.3, K, None, .3)
    m.wall(r, (-4.3, -10.07), (2.6, -10.07), B, -.3, K, None, .24, [gap(3.8, 1.6, 2.2)])
    m.wall(r, (2.6, -10.04), (4.6, -10.04), B, -.3, K, None, .3)
    m.wall(r, (4.6, -10.04), (4.6, -11.0), B, -.3, K, None, .3)
    m.wall(r, (4.6, -11.0), (9.9, -11.0), B, 0, K, None, .3)
    m.ceiling(r, -9.2, -13.5, 4.7, -9.9, -.3, K, .3)
    m.stairs(r, 5.0, -12.2, B, 0, "E", 2.0, 4.4, "concrete", rail=(1,))
    m.wall(r, (9.9, -11.0), (4.7, -11.0), 0, 2.6, "concrete", None, .24)
    m.wall(r, (4.7, -13.4), (9.9, -13.4), 0, 2.6, "concrete", None, .24)
    m.wall(r, (4.7, -11.0), (4.7, -13.4), -.4, 2.6, "concrete", None, .24)
    m.wall(r, (9.9, -13.4), (9.9, -11.0), 0, 2.6, "concrete", None, .24, [door(1.2, 1.1)])
    m.ceiling(r, 4.4, -13.7, 10.3, -10.7, 2.8, "worn_plates")
    m.floor(r, 9.4, -13.3, 10.1, -11.1, 0, "concrete")
    # --- Roofs you can stand on ---
    r = "Roofs"
    for a, b in (((-11.8, -5.1), (-7.8, -5.1)), ((-6.4, -5.1), (-4.3, -5.1)), ((-11.7, -5.1), (-11.7, .9)), ((-11.7, .9), (-13.65, 8)), ((-13.65, 8.05), (-4.3, 8.05))):
        m.box(r, ((a[0] + b[0]) / 2, 3.74, (a[1] + b[1]) / 2), (math.hypot(b[0] - a[0], b[1] - a[1]) + .3, .08, .4), "concrete", math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0])))
