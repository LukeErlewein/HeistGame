extends Node3D
## The crew fund as a pile of cash on a pallet. It grows as you earn.

const PER_STACK := 1500
const MOST := 130
const ACROSS := 5
const DEEP := 4

var _stacks: MultiMeshInstance3D
var _bands: MultiMeshInstance3D
var _shown := -1


func _ready() -> void:
	_stacks = _make(Vector3(0.23, 0.085, 0.17), preload("res://assets/surfaces/cash.tres"))
	_bands = _make(Vector3(0.045, 0.088, 0.174), preload("res://assets/surfaces/paper.tres"))


func show_money(amount: int) -> void:
	var count := clampi(ceili(amount / float(PER_STACK)), 0, MOST)
	if count != _shown:
		_shown = count
		_stacks.multimesh.visible_instance_count = count
		_bands.multimesh.visible_instance_count = count


func _make(size: Vector3, material: Material) -> MultiMeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = MOST
	var chance := RandomNumberGenerator.new()
	chance.seed = 7
	for i in MOST:
		var layer := i / (ACROSS * DEEP)
		var column := i % ACROSS
		var row := (i / ACROSS) % DEEP
		var at := Vector3((column - 2) * 0.245, 0.19 + layer * 0.087, (row - 1.5) * 0.19)
		at += Vector3(chance.randf_range(-0.008, 0.008), 0, chance.randf_range(-0.008, 0.008))
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, chance.randf_range(-0.09, 0.09)), at))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	add_child(shown)
	return shown
