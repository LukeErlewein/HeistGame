class_name Upgrades
## Things the crew buys once and keeps: better numbers for everyone, whatever
## their role. How often each was bought is kept in the heist's `jobs_done`,
## as "up_" + id, so it is sent to everyone and saved along with the money.

## id -> name, what one level does, prices per level, and [field of Role, "add"
## or "times", amount per level]. pay_bonus and police_delay count once for
## the whole crew.
const ALL := {
	&"plates": ["Thicker plates", "+15 armor", [4000, 9000, 18000], [["armor", "add", 15.0]]],
	&"pockets": ["Deeper pockets", "+20% spare ammo", [3000, 7000, 14000], [["spare_ammo", "add", 0.2]]],
	&"grip": ["Steady grips", "12% less recoil and spread", [3500, 8000, 16000], [["recoil", "times", 0.88], ["spread", "times", 0.88]]],
	&"tools": ["Good tools", "8% faster at anything you hold a key for", [5000, 11000, 22000],
			[["pick_time", "times", 0.92], ["type_time", "times", 0.92], ["force_time", "times", 0.92], ["tie_time", "times", 0.92], ["help_time", "times", 0.92]]],
	&"boots": ["Soft boots", "15% quieter steps, 5% faster with a bag", [3000, 7500, 15000], [["step_noise", "times", 0.85], ["bag_speed", "times", 1.05]]],
	&"patches": ["Better patches", "Lasts 20% longer when down, armor comes back 10% sooner", [3500, 8000, 16000], [["bleed_time", "add", 0.2], ["armor_delay", "times", 0.9]]],
	&"scanner": ["Police scanner", "Police arrive 8 seconds later", [4500, 10000, 20000], [["police_delay", "add", 8.0]]],
	&"fence": ["A better fence", "Bags pay 5% more", [6000, 14000, 28000], [["pay_bonus", "add", 0.05]]],
}
const FOR_CREW := ["pay_bonus", "police_delay"]

static var _made := {}


static func level_of(id: StringName, done: Dictionary) -> int:
	return clampi(int(done.get("up_" + id, 0)), 0, ALL[id][2].size())


## What the next level costs, or 0 if there is none.
static func price_of(id: StringName, done: Dictionary) -> int:
	var level := level_of(id, done)
	return ALL[id][2][level] if level < ALL[id][2].size() else 0


## A role with everything the crew bought worked in.
static func on(role: Role, done: Dictionary) -> Role:
	var key := [role]
	for id: StringName in ALL:
		key.append(level_of(id, done))
	if key not in _made:
		var better: Role = role.duplicate()
		for id: StringName in ALL:
			for change: Array in ALL[id][3]:
				if change[0] in FOR_CREW:
					continue
				for i in level_of(id, done):
					var now: float = better.get(change[0])
					better.set(change[0], now + change[2] if change[1] == "add" else now * change[2])
		_made[key] = better
	return _made[key]


## What the crew as a whole gets, on top of its roles.
static func crew_bonus(field: String, done: Dictionary) -> float:
	var sum := 0.0
	for id: StringName in ALL:
		for change: Array in ALL[id][3]:
			if change[0] == field and field in FOR_CREW:
				sum += change[2] * level_of(id, done)
	return sum
