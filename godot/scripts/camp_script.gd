# Dialogue for the camp test. Same format as the web game's scene scripts:
#   { who, mood, line, thought }       a line of dialogue
#   { choice: [ { text, steps } ] }    a choice
#   { do: "name" }                     calls main.gd → do_action(name)
#   { if: "flag", steps } / { if_not: "flag", steps }
# Ebain's own lines are tagged  # Ebain   and Claude's drafts  # DRAFT.
extends RefCounted

# ---------------- Scene 1, playable: "The Map" ----------------
# Same beats as the web game's scene1_the_map.js, but you walk Skorn to the bag and the fire yourself.
const INTRO := [
	{ "who": "narrator", "line": "Chudmoor. Night. The night before the greatest quest of their lives." }, # Ebain (11/30: Caelid → Chudmoor, after the new intro)
	{ "who": "narrator", "line": "The quest for the metocy." }, # Ebain
	{ "who": "lykor", "mood": "flattered", "line": "Dat metocy gon be gah tomorrow, on the absolute." }, # Ebain
	{ "who": "skorn", "line": "Man, it's about cold as a motherfucker. We could get the fire going, though." }, # Ebain
	{ "who": "lykor", "line": "Aight bet. But don't touch my bag, though." }, # Ebain
	{ "who": "skorn", "line": "Why would I touch yo bag, mud?" }, # DRAFT
	{ "who": "skorn", "thought": true, "line": "Alright, where the fuck is some fire starter? I'm tryna get this bitch going." }, # Ebain
	{ "who": "skorn", "thought": true, "line": "Man, fuck this jit Lykor. He probably got some gas fire starter in his bag." }, # Ebain
	{ "who": "narrator", "line": "(WASD to walk, E to interact. Get the fire going.)" },
]

# Before the fire: walking up to the bag
const BAG_GRAB := [
	{ "do": "grab_map" },
	{ "who": "narrator", "line": "Skorn got: Important-Looking Paper." }, # Ebain
	{ "who": "narrator", "line": "It reads: \"M̷Ꭺ̵Ꮲ̶ ̸Ƭ̷Ө̴ ̵Ƭ̶Ң̸Ɛ̷ ̴M̵Ɛ̶Ƭ̸Ө̷C̴Ɏ̵\" (Skorn cannot read)" }, # Ebain
	{ "who": "skorn", "thought": true, "line": "Bunch of squiggly ass lines. Yeah, that's fire starter." }, # DRAFT
]

# Using the paper on the fire pit — the rest of Scene 1
const BURN := [
	{ "do": "burn_map" },
	{ "who": "lykor", "line": "Damn, you started that up quick. Good shit, dude." }, # Ebain
	{ "who": "skorn", "mood": "smug", "line": "Yeah, I just used the paper that was in your bag. I don't know why you said I couldn't use your bag." }, # Ebain
	{ "who": "lykor", "line": "Say you swear to the absolute." }, # Ebain
	{ "who": "skorn", "mood": "confused", "line": "What? What are you talking about, mud?" }, # Ebain
	{ "do": "freakout" },
	{ "who": "lykor", "mood": "shocked", "line": "BRO. THAT WAS THE MAP TO THE METOCY. THE ONLY MAP." }, # DRAFT
	{ "who": "xylo", "mood": "vision", "line": "On my Dragon Mama... I seen this in a vision. I just ain't think it'd be this dumb." }, # DRAFT
	{ "who": "skorn", "mood": "angry", "line": "Then why the fuck you leave it in a bag?! Bags is for fire starter!" }, # DRAFT
	{ "who": "lykor", "mood": "angry", "line": "Bags is for MAPS, Skorn!" }, # DRAFT
	{ "who": "skorn", "line": "Not no more." }, # DRAFT
	{ "who": "xylo", "line": "Chill. Them goblins up north know every road in Caelid. We just ask them." }, # DRAFT
	{ "who": "lykor", "line": "Bet. We leave at sunrise. And nobody touch NUN." }, # DRAFT
	{ "do": "party_up" },
	{ "who": "narrator", "line": "(Explore the camp. Q switches who you control. Tab opens your inventory.)" },
]

# Before the fire is lit
const PRE_FIRE := {
	"pit": [
		{ "who": "skorn", "thought": true, "line": "Can't start a fire with nothing. Need some fire starter." }, # DRAFT
	],
	"pit_with_map": BURN,
	"bag": BAG_GRAB,
	"lykor": [
		{ "who": "lykor", "line": "Aight bet. But don't touch my bag, though." }, # Ebain
	],
	"xylo": [
		{ "who": "skorn", "thought": true, "line": "…He don't got no fire starter. He got a book." }, # DRAFT
	],
	"tent": [
		{ "who": "skorn", "thought": true, "line": "Ain't no fire starter in the tent. Just Xylo's lore books. Too heavy to burn." }, # DRAFT
	],
	"goblin": [
		{ "who": "goblin", "line": "Ayo. Y'all got a light?" }, # DRAFT
		{ "who": "skorn", "mood": "angry", "line": "Do it LOOK like we got a light?" }, # DRAFT
	],
}

# ---------------- After the fire (free roam) ----------------
# Talking to a party member who isn't the one you're controlling
const TALK := {
	"lykor": [
		{ "if": "bag_checked", "steps": [
			{ "who": "lykor", "mood": "angry", "line": "Why is my bag opened?" }, # DRAFT
			{ "who": "skorn", "thought": true, "line": "Act natural." }, # DRAFT
		] },
		{ "who": "lykor", "mood": "flattered", "line": "Dat metocy gon be gah tomorrow, on the absolute." }, # Ebain
		{ "choice": [
			{ "text": "Ask about his bag", "steps": [
				{ "who": "lykor", "line": "Aight bet. But don't touch my bag, though." }, # Ebain
				{ "who": "skorn", "mood": "smug", "line": "Why would I touch yo bag, mud?" }, # DRAFT (same as web Scene 1)
			] },
			{ "text": "Compliment his hair", "steps": [
				{ "who": "lykor", "mood": "flattered", "line": "I know. The conditioner is doing numbers tonight." }, # DRAFT
			] },
			{ "text": "Leave", "steps": [] },
		] },
	],
	"xylo": [
		{ "who": "xylo", "mood": "vision", "line": "Deloye Lore, Volume 4, says the night before a quest is sacred." }, # DRAFT
		{ "who": "skorn", "mood": "confused", "line": "What it say about the metocy?" }, # DRAFT
		{ "who": "xylo", "mood": "unimpressed", "line": "Nothing. There is no lore." }, # DRAFT
	],
	"skorn": [
		{ "who": "skorn", "line": "Man, it's about cold as a mufug." }, # Ebain (11/24 reword)
		{ "who": "skorn", "mood": "smug", "line": "Good thing I got the fire going though." }, # DRAFT
	],
}

# Objects and NPCs around camp
const OBJECTS := {
	"fire": [
		{ "who": "narrator", "line": "The campfire. Burning bright. Suspiciously bright." }, # DRAFT
		{ "who": "skorn", "mood": "smug", "line": "Best fire starter I ever used." }, # DRAFT
	],
	"map": [
		{ "who": "skorn", "thought": true, "line": "Bunch of squiggly ass lines." }, # DRAFT (from web Scene 1)
		{ "who": "lykor", "mood": "shocked", "line": "Dumbass Skorn burning our only map to the metocy, fuck you Skorn, you on some bullshit, I put that on the set." }, # Ebain (11/25 reword; he wrote "meh toe see")
	],
	"bag": [
		{ "choice": [
			{ "text": "Look inside", "steps": [
				{ "do": "check_bag" },
				{ "who": "lykor", "mood": "angry", "line": "Don't touch my bag, doe!" }, # Ebain (adapted)
			] },
			{ "text": "Leave it alone", "steps": [
				{ "who": "skorn", "thought": true, "line": "Already touched it once. That's enough for one night." }, # DRAFT
			] },
		] },
	],
	"tent": [
		{ "who": "skorn", "line": "I'm not tired. I'm finna stay up and guard the fire." }, # DRAFT (Ebain approved voicing 11/25)
		{ "who": "xylo", "mood": "unimpressed", "line": "Guard it from what." }, # DRAFT
		{ "who": "skorn", "mood": "angry", "line": "From… other fires." }, # DRAFT (Ebain approved voicing 11/25)
	],
	"goblin": [
		{ "who": "goblin", "line": "Ayo. Y'all hiring?" }, # DRAFT
		{ "choice": [
			{ "text": "What can you do?", "steps": [
				{ "who": "goblin", "line": "I can hold a spoon." }, # DRAFT
				{ "who": "skorn", "mood": "smug", "line": "…Respect." }, # DRAFT
			] },
			{ "text": "Nah", "steps": [
				{ "who": "goblin", "line": "Damn. Aight. My village is up north if y'all change your mind." }, # DRAFT
			] },
		] },
	],
}

# ---------------- Bedtime → the next morning (Asar 11/22) ----------------
# After the fire, the tents say "Sleep in". Skorn swears he'll stay up; Lykor and Xylo turn in; morning comes.
const SLEEP := [
	{ "who": "skorn", "line": "I'm not tired. I'm finna stay up and guard the fire." }, # DRAFT (Ebain approved voicing 11/25)
	{ "who": "xylo", "mood": "unimpressed", "line": "Guard it from what." }, # DRAFT
	{ "who": "skorn", "mood": "angry", "line": "From… other fires." }, # DRAFT (Ebain approved voicing 11/25)
	{ "do": "go_to_sleep" },
]
# Trying to walk out of camp at night, before sleeping
const NIGHT_BLOCK := [
	{ "who": "lykor", "line": "Bet. We leave at sunrise. And nobody touch NUN." }, # DRAFT
]
# The camp reloads in daylight: Skorn fell asleep face-down by the fire he was "guarding"
const MORNING := [
	{ "who": "narrator", "line": "The next morning…" }, # Ebain
	{ "do": "skorn_wakes" },
	{ "who": "lykor", "line": "Aight, new rule: Skorn don't hold nothing. I'm leading." }, # DRAFT
	{ "who": "skorn", "mood": "confused", "line": "Bet, my fault. I'm dumb as hell." }, # Ebain
]

# (Mattias's lines are from Scene 4 — The Pass. Kept here for when that area is built.)
# Walking down the dark path
const MATTIAS := [
	{ "who": "mattias", "line": "You had called?" }, # Ebain
	{ "who": "skorn", "mood": "shocked", "line": "Wizard jit? What are you doing here?" }, # Ebain (11/25 reword)
	{ "do": "mattias_vanish" },
	{ "who": "xylo", "mood": "shocked", "line": "I did not see ts coming. Ts was not in the Deloye Lore scripture." }, # Ebain
]

# New Game intro (camp.gd _begin, over intro_caelid.ogv = Ebain's 2 Flow Studio clips, 25 s): [from s, to s, line].
# Ebain approved this serious script 11/30 (BRAINSTORM "From Caelid to Chudmoor"). Narrator voice: voice batch
# tools/voice_batches/2026-11-30_intro; until it's imported the lines show as subtitles only.
# (12/02) retimed to the voices: each window = its recording + a beat, so nothing gets cut off. The video's land
# section (0-15.9 s) is slowed ×1.33 so the lines fit: lava 0-6 s, the green land 6-21.2 s, the trio from 21.2 s
# (the cut lands right after "...Chudmoor."), the campfire at the end. The pauses inside the takes were tightened.
const INTRO_SUBS := [
	[0.3, 4.2, "Long ago, this land was called Caelid."], # Ebain
	[4.3, 7.4, "A scorched, untamed realm of ash and fire."], # Ebain
	[7.5, 13.9, "Then, slowly, civilization took root... and spread into the wilds."], # Ebain
	[14.1, 20.9, "Caelid was gone. In its place rose a new realm... Chudmoor."], # Ebain
	[21.6, 24.8, "Three travelers set out in search of one thing."], # Ebain
	[27.2, 29.9, "The metocy."], # Ebain
]
