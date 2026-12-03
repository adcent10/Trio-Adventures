# Charis's F80 questline "Stage 0: Shiny Lawn Ornament" (Ebain 11/28): every line. Plan: CHARIS_QUEST_PLAN.md.
# Ebain's wording is verbatim (# Ebain); the rest is # DRAFT for him to rewrite. Steps with "do" run F80.action()
# (f80.gd) through the area's _on_action. "hub" = a choice hub (dialogue.gd): picked options grey out, Leave closes it.

# ---- walking up to the car (a speech bubble, every time you get close)
const LYKOR_APPROACH := { "who": "lykor", "line": "Is that an F80 Sakhir Orange M3? With a carbon fiber roof and heads-up display? I wonder if T S has a stage 2 tune." } # Ebain (Ebain said "hood" first, then said the car has a carbon roof)

const WHATS_WRONG := [
	{ "who": "charis", "line": "Crank hub. It's a known thing, don't worry about it. It won't start." }, # DRAFT
	{ "who": "charis", "line": "AND I bought this new detailing spray, right? Left watermarks all over my hood. I've been scrubbing all afternoon." }, # DRAFT
	{ "who": "charis", "line": "I got the new crank hub inside. I just need a crank locking tool and some product that actually works. And extra hands." }, # DRAFT
	{ "choice": [
		{ "text": "We got you.", "steps": [ # DRAFT (choice text)
			{ "do": "f80_start" },
			{ "who": "charis", "line": "Bet. Haggle's got the product. The tool, I don't know. Somebody big and ugly with a chest full of junk." }, # DRAFT
		] },
		{ "text": "Nah.", "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "Then get off my driveway." }, # DRAFT
		] },
	] },
]

const INTRO_HUB := [
	{ "hub": [
		{ "text": "We was just looking, folk.", "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "Look with your eyes. Not your hands. Not your breath. Back up." }, # DRAFT
		] },
		{ "text": "Is it Stage 2?", "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "It WAS Stage 2. Right now it's Stage Zero. It's a lawn ornament." }, # DRAFT
			{ "do": "cam_zoom:charis" },   # (12/02) camera: DRAFT placement
		] },
		{ "text": "Can we come inside?", "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "No. Absolutely not. Not while my baby's like this." }, # DRAFT
		] },
		{ "text": "What's wrong with it?", "steps": WHATS_WRONG }, # DRAFT (choice text)
		{ "text": "Leave", "leave": true, "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "Yeah. Keep walking." }, # DRAFT
		] },
	], "until": "f80Started" },
]

# ---- E on the car before you've met Charis
const CAR_LOOK := [
	{ "who": "xylo", "mood": "happy", "line": "Dat bih compy" }, # Ebain
	{ "do": "cam_zoom:xylo" },   # (12/02) camera: DRAFT placement
	{ "do": "f80_charis_out" },
	{ "who": "charis", "mood": "angry", "line": "Hey, who are you guys? Don't touch my M3. I paid $50K for that shit. What the fuck is we doin?" }, # Ebain
	{ "do": "f80_met" },
] + INTRO_HUB

# ---- talking to Charis by the car once you've met him (before the quest starts: the same hub again)
const AGAIN_NOT_STARTED := [
	{ "who": "charis", "mood": "angry", "line": "You again. What." }, # DRAFT
] + INTRO_HUB

# ---- quest active: optional chatter + handing in parts
const CHATTER := [
	{ "do": "f80_parts_check" },   # → F80.action picks one of the hand-in branches below, or the hub
]
const CHATTER_HUB := [
	{ "hub": [
		{ "text": "How's the hood?", "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "Don't look at it. Seriously, don't look at it." }, # DRAFT
		] },
		{ "text": "Who's that cat?", "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "That's Morgana. Bahgoots. He's the only one who understands me right now." }, # DRAFT
		] },
		{ "text": "Carbon roof though…", "leader": "lykor", "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "On some type shit", "voice": "charis/charis_clone_on_some_type_shit.ogg" }, # Ebain (his own take, 12/02: voices match by text, so it would borrow Lykor's)
		] },
		{ "text": "(Deloye Lore) Inspect the engine", "leader": "xylo", "steps": [ # DRAFT (choice text)
			{ "who": "xylo", "line": "Deloye Lore, chapter 80, section M3. The crank hub. It slips." }, # DRAFT (Ebain fills in the chapter numbers)
			{ "who": "charis", "line": "...Why does your book know that." }, # DRAFT
		] },
		{ "text": "Where we getting the stuff again?", "steps": [ # DRAFT (choice text)
			{ "who": "charis", "line": "Product's at Haggle's. The tool's in some big ugly guy's chest. Crank hub's inside, on the table." }, # DRAFT
		] },
		{ "text": "Leave", "leave": true, "steps": [] }, # DRAFT (choice text)
	] },
]
const ONLY_PRODUCT := [
	{ "who": "charis", "line": "Great. Now it's just a shiny lawn ornament." }, # Ebain
]
const MISSING := [
	{ "who": "charis", "line": "Where's the rest? I can't torque a crank hub with vibes." }, # DRAFT
]
const ALL_PARTS := [   # tool + product, crank hub still inside
	{ "who": "charis", "mood": "happy", "line": "Oh you actually did it?? Ight. Crank hub's on the table inside. Go grab it. Don't touch NOTHING else." }, # DRAFT
	{ "do": "f80_house_open" },
]
const HUB_IN_HAND := [   # everything, crank hub included → the fix
	{ "who": "charis", "line": "Hold this. Don't drop it. DON'T drop it." }, # DRAFT
	{ "do": "f80_fix" },
]

# ---- the house
const DOOR_LOCKED := [
	{ "who": "narrator", "line": "Locked. Somebody's gooning in there." }, # Ebain
]
const HUB_TOO_EARLY := [   # E on the crank hub before you have the other two parts
	{ "who": "charis", "line": "Not yet! Bring me the stuff first!" }, # DRAFT (yelled from outside)
]
const SHELF_TOUCH := [   # E on the collector shelf: he storms in
	{ "do": "f80_storm_in" },
	{ "who": "charis", "mood": "angry", "line": "Don't touch that." }, # Ebain (very angrily)
	{ "do": "f80_storm_out" },
]

# ---- the fix (Ebain 12/02): his narrator line, then his video (f80.gd FIX_VIDEO). Keys come first now (Morgana has them from the quest start).
const FIX_NARRATOR := [
	{ "who": "narrator", "line": "The trio and Charis fix up the F80 M3 Sakhir Orange and finally get the watermarks off of the hood with the product that actually works." }, # Ebain
]

# ---- Morgana's keys hunt
const STOP_DUMPSTER := { "who": "skorn", "line": "He's not in there. Please tell me he's not in there." } # DRAFT
const STOP_LAMP := { "who": "xylo", "line": "Deloye Lore says follow the cat." } # DRAFT
const CAT_WAIT := { "who": "lykor", "line": "Hold on, he's waiting on us." } # DRAFT (bubble when you fall behind)
const KEYS_FOUND := [   # Dulbers dead: Morgana sits proud next to the keys
	{ "who": "narrator", "line": "Morgana sits next to the keys. He looks very proud of himself." }, # DRAFT
	{ "do": "f80_take_keys" },
]
# Dulbers alive and you HAVEN'T done the Mart scene yet (Ebain 12/02): Morgana runs to the Mart door, Dulbers pops out
# on his own (camera on the door), begs, every choice ends with him pulling you in, and the real Mart scene plays
# (f80.gd adds `enter_shop` + MartScript.SHOP after this). The keys are left by the door after any ending.
const DULBERS_KEYS := [
	{ "do": "f80_cam_door" },
	{ "do": "dulbers_appears" },
	{ "do": "cam_vlog:dulbers" },   # (Ebain 12/02) YouTube vlogger selfie-stick angle
	{ "who": "dulbers", "mood": "grin", "line": "Hey guys, it's your boy Dulbers Frint!" }, # Ebain
	{ "do": "cam_cut:morgana" },   # (12/02) camera: DRAFT placement
	{ "who": "dulbers", "line": "Ayy, these yours? Hold on, hold on. Before I give these back, let me talk to y'all real quick." }, # DRAFT (Ebain 12/02: keep)
	{ "choice": [
		{ "text": "Just give us the keys.", "steps": [] }, # DRAFT (choice text)
		{ "text": "Nah, we good.", "steps": [] }, # DRAFT (choice text)
		{ "text": "...Fine.", "steps": [] }, # DRAFT (choice text)
	] },
	{ "who": "dulbers", "line": "Come on, come on, wait, come in really quick." }, # Ebain
	{ "do": "f80_keys_to_mart" },
]
const KEYS_BY_DOOR := [   # after the Mart scene (any ending): the keys are on the ground by the door
	{ "who": "narrator", "line": "Charis's keys are on the ground by the door. Morgana is guarding them. Badly." }, # DRAFT
	{ "do": "f80_take_keys" },
]
const KEYS_FIRST := { "who": "charis", "line": "Get the keys first folk!" } # Ebain (12/02: just a prompt + his voice, no dialogue)
const CHARIS_LEAVES := [   # the first time you get out of the F80 after the fix video (f80.gd charis_leaves)
	{ "who": "charis", "mood": "happy", "line": "See you at Rat Hawk folk!" }, # Ebain
]
const KEYS_BACK := [   # back at the car with the keys
	{ "who": "charis", "mood": "happy", "line": "MY KEYS. Ight, load up. We going to Rat Hawk." }, # DRAFT
	{ "do": "f80_ride" },
]

# ---- Rat Hawk ride + the casino
const RIDE_NARRATOR := [
	{ "who": "narrator", "line": "Charis drives the trio to the Old Ruins. He parks it very carefully." }, # DRAFT
]
const RIDE_ARRIVE := [
	{ "who": "charis", "line": "Ight, it's down there somewhere. I'll meet y'all at the slots." }, # DRAFT
	{ "who": "charis", "line": "Keys are in it. Scratch it and I'll know." }, # DRAFT (the car's theirs to drive now)
]
const SLOT_TALK := [
	{ "who": "charis", "mood": "happy", "line": "Ayy we won big boys." }, # Asar
	{ "choice": [
		{ "text": "Look at his win", "steps": [{ "do": "charis_photo" }] }, # DRAFT
		{ "text": "Leave", "leave": true, "steps": [] }, # DRAFT
	] },
]

# ---- Pull Up (combat) + the car
const PULL_UP_SHOUT := "SKRRRT. Get out the way!" # DRAFT (Charis, when he rams the enemies)
const CAR_GET_IN := "Keys are in it." # DRAFT (toast when you first drive)
