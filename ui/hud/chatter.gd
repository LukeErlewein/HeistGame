extends Node
## What guards and customers say near you, shown as a line on the screen. Every
## machine picks its own lines from things that are already sent to everyone, so
## two players can hear different things. What people let slip is always true.

const REACH := 3.4
const FAR := 13.0
const PAUSE := 9.0
const GUARD_GREETS := [
	"Evening. Look with your eyes, not with your hands.", "You are being watched. That is included in the price.",
	"Keep walking. Slowly. Good.", "I have forty days of battery and no hobbies.",
	"Nice coat. Is it paid for?", "The staff door is for staff. You are not staff. I checked.",
]
const GUARD_STATES := {
	1: ["What was that?", "Hello? Is that the cat again?", "I heard something. I am paid to hear things."],
	3: ["You! Stop!", "Intruder! I always wanted to say that.", "Put that down!"],
	2: ["Come out. I have all night. Literally.", "They were right here.", "Must have been the pipes."],
}
const TALK := {
	&"PawnShop": [
		"I heard the owner sleeps right upstairs. He wakes up from everything.",
		"The guard has a key on his belt. It has been jingling all evening.",
		"That guard keeps a spare uniform in the break room, out west.",
		"Somebody told me there is a vault under this place. Under a pawn shop!",
		"He writes the code of his safe on a note. I saw him carry it upstairs.",
		"The lights went out last week. The fuse box is in the back hall, wide open.",
		"I sold them my arm in March. Now they want double for it.",
		"Is this gnome looking at me? It is looking at me.",
	],
	&"Bank": [
		"They keep spare uniforms in the guard room. Anyone could just walk in.",
		"The manager's cat died. Big funeral. He uses its dates for everything now.",
		"Kevin quit today. He ran all the cameras. Nobody has changed his password.",
		"When the microphone says audit, the guards go and stand facing a wall. I saw it.",
		"The cash machine room has its own way into the lobby, if you can open a lock.",
		"I have been in this line since Tuesday.",
		"They charged me a fee for asking about the fee.",
		"My account is so empty it has an echo.",
	],
	&"Club": [
		"Ask the DJ for Last Breath. Security loves that one, they come right up to the stage.",
		"He never blinks. I have been watching him for two years.",
		"The bouncers hang a spare uniform in their room, by the west door.",
		"The office is behind the bar. The boss walks through there with bags all night.",
		"This used to be a morgue. The cold part still works.",
		"His real name is Norbert. Don't tell anyone.",
		"What? I can't hear you! Nobody can hear anybody in here!",
		"I came for one song in October.",
	],
}
const SCARED := ["Please, I only came for a refund!", "Take my wallet. It is empty anyway.", "I didn't see anything. I never see anything."]

@export var heist: Node

var _wait := 6.0
var _said := {}
var _was := {}


func _process(delta: float) -> void:
	_wait -= delta
	var me := heist.players.get_node_or_null(str(multiplayer.get_unique_id())) as Node3D
	if not heist.started or heist.complete or me == null:
		_was.clear()
		_wait = 6.0
		return
	var radio := get_tree().get_first_node_in_group("radio")
	for guard: Node3D in heist.here(&"guards"):
		var before: int = _was.get(guard, guard.state)
		_was[guard] = guard.state
		if guard.state != before and guard.state in GUARD_STATES and not guard.arrests \
				and guard.global_position.distance_to(me.global_position) < FAR and (radio.is_quiet() or guard.state == 3) and randf() < 0.75:
			_speak(guard, "GUARD", GUARD_STATES[guard.state], &"guard_talk")
			return
	if _wait > 0.0 or not radio.is_quiet():
		return
	for person: Node3D in heist.here(&"customers"):
		var near := person.global_position.distance_to(me.global_position)
		if person.is_hostage() and near < REACH:
			_speak(person, "HOSTAGE", SCARED, &"person_talk")
			return
		if person.state == 0 and near < REACH and not me.net_masked:
			_speak(person, _name_of(person), TALK[heist.site.name], &"person_talk")
			return
	if heist.casing and me.looks_innocent() and heist.site.is_public(me.global_position):
		for guard: Node3D in heist.here(&"guards"):
			if guard.state == 0 and guard.global_position.distance_to(me.global_position) < REACH:
				_speak(guard, "GUARD", GUARD_GREETS, &"guard_talk")
				return


func _name_of(person: Node3D) -> String:
	if heist.site.name == &"Club":
		return {"teller": "COATS", "b": "BARTENDER"}.get(person.wears, "GUEST")
	return "TELLER" if person.wears == "teller" else "CUSTOMER"


func _speak(who: Node3D, title: String, lines: Array, sound: StringName) -> void:
	var fresh := lines.filter(func(line: String) -> bool: return line not in _said)
	if fresh.is_empty():
		for line: String in lines:
			_said.erase(line)
		fresh = lines
	var line: String = fresh.pick_random()
	_said[line] = true
	_wait = PAUSE
	get_tree().get_first_node_in_group("radio").say(line, title)
	Sound.play_at(sound, who.global_position + Vector3.UP * 1.6, 0.0, who._pitch if "_pitch" in who else randf_range(0.96, 1.04))
