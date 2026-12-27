"""Everything that stands, hangs or shines inside the bank."""
from pieces import *
from bank_shell import U, B, T, TOP, VAULT

COOL = (.8, .92, 1)


def furnish(m):
    m.tops = {}
    m.power = 2.2
    # ============================ The hall ============================
    r = "HallThings"
    # The great ring of light, eight sides
    for k, (rad, y, glow) in enumerate(((3.4, 6.6, "glow_amber"), (2.4, 5.9, "glow_white"))):
        for i in range(8):
            a = math.radians(i * 45)
            cx, cz = math.sin(a) * rad, 4 + math.cos(a) * rad
            m.box(r, (cx, y, cz), (rad * .8, .16, .1), "parts_dark", i * 45, shadow=False); m.box(r, (cx, y - .09, cz), (rad * .8, .03, .06), glow, i * 45, shadow=False)
            if i % 2 == 0: m.rod(r, (cx, y, cz), (cx * .3, TOP, 4 + (cz - 4) * .3), .012, "parts_steel")
    m.spot(r, (0, 6.4, 4), 0, -89, WARM, 14, 9, 58, True, .8)
    for x, z in ((-5.0, 8.0), (5.0, 8.0), (0, 10.2), (-5.4, 1.5), (5.2, 1.0), (0, 0)): m.light(r, (x, 4.6, z), WARM, 1.9, 8)
    for x, z, f in ((-3.9, -3.6, "N"), (3.9, -3.6, "N"), (-7.5, .6, "W"), (-7.5, 7.7, "W"), (7.5, .3, "E"), (7.5, 7.6, "E"), (-3.9, 11.6, "S"), (3.9, 11.6, "S")): m.spot(r, (x, .15, z), f, 78, WARM, 9, 9, 40); m.cyl(r, (x, .03, z), .12, .06, "parts_steel"); m.cyl(r, (x, .065, z), .09, .01, "glow_amber")
    for x in (-2.2, 2.2): m.tube(r, x, U - .26, -2.6, 0, 1.4, energy=1.2, reach=5.5)
    m.light(r, (0, U + 2.6, -2.4), WARM, 1.4, 6)
    # Queue: posts and ropes in front of the counter
    for z in (1.2, 3.0, 4.8, 6.4): post(m, r, -4.4 if z < 5 else -4.4, z)
    for a, b in ((1.2, 3.0), (3.0, 4.8), (4.8, 6.4)): rope(m, r, (-4.4, a), (-4.4, b))
    # Benches back to back, writing desks, plants
    for x, z, f in ((3.6, 9.6, 315), (-3.6, 9.6, 45)): bench(m, r, x, z, f, 1.8)
    for s in (-1, 1): m.prop(r, "potted_plant_01", s * 2.1, 11.35, 40 * s)
    for s in (-1, 1): m.prop(r, "potted_plant_01", s * 4.7, -2.45, 10)
    t = m.counter(r, 3.4, 4.6, 1.6, .6, 90, h=1.05, front="parts_plates", top="marble"); m.tops["writing"] = t.top
    m.prop(r, "stationery_supplies", 3.4, 4.1, 90, t.top)
    # Boards: rates, notices
    m.box(r, (0, 3.42, -3.72), (3.4, .5, .08), "parts_dark"); m.text(r, "STAFF ONLY", 0, 2.62, -3.79, "S", "bank", .14, (.75, .7, .55))
    m.text(r, "LAST NATIONAL BANK", 0, 3.42, -3.67, "S", "bank", .3, (1.7, 1.3, .7), True)
    m.text(r, "FOUNDED 2041   DEPOSITS GUARANTEED BY THE CITY", 0, 4.4, 11.83, "N", "bank", .16, (.6, .55, .45))
    m.screen(r, -7.84, 3.0, 4.0, "E", 5.8, .5, "amber", "CASHIER 1   OPEN          CASHIER 2   OPEN          CASHIER 3   CLOSED", .13)
    for z, f, w in ((9.95, 45, 0),):
        q = (-6.05 + .12, 9.95 - .12); m.screen(r, q[0], 1.8, q[1], 135, 1.3, .9, "green", "SAVINGS      0.10 %\nHOME LOAN   14.20 %\nVEHICLE     17.90 %\nMEDICAL     21.50 %", .085)
        q = (6.05 - .12, 9.95 - .12); m.screen(r, q[0], 1.8, q[1], 225, 1.3, .9, "amber", "MISSED A PAYMENT?\nTALK TO US FIRST.\nROOM 2", .1)
    m.sign(r, "NO WEAPONS   NO MASKS\nCAMERAS IN OPERATION", 1.9, 1.7, 11.84, "N", .56, .28, "paper", "bold", .036)
    m.paper(r, "BRANCH CLOSES 23:00\nMACHINES OPEN DAY AND NIGHT", -1.9, 1.7, 11.84, "N", .5, .24, "bank", .03)
    m.sign(r, "CASH MACHINES\nCONSULTING ROOMS", 7.84, 2.75, 2.6, "W", 1.3, .4, "parts_dark", "bank", .1, (1.3, 1.1, .7), glow=True)
    # ============================ Cash office ============================
    r = "CashOffice"
    c = m.counter(r, -8.5, 4.0, 6.2, .7, "E", h=1.04, front="parts_plates", top="steel"); m.tops["teller"] = c.top
    m.box(r, (-8.0, 1.95, 4.0), (6.0, .9, .03), "glass", 90, shadow=False); m._collide((-8.0, 1.95, 4), (.06, .9, 6), layer=16)
    for z in (1.0, 3.0, 5.0, 7.0): m.box(r, (-8.0, 1.85, z), (.06, 1.5, .06), "parts_steel")
    for z, n_ in ((2.0, "1"), (4.0, "2"), (6.0, "3")):
        m.part(r, c, (z - 4, 1.26, -.05), (.5, .32, .025), "parts_dark"); m.quad(r, (-8.565, 1.26, 8 - z), .46, .28, "holo_green", "W")
        m.text(r, "CASHIER " + n_, -7.82, 1.2, z, "E", "bank", .1, (.65, .6, .5))
    t = table(m, r, -10.6, 5.6, 1.4, .8, 90); m.tops["cash"] = t.top
    cash(m, r, -10.6, t.top, 6.0, 90, 3, 2, 4)
    stocked(m, r, -11.48, 9.1, "E", [[("cardboard_box_01", .8)], [("office_notepads", 1), ("cardboard_box_01", .55)], [("industrial_pastic_container", .6)]]); s = m.shelf(r, -11.48, .4, "E", 2.2, 2.1, .45)
    for lv in range(3):
        for i, dz in enumerate((-.75, -.25, .25, .75)):
            g, k = (("industrial_pastic_container", .7), ("cardboard_box_01", .8), ("wooden_crate_01", .55), ("cardboard_box_01", .65))[(lv + i) % 4]
            gx, gz = s.at(dz); m.prop(r, g, gx, gz, "E", s.levels[lv], k, solid=False)
    m.tube(r, -9.6, U - .22, 5, 90, 1.5, energy=1.3, reach=6); m.tube(r, -9.4, U - .22, -.6, 90, 1.5, energy=1.2, reach=6)
    m.paper(r, "TILL LIMIT 4,000\nDROP EXCESS EVERY 2 HOURS", -11.49, 1.6, 4.6, "E", .4, .2, "bold", .024)
    d = desk(m, r, -9.9, 9.1, "N", 1.6); m.tops["cashdesk"] = d.top
    m.back(r, "fire_alarm", -11.49, 6.2, "E", 1.5)
    # West rooms: kitchen, repossession desk
    r = "Kitchen"
    m.counter(r, -14.5, .4, 2.6, .62, "E", h=.9, front="gunmetal"); m.prop(r, "vintage_electric_kettle", -14.5, -.4, "E", .9); m.prop(r, "vintage_microwave", -14.55, .9, "E", .9, .6)
    t = table(m, r, -13.0, 1.9, 1.1, .8); m.tops["kitchen"] = t.top; m.prop(r, "plastic_monobloc_chair_01", -13.0, 2.7, "N"); m.prop(r, "plastic_thermos", -13.3, 1.8, 0, t.top)
    m.vending(r, -14.86, -1.7, "E", words="SOYLINE", glow="glow_acid", c=GREEN); m.tube(r, -13.2, U - .22, .2, 90, 1.2, energy=1.1, reach=5.5)
    m.paper(r, "SAFE DRIVERS NEEDED\nNIGHT TRANSPORT, DOUBLE RATE\nSEE NOTICE IN DOCK", -11.71, 1.6, .5, "W", .36, .24, "type", .02)
    r = "Repossession"
    d = desk(m, r, -13.3, 7.2, "N", 1.6); chair(m, r, -13.5, 8.0, "N"); m.tops["repo"] = d.top
    for z, what in ((4.2, 0), (5.7, 1)):
        s = m.shelf(r, -14.86, z + .1, "E", 1.4, 2.1, .45)
        for lv in range(3):
            for dz, (g, k) in zip((-.35, .35), ((("Television_01", .7), ("boombox", .6)), (("vintage_suitcase", .3), ("mantel_clock_01", 1)), (("wooden_crate_01", .6), ("gaming_console", 1)))[(lv + what) % 3]):
                gx, gz = s.at(dz); m.prop(r, g, gx, gz, "E", s.levels[lv], k, solid=False)
    m.sign(r, "RECOVERED GOODS\nTAG BEFORE STORAGE", -13.2, 2.0, 3.31, "S", .6, .26, "paper", "bold", .045); m.tube(r, -13.2, U - .22, 6.4, 90, 1.2, energy=1.1, reach=5.5)
    m.prop(r, "horse_head", -12.2, 9.4, 200, 0, 1.6)
    # ============================ Corridor, staff entrance, security, servers ============================
    r = "Corridor"
    for x in (-12, -6, -1, 5): m.tube(r, x, U - .22, -5.1, 0, 1.3, energy=1.0, reach=5)
    m.back(r, "korean_fire_extinguisher_01", 2.6, -4.12, "N"); m.sign(r, "VAULT LEVEL\nTWO-PERSON RULE APPLIES", -3.9, 1.7, -6.09, "S", .6, .26, "paper", "bold", .04)
    m.sign(r, "SERVERS", 2.6, 2.4, -6.09, "S", .5, .15, "parts_plates", "bank", .07); m.sign(r, "SECURITY", -7.0, 2.4, -6.09, "S", .55, .15, "parts_plates", "bank", .07); m.sign(r, "DOCK", 8.89, 2.4, -5.0, "W", .4, .15, "parts_plates", "bank", .07)
    r = "StaffRoom"
    lockers(m, r, -9.12, -9.3, "W", 5); bench(m, r, -11.4, -9.2, "W", 1.8); m.tube(r, -12, U - .22, -8.6, 0, 1.3, energy=1.1, reach=6)
    m.paper(r, "ROTA   NIGHT SHIFT\n\nGATE     OKORO\nHALL     UNIT 3\nVAULT    LINDQVIST\nSYSTEMS  K. PELL", -14.84, 1.6, -9.6, "E", .4, .46, "type", .026); m.back(r, "wall_clock", -14.84, -8.4, "E", 2.1)
    r = "Security"
    d = desk(m, r, -5.0, -9.6, "N", 2.2, .8, screen=False); m.tops["security"] = d.top; chair(m, r, -4.8, -8.75, "N")
    for i, w in enumerate(("CAM 1", "CAM 2", "CAM 3", "NO SIGNAL")): m.screen(r, -5.75 + i * .85 if i < 2 else -5.75 + (i - 2) * .85, 1.45 if i < 2 else 2.0, -10.85, "S", .76, .46, "green" if i < 3 else "amber", w, .04)
    m.rack(r, -8.86, -9.9, "E", seed=2); m.books(r, -3.22, -7.6, "W", w=1.2, seed=5); m.tube(r, -6, U - .22, -8.4, 0, 1.2, energy=.9, reach=5)
    m.prop(r, "plastic_thermos", -5.8, -9.5, 0, d.top)
    r = "Servers"
    for i in range(5): m.rack(r, 1.6 + i * .64, -10.84, "S", seed=i)
    for i in range(4): m.rack(r, 1.6 + i * .64, -8.55, "N", seed=i + 5)
    for x, z in ((7.6, -10.84),): m.back(r, "power_box_01", x, z, "S", 1.0)
    d = desk(m, r, 7.6, -7.0, "S", 1.6); m.tops["server"] = d.top; chair(m, r, 7.4, -7.85, "S")
    m.light(r, (3, 2.2, -9.4), GREEN, .9, 4.5); m.light(r, (7, 2.6, -8.6), COOL, .9, 5); m.tube(r, 6.9, U - .22, -8.8, 0, 1.2, lit=False)
    for x in (1.6, 2.9, 4.2): m.cable(r, (x, 2.02, -10.4), (x + .4, U - .2, -8.7), .2, .03); 
    m.box(r, (3, U - .5, -9.6), (5.2, .06, .5), "gunmetal", shadow=False)
    # ============================ Cash machines and the consulting room ============================
    r = "Machines"
    for x in (9.4, 10.6, 11.8): atm(m, r, x, 3.71, "S")
    m.vending(r, 14.84, 8.4, "W", words="H2O  0.60", glow="glow_acid", c=GREEN); bench(m, r, 14.5, 6.6, "W", 1.6)
    m.prop(r, "potted_plant_01", 14.4, 5.2, 0); m.tube(r, 11, U - .05, 6.8, 0, 1.6, energy=1.6, reach=7)
    m.sign(r, "BEWARE OF LENS SKIMMERS\nCOVER YOUR EYE WHEN SCANNING", 14.84, 1.75, 6.4, "W", .8, .34, "paper", "bold", .045)
    r = "Consulting"
    d = desk(m, r, 12.2, .4, "S", 1.8); m.tops["consult"] = d.top; chair(m, r, 12.2, -.45, "S"); chair(m, r, 11.7, 1.35, "N"); chair(m, r, 12.7, 1.35, "N")
    m.books(r, 9.13, -2.0, "E", w=1.4, seed=9)
    m.prop(r, "potted_plant_02", 14.3, -3.3, 0, 0, .9); m.back(r, "sofa_03", 12.2, -3.88, "S", 0, .62); m.tube(r, 12, U - .05, .6, 0, 1.4, energy=1.3, reach=6)
    m.paper(r, "IF PAYMENT IS 60 DAYS LATE\nTHE BANK MAY COLLECT GOODS\nOF EQUAL VALUE.\n\nCONTRACT, SECTION 9", 13.6, 1.6, 3.49, "N", .46, .4, "bank", .03)
    r = "Closet"
    m.prop(r, "plastic_broom", 8.45, -.75, 0); m.prop(r, "wooden_bucket_01", 8.5, -1.5, 0); m.light(r, (7.8, 2.4, -2.6), AMBER, .6, 3)
    # ============================ The dock ============================
    r = "DockThings"
    m.prop(r, "old_military_crate", 10.4, -7.6, 90, -1); m.prop(r, "hand_truck", 9.6, -9.6, "E", -1); m.prop(r, "plastic_crate_03", 9.5, -6.4, 90, -1)
    m.tube(r, 11, U - .3, -8, 0, 1.6, energy=1.8, reach=8); m.text(r, "TRUCK MUST BE LOCKED WHILE LOADING", 10.9, 2.4, -4.12, "N", "stencil", .13, (.6, .55, .4))
    m.box(r, (11.8, 2.9, -10.95), (4.4, .7, .1), "siding"); m.box(r, (11.8, 2.52, -10.95), (4.4, .07, .14), "parts_steel")
    m.sign(r, "CASH STAIR\nKEEP CLEAR", 14.84, .9, -9.0, "W", .6, .3, "paper", "bold", .06, (.55, .05, .02))
    m.tube(r, 13.75, -1.6, 0, 90, 1.0, "glow_amber", AMBER, .9, 5); m.tube(r, 9.6, -1.6, 4, 0, 1.0, "glow_amber", AMBER, .9, 5)
    m.pipe(r, [(12.9, -1.75, -4.4), (12.9, -1.75, 3.1), (6.2, -1.75, 3.1)], .05)
    # ============================ Offices upstairs ============================
    r = "ManagerOffice"
    d = desk(m, r, -4.6, -8.6, "S", 2.2, .95, U, "marble"); m.tops["manager"] = d.top; m.prop(r, "modern_arm_chair_01", -4.6, -9.65, "S", U)
    m.prop(r, "desk_lamp_arm_01", -5.4, -8.7, 160, d.top, .65); m.box(r, (-4.6, U + .008, -7.6), (4.2, .014, 3.6), "book_red", shadow=False)
    m.books(r, -8.84, -9.4, "E", U, 1.6, 2.2, 3); m.books(r, -8.84, -7.7, "E", U, 1.6, 2.2, 11); m.back(r, "sofa_03", -8.84, -5.4, "E", U, .72)
    m.back(r, "fancy_picture_frame_01", -6.6, -4.17, "N", U + 1.4, 1.5); m.prop(r, "marble_bust_01", -.95, -4.6, "W", U + 1.0); t = m.made(r, "pedestal", -.95, U, -4.6, .36, 1.0, .36, "S"); m.part(r, t, (0, .5, 0), (.36, 1.0, .36), "marble", .02, shadow=True)
    m.pendant(r, -4.6, T, -7.6, 1.1, WARM, 1.9, 6.5, True); m.prop(r, "potted_plant_02", -1.15, -6.3, 0, U)
    m.text(r, "D. CRAKE   BRANCH MANAGER", -3.6, U + 1.66, -3.8, "S", "bank", .055, (.7, .62, .45))
    r = "Boardroom"
    t = m.made(r, "board table", 3.6, U, -7.4, 4.2, .76, 1.3, "S"); m.part(r, t, (0, .73, 0), (4.2, .06, 1.3), "marble", .02, shadow=True); m.part(r, t, (0, .35, 0), (2.8, .7, .4), "parts_dark", .02); m.part(r, t, (0, .77, 0), (2.6, .015, .5), "holo_green"); m.tops["board"] = t.top
    for x in (2.2, 3.6, 5.0):
        chair(m, r, x, -8.5, "S", U); chair(m, r, x, -6.3, "N", U)
    m.quad(r, (3.6, U + 1.9, -10.82), 3.0, 1.5, "assets/buildings/ad_chart.tres", "S"); m.box(r, (3.6, U + 1.9, -10.84), (3.2, 1.7, .04), "parts_dark")
    m.tube(r, 2.4, T, -7.4, 0, 1.4, energy=1.2, reach=6); m.tube(r, 5.6, T, -7.4, 0, 1.4, energy=1.2, reach=6)
    m.counter(r, 8.45, -9.0, 1.6, .6, "W", U, .9, "parts_dark", "marble"); m.prop(r, "tea_set_01", 8.45, -9.0, "W", U + .9, .55); m.prop(r, "potted_plant_01", 8.3, -4.6, 0, U)
    # ============================ Below ============================
    r = "RingThings"
    H = -1.5
    for x, z, t_ in ((0, 9.0, 0), (-4.9, 4, 90), (4.9, 4, 90)): m.tube(r, x, H, z, t_, 1.2, "glow_red" if x else "glow_white", RED if x else WHITE, .8, 5)
    m.tube(r, 0, H, -3.6, 0, 1.4, energy=1.2, reach=6.5); m.text(r, "V1", -3.87, B + 1.7, -3.2, "E", "bank", .4, (.6, .55, .45))
    d = desk(m, r, 3.3, -4.6, "W", 1.4, y=B); m.tops["post"] = d.top; m.box(r, (0, B + .008, -2.4), (2.4, .012, 2.4), "worn_plates", shadow=False)
    m.sign(r, "LASER GRID ACTIVE", 3.87, B + 1.9, -2.6, "W", .7, .2, "paper", "bold", .07, (.55, .05, .02))
    for y in (H - .16, H - .36): m.pipe(r, [(-2.6, y, 9.75), (2.6, y, 9.75), (5.75, y, 6.6)], .06, "parts_steel" if y > -1.7 else "car_rust")
    r = "Archive"
    for z in (.2, 3.2, 6.2):
        for x, f in ((-10.2, "E"), (-10.75, "W")):
            s = m.shelf(r, x, z + .5, f, 2.2, 2.2, .5, B)
            for lv in range(3):
                for i, dz in enumerate((-.7, 0, .7)):
                    g, k = (("wooden_crate_01", .7), ("Television_01", .8), ("cardboard_box_01", .85), ("vintage_suitcase", .38), ("boombox", .7), ("ceramic_vase_01", 1), ("mantel_clock_01", 1.2), ("industrial_pastic_container", .7))[(lv * 3 + i + int(z) + (f == "E") * 2) % 8]
                    gx, gz = s.at(dz); m.prop(r, g, gx, gz, f, s.levels[lv], k, solid=False)
    m.back(r, "vintage_grandfather_clock_01", -7.2, 9.28, "N", B); m.prop(r, "BarberShopChair_01", -7.4, -.6, 30, B, .9); m.back(r, "sofa_03", -13.46, 8.1, "E", B, .6)
    for z in (1, 6): m.tube(r, -8.2, H, z, 90, 1.3, energy=1.0, reach=6); m.tube(r, -12.4, H, z, 90, 1.3, energy=.9, reach=5.5)
    m.text(r, "RECOVERED GOODS   K - Z", -13.46, B + 2.45, 3, "E", "bank", .14, (.6, .55, .45))
    r = "VaultThings"
    t = m.made(r, "vault table", 0, B, 4, 2.4, .86, 1.1, "S"); m.part(r, t, (0, .43, 0), (2.2, .86, .9), "gunmetal", .03, shadow=True); m.part(r, t, (0, .85, 0), (2.4, .03, 1.1), "felt"); m.tops["vault"] = t.top
    cash(m, r, 0, t.top, 4.32, 0, 2, 5, 4)
    boxes_wall(m, r, -2.59, 1.51, 45, B, 2.1, 7, ((0, 1.35),)); boxes_wall(m, r, 2.59, 1.51, 315, B, 2.1, 7, ((0, 1.35),)); boxes_wall(m, r, 2.59, 6.49, 225, B, 2.1, 7, ((0, 1.35),)); boxes_wall(m, r, -2.59, 6.49, 135, B, 2.1, 7, ((0, 1.35),)); boxes_wall(m, r, -3.44, 4, "E", B, 3.3, 7, ((-.8, 1.35), (.8, 1.7)))
    m.light(r, (-1.9, -2.2, 4), COOL, 1.1, 5); m.light(r, (1.9, -2.2, 4), COOL, 1.1, 5)
    for i, p in enumerate(VAULT):
        q = VAULT[(i + 1) % 8]; k = .93; m.rod(r, (p[0] * k, H - .08, 4 + (p[1] - 4) * k), (q[0] * k, H - .08, 4 + (q[1] - 4) * k), .02, "glow_white")
