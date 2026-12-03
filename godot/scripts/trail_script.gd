# Lines for the Goblin Woods Trail (camp → trail → village). Asar's troll line and choices are used verbatim (# Asar).
# Everything else is # DRAFT (Ebain has the final say). No narrator lines here: only recorded narrator lines stay in the game.
extends RefCounted

const TROLL := "Bridge Troll"   # one-off speaker name (portrait: assets/portraits/troll.png)

const TROLL_MEET := [
	{ "who": "troll", "name": TROLL, "portrait": "troll", "line": "Y'all had said i could get some bussy?" }, # Asar
	{ "choice": [
		{ "text": "It's good", "outcome": "troll_good", "steps": [ # Asar
			{ "who": "troll", "name": TROLL, "portrait": "troll", "line": "Aight bet", "voice": "troll/troll_clone_aight_bet.ogg" }, # Asar (his own take, 12/02; not the giant's "Aight. Bet.")
			{ "do": "troll_walk" },   # (Asar 11/28) the troll + Xylo start walking to the hut, and the lines play while they walk
			{ "who": "lykor", "line": "I always knew you were on that type timing" }, # Ebain
			{ "who": "xylo", "line": "Shut up Lykor" }, # Ebain
			{ "do": "troll_enter" },   # the troll goes in, Xylo follows: the video + the love and light clips
			{ "do": "xylo_back_out" },   # then Xylo walks back out and says it (Asar 11/28: no knock needed)
			{ "who": "xylo", "line": "Damn he was digging in me, folk" }, # Asar
			{ "do": "cam_face:skorn" },   # (Ebain 12/02) hard cut, deadpan
			{ "who": "skorn", "line": "That's insane" }, # Ebain
			{ "do": "xylo_rejoin" },
		] },
		{ "text": "Bad.", "outcome": "troll_bad", "steps": [ # Asar
			{ "who": "troll", "name": TROLL, "portrait": "troll", "line": "BAD?!" }, # DRAFT
			{ "do": "troll_fight" },
		] },
	] },
]

# talking to him again after you ran from the fight
const TROLL_AGAIN := TROLL_MEET


# knocking on the troll's hut (only for old saves that stopped with Xylo still inside): Xylo comes back out
const XYLO_OUT := [
	{ "do": "knock" },
	{ "who": "xylo", "line": "Damn he was digging in me, folk" }, # Asar
	{ "do": "cam_face:skorn" },   # (Ebain 12/02) hard cut, deadpan
	{ "who": "skorn", "line": "That's insane" }, # Ebain
	{ "do": "xylo_rejoin" },
]

const HUT_SEARCH := [
	{ "do": "hut_loot" },
]

const CHEST := [
	{ "do": "chest_loot" },
]
