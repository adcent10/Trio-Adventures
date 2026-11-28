# Charis's F80 Questline: plan (11/28)

Status: **built 11/28** (all 5 steps). How it works: HANDOFF section 1 "Charis's F80 questline". Lines live in `godot/scripts/f80_script.gd` now (that file wins if it and this doc disagree). Ebain's lines verbatim (# Ebain), everything else # DRAFT. Copy into the repo (HANDOFF.md + a plan file) in the next coding chat.

## Story beats
1. **The house is locked** until you talk to Charis. Walk up to the F80 on his driveway and Charis comes out of the house.
2. **Charis is stressed and grumpy:** the car won't start because of crank hub issues, and a new cleaning product he bought left watermarks on the hood. He's spent all afternoon trying to get it off. No guests unless the trio helps.
3. **Three parts, cheap and early, all before the Mountain Pass** (so the car is driveable early):
   - **"Product that actually works"**: sold at Haggle's Stall (goblin village), ~30 gold.
   - **Crank locking tool**: in the bridge troll's chest (opens on both troll paths).
   - **Crank hub**: Charis already has it inside his house; he just needs the trio's help.
4. **The fix**: black screen for a few seconds with fixing/drilling sounds (no video). Charis is hype. Then the keys are missing.
5. **Mini quest: follow Morgana (Bahgoots)** (male) around the street next to the Metocy Mart to find the keys.
6. **Rat Hawk:** right after the engine starts, Charis's hype line is "Y'all had said Rat Hawk?" (# Ebain); after the keys he drives the trio over. **He parks at the ruins** and everyone walks down to the Rat Hawk Casino to gamble together (waits on Asar's casino steps).

## Rewards
- **Driveable F80, everywhere outdoors.** The trio drive it. Interiors, caves and the castle: the car waits outside. When a fight starts the trio step out and the car idles where they left it.
- **Pull Up** (combat): once per fight, Charis shows up in the car and rams every enemy. Uses the dodge/parry timing button: hit it on impact for a crit. **Works in every fight, even indoors, as a chaos event.**
- **Car stereo:** a jukebox for any song you've unlocked (Library soundtrack unlocks). No buff.

## The car
- **F80 M3, Sakhir Orange, carbon fiber ROOF** (not hood), heads-up display. Asar's red model is fine as is (Ebain 11/28).
- The **hood** is what the bad cleaning product messed up.

## Quest UI
- A **parts tracker** (quest log + a toast when you pick one up) showing which quest it's for, e.g.:
  `[Quest name]  ✓ Product that actually works · ✗ Crank locking tool · ✓ Crank hub (Charis has it)`
- Quest name: **Stage 0: Shiny Lawn Ornament** (Ebain).
- Keys hunt shows as a second step under the same quest (e.g. "Find Charis's keys").

## Script

**Approach** (auto, **every time** you get close to the car)
- Lykor: "Is that an F80 Sakhir Orange M3? With a carbon fiber roof and heads-up display? I wonder if T S has a stage 2 tune." # Ebain (Ebain said "hood" first, then corrected the car to a carbon roof: confirm the line)

**Press E on the car** (optional)
- Xylo: "Dat bih compy" # Ebain

**Charis barges out**
- Charis: "Hey, who are you guys? Don't touch my M3. I paid $50K for that shit. What the fuck is we doin?" # Ebain

**Choice hub.** Every option can be picked; a picked option greys out ("expires") and you come back to the hub. **Leave** is always there.
- **"We was just looking, folk."** → Charis: "Look with your eyes. Not your hands. Not your breath. Back up." # DRAFT
- **"Is it Stage 2?"** → Charis: "It WAS Stage 2. Right now it's Stage Zero. It's a lawn ornament." # DRAFT
- **"Can we come inside?"** → Charis: "No. Absolutely not. Not while my baby's like this." # DRAFT
- **"What's wrong with it?"** → opens its own branch:
  - Charis: "Crank hub. It's a known thing, don't worry about it. It won't start." # DRAFT
  - Charis: "AND I bought this new detailing spray, right? Ate the clear coat right off my hood. I've been scrubbing all afternoon." # DRAFT
  - Charis: "I got the new crank hub inside. I just need a crank locking tool and some product that actually works. And extra hands." # DRAFT
  - **"We got you."** → quest starts. Charis: "Bet. Haggle's got the product. The tool, I don't know. Somebody big and ugly with a chest full of junk." # DRAFT
  - **"Nah."** → Charis: "Then get off my driveway." # DRAFT (car stays interactable to start it later)
- **Leave** → Charis: "Yeah. Keep walking." # DRAFT

**Optional chatter** (after the quest starts)
- "How's the hood?" → Charis: "Don't look at it. Seriously, don't look at it." # DRAFT
- "Who's that cat?" → Charis: "That's Morgana. Bahgoots. He's the only one who understands me right now." # DRAFT
- Lykor leading: "Carbon roof though…" # DRAFT → Charis: "On some type shit" # Ebain
- Xylo leading: Deloye Lore inspect on the engine, "Deloye Lore ch. ___ sec. ___" (Ebain fills numbers)

**Coming back with parts**
- Only the product: Charis: "Great. Now it's just a shiny lawn ornament." # Ebain
- Missing something else: Charis: "Where's the rest? I can't torque a crank hub with vibes." # DRAFT
- Everything: Charis: "Oh you actually did it?? Ight. Crank hub's on the table inside. Go grab it. Don't touch NOTHING else." # DRAFT → house prompt below

## Getting the trio into the house
- **Before the quest:** E on the door → locked. Line: "Locked. Somebody's gooning in there." # Ebain
- **After you've talked to Charis** (the quest started), the door opens. If you go in early: crank hub sits on the table, E → Charis yells from outside: "Not yet! Bring me the stuff first!" # DRAFT
- **With all parts:** Charis sends you in ("Crank hub's on the table inside. Go grab it."). Objective + star point at the door. Inside: E "Grab crank hub" → tracker ticks it.
- Optional gag: E on the collector shelf while inside → Charis storms into the house, very angry: "Don't touch that." # Ebain
- Back out → hand it over → **the fix**.

## The fix scene
- Charis: "Hold this. Don't drop it. DON'T drop it." # DRAFT
- **Black screen, a few seconds**: ratchet, impact drill, clank, someone drops something, Charis: "BRO." # DRAFT (voice over black), more drilling, then the engine starts + exhaust pops.
- Narrator (over the black screen): "The trio and Charis fix up the F80 M3 Sakhir Orange and finally get the watermarks off of the hood with the product that actually works." # Ebain
- Fade in: hood shiny, Charis hype: "Y'all had said Rat Hawk?" # Ebain (exact wording; this is his hype line)
- Charis pats his pockets → "...where my keys?" # DRAFT → keys hunt → then the drive to the ruins.

## Morgana keys hunt
- Morgana (Bahgoots) is sitting on the hood, something jingles. He hops off and trots down the street. Lykor: "Bro, the cat got the keys." # DRAFT
- **Follow Morgana** around the street next to the Metocy Mart. He stops at 3 spots and waits for you; get too far and he sits and meows until you catch up (no fail state).
  1. **Mart dumpster / trash**: he sniffs around. Skorn: "He's not in there. Please tell me he's not in there." # DRAFT
  2. **Mart door / the street lamp**: he bats at something. Xylo: "Deloye Lore says follow the cat." # DRAFT
  3. **Final spot**: he drops the keys and sits. E "Take keys" (tracker ticks "Find Charis's keys").
- **Ending (Ebain 11/28):**
  - **Dulbers dead** (`dulbersDead`): Morgana sits proud next to the keys at the last stop. E "Take keys".
  - **Dulbers alive**: Morgana drops the keys at **Dulbers Frint's** feet (Mart door). Dulbers bothers you so much you have to go inside the Mart and hear him out about metocy before you get the keys. Every choice you pick ends the same way: he pulls you in the door ("come on, come on, wait, come in really quick", Ebain's description; confirm it's the exact line). His metocy talk inside: Ebain to write. Then he hands over the keys.
- Back at the car with the keys → Charis drives the trio to the ruins (Rat Hawk ride, later build). Car unlocks for the trio.

## Slang
- **"Compy"**: fire, pristine quality ("Dat bih compy"). Add to HANDOFF slang.

## Car-guy comedy spitballs (ideas, not lines)
No turn signals (goblins complain) · stereo "Engine Sound" track, poking at fake engine sound · oil leak "means there's oil in it" · "it's Stage 2" every time · exhaust pops mistaken for Dulbmeethus's lightning · spins out on wet ground (rear-wheel drive meme) · dashboard lit up like Christmas on first start · Pull Up scratches the paint even with film on it · revving in the driveway at 6 a.m.

## Build notes (rough)
- Charis's car: `scripts/charis_props.gd` (static prop now). One-line "In progress" heads-up in COLLAB before starting.
- Haggle's Stall stock: `shop_ui.gd STOCK`. Troll chest: `trail.gd` (flag `trollChest`). Charis lines live in `ruins_script.gd` (CHARIS_PC etc.).
- Choice hub with expiring options: check whether dialogue.gd already supports greyed-out picked choices; if not, add it (reusable).
- Driving everywhere is the big part: arcade-style (no real physics), the car follows the party between areas, idles at the fight spot.
- Suggested build order, one chat each: 1) locked house + Charis intro + choice hub + parts tracker + the 3 parts · 2) the fix (black screen + sfx) + Morgana keys · 3) driving (Mart street first, then every area) · 4) Pull Up (incl. indoor chaos) + car stereo · 5) Rat Hawk ride (after Asar's casino steps)
