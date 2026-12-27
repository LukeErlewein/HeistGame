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
		"now": "Say the words into the intercom in the stair hall. The guards will leave the building",
		"done": "The guards are out front, seeing nothing",
	},
	&"lullaby": {
		"site": &"PawnShop", "title": "Sweet Dreams", "clues": [&"o_doctor", &"o_lullaby"],
		"now": "Play the song on the tape player by Ozmo's bed. Nothing will wake him",
		"done": "Ozmo is dreaming of his mother",
	},
	&"gerald": {
		"site": &"PawnShop", "title": "Happy Birthday, Gerald", "clues": [&"o_card", &"o_photo"], "vault": true,
		"now": "Gerald's birthday is the vault's combination. Try it",
		"done": "Gerald opened the vault",
	},
	# --- The Last National Bank ---
	&"audit": {
		"site": &"Bank", "title": "The Audit", "clues": [&"k_memo", &"k_order"],
		"now": "Call an audit on the microphone at the end of the teller counter. The guards will go and face a wall",
		"done": "The guards are facing a wall, as ordered",
	},
	&"kevin": {
		"site": &"Bank", "title": "Kevin's Last Day", "clues": [&"k_resign", &"k_boat"],
		"now": "Log in as Kevin at the desk in the guard room. It runs the cameras and the lasers",
		"done": "Kevin switched the cameras and lasers off for a while",
	},
	&"dividend": {
		"site": &"Bank", "title": "Rest in Peace, Dividend", "clues": [&"k_obituary", &"k_plaque"], "vault": true,
		"now": "The cat's dates are the vault's combination. Try it",
		"done": "Dividend opened the vault",
	},
	# --- The Flatline ---
	&"lastbreath": {
		"site": &"Club", "title": "Last Breath", "clues": [&"f_rider", &"f_setlist"],
		"now": "Request Last Breath at the DJ's booth. Security will come and hold back the crowd",
		"done": "Security is at the stage, holding back nobody",
	},
	&"understudy": {
		"site": &"Club", "title": "The Understudy", "clues": [&"f_invoice", &"f_school"],
		"now": "Log in as Norbert at the desk in the security room. NULL and the cameras share a computer",
		"done": "Norbert is restarting. So are the cameras and lasers",
	},
	&"flatline": {
		"site": &"Club", "title": "Time of Death", "clues": [&"f_death", &"f_plaque"], "vault": true,
		"now": "His first show and his last night are the vault's combination. Try it",
		"done": "NULL opened the vault",
	},
}

## `where` helps the crew find the clue once they have another of its story.
const CLUES := {
	&"o_letter": {
		"site": &"PawnShop", "prompt": "Read the letter", "title": "Letter on Ozmo's desk",
		"where": "Crake's letter is somewhere in the office",
		"text": "Ozmo,\n\nMy courier comes at night, by the back. Your guards will not stop him, look at him or remember him. He says our words into the intercom in your stair hall and they go and stand in the street until he is gone.\n\nTeach them the words. Do NOT write the words down.\n\nD. Crake\nThe Last National Bank",
	},
	&"o_words": {
		"site": &"PawnShop", "prompt": "Play the tape", "title": "Tape marked GUARDS, LISTEN DAILY",
		"where": "Ozmo made the guards a tape. Try their break room",
		"text": "(Ozmo, whispering)\n\n\"Okay. Boys. She said don't write it down, so I'm not writing it down. When the intercom says THE CANARY SINGS FLAT, you both go out front and you look at the road. You like the road.\n\nIf anybody asks, there is no canary.\"\n\n(A chair falls over. The tape ends.)",
	},
	&"o_doctor": {
		"site": &"PawnShop", "prompt": "Read the letter", "title": "Letter from Ozmo's doctor",
		"where": "His doctor wrote to him. Look by the till",
		"text": "Dear Mr. Ozmo,\n\nYou are not dying. You wake at every noise because you feel guilty about something. I did not ask what.\n\nYou told me you only ever slept well when your mother sang. Find that old tape of hers and play it by your bed. A bomb would not wake you.\n\nPlease stop paying me in watches.\n\nDr. Lindqvist",
	},
	&"o_lullaby": {
		"site": &"PawnShop", "prompt": "Take the tape", "title": "Tape marked MAMA, DO NOT SELL",
		"where": "His mother's tape must be with the unsold things in the basement",
		"text": "The label has been crossed out and rewritten four times:\n\nFOR SALE $4\nFOR SALE $400\nNOT FOR SALE\nMAMA, DO NOT SELL\n\nA woman hums, slightly off key. In the background a small boy tries to sell her a spoon.",
	},
	&"o_card": {
		"site": &"PawnShop", "prompt": "Read the card", "title": "Birthday card",
		"where": "There is a birthday card near one of the gnomes",
		"text": "HAPPY BIRTHDAY GERALD!\n\nEverybody in this city wants something from me. You just stand there. You are the only one I would trust with a vault, so I did.\n\nYour day is the only number I never forget.\n\nYour friend, Ozmo\n\n(Gerald is a garden gnome.)",
	},
	&"o_photo": {
		"site": &"PawnShop", "prompt": "Look at the photo", "title": "Framed photo upstairs",
		"where": "Ozmo keeps a photo of Gerald upstairs",
		"text": "Ozmo, much younger, holds a garden gnome in front of a burned down garden center. He is crying. The gnome is not.\n\nOn the back: GERALD. FOUND 11-04-87. BEST DAY.",
	},
	&"o_ledger": {
		"site": &"PawnShop", "prompt": "Read the ledger", "title": "The second ledger",
		"text": "IN, from D. Crake, the bank: wedding rings, 212. Somebody's trombone. The gold.\nOUT, to D. Crake: 80 percent.\n\nShe takes it from people who miss one payment. I sell it. She says this is called banking.\n\nIn the margin: She asked how many guards I have. And which nights. Why would she ask that?",
	},
	&"o_ticket": {
		"site": &"PawnShop", "prompt": "Look at the ticket", "title": "One way ticket",
		"text": "ONE WAY. TWO SEATS. Leaves Friday, 06:10.\n\nPassenger 1: OZMO, O.\nPassenger 2: GERALD (GNOME)\n\nA note is clipped to it: She is going to rob herself and hang it on me. Not if I am on a beach.",
	},
	&"o_android": {
		"site": &"PawnShop", "prompt": "Read the note", "title": "Note under a wrench",
		"text": "To whoever fixes unit 7:\n\nI am not broken. I stopped because I recognized the ring I was polishing. It belonged to the family I used to work for.\n\nPlease put me back together wrong.\n\n7",
	},
	&"k_memo": {
		"site": &"Bank", "prompt": "Read the memo", "title": "Memo to all guards",
		"where": "Crake sent the guards a memo. Try the desk in the guard room",
		"text": "TO: SECURITY\nFROM: D. CRAKE\n\nSome night this month there will be an AUDIT. You will hear it over the speakers. Go to the guard room at once and face the wall. An auditor's face is confidential.\n\nIf the vault is empty afterwards, that is what an audit looks like.",
	},
	&"k_order": {
		"site": &"Bank", "prompt": "Read the carbon copy", "title": "Carbon copy of a job order",
		"where": "Whoever ordered this kept a copy. Try the manager's desk",
		"text": "JOB ORDER, COPY\n\nCrew: the ones with the noodle van. Cheap, loud, easy to describe.\nJob 1: Ozmo's Pawn. Get back what he skimmed.\nJob 2: my own bank. Announce the audit from the teller counter so the guards see nothing. Claim on the insurance. Blame Ozmo. Then call the police on the van.\n\nSigned, YOUR CLIENT\n\nIt is the order from your job board. She hired you.",
	},
	&"k_resign": {
		"site": &"Bank", "prompt": "Read the letter", "title": "Kevin's resignation",
		"where": "Kevin left his resignation with the tellers",
		"text": "Dear Ms. Crake,\n\nI quit. For nine years I have watched six screens. Nothing has ever happened on any of them. I am going to live on my boat.\n\nI told you that using a boat's name as the password for the cameras and lasers was a bad idea. You said nobody would ever care what my boat is called.\n\nNobody ever asked, no.\n\nKevin",
	},
	&"k_boat": {
		"site": &"Bank", "prompt": "Look at the photo", "title": "Photo on Kevin's locker",
		"where": "There must be a picture of that boat. Try his locker",
		"text": "A very small boat on a very gray sea. Kevin is waving with both arms.\n\nThe name on the side, in careful letters: OVERTIME.",
	},
	&"k_obituary": {
		"site": &"Bank", "prompt": "Read the clipping", "title": "Newspaper clipping",
		"where": "The archive kept the cat's obituary",
		"text": "BANKER BURIES CAT, CLOSES BANK FOR A WEEK\n\nDelphine Crake, who last year took 1,100 homes without a word, wept openly for her cat, Dividend.\n\n\"He is in everything I lock away,\" she said. \"You only need to know when he came and when he went.\"\n\nHis statue stands in the bank's lobby.",
	},
	&"k_plaque": {
		"site": &"Bank", "prompt": "Read the plaque", "title": "Plaque in the lobby",
		"where": "The cat's statue in the lobby has a plaque",
		"text": "DIVIDEND\n\nCame 03-19. Went 08-02.\n\nHE NEVER ASKED FOR A LOAN",
	},
	&"k_policy": {
		"site": &"Bank", "prompt": "Read the policy", "title": "Insurance policy",
		"text": "The vault is insured for four times what is in it.\n\nPaid if: robbed by strangers.\nNot paid if: robbed by staff, relatives, or THE POLICY HOLDER.\n\nThat last line has been circled in red. Next to it: So find some strangers.",
	},
	&"k_ozmo": {
		"site": &"Bank", "prompt": "Read the file", "title": "Client file: OZMO",
		"text": "Ozmo borrowed $900 for his mother's hospital, 26 years ago.\n\nHe has paid back $214,000. He still owes $900.\n\nNotes: Cries easily. Fond of a gnome. Will do anything you say if you mention the house.\n\nUseful. Keep.",
	},
	&"f_rider": {
		"site": &"Club", "prompt": "Read the rider", "title": "What the artist needs",
		"where": "Every artist has a list of demands. Try the dressing room",
		"text": "NULL REQUIRES:\n\n1 power socket, grounded\n0 drinks\n0 food\n0 questions\n\nDuring his most famous song ALL SECURITY must stand at the stage and hold back the crowd. All of it. Every time. Even if there is no crowd.\n\nNo exceptions. It looks bad on video.",
	},
	&"f_setlist": {
		"site": &"Club", "prompt": "Read the set list", "title": "Set list with rings from glasses",
		"where": "Somebody left a set list on the bar",
		"text": "TONIGHT\n1. Pulse\n2. No Pulse\n3. Pulse (Reprise)\n4. LAST BREATH, the big one, only on request\n5. Again from 1\n\nIn another hand: same as yesterday. Same as every day since the ambulance.",
	},
	&"f_invoice": {
		"site": &"Club", "prompt": "Read the invoice", "title": "Repair bill for unit NULL-4",
		"where": "Somebody repairs the DJ. There should be a bill near his tools",
		"text": "Unit NULL-4: new wrist, new neck, 2 hours.\n\nWARNING: you run him on the same computer as your cameras and lasers. If he hangs, log in under his REAL NAME and restart. All of it will be off for a minute and a half.\n\nBuy a second computer, Silas.",
	},
	&"f_school": {
		"site": &"Club", "prompt": "Look at the photo", "title": "School photo from the lost property",
		"where": "Nobody is born with the name NULL. Something of his may be in the lost property",
		"text": "A thin boy with enormous headphones, next to a smaller child holding a screwdriver.\n\nOn the back: Norbert Ull, 14, and M., who does all the wiring.",
	},
	&"f_death": {
		"site": &"Club", "prompt": "Read the certificate", "title": "A certificate nobody filed",
		"where": "If he is dead there is paper. The owner would keep it close",
		"text": "NAME: Ull, Norbert\nTIME: 03:12, during the encore\nDATE: 09-14\nCAUSE: played for 31 hours. Nobody told him he could stop.\n\nPaper clipped to it: DO NOT FILE. We have a show tomorrow. S.V.",
	},
	&"f_plaque": {
		"site": &"Club", "prompt": "Read the plaque", "title": "Plaque under the gold record",
		"where": "There is a gold record on the wall by the toilets",
		"text": "NULL\n\nFIRST SHOW 05-22\n\nHE WILL NEVER LEAVE US\n(contract, page 9)",
	},
	&"f_contract": {
		"site": &"Club", "prompt": "Read the contract", "title": "Contract used as a coaster",
		"text": "All songs by NULL are written by M., \"sound engineer, goes by Moth\".\n\nPaid once: $300.\nRoyalties: none.\nCredit: none.\nMay talk about this: never.",
	},
	&"f_crake": {
		"site": &"Club", "prompt": "Read the letter", "title": "Letter on cold paper",
		"text": "Silas,\n\nYou borrowed four million against the future income of a man who is in your freezer. I admire that. I have told nobody.\n\nThe rate is now 60 percent.\n\nD. Crake, The Last National Bank",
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
