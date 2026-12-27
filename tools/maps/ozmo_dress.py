"""Everything that stands, hangs or shines inside Ozmo's."""
from kit import *
from ozmo_shell import U, W, B, R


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


def furnish(m):
    m.tops = {}
    # ============================ The shop ============================
    r = "ShopThings"
    c = m.counter(r, .9, 1.9, 6.4, .72, "S", h=1.04)
    m.box(r, (-.7, 1.78, 1.9), (3.1, .9, .02), "glass", shadow=False)
    for x in (-2.25, -.7, .85): m.box(r, (x, 1.66, 1.9), (.04, 1.26, .05), "parts_steel")
    m.box(r, (-.7, 2.27, 1.9), (3.14, .05, .06), "parts_steel")
    m.prop(r, "CashRegister_01", 1.75, 1.86, "N", c.top, .8)
    m.prop(r, "classic_laptop", 3.3, 1.8, "N", c.top, .7)
    m.prop(r, "magnifying_glass_01", 2.55, 1.95, 60, c.top, .8, tilt=-90)
    m.prop(r, "vintage_stapler", 2.6, 1.75, 200, c.top)
    m.prop(r, "desk_lamp_arm_01", -1.9, 1.75, 0, c.top, .75)
    m.prop(r, "metal_stool_01", 1.9, .85, "S", scale=.85)
    m.text(r, "LOANS   ·   PURCHASES   ·   REPAIRS", .9, .62, 2.27, "S", "bold", .1, (.72, .66, .5))
    m.paper(r, "PHOTO ID OR CHIP SCAN\nREQUIRED FOR ALL LOANS", -1.9, 1.75, 1.912, "S", .34, .2, "type", .017)
    m.paper(r, "TICKETS OLDER THAN\n60 DAYS ARE FORFEIT", -.15, 1.75, 1.912, "S", .3, .18, "type", .017)
    # Behind the counter
    s = m.shelf(r, -3.1, -1.4, "S", 1.3, 2.2, .45, back=True)
    for i, (what, dx, sc) in enumerate((("vintage_suitcase", 0, .62), ("cassette_player", -.35, 1), ("boombox", .15, .8), ("industrial_microscope", -.3, .8), ("vintage_video_camera", .3, 1.4), ("Television_01", 0, .8))):
        lv = (0, 1, 1, 2, 2, 3)[i]
        if s.levels[lv] < 2.0: m.prop(r, what, s.x + dx, s.z, "S", s.levels[lv], sc)
    m.sign(r, "THIS PREMISES IS UNDER\n24 HOUR VIDEO SURVEILLANCE", 2.55, 1.55, -1.4, "S", .5, .3, "paper", "bold", .028)
    m.sign(r, "STAFF", 3.7, 2.44, -1.4, "S", .5, .14, "parts_plates", "bold", .07)
    m.sign(r, "PAWNBROKER LICENCE\nNo. 4471-C   DISTRICT 9\nOSMAN OZMO, PROPRIETOR", 2.55, 1.95, -1.4, "S", .42, .3, "paper", "type", .022)
    # Island cases
    a = display(m, r, -.9, 4.7, "S", 2.5, .72, [("wall_clock", -1.0, .02, 0, .8), ("vintage_video_camera", -.6, .05, 15, 1.2), ("mantel_clock_01", -.15, 0, 0, 1), ("magnifying_glass_01", .3, .05, 0, .9), ("portable_cassette_player", .62, .05, 0, 1.2), ("alarm_clock_01", .95, .05, -10, 1)])
    b = display(m, r, 2.9, 4.7, "S", 2.5, .72, [("circuit_board", -.85, 0, 10, .7), ("gaming_console", -.3, 0, -8, .9), ("circuit_board", .25, 0, -14, .7), ("vintage_radio_transceiver", .85, 0, 0, .7)])
    m.paper(r, "WATCHES & OPTICS", -2.0, .3, 5.062, "S", .34, .09, "bold", .024)
    m.paper(r, "CERTIFIED USED IMPLANTS\nASK STAFF FOR FITTING", 1.95, .3, 5.062, "S", .42, .14, "bold", .024)
    # Tall shelves along the west wall, under the gallery
    for k, z in enumerate((2.1, 4.3)):
        s = m.shelf(r, -3.95, z, "E", 2.0, 2.3, .5, back=True)
        goods = [[("wooden_crate_01", 0, .9), ("ceramic_vase_01", -.7, 1), ("mantel_clock_01", .55, 1)],
                 [("vintage_radio_transceiver", -.5, .9), ("cassette_player", .1, 1.1), ("vintage_electric_kettle", .6, .9)],
                 [("Television_01", -.5, .75), ("television_02", .4, .9)]] if k == 0 else \
                [[("metal_toolbox", -.6, 1), ("metal_toolbox", 0, 1), ("ammo_box", .6, 1)], [("Drill_01", -.6, 1.2), ("Megaphone_01", 0, .9), ("vintage_microwave", .6, .5)],
                 [("horse_statue_01", -.7, 1.2), ("marble_bust_01", -.1, .8), ("bronze_shark_statue", .6, .7)]]
        for lv, things in enumerate(goods):
            for what, dz, sc in things:
                gx, gz = s.at(dz, .02)
                g = m.prop(r, what, gx, gz, "E", s.levels[lv], sc, solid=False)
                m.box(r, (s.x + .262, s.levels[lv] - .02, gz), (.004, .035, .07), "paper", 0, shadow=False)
    # Window display, seen from the street
    for x, things in ((-1.5, [("Ukulele_01", -1.1, 1), ("boombox", -.3, .8), ("Television_01", .6, .8)]), (2.6, [("vintage_grandfather_clock_01", -1.0, .55), ("standing_picture_frame_01", -.3, 1), ("television_02", .4, 1), ("chess_set", 1.05, .7)])):
        t = m.made(r, "window plinth", x, 0, 7.5, 3.1, .62, .56, "S")
        m.part(r, t, (0, .31, 0), (3.1, .62, .56), "parts_plates", .015, shadow=True)
        m.part(r, t, (0, .63, 0), (3.04, .02, .5), "felt")
        for what, dx, sc in things: m.prop(r, what, x + dx, 7.5, "S", .64, sc, solid=False)
        m.box(r, (x, 2.82, 7.78), (2.9, .03, .03), "glow_amber", shadow=False)
        m.light(r, (x, 2.3, 7.4), AMBER, .9, 3.2)
    # Loan kiosk by the door
    t = m.made(r, "loan terminal", 5.15, 0, 6.75, .6, 1.5, .45, 45 + 180)
    m.part(r, t, (0, .6, 0), (.5, 1.2, .34), "parts_dark", .03, shadow=True)
    m.part(r, t, (0, 1.32, .02), (.62, .46, .1), "parts_dark", .02, tilt=-15, shadow=True)
    qx, qz = t.at(0, .085)
    m.quad(r, (qx, 1.32, qz), .54, .38, "holo_amber", t.turn, -15)
    m.text(r, "LOAN BALANCE\nSCAN TICKET", *t.at(0, .1)[:1], 1.34, t.at(0, .1)[1], t.turn, "readout", .04, AMBER, True, tilt=-15)
    m.part(r, t, (0, .98, .19), (.36, .05, .12), "parts_steel")
    # Under the stairs: the overflow
    m.prop(r, "vintage_suitcase", 8.2, .7, "W", scale=.7)
    m.prop(r, "cardboard_box_01", 8.35, 1.7, "W")
    m.prop(r, "plastic_broom", 8.5, -.9, "W")
    m.prop(r, "BarberShopChair_01", 6.6, -.7, 200, scale=.9)
    m.rod(r, (7.66, .85, 4.02), (8.75, .85, 4.02), .012, "parts_steel")
    m.sign(r, "STOCK GALLERY\nSTAFF ONLY", 8.2, .84, 4.035, "S", .4, .2, "paper", "bold", .035)
    # Floor marks and light
    for x in (-1.2, 2.8): m.tube(r, x, 3.02, .9, "S", 1.5, reach=5)
    for x, z in ((-.9, 4.7), (2.9, 4.7), (.9, 6.4)): m.pendant(r, x, 6.4, z, 3.4, WARM, 1.9, 5.5, shadow=(z > 6))
    m.pendant(r, 6.6, 6.4, 4.4, 3.3, WARM, 1.7, 6)
    m.tube(r, -3.2, 3.02, 3.2, 90, 1.5, "glow_white", WHITE, .9, 4.5)
    m.back(r, "wall_clock", 5.9, -1.4, "S", 2.3)
    m.back(r, "korean_fire_extinguisher_01", 5.0, -1.4, "S", 0)
    m.back(r, "fire_alarm", 5.0, -1.4, "S", 1.4)
    m.cable(r, (-3.9, 6.2, -1.3), (8.8, 6.2, -1.3), .15, .02)
    # ============================ The gallery ============================
    r = "GalleryThings"
    for z in (2.2, 4.4, 6.4):
        s = m.shelf(r, -3.95, z, "E", 1.8, 2.0, .42, U)
        for lv, (what, sc) in enumerate((("wooden_crate_01", .8), ("cardboard_box_01", .8), ("plastic_crate_02", .9))):
            for dz in (-.5, .4):
                gx, gz = s.at(dz, 0)
                m.prop(r, what, gx, gz, "E", s.levels[lv], sc, solid=False)
    m.books(r, 4.4, -1.4, "S", U, seed=24)
    m.back(r, "Television_01", 2.9, -1.4, "S", U)
    # ============================ The hall, office and store ============================
    r = "BackThings"
    m.tube(r, 3.75, 2.98, -4.0, 90, 1.2, energy=1.0, reach=5)
    m.tube(r, 5.6, 2.98, -8.2, 0, 1.2, energy=1.1, reach=6)
    m.back(r, "korean_fire_extinguisher_01", 3.1, -5.0, "E")
    m.sign(r, "FIRE EXIT", 4.3, 2.42, -9.35, "S", .5, .16, "glow_acid", "bold", .08, (.02, .06, .02))
    m.sign(r, "KEEP THIS DOOR LOCKED\nAFTER 22:00", 5.35, 1.6, -9.35, "S", .44, .2, "paper", "bold", .032)
    m.paper(r, "SHIFT ROTA   WEEK 34\n\nMON  DARA / UNIT 2\nTUE  DARA / UNIT 2\nWED  PETROV / UNIT 7\nTHU  DARA / UNIT 2\nFRI  PETROV / UNIT 2\n\nUNIT 7 OUT FOR REPAIR", 3.105, 1.55, -4.2, "E", .34, .44, "type", .019)
    m.prop(r, "hand_truck", 8.55, -9.0, "S")
    m.back(r, "cardboard_box_01", 7.6, -9.35, "S")
    m.back(r, "cardboard_box_01", 7.05, -9.35, "S")
    m.back(r, "cardboard_box_01", 7.35, -9.35, "S", .345, solid=False)
    m.back(r, "plastic_crate_03", 6.4, -9.35, "S")
    # Office
    r = "Office"
    d = m.prop(r, "metal_office_desk", -.4, -3.75, "S")
    m.prop(r, "modern_arm_chair_01", -.35, -4.85, "S", scale=.9)
    m.prop(r, "classic_laptop", -.85, -3.8, 195, d.top, .75)
    m.prop(r, "desk_lamp_arm_01", .4, -4.0, 200, d.top, .7)
    m.prop(r, "office_notepads", .15, -3.65, 170, d.top, .5)
    m.prop(r, "vintage_stapler", -.2, -3.5, 210, d.top)
    m.back(r, "drawer_cabinet", 2.88, -5.1, "W", scale=.95)
    m.back(r, "WoodenTable_03", 1.4, -5.9, "S")
    m.prop(r, "vintage_electric_kettle", 1.1, -5.6, 20, .83, .8)
    m.prop(r, "tea_set_01", 1.65, -5.6, 0, .83, .55)
    m.box(r, (-.3, .008, -4.2), (3.0, .014, 2.2), "felt", shadow=False)
    m.screen(r, -.9, 1.75, -1.7, "N", .62, .4, "green", "CAM 01  SHOP", .03)
    m.pendant(r, -.4, 3.0, -3.8, .8, WARM, 1.6, 5.5, shadow=True)
    m.back(r, "hanging_picture_frame_03", 1.0, -5.9, "S", 1.6)
    m.back(r, "wall_clock", 2.0, -5.9, "S", 1.9)
    m.paper(r, "SAFE CHECKED BY: _____\nDATE: _____", -2.88, 1.65, -4.6, "E", .3, .2, "type", .02)
    # Store
    m.tops["desk"] = d.top
    r = "Store"
    for x in (-1.9, .2):
        s = m.shelf(r, x, -6.1, "N", 1.9, 2.3, .5)
        for lv in range(3):
            for i, dx in enumerate((-.6, .05, .62)):
                what, sc = (("industrial_pastic_container", .75), ("cardboard_box_01", .85), ("plastic_crate_02", .9), ("vintage_suitcase", .4), ("wooden_crate_01", .62))[(lv * 2 + i + int(x > 0)) % 5]
                gx, gz = s.at(dx, 0)
                m.prop(r, what, gx, gz, "N", s.levels[lv], sc, solid=False)
    m.back(r, "old_military_crate", -.9, -9.35, "S")
    m.back(r, "worn_metal_rack", 1.0, -9.35, "S")
    m.tube(r, 0, 2.98, -7.9, 0, 1.2, energy=.9, reach=5)
    m.text(r, "LOTS 7700 - 7799", -.85, 2.5, -6.12, "N", "stencil", .1, (.15, .14, .12))
    # ============================ The clinic ============================
    r = "Clinic"
    m.prop(r, "BarberShopChair_01", 6.75, -3.45, "S")
    t = table(m, r, 7.9, -4.95, 1.9, .6)
    m.prop(r, "industrial_microscope", 7.3, -4.95, "S", t.top)
    m.prop(r, "medical_box", 7.62, -4.7, 90, t.top, .5)
    cart = m.prop(r, "tool_cart", 5.5, -2.15, "S", scale=.8)
    m.rod(r, (5.0, 2.05, -5.2), (6.7, 2.05, -5.2), .015, "parts_steel")
    for i in range(5): limb(m, r, (5.1 + i * .36, 2.03, -5.2), "S", "parts_steel" if i != 2 else "parts_red", i != 3)
    m.screen(r, 8.85, 1.6, -3.4, "W", .9, .55, "green", "NERVE SYNC\nCH 1   READY\nCH 2   READY\nCH 3   NO SIGNAL", .045)
    m.back(r, "utility_box_01", 8.85, -2.3, "W", scale=.9)
    m.spot(r, (6.75, 3.0, -3.0), "N", -80, WHITE, 5, 4, 38, True)
    m.cyl(r, (6.75, 2.75, -3.0), .3, .06, "parts_steel", r2=.24)
    m.rod(r, (6.75, 3.0, -3.0), (6.75, 2.78, -3.0), .02, "parts_dark")
    m.light(r, (6.6, 2.4, -3.4), WHITE, .7, 4.5)
    m.sign(r, "FITTING ROOM\nCASH ONLY   NO SEDATION AFTER 20:00", 4.4, 1.75, -4.6, "W", .5, .22, "paper", "bold", .026)
    m.paper(r, "IMPLANT FITTING PRICES\n\nHAND, BASIC ......... 1,400\nHAND, FINE GRIP ... 2,900\nEYE, ONE .............. 2,200\nEYES, PAIR ........... 3,900\nREMOVAL ............... 300", 6.2, 1.55, -1.7, "N", .46, .4, "type", .022)
    m.paper(r, "PATIENT CONSENT IS REQUIRED\nBEFORE EVERY PROCEDURE", 7.1, 1.6, -1.7, "N", .4, .2, "bold", .024)
    # ============================ The crawlspace ============================
    r = "VoidThings"
    for y in (2.3, 2.55, 2.75): m.pipe(r, [(-3.88, y, -9.3), (-3.88, y, -1.7)], .05, "parts_steel" if y != 2.55 else "car_rust")
    for z in (-8.6, -6.6, -2.4): m.box(r, (-3.9, 1.5, z), (.08, 3.0, .08), "siding", shadow=False)
    m.box(r, (-3.92, 1.8, -7.6), (.04, .05, .35), "glow_amber", shadow=False)
    m.light(r, (-3.6, 1.9, -7.4), AMBER, .7, 4.0)
    m.light(r, (-3.55, -.7, -4.6), AMBER, .5, 2.6)
    m.text(r, "RISER 2\nELECTRICAL  WATER", -3.085, 1.7, -7.4, "W", "stencil", .06, (.5, .48, .4))
    # ============================ Upstairs ============================
    r = "Bedroom"
    b = bed(m, r, -2.95, -6.38, "N", U)
    b.pillow = b.at(0, -.72)
    n = m.back(r, "painted_wooden_nightstand", -1.8, -5.3, "N", U)
    m.prop(r, "alarm_clock_01", -1.95, -5.5, 200, n.top)
    m.books(r, -.5, -9.35, "S", U, seed=24)
    m.back(r, "drawer_cabinet", -3.1, -9.35, "S", U, .9)
    m.box(r, (-1.6, U + .008, -7.6), (1.0, .014, 1.8), "book_red", shadow=False)
    m.prop(r, "rubber_boots", 1.1, -6.2, "W", U, .7)
    m.pendant(r, -1.2, 6.38, -7.2, .7, WARM, .9, 5, True)
    m.back(r, "fancy_picture_frame_01", 1.5, -7.3, "W", U + 1.5)
    r = "Living"
    s = m.back(r, "sofa_03", 3.3, -2.45, "W", U, .62)
    ct = m.prop(r, "coffee_table_round_01", 1.55, -2.95, 0, U, .7)
    m.prop(r, "plastic_thermos", 1.7, -3.1, 0, ct.top)
    m.prop(r, "chess_set", 1.4, -2.85, 20, ct.top, .55)
    m.box(r, (1.6, U + .008, -2.95), (2.2, .014, 1.9), "book_dark", shadow=False)
    k = m.counter(r, -2.65, -4.75, 1.5, .62, "S", U, .9, "gunmetal", "steel")
    m.prop(r, "electric_stove", -1.6, -4.75, "S", U)
    m.prop(r, "vintage_microwave", -2.95, -4.8, "S", k.top, .5)
    m.prop(r, "bleach_bottle", -2.2, -4.9, 0, k.top)
    m.box(r, (-2.6, U + 1.65, -4.98), (1.9, .55, .3), "parts_plates", bevel=.015)
    m.screen(r, 1.9, U + 1.6, -1.6, "N", 1.2, .68, "amber")
    m.light(r, (1.9, U + 1.4, -2.2), AMBER, .7, 3.0)
    m.box(r, (1.36, U + 1.4, -5.07), (.22, .34, .08), "parts_dark", bevel=.02)   # the phone he runs to
    m.box(r, (1.3, U + 1.42, -5.01), (.06, .24, .05), "parts_red", bevel=.01)
    m.pendant(r, 1.55, 6.38, -2.95, .9, WARM, 1.3, 5.5, True)
    m.prop(r, "potted_plant_02", -3.55, -2.05, 40, U, .8)
    r = "Landing"
    m.pendant(r, 3.0, 6.38, -6.2, .7, WARM, 1.0, 5)
    m.back(r, "hanging_picture_frame_03", 1.7, -6.8, "E", U + 1.5)
    m.tops["nightstand"], m.tops["coffee"], m.tops["kitchen"] = n.top, ct.top, k.top
    r = "Bath"
    m.back(r, "wooden_bucket_01", 8.6, -9.3, "S", U)
    t = m.made(r, "bath tub", 6.0, U, -9.0, 1.7, .58, .72, "S")
    m.part(r, t, (0, .29, 0), (1.7, .56, .72), "marble", .08, shadow=True)
    m.part(r, t, (0, .572, 0), (1.5, .012, .54), "dark_glass")
    t = m.made(r, "washbasin", 7.6, U, -9.12, .6, .88, .46, "S")
    m.part(r, t, (0, .42, -.06), (.2, .84, .2), "marble", .03)
    m.part(r, t, (0, .84, 0), (.6, .14, .46), "marble", .05, shadow=True)
    m.part(r, t, (0, .96, -.14), (.03, .14, .03), "parts_steel")
    m.box(r, (7.6, U + 1.55, -9.335), (.5, .7, .02), "mirror", shadow=False)
    m.tube(r, 6.8, 6.38, -8.2, 0, .9, energy=.9, reach=4.5)
    r = "Study"
    d = m.back(r, "WoodenTable_03", 7.75, -1.6, "N", U, 1.0)
    m.prop(r, "vintage_oil_lamp", 8.2, -1.95, 0, d.top, .7)
    m.books(r, 5.2, -5.2, "S", U, seed=24)
    m.back(r, "worn_metal_rack", 7.8, -5.2, "S", U)
    m.prop(r, "marble_bust_01", 7.8, -4.88, 0, U + 1.93, .8, solid=False)
    m.prop(r, "horse_head", 8.55, -4.7, -40, U, 1.6)
    m.prop(r, "modern_arm_chair_01", 5.0, -2.5, 60, U, .9)
    m.pendant(r, 6.3, 6.38, -3.3, .7, AMBER, 1.3, 5)
    m.tops["study"] = d.top
    # ============================ The workshop ============================
    r = "WorkshopThings"
    b1 = m.counter(r, -8.35, 1.42, 2.6, .62, "S", W, .92, "gunmetal", "steel")
    m.prop(r, "bench_vice_01", -9.3, 1.5, "S", b1.top)
    m.prop(r, "metal_toolbox", -8.5, 1.35, "S", b1.top)
    m.prop(r, "Drill_01", -7.85, 1.5, 30, b1.top)
    m.prop(r, "adjustable_wrench", -7.4, 1.45, 100, b1.top, tilt=-90)
    for i, what in enumerate(("pipe_wrench", "adjustable_wrench", "pliers", "sledgehammer_01")):
        m.back(r, what, -9.3 + i * .5, 1.1, "S", W + 1.45, .9)
    m.box(r, (-8.35, W + 1.75, 1.108), (2.4, .9, .015), "siding", shadow=False)
    m.prop(r, "metal_tool_chest", -4.75, 2.6, "W", W, 1.15)
    m.back(r, "portable_welding_cart", -4.28, 3.7, "W", W, .95)
    # The android on the lift
    t = m.made(r, "service table", -7.2, W, 4.3, 2.0, .86, .8, 8)
    m.part(r, t, (0, .42, 0), (.5, .8, .4), "parts_dark", .02, shadow=True)
    m.part(r, t, (0, .82, 0), (2.0, .07, .8), "parts_plates", .02, shadow=True)
    m.part(r, t, (-.05, .95, 0), (.52, .2, .36), "android_shell", .06, shadow=True)
    m.part(r, t, (.42, .95, 0), (.24, .19, .18), "android_shell", .07)
    m.part(r, t, (.52, 1.0, .0), (.02, .03, .12), "glow_red")
    for sz in (-.1, .1): m.part(r, t, (-.62, .92, sz), (.62, .12, .13), "android_shell", .04)
    m.part(r, t, (.0, .92, .28), (.6, .1, .1), "android_joints", .03)
    m.cable(r, (-7.3, W + 1.0, 4.3), (-7.6, W + 3.8, 4.4), .15, .015)
    m.cable(r, (-7.0, W + .95, 4.35), (-7.5, W + 3.8, 4.5), .2, .012)
    m.spot(r, (-7.3, 2.6, 4.4), 0, -88, WHITE, 5, 5.5, 45, True)
    m.box(r, (-7.3, 2.72, 4.4), (.7, .08, .3), "parts_dark")
    for i in range(3): m.prop(r, "old_tyre", -12.35 + i * .05, 6.9 - i * .0, 90, W + i * .165, 1, tilt=-90, solid=False)
    m.prop(r, "Barrel_01", -11.2, 3.0, 30, W)
    m.prop(r, "barrel_03", -11.45, 3.75, 120, W)
    m.prop(r, "propane_tank", -4.55, 4.75, 0, W)
    m.tube(r, -9.4, 2.96, 4.6, 90, 1.5, energy=1.2, reach=6)
    m.tube(r, -5.6, 2.96, 3.2, 90, 1.5, energy=1.0, reach=5.5)
    m.text(r, "BAY 1", -9.2, W + .012, 4.2, "S", "stencil", .5, (.6, .5, .25), tilt=-90)
    m.sign(r, "BASEMENT\nAUTHORIZED STAFF ONLY", -10.8, W + 2.45, 1.1, "S", .7, .2, "parts_plates", "bold", .055)
    m.sign(r, "MAX LOAD 2000 KG", -9.2, 2.3, 7.85, "N", .8, .16, "parts_plates", "stencil", .08, (.1, .1, .1))
    # ============================ The break room ============================
    r = "BreakThings"
    lockers(m, r, -4.25, -1.0, "W", 4)
    t = table(m, r, -7.3, -1.3, 1.4, .8)
    m.prop(r, "plastic_monobloc_chair_01", -7.35, -2.15, "S")
    m.prop(r, "plastic_monobloc_chair_01", -7.2, -.45, "N")
    m.prop(r, "chess_set", -7.45, -1.3, 10, t.top, .6)
    m.prop(r, "plastic_thermos", -6.85, -1.45, 0, t.top)
    m.back(r, "sofa_03", -9.6, -1.2, "E", 0, .75)
    m.vending(r, -8.05, -4.85, "S", 0, "SYNTH MEALS")
    m.tube(r, -7.2, 3.0, -2.0, 0, 1.2, energy=1.2, reach=6)
    m.back(r, "wall_clock", -8.6, .9, "N", 2.1)
    m.paper(r, "UNITS ARE TO BE DOCKED\nBY 06:00.\nCHECK CHARGE BEFORE\nEACH SHIFT.", -4.245, 1.6, -3.3, "W", .34, .34, "bold", .024)
    m.paper(r, "WASH HANDS BEFORE\nHANDLING STOCK", -5.6, 1.6, .895, "N", .32, .2, "bold", .024)
    # Android charging dock
    t = m.made(r, "charging dock", -5.05, 0, -4.45, .9, 2.1, .7, "S")
    m.part(r, t, (0, .06, 0), (.9, .12, .7), "parts_dark", .02)
    m.part(r, t, (0, 1.05, -.3), (.9, 2.1, .1), "parts_plates", .02, shadow=True)
    for sx in (-1, 1): m.part(r, t, (sx * .4, 1.1, -.22), (.04, 1.8, .06), "glow_acid")
    m.part(r, t, (0, 1.2, -.22), (.3, .5, .06), "parts_dark", .02)
    # ============================ The basement ============================
    r = "BasementThings"
    H = -1.14
    m.light(r, (-10.6, -1.6, -4.4), WHITE, .9, 5)
    m.box(r, (-10.6, H - .04, -4.4), (.9, .06, .14), "glow_white", shadow=False)
    m.tube(r, -7.6, H, -4.2, 0, 1.0, "glow_amber", AMBER, .8, 4.5)
    m.tube(r, -5.4, H, -1.6, 90, .9, "glow_red", RED, .8, 4.5)
    m.tube(r, -.4, H, -1.7, 0, 1.2, "glow_red", RED, .8, 4.5)
    for y in (H - .15, H - .32): m.pipe(r, [(-9.6, y, -3.45), (-6.45, y, -3.45), (-6.45, y, -.7), (2.4, y, -.7)], .055, "car_rust" if y == H - .15 else "parts_steel")
    m.sign(r, "SECURE STORAGE\nLASER GRID IN USE", -4.52, B + 1.6, -4.4, "W", .62, .26, "paper", "bold", .042, (.5, .05, .02))
    m.text(r, "B1", -11.37, B + 1.9, -4.3, "E", "stencil", .3, (.5, .47, .4))
    # Unsold things
    for x in (-10.4, -8.3, -6.2):
        s = m.shelf(r, x, -9.48, "S", 1.8, 2.1, .5, B)
        for lv in range(3):
            for i, dx in enumerate((-.55, .1, .62)):
                what, sc = (("wooden_crate_01", .62), ("vintage_suitcase", .32), ("cardboard_box_01", .8), ("Television_01", .7), ("mantel_clock_01", 1), ("boombox", .6), ("ceramic_vase_01", 1))[(lv * 3 + i + int(x * 3)) % 7]
                gx, gz = s.at(dx, 0)
                m.prop(r, what, gx, gz, "S", s.levels[lv], sc, solid=False)
    m.prop(r, "dutch_ship_medium", -10.7, -6.0, 20, B, .055, solid=True)
    m.prop(r, "vintage_grandfather_clock_01", -4.75, -6.6, "W", B)
    m.back(r, "horse_head", -4.45, -7.8, "W", B, 1.4)
    m.tube(r, -8.0, H, -7.4, 0, 1.2, energy=.9, reach=6)
    m.text(r, "LOTS 6900 - 7600   UNCLAIMED", -8.0, H - .25, -9.46, "S", "stencil", .09, (.5, .47, .4))
    # The vault
    r = "VaultThings"
    for x in (-3.0, 1.3): m.tube(r, x, H, -6.4, 90, 1.4, energy=1.1, reach=5.5)
    t = table(m, r, -.6, -6.6, 2.2, .9, y=B, h=.9, top="felt")
    for x, f in ((2.46, "W"),):
        for z in (-8.4, -6.0):
            s = m.shelf(r, x, z, f, 2.0, 2.1, .5, B, back=True)
            for lv in range(3):
                for dz in (-.6, 0, .6):
                    gx, gz = s.at(dz, 0)
                    m.prop(r, ("ammo_box", "wooden_crate_01", "metal_toolbox")[(lv + int(dz * 2) + 2) % 3], gx, gz, f, s.levels[lv], (1, .55, .9)[(lv + int(dz * 2) + 2) % 3], solid=False)
    m.text(r, "HELD FOR COLLECTION\nLAST NATIONAL BANK", -2.4, B + 1.85, -9.66, "S", "stencil", .08, (.55, .5, .4))
    m.tops["vault"] = t.top
    # The drain
    r = "DrainThings"
    m.box(r, (-2.2, B + .004, -12.3), (13.4, .012, .9), "wet_road", shadow=False)
    for z in (-12.78, -11.82): m.box(r, (-2.2, B + .04, z), (13.4, .08, .07), "concrete", shadow=False)
    for x in (-6.5, -3.0, 3.4):
        m.box(r, (x, B + 1.65, -13.17), (.35, 3.3, .2), "brick_old")
        m.box(r, (x, B + 1.65, -10.27), (.35, 3.3, .2), "brick_old")
        m.box(r, (x, -.5, -11.72), (.35, .35, 3.1), "brick_old")
    for x in (-5.0, 1.9): m.tube(r, x, -.32, -11.7, 0, .7, "glow_amber", AMBER, .9, 5.5)
    m.pipe(r, [(-8.8, B + 2.5, -13.1), (4.4, B + 2.5, -13.1)], .12, "car_rust")
    m.text(r, "DRAIN 4   NORTH OUTFALL", -4.7, B + 1.7, -13.235, "S", "stencil", .16, (.62, .58, .5))
    m.prop(r, "trashbag", -8.3, -12.95, 0, B)
    m.prop(r, "trashbag", -7.6, -13.0, 80, B, .9)
    m.prop(r, "plastic_crate_03", -8.4, -10.6, 15, B)
    m.prop(r, "street_rat", -1.2, -10.8, 60, B, 1.4)
