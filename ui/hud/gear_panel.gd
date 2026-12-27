extends HudDraw
## Bottom right: what you hold, how much is in it, and your gadget.


func _draw() -> void:
	var player := me()
	if player == null:
		return
	var arms: Node3D = player.arms
	var held: Weapon = arms.weapon()
	var right := size.x - 22.0
	var y := size.y - 122.0
	tilt(size.x - 28.0, 0.055)
	plate(Rect2(right - 280, y, 280, 104), player.role().color, true)
	var edge := right - 16.0
	if held == null:
		words("HANDS EMPTY", Vector2(edge, y + 14), 18, DIM, MENU, true)
	elif held.magazine == 0:
		words(held.display_name, Vector2(edge, y + 14), 22, BONE, MENU, true)
	else:
		var left: Array = arms.ammo.get(arms.id_in(arms.net_hands), [0, 0])
		var low: bool = left[0] * 4 <= held.magazine
		var spare := words("%d" % left[1], Vector2(edge, y + 20), 22, DIM, READOUT, true)
		words("%d" % left[0], Vector2(edge - spare - 12, y + 2), 44, Settings.warning_color(1.0) if low else BONE, READOUT, true)
		words(stream("held", held.display_name), Vector2(right - 254, y + 8), 17, AMBER)
		if arms.reloading > 0.0:
			words("RELOADING", Vector2(right - 254, y + 30), 12, ACID)
		elif left[0] == 0:
			var wide := key_cap(Settings.key_name("reload"), Vector2(right - 254, y + 30), 12, RED)
			words("EMPTY", Vector2(right - 248 + wide, y + 31), 12, RED)
		_rounds(Rect2(right - 254, y + 52, 238, 8), left[0], held.magazine)
	var x := right - 254.0
	for slot in 2:
		var weapon := Weapons.find(arms.id_in(slot + 1))
		var on: bool = arms.net_hands == slot + 1
		x += key_cap(Settings.key_name(["weapon_main", "weapon_sidearm"][slot]), Vector2(x, y + 72), 11, AMBER if on else DIM) + 4.0
		x += words(weapon.display_name if weapon else "-", Vector2(x, y + 73), 11, BONE if on else DIM) + 8.0
	var gadget: Weapon = arms.gadget()
	if gadget:
		var some: bool = arms.gadgets_left > 0
		var text := "%s x%d" % [gadget.display_name, arms.gadgets_left]
		words(text, Vector2(edge, y - 24), 14, BONE if some else DIM, MENU, true)
		var wide := MENU.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var cap := Settings.key_name("gadget")
		key_cap(cap, Vector2(edge - wide - MENU.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x - 18, y - 25), 12, AMBER if some else DIM)
	no_tilt()


## One mark per round, or a plain bar for the really big magazines.
func _rounds(box: Rect2, left: int, most: int) -> void:
	var each := maxi(1, ceili(most / 40.0))
	blocks(box, float(left) / most, AMBER, maxi(ceili(most / float(each)), 1))
