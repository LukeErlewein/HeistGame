extends CharacterBody3D
## Ozmo sleeps above the shop. Noise wakes him up, and then he runs to the
## phone and calls the police. Threaten him to stop him, tie him up to be done
## with it. The host thinks; the rest follows from `state` and `way`.

## Host only.
signal trouble(amount: float)

enum State { ASLEEP, WAKING, RUNNING, CALLING, SCARED, TIED, FAINTED }

const WORDS := {
	State.ASLEEP: "z z z", State.WAKING: "?", State.RUNNING: "!", State.CALLING: "Calling the police",
	State.SCARED: "Don't shoot!", State.TIED: "", State.FAINTED: "",
}
const SOUNDS := {
	State.WAKING: &"ozmo_huh", State.RUNNING: &"ozmo_yell", State.SCARED: &"ozmo_whimper", State.FAINTED: &"body_fall",
}
const ARMOR: Array[String] = [
	"chest_plate", "belly_plate", "back_plate", "shoulder_l", "shoulder_r", "forearm_l", "forearm_r",
	"thigh_plate_l", "thigh_plate_r", "knee_l", "knee_r", "shin_l", "shin_r",
	"visor", "visor_light", "chest_light", "back_light",
]
## How much of the noise gets through the floor to his bed.
const SLEEPER := 0.75

## Where the phone is.
@export var phone: Node3D
@export var wake_time := 2.5
@export var run_speed := 2.6
@export var call_time := 7.0
## How long one threat works.
@export var scared_time := 9.0
## What the crew pays his doctor when he gets shot.
@export var doctor_bill := 5000

## Sent to everyone.
@export var state := State.ASLEEP:
	set(value):
		if value != state and is_node_ready() and value in SOUNDS:
			Sound.play_at(SOUNDS[value], global_position + Vector3.UP)
		state = value
## How far he got, from the bed (0) to the phone (1).
@export var way := 0.0
## 0 to 1: how close he is to waking up.
@export var restless := 0.0

## Sent to everyone. His mother's song is playing, so nothing wakes him.
@export var soothed := false

## Set by the Heist.
var heist: Node

var _bed: Vector3
var _left := 0.0
var _snore := 2.0

@onready var interactable: Interactable = $Interactable
@onready var body: Node3D = $Body
@onready var rig: CharacterRig = $Body/Rig
@onready var mark: Label3D = $Mark
@onready var collider: CollisionShape3D = $Collider


func _ready() -> void:
	_bed = global_position
	# Pajamas: the crew's clothes without the armor.
	var bare := StandardMaterial3D.new()
	bare.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bare.albedo_color.a = 0.0
	rig.recolor(ARMOR, bare)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.46, 0.42, 0.3)
	cloth.roughness = 0.95
	rig.recolor(["jacket", "collar", "trousers"], cloth)
	interactable.condition = _can_use
	interactable.interacted.connect(_on_interacted)


func reset() -> void:
	state = State.ASLEEP
	way = 0.0
	restless = 0.0
	soothed = false
	_left = 0.0


## Host only. In the group "ears", like the guards.
func hear(where: Vector3, radius: float) -> void:
	if soothed or state != State.ASLEEP or heist == null or not heist.started:
		return
	var distance := _bed.distance_to(where)
	if distance > radius * SLEEPER:
		return
	restless += clampf(1.1 - distance / (radius * SLEEPER), 0.15, 1.0) * (1.0 if radius > 20.0 else 0.4)
	if restless >= 1.0:
		_wake()


## Host only.
func soothe() -> void:
	if state in [State.ASLEEP, State.WAKING]:
		state = State.ASLEEP
		restless = 0.0
		soothed = true


## Host only. Shooting him is loud, expensive and rude.
func take_hit(_player: Node3D, _weapon: Weapon, _where: Vector3) -> int:
	if state == State.FAINTED:
		return 0
	state = State.FAINTED
	heist.fines += doctor_bill
	return 1


func _wake() -> void:
	restless = 1.0
	_left = wake_time
	state = State.WAKING


func _can_use(_player: Node3D, option: StringName) -> bool:
	if option == &"threaten":
		return state in [State.WAKING, State.RUNNING, State.CALLING]
	return state in [State.ASLEEP, State.WAKING, State.SCARED]


func _on_interacted(_player: Node3D, option: StringName) -> void:
	if not _can_use(_player, option):
		return
	if option == &"threaten":
		state = State.SCARED
		_left = scared_time
	else:
		state = State.TIED


func _physics_process(delta: float) -> void:
	if multiplayer.is_server() and heist and heist.started and not heist.complete:
		_think(delta)
	_show(delta)


func _think(delta: float) -> void:
	_left -= delta
	match state:
		State.ASLEEP:
			restless = maxf(restless - 0.04 * delta, 0.0)
			if heist.heat.level == heist.heat.Level.ALARM and restless < 1.0 and not soothed:
				_wake()
		State.WAKING:
			if _left <= 0.0:
				state = State.RUNNING
		State.RUNNING:
			way = minf(way + run_speed * delta / _bed.distance_to(phone.global_position), 1.0)
			if way >= 1.0:
				_left = call_time
				state = State.CALLING
		State.CALLING:
			if _left <= 0.0:
				# He keeps shouting into the phone until someone stops him.
				_left = call_time
				if heist.heat.level != heist.heat.Level.ALARM:
					trouble.emit(100.0)
		State.SCARED:
			if _left <= 0.0:
				state = State.RUNNING


func _show(delta: float) -> void:
	var goal := _bed.lerp(phone.global_position, way)
	goal.y = _bed.y
	var in_bed := state in [State.ASLEEP, State.WAKING] or (state == State.TIED and way == 0.0)
	global_position = global_position.move_toward(goal, 8.0 * delta)
	var ahead := phone.global_position - _bed
	rotation.y = atan2(-ahead.x, -ahead.z)
	# In bed he lies on his back, with his head on the pillow.
	var lying := state == State.ASLEEP or (state == State.TIED and way == 0.0)
	var pose := Transform3D.IDENTITY
	if lying:
		pose = Transform3D(global_basis.inverse() * Basis(Vector3.RIGHT, PI / 2.0), global_basis.inverse() * $"../OzmoBed".global_position - global_basis.inverse() * global_position)
	body.transform = body.transform.interpolate_with(pose, 1.0 - exp(-7.0 * delta))
	collider.transform = body.transform * Transform3D(Basis.IDENTITY, Vector3.UP * 0.9)
	_snore -= delta
	if state == State.ASLEEP and _snore <= 0.0:
		_snore = 5.0
		Sound.play_at(&"ozmo_snore", global_position)
	if state == State.FAINTED:
		if rig.action != &"Death01":
			rig.play_once(&"Death01", 1.2, true)
	else:
		if rig.action:
			rig.stop_action()
		var idle := &"Crouch_Idle" if state in [State.SCARED, State.TIED] and not lying else &"Idle"
		rig.move(run_speed if state == State.RUNNING else 0.0, false, false, idle)
	mark.text = WORDS[state]
	mark.position.y = 1.4 if in_bed else 2.1
	mark.modulate = Settings.warning_color(1.0 if state in [State.RUNNING, State.CALLING] else restless)
	interactable.enabled = state not in [State.TIED, State.FAINTED]
