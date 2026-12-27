extends HBoxContainer
## Pick a main weapon, a sidearm and a gadget. Lists what your role may carry
## and shows whatever the mouse is on.

const TITLES: Array[String] = ["MAIN WEAPON", "SIDEARM", "GADGET"]
## How wide and high the thing on show may be, in meters.
const FIT := Vector2(0.95, 0.44)

@export var heist: Node

var _role := &"?"
var _buttons := {}
var _shown: StringName
var _model: Node3D

@onready var lists: VBoxContainer = $Lists
@onready var stage: Node3D = %Stage
@onready var title: Label = %WeaponName
@onready var about: Label = %WeaponAbout
@onready var stats: GridContainer = %WeaponStats


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var me := multiplayer.get_unique_id()
	var role: StringName = heist.roles.get(me, Roles.NONE)
	if role != _role:
		_role = role
		_list(role)
		_show(heist.loadout_of(me)[0])
	var carried: Array[StringName] = heist.loadout_of(me)
	for id: StringName in _buttons:
		_buttons[id].set_pressed_no_signal(id in carried)
	stage.rotation.y += delta * 0.7


func _list(role: StringName) -> void:
	_buttons.clear()
	for old in lists.get_children():
		old.queue_free()
	for slot in Weapon.Slot.size():
		var heading := Label.new()
		heading.text = TITLES[slot]
		heading.add_theme_font_size_override("font_size", 13)
		heading.modulate = Color(1, 0.72, 0.36)
		lists.add_child(heading)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 8)
		lists.add_child(row)
		for id in Weapons.choices(role, slot):
			var weapon := Weapons.find(id)
			var button := Button.new()
			button.text = weapon.display_name + ("  *" if weapon.roles else "")
			button.toggle_mode = true
			button.custom_minimum_size = Vector2(136, 40)
			button.add_theme_font_size_override("font_size", 15)
			button.pressed.connect(func() -> void:
				heist.choose_weapon(id)
				_show(id))
			button.mouse_entered.connect(_show.bind(id))
			button.focus_entered.connect(_show.bind(id))
			row.add_child(button)
			_buttons[id] = button
	var note := Label.new()
	note.text = "* Only your role can carry this."
	note.add_theme_font_size_override("font_size", 12)
	note.modulate.a = 0.7
	lists.add_child(note)


func _show(id: StringName) -> void:
	if id == _shown:
		return
	_shown = id
	var weapon := Weapons.find(id)
	title.text = weapon.display_name
	about.text = weapon.description
	if _model:
		_model.queue_free()
	var scene: PackedScene = weapon.model if weapon.model else heist.GEAR[weapon.gear]
	_model = _only_looks(scene.instantiate())
	stage.add_child(_model)
	stage.rotation.y = 1.1
	# Fit whatever it is in the window.
	var box := AABB()
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var part := (_model.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		box = part if not box.has_volume() else box.merge(part)
	var wide := maxf(Vector2(box.size.x, box.size.z).length(), 0.3)
	var size := minf(FIT.x / wide, FIT.y / maxf(box.size.y, 0.05))
	_model.scale = Vector3.ONE * size
	_model.position = -box.get_center() * size
	for old in stats.get_children():
		old.queue_free()
	if weapon.slot == Weapon.Slot.GADGET:
		_stat("Amount", weapon.uses / 3.0)
		return
	_stat("Damage", 1.0 if weapon.stun_time >= 25.0 else maxf(weapon.damage * weapon.pellets / 130.0, weapon.stun_time / 25.0))
	_stat("Speed", minf(0.09 / weapon.fire_time, 1.0) if weapon.automatic else minf(0.12 / weapon.fire_time, 1.0))
	_stat("Accuracy", 1.0 - weapon.spread / 4.2)
	_stat("Ammo", (weapon.magazine + weapon.spare) / 240.0)
	_stat("Noise", weapon.noise / 50.0)


## A copy of the meshes only, so a bomb on show never goes off.
func _only_looks(thing: Node3D) -> Node3D:
	var copy := Node3D.new()
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var at := mesh.transform
		var above := mesh.get_parent()
		while above != thing:
			at = above.transform * at
			above = above.get_parent()
		if mesh.name != &"Flash":
			var same := MeshInstance3D.new()
			same.mesh = mesh.mesh
			same.transform = at
			copy.add_child(same)
	thing.free()
	return copy


func _stat(words: String, part: float) -> void:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", 13)
	stats.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = clampf(part, 0.02, 1.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(190, 8)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats.add_child(bar)
