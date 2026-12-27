extends Node3D
## Put on a scene full of small static pieces. When the level loads, it joins
## the pieces of each room (each child node) that share a material into one
## mesh, which is much faster to draw. In the editor nothing changes, so every
## piece can still be moved. Skips anything transparent, animated or from
## another scene, such as the furniture in assets/props. Small furniture stops
## casting shadows, which nobody misses.

## Furniture smaller than this, in meters, casts no shadow.
@export var smallest_shadow := 0.75
## Small furniture is not drawn from farther away than this.
@export var farthest_small := 32.0


func _ready() -> void:
	for room in get_children():
		if room.get_script() == null and room.scene_file_path.is_empty():
			_merge(room)
			_drop_small_shadows(room)


func _drop_small_shadows(room: Node) -> void:
	for thing in room.get_children():
		if thing.scene_file_path.begins_with("res://assets/props/"):
			for piece: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
				if piece.get_aabb().get_longest_axis_size() < smallest_shadow:
					piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					piece.visibility_range_end = farthest_small


func _merge(room: Node) -> void:
	var piles := {}
	_collect(room, piles)
	for key: Array in piles:
		var pieces: Array = piles[key]
		if pieces.size() < 2:
			continue
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece: MeshInstance3D in pieces:
			tool.append_from(piece.mesh, 0, global_transform.affine_inverse() * piece.global_transform)
		var merged := MeshInstance3D.new()
		merged.name = "Merged"
		merged.mesh = tool.commit()
		merged.material_override = key[0]
		merged.cast_shadow = key[1]
		add_child(merged)
		for piece: MeshInstance3D in pieces:
			piece.mesh = null


func _collect(node: Node, piles: Dictionary) -> void:
	for child in node.get_children():
		if child.get_script() != null or not child.scene_file_path.is_empty():
			continue
		var piece := child as MeshInstance3D
		if piece and piece.visible and piece.mesh and piece.mesh.get_surface_count() == 1 \
				and piece.get_groups().is_empty():
			var material := piece.get_active_material(0)
			var see_through: bool = material is BaseMaterial3D \
					and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			if material and not see_through:
				var key := [material, piece.cast_shadow]
				if key not in piles:
					piles[key] = []
				piles[key].append(piece)
		_collect(child, piles)
