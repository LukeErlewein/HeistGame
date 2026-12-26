extends CharacterBody3D
## First-person player. Each machine controls its own player and sends the
## result to everyone else. Other people's players just glide to what arrives.

const COLORS: Array[Color] = [
	Color("e8b04b"), Color("4ba3e8"), Color("e8604b"), Color("6fce7a"),
]
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.1
const EYE_OFFSET := 0.15
const TELEPORT_DISTANCE := 4.0
const FALL_LIMIT := -15.0

@export_group("Movement")
@export var walk_speed := 3.5
@export var sprint_speed := 6.0
@export var crouch_speed := 1.8
@export var carry_speed := 2.5
@export var jump_velocity := 4.5
@export var acceleration := 12.0
@export var air_acceleration := 3.0
@export_group("Look")
@export var mouse_sensitivity := 0.002

# Sent to everyone by the MultiplayerSynchronizer.
@export_group("Network")
@export var net_position := Vector3.ZERO
@export var net_yaw := 0.0
@export var net_pitch := 0.0
@export var net_crouching := false

var slot := 0
var crouching := false
var _spawn_position := Vector3.ZERO
var _spawn_yaw := 0.0
var _capsule: CapsuleShape3D

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var body: Node3D = $Body
@onready var collider: CollisionShape3D = $Collider
@onready var interactor: Node = $Interactor


func _enter_tree() -> void:
	# The node is named after its owner's network id.
	set_multiplayer_authority(name.to_int())
	net_position = position
	net_yaw = rotation.y
	_spawn_position = position
	_spawn_yaw = rotation.y


func _ready() -> void:
	# Shapes are shared between copies of a scene, so crouching needs its own.
	_capsule = collider.shape.duplicate()
	collider.shape = _capsule

	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS[slot % COLORS.size()]
	$Body/Torso.material_override = material
	$NameTag.text = "Player %d" % (slot + 1)

	if is_multiplayer_authority():
		add_to_group("local_player")
		camera.make_current()
		body.hide()
		$Head/Visor.hide()
		$NameTag.hide()


func is_carrying() -> bool:
	var id := name.to_int()
	return get_tree().get_nodes_in_group("loot_bags").any(
			func(bag: Node) -> bool: return bag.carrier_id == id)


## Only call this on the machine that owns the player.
func respawn() -> void:
	position = _spawn_position
	rotation.y = _spawn_yaw
	head.rotation.x = 0.0
	velocity = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or not has_control():
		return
	if event is InputEventMouseMotion:
		rotate_y(-event.screen_relative.x * mouse_sensitivity)
		head.rotation.x = clampf(
				head.rotation.x - event.screen_relative.y * mouse_sensitivity,
				deg_to_rad(-89), deg_to_rad(89))


func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_move(delta)
		net_position = position
		net_yaw = rotation.y
		net_pitch = head.rotation.x
		net_crouching = crouching
	else:
		_follow_network(delta)
	_update_height(delta)


func _move(delta: float) -> void:
	var has_control := has_control()
	var wants_crouch := has_control and Input.is_action_pressed("crouch")
	if wants_crouch:
		crouching = true
	elif crouching and _has_room_to_stand():
		crouching = false

	if not is_on_floor():
		velocity += get_gravity() * delta
	elif has_control and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input := Vector2.ZERO
	if has_control:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var speed := walk_speed
	if crouching:
		speed = crouch_speed
	elif is_carrying():
		speed = carry_speed
	elif has_control and Input.is_action_pressed("sprint"):
		speed = sprint_speed

	var target := basis * Vector3(input.x, 0, input.y) * speed
	var rate := acceleration if is_on_floor() else air_acceleration
	var weight := 1.0 - exp(-rate * delta)
	velocity.x = lerpf(velocity.x, target.x, weight)
	velocity.z = lerpf(velocity.z, target.z, weight)
	move_and_slide()

	if position.y < FALL_LIMIT:
		position = _spawn_position
		velocity = Vector3.ZERO


func _follow_network(delta: float) -> void:
	var weight := 1.0 - exp(-20.0 * delta)
	if position.distance_to(net_position) > TELEPORT_DISTANCE:
		position = net_position
	else:
		position = position.lerp(net_position, weight)
	rotation.y = lerp_angle(rotation.y, net_yaw, weight)
	head.rotation.x = lerp_angle(head.rotation.x, net_pitch, weight)
	crouching = net_crouching


func _update_height(delta: float) -> void:
	var height := CROUCH_HEIGHT if crouching else STAND_HEIGHT
	if not is_equal_approx(_capsule.height, height):
		_capsule.height = height
		collider.position.y = height / 2.0
	head.position.y = move_toward(head.position.y, height - EYE_OFFSET, 5.0 * delta)
	body.scale.y = height / STAND_HEIGHT


func _has_room_to_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (STAND_HEIGHT - CROUCH_HEIGHT))


func has_control() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
