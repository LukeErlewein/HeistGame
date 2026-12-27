class_name Nights
## How hard the crew wants it. The host picks one with the job. A worse night
## pays more, and the board remembers the worst one the crew got away with, in
## the heist's `jobs_done` as "night_" + job.

## name, what is different, and the numbers: what bags and dares are worth,
## seconds the police are earlier, officers added to each wave, how fast guards
## notice, how hard officers hit, how much they take, and from which wave on
## heavies come.
const ALL: Array[Dictionary] = [
	{"name": "Slow night", "about": "The usual guards, half asleep", "pay": 1.0,
			"early": 0.0, "officers": 0, "eyes": 1.0, "damage": 1.0, "health": 1.0, "heavies_from": 2},
	{"name": "Busy night", "about": "Sharper guards. Police come 6 s sooner, with one more, and hit harder", "pay": 1.5,
			"early": 6.0, "officers": 1, "eyes": 1.2, "damage": 1.3, "health": 1.15, "heavies_from": 2},
	{"name": "Bad night", "about": "Guards miss nothing. Two more police each time, and heavies from the start", "pay": 2.25,
			"early": 10.0, "officers": 2, "eyes": 1.45, "damage": 1.65, "health": 1.3, "heavies_from": 1},
]


## The worst night this job was done on, or -1.
static func best(job: StringName, done: Dictionary) -> int:
	return int(done.get("night_" + job, -1 if not done.has(job) else 0))


static func mark(job: StringName, night: int, done: Dictionary) -> void:
	done["night_" + job] = maxi(night, best(job, done))
