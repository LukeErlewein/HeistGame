extends Node3D
## Moth, the voice on the radio, at their desk. Everyone's machine runs its
## own: they only talk to whoever asks.

const SMALL_TALK := [
	"I have watched that shop for a week. The gnome has not blinked.",
	"Whatever you do in there, do it like you do it every day.",
	"If anyone asks, we sell noodles.",
	"I don't do heists anymore. I just know people who do. Loudly.",
	"The van needs oil. The van always needs oil.",
	"The coffee is old. So is the plan. Both still work.",
]

var _rig: CharacterRig
var _next := 0


func _ready() -> void:
	_rig = CharacterRig.new()
	_rig.kind = CharacterRig.Kind.FEMALE
	add_child(_rig)
	_rig.dress_down(Color(0.2, 0.24, 0.12), Color(0.08, 0.08, 0.09), &"puffer", 3)
	_add_headset()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_rig.move(0.0, false, false, &"Sitting_Talking" if _is_talking() else &"Sitting_Idle")


## A useful line about the job on the board, or some small talk.
func next_line(heist: Node) -> String:
	var lines: Array = _advice(heist) + SMALL_TALK
	_next += 1
	return lines[(_next - 1) % lines.size()]


func _advice(heist: Node) -> Array:
	var lines := []
	var job: Job = heist.contract()
	lines.append("%s, then. %d bags and you can go home. More bags, more money." % [job.display_name, heist.bags_needed()])
	if heist.jobs_done.get("scoop_club", 0) > 0:
		lines.append("You read the contract. So now you know who wrote them. It's nice when somebody knows.")
		lines.append("Norbert taught me to solder. I hope they let him rest now.")
	if heist.jobs_done.get("scoop_bank", 0) > 0:
		lines.append("Crake is on the front page. She called here, you know. I told her we only sell noodles.")
	if heist.jobs_done.get("scoop_pawnshop", 0) > 0:
		lines.append("Ozmo sent a postcard. Two people on a beach. One of them is a gnome.")
	var taken: Array = heist.roles.values()
	if job.site == &"Bank":
		lines.append("The bank keeps hostages polite and cameras everywhere. Find the panel before you find the vault.")
	elif job.site == &"Club":
		lines.append("The Flatline is loud. On that floor nobody hears you break anything. Until the music stops.")
		lines.append("I used to work there. I wrote... never mind what I wrote. Read what you find.")
	else:
		lines.append("Ozmo sleeps right above the shop. Be nice to his floorboards.")
	if &"safecracker" not in taken and &"muscle" not in taken:
		lines.append("Nobody here opens safes for a living? Then find the code or the key. Somebody always writes it down.")
	if &"hacker" not in taken:
		lines.append("No Hacker tonight. Mind the cameras, or pay the man who runs them.")
	if &"grifter" in taken:
		lines.append("Let the Grifter do the talking. Guards walk away from that one looking thoughtful.")
	if &"driver" in taken:
		lines.append("With the Driver along, the police get lost at least once. Use the time.")
	if heist.fund - Jobs.price(heist.prep) > 3000:
		lines.append("There's money in the pot. Spend some at the bench, it makes the whole crew better.")
	return lines


func _add_headset() -> void:
	var dark: Material = load("res://assets/surfaces/parts_dark.tres")
	var phones := Node3D.new()
	for side in [-1.0, 1.0]:
		var cup := MeshInstance3D.new()
		cup.mesh = CylinderMesh.new()
		cup.mesh.top_radius = 0.036
		cup.mesh.bottom_radius = 0.036
		cup.mesh.height = 0.03
		cup.material_override = dark
		cup.position = Vector3(side * 0.088, 1.68, -0.005)
		cup.rotation.z = PI / 2.0
		phones.add_child(cup)
	var band := MeshInstance3D.new()
	band.mesh = TorusMesh.new()
	band.mesh.inner_radius = 0.094
	band.mesh.outer_radius = 0.108
	band.material_override = dark
	band.position = Vector3(0, 1.72, -0.005)
	band.rotation.x = PI / 2.0
	band.scale = Vector3(1, 1, 1.05)
	phones.add_child(band)
	_rig.attach(phones, "Head", Transform3D.IDENTITY)


func _is_talking() -> bool:
	var radio := get_tree().get_first_node_in_group("radio")
	return radio != null and radio.is_talking()
