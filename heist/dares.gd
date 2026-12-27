class_name Dares
## Side bets on a job. Each one kept to the end pays extra, and the crew ticks
## it off on the job board.

## id -> [name, what to do].
const ALL: Dictionary[StringName, Array] = {
	&"quiet": ["Not a sound", "Never set off the alarm."],
	&"faceless": ["Nobody you know", "Nobody is recognized without a mask."],
	&"clean": ["Empty shelves", "Take every single bag."],
	&"fast": ["Parked badly", "Be out within %s."],
	&"gentle": ["Good manners", "Put nobody on the floor: no guard, no officer."],
	&"no_guns": ["Hearing damage", "Never fire a loud gun."],
	&"no_downs": ["Still standing", "Nobody in the crew goes down or gets arrested."],
	&"nosy": ["Nosy", "Read every clue in the building."],
	&"polite": ["No hostages", "Tie nobody up."],
	&"tipsy": ["Loose change", "Pocket $1,500 in loose cash."],
}
const BY_JOB: Dictionary[StringName, Array] = {
	&"safe": [&"fast", &"gentle", &"nosy"],
	&"everything": [&"clean", &"quiet", &"no_downs"],
	&"files": [&"quiet", &"faceless", &"nosy"],
	&"deposit": [&"no_guns", &"polite", &"fast"],
	&"vault": [&"clean", &"no_downs", &"quiet"],
	&"voice": [&"faceless", &"gentle", &"fast"],
	&"tapes": [&"quiet", &"nosy", &"tipsy"],
}
## In seconds.
const FAST: Dictionary[StringName, int] = {&"safe": 240, &"deposit": 420, &"voice": 300}
const LOOSE_CASH := 1500
const PAY := 4000


static func pay(heist: Node) -> int:
	return int(PAY * heist.pay_rate())


static func text(id: StringName, job: StringName) -> String:
	var words: String = ALL[id][1]
	if id == &"fast":
		words = words % ("%d:%02d" % [FAST[job] / 60, FAST[job] % 60])
	return words


static func is_done(id: StringName, job: StringName, done: Dictionary) -> bool:
	return done.has(_key(id, job))


static func mark(id: StringName, job: StringName, done: Dictionary) -> void:
	done[_key(id, job)] = 1


static func done_count(job: StringName, done: Dictionary) -> int:
	return BY_JOB[job].filter(func(id: StringName) -> bool: return is_done(id, job, done)).size()


## Host only. The dares of this job that can't be won anymore.
static func lost(heist: Node, counts: Dictionary) -> Array:
	return BY_JOB[heist.job].filter(func(id: StringName) -> bool: return _is_lost(id, heist, counts))


## Host only, as the crew drives off.
static func won(heist: Node, counts: Dictionary) -> Array:
	return BY_JOB[heist.job].filter(func(id: StringName) -> bool:
		if _is_lost(id, heist, counts):
			return false
		match id:
			&"clean":
				return heist.bags_in_van() >= heist.bags_in_level()
			&"nosy":
				return heist.read_everything()
			&"tipsy":
				return heist.pocketed >= LOOSE_CASH
		return true)


static func _is_lost(id: StringName, heist: Node, counts: Dictionary) -> bool:
	match id:
		&"quiet":
			return heist.heat.alarm_raised
		&"faceless":
			return not heist.known_faces.is_empty()
		&"fast":
			return heist.elapsed > FAST[heist.job]
		&"gentle":
			return _sum(counts, "guards") > 0
		&"no_guns":
			return heist.gunfire
		&"no_downs":
			return _sum(counts, "downs") > 0 or not heist.arrested.is_empty()
		&"polite":
			return _sum(counts, "tied") > 0
	return false


static func _sum(counts: Dictionary, what: String) -> int:
	var sum := 0
	for id: int in counts:
		sum += counts[id][what]
	return sum


static func _key(id: StringName, job: StringName) -> String:
	return "dare_%s_%s" % [job, id]
