class_name Twists
## Something is different tonight. The host draws one as a job starts, and it is
## sent to everyone as the heist's `twist`. Moth tells the crew.
## Start the game with -- --no-surprises to leave them out, for tests.

## How often a night is ordinary.
const NOTHING := 0.2

## id -> [what the screen says, what Moth says].
const ALL: Dictionary[StringName, Array] = {
	&"strike": ["Police strike: they come 30 s later", "Half the police are on strike tonight. They'll still come, but not fast."],
	&"cameras": ["Every camera is broken", "Their camera contract ran out yesterday. Every one of them is dark tonight."],
	&"jumpy": ["Jumpy guards, everything pays 25% more", "They had a break-in last week and the guards are jumpy. I got the client to pay a quarter more."],
	&"rich": ["The safe's bag is worth double", "They haven't been to deposit all week. Whatever is in that safe, there's double."],
	&"tired": ["Tired guards: slow to notice, long breaks", "The guards are on their second shift in a row. They're slow tonight."],
	&"storm": ["Loud rain: your steps carry half as far", "Listen to that rain. They won't hear your steps."],
	&"blackout": ["The power is out for the first minute", "The whole block just lost power. You have about a minute of dark. Use it."],
	&"parcel": ["A parcel waits by the front door", "A courier left a parcel at the front door and nobody has signed for it. Take it."],
}
## Where the parcel lies, seen from the middle of the site.
const PARCEL: Dictionary[StringName, Vector3] = {
	&"PawnShop": Vector3(8.2, 0.4, 7.2), &"Bank": Vector3(1.7, 0.4, 11.3), &"Club": Vector3(-10.6, 0.4, 8.8),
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
