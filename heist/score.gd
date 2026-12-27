class_name Score
extends Object
## Counts what each player did, and picks the title they get at the end.

const COUNTS := ["bags", "guards", "shots", "hits", "tied", "saves", "downs", "spotted", "hacks"]
## [what, at least, title, what for]. The first one that fits and is still free.
const TITLES := [
	["guards", 6, "One-Person Riot", "most guards broken"],
	["bags", 2, "Pack Mule", "most bags moved"],
	["saves", 1, "Everyone's Best Friend", "most teammates rescued"],
	["tied", 2, "People Person", "most hostages tied"],
	["hacks", 3, "Remote Access", "most things opened from the cameras"],
	["guards", 1, "Bad News", "most guards broken"],
	["bags", 1, "Heavy Lifter", "most bags moved"],
	["downs", 2, "Bullet Collector", "most times on the floor"],
	["spotted", 2, "Not A Ninja", "most times recognized"],
]


static func blank() -> Dictionary:
	var counts := {}
	for what in COUNTS:
		counts[what] = 0
	return counts


## Network id -> [title, what for].
static func titles(report: Dictionary) -> Dictionary:
	var given := {}
	var sharp := 0
	for id: int in report:
		if report[id].shots >= 8 and accuracy(report[id]) >= 60 and (sharp == 0 or accuracy(report[id]) > accuracy(report[sharp])):
			sharp = id
	if sharp:
		given[sharp] = ["Dead Eye", "%d%% of shots hit" % accuracy(report[sharp])]
	for rule: Array in TITLES:
		var best := 0
		for id: int in report:
			if id not in given and report[id][rule[0]] >= rule[1] and (best == 0 or report[id][rule[0]] > report[best][rule[0]]):
				best = id
		if best:
			given[best] = [rule[2], rule[3]]
	for id: int in report:
		if id not in given:
			given[id] = ["Never Here", "left no trace"] if report[id].spotted == 0 and report[id].shots == 0 else ["Along For The Ride", "somebody has to"]
	return given


static func accuracy(counts: Dictionary) -> int:
	return roundi(100.0 * counts.hits / maxi(counts.shots, 1))
