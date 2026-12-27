"""The bank's block: the avenue in front, an alley on each side, the yard behind."""
from street import *
from level import van
from pieces import bench


def outside(m):
    r = "Ground"
    street(m, r, -48, 48, 15.6, 31.6, 2.8)
    m.floor(r, -48, 12, 48, 15.6, 0, "concrete", .3); m.floor(r, -15, 10, -4, 12, 0, "concrete", .3); m.floor(r, 4, 10, 15.2, 12, 0, "concrete", .3)
    m.floor(r, -20.2, -25, -15, 12, 0, "wet_road", .3); m.floor(r, 15, -25, 20.2, 12, 0, "wet_road", .3)
    m.floor(r, -15, -25, 9.2, -10.9, 0, "wet_road", .3); m.floor(r, 14.4, -25, 15, -10.9, 0, "wet_road", .3); m.floor(r, 9.2, -25, 14.4, -15.6, 0, "wet_road", .3)
    a = math.degrees(math.atan2(1, 4.6)); L = math.hypot(4.6, 1)
    m.box(r, (11.8, -.6, -13.3), (5.2, .2, L + .1), "concrete_stained", solid=True, tilt=a)
    for x in (9.15, 14.45): m.box(r, (x, -.3, -13.3), (.2, 1.0, 4.6), "concrete", solid=True)
    # --- Neighbours ---
    r = "Neighbours"
    house(m, r, "apt_corner", -20.3, 2.0, "E"); house(m, r, "factory_low", -20.3, -16.6, "E"); house(m, r, "apt_brick", 20.3, 1.4, "W"); house(m, r, "apt_rough", 20.3, -17.5, "W")
    house(m, r, "apt_plaster", -39.5, 12.2, "S"); house(m, r, "apt_rough", 40, 12.2, "S")
    house(m, r, "factory", -7.5, -25, "S"); house(m, r, "apt_olive", 11.6, -25, "S")
    for kind, x in (("apt_rough", -33), ("factory_low", -14.6), ("apt_corner", 4.6), ("apt_plaster", 22.8), ("apt_brick", 41.5)): house(m, r, kind, x, 31.7, "N")
    m.box(r, (-22.0, 2, 12.0), (3.4, 4, .3), "brick_grey", solid=True); m.box(r, (24, 2, 12.0), (14, 4, .3), "brick_grey", solid=True); m.box(r, (-28, 2, 12.0), (8, 4, .3), "brick_grey", solid=True)
    # --- Shopfronts ---
    r = "Fronts"
    for x, w, words, c, look, aw, d in ((-37, 7, "CIVIC INSURANCE", GREEN, "shut", None, 1), (-28.6, 7.4, "UNION TOBACCO", AMBER, "shop", None, -1), (-19, 7, "GRAND HOTEL", RED, "shop", "red", 1), (-10.6, 7.6, "NIGHT PHARMACY", GREEN, "shop", None, -1),
                                       (-1.4, 6.6, "TAILOR", AMBER, "shop", "ochre", 1), (6.2, 7, "PAWN  THIS WAY", RED, "tagged", None, -1), (18.6, 6.6, "OPTIK", GREEN, "shop", None, 1), (26, 6.6, "TRAVEL", AMBER, "shut", None, -1), (35.6, 7, "ARCADE", RED, "shop", None, 1)):
        front(m, r, x, 31.68, "N", w, words, c, d, look, awning=aw, high=.42 if len(words) < 13 else .33, lit=abs(x) < 30)
    front(m, r, 20.28, 6.2, "W", 6.4, "TEA HOUSE", AMBER, 1); front(m, r, 20.28, -3.4, "W", 6.4, "LOCKSMITH", GREEN, -1, "shut"); front(m, r, -20.28, 6.6, "E", 7, "PRINT & COPY", GREEN, -1, "tagged")
    m.blade(r, "TEA", 20.2, 5.0, 2.4, "W", .6, AMBER); m.blade(r, "HOTEL", -22.9, 9.0, 31.6, "N", .7, RED); m.blade(r, "OPTIK", 15.4, 7.2, 31.6, "N", .6, GREEN)
    # --- The bank's own front ---
    r = "BankFront"
    m.text(r, "LAST NATIONAL BANK", 0, 9.1, 15.14, "S", "bank", .72, (1.9, 1.35, .6), True)
    for y in (8.42, 9.78): m.box(r, (0, y, 15.13), (13, .05, .04), "glow_amber", shadow=False)
    for x in (-3.8, 3.8): m.glare(r, (x, .3, 15.4), "N", WARM, 9, 11, 50); m.box(r, (x, .08, 15.35), (.5, .16, .3), "parts_dark"); m.box(r, (x, .17, 15.33), (.4, .02, .2), "glow_amber", shadow=False)
    for x in (-3.8, 0, 3.8): m.box(r, (x, 8.3, 13.6), (.5, .05, .5), "glow_amber", shadow=False)
    m.spot(r, (0, 8.2, 13.6), "S", -89, WARM, 14, 11, 55, True)
    m.box(r, (10.8, 3.4, 10.32), (7.4, .7, .3), "parts_dark", bevel=.02); m.text(r, "CASH MACHINES   24H", 10.8, 3.4, 10.49, "S", "bank", .36, (.8, 1.6, .5), True); m.glare(r, (12.4, 3.0, 10.6), "S", WARM, 6, 7)
    m.paper(r, "NO REPAYMENT, NO PEACE", -8.4, 1.6, 10.155, "S", .7, .3, "stencil", .045, (.6, .08, .04)); m.paper(r, "TENANTS OF BLOCK 9\nMEETING THURSDAY 19:00\nMARKET HALL", -7.5, 1.55, 10.155, "S", .5, .36, "type", .035)
    m.text(r, "GIVE IT BACK", -11.2, 1.25, 10.16, "S", "hand", .62, (.7, .1, .05), roll=3)
    m.text(r, "LAST NATIONAL BANK", -15.16, 3.3, 3.6, "W", "bank", .5, (.6, .55, .45)); m.sign(r, "STAFF AND DELIVERIES\nREAR OF BUILDING", -15.15, 1.9, 8.2, "W", .8, .3, "paper", "bank", .06)
    # --- The plaza ---
    r = "Plaza"
    for s in (-1, 1):
        for x in (9.4, 13.0):
            t = m.made(r, "planter", s * x, 0, 13.6, 2.2, .55, 1.0, "S"); t.open = True; m.part(r, t, (0, .27, 0), (2.2, .55, 1.0), "concrete", .03, shadow=True); m.part(r, t, (0, .53, 0), (2.0, .06, .8), "book_dark"); m.part(r, t, (0, .08, .51), (2.1, .03, .02), "glow_amber")
            for k in (-.6, .1, .7): m.prop(r, "potted_plant_04", s * x + k, 13.6, k * 90, .5, 2.0, solid=False)
        bench(m, r, s * 11.2, 12.9, "S", 1.0, mat="siding")
    for x, z, f in ((-24, 18.0, "S"), (-9, 18.0, "S"), (9, 18.0, "S"), (24, 18.0, "S"), (-15.5, 29.2, "N"), (0, 29.2, "N"), (15.5, 29.2, "N")): lamp(m, r, x, z, f, WHITE if z < 20 else AMBER)
    m.prop(r, "CoffeeCart_01", -17.6, 13.4, "S"); m.light(r, (-17.6, 1.9, 14.6), AMBER, 1.0, 4); m.prop(r, "fire_hydrant", 16.8, 17.6, 0); m.back(r, "utility_box_02", 26.5, 12.2, "S"); m.vending(r, -24.4, 12.16, "S", words="SOYLINE", glow="glow_acid", c=GREEN); m.vending(r, -25.5, 12.16, "S", words="H2O  0.60", glow="glow_amber", c=AMBER)
    car(m, r, "sedan_dark", -5.6, 19.5, "E"); car(m, r, "sedan", 13.5, 19.5, "E"); car(m, r, "van", -27, 19.6, "E"); car(m, r, "sedan_rust", 9.5, 27.8, "W"); car(m, r, "sedan_dark", -22, 27.8, "W")
    for x in (-13, 3.4, 21): drip(m, r, x, 18.75)
    roadblock(m, r, -39, 18.4, 28.8, "NO ENTRY"); roadblock(m, r, 39, 18.4, 28.8, "NO ENTRY")
    crowd(m, 39, 16.4, 30.8)
    for s in (-1, 1): lamp(m, r, s * 42.5, 18.0, "S", WHITE, energy=4.0); lamp(m, r, s * 34.5, 29.2, "N", AMBER)  # the far ends
    for x in (-39.6, 39.6): limit(m, x, 11, x, 32)
    limit(m, -40, 31.9, 40, 31.9); limit(m, -40, 11.9, -20.3, 11.9); limit(m, 20.3, 11.9, 40, 11.9)
    bridge(m, r, (-20, 11.6), (-20, 31.8), 8.4, 2.4, "CIVIC LINK   LEVEL 2")
    # --- Alleys ---
    r = "Alleys"
    lamp(m, r, -19.6, -5.4, "E", AMBER); lamp(m, r, 19.6, -9.6, "W", AMBER)
    t = m.made(r, "dumpster", -19.4, 0, -1.6, 2.2, 1.3, 1.2, "E"); m.part(r, t, (0, .7, 0), (2.2, 1.1, 1.2), "book_green", .03, shadow=True); m.part(r, t, (0, 1.29, 0), (2.26, .06, 1.26), "parts_dark", .02)
    for x, z, k in ((-19.7, .6, 20), (-19.3, 1.2, 100), (19.6, -7.2, 0)): m.prop(r, "trashbag", x, z, k)
    stall(m, r, 16.2, 6.4, "E", [("ceramic_vase_01", -.8, 0, .8, 0), ("tea_set_01", 0, 0, .6, 0), ("plastic_thermos", .8, 0, 1, 0)], "HOT TEA", "ochre")
    for z, y in ((8, 5), (2, 6), (-6, 5.4)): m.cable(r, (15.1, 3.8 if z > -11 else y, z), (20.2, y, z - .5), .5)
    for i, z in enumerate((9.2, 5.6, 1.4)): m.cable(r, (-15.1, 3.9, z), (-20.2, 5.2 + i * .4, z - 1), .4)
    m.back(r, "exterior_aircon_unit", 15.17, -7.4, "E", 2.5); m.back(r, "exterior_aircon_unit", -15.17, -9.4, "W", 2.6); m.back(r, "utility_box_01", 15.17, -1.4, "E")
    m.neon(r, "ATM", 15.16, 3.2, 8.6, "E", .4, GREEN)
    # --- The yard ---
    r = "Yard"
    van(m, r, -2.0, -18.6)
    lamp(m, r, -8.8, -11.6, "N", WHITE); lamp(m, r, 6.4, -24.2, "S", AMBER); m.light(r, (-12, 2.8, -11.9), AMBER, 1.5, 6); m.box(r, (-12, 2.6, -11.22), (.5, .12, .14), "glow_amber", shadow=False)
    lamp(m, r, 15.6, -16.4, "W", WHITE); m.light(r, (8.2, 3.0, -13.4), WARM, 1.6, 7)
    m.box(r, (11.8, 3.4, -11.24), (3, .1, .14), "glow_amber", shadow=False); m.glare(r, (11.8, 3.3, -11.4), "N", AMBER, 7, 9, -40)
    m.text(r, "DOCK 1   CASH TRANSPORT ONLY", 11.8, 3.78, -11.16, "N", "stencil", .24, (.8, .65, .35)); m.sign(r, "STAFF ENTRANCE\nSCAN BADGE", -13.3, 1.7, -11.16, "N", .5, .28, "paper", "bank", .05)
    m.prop(r, "old_military_crate", 4.6, -12.0, 0); m.prop(r, "old_military_crate", 4.7, -12.0, 4, .31, solid=False); m.prop(r, "propane_tank", 7.6, -11.5, 0); m.back(r, "utility_box_02", 2.4, -11.17, "N"); m.back(r, "exterior_aircon_unit", -6, -11.17, "N", 3.0)
    car(m, r, "sedan_rust", -13.6, -22.6, "E", 0); m.prop(r, "trashbag", 3.4, -24.3, 30); m.prop(r, "trashbag", 2.7, -24.4, 130)
    advert(m, r, -10, 9.4, -24.9, "S", 5.4, 3.9, "koro", None, AMBER)
    for a_, b_ in (((-14, 7.2, -11.1), (-19, 7.6, -25)), ((3, 7.4, -11.2), (1, 8, -25))): m.cable(r, a_, b_, .9)
    limit(m, -20.5, -25.1, 20.5, -25.1); limit(m, -20.4, -25, -20.4, -21.6); limit(m, -20.4, -7.6, -20.4, -11.4); limit(m, 20.4, -9.3, 20.4, -8.3)
    for x, z, w, f in ((-20.3, -23.6, 3, 0), (-20.3, -9.7, 4.4, 0), (20.3, -8.8, 2, 0)): m.box(r, (x, 1.6, z), (.3, 3.2, w), "brick_old", solid=True)
    m.box(r, (18.8, 1.3, -24.8), (2.6, 2.6, .1), "siding", solid=True)
    # --- Up to the terrace: iron stairs on the west side of the offices ---
    r = "Terrace"
    m.stairs(r, 16.6, -4.0, 0, U, "N", 1.1, 5.4, "gunmetal", rail=(1, -1)); m.floor(r, 15.0, -10.6, 17.2, -9.4, U, "gunmetal", .12); m.railing(r, (17.17, -9.4), (17.17, -10.6), U); m.railing(r, (17.2, -10.6), (15.2, -10.6), U)
    for z in (-9.5, -10.5): m.rod(r, (17.1, 0, z), (17.1, U - .1, z), .05, "gunmetal")
    for a_, b_ in (((15.05, -9.3), (15.05, 10)), ((15.05, 10.05), (6.2, 10.05)), ((15.05, -11.05), (9.1, -11.05))): m.railing(r, a_, b_, U)
    for a_, b_ in (((-15.05, 10), (-15.05, -11)), ((-6.2, 10.05), (-15.05, 10.05)), ((-15.05, -11.05), (-9.1, -11.05))): m.railing(r, a_, b_, U)
    m.prop(r, "outdoor_table_chair_set_01", 11.4, -6.4, 20, U); m.prop(r, "potted_plant_01", 9.7, -10.3, 0, U); m.light(r, (10.4, U + 2.3, -6), WARM, 1.2, 6)
    for x, z in ((12, 1), (12, 4), (-12, 2), (-12, 5.4)): m.prop(r, "exterior_aircon_unit", x, z, 90, U)
    m.pipe(r, [(-13.4, U, -3), (-13.4, U + .5, -3), (-13.4, U + .5, 7), (-13.4, U, 7)], .14)


U = 4.0
