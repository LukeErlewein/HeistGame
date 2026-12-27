"""Everything at Ozmo's that does something. Makes pawn_shop.tscn."""
from kit import *
from ozmo_shell import U, W, B

DOOR, LOCKED, CASE, CAMERA, GUARD = ("interactables/locked_door/locked_door.tscn",) * 2 + ("interactables/loot_case/loot_case.tscn", "interactables/security_camera/security_camera.tscn", "npcs/guards/guard.tscn")


class Level(Map):
    """The scene with the Site on its root."""

    def __init__(self, name, title, briefing, inside, paths, extra=None):
        super().__init__(name)
        props = {"title": title, "briefing": briefing, "inside": Raw("AABB(%s)" % ", ".join(n(v) for v in inside))}
        props.update({k: Raw('NodePath("%s")' % v) for k, v in paths.items()})
        self.s = Scene(name, "levels/site.gd", props, ("navigation_source",), tuple(paths))

    def moon(self):
        """The faint light of the whole city."""
        self.s.node("CityGlow", "DirectionalLight3D", ".", {"transform": Raw("Transform3D(0.788, 0.4851, -0.379, 0, 0.6157, 0.788, 0.6157, -0.621, 0.4851, 0, 0, 0)"), "light_color": Raw("Color(0.5, 0.72, 0.85, 1)"), "light_energy": 1.7, "shadow_enabled": True})

    def group(self, name): return self.s.node(name, "Node3D", ".", {})

    def spots(self, group, points, parent="."):
        """Markers: (x, y, z) or (x, y, z, face)."""
        g = self.s.node(group, "Node3D", parent, {})
        g = g if parent == "." else g
        for p in points: self.s.node("Spot1", "Marker3D", g, {"transform": Raw(xform(p[:3], basis(yaw(p[3] if len(p) > 3 else "S"))))})
        return g

    def zone(self, kind, x0, y0, z0, x1, y1, z1, name="Zone"):
        self.s.node(name, "Node3D", "Zones", {"transform": Raw(xform(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))), "script": self.s.res("levels/zone.gd", "Script"), "kind": kind, "size": (float(x1 - x0), float(y1 - y0), float(z1 - z0))})

    def case(self, name, contents, title, p, face="S"):
        """p is where its middle stands; y is the surface under it."""
        self.put(name, CASE, (p[0], p[1] + .18, p[2]), face, {"contents": contents, "title": title}, parent="LootCases")

    def camera(self, name, p, look, **props):
        """A camera at p that looks toward the point `look`."""
        self.put(name, CAMERA, p, math.degrees(math.atan2(look[0] - p[0], look[1] - p[2])) + 180, props, parent="Cameras")

    def clue(self, what, look, p, face="S"):
        self.put("Clue_" + what, "story/clue/clue.tscn", p, face, {"clue": Raw('&"%s"' % what), "look": look}, parent="Story")

    def person(self, name, spots, coat, trousers, wears, kind=0, boss=False, dances=False):
        self.put(name, "npcs/civilians/customer/customer.tscn", (0, 0, 0), "S", {"kind": kind, "coat": Raw(color(coat)), "trousers": Raw(color(trousers)), "spots": Raw('NodePath("../../%s")' % spots),
            "exit": Raw('NodePath("../../Exit")'), "wears": wears, **({"boss": True} if boss else {}), **({"dances": True} if dances else {})}, parent="People/Customers", paths=("spots", "exit"))

    def breach(self, name, kind, p, face, size, **props):
        self.put(name, "interactables/breach/breach.tscn", p, face, {"kind": kind, "size": tuple(map(float, size)), **props}, parent="WaysIn")

    def laser(self, name, p, face, beams, width, off=0.0):
        self.put(name, "interactables/laser_gate/laser_gate.tscn", p, face, {"beams": Raw("Array[float]([%s])" % ", ".join(n(b) for b in beams)), "width": float(width), "off_time": float(off)}, parent="Lasers")

    def sound(self, name, what, p, every, softer, calm=False):
        self.s.node(name, "Node3D", "Sounds", {"transform": Raw(xform(p)), "script": self.s.res("levels/sound_spot.gd", "Script"), "sound": Raw('&"%s"' % what), "every": float(every), "softer": float(softer), "calm_only": calm})

    def routes(self, name, lists):
        g = self.group(name)
        for i, pts in enumerate(lists): self.spots("Route%d" % (i + 1), pts, g)


WALL, GRATING, DUCT = 0, 1, 2


def play(tops):
    paths = {k: v for k, v in (("spawn_points", "SpawnPoints"), ("escape_zone", "EscapeZone"), ("safe", "Safe"), ("code_note", "CodeNote"), ("safe_key", "SafeKey"), ("shutter", "BackShutter"),
             ("security_panel", "SecurityPanel"), ("alarm_lights", "AlarmLights"), ("patrol_routes", "PatrolRoutes"), ("police_spawns", "PoliceSpawns"), ("arrest_spots", "ArrestSpots"), ("gun_cabinet", "GunCabinet"), ("roof_hatch", "RoofHatch"))}
    m = Level("PawnShop", "Ozmo's Pawn", "- Other loot: the gun cabinet, the clinic, the till, the workshop, the apartment upstairs.\n- Ozmo sleeps upstairs. Loud noises wake him, and he calls the police.",
              (-13.9, -3.7, -13.5, 23.0, 10.3, 21.6), paths)
    s = m.s
    m.moon()
    s.node("Shell", None, ".", {}, instance=s.res("levels/pawn_shop/shell.tscn", "PackedScene"))
    s.node("Outside", None, ".", {}, instance=s.res("levels/pawn_shop/outside.tscn", "PackedScene"))
    s.node("City", None, ".", {}, instance=s.res("levels/pawn_shop/far_city.tscn", "PackedScene"))
    s.node("Navigation", "NavigationRegion3D", ".", {"navigation_mesh": s.res("levels/pawn_shop/pawn_shop_navmesh.tres", "NavigationMesh")})
    m.spots("SpawnPoints", [(-2.6, .05, -14.6, "N"), (-1.2, .05, -14.6, "N"), (-2.6, .05, -15.8, "N"), (-3.8, .05, -15.4, "N")])
    m.put("EscapeZone", "heist/escape_zone.tscn", (-1.2, .02, -17.6))
    m.put("Winch", "interactables/winch/winch.tscn", (5.05, .62, -17.6), "E", groups=("winches", "heist_extras"))
    m.put("Safe", "interactables/safe/safe.tscn", (-2.35, .62, -5.42), "S")
    m.put("BackShutter", "interactables/shutter/shutter.tscn", (4.3, 1.12, -9.5))
    m.put("SecurityPanel", "interactables/security_panel/security_panel.tscn", (3.2, 1.5, -6.2), "S", {"shutter": Raw('NodePath("../BackShutter")')}, paths=("shutter",))
    m.put("GunCabinet", "interactables/gun_cabinet/gun_cabinet.tscn", (.95, .97, -1.14), "S")
    m.put("RoofHatch", "interactables/roof_hatch/roof_hatch.tscn", (3.05, 6.55, -8.25))
    m.spots("CodeSpots", [(-1.68, tops["nightstand"] + .04, -5.62), (-2.55, tops["kitchen"] + .04, -4.62), (7.9, tops["study"] + .04, -1.85)])
    m.put("CodeNote", "interactables/code_note/code_note.tscn", (0, 0, 0), "S", {"spots": Raw('NodePath("../CodeSpots")')}, paths=("spots",))
    m.put("FuseBox", "interactables/fuse_box/fuse_box.tscn", (-4.25, 1.6, -2.4), "W")
    # --- Each role's own way in ---
    m.group("WaysIn")
    m.breach("WeakWall", WALL, (-.5, B, -9.93), "N", (1.6, 2.2, .44), by_winch=True, surface=s.res("assets/surfaces/brick_old.tres", "Material"))
    m.breach("YardDuct", DUCT, (-3.55, 1.5, -9.5), "N", (.9, 1.16, .2), by_hand=False, walkable=False)
    m.breach("OfficeDuct", DUCT, (-3.0, 0, -2.4), "E", (.9, 1.16, .16), by_hand=False, walkable=False)
    m.breach("StoreDuct", DUCT, (-3.0, 0, -8.4), "E", (.9, 1.16, .16), by_hand=False, walkable=False)
    m.put("YardSocket", "interactables/net_socket/net_socket.tscn", (.6, 1.25, -9.66), "N", parent="WaysIn")
    m.put("BreakSocket", "interactables/net_socket/net_socket.tscn", (-9.59, 1.25, .35), "E", parent="WaysIn")
    m.put("BasementSocket", "interactables/net_socket/net_socket.tscn", (-8.0, B + 1.25, -5.09), "S", parent="WaysIn")
    # --- Doors and the vault ---
    m.group("Doors")
    m.put("SideDoor", DOOR, (-6.7, 0, -5.0), "N", parent="Doors")
    m.put("DrainDoor", DOOR, (9.9, 0, -12.2), "E", parent="Doors")
    m.put("VaultDoor", "interactables/vault_door/vault_door.tscn", (-.9, B, -3.1), "S", parent="Doors")
    m.group("Lasers")
    m.laser("LaserLow", (-5.35, B, -3.0), "S", (.3, .45), 1.7)
    m.laser("LaserPulse", (-4.0, B, -1.8), "E", (.35, .8, 1.3), 2.35, 1.7)
    m.laser("LaserHigh", (-2.6, B, -1.8), "E", (1.3, 1.5), 2.35)
    # --- Loot ---
    m.group("LootCases")
    m.case("Hands", "the chrome hands", "Implant Case", (8.35, .76, -4.95))
    m.case("Chips", "the memory chips", "Memory Chips", (2.9, .985, 4.7))
    m.case("Till", "the till money", "Till", (.9, 1.04, 1.86), "N")
    m.case("Strongbox", "the savings", "Strongbox", (.9, U, -9.1))
    m.case("JewelryBox", "the heirlooms", "Jewelry Case", (5.2, U, -4.35), "S")
    m.case("PartsCase", "the stolen parts", "Android Parts", (-4.55, W, 5.45), "W")
    m.case("Gold", "the gold", "Gold", (-.6, tops["vault"], -6.6))
    m.case("Bearer", "the bearer chips", "Bearer Chips", (-3.4, B, -9.3))
    m.case("Relic", "the relic", "Sealed Case", (1.25, B, -9.3))
    # --- Cameras ---
    m.group("Cameras")
    m.camera("Shop", (8.7, 2.9, -1.2), (1, 4.5))
    m.camera("Hall", (3.25, 2.7, -1.85), (5.5, -9))
    m.camera("Workshop", (-12.9, 2.5, 7.5), (-6, 2))
    m.camera("Vault", (2.3, -1.45, -.85), (-2.4, -2.6))
    m.camera("Yard", (-3.9, 3.4, -9.8), (4, -14))
    # --- Guards ---
    m.routes("PatrolRoutes", [[(1, .1, 6.2), (-2.4, .1, 3.2), (2.3, .1, -.3), (3.8, .1, -3.4), (0, .1, -2.4)], [(6.5, .1, 3.2), (3.8, .1, -6.4), (6.6, .1, -8), (1.6, .1, -7.8)], [(1, .1, 6.2), (5.3, .1, -3.4), (3.8, .1, -7.0), (5.0, .1, .6)]])
    m.routes("PatrolRoutesWest", [[(-8.6, W + .1, 3.2), (-11.0, W + .1, 4.0), (-6.5, .1, -3.2), (-9, .1, -4.2)], [(-6.3, W + .1, 5.2), (-10.6, W + .1, 2), (-9.0, B + .1, -4.2), (-7.4, B + .1, -7.4), (-10.6, B + .1, -4.4)], [(-6.2, .1, -.4), (-9.0, W + .1, 4.6), (-5.6, W + .1, 3.4), (-10.8, .1, -4.2)]])
    for name, p, routes in (("Guard", (1, .1, 6.2), "PatrolRoutes"), ("GuardWest", (-8.6, W + .1, 3.2), "PatrolRoutesWest")):
        m.put(name, GUARD, p, "S", {"routes": Raw('NodePath("../%s")' % routes)}, paths=("routes",))
    m.put("SafeKey", "interactables/safe_key/safe_key.tscn", (0, 0, 0), "S", {"guard": Raw('NodePath("../Guard")')}, paths=("guard",))
    m.put("Ozmo", "npcs/civilians/ozmo/ozmo.tscn", (-1.5, U, -7.2), "S", {"phone": Raw('NodePath("../OzmoPhone")')}, paths=("phone",))
    s.node("OzmoBed", "Marker3D", ".", {"transform": Raw(xform((-2.95, U + .72, -7.3)))})
    s.node("OzmoPhone", "Marker3D", ".", {"transform": Raw(xform((1.3, U, -4.35)))})
    m.spots("PoliceSpawns", [(-24, .1, 9.8), (27, .1, 9.8)])
    m.spots("ArrestSpots", [(1.0 + i * 1.1, .1, 10.0, "S") for i in range(4)])
    # Red lights that turn during an alarm
    s.node("AlarmLights", "Node3D", ".", {"visible": False, "script": s.res("heist/alarm_lights.gd", "Script")})
    for p in ((2, 5.6, 3.5), (3.8, 2.7, -5), (-8, 2.6, 4), (-7, 2.7, -2), (-1, -1.5, -2)):
        s.node("Beacon", "OmniLight3D", "AlarmLights", {"transform": Raw(xform(p)), "light_color": Raw(color(RED)), "light_energy": 2.4, "omni_range": 7.0})
    # --- Who may be where ---
    m.group("Zones")
    m.zone(1, -13.9, -4, -9.6, 9.1, 9, 8.1, "Building")
    m.zone(1, -9.2, -4, -13.6, 10.1, 2.7, -9.6, "Drain")
    m.zone(0, -4, -.5, 2.25, 9.2, 2.6, 8.4, "ShopFloor")
    # --- People ---
    m.group("People")
    m.spots("ShopSpots", [(-2.6, .05, 5.6, "W"), (-.9, .05, 5.6, "N"), (2.9, .05, 5.7, "N"), (2.0, .05, 2.8, "N"), (-1.0, .05, 2.8, "N"), (5.0, .05, 4.7, "W")], "People")
    m.spots("ClerkSpots", [(1.75, .05, 1.0, "S"), (-1.0, .05, 1.0, "S"), (3.2, .05, 1.05, "S")], "People")
    s.node("Exit", "Marker3D", "People", {"transform": Raw(xform((-22.5, .05, 10.4)))})
    s.node("Customers", "Node3D", "People", {})
    m.person("Clerk", "ClerkSpots", (.16, .2, .15), (.08, .08, .09), "b", 1, boss=True)
    m.person("Visitor1", "ShopSpots", (.42, .2, .13), (.1, .1, .12), "a", 1)
    m.person("Visitor2", "ShopSpots", (.2, .25, .2), (.2, .17, .13), "c", 0)
    # --- The story ---
    m.group("Story")
    m.put("Uniform", "interactables/disguise/disguise.tscn", (-9.59, 1.35, -2.75), "E", parent="Story")
    m.clue("o_letter", "Paper", (-1.0, tops["desk"], -3.42), 12)
    m.clue("o_words", "Tape", (-7.1, .765, -1.08), 80)
    m.clue("o_doctor", "Paper", (7.9, .765, -4.82), -10)
    m.clue("o_card", "Paper", (-8.15, W + .925, 1.6), 10)
    m.clue("o_photo", "Photo", (8.0, tops["study"], -1.75), 180)
    m.clue("o_ledger", "Paper", (.1, tops["vault"], -6.45), -10)
    m.clue("o_ticket", "Paper", (1.35, tops["coffee"] + .004, -3.15), 80)
    m.clue("o_android", "Paper", (-6.5, W + .865, 4.45), 8)
    m.clue("o_lullaby", "Tape", (-8.3, B + .75, -9.05), 160)
    m.spots("FrontPosts", [(3.2, .1, 6.2), (6.0, .1, 4.8), (.8, .1, 6.2)], "Story")
    m.put("Intercom", "story/lead_prop/lead_prop.tscn", (3.12, 1.45, -4.62), "E", {"story": Raw('&"courier"'), "effect": 0, "prompt": "Say the pickup code", "look": "Intercom", "seconds": 55.0, "posts": Raw('NodePath("../FrontPosts")')}, parent="Story", paths=("posts",))
    m.put("TapePlayer", "story/lead_prop/lead_prop.tscn", (-.45, U + 1.0, -9.1), "S", {"story": Raw('&"lullaby"'), "effect": 1, "prompt": "Play the tape", "look": "Player"}, parent="Story")
    m.group("Sounds")
    m.sound("Hum", "hum_loop", (2, 2.8, 2), 1, -6); m.sound("Phone", "phone_ring", (-.4, 1, -3.8), 80, -4, True); m.sound("Drip", "hum_loop", (-2, -1.4, -11.7), 1, -10)
    return m
