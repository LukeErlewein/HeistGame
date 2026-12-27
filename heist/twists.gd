class_name Twists
## Something is different tonight. The host draws one as a job starts, and it is
## sent to everyone as the heist's `twist`. Moth tells the crew.
## Start the game with -- --no-surprises to leave them out, for tests.

## How often a night is ordinary.
const NOTHING := 0.2

## id -> [what the screen says, what Moth says].
const ALL: Dictionary[StringName, Array] = {
	&"strike": ["Police strike: they come 30 s later", "The police are on strike tonight. They will still come, just slowly and in a bad mood."],
	&"cameras": ["Every camera is broken", "Somebody didn't pay the camera company. They are all off tonight. Wave at them."],
	&"jumpy": ["Jumpy guards, everything pays 25% more", "They had a break-in last week and the guards are jumpy. I got the client to pay a quarter more."],
	&"rich": ["The safe's bag is worth double", "They had a very good week. Whatever is in that safe, count it twice."],
	&"tired": ["Tired guards: slow to notice, long breaks", "The guards are on their second shift in a row. Even androids get tired, it turns out."],
	&"storm": ["Loud rain: your steps carry half as far", "Listen to that rain. Nobody in there will hear your shoes."],
	&"blackout": ["The power is out for the first minute", "The whole block just lost power. You have about a minute of dark. Use it."],
	&"parcel": ["A parcel waits by the front door", "A courier left a parcel at the front door. It isn't for us. Take it anyway."],
}
## Where the parcel lies, seen from the middle of the site.
const PARCEL: Dictionary[StringName, Vector3] = {
	&"PawnShop": Vector3(-1.5, 0.4, 8.0), &"Bank": Vector3(2.1, 0.4, 11.3), &"Club": Vector3(2.0, 0.4, 11.0),
}


static func draw() -> StringName:
	if "--no-surprises" in OS.get_cmdline_user_args() or randf() < NOTHING:
		return &""
	return ALL.keys().pick_random()


## Host only, once everything else for the job is in place.
static func apply(heist: Node) -> void:
	match heist.twist:
		&"strike":
			heist.police.head_start += 30.0
		&"cameras":
			for camera in heist.here(&"cameras"):
				camera.switch_off(INF)
		&"jumpy":
			for guard in heist.here(&"guards"):
				guard.eyes *= 1.25
		&"tired":
			for guard in heist.here(&"guards"):
				guard.eyes *= 0.75
				guard.patience = 2.0
		&"blackout":
			for box in heist.here(&"fuse_boxes"):
				box.fail(60.0)
		&"parcel":
			heist.leave_parcel(heist.site.to_global(PARCEL[heist.site.name]))


static func pay(heist: Node) -> float:
	return 1.25 if heist.twist == &"jumpy" else 1.0


static func step_noise(heist: Node) -> float:
	return 0.5 if heist.twist == &"storm" else 1.0


static func worth(heist: Node, contents: String) -> int:
	return Jobs.worth(contents) * (2 if heist.twist == &"rich" and contents == "" else 1)
