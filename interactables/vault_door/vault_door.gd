class_name VaultDoor
extends StaticBody3D
## The vault. The Safecracker cracks it by feel, the Grifter talks it open, the
## Hacker opens it from the cameras, and whoever gets in another way pulls the
## release on the inside. Anyone can set up the drill, which is slow and loud,
## and jams until someone gives it a kick.
## The host owns everything here; the synchronizer sends it to everyone.

# Host only.
signal charge_planted(target: Node3D, where: Vector3)

enum Drill { NONE, RUNNING, JAMMED }

const OPEN_ANGLE := deg_to_rad(-112.0)

## Seconds of drilling, without the jams.
@export var drill_time := 50.0
@export var drill_noise := 9.0
@export var jams := 2

@export_group("Network")
@export var open := false:
	set(value):
		if value and not open:
			Sound.play_at(&"vault_open", global_position)
		open = value
		_apply()
@export var drill := Drill.NONE:
	set(value):
		if value == Drill.JAMMED and drill == Drill.RUNNING:
			Sound.play_at(&"drill_jam", global_position)
		drill = value
		_apply()
@export var percent := 0

## Set by the Heist.
var heist: Node

var _drilled := 0.0
var _noise_in := 0.0
var _jam_at: Array[float] = []
var _loop: AudioStreamPlayer3D

@onready var interactable: Interactable = $Interactable
@onready var collider: CollisionShape3D = $Collider
@onready var hinge: Node3D = $Hinge
@onready var link: NavigationLink3D = $Link
@onready var rig: Node3D = $Drill
@onready var sparks: GPUParticles3D = $Drill/Sparks
@onready var readout: Label3D = $Drill/Readout


func _ready() -> void:
	_loop = Sound.loop(&"drill_loop", rig)
	var combination := UseOption.new()
	combination.id = &"combination"
	combination.prompt = "Enter the combination"
	combination.hold_time = 2.5
	var release := UseOption.new()
	release.id = &"release"
	release.prompt = "Pull the emergency release"
	release.hold_time = 1.0
	var options := interactable.options.filter(func(o: UseOption) -> bool: return o.id not in [&"hack", &"pry"])
	for i in options.size():
		if options[i].id == &"crack":
			options[i] = options[i].duplicate()
			options[i].dial = 4
	options.push_front(combination)
	options.push_front(release)
	options.append(voice_option())
	interactable.options = options
	interactable.condition = _can_use
	interactable.interacted.connect(_on_interacted)
	_apply()


func _process(delta: float) -> void:
	hinge.rotation.y = move_toward(hinge.rotation.y, OPEN_ANGLE if open else 0.0, 1.3 * delta)
	if drill == Drill.NONE:
		return
	readout.text = "%d%%" % percent if drill == Drill.RUNNING else "JAMMED"
	readout.modulate = Color(1, 0.72, 0.36) if drill == Drill.RUNNING else Settings.warning_color(1.0)
	rig.rotation.z = randf_range(-0.012, 0.012) if drill == Drill.RUNNING else 0.0
	if multiplayer.is_server() and drill == Drill.RUNNING:
		_work(delta)


## What the Grifter says to a lock that knows its master's voice.
static func voice_option() -> UseOption:
	var option := UseOption.new()
	option.id = &"voice"
	option.key = &"gear"
	option.prompt = "Speak in the boss's voice"
	option.hold_time = 2.5
	option.roles.assign([&"grifter"])
	option.hands = UseOption.Hands.TYPE
	return option


## For the Hacker in the cameras.
func net_info() -> Dictionary:
	return {} if open else {"name": "VAULT DOOR", "does": "run the bolts back", "time": 16.0, "at": to_global(Vector3(0, 1.2, 0.3))}


func net_use(_player: Node3D, _camera: Node3D) -> void:
	drill = Drill.NONE
	open = true


func reset() -> void:
	open = false
	drill = Drill.NONE
	percent = 0
	_drilled = 0.0
	_jam_at.clear()


## Host only. A breaching charge went off.
func blast() -> void:
	open = true


func _work(delta: float) -> void:
	_drilled += delta * (2.0 if heist.has_prep(&"drill") else 1.0)
	percent = int(_drilled / drill_time * 100.0)
	_noise_in -= delta
	if _noise_in <= 0.0:
		_noise_in = 1.5
		get_tree().call_group("ears", "hear", global_position, drill_noise)
	if _drilled >= drill_time:
		drill = Drill.NONE
		open = true
	elif not _jam_at.is_empty() and _drilled >= _jam_at[0]:
		_jam_at.pop_front()
		drill = Drill.JAMMED


func _apply() -> void:
	if not is_node_ready():
		return
	interactable.enabled = not open
	collider.set_deferred("disabled", open)
	link.enabled = open
	rig.visible = drill != Drill.NONE
	sparks.emitting = drill == Drill.RUNNING
	if _loop.playing != (drill == Drill.RUNNING):
		_loop.playing = drill == Drill.RUNNING


func _can_use(player: Node3D, option: StringName) -> bool:
	if heist.has_charge_on(self):
		return false
	var inside := to_local(player.global_position).z < 0.0
	if option == &"release" or inside:
		return option == &"release" and inside
	match option:
		&"voice":
			return heist.voice
		&"combination":
			return heist.vault_story() != &""
		&"unjam":
			return drill == Drill.JAMMED
		&"drill":
			return drill == Drill.NONE
		&"charge":
			return not heist.charge_used
	return true


func _on_interacted(player: Node3D, option: StringName) -> void:
	match option:
		&"combination":
			heist.use_story(heist.vault_story())
			open = true
		&"charge":
			charge_planted.emit(self, to_global(Vector3(-0.1, 1.2, 0.36)))
		&"drill":
			_drilled = 0.0
			_jam_at.clear()
			for i in (0 if heist.has_prep(&"drill") or player.role_id() == &"safecracker" else jams):
				_jam_at.append(drill_time * (i + randf_range(0.35, 0.85)) / jams)
			drill = Drill.RUNNING
		&"unjam":
			drill = Drill.RUNNING
		_:
			drill = Drill.NONE
			open = true
