"""The scene a map is played in: the Site, its doors, loot, guards and people."""
from kit import *

DOOR, CASE, CAMERA, GUARD = ("interactables/locked_door/locked_door.tscn", "interactables/loot_case/loot_case.tscn", "interactables/security_camera/security_camera.tscn", "npcs/guards/guard.tscn")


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


def beacons(m, points):
    """Red lights that turn during an alarm."""
    m.s.node("AlarmLights", "Node3D", ".", {"visible": False, "script": m.s.res("heist/alarm_lights.gd", "Script")})
    for p in points:
        m.s.node("Beacon", "OmniLight3D", "AlarmLights", {"transform": Raw(xform(p)), "light_color": Raw(color(RED)), "light_energy": 2.4, "omni_range": 7.0})


def site(name, title, briefing, inside, folder, scenes, parts, navmesh):
    """A Level with its scenes, its navigation and the paths every Site has."""
    m = Level(name, title, briefing, inside, {"spawn_points": "SpawnPoints", "escape_zone": "EscapeZone", "safe": "Safe", "code_note": "CodeNote", "safe_key": "SafeKey", "shutter": "BackShutter", "security_panel": "SecurityPanel",
              "alarm_lights": "AlarmLights", "patrol_routes": "PatrolRoutes", "police_spawns": "PoliceSpawns", "arrest_spots": "ArrestSpots", **parts})
    m.moon()
    for f in scenes: m.s.node(f.title().replace("_", ""), None, ".", {}, instance=m.s.res("levels/%s/%s.tscn" % (folder, f), "PackedScene"))
    m.s.node("Navigation", "NavigationRegion3D", ".", {"navigation_mesh": m.s.res("levels/%s/%s" % (folder, navmesh), "NavigationMesh")})
    return m


def van(m, r, x, z):
    """The crew's van, its nose to the east."""
    m.put("Getaway", "levels/shared/getaway_van.tscn", (x, 0, z), 0)
    m._collide((x - .5, 1.375, z), (3.4, 2.05, 2)); m._collide((x + 1.75, .825, z), (1.1, .95, 2))
    m.made(r, "getaway van", x, .3, z, 5.2, 2.2, 2.1, "S", solid=False)


def by_the_van(m, x, z, side):
    """Where the crew starts, the way out, and the winch. x, z as in van()."""
    m.spots("SpawnPoints", [(x - 5.0, .05, z + side * 3, "N" if side > 0 else "S"), (x - 3.6, .05, z + side * 3, "N"), (x - 5.0, .05, z + side * 1.8, "N"), (x - 6.2, .05, z + side * 2.2, "N")])
    m.put("EscapeZone", "heist/escape_zone.tscn", (x - 3.6, .02, z))
    m.put("Winch", "interactables/winch/winch.tscn", (x + 2.65, .62, z), "E")
