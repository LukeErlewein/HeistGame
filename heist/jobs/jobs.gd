class_name Jobs
## All contracts, in the order the job board shows them, what loot is worth,
## and what a crew can buy before going in.

const FIRST := &"safe"
const ALL: Dictionary[StringName, Job] = {
	&"safe": preload("res://heist/jobs/safe.tres"),
	&"vault": preload("res://heist/jobs/vault.tres"),
	&"everything": preload("res://heist/jobs/everything.tres"),
	&"files": preload("res://heist/jobs/files.tres"),
	&"deposit": preload("res://heist/jobs/deposit.tres"),
	&"voice": preload("res://heist/jobs/voice.tres"),
	&"tapes": preload("res://heist/jobs/tapes.tres"),
}

## By a bag's `contents`. "" is the safe's bag.
const WORTH: Dictionary[String, int] = {
	"": 15000,
	"the guns": 9000,
	"the chrome hands": 6000,
	"the memory chips": 5000,
	"the till money": 2500,
	"the savings": 4000,
	"the heirlooms": 6500,
	"the stolen parts": 5500,
	"the gold": 22000,
	"the bearer chips": 14000,
	"the relic": 18000,
	"the teller cash": 4000,
	"the payroll": 7000,
	"the ATM cash": 6000,
	"the blackmail files": 9000,
	"the bearer bonds": 8000,
	"the bullion": 26000,
	"the diamonds": 20000,
	"the stolen painting": 16000,
	"the bar cash": 4500,
	"the good bottles": 5000,
	"the door money": 5500,
	"the lost property": 4000,
	"the stage masks": 7500,
	"the voice": 15000,
	"the master tapes": 25000,
	"the royalties": 17000,
	"the parcel": 7000,
}

## Name, what it does, and price. Used up on one job.
const PREP: Dictionary[StringName, Array] = {
	&"side_door": ["Bribe the night staff", "The staff door in the side alley is unlocked.", 3000],
	&"code": ["Buy the safe code", "You know the safe code from the start.", 5000],
	&"jammer": ["Phone jammer", "The first police take 25 seconds longer.", 4000],
	&"cameras": ["Pay the camera technician", "Cameras and lasers are off for the first 75 seconds.", 5000],
	&"drill": ["Diamond drill bit", "The vault drill is twice as fast and never jams.", 6000],
	&"charge": ["Second charge", "The Safecracker brings two breaching charges.", 4500],
}


## What to call a site when there is little room.
## What to do for loot that isn't in a vault. The rest is.
const FIND_IT: Dictionary[String, String] = {
	"the blackmail files": "Find the blackmail files",
	"the voice": "Take the DJ's voice from the stage",
	"the stage masks": "Get the stage masks from the dressing room",
	"the master tapes": "Get the master tapes out of the cold store",
}
const PLACES: Dictionary[StringName, String] = {&"PawnShop": "Ozmo's", &"Bank": "Bank", &"Club": "Flatline"}


static func find(id: StringName) -> Job:
	return ALL.get(id, ALL[FIRST])


static func worth(contents: String) -> int:
	return WORTH.get(contents, 3000)


static func price(prep: Array) -> int:
	return prep.reduce(func(sum: int, id: StringName) -> int: return sum + PREP[id][2], 0)


static func money(amount: int) -> String:
	var digits := str(absi(amount))
	for i in range(digits.length() - 3, 0, -3):
		digits = digits.insert(i, ",")
	return ("-$" if amount < 0 else "$") + digits


static func find_it(contents: String) -> String:
	return FIND_IT.get(contents, "Get %s out of the vault" % contents)
