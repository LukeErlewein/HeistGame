"""The Last National Bank: an eight-sided hall two floors high, with the vault under its floor.
Heights: hall 0, gallery and offices 4, dock -1, vault -4.4."""
from kit import *

U, B, T, TOP = 4.0, -4.4, 7.4, 8.8
HALL = [(-4, 12), (4, 12), (8, 8), (8, 0), (4, -4), (-4, -4), (-8, 0), (-8, 8)]
VAULT = [(-1.8, 7.6), (1.8, 7.6), (3.6, 5.8), (3.6, 2.2), (1.8, .4), (-1.8, .4), (-3.6, 2.2), (-3.6, 5.8)]
RING = [(-2.8, 10), (2.8, 10), (6, 6.8), (6, 1.2), (4, -.8), (-4, -.8), (-6, 1.2), (-6, 6.8)]


def door(at, w=1.1, h=2.24, **k): return dict(at=at, w=w, h=h, **k)
def window(at, w, y, h): return dict(at=at, w=w, y=y, h=h, kind="window")
def gap(at, w, h, y=0): return dict(at=at, w=w, h=h, y=y, kind="gap")


def loop(m, r, pts, y0, y1, mat, back, thick, holes, skirt=None):
    """Walls round an outline; the inside is on the left. holes: number of the side -> holes."""
    for i, p in enumerate(pts):
        if holes.get(i) == "none": continue
        m.wall(r, p, pts[(i + 1) % len(pts)], y0, y1, mat, back, thick, holes.get(i, ()), skirt)


def build(m):
    m.dado = "paint_bottle"
    IN, OUT, PL = "marble", "concrete", "plaster_plain"
    r = "Hall"
    # The floor is in pieces round the glass (3 x 3 m) that looks down into the vault
    m.shape(r, [(-8, 0), (-4, -4), (4, -4), (5.95, -2.05), (5.95, -1.5), (6.5, -1.5), (8, 0), (8, 2.5), (-8, 2.5)], 0, "floor_marble")
    m.floor(r, -8, 2.5, -1.5, 5.5, 0, "floor_marble"); m.floor(r, 1.5, 2.5, 8, 5.5, 0, "floor_marble")
    m.shape(r, [(-8, 5.5), (8, 5.5), (8, 8), (4, 12.1), (-4, 12.1), (-8, 8)], 0, "floor_marble")
    m.box(r, (0, -.05, 4), (3, .08, 3), "glass", solid=True, shadow=False, name="Oculus")
    for k in (-1.5, -.5, .5, 1.5):
        m.box(r, (k, -.03, 4), (.07, .1, 3.07), "parts_steel", shadow=False); m.box(r, (0, -.03, 4 + k), (3.07, .1, .07), "parts_steel", shadow=False)
    loop(m, r, HALL, 0, TOP, IN, PL, .3, {
        0: [door(4, 2.4, 2.7, kind="open"), window(1.3, 1.6, .7, 2.4), window(6.7, 1.6, .7, 2.4), window(4, 6.4, 4.6, 2.8)],
        1: [window(2.83, 2.2, 4.6, 2.8)], 7: [window(2.83, 2.2, 4.6, 2.8)],
        2: [door(5.4, 1.3, 2.4, kind="open"), window(4, 5.5, 5.0, 2.2)],
        4: [door(4, 1.6, 2.4), door(1.6, 1.1, y=U), door(6.4, 1.1, y=U), window(4, 2.6, U + .8, 1.7)],
        6: [gap(4, 6.0, 1.5, 1.08), window(4, 5.5, 5.0, 2.2)]}, "parts_dark")
    m.shape(r, [(-8.1, -.1), (-4.05, -4.15), (4.05, -4.15), (8.1, -.1), (8.1, 8.05), (4.05, 12.15), (-4.05, 12.15), (-8.1, 8.05)], TOP + .2, OUT)
    # The gallery with the offices, and a stair on each side
    r = "Gallery"
    m.shape(r, [(-7.85, .9), (-5.6, .9), (-3.4, -1.3), (3.4, -1.3), (5.6, .9), (7.85, .9), (7.85, 0), (4, -3.85), (-4, -3.85), (-7.85, 0)], U, "floor_marble", .25)
    for s in (1,): m.stairs(r, s * 6.7, 7.2, 0, U, "N", 1.8, 6.3, "marble", rail=(1 if s < 0 else -1,), edge="parts_steel")
    for a, b in (((-7.85, .9), (-5.6, .9)), ((-5.6, .9), (-3.4, -1.3)), ((-3.4, -1.3), (3.4, -1.3)), ((3.4, -1.3), (5.6, .9))): m.railing(r, a, b, U, 1.05, fill="glass")
    for x in (-3.4, 3.4): m.cyl(r, (x, U / 2 - .12, -1.45), .2, U - .25, "marble", solid=True)
    # --- Ground floor, back: corridor, security, servers, stairs, staff entrance ---
    r = "Back"
    m.floor(r, -15, -11, -3, -4, 0, "tiles"); m.floor(r, -3, -6.2, 9, -4, 0, "tiles"); m.floor(r, .1, -11, 9, -6.2, 0, "tiles")
    m.wall(r, (15, -11), (-15, -11), -1.2, T, OUT, PL, .3, [gap(3.2, 4.4, 3.6, .2), gap(27.0, 1.24, 2.26, 1.2), window(11.0, 1.4, 6.2, 1.4), window(18.5, 1.4, 6.2, 1.4)])
    m.wall(r, (-15, -11), (-15, 10), 0, U, OUT, PL, .3, [door(4.4, 1.1), window(12, 1.6, 1.4, 1.2)])
    m.wall(r, (-15, -6.2), (-10.1, -6.2), 0, U - .2, PL, None, .2, [door(2.2, 1.1)])
    m.wall(r, (-9, -6.2), (9, -6.2), 0, U - .2, PL, "panels", .2, [door(2.0, 1.1), gap(7.25, 2.7, 2.6), door(11.6, 1.1)])
    m.wall(r, (-9, -11), (-9, -4.1), 0, U - .2, PL, None, .2, [door(5.8, 1.1)])
    m.wall(r, (-3.1, -11), (-3.1, -6.2), B, U - .2, "concrete_stained", "panels", .2)
    m.wall(r, (.1, -6.2), (.1, -11), B, U - .2, "concrete_stained", "panels", .2)
    m.wall(r, (9, -4), (9, -11), -1.2, U - .2, PL, OUT, .2, [door(1.0, 1.1, y=1.2)])
    # Closets where the hall's corners leave a triangle
    m.wall(r, (8, -4), (4.1, -4), 0, U - .2, PL, None, .2, [door(.62, .9)])
    m.floor(r, 6.6, -3.55, 7.35, -2.65, 0, "tiles")
    m.wall(r, (6.6, -3.9), (6.6, -2.62), 0, U - .2, PL, None, .12, [gap(.8, .92, 1.12)]); m.wall(r, (6.65, -2.62), (5.3, -2.62), 0, U - .2, PL, None, .12)
    m.floor(r, 4.0, -4, 9, -3.55, 0, "tiles"); m.floor(r, 7.35, -3.55, 9, 0, 0, "tiles"); m.floor(r, 5.6, -2.65, 7.35, -1.4, 0, "tiles")
    m.wall(r, (-4.1, -4), (-15, -4), 0, U - .2, PL, None, .2, [door(8.9, 1.1)])
    # Stairs down to the vault, in two flights
    r = "VaultStairs"
    m.stairs(r, -2.25, -9.5, B / 2, 0, "S", 1.45, 3.3, "concrete", rail=(1,))
    m.stairs(r, -.75, -6.3, B, B / 2, "N", 1.45, 3.2, "concrete", rail=(-1,))
    m.floor(r, -3.0, -11, 0, -9.5, B / 2, "concrete")
    # --- West: cash office behind the counter ---
    r = "West"
    m.shape(r, [(-15, -4), (-4.1, -4), (-8, 0), (-8, 8), (-6, 10), (-15, 10)], 0, "tiles")
    m.wall(r, (-15, 10), (-5.9, 10), 0, U, PL, OUT, .3, [window(2.6, 1.8, 1.5, 1.4), window(6.2, 1.8, 1.5, 1.4)])
    m.wall(r, (-11.6, -4), (-11.6, 10), 0, U - .2, PL, None, .2, [door(1.4, 1.1), door(11.6, 1.1)])
    m.wall(r, (-15, 3.2), (-11.6, 3.2), 0, U - .2, PL, None, .2)
    # --- East: machines hall open to the street, and the consulting room ---
    r = "East"
    m.shape(r, [(9, -4), (15, -4), (15, 10), (6, 10), (8, 8), (8, 0), (9, -1)], 0, "floor_marble")
    m.wall(r, (6, 10), (15, 10), 0, U, PL, OUT, .3, [door(6.4, 1.6, 2.5, kind="open"), window(3.6, 2.6, .8, 2.0)])
    m.wall(r, (15, 10), (15, -11), 0, U, PL, OUT, .3, [window(3.4, 2.6, .9, 1.8), window(10.5, 1.6, 1.2, 1.2)])
    m.wall(r, (8, 3.6), (15, 3.6), 0, U - .2, PL, None, .2, [door(5.8, 1.1)])
    m.wall(r, (9, -4), (15, -4), -1.2, U - .2, PL, OUT, .2)
    m.wall(r, (9, .0), (9, -4), 0, U - .2, PL, None, .2); m.wall(r, (8, -.1), (9.1, -.1), 0, U - .2, PL, None, .2)
    # --- The dock, a meter lower, with the cash stairs in its floor ---
    r = "Dock"
    m.floor(r, 9, -11.1, 12.6, -4, -1, "concrete_stained"); m.floor(r, 12.6, -11.1, 14.9, -9.4, -1, "concrete_stained")
    m.stairs(r, 13.75, -4.6, B, -1, "N", 1.8, 4.8, "concrete")
    m.railing(r, (12.6, -9.4), (12.6, -4.1), -1, 1.05)
    m.stairs(r, 11.4, -5.0, -1, 0, "W", 1.3, 1.6, "gunmetal", rail=(1,)); m.floor(r, 9.0, -5.7, 9.82, -4.2, 0, "gunmetal", .12)
    m.wall(r, (12.7, -4.1), (12.7, -9.4), B, -1.2, "concrete_stained", None, .2); m.wall(r, (14.8, -9.5), (14.8, -4.1), B, -1.0, "concrete_stained", None, .24)
    m.wall(r, (14.9, -9.5), (12.6, -9.5), B, -1.2, "concrete_stained", None, .2)
    # --- Everything's roof ---
    r = "Tops"
    m.floor(r, -15.2, -11.2, -9.0, 10.2, U, OUT); m.shape(r, [(-9, -4), (-4.1, -4), (-8.1, 0), (-8.1, 8), (-6, 10.2), (-9, 10.2)], U, OUT)
    m.floor(r, 9.0, -11.2, 15.2, 10.2, U, OUT); m.shape(r, [(4.1, -4), (9, -4), (9, 10.2), (6, 10.2), (8.1, 8), (8.1, 0)], U, OUT)
    # Clean ceilings on the inside
    for q in ((-14.85, -10.85, -9, -4), (-9, -10.85, 8.9, -4.1), (9.1, -3.9, 14.85, 9.85), (-14.85, -4, -8.15, 9.85)): m.floor(r, *q, U - .2, PL, .02, solid=False)
    m.floor(r, 8.1, -.1, 9.1, 9.85, U - .2, PL, .02, solid=False); m.floor(r, -8.85, -10.85, 8.85, -4.15, T, PL, .02, solid=False)
    # --- Offices upstairs ---
    r = "Offices"
    m.floor(r, -9, -11.1, 9, -3.9, U, "panels"); m.ceiling(r, -9.2, -11.2, 9.2, -3.9, T + .2, OUT)
    m.wall(r, (-9, -11), (-9, -3.9), U, T, OUT, "plaster_rough", .3); m.wall(r, (9, -3.9), (9, -11), U, T, OUT, "plaster_rough", .3, [door(2.0, 1.1)])
    m.wall(r, (-9, -4), (-4.1, -4), U, T, "plaster_rough", OUT, .3); m.wall(r, (4.1, -4), (9, -4), U, T, "plaster_rough", OUT, .3)
    m.wall(r, (-.6, -11), (-.6, -4.1), U, T, "plaster_rough", None, .2, [door(1.3, 1.1)])
    # --- Below ---
    r = "Below"
    K = "concrete"
    m.floor(r, -15, -11.2, 15, 10.2, B, "concrete_stained", .3)
    H = -1.5
    loop(m, r, VAULT, B, H, "panels", "gunmetal", .3, {4: [gap(1.8, 1.62, 2.32)], 2: [gap(1.8, 1.9, 2.3)], 0: [gap(1.8, 1.6, 2.2)]})
    loop(m, r, RING, B, H, K, None, .24, {2: [gap(2.8, 2.0, 2.5)], 6: [door(2.8, 1.1, 2.3)], 4: [gap(4, 7.4, 2.9)]})
    m.wall(r, (4, -.8), (4, -6.2), B, H, K, None, .24); m.wall(r, (4, -6.2), (.1, -6.2), B, H, K, None, .24); m.wall(r, (-3.1, -6.2), (-4, -6.2), B, H, K, None, .24); m.wall(r, (-4, -6.2), (-4, -.8), B, H, K, None, .24)
    # Archive in the west
    m.wall(r, (-13.6, -1.6), (-13.6, 9.4), B, H, K, None, .24); m.wall(r, (-13.6, 9.4), (-6.1, 9.4), B, H, K, None, .24); m.wall(r, (-6.1, 9.4), (-6.1, 6.8), B, H, K, None, .24); m.wall(r, (-6.1, 1.2), (-6.1, -1.6), B, H, K, None, .24); m.wall(r, (-6.1, -1.6), (-13.6, -1.6), B, H, K, None, .24)
    # The way in from the dock
    m.wall(r, (6.1, 5.1), (14.8, 5.1), B, H, K, None, .24); m.wall(r, (14.8, 5.1), (14.8, -4.6), B, H, K, None, .24); m.wall(r, (12.7, -4.6), (12.7, 2.9), B, H, K, None, .24); m.wall(r, (12.7, 2.9), (6.1, 2.9), B, H, K, None, .24)
    # Ceilings: with a hole over the vault for the duct, and the glass
    m.ceiling(r, -13.7, -1.7, -6, 9.5, H + .1, K, .1); m.ceiling(r, 6, 2.8, 15, 5.2, H + .1, K, .1); m.ceiling(r, 12.6, -4.6, 15, 2.8, H + .1, K, .1)
    m.ceiling(r, -4.1, -6.3, 4.1, .55, H + .1, K, .1)
    m.ceiling(r, -6.1, .55, -1.5, 10.1, H + .1, K, .1); m.ceiling(r, 2.35, .55, 6.1, 10.1, H + .1, K, .1); m.ceiling(r, 1.5, 1.45, 2.35, 10.1, H + .1, K, .1)
    m.ceiling(r, -1.5, .55, 1.45, 2.4, H + .1, K, .1); m.ceiling(r, -1.5, 5.6, 1.5, 10.1, H + .1, K, .1)
    # Light well between the glass and the vault
    for a, b in (((-1.5, 2.45), (1.5, 2.45)), ((1.5, 2.45), (1.5, 5.55)), ((1.5, 5.55), (-1.5, 5.55)), ((-1.5, 5.55), (-1.5, 2.45))): m.wall(r, a, b, H, -.1, "parts_steel", None, .08)
    # The duct: a riser in the closet, then under the hall's floor to a hole above the vault
    r = "Duct"
    D = H + .12
    m.floor(r, 5.5, -3.6, 6.6, -2.6, D + .02, "parts_plates", .05)
    for a, b in (((5.5, -3.58), (6.6, -3.58)), ((6.58, -3.6), (6.58, -2.6)), ((6.6, -2.63), (5.5, -2.63))): m.wall(r, a, b, D, 0, "parts_plates", None, .06)
    m.duct(r, (2.4, -3.1), (5.5, -3.1), D, .96, 1.2); m.duct(r, (1.92, .55), (1.92, -2.6), D, .8, 1.2)
    m.box(r, (1.95, D - .02, -3.1), (.96, .04, .98), "parts_plates", solid=True); m.box(r, (1.95, D + 1.22, -3.1), (.96, .04, .98), "parts_plates", solid=True)
    m.wall(r, (1.46, -3.6), (1.46, -2.6), D, -.2, "parts_plates", None, .06); m.wall(r, (1.46, -3.6), (2.4, -3.6), D, -.2, "parts_plates", None, .06)
    for a, b in (((1.5, .55), (1.5, 1.45)), ((2.35, .55), (2.35, 1.45)), ((1.5, 1.45), (2.35, 1.45))): m.wall(r, a, b, H, -.2, "parts_plates", None, .06)
    # --- Outside of the front: columns, steps, the great sign ---
    r = "Portico"
    for x in (-5.2, -2.4, 2.4, 5.2):
        m.cyl(r, (x, 4.2, 14.2), .5, 8.4, "marble", solid=True, r2=.44, shadow=True); m.box(r, (x, .15, 14.2), (1.4, .3, 1.4), "concrete", solid=True); m.box(r, (x, 8.3, 14.2), (1.3, .25, 1.3), "concrete")
    m.box(r, (0, 9.1, 13.5), (13.2, 1.5, 3.2), "concrete", bevel=.04); m.box(r, (0, 10.0, 13.5), (13.8, .3, 3.6), "parts_dark")
    m.floor(r, -7, 11.9, 7, 15.6, 0, "floor_marble", .3)
