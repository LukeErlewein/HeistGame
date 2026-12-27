extends PanelContainer
## Explains things the first time they happen. Each hint shows once per run of
## the game, and role tips show once per role.

var _seen := {}
var _queue: Array[String] = []
var _time_left := 0.0

@onready var text: Label = $Text


## Call every frame while playing.
func update(delta: float, heist: Node, player: Node3D) -> void:
	if not Settings.get_value("hints"):
		clear()
		return
	_offer("role_" + player.role_id(), true,
			"%s: %s" % [player.role().display_name, player.role().tips])
	_offer("armed", heist.elapsed > 9.0,
			"{weapon_main} and {weapon_sidearm} take out your weapons, {holster} puts them away, {gadget} uses your gadget. Loud guns set off the alarm.")
	_offer("radio", get_tree().get_nodes_in_group("guards").any(func(g: Node) -> bool: return g.radio_call > 0.0),
			"A broken guard's radio is calling. Hold {gear} next to them to answer, or someone gets suspicious.")
	_offer("gunfire", heist.gunfire,
			"Shots fired! Guards and police shoot back now. Stay behind cover, and hold {interact} on teammates who go down.")
	_offer("carrying", player.is_carrying(),
			"Loot slows you down. Take it to the green loading pad by the van in the back lot. {drop} drops it. Hold {drop} to throw it.")
	_offer("ozmo", _awake("civilians"),
			"Ozmo woke up! He is running to the phone upstairs. Use {interact} on him to threaten him, then hold {gear} to tie him up.")
	_offer("dark", get_tree().get_nodes_in_group("fuse_boxes").any(func(b: Node) -> bool: return b.out),
			"The power is out. Cameras and lasers are dead and guards see badly. {flashlight} turns on your light, but it gives you away.")
	_offer("lasers", _is_near(heist.here(&"lasers"), player, 6.0),
			"Lasers ahead. Step over the low ones, crouch under the high ones with {crouch}, and time the ones that blink.")
	_offer("boxes", _is_near(heist.here(&"deposit_boxes"), player, 3.0),
			"Loose cash is in these deposit boxes. It needs no bag, but forcing one is loud.")
	_offer("clue", heist.elapsed > 14.0 and _is_near(heist.here(&"clues"), player, 3.5),
			"Letters, tapes and photos with an amber light tell this place's story. Find every clue of a story and you can use it.")
	_offer("uniform", _is_near(heist.here(&"disguises"), player, 3.5),
			"A spare guard uniform! Hold {interact} to wear it.")
	_offer("in_uniform", heist.in_uniform(player),
			"Guards and cameras take you for a colleague. Walk, don't run or crouch, keep your light off and your hands empty, and stay out of their faces.")
	_offer("noticed", _is_noticed(),
			"Someone is noticing you. Get out of their sight before the bar fills. Crouching helps against guards.")
	_offer("suspicious", heist.heat.level == heist.heat.Level.SUSPICIOUS,
			"The guard is on edge: faster, and quicker to spot you. Lie low and the heat cools down.")
	_offer("alarm", heist.heat.level == heist.heat.Level.ALARM,
			"ALARM! Police are coming to the front, and the back shutter dropped. Raise it at the security panel by the back door, or leave through the front.")
	_offer("arrested", heist.arrested.any(func(id: int) -> bool: return id != multiplayer.get_unique_id()),
			"A teammate was arrested. They are out front: use {interact} on them to free them. If everyone is arrested, the heist fails.")
	_offer("cased", heist.bags_in_van() > 0,
			"That bag is safe. When enough bags are in the van, everyone has to stand on the green loading pad to leave.")
	_show_next(delta)


## In the hideout.
func welcome(delta: float) -> void:
	if not Settings.get_value("hints"):
		clear()
		return
	_offer("hideout", true,
			"This is your hideout. Pick a job at the table, a role at the lockers and weapons at the wall. The host starts the job at the van. {fire} shoots at the range.")
	_show_next(delta)


func _is_near(things: Array[Node], player: Node3D, distance: float) -> bool:
	return things.any(func(t: Node3D) -> bool: return t.global_position.distance_to(player.global_position) < distance)


func _awake(group: String) -> bool:
	return get_tree().get_nodes_in_group(group).any(func(c: Node) -> bool: return c.state in [c.State.WAKING, c.State.RUNNING])


func _show_next(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		visible = not _queue.is_empty()
		if visible:
			text.text = Settings.with_keys(_queue.pop_front())
			_time_left = Settings.get_value("hint_time")


func clear() -> void:
	_queue.clear()
	_time_left = 0.0
	visible = false


func _offer(id: String, now: bool, words: String) -> void:
	if now and id not in _seen and words:
		_seen[id] = true
		_queue.append(words)


func _is_noticed() -> bool:
	var watchers := get_tree().get_nodes_in_group("guards") + get_tree().get_nodes_in_group("cameras")
	return watchers.any(func(watcher: Node) -> bool:
		return watcher.noticed.get(multiplayer.get_unique_id(), 0.0) > 0.25)
