"""Everything that stands, hangs or shines inside The Flatline."""
from pieces import *
from club_shell import F, C, H, ROOF, TOP, CX, CZ, R0, R1, R2, RW, K, spoke


def booth(m, r, side, out, turn=0):
    """A half-round seat with a low table, on the balcony."""
    x, z = spoke(side, out, 0); f = side * 30 + 180
    b = m.made(r, "booth", x, 0, z, 2.6, .9, .7, f)
    m.part(r, b, (0, .24, 0), (2.6, .4, .66), "book_red", .05, shadow=True); m.part(r, b, (0, .66, -.27), (2.6, .5, .14), "book_red", .05, shadow=True)
    m.part(r, b, (0, .03, .3), (2.5, .03, .02), "glow_red")
    q = b.at(0, .95); m.cyl(r, (q[0], .24, q[1]), .05, .48, "parts_steel"); m.cyl(r, (q[0], .5, q[1]), .34, .04, "marble", solid=True); m.cyl(r, (q[0], .56, q[1]), .05, .1, "glow_amber")


def stool(m, r, x, z, y=0):
    m.cyl(r, (x, y + .72, z), .19, .08, "leather", solid=True); m.cyl(r, (x, y + .36, z), .03, .7, "parts_steel"); m.cyl(r, (x, y + .02, z), .2, .03, "parts_steel"); m.cyl(r, (x, y + .28, z), .15, .02, "parts_steel")


def bottles(m, r, x, z, face, y, w, seed=0):
    """A row of bottles on a shelf."""
    ux, uz = way(face); n_ = int(w / .11)
    for i in range(n_):
        s = (i - (n_ - 1) / 2) * .11; k = (i * 7 + seed * 5) % 11
        h = .2 + .012 * k; px, pz = x + uz * s, z - ux * s
        mat = ("glow_amber", "book_green", "parts_dark", "glass", "book_red", "glow_acid", "glass", "book_green")[(i * 3 + seed) % 8]
        m.cyl(r, (px, y + h / 2, pz), .035, h, mat, sides=8); m.cyl(r, (px, y + h + .04, pz), .013, .08, mat, sides=6)


def keg(m, r, x, z, y=0.0):
    """A steel beer keg, 60 cm high."""
    m.cyl(r, (x, y + .3, z), .2, .52, "parts_steel", solid=True, sides=18)
    for lift in (.03, .2, .4, .57): m.cyl(r, (x, y + lift, z), .208, .035, "gunmetal", sides=18)
    m.cyl(r, (x, y + .57, z), .05, .05, "parts_dark", sides=10)


def furnish(m):
    m.tops = {}
    m.power = 1.7
    # ============================ The theater ============================
    r = "TheaterThings"
    for side in (0, 1, 2, 4, 8, 10, 11): booth(m, r, side, RW * K - .5)
    for side in (1, 2, 4, 8, 10, 11):      # seats on the middle tier
        x, z = spoke(side, R2 * K - .32, 0); t = m.made(r, "bench", x, -1, z, 2.4, .42, .44, side * 30 + 180); m.part(r, t, (0, .2, 0), (2.4, .42, .44), "leather", .04, shadow=True)
    for side in (0, 2, 10):
        x, z = spoke(side, R1 * K - .5, .3); m.cyl(r, (x, -1.48, z), .05, 1.0, "parts_steel"); m.cyl(r, (x, -.97, z), .32, .04, "marble"); m._collide((x, -1.5, z), (.5, 1, .5)); m.cyl(r, (x, -1.97, z), .24, .04, "parts_steel")
    for side in range(12):
        x, z = spoke(side, RW * K - .2, 0)
        if side not in (3, 6, 9): m.light(r, (x * .9 + .3, 2.6, z * .9 + .3), RED if side % 2 else AMBER, 1.7, 5)
        for y, g in ((3.35, "glow_red"),): m.box(r, (*spoke(side, RW * K - .17, 0)[:1], y, spoke(side, RW * K - .17, 0)[1]), (5.0, .035, .02), g, side * 30, shadow=False)
    # Old tiles with the mortuary's number plates
    for side, words in ((1, "GALLERY B"), (11, "GALLERY A"), (4, "GALLERY C"), (8, "GALLERY D")):
        x, z = spoke(side, RW * K - .165, 0); m.text(r, words, x, 2.75, z, side * 30 + 180, "stencil", .2, (.5, .45, .35))
    m.text(r, "MORTUI VIVOS DOCENT", *(lambda q: (q[0], 3.75, q[1]))(spoke(0, RW * K - .165, 0)), "N", "bank", .26, (.7, .6, .42))
    # The stage: a screen with a heartbeat, speakers, the decks
    x, z = spoke(6, R1 * K - .1, 0)
    for side in (5, 7):
        x, z = spoke(side, R1 * K - .1, 0); m.screen(r, x, -.98, z, side * 30 + 180, 2.6, 1.5, "green" if side == 5 else "amber", "NULL", .34)
    for side in (5, 6, 7): m.railing(r, spoke(side, R1 * K + .1, -1.5), spoke(side, R1 * K + .1, 1.5), 0, 1.0, fill="glass")
    for side, al in ((5, -1.1), (7, 1.1), (5, 1.1), (7, -1.1)):
        x, z = spoke(side, R1 * K + .5, al * .95); t = m.made(r, "speaker", x, 0, z, .6, 1.25, .5, side * 30 + 180)
        m.part(r, t, (0, .62, 0), (.6, 1.25, .5), "parts_dark", .03, shadow=True)
        for y, rad in ((.36, .23), (.86, .16)): m.rod(r, (*[t.at(0, .25)[0]], y, t.at(0, .25)[1]), (t.at(0, .27)[0], y, t.at(0, .27)[1]), rad, "gunmetal", sides=20); m.rod(r, (t.at(0, .27)[0], y, t.at(0, .27)[1]), (t.at(0, .28)[0], y, t.at(0, .28)[1]), rad * .4, "parts_steel", sides=14)
    d = m.made(r, "decks", 3, -2, -1.27, 1.7, .86, .5, "S"); m.part(r, d, (0, .42, 0), (1.7, .84, .46), "parts_plates", .03, shadow=True); m.part(r, d, (0, .845, 0), (1.7, .03, .5), "gunmetal"); m.part(r, d, (0, .2, .235), (1.5, .04, .02), "glow_red"); m.tops["decks"] = d.top
    m.text(r, "NULL", 3, -1.52, -1.03, "S", "neon", .34, (2.0, .35, .15), True)
    for s in (-.5, .5): m.cyl(r, (3 + s, d.top + .02, -1.27), .17, .03, "parts_dark"); m.cyl(r, (3 + s, d.top + .04, -1.27), .05, .01, "glow_red")
    # Lighting bars on the catwalk
    for z in (-2.2, 2.6, 7.4): m.rod(r, (-1.6, ROOF + .1, z), (7.4, ROOF + .1, z), .03, "parts_steel"); [m.box(r, (qx, ROOF - .05, z), (.2, .28, .2), "parts_dark", shadow=False) for qx in (-1.2, 3.6, 5.2, 7.0)]
    # ============================ Foyer and cloakroom ============================
    r = "FoyerThings"
    c = m.counter(r, -7.8, 10.05, 2.5, .5, "W", h=1.05, front="parts_plates", top="steel"); m.tops["cloak"] = c.top
    m.sign(r, "CLOAKROOM   4.00 PER ITEM", -8.31, 2.65, 10.05, "W", 1.9, .28, "parts_dark", "bold", .12, (1.5, .5, .3), glow=True)
    m.paper(r, "WE ACCEPT NO LIABILITY FOR\nIMPLANTS LEFT IN POCKETS", -8.31, 1.7, 11.65, "W", .4, .16, "bold", .024)
    m.text(r, "COLD ROOMS\nVIEWING BY APPOINTMENT", -14.84, 2.2, 3.2, "E", "stencil", .16, (.45, .42, .35)); m.vending(r, -14.86, 2.0, "E", words="H2O  0.60", glow="glow_acid", c=GREEN)
    bench(m, r, -14.5, 4.6, "E", 1.6, mat="book_red"); m.pendant(r, -11.5, ROOF - .2, 7.6, .7, RED, 3.4, 7); m.pendant(r, -10.8, ROOF - .2, 3.0, .7, AMBER, 3.4, 7); m.light(r, (-7.6, 2.4, 6.4), AMBER, 1.6, 5)
    for x0, z0, x1, z1 in ((-14.8, 1.2, -14.8, 5.8), (-14.6, 6.15, -9.15, 11.6)): m.rod(r, (x0, ROOF - .3, z0), (x1, ROOF - .3, z1), .025, "glow_red")
    m.sign(r, "TOILETS", -12.2, 2.65, .61, "S", .9, .24, "parts_dark", "bold", .13, (.7, 1.4, .4), glow=True)
    m.sign(r, "18+   ID SCAN AT DOOR\nBAGS WILL BE SEARCHED", -9.55, 1.8, .61, "S", .7, .3, "paper", "bold", .05)
    r = "Cloakroom"
    for x in (-6.3, -5.1):
        zc = 10.6 if x < -5 else 11.1; L = 1.8 if x < -5 else 1.0
        t = m.made(r, "coat rail", x, 0, zc, .5, 1.8, L, "S")
        for s in (-1, 1): m.rod(r, (x, 0, zc + s * L / 2), (x, 1.75, zc + s * L / 2), .02, "parts_steel")
        m.rod(r, (x, 1.75, zc - L / 2), (x, 1.75, zc + L / 2), .018, "parts_steel")
        for i in range(int(L / .13)): m.box(r, (x, 1.2 - (i % 3) * .04, zc - L / 2 + .1 + i * .13), (.44, .95 + (i % 3) * .08, .07), ("jacket", "leather", "canvas", "book_dark", "book_red")[(i * 3 + int(x)) % 5], shadow=False, bevel=.02)
    m.tube(r, -6.2, ROOF - .22, 10.2, 90, 1.2, energy=1.1, reach=5)
    s = m.shelf(r, -3.4, 11.84, "N", 1.6, 1.5, .4); m.tops["lost"] = s.levels[1]; m.prop(r, "vintage_suitcase", *s.at(-.4), "N", s.levels[0], .36, solid=False); m.prop(r, "wooden_bucket_01", *s.at(.45), "N", s.levels[0], .7, solid=False); m.prop(r, "boombox", *s.at(-.45), "N", s.levels[2], .7, solid=False)
    m.paper(r, "LOST PROPERTY\nKEPT 30 DAYS, THEN SOLD", -4.9, 1.75, 11.84, "N", .4, .18, "bold", .028)
    # ============================ Toilets, closet ============================
    r = "ToiletThings"
    for i, z in enumerate((-6.15, -4.85, -3.55, -2.25)):
        t = m.made(r, "toilet", -14.55, 0, z, .38, .8, .6, "E")
        m.part(r, t, (0, .2, .05), (.24, .4, .4), "parts_steel", .04); m.part(r, t, (0, .41, .08), (.36, .05, .46), "parts_steel", .02); m.part(r, t, (0, .66, -.24), (.36, .36, .14), "parts_steel", .03)
    c = m.counter(r, -9.78, -3.2, 3.2, .5, "W", h=.86, front="parts_plates", top="marble"); m.tops["sink"] = c.top
    for z in (-4.2, -3.2, -2.2): m.box(r, (-9.52, 1.6, z), (.8, .8, .02), "mirror", 90, shadow=False); m.cyl(r, (-9.82, .875, z), .17, .02, "parts_dark"); m.rod(r, (-9.6, .87, z), (-9.66, 1.05, z), .014, "parts_steel")
    m.tube(r, -11.6, ROOF - .22, -3.2, 90, 1.4, energy=1.1, reach=6); m.text(r, "L + D  2063", -9.518, 1.35, -.9, "W", "hand", .1, (.5, .08, .05), roll=4); m.text(r, "HE DIDNT BREATHE\nTHE WHOLE SET", -13.36, 1.5, -2.45, "E", "hand", .08, (.08, .08, .07)); m.text(r, "M + N", -13.36, 1.3, -5.1, "E", "hand", .09, (.5, .08, .05))
    r = "ClosetThings"
    m.prop(r, "plastic_broom", -5.6, -4.9, 20); m.prop(r, "wooden_bucket_01", -8.7, -4.8, 0); m.light(r, (-7.6, 2.5, -3.6), AMBER, .7, 4); s = m.shelf(r, -9.29, -2.6, "E", 1.6, 1.9, .4)
    for lv in range(3): m.prop(r, "cardboard_box_01", *s.at(-.35), "E", s.levels[lv], .75, solid=False); m.prop(r, "industrial_pastic_container", *s.at(.35), "E", s.levels[lv], .7, solid=False)
    # ============================ Bar ============================
    r = "Bar"
    c = m.counter(r, 14.7, 4.0, 6.4, .7, "W", h=1.08, front="parts_plates", top="marble"); m.tops["bar"] = c.top; m.part(r, c, (0, .12, .36), (6.2, .04, .02), "glow_amber"); m.part(r, c, (0, 1.0, .37), (6.2, .03, .02), "glow_red")
    for z in (1.4, 2.4, 3.4, 4.6, 5.6, 6.6): stool(m, r, 13.95, z)
    m.box(r, (17.4, 1.3, 4), (6.2, 2.6, .06), "parts_dark", 90, shadow=False)
    for i, y in enumerate((1.05, 1.5, 1.95)): m.box(r, (17.25, y, 4), (6.0, .03, .28), "glass", 90, shadow=False); m.box(r, (17.36, y + .22, 4), (6.0, .02, .02), "glow_amber", 90, shadow=False); bottles(m, r, 17.25, 4, "W", y + .015, 5.8, i)
    m.counter(r, 17.12, 4, 6.0, .55, "W", h=.88, front="gunmetal", top="steel"); m.text(r, "FORMALIN BAR", 17.35, 2.45, 4, "W", "neon", .34, (.9, 1.8, .4), True)
    for z in (1.6, 4, 6.4): m.pendant(r, 14.7, ROOF - .2, z, 1.2, AMBER, 2.0, 4.5)
    r = "Stock"
    for x in (14.0,):
        s = m.shelf(r, x, -3.78, "S", 1.9, 2.1, .45)
        for lv in range(3):
            for i, dx in enumerate((-.6, 0, .6)): m.prop(r, ("plastic_crate_03", "wooden_crate_01", "cardboard_box_01")[(i + lv + int(x)) % 3], *s.at(dx), "S", s.levels[lv], (.8, .6, .8)[(i + lv + int(x)) % 3], solid=False)
    m.tube(r, 15.2, ROOF - .22, -2.0, 0, 1.2, energy=1.1, reach=5); m.prop(r, "Barrel_01", 13.5, -1.0, 0)
    # ============================ Staff corridor and rooms ============================
    r = "StaffThings"
    for x in (-11, -5, 4, 10, 15.5): m.tube(r, x, ROOF - .22, -8.05, 0, 1.3, energy=.95, reach=5.2)
    m.sign(r, "SECURITY", -7.7, 2.4, -9.09, "S", .55, .16, "parts_plates", "bold", .08); m.sign(r, "MANAGEMENT\nKNOCK", 3.35, 1.7, -9.09, "S", .5, .2, "parts_plates", "bold", .06); m.sign(r, "COLD ROOMS\nSTAFF ONLY", -12.05, 1.8, -9.09, "S", .55, .24, "paper", "stencil", .06)
    m.back(r, "korean_fire_extinguisher_01", 7.0, -9.08, "S"); m.paper(r, "THU   NULL\nFRI   NULL\nSAT   NULL\nSUN   NULL   DOUBLE SHOW", -3.6, 1.65, -9.09, "S", .36, .3, "type", .03); m.prop(r, "plastic_crate_03", 16.9, -4.7, 20); m.prop(r, "plastic_crate_03", 16.9, -4.7, 30, .32, solid=False)
    m.pipe(r, [(-12, ROOF - .5, -7.15), (17.3, ROOF - .5, -7.15)], .07, "car_rust")
    r = "SecurityRoom"
    d = desk(m, r, -5.4, -14.6, "N", 2.2, .8, screen=False); m.tops["security"] = d.top; chair(m, r, -5.2, -13.7, "N"); lockers(m, r, -8.48, -12.4, "E", 4)
    for i, w in enumerate(("FLOOR", "DOOR", "COLD ROOM", "NO SIGNAL")): m.screen(r, -6.0 + (i % 2) * .85, 1.45 + (i // 2) * .55, -15.85, "S", .76, .46, "green" if i < 3 else "amber", w, .04)
    m.rack(r, -3.0, -15.84, "S", seed=4); m.tube(r, -5.4, ROOF - .22, -12.4, 0, 1.3, energy=1.0, reach=6); m.prop(r, "plastic_thermos", -6.2, -14.5, 0, d.top)
    r = "Office"
    d = desk(m, r, 2.4, -13.2, "S", 2.2, .95, 0, "marble"); m.tops["office"] = d.top; m.prop(r, "modern_arm_chair_01", 2.4, -14.3, "S"); m.back(r, "sofa_03", 6.29, -12.4, "W", 0, .7); m.box(r, (2.4, .008, -11.6), (4.0, .014, 3.2), "book_red", shadow=False)
    m.prop(r, "desk_lamp_arm_01", 1.6, -13.3, 160, d.top, .65); m.books(r, -2.08, -11.6, "E", 0, 1.8, 2.2, 6); m.pendant(r, 2.4, ROOF - .2, -12.4, .7, WARM, 1.6, 6.5, True); m.prop(r, "potted_plant_02", 5.8, -15.2, 0)
    m.back(r, "fancy_picture_frame_01", 6.29, -14.2, "W", 1.3, 1.3); m.screen(r, -.4, 1.7, -15.84, "S", 1.2, .7, "amber", "BAR TOTAL\n11,482", .11)
    r = "Loading"
    for x, n in ((11.3, 3), (11.9, 2), (12.5, 3), (13.1, 2)):   # beer kegs along the back wall
        for lv in range(n): keg(m, r, x, -15.45, lv * .6)
    keg(m, r, 7.0, -14.2); keg(m, r, 7.0, -13.7)
    s = m.shelf(r, 6.86, -11.6, "E", 2.0, 2.1, .45)
    for lv in range(3):
        for i, dx in enumerate((-.65, 0, .62)): m.prop(r, ("cardboard_box_01", "plastic_crate_03", "industrial_pastic_container")[(i + lv) % 3], *s.at(dx), "E", s.levels[lv], (.8, .75, .65)[(i + lv) % 3], solid=False)
    m.paper(r, "DELIVERIES\n\nTUE  KEGS\nTHU  ICE\nFRI  KEGS, GLASS\n\nCOUNT THEM IN.\nCOUNT THEM OUT.", 13.39, 1.65, -13.9, "W", .34, .44, "type", .032)
    m.pipe(r, [(13.25, ROOF - .3, -9.8), (13.25, ROOF - .3, -15.7), (6.7, ROOF - .3, -15.7)], .06, "parts_steel")
    m.prop(r, "old_military_crate", 12.4, -14.2, 90); m.prop(r, "hand_truck", 7.2, -15.0, "E"); keg(m, r, 12.95, -10.0); keg(m, r, 12.5, -10.0); keg(m, r, 12.95, -10.0, .6); m.prop(r, "plastic_crate_03", 12.8, -12.2, 0); m.prop(r, "plastic_crate_03", 12.8, -12.2, 8, .32, solid=False)
    m.tube(r, 9.8, ROOF - .22, -12.6, 0, 1.6, energy=1.3, reach=7); m.text(r, "BEER IN   EMPTIES OUT", 13.34, 2.2, -12.6, "W", "stencil", .2, (.5, .45, .35))
    m.tube(r, -13.9, ROOF - .3, -12, 90, 1.2, energy=1.0, reach=6)
    # The landing over the cold stairs: where the club keeps what it doesn't use tonight
    r = "Landing"
    m.tube(r, -10.4, ROOF - .22, -12.6, 90, 1.4, energy=1.2, reach=6)
    s = m.shelf(r, -8.98, -13.6, "W", 2.0, 2.1, .45)
    for lv in range(3):
        for i, dx in enumerate((-.65, 0, .62)): m.prop(r, ("cardboard_box_01", "industrial_pastic_container", "plastic_crate_03")[(i + lv * 2) % 3], *s.at(dx), "W", s.levels[lv], (.75, .65, .8)[(i + lv * 2) % 3], solid=False)
    m.prop(r, "plastic_monobloc_chair_01", -9.15, -11.3, 250); m.prop(r, "metal_stool_01", -9.2, -12.2, 0)
    m.prop(r, "plastic_monobloc_chair_01", -9.15, -10.4, "W"); m.prop(r, "old_military_crate", -11.4, -15.2, 0); m.prop(r, "Barrel_01", -9.2, -15.3, 0)
    m.sign(r, "MIND THE STEP\nCOLD ROOMS BELOW", -11.0, 1.8, -15.84, "S", .7, .26, "paper", "bold", .06)
    # ============================ Behind the stage ============================
    r = "BackStage"
    m.light(r, (-.6, -1.6, -4.4), RED, 1.3, 5.5); m.light(r, (7.0, -1.6, -4.4), AMBER, 1.3, 5.5)
    for x, z, k in ((-1.9, -4.2, 60),): m.prop(r, "old_military_crate", x, z, k, C)
    for i in range(5): m.cable(r, (4.6 + i * .12, -.5, -2.9), (6.0 + i * .15, -.6, -6.4), .5 + i * .05, .02)
    m.rack(r, 1.2, -6.66, "S", C, seed=8); m.rack(r, 1.9, -6.66, "S", C, seed=3)
    # ============================ The cold rooms ============================
    r = "ColdThings"
    for x in (-11.5, -5, 1.6, 7, 11.5): m.tube(r, x, H, -8.1, 0, 1.3, energy=.85, reach=5.5)
    m.text(r, "COLD STORE", -.86, C + 2.52, -12.7, "E", "stencil", .18, (.6, .55, .45)); m.text(r, "4 DEGREES\nKEEP DOOR\nCLOSED", -.86, C + 1.5, -14.05, "E", "stencil", .1, (.55, .08, .05))
    for x, z in ((1.6, -11.2), (1.6, -14.4)):
        t = m.made(r, "autopsy table", x, C, z, 2.0, .86, .75, "S"); m.part(r, t, (0, .82, 0), (2.0, .05, .75), "parts_steel", .01, shadow=True); m.part(r, t, (0, .4, 0), (.3, .8, .3), "parts_steel", .02)
        for s in (-1, 1): m.part(r, t, (0, .87, s * .36), (2.0, .05, .03), "parts_steel"); m.part(r, t, (s * .98, .87, 0), (.03, .05, .75), "parts_steel")
    m.tops["slab"] = C + .845; m.prop(r, "boombox", 1.0, -11.2, 20, C + .845, .8); m.light(r, (1.6, -2.2, -12.6), WHITE, 1.3, 6); m.pipe(r, [(-.7, H - .15, -15.6), (3.1, H - .15, -15.6), (3.1, H - .15, -9.6)], .06, "parts_steel")
    m.sign(r, "COLD ROOM 2", .1, C + 2.55, -9.19, "S", 1.0, .2, "parts_plates", "stencil", .11); m.sign(r, "DRESSING ROOM", 5.0, C + 2.5, -9.19, "S", .8, .18, "parts_plates", "bold", .09); m.sign(r, "PLANT", 11, C + 2.5, -9.19, "S", .5, .18, "parts_plates", "stencil", .09)
    m.text(r, "THEATER   VIEWING   COLD ROOMS", -5, C + 1.9, -7.06, "N", "stencil", .13, (.5, .45, .35)); m.prop(r, "hand_truck", -12.4, -7.5, "N", C)
    s = m.shelf(r, -12.84, -11.2, "E", 2.0, 2.1, .45, C)
    for lv in range(3): m.prop(r, "industrial_pastic_container", *s.at(-.55), "E", s.levels[lv], .7, solid=False); m.prop(r, "cardboard_box_01", *s.at(.35), "E", s.levels[lv], .85, solid=False)
    m.tube(r, -12, H, -12.4, 90, 1.2, "glow_amber", AMBER, .8, 5)
    r = "Dressing"
    c = m.counter(r, 6.2, -15.55, 4.0, .55, "S", C, .78, "parts_dark", "steel"); m.tops["dressing"] = c.top
    for x in (5.0, 7.0):
        m.box(r, (x, C + 1.55, -15.83), (1.3, 1.0, .02), "mirror", shadow=False)
        for i in range(5): m.cyl(r, (x - .52 + i * .26, C + 2.12, -15.8), .035, .05, "glow_white")
        m.prop(r, "plastic_monobloc_chair_01", x, -14.7, "N", C)
    # Costumes on a rail, and what is on tonight
    m.rod(r, (3.75, C + 1.85, -14.6), (3.75, C + 1.85, -12.4), .02, "parts_steel")
    for z in (-14.6, -12.4): m.rod(r, (3.75, C, z), (3.75, C + 1.85, z), .02, "parts_steel"); m.box(r, (3.75, C + .03, z), (.5, .04, .05), "parts_dark")
    for i in range(9): m.box(r, (3.75, C + 1.3 - (i % 3) * .05, -14.4 + i * .23), (.46, 1.0 + (i % 3) * .1, .05), ("jacket", "book_red", "canvas", "suit", "book_dark")[i % 5], (i * 37) % 11 - 5, bevel=.02)
    m.paper(r, "RUNNING ORDER\n\n22:00  DOORS\n23:30  NULL, SET 1\n01:30  RESET UNIT\n02:00  NULL, SET 2\n04:00  LIGHTS UP", 8.88, C + 1.6, -13.4, "W", .34, .44, "type", .03)
    m.light(r, (6.2, -2.2, -14.4), WARM, 1.5, 5); m.back(r, "sofa_03", 8.68, -11.6, "W", C, .7)
    r = "Plant"
    t = table(m, r, 9.4, -11.6, 1.8, .8, 90, C); m.tops["repair"] = t.top; m.back(r, "power_box_01", 11.6, -15.84, "S", C + .9); m.pipe(r, [(13.1, C + .3, -10), (13.1, H - .2, -10), (13.1, H - .2, -15.6), (10, H - .2, -15.6), (10, C + .4, -15.6)], .09, "car_rust"); m.cyl(r, (12.5, C + .9, -14.6), .5, 1.8, "gunmetal", solid=True); m.tube(r, 11, H, -12, 0, 1.2, energy=1.0, reach=6)
    m.box(r, (9.4, t.top + .05, -12.0), (.5, .1, .3), "android_shell", 90, bevel=.04); m.rod(r, (9.35, t.top + .05, -11.75), (9.45, t.top + .06, -11.4), .035, "android_joints")
    r = "VaultThings"
    boxes = ((-8.7, -15.1, 0),)
    boxes_wall(m, r, -5.1, -9.755, "N", C, 5.4, 6, ((-1.6, 1.38), (0, 1.38), (1.6, 1.38)))
    t = m.made(r, "slab", -5.6, C, -12.7, 2.2, .86, .9, "S"); m.part(r, t, (0, .43, 0), (2.0, .86, .7), "gunmetal", .03, shadow=True); m.part(r, t, (0, .86, 0), (2.2, .04, .9), "parts_steel", .01); m.tops["vault"] = t.top
    m.light(r, (-7.4, -2.1, -13.8), WHITE, 1.2, 5); m.light(r, (-3.4, -2.1, -12.6), WHITE, 1.2, 5); m.rod(r, (-8.2, H - .08, -9.9), (-2.4, H - .08, -9.9), .02, "glow_white"); m.rod(r, (-8.2, H - .08, -15.6), (-2.4, H - .08, -15.6), .02, "glow_white")
    for z in (-11.6, -13.6): m.pipe(r, [(-6.8, H - .2, z), (-1.3, H - .2, z)], .09, "parts_steel")
