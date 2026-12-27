"""The block Ozmo's stands on: the street in front, the market lane beside it, the yard behind."""
from street import *


def outside(m):
    r = "Ground"
    street(m, r, -48, 48, 8.1, 24, 3.0)
    m.shape(r, [(5.2, 8.12), (9.12, 4.2), (9.12, 8.12)], 0, "concrete_stained", .3)
    m.floor(r, 9.12, -10.6, 15.2, 8.12, 0, "tiles", .3)                 # market lane
    m.floor(r, 10.05, -24.2, 15.2, -10.6, 0, "wet_road", .3)
    m.floor(r, -18.2, -24.2, 10.05, -13.5, 0, "wet_road", .3)           # yard
    m.floor(r, -18.2, -13.5, 4.6, -9.6, 0, "wet_road", .28)
    m.floor(r, 4.6, -11.0, 10.05, -9.6, 0, "wet_road", .3)
    m.floor(r, -18.2, -9.6, -4.2, -5.1, 0, "concrete_stained", .3)
    m.floor(r, -14.2, -5.1, -11.6, 8.1, 0, "concrete_stained", .3)
    # --- Neighbours ---
    r = "Neighbours"
    house(m, r, "apt_olive", -21.0, 8.0, "S")
    house(m, r, "factory", -40, 8.0, "S")
    house(m, r, "apt_rough", -18.1, -13.4, "E")
    house(m, r, "apt_brick", -9.5, -24.0, "S")
    house(m, r, "factory_low", 9.6, -24.4, "S")
    house(m, r, "apt_plaster", 15.1, 0.1, "W")
    house(m, r, "apt_corner", 15.4, -18.0, "W")
    house(m, r, "factory", 38.5, 8.0, "S")
    for kind, x in (("apt_corner", -32), ("apt_brick", -11.2), ("apt_plaster", 7.6), ("apt_rough", 24.9), ("factory", 46)):
        house(m, r, kind, x, 24.1, "N")
    # The gap between the workshop and its neighbour
    m.box(r, (-14.0, 1.3, 7.7), (.9, 2.6, .12), "gunmetal", solid=True)
    limit(m, -14.4, 7.9, -13.6, 7.9)
    # --- Shopfronts on the street ---
    r = "Fronts"
    front(m, r, -17.6, 8.02, "S", 6.4, "NOODLE BAR", RED, -1, awning="red")
    front(m, r, -24.2, 8.02, "S", 6.4, "24H LAUNDRY", GREEN, 1)
    front(m, r, -33.5, 8.02, "S", 7, "TYRES & PARTS", AMBER, 1, "tagged")
    front(m, r, 31.5, 8.02, "S", 7, "CITY COURIER", AMBER, -1, "shut")
    for x, w, words, c, look, aw, d in ((-36.5, 6.6, "KANE DENTAL", GREEN, "shut", None, 1), (-29, 7.2, "MARKET HALL 9", AMBER, "shop", "ochre", -1), (-17, 6.4, "HOTEL ARGON", RED, "shop", None, 1),
                                 (-9.8, 7, "PHARMACY", GREEN, "shop", "green", -1), (-3.2, 5.4, "KEYS CUT", AMBER, "tagged", None, 1), (4.4, 7.4, "SYNTH KITCHEN", RED, "shop", "red", 1), (11.8, 6.4, "TELEMED", GREEN, "shop", None, -1),
                                 (21, 7.4, "BATTERY EXCHANGE", AMBER, "shop", None, 1), (29.4, 6.8, "LOTTERY", RED, "shut", None, -1)):
        front(m, r, x, 24.08, "N", w, words, c, d, look, awning=aw, high=.42 if len(words) < 14 else .34, lit=(x in (-17, -9.8, 4.4, 21, -29)))
    # In the lane
    front(m, r, 15.08, 4.6, "W", 5.6, "MA'S DUMPLINGS", RED, 1, high=.34, awning="red")
    front(m, r, 15.08, -1.6, "W", 5.8, "OPTICS", GREEN, -1)
    front(m, r, 15.38, -11.8, "W", 5.4, "STORAGE", AMBER, 1, "tagged")
    # --- Ozmo's own front ---
    r = "OzmoFront"
    x, z = along(7.206, 6.206, 45, 0)
    m.box(r, (along(x, z, 45, 0, .22)[0], 3.05, along(x, z, 45, 0, .22)[1]), (4.6, .95, .34), "parts_dark", 45, bevel=.03, shadow=True)
    tx, tz = along(x, z, 45, 0, .41)
    m.text(r, "OZMO", tx, 3.05, tz, 45, "poster", .62, (1.9, 1.05, .4), True)
    for s in (-1, 1): m.box(r, (along(x, z, 45, 0, .4)[0], 3.05 + s * .43, along(x, z, 45, 0, .4)[1]), (4.4, .03, .03), "glow_amber", 45, shadow=False)
    lx, lz = along(x, z, 45, 0, 1.6)
    m.light(r, (lx, 2.7, lz), AMBER, 2.4, 7, True)
    m.box(r, (1.2, 3.18, 8.36), (7.4, .62, .1), "parts_dark", bevel=.02)
    m.text(r, "PAWN & LOAN   ELECTRONICS   IMPLANTS", 1.2, 3.18, 8.42, "S", "bold", .27, (1.5, .95, .45), True)
    m.box(r, (9.36, 3.18, -.4), (.1, .62, 7.6), "parts_dark", bevel=.02)
    m.text(r, "WE BUY GOLD & CHROME", 9.42, 3.18, -.4, "E", "bold", .3, (1.5, .95, .45), True)
    m.blade(r, "PAWN", 9.15, 5.3, 2.3, "E", .6, RED)
    for wx in (-1.5, 2.6):
        for i in range(7): m.rod(r, (wx - 1.5 + i * .5, .78, 8.24), (wx - 1.5 + i * .5, 2.88, 8.24), .014, "parts_dark")
    m.paper(r, "OPEN 24 HOURS", -3.4, 1.5, 8.155, "S", .34, .14, "bold", .035)
    m.paper(r, "OSMAN OZMO, LICENSED PAWNBROKER\nLOANS FROM 15% MONTHLY", .55, 1.6, 8.155, "S", .5, .18, "type", .022)
    # The workshop's roller shutter, left half open
    m.box(r, (-9.2, 2.12, 8.0), (3.2, 1.75, .06), "siding")
    m._collide((-9.2, 2.12, 8.0), (3.2, 1.75, .1))
    m.box(r, (-9.2, 1.24, 8.0), (3.2, .07, .1), "parts_steel")
    m.box(r, (-9.2, 3.2, 8.28), (3.6, .5, .26), "parts_dark", bevel=.02)
    m.text(r, "REPAIRS", -9.2, 3.2, 8.42, "S", "stencil", .3, (1.3, .85, .4), True)
    for sx in (-1, 1): m.box(r, (-9.2 + sx * 1.72, .5, 8.3), (.12, 1.0, .12), "parts_plates", solid=True)
    m.text(r, "KEEP CLEAR", -9.2, .012, 9.2, "S", "stencil", .4, (.75, .55, .2), tilt=-90)
    # --- On the pavement ---
    r = "Pavement"
    m.vending(r, -6.0, 8.17, "S", words="KOLD NOODLE", glow="glow_red", c=RED)
    m.vending(r, -5.0, 8.17, "S", words="H2O  0.40", glow="glow_acid", c=GREEN)
    m.prop(r, "fire_hydrant", 3.6, 10.5, "S")
    m.prop(r, "CoffeeCart_01", 11.6, 9.3, "S")
    m.light(r, (11.6, 2.0, 10.3), AMBER, 1.0, 4)
    m.prop(r, "outdoor_table_chair_set_01", -17.3, 9.6, 90)
    m.prop(r, "outdoor_table_chair_set_01", -20.0, 9.6, 90)
    m.back(r, "utility_box_02", -13.0, 8.2, "S")
    for x, z, f in ((-26, 10.7, "S"), (-3.4, 10.7, "S"), (17.5, 10.7, "S"), (-14, 21.4, "N"), (14.5, 21.4, "N"), (30, 21.4, "N")): lamp(m, r, x, z, f, lit=True)
    for x in (-22.5, -1.0, 20): drip(m, r, x, 12.2)
    # Bus stop across the street
    t = m.made(r, "bus shelter", -1.5, 0, 22.0, 3.4, 2.4, 1.3, "N", solid=False)
    for sx in (-1, 1): m.part(r, t, (sx * 1.65, 1.2, -.55), (.07, 2.4, .07), "parts_steel")
    m.part(r, t, (0, 2.4, 0), (3.5, .08, 1.4), "parts_dark", .02, shadow=True)
    m.part(r, t, (0, 1.3, -.58), (3.2, 1.9, .03), "glass")
    m.part(r, t, (0, .46, -.32), (2.2, .06, .4), "parts_steel")
    m._collide((-1.5, .25, 22.32), (2.2, .5, .4)); m._collide((-1.5, 1.2, 22.58), (3.4, 2.4, .08))
    m.quad(r, (-3.16, 1.3, 21.95), 1.0, 1.7, "assets/buildings/ad_bowl.tres", "W")
    m.box(r, (-3.12, 1.3, 21.95), (.05, 1.85, 1.15), "parts_dark")
    m.text(r, "LINE 9   DEPOT   4 MIN", -1.5, 2.2, 21.28, "N", "readout", .12, tuple(v * 1.5 for v in AMBER), True)
    m.light(r, (-1.5, 2.1, 21.7), WHITE, 1.2, 5)
    car(m, r, "sedan_dark", -25, 12.2, "E"); car(m, r, "sedan_rust", -12.6, 12.2, "E"); car(m, r, "van", 23, 20.0, "W"); car(m, r, "sedan", 13.5, 20.1, "W"); car(m, r, "sedan_rust", -24, 20.0, "W")
    roadblock(m, r, -39, 11.1, 21, "NO ENTRY"); roadblock(m, r, 39, 11.1, 21, "NO ENTRY")
    crowd(m, 39, 9.1, 23)
    for s in (-1, 1): lamp(m, r, s * 42.5, 10.7, "S", WHITE, energy=4.0); lamp(m, r, s * 34.5, 21.4, "N", AMBER)  # the far ends
    for x in (-39.6, 39.6): limit(m, x, 7, x, 25)
    limit(m, -40, 24.3, 40, 24.3); limit(m, 19, 7.8, 27, 7.8)
    m.box(r, (22.9, 1.6, 7.8), (7.6, 3.2, .3), "brick_old", solid=True)
    for i, (w, c) in enumerate((("STRIKE 14 SEPT", (.7, .1, .05)), ("NO CHIP SCANS", (.75, .7, .6)))): m.text(r, w, 21 + i * 3.4, 1.5, 7.97, "S", "hand", .42, c, roll=(-4, 5)[i])
    # --- The lane: stalls, cables, signs ---
    r = "Lane"
    stall(m, r, 10.1, -4.2, "E", [("long_life_food", -.8, 0, 1, 0), ("russian_food_cans_01", -.2, 0, 1.6, 10), ("russian_food_cans_01", .06, 0, 1.6, -20), ("plastic_thermos", .5, 0, 1, 0), ("long_life_food", .85, 0, 1, 90)], "DRY GOODS", "green", c=GREEN)
    stall(m, r, 10.1, -7.6, "E", [("circuit_board", -.75, 0, .8, 20), ("gaming_console", -.1, 0, 1, 0), ("Television_01", .65, 0, .85, -10)], "BOARDS & CELLS", "ochre")
    stall(m, r, 14.0, -5.2, "W", [("plastic_crate_02", -.7, 0, .9, 0), ("plastic_crate_02", 0, 0, .9, 90), ("ceramic_vase_01", .7, 0, .8, 0)], "PRODUCE", "red", c=RED)
    m.back(r, "exterior_aircon_unit", 9.17, -3.0, "E", 4.6)
    m.back(r, "exterior_aircon_unit", 9.17, -8.2, "E", 2.6)
    m.blade(r, "HOTEL", 15.06, 5.6, 2.0, "W", .55, GREEN)
    m.blade(r, "REPAIRS", 9.17, 4.9, -5.6, "E", .42, AMBER)
    for z, y in ((6.5, 4.6), (3.0, 5.2), (-.5, 4.4), (-3.6, 5.6), (-6.4, 4.8), (-9.0, 5.4)): m.cable(r, (9.2, y, z), (15.05, y + .5, z - .8), .5)
    for z in (5.0, -2.2, -8.4):

        for i in range(5):
            lx = 9.9 + i * 1.1
            m.cyl(r, (lx, 3.95 - .35 * (1 - ((i - 2) / 2.6) ** 2), z), .11, .2, "glow_red", sides=10)
        m.cable(r, (9.2, 4.2, z), (15.05, 4.2, z), .35, .01)
        m.spot(r, (12.1, 3.7, z), "S", -88, RED, 7, 6, 62)
    m.prop(r, "plastic_monobloc_chair_01", 13.8, 6.9, -60)
    m.prop(r, "trashbag", 14.6, -8.6, 30); m.prop(r, "trashbag", 14.7, -8.0, 200, scale=.9)
    m.prop(r, "plastic_crate_03", 14.5, -2.3, 95)
    m.prop(r, "potted_plant_01", 14.6, 7.6, 0)
    m.prop(r, "standing_chalkboard_01", 11.0, 6.9, 30)
    bridge(m, r, (18, 8.0), (18, 24.0), 7.2, 2.4, "BLOCK 9   LEVEL 2")
    # --- The yard ---
    r = "Yard"
    m.put("Getaway", "levels/shared/getaway_van.tscn", (2.4, 0, -17.6), 0)
    m._collide((2.2 - .3, 1.375, -17.6), (3.4, 2.05, 2)); m._collide((4.15, .825, -17.6), (1.1, .95, 2))
    m.made(r, "getaway van", 2.4, .3, -17.6, 5.2, 2.2, 2.1, "S", solid=False)
    lamp(m, r, -7.2, -23.3, "S", WHITE, energy=2.6)
    lamp(m, r, 9.4, -14.6, "N", AMBER)
    lamp(m, r, -10.6, -10.4, "N", AMBER)
    lamp(m, r, 14.6, -14, "W", WHITE)
    t = m.made(r, "dumpster", -14.6, 0, -8.3, 2.2, 1.3, 1.2, "S")
    m.part(r, t, (0, .7, 0), (2.2, 1.1, 1.2), "book_green", .03, shadow=True); m.part(r, t, (0, 1.29, 0), (2.26, .06, 1.26), "parts_dark", .02)
    for sx in (-1, 1): m.part(r, t, (sx * .8, .08, 0), (.12, .16, .9), "parts_dark")
    for i, (x, z, k) in enumerate(((-12.9, -8.6, 0), (-12.6, -7.9, 70), (-15.9, -9.6, 120), (-13.1, -9.4, 200))): m.prop(r, "trashbag", x, z, k, scale=1 + i * .05)
    car(m, r, "sedan_rust", -14.3, -20.4, "S", 0)
    m.prop(r, "old_military_crate", -4.0, -21.9, 0); m.prop(r, "wooden_crate_02", -2.0, -22.8, 90)
    m.back(r, "utility_box_02", -17.95, -13.6, "E"); m.back(r, "utility_box_01", -17.95, -12.2, "E")
    m.prop(r, "propane_tank", 8.7, -10.2, 0); m.prop(r, "plastic_crate_03", 8.1, -9.95, 10)
    m.back(r, "exterior_aircon_unit", -1.4, -9.67, "N", 3.0)
    m.sign(r, "DELIVERIES\nRING AND WAIT", 5.6, 1.7, -9.66, "N", .5, .26, "paper", "bold", .045)
    m.sign(r, "DANGER   DEEP WATER\nCITY WATERWORKS", 10.03, 2.42, -11.4, "E", .7, .2, "paper", "bold", .045, (.6, .06, .02))
    m.text(r, "9-14", 8, 1.6, -13.53, "N", "hand", .5, (.7, .65, .5), roll=6)
    m.light(r, (4.3, 2.7, -10.4), AMBER, 1.6, 6); m.box(r, (4.3, 2.5, -9.72), (.5, .12, .14), "glow_amber", shadow=False)
    m.light(r, (-6.7, 2.7, -5.8), WHITE, 1.2, 5); m.box(r, (-6.7, 2.55, -5.22), (.4, .1, .14), "glow_white", shadow=False)
    m.light(r, (10.8, 2.3, -12.2), AMBER, 1.0, 4)
    for a, b in (((-4.2, 6.0, -9.6), (-18, 6.6, -14)), ((8.8, 6.4, -9.6), (4, 7.2, -24)), ((-9, 6.5, -24), (2, 6.2, -9.7))): m.cable(r, a, b, .9)
    advert(m, r, -6.5, 9.6, -23.9, "S", 5.4, 3.9, "argent", None, RED)
    # The way out for the van, and the walls round the yard
    m.box(r, (12.6, 1.2, -23.9), (5.2, 2.4, .1), "siding", solid=True); m.box(r, (12.6, 2.5, -23.9), (5.4, .14, .2), "parts_dark")
    limit(m, 9, -24.1, 16, -24.1); limit(m, -19, -24.1, 9, -24.1)
    m.box(r, (-16.15, 1.4, -5.0), (4.2, 2.8, .2), "brick_old", solid=True); limit(m, -18.2, -4.9, -14.1, -4.9)
    m.box(r, (-14.05, 1.4, -4.0), (.2, 2.8, 2.2), "brick_old", solid=True); limit(m, -14.15, -5, -14.15, -2.7)
    limit(m, 15.3, 8.2, 19.2, 8.2)
    m.box(r, (17.2, 1.8, 8.0), (4.0, 3.6, .3), "brick_old", solid=True)
    m.box(r, (15.24, 1.6, -8.6), (.3, 3.2, 2.6), "brick_old", solid=True); limit(m, 15.3, -10, 15.3, -7)
    # --- Steel stairs up to the flat roof ---
    r = "RoofStairs"
    m.stairs(r, -12.4, -5.9, 0, 3.2, "E", 1.1, 4.4, "gunmetal", rail=(1, -1))
    m.floor(r, -8.0, -6.45, -6.2, -5.1, 3.2, "worn_plates", .12)
    m.railing(r, (-8.0, -6.42), (-6.2, -6.42), 3.2); m.railing(r, (-6.2, -6.42), (-6.2, -5.2), 3.2)
    for x in (-7.9, -6.3): m.rod(r, (x, 0, -6.35), (x, 3.1, -6.35), .05, "gunmetal")
    # --- The terrace on the workshop ---
    r = "Terrace"
    t = m.made(r, "roof garden", -10.3, 3.2, 6.9, 3.2, .5, .8, "S")
    m.part(r, t, (0, .25, 0), (3.2, .5, .8), "siding", .02, shadow=True); m.part(r, t, (0, .47, 0), (3.0, .08, .64), "book_dark")
    for i in range(4): m.prop(r, "potted_plant_04", -11.5 + i * .8, 6.9, i * 70, 3.68, 1.6, solid=False)
    m.prop(r, "outdoor_table_chair_set_01", -8.6, 2.6, 20, 3.2)
    m.prop(r, "exterior_aircon_unit", -10.0, -.6, "S", 3.24)
    m.stairs(r, -4.85, 6.6, 3.2, 6.62, "N", 1.0, 4.4, "gunmetal", rail=(-1,))
    m.floor(r, -5.4, 1.0, -4.0, 2.2, 6.62, "worn_plates", .1); m.railing(r, (-5.37, 1.0), (-5.37, 2.2), 6.62); m.railing(r, (-5.4, 1.0), (-4.3, 1.0), 6.62)
    for z in (1.05, 2.15): m.rod(r, (-5.3, 3.2, z), (-5.3, 6.55, z), .05, "gunmetal")
    m.light(r, (-9, 5.2, 2.6), AMBER, 1.2, 6)
    for i in range(6): m.cyl(r, (-12 + i * 1.4, 5.0 - .25 * (1 - ((i - 2.5) / 3) ** 2), 3.6), .05, .09, "glow_amber", sides=8)
    m.cable(r, (-12.6, 5.15, 3.6), (-4.3, 5.15, 3.6), .3, .01); m.rod(r, (-12.6, 3.2, 3.6), (-12.6, 5.2, 3.6), .03, "gunmetal")
    # --- The shop's roof ---
    r = "RoofThings"
    m.prop(r, "exterior_aircon_unit", 6.5, -3.0, "S", 6.6); m.prop(r, "exterior_aircon_unit", 6.5, -4.6, "S", 6.6)
    t = m.made(r, "water tank", -2.2, 6.6, -7.2, 1.8, 2.6, 1.8, "S")
    m.cyl(r, (-2.2, 8.2, -7.2), .85, 1.9, "siding", shadow=True, sides=18); m.cyl(r, (-2.2, 9.35, -7.2), .95, .4, "parts_dark", r2=.05, sides=18)
    for sx in (-1, 1):
        for sz in (-1, 1): m.rod(r, (-2.2 + sx * .6, 6.6, -7.2 + sz * .6), (-2.2 + sx * .6, 7.3, -7.2 + sz * .6), .05, "gunmetal")
    for y, h in ((8.2, 3.0),):
        m.box(r, (5.2, y + .6, 5.4), (5.4, 2.6, .16), "parts_dark", 45, shadow=True)
        fx, fz = along(5.2, 5.4, 45, 0, .1)
        m.quad(r, (fx, y + .6, fz), 5.2, 2.4, "assets/buildings/ad_eye.tres", 45)
        for s in (-2, 0, 2):
            q = along(5.2, 5.4, 45, s, -.3); m.rod(r, (q[0], 6.6, q[1]), (q[0], y + 1.6, q[1]), .05, "gunmetal")
    m.rod(r, (0, 6.6, -9), (0, 11, -9), .04, "gunmetal"); m.box(r, (0, 11, -9), (.08, .08, .08), "glow_red", shadow=False)
    m.pipe(r, [(1, 6.6, 1), (1, 7.3, 1), (4.5, 7.3, 1), (4.5, 6.6, 1)], .12, "parts_steel")
