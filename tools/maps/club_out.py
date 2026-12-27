"""Around The Flatline: a street of bars, the queue on the corner, the yard with the old hearse ramp."""
from street import *
from level import van
from club_shell import spoke, RW, K, ROOF, C


def outside(m):
    r = "Ground"
    street(m, r, -48, 48, 16.0, 32.0, 2.8)
    m.floor(r, -48, 12, -9, 16, 0, "concrete", .3); m.shape(r, [(-15, 6), (-9, 12), (-15, 12)], 0, "concrete", .3); m.shape(r, [(-9, 12), (-1.2, 12), (.36, 12.85), (.36, 16), (-9, 16)], 0, "concrete", .3)
    m.floor(r, .36, 12.85, 5.64, 16, 0, "concrete", .3); m.shape(r, [(5.64, 12.85), (10.21, 10.21), (11.2, 8.5), (17.6, 8.5), (17.6, 16), (5.64, 16)], 0, "concrete", .3); m.floor(r, 17.6, 12, 48, 16, 0, "concrete", .3)
    m.floor(r, -20.6, -27, -15, 12, 0, "wet_road", .3); m.floor(r, 17.6, -27, 22.2, 12, 0, "wet_road", .3); m.floor(r, 13.5, -16.1, 17.6, -9.2, 0, "wet_road", .3)
    m.floor(r, -15, -27, 17.6, -19, 0, "wet_road", .3); m.floor(r, -1.4, -19, 17.6, -15.9, 0, "wet_road", .3)
    # --- Neighbours ---
    r = "Neighbours"
    house(m, r, "factory_low", -20.7, 3.0, "E"); house(m, r, "apt_corner", -20.7, -16, "E"); house(m, r, "apt_rough", 22.3, 2.4, "W"); house(m, r, "factory", 22.3, -17, "W")
    house(m, r, "apt_brick", -39, 12.2, "S"); house(m, r, "apt_olive", 40, 12.2, "S"); house(m, r, "factory_low", -9, -27, "S"); house(m, r, "apt_plaster", 11, -27, "S")
    for kind, x in (("apt_corner", -34), ("apt_rough", -15.5), ("factory", 3.6), ("apt_brick", 22.6), ("apt_plaster", 41)): house(m, r, kind, x, 32.1, "N")
    for x0, x1 in ((-33, -20.6), (22.2, 34)): m.box(r, ((x0 + x1) / 2, 2, 12.0), (x1 - x0, 4, .3), "brick_grey", solid=True)
    # --- Fronts ---
    r = "Fronts"
    for x, w, words, c, look, aw, d in ((-37, 7, "24H NOODLES", AMBER, "shop", "red", 1), (-28.6, 7.4, "TATTOO", RED, "shop", None, -1), (-20, 7, "CHROME LIMBS", GREEN, "shop", None, 1), (-11.4, 7.6, "LAUNDRETTE", AMBER, "shop", None, -1),
                                       (-2.4, 6.8, "MASSAGE", RED, "tagged", None, 1), (5.6, 7, "KEBAB", GREEN, "shop", "green", -1), (14, 6.8, "HOSTEL", AMBER, "shop", None, 1), (22.4, 7, "BETTING", RED, "shut", None, -1), (32, 7, "RECORDS", GREEN, "shop", None, 1)):
        front(m, r, x, 32.08, "N", w, words, c, d, look, awning=aw, high=.42, lit=abs(x) < 30)
    front(m, r, -20.68, 7.0, "E", 6.6, "DUMPLINGS", AMBER, 1); front(m, r, 22.28, 7.0, "W", 7, "BIKE REPAIR", GREEN, -1, "tagged")
    m.blade(r, "TATTOO", -24.6, 6.2, 32.0, "N", .6, RED); m.blade(r, "HOTEL", 18.0, 9.4, 32.0, "N", .7, AMBER); m.blade(r, "KEBAB", 9.4, 6.0, 32.0, "N", .55, GREEN)
    # --- The club's own face: a heartbeat that runs flat, round the drum ---
    r = "ClubFront"
    path = [(-2.45, 0), (-1.6, 0), (-1.35, .35), (-1.1, 0), (-.85, 0), (-.65, -.35), (-.3, 1.5), (.05, -.7), (.3, 0), (.7, 0), (1.0, .4), (1.3, 0), (2.45, 0)]
    for side, pts in ((11, path), (0, [(-2.45, 0), (-1.2, 0), (-1.0, .2), (-.8, 0), (2.45, 0)]), (1, [(-2.45, 0), (2.45, 0)]), (2, [(-2.45, 0), (2.45, 0)])):
        ap = RW * K + .42
        for a, b in zip(pts, pts[1:]):
            q, w = spoke(side, ap, a[0] * 1.04), spoke(side, ap, b[0] * 1.04)
            m.rod(r, (q[0], 3.55 + a[1], q[1]), (w[0], 3.55 + b[1], w[1]), .045, "glow_red", sides=8)
        for s in (-1.8, 1.8): q, w = spoke(side, RW * K + .15, s), spoke(side, ap, s); m.rod(r, (q[0], 3.55, q[1]), (w[0], 3.55, w[1]), .02, "parts_dark")
    q = spoke(0, RW * K + .5, 0); m.neon(r, "THE FLATLINE", q[0], 6.05, q[1] - .1, "S", .95, RED)
    m.text(r, "CITY MORTUARY   1911", q[0], 2.5, spoke(0, RW * K + .165, 0)[1], "S", "bank", .2, (.42, .38, .3)); m.glare(r, (3, 5.6, 13.7), "S", RED, 10, 13)
    # The entrance on the corner
    s = math.sqrt(.5); cx, cz = -12.0, 9.0
    def out(along, d): return cx + along * s - d * s, cz + along * s + d * s
    x, z = out(0, .55); m.box(r, (x, 3.0, z), (3.4, .18, 1.1), "parts_dark", -45, shadow=True); m.box(r, (x, 2.9, z), (3.2, .02, .9), "glow_red", -45, shadow=False)
    x, z = out(0, 1.12); m.text(r, "THE FLATLINE", x, 3.32, z, -45, "neon", .36, (2.0, .4, .18), True); m.glare(r, (*[out(0, .9)[0]], 2.8, out(0, .9)[1]), -45, RED, 6, 8, -35)
    for a_ in (-1.35, 1.35): x, z = out(a_, .17)
    x, z = out(-2.3, .17); m.sign(r, "ENTRY 12.00\nTHU TO SUN FROM 22:00\nNO ENTRY WITHOUT ID", x, 1.75, z, -45, .7, .44, "parts_dark", "bold", .07, (.75, .7, .6))
    x, z = out(2.35, .17); m.paper(r, "NULL\nEVERY NIGHT\nSINCE 14 SEPTEMBER", x, 1.7, z, -45, .6, .84, "poster", .13, (.55, .06, .04))
    from pieces import post, rope
    for k in range(3): 
        a_, b_ = out(1.3, 1.6 + k * 1.5), out(1.3, 1.6 + (k + 1) * 1.5); post(m, r, *a_)
        if k < 2: rope(m, r, a_, b_)
    for x in (-6.8, -3.4): m.paper(r, "NULL", x, 1.6, 12.16, "S", .6, .84, "poster", .26, (.55, .06, .04)); m.paper(r, "MISSING\nNORBERT ULL, 24\nLAST SEEN AT WORK", x + .75, 1.45, 12.16, "S", .32, .42, "type", .03)
    m.text(r, "wake up", -5.1, 1.0, 12.16, "S", "hand", .4, (.6, .55, .45), roll=-4)
    # --- The street ---
    r = "Plaza"
    for x, z, f in ((-25, 18.4, "S"), (-8, 18.4, "S"), (12, 18.4, "S"), (27, 18.4, "S"), (-16, 29.6, "N"), (1, 29.6, "N"), (17, 29.6, "N")): lamp(m, r, x, z, f, AMBER)
    car(m, r, "sedan", -14.5, 19.9, "E"); car(m, r, "sedan_dark", 5.5, 19.9, "E"); car(m, r, "sedan_rust", 20.5, 19.9, "E"); car(m, r, "van", 11.5, 28.2, "W"); car(m, r, "sedan_dark", -27, 28.2, "W")
    stall(m, r, 14.4, 10.6, "S", [("tea_set_01", -.6, 0, .6, 0), ("plastic_thermos", .5, 0, 1, 0)], "HOT FOOD", "red"); m.prop(r, "outdoor_table_chair_set_01", 14.6, 13.6, 30)
    m.vending(r, -23.6, 12.16, "S", words="SOYLINE", glow="glow_acid", c=GREEN); m.back(r, "utility_box_02", -26, 12.2, "S"); m.prop(r, "fire_hydrant", -17.5, 18.0, 0); m.vending(r, 25.2, 12.16, "S", words="H2O  0.60", glow="glow_amber", c=AMBER)
    for x in (-19, -3, 16): drip(m, r, x, 19.15)
    roadblock(m, r, -39, 18.8, 29.2, "NO ENTRY"); roadblock(m, r, 39, 18.8, 29.2, "NO ENTRY")
    crowd(m, 39, 16.8, 31.2)
    for s in (-1, 1): lamp(m, r, s * 42.5, 18.4, "S", WHITE, energy=4.0); lamp(m, r, s * 34.5, 29.599999999999998, "N", AMBER)  # the far ends
    for x in (-39.6, 39.6): limit(m, x, 11, x, 32.6)
    limit(m, -40, 32.3, 40, 32.3); limit(m, -40, 11.9, -20.7, 11.9); limit(m, 22.3, 11.9, 40, 11.9)
    bridge(m, r, (26, 11.6), (26, 32.2), 8.6, 2.4, "TRANSIT   PLATFORM 3")
    # --- Alleys ---
    r = "Alleys"
    lamp(m, r, -20, -4.6, "E", AMBER); lamp(m, r, 21.6, -8.4, "W", AMBER)
    for x, z, k, y in ((-19.9, 1.2, 90, 0),): 
        t = m.made(r, "dumpster", x, 0, z, 2.2, 1.3, 1.2, "E"); m.part(r, t, (0, .7, 0), (2.2, 1.1, 1.2), "book_red", .03, shadow=True); m.part(r, t, (0, 1.29, 0), (2.26, .06, 1.26), "parts_dark", .02)
    for x, z, k in ((-20, -.8, 20), (-19.5, -1.4, 100), (21.5, -5.6, 0), (21.7, -4.9, 70)): m.prop(r, "trashbag", x, z, k)
    m.back(r, "exterior_aircon_unit", 17.77, 2.2, "E", 2.5); m.back(r, "exterior_aircon_unit", -15.17, -8.2, "W", 2.6); m.back(r, "utility_box_01", 17.77, -2.0, "E"); m.light(r, (-15.8, 2.8, -11.2), AMBER, 1.3, 5); m.box(r, (-15.22, 2.6, -11.4), (.5, .12, .14), "glow_amber", 90, shadow=False)
    for z in (7, 0, -6): m.cable(r, (17.7, 3.4, z), (22.2, 5.2, z - 1), .4); m.cable(r, (-15.1, 3.4, z - 4), (-20.6, 5.0, z - 3), .4)
    m.text(r, "STAGE DOOR", 17.77, 2.55, -8.1, "E", "stencil", .16, (.6, .55, .4)); m.light(r, (18.4, 2.9, -8.0), AMBER, 1.3, 5)
    # --- The yard with the hearse ramp ---
    r = "Yard"
    van(m, r, 5.0, -22.4)
    lamp(m, r, 1.6, -26.2, "S", AMBER); lamp(m, r, 12.2, -16.8, "N", WHITE); m.glare(r, (9.9, 3.2, -16.3), "N", AMBER, 6, 8, -40); m.box(r, (9.9, 2.72, -16.22), (1.6, .1, .14), "glow_amber", shadow=False)
    m.railing(r, (-1.35, -19.15), (-14.0, -19.15), 0, 1.0); m.railing(r, (-1.25, -16.3), (-1.25, -19.1), 0, 1.0)
    m.light(r, (-3.6, -1.4, -17.5), RED, 1.6, 6); m.box(r, (-3.6, C + 2.62, -16.22), (1.8, .06, .08), "glow_red", shadow=False); m.text(r, "RECEIVING", -3.6, C + 2.95, -16.17, "N", "stencil", .3, (.55, .5, .4)); m.text(r, "HEARSES ONLY\n4 KM/H", -9.6, 1.6, -16.165, "N", "stencil", .24, (.45, .4, .32))
    m.sign(r, "DELIVERIES 06:00 TO 14:00", 7.6, 1.7, -16.16, "N", .7, .2, "paper", "bold", .05); m.prop(r, "Barrel_01", 12.9, -17.6, 0)
    m.prop(r, "old_military_crate", 2.2, -17.3, 90); m.prop(r, "propane_tank", .4, -16.7, 0); car(m, r, "van", -8, -23.8, "E"); m.back(r, "utility_box_02", 4.8, -16.17, "N")
    for x, z, k in ((13.4, -26.1, 0), (14.2, -26.2, 80)): m.prop(r, "trashbag", x, z, k)
    advert(m, r, 9, 9.4, -26.9, "S", 5.4, 3.9, "halcyon", None, AMBER)
    limit(m, -20.9, -27.1, 22.4, -27.1); limit(m, -20.7, -27, -20.7, 12); limit(m, 22.3, -27, 22.3, 12)
    for x0, x1, z in ((-20.6, -17.0, -27.0), (0, 3, -27.0), (19, 22.2, -27)): m.box(r, ((x0 + x1) / 2, 1.6, z), (x1 - x0, 3.2, .3), "brick_old", solid=True)
    for x, z, w in ((-20.6, -6.0, 4.0), (22.2, -8.4, 4.0)): m.box(r, (x, 1.6, z), (.3, 3.2, w), "brick_old", solid=True)
    # --- Up to the roofs ---
    r = "Roofs"
    m.stairs(r, 15.0, -15.6, 0, ROOF, "S", 1.2, 5.2, "gunmetal", rail=(1, -1)); m.floor(r, 13.6, -10.4, 16.0, -9.3, ROOF, "gunmetal", .12)
    m.railing(r, (15.95, -10.4), (15.95, -9.4), ROOF)
    for a_, b_ in (((-15.05, 5.9), (-15.05, -16.05)), ((-15.05, -16.05), (13.4, -16.05)), ((17.65, -9.2), (17.65, 8.5)), ((17.6, 8.55), (11.4, 8.55)), ((13.55, -16.0), (13.55, -10.6)), ((-15.05, 6.1), (-9.1, 12.05)), ((-9, 12.1), (-1.2, 12.1))): m.railing(r, a_, b_, ROOF, .9)
    for x, z in ((-11, -12), (-8.6, -12), (8, -13)): m.prop(r, "exterior_aircon_unit", x, z, 0, ROOF)
    m.pipe(r, [(-3, ROOF, -13), (-3, ROOF + .5, -13), (5, ROOF + .5, -13), (5, ROOF, -13)], .16); m.prop(r, "plastic_monobloc_chair_01", -2.4, -9.4, 200, ROOF); m.prop(r, "plastic_monobloc_chair_01", -1.4, -9.0, 150, ROOF); m.prop(r, "wooden_crate_01", -1.9, -8.2, 10, ROOF, .8); m.light(r, (-1.9, ROOF + 2, -9), AMBER, 1.0, 5)
