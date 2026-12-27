class_name Stories
## What there is to find out at each site. A story is a few clues to read and
## then one thing to do with what you know. The clues lie in the levels as
## clue.tscn; the thing to do is a lead_prop.tscn, or the vault's combination.

## Paid once per heist when the crew has read everything at a site.
const SCOOP := 5000

const ALL := {
	# --- Ozmo's Pawn ---
	&"courier": {
		"site": &"PawnShop", "title": "The Courier", "clues": [&"o_letter", &"o_words"],
		"now": "Give the pickup code at the intercom in the back hall. The guards will clear the building",
		"done": "The guards are out front until the pickup is done",
	},
	&"lullaby": {
		"site": &"PawnShop", "title": "Sleepless", "clues": [&"o_doctor", &"o_lullaby"],
		"now": "Play the tape on the player beside Ozmo's bed. He will sleep through almost anything",
		"done": "Ozmo is asleep and will stay asleep",
	},
	&"gerald": {
		"site": &"PawnShop", "title": "Daniel", "clues": [&"o_card", &"o_photo"], "vault": true,
		"now": "The vault's combination is his son's birthday. Try it",
		"done": "The vault is open",
	},
	# --- The Last National Bank ---
	&"audit": {
		"site": &"Bank", "title": "The Audit", "clues": [&"k_memo", &"k_order"],
		"now": "Announce the audit on the microphone at the cashiers' counter. The guards will report to the staff room",
		"done": "The guards are waiting in the staff room",
	},
	&"kevin": {
		"site": &"Bank", "title": "Unpaid Leave", "clues": [&"k_resign", &"k_boat"],
		"now": "Log in as K. Pell at the desk in the server room. That account runs the cameras and the lasers",
		"done": "Cameras and lasers are off while the system restarts",
	},
	&"dividend": {
		"site": &"Bank", "title": "Adeline", "clues": [&"k_obituary", &"k_plaque"], "vault": true,
		"now": "The vault's combination is on the memorial in the hall. Try it",
		"done": "The vault is open",
	},
	# --- The Flatline ---
	&"lastbreath": {
		"site": &"Club", "title": "Last Breath", "clues": [&"f_rider", &"f_setlist"],
		"now": "Request Last Breath at the DJ's decks. Security has to come to the stage for it",
		"done": "Security is at the stage until the song ends",
	},
	&"understudy": {
		"site": &"Club", "title": "Unit Four", "clues": [&"f_invoice", &"f_school"],
		"now": "Log in as Norbert at the desk in the security room. The stage unit and the cameras share one computer",
		"done": "The computer is restarting. Cameras and lasers are off",
	},
	&"flatline": {
		"site": &"Club", "title": "Time of Death", "clues": [&"f_death", &"f_plaque"], "vault": true,
		"now": "His first show and his last night are the vault's combination. Try it",
		"done": "The vault is open",
	},
}

## `where` helps the crew find the clue once they have another of its story.
const CLUES := {
	&"o_letter": {
		"site": &"PawnShop", "prompt": "Read the letter", "title": "Letter on office paper",
		"where": "The bank wrote to Ozmo. Look on his office desk",
		"text": "Mr. Ozmo,\n\nOur courier will collect on the usual nights, at the rear door. Your guards are to be outside at the front while he is in the building. He will identify himself at the intercom in the back hall.\n\nYour staff should know the code by heart. Please do not keep it in writing.\n\nD. Crake\nBranch Manager, Last National Bank",
	},
	&"o_words": {
		"site": &"PawnShop", "prompt": "Play the tape", "title": "Tape marked NEW STAFF",
		"where": "New guards have to learn the code somehow. Try the break room",
		"text": "(Ozmo's voice)\n\n\"Night procedure. When somebody says NINE BOXES, NO RECEIPT on the intercom, you both go out front and stay there until he drives off. Ten minutes, usually less.\n\nYou don't look at the van. You don't write anything in the book. If you have questions, ask me, not each other.\"",
	},
	&"o_doctor": {
		"site": &"PawnShop", "prompt": "Read the letter", "title": "Letter from the clinic",
		"where": "His doctor is next door, in the clinic. Look on the counter",
		"text": "PATIENT: OZMO, 61\n\nStill waking five or six times a night at the smallest noise. No physical cause. He says he listens for the door.\n\nThe only full nights he can remember were as a child, when his mother sang. He believes he still has a recording. I advised him to keep it by the bed.\n\nNo further sedatives.\n\nDr. H. Lindqvist",
	},
	&"o_lullaby": {
		"site": &"PawnShop", "prompt": "Take the tape", "title": "Tape marked MOTHER, 1987",
		"where": "His mother's recording must be with the old stock in the basement",
		"text": "A pawn ticket is tied around it:\n\nITEM 4471. HOME RECORDING, 1 PC.\nASKING 40\nASKING 400\nWITHDRAWN\n\nOn the tape a woman sings to a child. She stops halfway to cough, laughs, and starts again.",
	},
	&"o_card": {
		"site": &"PawnShop", "prompt": "Read the card", "title": "Birthday card, never sent",
		"where": "He wrote his son a card. It is somewhere in the workshop",
		"text": "Daniel,\n\nThey tell me letters don't reach you inside. I write one every year anyway.\n\nI kept your room. I changed the lock downstairs to your birthday so I have to think of you every time I open it, which is more than I'd like.\n\nWhen I have paid her off you can come home.\n\nDad",
	},
	&"o_photo": {
		"site": &"PawnShop", "prompt": "Look at the photo", "title": "Framed photo upstairs",
		"where": "There is a photo of Daniel in the flat upstairs",
		"text": "A younger Ozmo outside the shop on its opening day, holding a newborn wrapped in a delivery blanket.\n\nOn the back: Daniel, one day old. 11-04-87.",
	},
	&"o_ledger": {
		"site": &"PawnShop", "prompt": "Read the ledger", "title": "The second ledger",
		"text": "RECEIVED FROM L.N.B.\n212 wedding rings. 1 trombone. 40 prosthetic hands, used. Bullion, 6 bars, for storage.\n\nPAID TO L.N.B.\n80 percent of sales.\n\nIn pencil: They take it from people who miss a payment and I sell it back to the same streets.\n\nLast entry: Crake asked how many guards I have, and on which nights. She has never asked before.",
	},
	&"o_ticket": {
		"site": &"PawnShop", "prompt": "Look at the ticket", "title": "Two tickets out",
		"text": "NORTHERN LINE, SLEEPER, ONE WAY\nFriday 06:10. Two passengers.\n\nOZMO, O.\nOZMO, D.\n\nA note is clipped to it: If the bank is robbed they will look for someone who knew the schedule. That is me. Be gone before then.",
	},
	&"o_android": {
		"site": &"PawnShop", "prompt": "Read the note", "title": "Fault report, unit 7",
		"text": "FAULT: stopped working during ring polishing. No error code.\n\nTECHNICIAN'S NOTE: I asked it. It said it knew the ring. It had worked nine years for the family that owned it.\n\nACTION: wipe and return to service.\n\nIn another hand: Leave it. I'll pay for the unit. O.",
	},
	&"k_memo": {
		"site": &"Bank", "prompt": "Read the memo", "title": "Memo to all guards",
		"where": "The manager wrote to the guards. Try the desk in the security room",
		"text": "TO: ALL SECURITY STAFF\nFROM: D. CRAKE, BRANCH MANAGER\nRE: UNANNOUNCED AUDIT\n\nAn audit will take place one night this month. It will be announced from the cashiers' counter. On hearing it, leave your post and wait in the staff room at the rear until you are called.\n\nDo not observe the auditors. Do not log it.\n\nThis memo is to be destroyed after reading.",
	},
	&"k_order": {
		"site": &"Bank", "prompt": "Read the carbon copy", "title": "Copy of a job order",
		"where": "Whoever planned this kept a copy. Try the manager's office upstairs",
		"text": "CONTRACT WORK, TWO PARTS\n\n1. Ozmo's Pawn. Recover the bullion he is holding for us.\n2. This branch. The crew announces the audit themselves, so the guards are out of the way. We claim on the policy. Ozmo knew the schedule and will be blamed.\n\nOnce the van has left, call the police and give them the plate.\n\nIt is the order from your own job board. She is the client.",
	},
	&"k_resign": {
		"site": &"Bank", "prompt": "Read the letter", "title": "K. Pell's resignation",
		"where": "The man who ran the systems has left. His letter is in the cash office",
		"text": "Ms. Crake,\n\nThis is my notice. Nine years, and last Tuesday your people towed my boat over 61 days on a payment.\n\nYou should know the cameras and the lasers still run on my login, and my password was never anything but the name of that boat. I told you twice to change it.\n\nI won't be coming in to do it.\n\nK. Pell, Systems",
	},
	&"k_boat": {
		"site": &"Bank", "prompt": "Look at the photo", "title": "Collection photo, item 2207",
		"where": "The bank photographs everything it collects. Try the desk with the recovered goods",
		"text": "RECOVERED GOODS, ITEM 2207\nOne wooden boat, 6 m. Owner: PELL, K.\n\nThe photo shows it on a trailer behind the bank, still wet. The name on the side has been painted by hand, more than once: MARGUERITE.",
	},
	&"k_obituary": {
		"site": &"Bank", "prompt": "Read the clipping", "title": "Newspaper clipping",
		"where": "Somebody in the staff kitchen kept the newspaper",
		"text": "BANK MANAGER'S DAUGHTER, 9, DIES AFTER LONG ILLNESS\n\nAdeline Crake was treated at Saint Orsola's for five months. Colleagues say her mother was back at work the day after the funeral, and has not taken a day off since.\n\nA memorial stands in the hall of the Last National Bank. \"I look at those two dates every morning,\" Ms. Crake said. \"I open everything with them.\"",
	},
	&"k_plaque": {
		"site": &"Bank", "prompt": "Read the plaque", "title": "Memorial in the hall",
		"where": "There is a memorial in the hall. Look at the writing desk",
		"text": "ADELINE\n\n03-19  to  08-02\n\nGiven by her mother",
	},
	&"k_policy": {
		"site": &"Bank", "prompt": "Read the policy", "title": "Insurance policy",
		"text": "BURGLARY AND ROBBERY, COMMERCIAL VAULT\n\nSum insured: 4 x declared contents.\n\n7.2  Payable where the loss is caused by persons unknown to the insured.\n7.3  Not payable where the insured, or anyone acting for the insured, has arranged the loss.\n\n7.3 is underlined in pencil.",
	},
	&"k_ozmo": {
		"site": &"Bank", "prompt": "Read the file", "title": "Client file 0009, OZMO",
		"text": "Principal: 900, for a hospital bill. Opened 26 years ago.\nPaid to date: 214,300.\nOutstanding: 900.\n\nCollateral: business, dwelling, one dependent (see D. OZMO, labor contract).\n\nRemarks: cooperative when the son is mentioned. Suitable for storage and resale. Keep open.",
	},
	&"f_rider": {
		"site": &"Club", "prompt": "Read the rider", "title": "Technical rider",
		"where": "The act has a rider. Try the dressing room downstairs",
		"text": "NULL, TECHNICAL RIDER\n\n1 grounded outlet, 32 A.\nNo food. No drink. No interviews.\nNobody touches the performer.\n\nSECURITY: for LAST BREATH, all security staff stand at the stage. This is a condition of the insurance after the crowd got on stage in March. No exceptions.\n\nS. Voss, management",
	},
	&"f_setlist": {
		"site": &"Club", "prompt": "Read the set list", "title": "Set list",
		"where": "There is a set list on the bar",
		"text": "1  PULSE\n2  NO PULSE\n3  COLD ROOM\n4  LAST BREATH (on request only, ask at the decks)\n5  from the top\n\nIn pen, underneath: This is the same list as last night. It's been the same list since September. Does nobody else notice?",
	},
	&"f_invoice": {
		"site": &"Club", "prompt": "Read the invoice", "title": "Repair invoice, unit NULL-4",
		"where": "Somebody services the act. Look for a bill in the plant room",
		"text": "SERVICE, UNIT NULL-4\nLeft wrist, replaced. Neck servo, replaced. 2 h labor.\n\nNOTE TO CLIENT: the unit runs on the same computer as your cameras and lasers. If it hangs, log in with the performer's legal first name and restart. Everything on that machine will be down for about 90 seconds.\n\nWe strongly advise a second computer.",
	},
	&"f_school": {
		"site": &"Club", "prompt": "Look at the photo", "title": "School photo",
		"where": "Nobody is born with the name NULL. Look in the lost property",
		"text": "Two children outside a school gate. The older one wears headphones far too big for him. The younger one is holding a soldering iron.\n\nOn the back: Norbert Ull, 14, and his sister M.",
	},
	&"f_death": {
		"site": &"Club", "prompt": "Read the certificate", "title": "Certificate, not filed",
		"where": "If he is dead there is paper. The owner would keep it in his office",
		"text": "NAME: ULL, NORBERT. AGE 24.\nDATE: 09-14. TIME: 03:12.\nPLACE: on stage.\nCAUSE: heart failure after 31 hours without rest.\n\nA note is clipped to it: Not to be filed. We open Thursday as normal. S.V.",
	},
	&"f_plaque": {
		"site": &"Club", "prompt": "Read the plaque", "title": "Plaque by the toilets",
		"where": "There is a plaque on the wall by the toilets",
		"text": "NULL\nFIRST SHOW IN THIS HOUSE\n05-22",
	},
	&"f_contract": {
		"site": &"Club", "prompt": "Read the contract", "title": "Contract under the counter",
		"text": "All compositions performed as NULL are the work of M. ULL, sound engineer.\n\nOne payment of 300, received.\nNo royalties. No credit.\nThe engineer will not discuss this agreement.\n\nSigned M. Ull. Next to the signature, small: Moth.",
	},
	&"f_crake": {
		"site": &"Club", "prompt": "Read the letter", "title": "Letter from the bank",
		"text": "Mr. Voss,\n\nYou have borrowed four million against the future earnings of a performer who, I understand, has been in your cold store since September.\n\nI have not informed anyone. The rate is now 60 percent.\n\nD. Crake\nBranch Manager, Last National Bank",
	},
}


## Every clue at a site, whether or not it belongs to a story.
static func clues_at(site: StringName) -> Array:
	return CLUES.keys().filter(func(id: StringName) -> bool: return CLUES[id].site == site)


static func story_of(clue: StringName) -> StringName:
	for id: StringName in ALL:
		if clue in ALL[id].clues:
			return id
	return &""
