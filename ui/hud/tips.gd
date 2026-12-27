extends PanelContainer
## Explains things the first time they happen. Each hint shows once per run of
## the game, and role tips show once per role.

## These go before anything else that is waiting.
const URGENT := ["suspicious", "alarm", "down", "arrested", "shocked", "known"]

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
	_offer("casing", true,
			"Nobody knows you are robbers yet. In the shop and the lobby you are just a customer. Staff areas, running, crouching and weapons draw attention. {mask} puts your mask on.")
	_offer("club", heist.site.party != null and heist.site.party.is_loud(player.global_position),
			"The music drowns out your noise in this hall, until the alarm or a power cut ends it. Stand still on the dance floor without a mask and you dance: heat falls faster.")
	_offer("customers", _is_near(heist.here(&"customers"), player, 5.0) and player.net_masked,
			"Customers run and call the police when they see a mask or a gun. {shout} makes them get down. Then hold {interact} to tie them up.")
	_offer("hostage", heist.hostages() > 0,
			"Hostages make the police slower. Once they are outside, hold {gear} on a hostage to trade them for time, or for an arrested teammate.")
	_offer("known", multiplayer.get_unique_id() in heist.known_faces,
			"They have seen your face. Guards know you now, and it costs hush money at the end. Next time, wear the mask before you do something illegal.")
	_offer("power", heist.elapsed > 25.0 and player.role().power != Role.Power.NONE,
			"{power}: %s. %s." % [player.role().power_name, player.role().power_about.left(1).to_upper() + player.role().power_about.substr(1)])
	_offer("shocked", player.vitals.shocked,
			"A police spark shocked you. You can hardly move for a moment. Shoot them first, or keep more than 9 meters away.")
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
	_offer("mark", heist.elapsed > 40.0 and get_tree().get_nodes_in_group("players").size() > 1,
			"Look at a guard or some loot and press {mark}. Your crew sees the mark through walls.")
	_offer("dare", not heist.dares_lost.is_empty() and heist.elapsed > 20.0,
			"You lost a dare. That costs nothing. The ones that aren't crossed out in the top right corner still pay extra.")
	_offer("ammo", _is_near(get_tree().get_nodes_in_group("ammo_clips"), player, 6.0),
			"That officer dropped ammo. Walk over it to pick it up.")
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
		if id in URGENT:
			_queue.push_front(words)
			_time_left = minf(_time_left, 1.0)
		else:
			_queue.append(words)


func _is_noticed() -> bool:
	var watchers := get_tree().get_nodes_in_group("guards") + get_tree().get_nodes_in_group("cameras")
	return watchers.any(func(watcher: Node) -> bool:
		return watcher.noticed.get(multiplayer.get_unique_id(), 0.0) > 0.25)
