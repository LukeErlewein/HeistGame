extends Node
## What guards and customers say near you, shown as a line on the screen. Every
## machine picks its own lines from things that are already sent to everyone, so
## two players can hear different things. What people let slip is always true.

const REACH := 3.4
const FAR := 13.0
const PAUSE := 9.0
const GUARD_GREETS := [
	"Evening.", "Keep the walkway clear, please.", "Staff only past that door.",
	"Can I help you find something?", "We close in an hour.", "Bags stay closed in here.",
]
const GUARD_STATES := {
	1: ["Hello? Who's there?", "I heard something. Checking.", "Control, one moment."],
	3: ["Stop! Stay where you are!", "Intruder, I have eyes on!", "Hands! Show me your hands!"],
	2: ["I know you're in here.", "They were right here.", "Nothing. Going to look around again."],
}
const TALK := {
	&"PawnShop": [
		"The owner sleeps right above us. My sister rents next door, she says he's up at every noise.",
		"That guard has a key on his belt. You can hear him coming.",
		"They change in the break room at the back. Uniforms just hang there.",
		"There's a cellar under the workshop. They take crates down there at night.",
		"There's a gap between the walls back there, for the pipes. You can feel the draft.",
		"The power failed last week. The fuse box is in the back hall, anyone could reach it.",
		"I sold them my arm in March. They want twice that to give it back.",
		"My ring is in that case. They won't tell me who brought it in.",
	],
	&"Bank": [
		"They change shifts by the staff entrance. There's always a spare uniform on the hook.",
		"You know the manager lost her daughter? That's what the plaque is for.",
		"The systems man left this week. They towed his boat.",
		"When they announce an audit, the guards all leave the floor. I saw it in spring.",
		"The trucks back right up to the dock. There's a stair there, straight down to the vault.",
		"Look down through the glass. You can see the boxes from here.",
		"I'm here about a letter. It says they can take the furniture.",
		"Forty minutes for one signature.",
	],
	&"Club": [
		"Ask for Last Breath at the decks. All of security comes down to the stage for it.",
		"He hasn't changed the set in months. Same songs, same order.",
		"Security keeps their jackets in the room next to the office.",
		"This was the city mortuary. We're standing where they used to do the lectures.",
		"There's an old ramp in the yard, for the hearses. The gate's rusted right through.",
		"His name's Norbert. We went to the same school. He looked straight through me.",
		"What? Say that again? It's so loud in here.",
		"The owner always stands up there behind the stage. Voss. He doesn't dance.",
	],
}
const SCARED := ["Please. I have kids.", "Take it. Take whatever you want.", "I didn't see your face. I swear."]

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
