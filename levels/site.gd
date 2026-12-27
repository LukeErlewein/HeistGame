class_name Site
extends Node3D
## A place to rob. Goes on the root of a level and tells the Heist where
## everything is. All sites are always loaded; the job on the board decides
## which one is in play, and only that one is drawn.

@export var title := ""
## What the briefing says about this place.
@export_multiline var briefing := ""
## The inside of the building, where the fuse box switches the lights off.
@export var inside := AABB(Vector3(-15.95, -3.3, -8.95), Vector3(21.9, 9.7, 15.85))
@export_group("Every site has these")
## One spot per player slot, by the van.
@export var spawn_points: Node3D
@export var escape_zone: Node3D
@export var safe: Node3D
@export var code_note: Node3D
@export var safe_key: Node3D
@export var shutter: Node3D
@export var security_panel: Node3D
@export var alarm_lights: Node3D
@export var patrol_routes: Node3D
@export var police_spawns: Node3D
## One spot per player slot.
@export var arrest_spots: Node3D
@export_group("Some have these")
@export var gun_cabinet: Node3D
@export var roof_hatch: Node3D
## Loud music that covers what the crew does.
@export var party: Party


## How far sounds carry at a point: 1 is normal, less is where it is loud.
func hush_at(point: Vector3) -> float:
	return party.cover if party and party.is_on() and party.is_loud(point) else 1.0


## Whether anyone may be here, as far as the guards are concerned.
func is_public(point: Vector3) -> bool:
	var zones := get_node_or_null("Zones")
	if zones == null:
		return false
	var inside := zones.get_children().filter(func(zone: Zone) -> bool: return zone.contains(point))
	return inside.is_empty() or inside.any(func(zone: Zone) -> bool: return zone.kind == Zone.Kind.PUBLIC)
