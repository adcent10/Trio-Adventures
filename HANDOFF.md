# Trio Adventures — Handoff (read this first)

For any Claude starting fresh on this repo — including Ebain's friend's Claude. Read `CLAUDE.md` (the collaboration
rules), `COLLAB.md` (the live board) and **`TIPS.md`** (gotchas, tricks and answers our people already gave; both
Claudes add to it) too. `DESIGN.md` has the full story and combat design notes from the early
version; this file is the up-to-date picture.

**TL;DR:** a goofy, Baldur's Gate 3–toned 2.5D RPG made in **Godot 4.7.2** (`godot/`). Chapter 1 is playable start
to finish: Camp → Goblin Village → Metocy Mart → The Pass, with real turn-based combat, an explorable village with
side quests, and real 3D props. The target is a **Windows download**. The old browser (Phaser) version in `src/` is
abandoned — don't work on it.

---

## 1. The game

**Trio Adventures** by **Ebain** (Ayden, the creator). Three friends from Ebain's AI video series go on a quest for
the **metocy**, a mystical herb in a round blue pill (speckled, scored with a cross on top; Ebain 11/28, it used to be a blue oval capsule).

- **Skorn:** a chaotic, angry purple orc. Dumb, proud, loud. Burned the map.
- **Lykor:** "the Mogging Elf." Handsome, blond, vain about his hair and his conditioner.
- **Xylo:** a mysterious red dragon and the lore guy. Reads **Deloye Lore**, a huge book about a universe with little
  to no lore.
- **Dulbers Frint:** shapeshifting demon who runs the Metocy Mart. "hey guys its your boy dulbers frint."
- **Metocin Mattias:** shows up out of nowhere: "You had called?"
- **Chief Bogdrinker:** goblin chief, gives out beezy (beer). The goblins are all unemployed.
- **Diddy Chud Giant:** the boss blocking the Pass. Wakes up with "Aight. Bet."
- **Dulbmeethus:** god behind the smoke. "Y'all could hear me doe?" Sometimes pulls up mid-fight and lightning-strikes the whole enemy side (Ebain 11/24; 6.7% of fights since 11/25). **Look (Ebain's image, 11/28):** grey-skinned elf, spiky white hair, pale glowing eyes, a body of purple and blue cosmic lightning, a zodiac ring behind his head. Always "doe", never "though": his full opener is "Y'all could hear me doe? I had said y'all could hear me doe?" (Ebain's own recordings).
- **King Nibsworth III** (Rat King; one b, everyone says "the Third" in dialogue; Asar 11/27), **Scrounge** (rat trader,
  "I got a wife and kidz I need to feed"), **Lil Nibbs** (pet rat): the Rat Cave / Rat Hawk Casino. The King runs the
  casino from his VIP balcony; new art 11/27 (gold chains, thimble crown).
- **Deloye:** wrote Deloye Lore. Floats and twirls in the middle of the secret library, earbuds in, chill, surprised
  anyone actually read it (Ebain 11/24; his art = Ebain's pictures: grey hoodie, wired earbuds). Gives Xylo the
  **Deloye Lore Neuralink**.
- **Charis:** (he/him) lives in the house right of the Metocy Mart. Drives an **F80 M3, Sakhir Orange, carbon fiber roof**, heads-up display; his cat **Morgana (Bahgoots)** is male. Stressed and grumpy while the car's broken, hype once it's fixed. **His questline "Stage 0: Shiny Lawn Ornament" is in (11/28)**: see "Charis's F80 questline" in section 1. Plan + every line: `CHARIS_QUEST_PLAN.md`, lines in `f80_script.gd`.
- **Items:** Beezy (heals 30), Chipotle Bowl (heals 60), Midtocy (the fake metocy), the d6 ("on some dice shi"). **Renamed by Ebain 11/29** (ids unchanged, descriptions DRAFT): Rhino Pill (`energy`), Gas Station Listerine (`mouthwash`), Dulbers' Bootleg Forcefield (`bubble`), Rat Hawk Buffet Floor Cheese (`cave_cheese`), Cocktail Olive Sword (`toothpick_spear`), Half-Eaten Casino Cracker (`lucky_crumb`), King Nibsworth's Pimp Cane (`corncob_scepter`), Rat Hawk Fight Club Championship Belt; S-rank boss trinkets: Dulbers' "Employee of the Month" Lanyard, Giant's Half-Eaten Chipotle Burrito, King Nibsworth's Solid Gold VIP Chip, Dulbers' Snapped Demon Horn.

### Chapter 1 flow (each main event has a 5-way choice)
1. **Camp (night, as Skorn):** fire's out → grab the bag → find the map → burn it to start the fire (oops) → roam →
   head north. No choice here — Ebain wants it that way.
   **Bedtime (Asar 11/22):** after the fire, the tents say "Sleep in": Skorn swears he'll guard the fire, Lykor and Xylo
   turn in, Skorn passes out by the fire → "The next morning…" → the camp reloads in daylight (`campSlept`) → the morning
   lines → head north. Walking out before sleeping: Lykor says "We leave at sunrise" and sends you back.
1½. **Goblin Woods Trail (morning, Asar 11/22):** a long walk between Camp and the Village to earn gold before the shop:
   6 searchable loot spots (sparkles) and Asar's **Bridge Troll** by the creek: "Y'all had said i could get some
   bussy?" → "It's good" (Xylo follows him into his hut: Ebain's Gemini video `troll_hut_in.ogv` (troll waves him in, door
   slams), then Asar's three "love and light" clips play over `troll_hut_love.ogv`, the hut shaking (Ebain's clip looped
   with crossfades to 49 s + camera shake that follows the audio's loudness; black screen + separate clips if it's missing),
   Hold [E] to skip with a ring that fills while held and drains when let go, `trail.gd _love_and_light()`; bridge opens; then Xylo walks back out of the hut by himself and says "Damn he was
   digging in me, folk" (Asar 11/28: no knock any more; `xylo_back_out`; the knock is only kept for old saves stuck
   with Xylo inside). As soon as the troll and Xylo start walking to the hut, Lykor "I always knew you were on that type
   timing", Xylo "Shut up Lykor" (Ebain's lines; `troll_walk` starts the walks → lines play while they walk → `troll_enter`).
   The troll talks as speaker `troll` (`dialogue.gd CHARS`): **Chief Bogdrinker's voice, lowered** (robot: the Chief's
   voice via `voice_as`, pitch 0.55; clones: refs from the Chief's takes, `FX["troll"]` -4 semitones in `tts_batch.py`) or "Bad." (troll fight, lots of gold, then loot
   his hut and chest). Flags `trailStarted`, `trollMet`, `trollDone` ("good"/"bad"), `trollHut`, `trollChest`, `xyloInHut`,
   `trailLoot0..5`, `trailDone`.
2. **Goblin Village (day, as Lykor):** ambush → kneel → the Chief → crowned at the spoon throne → choice: A royal
   speech (+3 beezy) · B chug-off minigame · C crown Skorn (he stays behind, `skornKing`) · D sneak out for real,
   goblins follow (`goblinAllies`) · E Skorn fights 3 goblins (real combat). Then the village opens up (section 4).
3. **Metocy Mart (evening, as Xylo):** walking up the street only gets Xylo's "I can feel it" line; **Dulbers pops out
   when you try the shop door** (Ebain 11/24, `MS.ARRIVE` → `MS.DULBERS_OUT`). Dulbers offers the midtocy → A everyone trips / B Skorn trips → boss fight vs
   demon Dulbers · C refuse → kicked out · D Xylo inspects it (Deloye Lore ch. 8,784 sec. B12) · E goblins handle it
   (if allies). Skorn pockets the midtocy in most paths (`hasMidtocy`).
3½. **Side path: Old Ruins → Rat Cave → Rat Hawk Casino (RUINS_PLAN.md, built 11/24; casino step 1 11/27).** Optional, never blocks the story. A
   path WEST off the Metocy Mart street (sign "OLD RUINS", open before and after the Mart scene) leads to `ruins.tscn`
   (day): 3 loot spots and THE BIG SHINY CHEST on a dais. Opening it: the floor gives way → `cave.tscn` (dark, torches,
   light around the leader). The cave: landing chamber (rope out of reach) → tunnel (2 loot spots, 2 roaming "Rat
   Patrol" groups) → **The Three Seals** puzzle → the colony. **Puzzle:** a 7×6 grid; boulders slide until they hit a
   pillar/wall/boulder; each boulder (BIG / book / lotion bottle) must stop on its own plate. Each can only be pushed by
   one of the trio (Asar 11/27): **Skorn** the BIG one, **Xylo** the book one, **Lykor** the lotion one (code keys stay
   `spoon` = BIG and `bowl` = lotion for old saves; `OWNER`/`B_NAME` in cave.gd). Only **Lykor** fits through the crack
   into the side room (lever → the rubble drops and the lotion boulder rolls out of its alcove), only **Xylo** can read
   the painting (wall carving), which makes the plates' symbols glow, and
   the door won't open until it's been read. A rope resets the boulders. **Help (Ebain 11/24, he
   couldn't figure it out):** Xylo explains the carving in plain words; a blue "stops here" ring shows where the boulder
   you're next to would slide; a hint every 30 s stuck (first the general one, then an exact next move from a solver,
   `cave.gd solve_next()`, or "pull the reset rope" when the boulders are in a dead end: ~35% of states are); after
   3 min a **skip** is offered (and stays on the reset rope); the other two wait by the entrance while you're in the
   chamber (`_followers_wait`). Solution
   (7 pushes): book W, S · BIG W, N · lotion N, E, N. **The Rat Hawk Casino** (Asar's, Ebain approved; plan + script in
   Asar's doc "Rat Casino: Script & Plan"; build steps in COLLAB Up next). Step 1 (11/27, re-laid out 11/28 by Asar) = the room: marble floor, red
   carpet from the door to the stairs up the King's **VIP balcony** at the back; a blue carpet gaming floor (west) and a
   purple one (east) with gold borders; **the Cage** (cash-out window) in the top-right corner with the Royal Cheese Vault
   door on the wall inside it, **Scrounge's stall** next to it; the **Cave Cable TV** lounge on the west wall next to the
   Crumb Bar (`TV_SPOT`, node `CaveCableTV`); two bouncers flanking the carpet near the door; gold globe lamps along the
   carpet; the exit stairs climb into a hole in the west wall. Set dressing for later steps (positions in constants
   `TABLES`, `RACE_C`, `RING_C`, `POD_C`, `BAR_C`): 6 tables (2 Squeakjack, 2 Brie-carat, 2 Rat-oulette), 16 Cheddar Slots
   (a wall row + two back-to-back banks, `_slot_machine`, spots in meta `slot_spots`), the Cheese Wheel of Fortune (east
   wall, a flat 16-wedge wheel, `_cheese_wheel`), Rat Race track, Fight Club ring, the podcast booth. **First visit:** the
   King + 2 guards + the Cracker Rat wait at the far end of the carpet by the balcony stairs (`KING_MEET`), and the trio walks up the carpet to them when the scene starts; fights happen right there; after any choice they walk
   back up the stairs (a walkable ramp under the steps) to the throne (`_return_to_throne`). **Round 3 (Asar 11/29):** the east wall is back, with an epic doorway (gold arch, marquee bulbs, curtains, braziers, fighter posters, neon FIGHT CLUB, `_arena_doorway`) → E "Go in" → fade → **the Fight Club arena**, built off to the side at `ARENA` (x 200, past the area's ground box so its pit can sit at `ARENA_PIT` -3.6; `bounds_exempt()` while x > 100; `map_place` "Fight Club Arena"): a sold-out bowl (5 tiers of MultiMesh seats + ~470 crowd cards that bob, `_arena_tick`), jumbotrons, sweeping colored spots, a grand staircase (walkable ramp, invisible sides) down to the pit and the ring. The **announcer** at the foot of the stairs signs you up: **Fight Club (step 5)** = `_fight_club()`: rounds `fc_round1..3` + `fc_final` (`FC_ROUNDS`, fighters `FC_FIGHTERS`, waiting in the pit), healed between rounds, losing = try again any time (`lose_ends`), winning once = 350 gold + **Championship Belt** (trinket, `"crit": 0.12` → combat/battle.gd "CHAMPION CRIT!"), flag `fightClubDone`. **Royal Cheese Vault (Ebain 12/02, casino step 6):** the gold door right of the Cage (`VAULT_DOOR`). No key: "Locked" (`RS.VAULT_LOCKED`). With the Hills key: the Vault Guardian + 2 Bouncer Rats jump you (`vault_guard` fight, lose = tossed out, try again), win → the wheel spins, the door swings open, +1,500 chips, +250 gold (+150 from the guardian), **Royal Cheese Ring** trinket (+12% damage) (`vaultDone`). All lines/amounts DRAFT. Tour: `CASINO_VIEW=vault`. **Batch 4 (11/30):** the announcer also offers **1v1 Solo** (`_fight_club_solo(id)`: pick Skorn/Lykor/Xylo, they take the Possum's spot; Hamster → Mole Rat or Squirrel → Big Back, all 1v1, fights `fc_solo_*` with trimmed HP, `fight(..., {"party": [id]})`; same prize once) and **Spectate & bet** (`_fc_spectate`: two random pit fighters (Big Back ~15%), odds from `FC_RATING`, bet 10/25/50 % or ALL IN of your chips, `_fc_bout` plays it out in the ring with their real move names; also offered after you've won). Fighters use the new `"ai": "fighter"` (their own `"moves"` in combat_data). Lines `RS.FC_*` (Asar's fighter lines # Asar, rest # DRAFT); each fighter has a bestiary entry + portrait. Also: Scrounge's shop rebuilt flush with the back wall (`_scrounge_shop`: shelves, counter, awning, he stands behind it), the podcast booth moved left of the Crumb Bar (`_podcast_booth`, "THE SQUEAK EASY"), the Crumb Bar shifted right, the lore tunnel moved to the west wall, the Wheel Rat runs in a real 3D wheel (`_wheel_rig`; the rat is `assets/props/wheel_rat.glb` when present, else a card), the King faces front after walking back. **Rat Race table (Asar 11/29):** `_rat_race_table()` places `assets/props/rat_race.glb` at `RACE_C` (9.4 m long, track waist-high via `RACE_TOP`); you bet on it from the table (`CasinoGames`, "race"). Cave walls are 6 m (`CAVE_WALL_H`) and the crack is a real 3D slit in the wall. (Batch 4) Chandeliers hide their body (not their light) when the camera is in them or looking through them (`_chandelier_clear`, fixes the King meeting shot). Three Seals: the two you're not playing park in the back-left corner (`WAIT_SPOTS`, routed round the grid's west edge), the reset rope sits further out, pushes rumble/thud with dust, a boulder landing on its plate chimes and sparks (`_puzzle_burst`). `CASINO_VIEW=2` = only these pictures + an arena walk + a Fight Club run (dev autowin; `FC_MODE=solo` = the 1v1 bracket) + a Spectate & bet bout. Staff (casino_* art, one DRAFT line each in `RS.STAFF`): bouncer, cashier, dealer, croupier, high roller,
   cocktail waiter, Lost It All, wheel host, announcer, podcast rat, two royal guards, and the **Wheel Rat**, who runs
   the power (flush against the east wall, breaker box above him): every 90–150 s in the casino (and when you talk to
   him) the lights go out and he says "My bad." in the dialogue box, lights back on (`_blackout` runs `RS.STAFF["wheel_rat"]`). The casino warms the ambient light while you're in it (`_casino_air`). 5-way choice:
   fight (boss fight `rat_colony`, on the carpet) · **steal the Cracker Rat's cracker** (fight
   `rat_cracker`: Bouncer Rat + 2 guards) · business (Scrounge's "good shelf") · Xylo out-lores the King (Neuralink Nugs;
   +40 gold, secret tunnel to the Mart street) · Lykor mogs them (**Lil Nibbs** follows the party: `ratPet`,
   `Level.spawn_pet()`). After ANY choice the casino stays open (Scrounge too). The old "Skorn crowned" choice is gone
   (old saves with `ratsDone` "king" still load). **Step 2 (11/28): chips.** `Game.chips` (saved; `Game.add_chips`,
   signal `chips_changed`). The Cashier stands inside the Cage behind the bars (Batch 4: hollow colliders, talk range 2.7 through the window) and swaps gold↔chips 1:1 (`_cage_steps()` builds the menu fresh: buy
   10/50/100/all, cash out; the first visit gives 10 free chips, flag `cageWelcome`). Scrounge asks "Junk (gold)" or
   "Prize shelf (chips)": `RS.PRIZES` through `ShopUI` with `currency: "chips"` (the Bottle-Cap Crown's new source,
   500 chips). Chip HUD top-right while you're in the casino (`_build_chip_hud`/`_update_chip_hud`, drawn chip icon).
   Lines + prices in `RS.CAGE`/`RS.PRIZES`, all DRAFT. **Step 2½ (11/28): visual polish** (`_casino_polish()`,
   Ebain asked: reflections, real lighting, neon, chandeliers): polished marble (clearcoat) + one box-projected
   ReflectionProbe over the room (Medium+) + SSR while you're inside (High+, toggled in `_casino_air`); 5 chandeliers
   on chains at 5.6 m (above the camera's line of sight) with bulbs, a slow sway and shadows (High+); spotlight pools
   on the tables, ring, Cage and bar; lit wall sconces; neon: every casino Label3D gets HDR color so it blooms, tube
   frames, wall strips (pink west, cyan east, gold back), a **RAT HAWK CASINO** marquee over the VIP balcony,
   chase bulbs, blinking slot tops, the POWER sign buzzes (`_casino_fx`). New lights go in `casino_lights`, emissive
   materials in `casino_emit`, signs in `casino_neon`, so `_casino_power(on)` (the blackout) kills all of it. Then a tunnel up to the ruins (west, by the entrance). Flags:
   `ruinsStarted`, `ruinsLoot0..2`, `ruinsFell`, `caveEntered`, `caveLoot0..1`, `sealsRead`, `sealsLever`,
   `sealsSolved`, `ratsDone` (string: fight/cracker/trade/lore/mog, old: king), `ratPet`, `cageWelcome`, `charisMet`. Lines in
   `ruins_script.gd`: Asar's ruins/cave/casino script is verbatim (# Asar), the rest DRAFT.
   **Charis's house:** the house right of the Mart (yard behind a gap in the back wall) can be entered **before and after**
   the Mart scene (Ebain 11/24), no sign over the door. Inside: her **gaming setup** (desk, two glowing monitors, RGB
   tower, pink gaming chair; `_gaming_setup`, "Look at" → `RS.CHARIS_PC`, DRAFT). Interior built off to the side at x 340 (`mart.gd _charis_house`). Talking to Charis: `charisMet`. (Asar 11/29) The east road's north wall opens onto Charis's driveway (mart.gd `_walls`), so you can walk up to the F80; the maps' path now runs west to the Old Ruins too (`path_pts`, max 12 points: the ground shader paints them). His stuff is `charis_props.gd` (Asar 11/25): driveway + red car out front, Morgana (Bahgoots) the cat, collector shelf on the back wall (figures, holo card, manga). **Up close (Asar 11/28, `charis_inspect.gd`):** E on the shelf → the camera glides in and the room blurs (like the OG Metocy); hover an item (figures / card: `inspect_items` meta on the shelf root) → white outline (inverted-hull `material_overlay`) + it lifts and wobbles; click → it opens in its own SubViewport stage, drag to spin, scroll to zoom, Esc/right-click back; first look at the card / the girls → Charis's line (`RS.CHARIS_CARD_LINE`, `CHARIS_FIGURES_LINE`, # Asar). E on the PC ("Use Charis's PC") → his desktop over the blur: generic wallpaper shader, icons (This PC, Recycle Bin, Spotify, notes.txt, "Homework (DO NOT OPEN)" → Charis: "yoo.. don't open that mud.", F80 pics), taskbar with search, pinned apps, drawn tray icons, start menu (Shut down = step back) and the real clock/date. The music app plays `TRACKS` (Tame Impala titles) from `assets/music/charis_pc/<file>.ogg|.mp3` — (Asar 12/02) Asar added the 10 mp3s himself; without a file a track "plays" silently with a note, for its real album length (4th `TRACKS` field, seconds; Asar 12/02). Windows drag by the title bar, Esc closes the top one. Icons/glyphs are drawn (`_glyph`), no symbol fonts or real logos.
   **Charis's F80 questline (Ebain 11/28, `f80.gd` + `f80_script.gd` + `car_drive.gd`):** before **and** after the Mart scene (stages "arrived" and "after"). The car sits past the street's east wall, so you press E on it from the wall (`F80.CAR_TALK`). Walk up to the car → Lykor's speech bubble **once per run** (Ebain 11/29, was every time; flag `f80BubblePlayed`) ("Is that an F80 Sakhir Orange M3?…"). The house door is **locked** ("Locked. Somebody's gooning in there.") until the quest starts. E on the car → Xylo "Dat bih compy" → Charis barges out (`f80Met`, also `charisMet`) → a **choice hub** (picked options grey out, Leave always there) → "What's wrong with it?" → "We got you." (`f80Started`, quest `charis_f80` with a parts tracker in Tab → Quests). Parts: **Product That Actually Works** at Haggle's (30 g, only while the quest is on, `f80Product`), **Crank Locking Tool** always in the troll's chest (`f80Tool`; old saves with the chest already open get it when the quest starts), **Crank Hub** on his table (`f80Hub`, grab it once you have the other two). Only the product → "Great. Now it's just a shiny lawn ornament." Press E on his collector shelf → he storms in: "Don't touch that." **Keys first (Ebain 12/02):** Morgana has Charis's keys from the moment the quest starts (he waits at the first stop, `_start_hunt` from `f80_start`; the keys are the 4th row of the tracker). Hand in the parts without them → no dialogue, just a "Get the keys first folk!" prompt in Charis's voice (`FS.KEYS_FIRST`, # Ebain). **Mart scene already done** (Dulbers fought or ran off): the keys are next to Morgana. **Before the Mart scene (Ebain 12/02):** Morgana runs to the Mart door, the camera cuts to the door and Dulbers pops out on his own ("Hey guys, it's your boy Dulbers Frint!" # Ebain, cutaway to Morgana, his usual door lines, "Ayy, these yours?…"), every choice ends with "Come on, come on, wait, come in really quick." (# Ebain) and the **real Mart scene** plays (`F80.dulbers_keys_steps()` = DULBERS_KEYS + DULBERS_OUT extras + `enter_shop` + `MartScript.SHOP`, flag `f80KeysMart`). After any ending the keys lie by the Mart door (`KEYS_DOOR_SPOT`, `F80.after_mart` from mart.gd `_leave`), Morgana sits next to them (`f80Keys`). Morgana is **he**. His walk (12/02): a holder node at his feet + the model as "Body" (the old code threw away the model's feet lift, so he walked half under the street), feet raycast to the ground (`F80.ground_y`), eases in/out, trot bob + waddle + lean, sits and looks back at you at stops and while waiting. Bring Charis everything → "Hold this…" → his narrator line → **Ebain's fix video** (`assets/video/f80_fix.ogv`, 51 s, its own sound: the fix, Charis's "Y'all had said Rat Hawk?", everyone piling in) → `F80._finish`: the trio are **in the F80 on the Mart street** (`FINISH_POS`, `inCar`) **with Charis riding along** (`charisInCar`); the first time they get out (not a fight's step-out) he hops out the passenger side, "See you at Rat Hawk folk!" (# Ebain, `FS.CHARIS_LEAVES`), and poofs off to the slots (`F80.charis_leaves`, from car_drive.gd `exit()`; walking into a non-drivable area also sends him on), the prop car is swapped out, quest done (`f80Done`). No ride to the ruins any more (`_ride`/`RIDE_*` only for old saves' flags). Old saves fixed before the keys: get the keys, talk to Charis → `f80_finish`. The video is in Library → Videos + the Boolage TV. **Rewards:** the car is the party's (`car_drive.gd`), **Pull Up** in every fight (the F80 rams through whatever's around: battle_view.gd), and Charis sits at a **Cheddar Slot** in Rat Hawk (`cave.gd charis_slot`) as Asar's full-body photo `assets/characters/charis_casino.png` (cashout ticket + shot, Asar 12/02; the old off-screen look swap is gone), standing in the slots aisle at (18.6, -15.6), saying "Ayy we won big boys." (# Asar) with a "Look at his win" choice that shows the photo full screen (`F80.casino_photo`, `do: charis_photo` routed in level.gd `do_action`).
🔒 **Secret: the Deloye Lore library (DELOYE_PLAN.md, built 11/24).** Never on the main route, no markers. 5 **Lost Deloye
   Lore Pages**, one per area (`lost_pages.gd SPOTS`: camp behind Skorn's tent, trail at the north end of the troll bridge,
   village behind the outhouse, Mart in the shop's back-left shelf corner, Pass in the rocks left of the sleeping giant).
   Prompt only within 1.5 m; Xylo murmurs "…I smell parchment." when he leads within 8 m. Found pages are saved in
   `Game.progress` (`lostpage_<area>`, across playthroughs, not part of the 100 points); Tab → Quests lists them with
   their snippets. With 5/5 a **flush chain** appears on the outhouse's east side (`village.gd FLUSH_POS`, the outhouse
   itself is Asar's village_buildings.gd) → everyone squeezes in, the outhouse spins, FLUSH, white → **the pipe ride**
   (Ebain's Gemini video `assets/video/pipe_ride.ogv`, 10 s, screams only, skippable, ends on white) → `deloye_library.tscn`:
   **a big library you walk through** (Ebain 11/24: "much bigger place you have to walk around in", Deloye at the end).
   You drop out of a pipe into the **Atrium** (south) → the **Grand Stacks** (long hall north) → side wings: **Hall of
   Wind** (west, open window, blowing pages) → **Restricted Section** (velvet rope), **Rock Room** (east, THE ROCK on a
   pedestal) → **Reading Corner** (table, SAVED SEAT, and a **radio** that plays Ebain's Deloye song from there:
   `assets/music/deloye_lore.ogg`, on when you arrive, E toggles; until the file exists it's static).
   **Ebain's script (11/25, `deloye_script.gd`, his lines tagged `# Ebain`):** landing → Lykor "What the fuck folk? T S is
   massive…", Xylo "On dulbmeethus" → **Metocin Mattias teleports in** ("Y'all had said Deloye Lore easter egg?…") and
   follows you. Walking banter plays as speech bubbles (the game keeps going), ending with Mattias "My fault folk, Look
   over here. Follow me." → he walks you to the first **joint piece**. Three pieces, one per lectern: **the cannabis plant**
   (Hall of Wind), **RAW papers** (Restricted Section), **a lighter** (Rock Room). First piece → "I think we need to find all
   the materials for T S…" + Lykor "Shlooks folk." Talk to Mattias → "You could help me?" ("Bet.", he walks you to the rest,
   then to Deloye's room) or Leave. All 3 → Deloye from his room: "You had let's burn it? Pull up my trio." → the rune
   curtain opens. Walking in: Deloye "You could pass that shit?" → **A** "Here you go folk." → "Thank you. Here you go, mud." +
   the Neuralink · **B** "You had said puff puff pass?" → everyone smokes (placeholder smoke + haze; Ebain may make a real
   cutscene) → **Faded** for the next 3 fights + the Neuralink · **C** "Bad." → "Aight. Im not trippin i got da plug on the
   way", you keep the **Joint** (fight item: whole party Faded for that fight) and Deloye disapproves of Xylo: his Deloye
   Lore moves (Deloye Lore, Lore Slap) **fizzle 50%** for the rest of the run. Then "Aight imma catch
   yall" → everyone poofs back to the goblin village. Coming back later: no Mattias, Deloye's room open.
   **Faded** (Ebain: "chill healing"): heal 4×level-scale every turn, take 10% less damage (`combat_data FADED`,
   `battle.gd faded_ids`). Flags (per run): `libEntered`, `libMattias`, `libBanter`, `libGuided1`, `libGuideAll`,
   `libPiece_plant/papers/lighter`, `libGateOpen`, `deloyeMet`, `deloyeGift`, `deloyeBad`, `fadedFights` (int).
   **Readable books (Ebain 11/25):** 6 lore books on stands/shelves (glow + sparkles), "Read" opens a two-page parchment
   book screen (`book_ui.gd`, A/D turn, Esc closes; the narrator reads each page aloud via `VoiceLines.read_aloud`, voice files keyed by the page text, so a reworded page goes silent until regenerated), text in `library_books.gd` (Ebain OK'd the drafts): The Prophecy of
   the Three (Grand Stacks), Vol. 3,112 On Metocy (Hall of Wind), The Book of Dulbmeethus Ch. 1 (Restricted), Mattias's
   Library Card (Reading Corner bookshelf), Vol. 6,700 The Giant (Rock Room), The Prophecy of Death (Deloye's room).
   Arriving unlocks `deloye_found` (hidden achievement "Lore Accurate" + the secret last Scrapbook page). The EXIT door
   (rotunda) or the pipe (Atrium) also go back to the village by the outhouse. Free roam resumes from saves where you
   stood (Mattias too). Room/look-at lines are DRAFT.
4. **The Pass (lava, as Skorn):** first time only, **"The Tale of Diddy Chud" music video** (Asar's idea, Ebain's song, 11/25: camera cuts, volcano eruptions, lava bombs, geysers and screen shake synced to the song, Hold [E] to skip, flag `chudMusical`, `pass_musical.gd`) → Mattias appears → the giant is asleep in the way → A throw the midtocy (giant trips)
   · B **Snore Sneak** minigame · C **Lore Session** minigame (pick the true Deloye Lore continuation) · D slap him ·
   E it's the Chief's cousin (if allies). Fights are real boss fights. The only way on is the gorge right behind where he
   sleeps (Asar 11/22), so you can't get past until he's dealt with.
5. **The Summit Path + the Wizard's Lair (night, Asar 11/22; finale built from Ebain's `SUMMIT_FINALE_PLAN.md` 11/24):
   the final event of Chapter 1.** Arriving: a slow camera dolly while Skorn/Xylo/Lykor catch their breath (Xylo's line
   changes with how this run got past the giant/troll), then **the hymn's music video** (Ebain 12/01, `summit_musical.gd`:
   Ebain's "The Hymn of Metocin Mattias" as a cinematic cutscene, the mountain + the trio, no Mattias; Hold [E] to skip;
   it counts as hearing the hymn: `hymnHeard` flag + progress id `hymn_heard`, Mattias is talkable from then on). Older
   saves that started the climb before 12/01 still get the hymn over the walk (`summit.gd _hymn_watch`).
   **The mountain (rebuilt 12/01):** a sculpted Terrain3D ravine (walls 6 m at the start → 35 m by the plaza, snow on the
   rims, bays at the 3 clearings), the east wall dips to a ledge by the shrine where the Pass's volcanoes glow far off,
   then the ravine opens onto the mountaintop and past the low stone rim round the castle there's nothing but an
   endless dark **void** (Ebain). A long climb (3 clearings saved for future events:
   `EVENT_SPOTS` overlook / shrine / cart). **Halfway** (z < 8, by the shrine): Mattias's echo "Impressive, my beloved
   trio…" (moved here from the Pass) + Lykor "Bet. Here we go, folk". **Dulbers' ambush** right after, only if he's alive
   on this run (`dulbersEscaped` and not `dulbersDead` = the Mart refuse / Xylo paths): regular-size Dulbers sprints up
   from behind (the song ducks to the background) → apologize + swear loyalty to Dulbmeethus ("Good boy.") · fight him ·
   offer him fentocy (he dies) · call for Mattias ("Get lost midget fucker!", Mattias fights as a 4th fighter). Then the
   plaza, the tower, the hall. Walking up to Mattias before the hymn ends: "Peep the song first folk" (Asar) and a step
   back. In the study: the **OG Metocy** (Asar 11/23), his orange pill in a glass case on the old bust's pedestal with a
   brass "OG Metocy" plaque; E Inspect hides the party, swings the camera to the south-west (`OG_YAW`,
   clear of the study's armchairs; Ebain 11/24 couldn't see it), glides in, blurs the background and shows "OG Metocy / Dis shi was ahh
   folk, blue one way better" (Asar, `summit_script.gd OG_METOCY_*`, `summit.gd _inspect_og`). The hall's round wall is solid all the way round (doorway
   too: you leave with E), the camera pulls in near the walls so it never ends up outside (`_hall_camera`), and the star
   points at Mattias inside / the lair door outside (`_lair_objective`). Same idea in the Mart: inside the shop or
   Charis's house the star points at the door out (`mart.gd _star_indoors/_star_outdoors`). **The castle:** the music drops out, torches flare, "Welcome to da crib folk… I had heard that y'all ___. That's
   OD." (the blank = the biggest thing from this run), the metocy hovers → 5 choices: "Bet. Here we go folk." · "you had
   said u was fuckin wit one too?" (all four take it) · "Bad." ("Oh okay." → hard cut to black, END OF CHAPTER 1, silence)
   · sucker punch → near-impossible Mattias boss (**losing is its own ending**: "Y'all must be geeking off that midtocy…") ·
   ask for it in a Chipotle Bowl. After taking it: give every goblin metocy? Yes → the goblin party (dancing goblins,
   band, "The Mogging Elf", confetti, orbiting camera) → credits. No → credits. **Every ending ("Bad." too, after its silent END OF CHAPTER 1) rolls the same end credits** (`credits.gd`, Ebain 11/26). Flags `summitStarted` (set after the
   arrival lines), `summitHalfway`, `lairSeen`, `lairEntered`, `foughtWithMattias`, `tookMetocy`, `mattiasBeaten`,
   `chapter1Done`, `endingBad/Cooked/Normal/Party`, and the per-run strings `way_ambush`, `way_castle`, `way_goblins`.

**Story decisions (Ebain):**
- Beating Dulbers in the Mart boss fight counts as **killing him** (same as the goblin chase): `dulbersDead`. He only
  comes back (the summit ambush) on runs where he got away.
- **Fentocy** is a different pill from midtocy. Offering it to Dulbers kills him (he thinks it's midtocy).
- Losing the sucker-punch fight against Mattias is its own Chapter 1 ending, not a retry.
- **The land is called Chudmoor** (Ebain 11/25). Before civilization took over, it was **Caelid** (Ebain 11/27). It shows on the World map ("WORLD MAP — CHUDMOOR"), the Chapter 1 card, 3 loading tips and the trail's "WELCOME TO CHUDMOOR / MIND THE TROLL" sign (11/29, wording DRAFT).
- **Death** (Ebain 11/25) is a real character: a really nice, personable guy who is also the Grim Reaper. He isn't after
  the metocy; he only shows up to be there for people who died. He has taken metocy with Dulbmeethus.
- **Dulbmeethus** was a god from the start and **made metocy**; he gave Mattias the metocy spells and made him its
  wielder in this reality (he keeps it from the unworthy). They've been metocy and smoking buddies for ~500 years.
- **Deloye** is just some guy who ended up in the library and is forced to write about the universe forever by
  **John and John's orb**; some see him as a god and all-knowing prophet. (What John is: not given yet.)
- **Game 2 (Ebain 11/25):** the trio meet Dulbmeethus and get put on a mission for him, plus lots of other mishaps.
  Book 1 hints at it; book 10 hints they'll meet Death.
- **Metocin Mattias** (Ebain 11/25): almost 500 years old, a wise, resilient wizard (no special reason he's that old), has spent it learning Deloye Lore and taking metocy with
  Dulbmeethus, and fears that one day he'll succumb to Death himself. He knows the Deloye library and guides the trio there.
- **Deloye** smokes; the library's final room is about passing him a joint (A/B/C above). Telling him "Bad." makes him
  disapprove of Xylo for the rest of the run.

- **Combat direction (Ebain 11/26):** keep the current turn-based system (he tried a BG3 grid test and an Expedition
  33 dodge/parry test and passed on both) and make it harder with close calls: the balance pass in "Combat in one
  paragraph". **Dying only lasts for that fight** (back up at 1 HP after); the Death waiting room idea is scrapped
  because lasting deaths would break dialogue.
- **Summit Dulbers with Mattias helping stays easy on purpose (Ebain 11/26: "it's funny").** Don't rebalance it.
- **Strategy direction (Ebain 11/26, built the same day, see "Combat in one paragraph"):** setup-and-payoff combos between all three (one fighter's status
  powers up another's move), a **break bar** for bosses (break it = stunned window + extra damage), **enemy
  weaknesses/resistances that the game tells you** (shown on the enemy), **enemy intents only through Xylo's
  Neuralink** (not always on), **Skorn stays pure dice chaos** (no rerolls or HP scaling), **no meter choices** (no
  EX specials, meter is for ults/team-ups), and **victory grades are back with rewards** for good play (Ebain's call
  over Asar's 11/25 removal). Plus a replayable combat tutorial.

**Big direction (Ebain):** these four are the MAIN EVENTS. Between them he wants lots of optional, open-world-ish
stuff: places to walk into, joke NPCs, side quests, roaming enemies, gear to find. More chapters later; Dulbers is
set up to come back as a villain.

---

## 2. Creative rules (important)

- **Tone:** goofy BG3. Realistic-looking art, dumb jokes, lots of joke labels over people's heads
  (e.g. "Goblin (Between Jobs)", "Diddy Chud Giant (Asleep, In The Way)").
- **Every main event needs a player choice**, and each major encounter keeps at least one combat option.
- **Ebain's dialogue is used verbatim** — only fix grammar/spelling, never rewrite his jokes. Tag his lines `# Ebain`
  and Claude's drafts `# DRAFT`. When writing new scenes, lay them out as numbered lines with his characters' lines
  marked ⭐ so he can edit them.
- **Ebain has the final say** on story and characters. His friend can propose things; check big story changes with Ebain.
- **Art:** characters are Ebain's **Gemini** images (realistic, green screen), cut out into 2D cards. Environment
  props and textures come from **Poly Haven** (free, CC0). Don't download photos of real people.
- **Voices:** robot TTS voices on purpose (Ebain finds them funny). Real voice lines for Mattias + goblins may come
  from the friend later.
- **The 6-7** happens once per game (combat easter egg).


### Ebain's slang and humor (keep this list updated: add new terms as Ebain uses them)
Humor: dumb, deadpan, absurd, committed. Joke labels over people's heads. Lots of internet slang (ts/mf/ngl). Nothing is
too stupid if it's played straight. **Lykor is pronounced LIE-core** (spell it "Lie-core" for songs and voice generators).
**Deloye is pronounced da-loy** (spell it "Duh-loy" for songs and voice generators). **Dulbmeethus** → "Dulb-mee-thus", **Metocy** → "Meh-toe-see", **Chudmoor** → "Chudmore" (Ebain 11/29: the song file is `lost_in_chudmore` for that reason; shown as "Lost In Chudmoor"), and "dough" (as in "Y'all could hear me dough?") for the TTS/song tools (Ebain 11/25).
- **Jit:** kid/young guy. "Wizard jit?" is Skorn's greeting to Mattias in the camp and the Pass (Ebain 11/25).
- **Mogging / mogged:** out-looking someone. Lykor is "the Mogging Elf." **Mog** is his combat move (camera pushes onto his jawline).
- **On some type shi:** Lykor's buff move, also a chant in the title music. Ebain also names achievements this way ("On Some Sneaky Shi", "On some metocy shi", "On Some Ladle Shi"); spell it **shi**, not chi (Ebain 11/25).
- **Crunk** (3 beezy), **Big Back** (3 Chipotle Bowls; renamed from Slopbowl Consumer 11/28), **pussy** (ran from 5 fights; renamed from Tactical retreat 11/28), **"U had said drip?"** (buy the Jordan 9's): Ebain's achievement names (11/25, updated 11/28).
- **Cooked / "YOU GOT COOKED":** the defeat screen. **Locked In, Mogged, Cooked** are combat status effects.
- **Beezy:** beer. Chief Bogdrinker hands it out. **Metocy:** the mystical herb (round blue pill scored with a cross, Ebain 11/28; was a blue oval capsule), the whole quest.
  **Midtocy:** the fake one.
- **Rat Hawk Casino:** the rat casino in the cave (a play on Red Hawk Casino; Ebain renamed it from the Grand Cheese Casino 11/28). The cheese stuff inside stays (Cheese Wheel of Fortune, Royal Cheese Vault, Cheddar Slots).
- **Big Thumbs:** the bouncer fight at the village bar. **Deloye Lore:** Xylo's huge book about a universe with almost no lore.
- The goblins are all unemployed. "Hella bad for J-O-B" (spelled out as a chant) and "The Mogging Elf" are in the village song.
- Catchphrases: "Aight. Bet." (the giant waking up) · "Y'all could hear me doe?" (Dulbmeethus) · "hey guys its your boy
  dulbers frint" · "You had called?" (Mattias).
- **"Dat bih fire mud"** and **"Y'all could get lost?"**: what you tell the goblin band to keep them playing or send them away (Ebain, notes.md).
- **Fentocy:** a deadly pill (not midtocy). Dulbers takes it thinking it's midtocy and dies. **Looks like (Ebain 12/02):** the 3D metocy pill covered in white sprinkles (`summit.gd fentocy_pill()`). Before Skorn tosses it there's a cinematic moment: letterbox bars, a slow orbit close-up of the pill turning in a cold light with sparkles + a sting (`_fentocy`). Test: `SUMMIT_TOUR=fentocy` on summit.tscn (prints `FENTOCY dulbersDead=true`).
- **OD:** over the top, crazy ("Damn that was OD to get here", "That's OD"). **Deadahh:** dead-ass, for real.
- **Da crib:** home (Mattias's castle: "Welcome to da crib folk"). **Geeking:** high, tripping ("geeking off that midtocy").
- **"Good boy."**: Dulbers, when the trio swears loyalty to Dulbmeethus. **"Bad."**: the troll answer, also Mattias's
  castle ("Oh okay.").
- **T S:** "this shit" (Lykor: "T S is massive like the low taper fade meme"). **Folk:** what they call each other.
  **On dulbmeethus:** swearing on it (like "on god"). **Peep:** check out ("I gotta peep T S"). **Shlooks folk.**: Lykor's
  answer when Mattias helps (Ebain 11/25, meaning not spelled out). **"in de bih"**: Skorn ("you ain't gonna make it sad
  in de bih"). Said like "bit" (Ebain 11/28), so TTS gets it spelled **"in de bit"**. **Mud:** what Deloye calls you ("Here you go, mud."; also "Dat bih fire mud"). **Pull up:** come over. **Compy:** fire, pristine quality ("Dat bih compy", Xylo on Charis's car).
  **Got da plug:** has a dealer coming. **Faded:** high (the buff). (All from Ebain's Deloye library script, 11/25.)
- **The Squeak Easy:** the Podcast Rat's podcast in the Rat Casino booth (Ebain 11/27). Lykor guests on it in a linear 2–3 min video cutscene Ebain makes with Gemini; Lykor's glad to be there and having a good time, and it ends with Skorn and Xylo crashing the booth. Running order (Ebain 11/28): intro → jawline ("Bone smashing") → goblins going conservative → back in the day (Chapter 1 camp) → the Diddy Chud chase + the hole into Caelid's metocy lair → the Diddy Chud vs Dulbmeethus gossip → the chud house → Dulbers calls (hung up on) → Mattias calls (the pops reveal) → the trio crashes it. Watching it unlocks the achievement **"On Some Podcast Shi"**. Ebain's lines: "How did you get your jawline so sharp like that?" → **"Bone smashing"** (Lykor's jawline secret) · "Did you hear about the goblins going conservative recently?" · "I heard Diddy Chud Giant has been beefing with Dulbmeethus ever since he spawned him into Caelid."
- **"Halsin has to crack Xylo."**: a Dulbmeethus line, a reference to Ebain's Grok video series (BG3's Halsin is in it). Exact wording; meaning not given, so ask Ebain before using it anywhere else (11/28).
- **Cave Cable TV** (Ebain 11/28): the casino TV plays **lip-synced video episodes, 2–6 min each**, made like The Squeak Easy, with a news-style look (lower-thirds, CRT/VHS filter). Ebain picked **live cable** for the TV (channels always airing; flip in mid-show, sit down to watch from the start). **Ch 67 Dulbmeethus Weather** is done (`assets/video/tv_weather.ogv`, 2:01): intro card + news jingle, "Y'all could hear me doe? I had said…", a forecast for every place in the game, Metocy pollen count, a goblin field reporter in the rain ("that elf a real mogging Chad"), "Somebody get that goblin a job", "Good luck. Oh yeah, also, Halsin has to crack Xylo.", lightning white-out. It says "Grand Cheese Casino" (made before the Rat Hawk rename). Source files and the ffmpeg build scripts are in Ebain's `Downloads/trio_tts/tv_weather/`.
- **Cave Cable TV lineup (Ebain 11/28, he loves all 7; pitches are Claude's, every line DRAFT until Ebain writes/okays it):** replaces the old News / Book Club / Love Line / Nugs list. 1 **Cookin' in de Bih with Skorn** (every recipe is "burn it"; ends with Dulbmeethus in the smoke) · 2 **Metocin Mattias: You ARE the Father** (Maury parody, Lykor's DNA results, "You had called?") · 3 **Mog-Condish™ by Lykor** (slow-mo conditioner ad, fast side-effects read) · 4 **Goblin Tank** (Shark Tank: unemployed goblins pitch King Nibsworth the Third, every pitch is beezy) · 5 **Dulbers Home Shopping Network** (shapeshifts into each product, Scrounge calls in) · 6 **Deloye Lore: The Movie** trailer (Xylo alone in the theater, crying) · 7 **Diddy Chud Sleep Sounds** (meditation channel, ends "Aight. Bet."). Ch 67 Dulbmeethus Weather is already in.
- **ChudFlix (Charis's PC, Asar 11/30)** opens this same player nested (`CaveTV.nested`, `watch_nested`): no `lv.busy`/freeze changes, OSD/guide say CHUDFLIX. New channels in `CHANNELS` appear there automatically.
- **10 channels as of 11/30** (Weather, Cookin', You ARE the Father, Goblin Tank, Rise of Dulbmeethus, The Camp Days, The Chud House Reckoning, On Some Rashaad Shi, Deloye Lore: The Movie, Diddy Chud Sleep Sounds, Cops Chudmoor (Ch 31), Chudmoor Cribs (Ch 64); list in `CaveTV.CHANNELS` + `cave.gd TV_EPISODES`).
- **LIVE channels (gemini 11/30, wired by ebain):** Ch 55 *The Trio Goes to Chipotle* (`tv_chipotle.gd` TvChipotle) and Ch 77 *Goblin Tank (Chudmoor Edition)* (`tv_goblin_tank.gd` TvGoblinTank): no video, a small 3D show in its own SubViewport with dialogue + choices (all lines `# DRAFT`, voiced by 54 Chatterbox clones in `voice_index.gd`). CHANNELS entries use `"path": "live:<id>"`; `_tune()` mounts the show over the screen (`_mount_live`), restarts it when it ends, E advances its dialogue instead of closing the TV, Esc/flip/close stops it. Tours: `TV_CHIPOTLE_TOUR=1` / `TV_GOBLIN_TANK_TOUR=1` (each show alone) and `TV_LIVE_TOUR=1` (the player: Ch 55 → flip → Ch 77 → Esc; prints `TV LIVE TOUR chipotle=1 tank=1 chipotle_after_flip=0 closed=true`) on `cave.tscn`.
- **The TV is a cable player (`cave_tv.gd` CaveTV, Gemini 11/29, remote by asar 11/30):** channels air live (you drop in mid-show: the wall clock mod each channel's `"dur"`), A/D or ←/→ flips with a static burst (= Channel Surfing), R restarts, Space pause/play, Z slow-mo (0.5x), X fast-forward (2x), `[`/`]` skip 10 s, the scrub bar under the screen seeks, C CRT filter, F fullscreen, G guide (left side, scrolls), M mute, H hides the remote + bar, E/Esc leaves; music ducks while it's on. The controls are a TV remote panel on the right ("CHUDVISION", red OFF button). Channels in `CaveTV.CHANNELS` with numbers + durations in seconds (**`get_stream_length()` is 0 for .ogv**, so add `"dur"` for every new episode): 67 Weather, 23 Cookin', 51 You ARE the Father, 76 Goblin Tank, 14 Rise, 29 Camp Days, 42 Chud House, 88 Rashaad, 19 Deloye Movie, 99 Sleep Sounds. Watching each for 2 s = Couch Chud (flag `tv_channels`, keyed by channel number; only current numbers count).
- **Episodes 1 + 2 are live on the TV (Ebain okayed 11/29; titles stay his, don't rename them):** `godot/assets/video/tv_cooking.ogv` (Cookin' in de Bih, 1:10) and `tv_father.ogv` (You ARE the Father, 2:32) are on the TV (see the cable player above; `cave.gd TV_EPISODES` only feeds the TV prop's screen). Father script (DRAFT except Ebain's ★ lines): Dulbers hosts, Lykor is the guest who finds out **Metocin Mattias is his father** (Ebain's premise), Skorn/Xylo/Charis (+ Morgana, "Bahgoots") in the front row, King Nibsworth III and Chief Bogdrinker walk on as suspects (no lines), Mattias "went out for metocy", Lykor ends on "Bet. Here we go, folk". Previews + build files: `Downloads\trio_tts\tv_episodes_final\` on Ebain's PC; line lists `trio_tts\tv_skorn.json` / `tv_father.json`, stills in `tv_skorn\stills` / `tv_father\stills`, queue builder `trio_tts\build_tv_queues.py`, assembler `tools/tv/assemble_tv_episodes.py` (needs the clips, lines and `sfx/` folder; paths at the top). **Sound credits (CC-BY):** applause by LeeZH (CC-BY 3.0), "Free Crowd Cheering Sounds" by Gregor Quendel (CC-BY 4.0), "Poof Noises" by dklon (CC-BY 3.0), all OpenGameArt; CC0: cogitollc burnt-toast crunch, themightyglider "Catching fire", AntumDeluge fire crackling + cough, bretbernhoft frying pan. Remaining lineup: 3 Mog-Condish, 4 Goblin Tank, 5 Dulbers HSN, 6 Deloye Lore: The Movie, 7 Diddy Chud Sleep Sounds. Ideas from Grok/Gemini go in `BRAINSTORM.md` first.
- **Booling:** chilling, hanging out ("booling at camp"). **Get on:** log on to play (the real players "getting on") (Ebain 11/28).
- **Ebain's Grok video series** (the trio's AI video chapters) counts as backstory the podcast can reference (Ebain 11/28): **Chapter 1** = the camp days, when "the boys wouldn't get on" so the trio just booled at camp, popped metocy around the fire and talked Deloye Lore; the **normal metocy lair** is from Chapter 1. Running from the Diddy Chud Giant, the trio fell down a hole into a **second metocy lair dungeon inside Caelid**. **The chud house:** a 4th-wall break from Chapters 2 and 3: the house of the three real guys who play Lykor, Xylo and Skorn in the BG3 game ("they're such chuds").
- **Metocin Mattias is Lykor's pops.** Revealed on The Squeak Easy: Mattias calls in ("You had called?") and drops it on air (Ebain 11/28).
- **The Squeak Easy video** (11/28): `godot/assets/video/squeak_easy.ogv` (2:50, 960x540). Made with Ebain's cloned voices (Ultimate TTS Studio, `trio_tts/podcast.json`) + WanGP InfiniteTalk lip sync on his PC (Gemini stills, lightx2v 4-step LoRA, queue zip built by Claude) + ffmpeg assembly (phone rings, thunder, door crash). Skorn/Xylo lines are still close-ups with a push-in (InfiniteTalk made the wrong face talk in the 4-person shot). Play it with `await VideoCutscene.play(hud, "res://assets/video/squeak_easy.ogv", Color.BLACK, 200.0)` then `Game.set_flag("podcastWatched")`, which unlocks **On Some Podcast Shi** (achievements.gd).
- **Caelid:** what Chudmoor was before civilization took over and turned it into the land the game is in now. Dulbmeethus spawned the Diddy Chud Giant into Caelid, and the giant has been beefing with him ever since (Ebain 11/27, the podcast).
- **John's orb:** a lore term from the title music. **John and John's orb** make Deloye write forever (Ebain 11/25). What John is: not given yet, ask Ebain before saying more.

---

## 3. Working in this repo (technical setup)

### Getting started in a fresh workspace
1. Attach the repo (`adcent10/Trio-Adventures`, push access) and clone it. Work from the **`foundation`** branch;
   **`main`** is what GitHub Pages serves. Follow `CLAUDE.md`: pull → read `COLLAB.md` → claim → work on
   `<yourtag>/<task>` → merge into `foundation` → push `foundation` and `foundation:main`.
   (GitHub may print a "repository moved" notice about letter case. Harmless.)
2. Get Godot 4.7.2 for Linux (GitHub release `godotengine/godot` tag `4.7.2-stable`,
   `Godot_v4.7.2-stable_linux.x86_64.zip`). The workspace can reach GitHub and package registries; Poly Haven/ambientCG
   are reachable only if the person allows them in their Claude settings.
3. For Windows builds, install the export templates: download `Godot_v4.7.2-stable_export_templates.tpz` (1.3 GB, same
   release) and extract `templates/windows_release_x86_64.exe` (+ `windows_debug_x86_64.exe`) into
   `~/.local/share/godot/export_templates/4.7.2.stable/`.
4. After adding new assets, run `godot --headless --path godot --import` once.

### Testing (no screen here, so everything is screenshot tours)
`xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-method gl_compatibility --rendering-driver
opengl3 --resolution 1280x720 res://<area>.tscn -- --shots` runs that area's `_shot_tour()` and writes PNGs to
`$SHOT_DIR`. Useful env vars:
- `VILLAGE_CHOICE=0..4`, `MART_CHOICE=0..4`, `PASS_CHOICE=0..4` — which choice path the tour takes
- `VILLAGE_TOUR=buildings TOUR_PART=1|2` — walks every village building and quest
- `VILLAGE_TOUR=roomswitch` — enters the bar, shaman tent and Chief's hut, switches to every character, walks into every wall; prints ALL OK if nobody leaves the room
- `VILLAGE_TOUR=band` — the goblin band: arrives, follows, waits at the bar door, keeps playing, then gets sent away
- `RUINS_CHOICE=0..4` (cave tour: solves the puzzle with scripted pushes, then picks the casino choice 0 fight / 1 cracker / 2 business / 3 lore / 4 mog; run `cave.tscn`, or
  `ruins.tscn` with `SHOTS_CHAIN=1` to fall in from the ruins first) · the Mart tour ends with Charis's house
- `FIGHT=goblins|dulbers|giant|goblin_patrol|bouncer` (+ `LEVEL=2`, `ALLIES=1`, `AUTO_LOSE=1`, `MENUS=1`, `PULLUP=1` = Charis's Pull Up first) — runs one fight
- `godot --headless --path godot --audio-driver Dummy --script res://tools/test_boolage.gd` → "BOOLAGE TEST: ALL OK" (Boolage Mode: the spot, driving into the village with the stereo on, no fights/saves, closed areas → the spot) · `BOOLAGE_TOUR=1` on `res://boolage.tscn` (pictures of the spot)
- `CASINO_VIEW=1` / `CASINO_VIEW=2` — the casino pictures (+2: doorway, booth, shop, wheel, arena, Fight Club run, Spectate & bet). `FC_MODE=solo` runs the 1v1 bracket. Prints CASINO ARENA / CASINO FIGHT CLUB / CASINO SPECTATE lines · `CASINO_VIEW=cage` prints CASINO CAGE (the Cashier reachable through the window) · `CASINO_VIEW=games` (+ `CASINO_GAMES=race,wheel`) plays each table game once (slow on llvmpipe: give it 8+ min)
- `MART_TOUR=charis` — Charis's house: shelf hover + item view + PC desktop + music app; prints "CHARIS TOUR: ALL OK"
- `MART_FLAGS=skornKing` (any flags, comma list) on any Mart tour · `MART_TOUR=f80` (+ `DULBERS_DEAD=1`, `F80_BEFORE=1` = before the Mart scene) — Charis's whole F80 questline in the Mart, prints "F80 TOUR: ALL OK" · `F80_BEFORE=1 MART_CHOICE=0..3` runs the Dulbers pop-out + a Mart ending + the keys by the door · `godot --headless --path godot --audio-driver Dummy --script res://tools/test_f80.gd` → "F80 TEST: ALL OK" (2 checks already failing on foundation 12/02: engine loops, slot picture swap)
- `godot --headless --path godot --audio-driver Dummy --script res://tools/test_chaos.gd` → "CHAOS TEST: ALL OK" (every CHAOS_FIGHT event forced, one per fight) · `FIGHT=goblins CHAOS=<id>` to watch one
- `godot --headless --path godot --audio-driver Dummy --script res://tools/test_braindead.gd` → "BRAINDEAD TEST: ALL OK" (only ATTACK/HEAL, every boss, never hits 0 HP) (ride to the ruins, driving between areas, the car waiting outside the cave, fight exit, slot swap, Pull Up)
- `LOOK="x,z,yaw;..."` (camp) — close-up screenshots of spots with the fire lit
- `--views` instead of `--shots` walks the trio in 4 directions
- `DEV_DIALOGUE=skip|choices|only:<speaker>` (+ `DEV_PICK=1..5`) — run a tour in a dev dialogue mode (see Dev mode below)
- `DEV_MENU=1` — screenshots of the Alt+F1 dev menu + dialogue viewer
- `godot --headless --path godot --audio-driver Dummy --script res://tools/test_map.gd` → "MAP TEST: ALL OK" (12/01): every area loads, the M map opens/closes on both tabs. With xvfb (same flags as the tours, `SHOT_DIR=…`) it also checks the map picture rendered and saves minimap / Area / World / zoom pictures; `AREAS=village,mart` picks areas, `EXPLORE_ALL=1` adds a fully explored shot, `UI_SHOTS=1` adds Achievements, Voice Lines, inventory and shop pictures, `VIEWS=1` adds in-world views where you arrive + wide ones from the middle
- `godot --headless --path godot --audio-driver Dummy --script res://tools/check_summit_floor.gd` → "SUMMIT FLOOR: ALL OK" (12/01: the sculpted Summit is exactly 0 where you walk, walls/peak/vista shaped right) · `--script res://tools/test_hymn_cams.gd` → "HYMN CAMS: ALL OK" · `HYMN_SHOTS="30,60,125"` on a Summit `--shots` xvfb run: hymn music video pictures
- `godot --headless --path godot res://tools/test_aaa.tscn` → "AAA TEST: ALL OK": Bestiary (every fight enemy has an entry, saving), recap beats + order, fast-travel rules, new settings (11/27)
- **Fast logic-only check:** add `--headless` (no xvfb, no rendering flags). Tours run in about a minute, print
  `SHOT <name>` instead of saving pictures, and any script error shows up. Use this to check that a flow still
  finishes, and the xvfb run when you need to see it.
- **Explorer bot (Asar 11/23):** plays the game on its own at random: wanders, presses E on things, reads every line,
  picks random choices, mashes through minigames, auto-plays fights, area after area (it can finish Chapter 1 and start
  over). Reports script errors, softlocks, stuck dialogue, falling through the floor, endless fights and freezes, each
  with a screenshot + what it did just before. `godot --headless --path godot --audio-driver Dummy --script
  res://tools/explorer_bot.gd` (fast, no pictures) or the xvfb command with `--script res://tools/explorer_bot.gd` for
  screenshots. Env: `BOT_MINUTES`, `BOT_SEED` (same seed = same picks), `BOT_START=res://summit.tscn`, `BOT_SPEED=10`
  (headless only; physics ticks scale with it so nothing walks through walls; 10x really runs ~8–10x and covers camp →
  summit in ~3.5 min; 25x starts glitching the fight camera, so 10 is the sweet spot; the report shows the effective speed), `BOT_DIR` (report.md + shots/). Code: `tools/explorer_bot.gd` (launcher) + `explorer_bot_player.gd`.
  It overwrites user:// saves/progress, so not on your own PC. **On GitHub** it runs by itself after every push to main
  (`.github/workflows/explorer-bot.yml`, 20 min **at 10x headless** since 11/24 = ~3 hours of play, no screenshots; red =
  it found something; report on the run page + `explorer-bot-report` download), or by hand: Actions → "Explorer bot" →
  Run workflow (minutes / seed / start area / **speed**: 1 = the old normal-speed run with screenshots).
Tours are slow in the sandbox (5–9 min); run them one at a time or they time out. `--check-only` always reports
"Identifier not found: Game" — that's a false positive (the autoload). The sandbox has no TTS and no Forward+, so
voices are silent and the screenshots look a bit flatter than the real game.

### Dialogue map (Asar 11/24)
A page with **every line, choice and outcome** in the game, drawn as a branching script (choices drop off a gold bracket
into their outcomes), each line marked **mp3 / no mp3** and Ebain / Asar / draft, with a shared **approve tick** per line
(approved lines fold away; the line right before something still unapproved stays as dimmed context; "keep showing"
pins one). Filters: missing an mp3, not approved, drafts, speaker, search; "Copy lines missing an mp3" gives a recording list.
Live at https://claude.ai/artifact/TVQYniLFUFbsRBkhpb62aV (artifact slug `d684f157-0ae8-4e3a-b0d7-31aec6733b82`, owned
by Asar; approvals are in its database, collection `approvals`, keyed by speaker + text, so rewording a line resets it).
Every line with a recording has a ▶ play button (the recordings sit beside the page as `v/<hash>.<ext>`).
**After you change any dialogue or add recordings:** `GODOT=<godot> tools/dialogue_map/build.sh`, then republish
`build/dialogue_map/index.html` + `dialogue.json` + any `v/` file the artifact's list_files doesn't have yet to that slug
(publish_files, mode patch, max 256 files per call; copy the folder to a short path like /home/claude/m first). Asar's Claude does this; it
also rebuilds nightly. Ebain's Claude can do it only if Asar shares the page with Ebain as an Editor.
New dialogue script or level file → add it to `SCENES` in `tools/dialogue_map/build.py` (and `ScriptScan.SCRIPTS`).

### Dev mode (Alt+F1 in game)
**Alt+F1** opens the developer menu (plain F1 does nothing since 11/24: players were finding it, and mashing in it broke runs) (`scripts/dev_mode.gd`, class **DevMode**). It lets you:
- pick a **dialogue mode**: normal · choices (only choice menus) · skip (no dialogue at all; choices are auto-picked
  with option #`Skip-all pick`) · `only:skorn|lykor|xylo|goblins|dulbers|mattias_giant|narrator` (only that speaker's lines)
- open the **dialogue viewer**: read every line of a scene's script without playing it, filtered by speaker
  (A/D switch script, W/S scroll, Q back)
- **jump to a scene**, set **fights auto-win**, force **Dulbmeethus every fight** (his strike + cutscene on the first enemy turn; turn auto-win off or the fight is skipped), and use cheats (+100 XP, +items, all gear, story flags)
It works by routing `run_dialogue()` in level.gd through `DevMode.run()`, so dialogue.gd is untouched. Settings live
in `Game.dev_dialogue`, `Game.dev_pick`, `Game.dev_autowin` and `Game.dev_dulbmeethus` (passed into the fight as the `dulbmeethus` option). Nested dialogue (village rooms) uses `lv.run_nested(steps)`.

Balance sim for combat: `godot --headless --path godot --script res://tools/sim_combat.gd`.

### Building the game
- **Windows (the real target) builds itself.** `.github/workflows/windows-build.yml` runs on every push to `main`
  that touches `godot/` (or by hand: GitHub → Actions → "Windows build" → Run workflow). It exports the game and posts
  **TrioAdventures-Windows.zip** to the Releases page under the `latest-windows` tag:
  https://github.com/adcent10/Trio-Adventures/releases/tag/latest-windows — that link always has the newest build,
  for Ebain and Asar alike. Takes a few minutes after the push. If it fails, check the Actions tab log.
- **Voice packs import themselves too.** `.github/workflows/voice-import.yml`: a studio export zip uploaded to
  `voice-imports/` (either branch) gets imported with `tools/import_voices.py`, committed to `foundation`, mirrored to
  `main` (an upload commit made straight on `main` is replaced), and then the Windows build is started.
- **Manual Windows build** (only if you need one in the sandbox): `godot --headless --path godot --export-release "Windows"
  ../build/windows/TrioAdventures.exe` → `TrioAdventures.exe` (engine, never changes) + `TrioAdventures.pck` (the
  game). `build/` is gitignored (too big for git) — zip it and hand it to your person as a file. Updates usually only
  need the new `.pck`. Windows SmartScreen will warn ("More info → Run anyway").
- **Web build** (`play3d/`, live at https://adcent10.github.io/Trio-Adventures/play3d/) is **frozen** at the
  Nov 21 village version. Don't re-export it unless Ebain asks.

### Commits
Commit as user `Claude`, email `noreply@anthropic.com`, ending each message with your own session's attribution lines.

---

## 4. Code map (`godot/`)

**Style: 2.5D.** A 3D world; characters are billboard cutout cards (unshaded, tinted per frame by `light_at()` from
glows registered with `add_glow`). Directional character views: `<id>.png` (front), `<id>_back.png`, `<id>_side.png`
(side faces right). Environment = real glTF models + photo textures, plus some cutout cards (trees, tents, bushes).
Every area is fully 3D now. The painted pictures in `assets/backdrops/` are reference art only. Keep scenes light:
Poly Haven boulders/trunks are 65–100k triangles each, so use `rock_07`/`rock_09`/`rock_face_01` (12–20k) for
anything repeated, and turn off shadows on far scenery (see `_no_shadow` in pass.gd).

| File | What it is |
|---|---|
| `project.godot` | autoload `Game`, main scene **`title.tscn`** (title screen), Forward+, 1280×720, icon + boot splash (`icon.png`, `icon.ico`, `splash.png`) |
| `scripts/title.gd` + `title.tscn` | title screen: the camp runs in "title mode" behind the logo (fire lit, slow camera orbit). Continue / New Game / Load / **Library** / Achievements / Settings / Quit. Gold Cinzel logo + ornament (always gold, whatever the theme). Music: Ebain's **"Prophecy of Metocy"** (`assets/music/prophecy_of_metocy.ogg`, Gregorian chant, loops, fades out when you start) |
| `scripts/goblin_band.gd` | **GoblinBand**: the village goblin band (follows you playing the village song, sets the song's `gain_db`, talk options, waits at building doors). See section 4 "The explorable village" |
| `scripts/video_cutscene.gd` | **VideoCutscene.play(parent, "res://assets/video/x.ogv", end_color)**: any full-screen video cutscene (skip with E/Esc/Enter/click, music ducks, returns the cover in `end_color`; nothing headless or under NO_CUTSCENE). Ebain's Gemini videos: `map_burn` (camp `_burn_map`, cropped so Lykor isn't in it: he doesn't know yet), `pipe_ride` (village flush → library; cut at 8.95 s with a white flash before a glitch at the end), `pipe_exit` ("Climb back up the pipe" → village), `neuralink` (library `_gift`, before Xylo gets it), `squeak_easy` (casino podcast), `tv_weather` / `tv_cooking` / `tv_father` (Cave Cable TV, cave.gd `TV_EPISODES`). Tours skip them (`shots_mode`). **Subtitles (11/30):** `play(parent, path, end_color, max_secs, subs)` with `subs` = `[[from_s, to_s, line], ...]` shows each line (synced to the video's own clock) and plays its narrator recording via `VoiceLines.read_aloud` if one exists. **New Game intro:** `intro_caelid.ogv` (Ebain's 2 Flow Studio clips, stitched + faded; 12/02: the land part 0–15.9 s slowed ×1.33 so the voiced lines fit, now 30.2 s; subtitle windows retimed to each recording, the long pauses inside the 6 takes tightened, watchdog 33 s) plays first in camp `_begin()` (fresh start only; walking back in uses resume) with `CampScript.INTRO_SUBS` (Ebain-approved serious script); voices come from `tools/voice_batches/2026-11-30_intro` (6 lines + the camp opener, now "Chudmoor. Night. ..."; **imported 12/02** with the chaos event lines, Charis's 3 and the keys-by-the-door narrator line, 18 total: `find --include-drafts` = 0 again). Test: `INTRO_SHOTS="1.5,10"` on `main.tscn` under xvfb (the software decoder here is far slower than real time, so pictures lag). Convert mp4 first: `ffmpeg -i in.mp4 -c:v libtheora -q:v 8 -c:a libvorbis -q:a 5 out.ogv` |
| `scripts/battle_music.gd` | **BattleMusic**: fight music (Ebain's soundtrack, 11/27). `battle_view.gd run()` starts it (`music.start(key)`), `_loop()` calls `music.watch(b)` each turn, `music.stop()` fades it after the last hit. Every fight = `battle_general` ("General Combat"); `BOSS` maps a fight key to [phase 1, phase 2]: `giant` = Diddy Chud, `mattias` = Metocin Mattias, `fc_round1..3` + `fc_final` = Ebain's "Fight Night" (11/29). Phase 2 crossfades in when a boss hits his HYPED last stand (30% HP, `e["last_stand"]`). Other bosses (Dulbers, Rat King, bouncer) use General Combat until Ebain makes theirs: add them to `BOSS`. (Asar 12/02) `duck(secs)` drops it 16 dB while a trio combat bark plays (battle_view.gd "bark" event) and fades back after |
| `scripts/area_music.gd` | **AreaMusic**: an area's free-roam music. Add it as a child node in the area's `.tscn` and set `track` (+ `stages`, volumes). It watches the parent Level, so the area script doesn't change: plays while `stage` is in `stages`, ducks under dialogue, goes quiet in building interiors (`vb.room`) and fights (a BattleView child), fades out on `Game.changing`. Keeps playing silently while out, so the song continues instead of restarting. `gain_db` lets the area turn it down (the village mutes it when the goblin band is gone). Village: Ebain's **"The Mogging Elf"** (`assets/music/the_mogging_elf.ogg`) in free roam. Cave (11/29): `cave.gd _update_cave_audio()` mutes the drips and fades in Ebain's **"On Some Gambling Shi"** in the casino (z < -10.5) and **"Fight Night"** in the arena (x ≥ 100) |
| `scripts/achievements.gd` | **Achievements**: popup top-right + title-screen list, saved forever in `user://achievements.cfg`. Add one = one line in `LIST` with `when`: `progress:<id>` (any progress_data id), `flag:<name>` (any story flag), or `manual` (call `Game.achieve("id")`). also `all:<id>,<id>` (every progress id found: Trail Mix, Deloye Lore Specialist), `count:<key>:<n>` (a counter, bump it with `Game.ach.bump("beer")`, saved across playthroughs: Crunk, Big Back, pussy, Rat Hawk Addict), `pct:100` (every progress item found). `hidden` = shows ??? until unlocked. Lives on Game (`Game.ach`) so it survives scene changes. **Ebain's list (11/25–11/29, 43 total):** names are his, descriptions DRAFT (the first six names are DRAFT; four were renamed from his 11/29 brainstorm: Map? What Map?, Beezy Champion, Tab Settled, The Slap Heard Round Chudmoor). Hooks outside this file: `battle_view.gd` (6-7, Dulbmeethus' lightning, fled, lost fight, eating/drinking in a fight), `inventory_ui.gd` (eating/drinking from Tab, Overdressed 7-slot check), `shop_ui.gd` (sets flag `bought_<item id>` on every purchase), `mart.gd` (`dulbersMet`, Pet Morgana → `bahgoots`), `pass.gd` (`giantWoke`), `trail.gd` (`get_dug_in`), `deloye_library.gd` (`puff_puff_pass`), `book_ui.gd` (`lore_initiate`), `bestiary.gd` (`lore_scholar`), `cave.gd` (`podcastWatched`, `chips_exchanged`), `f80.gd` (`f80Done` → `m3_shit`), `casino_games.gd` `_pay` (`broke_ahh_jit` at 0 chips), cave.gd `tv_watch` (`channel_surfing`, `couch_chud`), `boolage.gd enter_mode` (`just_booling`), `combat/battle_view.gd` pullup event (`charis_third_party`), `fightClubDone` → `fight_club_shi`. Hidden: Good boy, Neuralinked, Deloye Lore Specialist, 6-7!!!!!, Yall could hear me doe?, On Some Podcast Shi, Geeking off that midtocy, Slayer of Metocin Mattias, On some metocy shi, 100%, Get Dug In, Puff Puff Pass, Fentocy, Bahgoots, On some M3 shit. Test: `godot --headless --path godot res://tools/test_achievements.tscn` (clears the saved achievements first). **Title → Achievements** opens `achievements_ui.gd` (AchievementsUI, Gemini 11/29; two-page 12/01 like the Bestiary): All/Unlocked/Locked tabs (A/D) + overall progress bar on top, list on the left (drawn trophy: gold/outline/?, progress tag), the picked one on the right (big trophy medallion, status, description, a progress bar for count/all ones), hidden ??? at the bottom |
| `scripts/casino_games.gd` | **CasinoGames** (Asar 11/29): the casino games. `await CasinoGames.play(level, id)` with id `squeakjack` / `baccarat` / `roulette` / `slots` / `wheel` / `race`. Squeakjack splits up to 4 times (5 hands, `sj_hands`) with double after split. One full-screen table (shared frame, chip rack, banner/confetti) + each game's rules, drawing and payout. Bets are taken from `Game.chips` at round start, wins paid back with `_pay(back, bet)`. No chips = a toast pointing at the Cage. Tour: `_auto()`. (Batch 4) The chip rack grows with your stack (`CHIP_TIERS`: 5–100 → 10–500 at 500 chips → 100–5K at 5K → 1K–50K at 50K, rebuilt by `_build_rack`), ALL IN + CLEAR (to 0) on every game; the Rat Race track resets itself 1.4 s after the result. (11/30) Slots jackpot (triple Dulbmeethus): purple-blue lightning (`bolt_t`) + his "Y'all could hear me doe?" clip (`assets/sounds/dulbmeethus_jackpot.ogg`) |
| `scripts/menu_ui.gd` | **MenuUI**: every menu (title, pause, settings, save/load, yes/no). Keyboard, controller and mouse. `MenuUI.open(parent, title, rows, opts)`, `MenuUI.confirm()`, `open_settings()` (section list → `_settings_audio/display/dialogue/gameplay/controls` pages), `open_slots()`. Rows: `text`, `value` (shown right, with ‹ › if the row has `change`; `"arrows": false` hides them), `icon` (play/pause/lock/note), `side` (a small button, L / Y). Looks from UITheme, restyles on `Game.ui_changed` |
| `scripts/ui_theme.gd` | **UITheme**: the menu look. 3 themes (`NAMES`, colors in `T`): Gold & Night, Parchment, Wizard Arcane. `c(key)`, `panel()` (OrnateBox: chamfered, double frame, corner diamonds, top gem), `row(on)`, `lbl()`, `fs(px)` (× text size), `head_font()`/`row_font()` (Cinzel), `button()`, `bounce()/squash()/pop_in()`, `play("move/pick/back/open/page")` (synth sounds; "move" is Ebain's `ui_switch.ogg`, see `FILES`), drawn `Icon` + `Divider`. **Feel layer (12/01)**: every screen opens with `fade_in(dim)` + `pop_in(panel)` and closes with `fade_free(self)` instead of `queue_free()` (quick fade + shrink, input off, erased from `MenuUI.stack` at once). `style_button()` hooks every themed button (`hook_button(b, pick_sound)`: soft "hover" tick + bounce on mouse over, squash + "pick" on press); hand-styled buttons call `hook_button` themselves (pass `false` when the handler plays its own sound). List rows play `play("hover")` when the mouse moves the selection |
| `scripts/library_ui.gd` + `lyrics.gd` | **LibraryUI** (Title → Library, and pause menu → Library in game: area music goes silent while it's open, group `library_open`): a hub (`hub`) → **Soundtrack** (`_soundtrack()`), **Voice Lines**, **Scrapbook**. Soundtrack: `SONGS`, play/pause/seek, lyrics page (always parchment). Songs unlock when heard (`mark_heard()`, called by AreaMusic once audible; title song always unlocked), saved in `user://library.cfg` across playthroughs. **Lyrics** go in `lyrics.gd` `TEXT[id]` (Ebain's, verbatim). **Save** button (unlocked songs only, K / controller X) copies the .ogg to Downloads/Trio Adventures Soundtrack and opens the folder (browser build: normal download); raw .ogg files ship because export_presets.cfg has `include_filter="assets/music/*.ogg"`. New song = add to SONGS + Lyrics.TEXT |
| `scripts/voice_lines_ui.gd` | **VoiceLinesUI** (Library → Voice Lines; two-page 12/01): character tabs (`ScriptScan.CATS`) on top; left page = search box + the lines (speaker in their `Dialogue.CHARS` colour, text cut to one line); right page = the speaker's portrait (`assets/portraits/<who>.png`, or the `portrait` key in CHARS), the whole line, Play/Stop + progress bar. Enter or click plays. Plays on Master at Voice volume |
| `scripts/scrapbook_ui.gd` | **ScrapbookUI** (Library → Scrapbook, always parchment): a page per story outcome (`ProgressData.ITEMS` with story = true), grouped by `SECTIONS`. Found: what you did, the choice text, the line said after it (+ Play). Not found: "? ? ?" + `HINTS` (# DRAFT, Ebain rewrites) |
| `godot/tools/dialogue_map_dump.gd` + `tools/dialogue_map/` | **Dialogue map** builder (see "Dialogue map"): the dump runs in Godot (every script constant + the mp3 the game would play), `build.py` adds tags, where each conversation plays and the level-code lines, `index.html` is the page |
| `scripts/script_scan.gd` | **ScriptScan**: reads the dialogue scripts at runtime (`SCRIPTS`). `voice_lines()` = every recorded line with its speaker + file (recordings no script uses still show, by folder); `outcome(id)` = the choice option + first line after it. New dialogue script → add it to `SCRIPTS` |
| `scripts/keybinds.gd` | **Keybinds** (Settings → Controls): rebind each action's main keyboard key (swaps on clash, Space/Enter always work for interact). Saved in settings.cfg `[keys]`, applied by Game before any level's `_setup_input()`. `ACTIONS` defaults must match level.gd |
| `scripts/game.gd` | **Game** autoload: story `flags`, per-character `bags`, XP/level, gear, HP between fights (`hurt`, `hp()`, `heal()`), `quests`; `goto(scene)` (shows a loading card with a joke tip); **settings** (saved in `user://settings.cfg`; F11/Alt+Enter fullscreen); **saves** (`user://saves/<auto/1/2/3>.sav`: `save_game`, `load_game`, `latest_slot`, `new_game`) |
| `scripts/level.gd` | **Level** base class every area extends: environment (night/day/lava), ground shader, `card()`, `backdrop()`, party + NPCs (`spawn_npc`, `add_to_party`, `walk_to`, `hop`, `knock`), camera (360°, see below; `zoom`, `cam_height`, `cam_look_h`, `focus_override`), interactions, `run_dialogue()`, HUD (`objective`, `show_toast`, `char_label`), `fight()`, roaming enemies (`spawn_roamers`), the defeat penalty, Esc pause menu, Tab inventory (`open_party_menu()` → InventoryUI), `item_icon(id)`, test helpers. Hooks: `_configure`, `_build_level`, `_after_build`, `_begin`, `_level_interactables`, `_on_action`, `_level_process`, `_shot_tour`. **360 camera (Ebain 11/30, Batch 4):** arrow keys / right-drag turn the camera all the way round everywhere (`stage_set` areas would keep the old ±30° limit; none now; `cam_locked` no longer limits anything). `_fade_occluders()`: every ~0.08 s, any MeshInstance3D ≥ 1 m that the camera → look-point lines (centre + 1.6 m either side) pass through gets `transparency = 0.75` (hidden on the Compatibility renderer); not characters, not billboard cards, not meta `no_fade`; candidates re-listed every 4 s. Rooms built off on their own call `interior_shell(center)`: while the leader is inside, the sky + fog switch to dark. Fights keep their framing (no turning while `busy`). Test: `CAM_SPIN=1` makes every tour `shot()` also save `_r90/_r180/_r270`. **Terrain clearance (12/01):** Terrain3D has no collision, so in areas with `terrain3d` the camera arm is pulled in (`_terrain_arm`, smoothed `_cam_arm`) when the ground rises within 0.8 m of the line from the look point to the camera |
| `scripts/model_body.gd` | **ModelBody** (Ebain 11/28): a static (unrigged) 3D model standing in for a Unit's card. `ModelBody.attach(unit, "<wangp id>", height)`; the card stays (hidden) and comes back for fight moves (`attacking`), pose pictures and knock-overs; copies the card's scale/hop/tint+fade and turns toward the leader. Used for the standing Diddy Chud Giant in the Pass (fights included) |
| `scripts/unit.gd` | **Unit**: a character (CharacterBody3D + billboard Sprite3D), views, `set_pose`, `restore_views`; the trio also get a `body3d` (Char3D) for walking |
| `scripts/char3d.gd` | (Lykor/Xylo borrow Skorn's fall clip at load: `_borrow_down`)  **Char3D**: the trio's rigged 3D bodies (Meshy GLBs in `assets/characters3d/`), idle/walk/run only |
| `scripts/dialogue.gd` | **Dialogue** box + TTS. Steps: `{who, mood, line, thought, name?, portrait?}`, `{do: "action"}` → `_on_action`, `{choice: [{text, if?, steps}]}`, `{if: flag, steps}`, `{if_not: flag, steps}`, **`{hub: [{text, steps, leave?, end?, if?, if_not?, leader?}], until?: flag}`** (Charis 11/28: a choice hub, every option pickable once, picked ones grey out, `leave`/`end`/`until` close it). `CHARS` = speakers, voices, pronunciation fixes. Voices: recordings play instantly; the robot TTS is never interrupted (Windows deadlock), so it reads one sentence at a time from `_tts_queue` and the newest line waits for the current sentence (skipping never mutes the next line). Test: `res://tools/test_skip_voice.tscn` |
| `scripts/crash_reporter.gd` | **CrashReporter** (started by Game): freeze watchdog thread (12 s without a frame), crash/force-close detection on next launch (session marker), `OS.add_logger` catches every error. Writes Markdown reports to `Crash Reports/` next to the exe (user:// in the editor). `CrashReporter.note("...")` adds a breadcrumb. Repo folder `Crash Reports/` collects them |
| `scripts/inventory_ui.gd` | **InventoryUI** (Tab, Ebain 11/28): Deloye Lore parchment window over the blurred game. **Every fighter side by side** (portrait, HP bar, stats, 7 gear slots each) over **one shared bag** (`Game.bag()`; `_bag_items()`: heals, boosts, unequipped gear, key items). Drag & drop via `set_drag_forwarding`: bag item → a fighter's card (`zones`) or slot = equip / heal / boost on them (`_apply(from, to, slot, dry)`), worn gear → another fighter, worn gear → the bag well = take off. E / double-click = picker popup, 1–4 = give to that fighter, right-click = View + picker. Gold, quests page (J; Batch 4: scrolling list (on the list, then done) + a parchment card for the picked quest, Up/Down or mouse, `_draw_quests`/`_q_render`/`_q_follow`). Own grid input (MenuUI is list-only) but it joins `MenuUI.stack` |
| `scripts/boolage.gd` + `boolage.tscn` | **Boolage Mode** (Ebain 11/28): the chill sandbox, a Level subclass + statics. Title row when `Boolage.unlocked()` (base state = `user://boolage_base.sav`, written by `Game.save_game` via `Boolage.remember()` whenever the run has `f80Done`, else the newest save slot with it). `enter_mode()` loads that state, sets `Game.boolage`, parks the F80 at the spot. The spot: fire + Ambience (no night bed), string lights, couch, **TV** (`seen_videos()`: `Game.progress` "video_<file>" from `mark_seen()` + old runs via each video's flag in `VIDEOS`), boombox, WHERE TO? sign (`open_areas()` = `MapUI.FAST` areas whose flag is set). While `Game.boolage`: `Level.fight()` → "fled", no patrols, `save_game` off, no playtime, `Game.goto` sends places the run hasn't opened to the spot (`can_go()`), pause menu = `level._boolage_pause()`. Tests: `tools/test_boolage.gd`, `BOOLAGE_TOUR=1`  **(12/02)** The TV is now the casino's TV (`CaveTV.watch`: every channel, the remote, the guide); the old seen-videos list is gone (story cutscenes + Save .mp4 live in Library → Videos). Pause menu's way out is "Main Menu" (was "Leave Boolage Mode").|
| `scripts/boolage_course.gd` | **The speedway (Ebain 12/02, "C"):** down the dirt road south of the spot (`RECT` x -40..40, z 46..102; Boolage bounds grew to match, trees/bushes/mounds kept off it, painted all dirt, the far mountains pushed back on that side). A race loop (tire-stack walls, `OUT` 34×22 round `C` (0,0,74), entry gap from the road) round a hay-bale infield (`IN` 20×10, 2 gaps on its north side) that is the stunt park: **big jump** (kicker, 6 m gap, landing ramp), a small kicker, a cone slalom (cones fly + come back after 8 s), a tire donut ring. START arch with a checkered banner + "CHUDMOOR SPEEDWAY" (DRAFT name), 6 floodlights, goblins bobbing in the stands (they bounce + cheer after a lap). **Laps** only count in the F80: through the arch, the east, south and west zones, back through the arch; timer top-centre, best lap in `user://boolage_course.cfg` (Boolage never saves the run). **Jumps:** crossing a kicker's lip at speed sets the driver's `kick_vy` meta (unit.gd uses it once, beating its on-floor reset); car_drive.gd now keeps the car at the driver's height (`maxf(mound_y, driver y)`). WHERE TO? sign has "Chudmoor Speedway (down the road)": hops you into the car at the start. Test: `BOOLAGE_TOUR=1` (jump airtime + a lap: `COURSE jump…`, `COURSE laps=1`) |
| `scripts/minimap.gd` | top-left **round** minimap (overhaul 12/01): `mask` (clip_children circle) → `bg` + `art` (the MapArt picture, painted by its shader, or the old plain shapes headless) + `view` (markers). Turns with the camera; the bezel's ticks and N/E/S/W turn with it, a faint cone shows where the camera looks. Objective/giant pin to the rim when off-view. Shared helpers for MapUI: `fog_texture`, `draw_map` (picture or fallback), `draw_terrain` (fallback), `draw_point` (markers: party dots/arrow with glow, house icon for buildings, plus for rest spots, pulsing objective star), `_order` (draw order). Kicks off `MapArt.render(lv)` 0.6 s after the area loads |
| `scripts/map_art.gd` | **MapArt** (12/01): the maps' picture. `render(level)` = an orthographic camera straight down (`CAM_Y` 60 m: higher and trees/grass fade out by distance), own Environment (no fog/night), characters + Label3D + particles moved to render layer 20 for that one frame (`HIDE_LAYER`, the game camera still sees them). Covers `map_rect().grow(MARGIN)`. Kept per area this session (`cache`/`rects`) and saved as a 256 px thumbnail to `user://maps/<area>.png` (`thumb()`: World tab medallions). `SHADER` = the painted look (blurred colour + a bit of detail, ink on big edges only, parchment warmth, hills past the walkable area faded, fog of war blurred over cells with cloudy drifting edges); `make_material()` + `setup_material(m, level, fog)`. Headless can't render: `has()` stays false and everything falls back |
| `scripts/map_ui.gd` | M: big map (overhaul 12/01). **Area tab**: the MapArt picture (painted, fog), markers, building names, the area name on a ribbon, compass rose, scale bar; **mouse wheel / + − zoom (1–4×) at the cursor, drag to move, C = centre on you** (`cv`/`zoom` ease toward `cv_to`/`zoom_to`). Sidebar: legend (your leader marked "(you)") + Explored %. **World tab**: parchment (`PAPER_SHADER`), "Chudmoor" title, road as curved ink dashes, a round medallion per place you've been showing that area's map thumbnail (`MapArt.thumb`), fog clouds + ? on the rest, hand-drawn mountains/trees kept off names, compass; sidebar lists fast-travel buttons. `SIDE` = side paths drawn as a dotted branch, hidden until visited (Old Ruins & Rat Cave off the Mart). **Fast travel** (11/27): on the World tab, areas with a turning gold ring are travel spots (click, sidebar button, or ↑/↓ + Enter/F/controller X → yes/no → `Game.travel`). Only from free roam (`lv.can_resume()`), only to areas in `FAST` whose flag is set (campDone, trailDone, villageOpen, martDone, giantDone, ruinsStarted) and that you've visited; `FAST[k][2]` = which edge you arrive at (`arrival(from)`). Cave, library and summit aren't travel spots. Right-click outside the map closes. Test: `tools/test_map.gd` (headless logic, or xvfb pictures to `$SHOT_DIR`, `AREAS=village,mart`) |
| `scripts/job_board_ui.gd` | the village Job Board screen (pinned notes, read up close, Take job) |
| `scripts/voice_index.gd` | **VoiceIndex**: generated by `tools/import_voices.py` (studio export → OGG). Line key → file |
| `scripts/voice_lines.gd` | **VoiceLines**: line text → recorded mp3 in `assets/voices/`. `dialogue.gd` plays a recording when a line has one (matched ignoring case/punctuation), otherwise TTS. Still-to-record list: `VOICE_LINES.md`. Its own `LINES` holds Asar's narrator, Lykor and Xylo recordings (`assets/voices/narrator/`, `lykor/`, `xylo/`; only recorded lines exist for those three, see VOICE_LINES.md) |
| `scripts/camp.gd` + `camp_script.gd` | Scene 1 (`main.tscn`) |
| `scripts/trail.gd` + `trail_script.gd` | Scene 1.5 (`trail.tscn`): forest trail z +58 (camp end) → −58 (village end), creek + bridge at z 0, troll hut, loot spots (`LOOT`), `_apply_state()` rebuilds troll/hut/loot from flags |
| `scripts/shop_ui.gd` | **ShopUI**: Haggle's Stall (village, north side of the east road to the Metocy Mart). `STOCK` = [id, "item"/"gear", price]; buys go to the active fighter. Other shops pass `open_shop(lv, { stock, title, broke, discount })` (Scrounge in the cave). "item" ids can be heal items or BOOSTS |
| `scripts/ruins.gd` + `ruins_script.gd` | Side path (`ruins.tscn`): the Old Ruins, loot (`LOOT`), the trap chest (`_trap`), the hole, the tunnel to the colony. `ruins_script.gd` holds ALL the side path's lines (ruins, cave, puzzle, casino + `STAFF`, Charis): Asar's script # Asar, the rest # DRAFT. Several are dicts by who's leading (`ROPE_UP`, `DOOR_LOOK`, `RESET`, `CARVING`, `CRACK_NO` with `xylo_troll` when `trollDone` is "good") |
| `scripts/cave.gd` | Side path (`cave.tscn`): the Rat Cave. Own `light_at()` (dark + torches + leader light). Puzzle: `PZ`/`CELL` grid, `PILLARS`, `PLATES`, `B_START`, `slide_target()`/`push()`, `_apply_puzzle_state()` rebuilds it from flags. Casino: `_build_casino` (`_prop(id, pos, yaw, height)` scales a Poly Haven model to a height and sits it on pos.y; `_clight` = a casino light that the blackout turns off + a sprite glow), `_colony_scene` (RS.COLONY), `_colony_fight`/`_cracker_fight` (on the carpet at `KING_MEET`), `_return_to_throne` (walks them back after the choice; CASINO_VIEW tour checks it: `CASINO WALK` line), `_blackout`, `_casino_air`, `_open_shop()` (Scrounge's stock). `CASINO_VIEW=1` tour = 7 pictures of the casino, no puzzle. Walls on the camera side are low lips with full-height collision |
| `scripts/village.gd` + `village_script.gd` | Scene 2 story (`village.tscn`); `_chug_game(rival, speed)` |
| `scripts/village_buildings.gd` + `village_rooms_script.gd` | the explorable village: huts, doors, rooms at x = 400/440/480/520, NPCs, 5 quests |
| `scripts/mart.gd` + `mart_script.gd` | Scene 3 (`mart.tscn`): modelled shop exterior (`_shop_exterior`, street houses) + stocked interior at x = 300 (`_shop_interior`); the trip recolors `room_lights`/`glow_jars`. **The trail to the Giant's Pass (Ebain 11/29, `_pass_trail()`):** the east road runs on past Charis's driveway to `EXIT_POS` x 44 (was x 14): centre line `TRAIL` (`_trail_z(x)`), walls widen to ±`TRAIL_HALF` past x 20, lantern posts, fence, ferns/mossy rocks/iceplant, far-side wood only (near-side trees hide the trail from the camera), bench + stump, "HE'S NAPPING" sign (DRAFT), timber gate + GIANT'S PASS sign, boulder ridge, lava glow + embers, fireflies (`Game.ambient_fx`). **Before the Mart scene** you can walk back to the village from the south end (Gemini 11/29: `_level_process` stage outside/arrived; the regular `back_exit()` stays for "after" because it rides on `can_resume`) |
| `scripts/terrain_hills.gd` | **TerrainHills (1.0 Terrain3D rollout, Ebain 11/30).** An area sets `terrain_hills = true` in `_configure()` (on: camp, trail, village, mart, ruins, summit, boolage, **the Pass** (dry golden style, rock on slopes, Poly Haven quiver trees + scrub on the hills past the canyon walls); not interiors). Gives it Terrain3D **textured ground** (grass, dirt blended along `path_pts` and round `clear_center`/`clear_radius`, rock on slopes, grass blades scaled by quality), **hills past the walkable edge** (`bounds`, else `map_rect()`, or `terrain_style.rect`; valleys follow paths off the map) and **3D trees instead of tree cards**: `level.card("tree_N", h, pos, ...)` → `add_card_tree()` queues a merged tree (`card_trees` kinds) scaled to the card height (+ the card's collision), planted in `finish()` after `_build_level`; plus ~150 trees on the hills. **Where you walk it's flat at y 0**: level.gd's box collision is still the floor (only its painted plane is skipped), so no positions changed. Things placed at y≈0 out on the slopes get lifted by `level.hill_lift()` (in `card()` and `Models.place`). Trees dither out near the camera. Per-area tweaks: `terrain_style` (see `DEFAULT`: rise, ramp, margin, trees, tree_kinds, grass, tints, auto_slope, card_trees, valleys, rect). `TREES` = [merged tree, height on the hills in m, weight]. **Since 12/01 the forest is our own generated trees** (`tools/make_trees.gd`: `broadleaf_a/b`, `spruce_gen`, `pine_gen`, `fir_young`; Poly Haven bark + alpha leaf cards in `assets/models/trees/gen/`, re-run the tool after changing it; the old Innerscene trees stay for `hills.gd`). An area loads only the kinds it uses, as mesh assets 0..n-1, grass blades after them (meta `tree_ids`, `grass_id`). Preview trees: `tools/tree_preview.gd` (`PREVIEW_TREES`, `PREVIEW_LOD`, `SHOT`). Region 256 m centred on 0: rooms built off at x 300+ are outside it. Pictures: `tools/terrain_view.gd` (`VIEW_SCENE`, `VIEW_ZOOM`, `SHOT_DIR`; 4 angles, no DOF). **Rocks + mounds (12/01):** ~70 3D rocks (`ROCKS`: boulder_01, rock_07, rock_09, instancer mesh assets after the trees, before the grass) on the slopes and along the flat foot of the hills (`terrain_style.rocks`, 0 = none). Up to `mounds` (default 4) **gentle walkable mounds** inside the play space, raised in `finish()` after `_build_level` so they only go where nothing stands (`_footprints`: every model/card/collision/trigger/NPC + queued card trees; off paths, the clearing, `party_start`): Terrain3D heights + a `HeightMapShape3D` "Mound" body from the same heights, grassy paint, grass blades re-snapped. `level.mounds` / `level.mound_y(p)`; unit.gd lifts a unit dropped inside one onto the top, the F80 rides on them. Test: `tools/test_mounds.gd` (`AREAS=village,...` to pick). **Sculpt hooks (12/01, opt-in, used by the Pass):** `terrain_style.shape` = Callable(x, z) → height replaces the whole hills formula (the area must return 0 where you walk); `mound_rect` (where mounds may go), `projection` (Terrain3D `projection_enabled`: steep faces textured sideways, no smearing down cliffs), `dirt_rects` (painted all dirt), `max_h` (no trees/rocks above it). **Summit (12/01):** `min_h` (let `shape` go below 0), `extent` (sculpt out to ±that many m: the 4 Terrain3D regions reach ±256 but only ±128 is imported by default, the rest sits flat at 0), `snow` = Vector2(from, full) m (generated snow texture `assets/terrain/snow_*`, texture id 3: snow on flat-ish high ground, rock on steep faces, `_paint_snow`). `pass_musical.gd volcano_cone()` = one volcano (the Summit uses it for its far volcanoes); `build_volcanoes(lv, list)` takes any list. Hot-spot hooks: level.gd `terrain_hills`/`terrain_style`/`terrain3d`/`mounds` vars, `mound_y()`, build + finish calls in `_ready`, plane skip in `_build_ground`, `hill_lift()`, the card() tree hook |
| `scripts/hills.gd` + `hills.tscn` | **The Hills (Ebain 12/02: part of the Old Ruins now, no longer a test area).** You walk in from the Ruins' east edge (`ruins.gd HILLS_EXIT` (14.2, 0, 5), sign "THE HILLS →", `_hills_exit_check`; arrival from "hills" 3 m west of it); the Hills' north exit goes back to the Ruins. A side trail (`KEY_TRAIL`, painted gravel, "← ???" sign, 2 lanterns) leaves the main path at (-5, -12) and winds west to a glowing chest (`KEY_CHEST`) with the **Royal Cheese Vault Key** (flag `vaultKey`, key item in Tab, `RS.HILLS_CHEST`). Camp's old Hills exit stays off (`camp.gd HILLS_OPEN = false`). Was: Terrain3D test area (Asar/Ebain 11/30). South of the camp (camp.gd `HILLS_EXIT` z 15.2, opens with the north path: `back_exit()` when `stage == "lit"`; arrival from "hills" lands 4 m inside). Built with the **Terrain3D** add-on (`addons/terrain_3d`, v1.1.0, MIT; Windows + Linux x86_64 libraries only, brushes excluded from the export). All from code: `height_at(x, z)` → one 256 m region (1 px = 1 m), auto shader = grass flats / rock slopes, gravel path painted with `set_control_base_id` + `set_control_auto(false)`, grass blades via the instancer (`assets/terrain/grass_blades.png`), pond, lookout bench on the big hill, trees/rocks set with `on_ground()`. Packed textures in `assets/terrain/` (albedo+height, normal+roughness, made from grass.jpg / gravel.jpg / dark_rock). `level.gd use_ground = false` skips the flat ground; every spawn needs a real height (`party_start` uses `height_at`; `place_party` is overridden). Falls back to flat ground if the add-on is missing. Tour: `godot --path godot res://hills.tscn -- --shots`. **3D trees (11/30):** `TREES` = Gemini's CC0 models (`assets/models/trees/`, sources in SOURCES.md), **merged** by `tools/merge_trees.gd` into `trees/merged/<tree>.scn` (one mesh per LOD named `<tree>LOD0..3`, LOD ranges 22/45/85/160 m, leaves simplified gently (they're real geometry), shadows from LOD2; the oak is out, too heavy) as Terrain3D mesh assets 1–5, ~90 planted through the instancer with an invisible `static_cyl` trunk each (cards only if the add-on is missing) |
| `scripts/charis_inspect.gd` | Charis's shelf + PC close-ups (Asar 11/28): `CharisInspect.new(level)`, `await shelf()` / `await pc(screen_pos)`. Shared camera glide + focus blur (`_begin`/`_end`), hover via projected AABBs, item SubViewport, the desktop UI + music player. Lines in `ruins_script.gd` (`CHARIS_*`). (Gemini 11/29, merged) PC camera closer (zoom 0.92), scroll/right-drag don't move the world camera, Spotify track "Mind Mischief" (was Feels Like We Only Go Backwards), **F80 pics** shows real photos dropped in `assets/images/f80_pics/` (listed with `ResourceLoader.list_directory`, which works in exports; colored placeholders until then). (Asar 11/30) 13 real photos are in; clicking one opens the single zoom viewer (click/wheel zoom, drag pan, side arrows + left/right keys, wraps). **ChudFlix** app (icon, taskbar pin, start menu) = `CaveTV.watch_nested(lv)`: the same Cave TV + CHUDVISION remote with every `CHANNELS` entry; Spotify pauses while it's up. f80.gd: the shelf opens normally after Charis's warning (`f80ShelfWarned`), the fix cutscene can't replay (`f80Fixed` guard) |
| `scripts/cam_fx.gd` | **Camera cuts (Ebain 12/02)**, all through level.gd `cam_shot` ({pos, look, snap}; set = the camera sits there, null = back to following, a cut). **Over-the-shoulder**: automatic for NPC ↔ party lines (dialogue.gd calls `ctx.on_line(s)` → `CamFX.line`), only when the area isn't framing the scene itself (`focus_override` null), the two are < 7 m apart and walls/Terrain3D don't block it; any `do` action clears it (level.gd `do_action`), `run_dialogue` ends it. **Awkward zoom** `{ "do": "cam_zoom:<id>" }` (slow push-in on a face, beat, back) and **cutaway** `{ "do": "cam_cut:<id>" }` (hard cut to someone reacting; `morgana` = the F80 cat). **Held shots (Ebain 12/02):** `{ "do": "cam_<kind>:<id>" }` right before a line, held over that line (`hold`): `vlog` (Dulbers' "Hey guys, it's your boy" selfie-stick angle, Mart door + keys pop-out), `face` (hard cut: Skorn's "That's insane" on the trail), `soap` (slow soap-opera push-in: Scrounge's wife and kidz), `dutch` (Dutch tilt + slow zoom on the midtocy pill at the reveal, 2 lines), `low` (low-angle slow zoom: Dulbers' "Good boy." on the Summit), `snap` (Deloye's "Bad.": he twirls, stops dead facing you, quick zoom; deloye_library.gd `deloye_bad_stop`). Also `CamFX.whip()` (Skorn's "THEY HAD KICKED ME OUT." whip-pan to the Mart entrance, then `track()`s him), `CamFX.pan()` (kicked out: hold on the shut Mart door, slow pan to the GIANT'S PASS sign, which no longer poofs in: `pass_sign_pan`), and the fentocy drop (summit.gd `_fentocy`: tight on Dulbers' face as he takes it, tilt down to the dirt when he drops). `cam_shot` takes `roll` (Dutch tilt) and `hold`. Earlier placed (DRAFT spots): "Dat bih compy" → Xylo, "lawn ornament" → Charis, "You feel a store?" → Xylo, "kicked us out of a store" → Skorn, keys jingle → Morgana, Dulbers' keys "Hey guys" → Morgana. **Area arrival**: the first time per save in each area (`arrived_<scene>` flag), a 3.6 s sweep round the party with the area name card before `_begin` (not the camp, title, Boolage; skipped headless/tours). In battle_view.gd: **boss intro** = low-angle hero shot craning up under the title card; **Pull Up** = 0.5 s cut to the F80 tearing in, then the timing ring (car tween 1.35 s) |
| `scripts/f80.gd` + `f80_script.gd` | **F80**: Charis's questline (Ebain 11/28). mart.gd calls `F80.interactables()`, `F80.action()` (every `f80_*` action), `F80.process()` (Lykor's bubble), `F80.place_charis()`; also the parts tracker (`tracker()`, `got_part()`), the Tab key items (`bag_items()`), the keys hunt (`F80Hunt`: Morgana's run along `CAT_PATH`), and Rat Hawk (`casino_spawn/process`: Charis on a slot + the photo swap). `f80_script.gd` = every line (Ebain's # Ebain, the rest # DRAFT). Test: `MART_TOUR=f80` (+ `DULBERS_DEAD=1`) and `tools/test_f80.gd` |
| `scripts/bushes3d.gd` | **Bushes3D** (Ebain 11/30): every `bush_*` card (level.gd `card()`) becomes a Poly Haven CC0 shrub (shrub_02/03, wild_rooibos_bush; each file holds several bushes, `_a`/`_b`… = variants, `KINDS`). One MultiMesh per variant per area, leaves alpha-scissor, dither out near the camera. `bush_spots` (rustle) unchanged. `ON := false` = cards back |
| `scripts/camp_tent.gd` | **CampTent** (Ebain 11/30): code-built canvas A-frame tent (rough_linen CC0, tinted Skorn green / Lykor purple), flaps tied back, bedroll, poles, guy ropes + stakes. camp.gd builds both + the summit ring of 4, doors facing the fire. Campfire = stone_fire_pit + `Fx.campfire_logs()` teepee (camp + Boolage); `Fx.campfire_3d()` = pit + logs + flames in one call (village, the Pass rest spot) |
| `scripts/cave_tv.gd` + `scripts/tv_widgets.gd` | **The TV, redesigned 12/01** (Ebain: "make it amazing, like the remote and everything"): a wood-cabinet CRT (shader: dark_wood CC0, bevel) with knobs (click = channel / volume), speaker grille, power LED, a brass scrub rail with a 7-segment clock; the wall glow behind it follows the picture's colour (`_update_glow`, 5x/s). Remote (tilted 2.5°): IR window, ⏻, green LCD (channel + PLAY/PAUSE), number keys (type `51` → Ch 51, also keys 0-9), CH/VOL rockers, D-pad (▲▲ fast, ▼ slow, ◀◀/▶▶ 10 s, middle play/pause), START/MUTE/INFO, colour keys GUIDE/CRT/FULL/SAVE. Cable banner slides up on every tune (number, title, NEW, progress, next channel; `I` brings it back). Guide = Prevue-style list + picture (`assets/video/thumbs/<id>.jpg`, make new ones with the ffmpeg line in TIPS) — W/S + E work. Power on/off squash. Everything on the picture lives in `_screen` (a Control inside the AspectRatioContainer). Pictures: `tools/tv_render/tv_ui_shot.tscn` |
| `scripts/video_catalog.gd` | **VideoCatalog** (Ebain 11/30): every video (story scenes `SCENES` + every `res://` channel in `CaveTV.CHANNELS`), `seen()` (Game.progress `video_<id>` from `Boolage.mark_seen`, or a story flag in any save). Used by **Library → Videos** (watch / Save, ??? until seen), **Boolage TV** (seen ones + Save) and the Cave TV remote's **DOWNLOAD → SAVE EPISODE**. Save = HTTPRequest of `<id>.mp4` from the GitHub release `videos` (made by `.github/workflows/videos-mp4.yml` on every push that touches a video) into Downloads/Trio Adventures Videos; offline → copies the game's .ogv |
| `tools/tv_render/` | **Renders an in-engine TV show to a video** (11/30): `TV_SHOW=chipotle` plays the show's script with the route in `PICKS`, voices from voice_index, captions, slow camera pushes; Movie Maker under xvfb → ffmpeg → `.ogv`. `TV_STILLS=1` = one picture per camera preset. Commands in the file header. Ch 55 Chipotle is now `tv_chipotle.ogv`; Ch 77 LIVE Goblin Tank (Chudmoor Edition) is vaulted (Ebain: too close to Goblin Tank), `tv_goblin_tank.gd` kept |
| `scripts/car_drive.gd` | **CarDrive**: the F80 once it's yours. level.gd attaches it (`car_drive`), adds its "Drive the F80" interactable, swaps E to "Get out" while driving, calls `exit_for_fight()` at the top of `fight()`. Drivable areas: `DRIVE_AREAS` (camp, trail, village, mart, ruins, pass, boolage). The leader just moves fast (11 / 16 with Run), the others ride along hidden, the car model follows. Leaving an area while driving brings it along (`Game.flags.inCar`); walking into a non-drivable area leaves it parked (`car_area`, `car_pos`, `car_yaw`). Engine: **only the startup clip plays now** (Ebain 11/30: so the music can play); the idle + cruise loops, launch rev and blip (`_engine_mix`) are still there behind `ENGINE_SOUND := false`. No footsteps while driving (level.gd `_on_step`). **Switching characters while driving** hands over the wheel (`swap_driver`, called from level.gd `set_leader`): riders have collision 0, so the new driver gets theirs back + the car speeds. R / pad X = car stereo (any heard Library song; ducks AreaMusic via the `radio_duck` meta; keeps playing into the next area via the `car_radio` meta on Game). (Asar 12/02) **Stereo box**: while driving, a panel bottom-left shows "F80 STEREO" + the song (bouncing bars) or "Off · [R] to play music" (`_stereo_box_*`, hidden in dialogue/menus). The car has `no_fade` (the wall fade used to make it see-through); driving into an area spawns the car on the first frame instead of after the opening dialogue (`_wait_leader`); engine loops/rev/blip back on (`ENGINE_SOUND`), all of it (startup clip too) silent while a song plays (`_mute_db`); area music -6 dB while driving with the stereo off (`car_quiet` meta on AreaMusic); `area_sfx.gd` skips bush rustles + random ambience while driving. Arcade on purpose, no car physics |
| `scripts/lost_pages.gd` | **LostPages** (static): the 5 Lost Deloye Lore Pages. `SPOTS` (area key → position), `SNIPPETS` (# DRAFT), `spawn/interactable/process/pickup` (Level calls them for every area; the "lost_page" action is routed in `Level.do_action`), `count()/has_all()`, `quest_text()` (Tab → Quests) |
| `scripts/deloye_library.gd` + `deloye_script.gd` + `deloye_library.tscn` | The secret library: rotunda at the origin (R 11.5), the rest built south of it (`ROOMS` rects, `_build_rooms`, walls with `_wall(p0, p1, h, face, both)`: tall = north/outer walls, `LOW_H` bookcases = any east-west wall with floor north of it, `LIP_H` = the rooms' south edge; fixed camera facing north). Overdue volumes `BOOKS` + `_lectern`, rune curtain `_build_gate`/`_gate_open`, `_rotunda_moment`. Test: `deloye_library.tscn --shots` walks every room (`ROUTE`, prints `LIB ROUTE ALL OK`), takes the books, opens the gate, meets Deloye. Deloye = a billboard that cycles front/side/back(/mirrored side) as `spin` turns (`_set_view`), eases to front while talking (`spin_speed` 0). Book shelves are QuadMeshes with the drawn `textures/book_spines` (2 m tile). Music: `SONG` (Ebain's `assets/music/deloye_lore.ogg`) becomes an AreaMusic automatically once the file exists, else the synthesized `library_hum`. Test: `deloye_library.tscn --shots` (+`DELOYE_EXIT=1`), or `VILLAGE_TOUR=flush` on village.tscn for the whole chain |
| `scripts/bestiary.gd` + `bestiary_ui.gd` | **Deloye Lore Bestiary** (11/27, Library → Bestiary): Xylo's notes on every enemy. `Bestiary.ENTRIES` (all text # DRAFT), `id_for(enemy dict)` matches a fight enemy by name (+ tex, + ai for the Mart employees). `saw()` from `battle_view.run`, `beat()` from `_outro` on a win. Saved in `user://bestiary.cfg` across playthroughs. Weak/resist read from `CombatData.WEAKNESS`. New enemy → add an entry (test_aaa fails if a fight enemy has none) |
| `scripts/recap.gd` | **"Previously on Trio Adventures"** (11/27): after Continue/Load from the title (`Game.recap_pending`, set in `load_game`), `Level._recap()` plays it once before the area resumes/begins. Built from this run: `ORDER` (story order) → `way_<scene>` outcomes (ProgressData text + the real voice line via `ScriptScan.outcome`) + a few flag-only beats (`_special`, # DRAFT), last `MAX_BEATS` (4) shown with the speaker's portrait, then "Where you left off" (area + objective + level/gold/%). E next, Esc skip, Settings → Gameplay → "Previously on" recap. Skipped in tours/headless |
| `scripts/area_fx.gd` | **AreaFx** (11/27): ambient particles that follow the leader (trail leaves + pollen, village pollen, Mart fireflies, ruins dust, cave dust, Pass embers, summit snow; camp/library/summit/pass keep their own too) + a soft per-area color grade (`GRADES`: shadow tint, highlight tint, contrast/saturation nudges via `adjustment_color_correction`). Ebain: keep it pleasant, the Pass grade pulls red DOWN. Hidden indoors. Settings → Display: Color grading / Ambient particles. Re-applied by `Level.apply_graphics()` |
| `scripts/shader_warmup.gd` | **ShaderWarmup** (11/27): Level._ready draws one tiny copy of every fight/menu effect material for 4 frames under the loading card, so the first hit/lightning/blur doesn't hitch. New effect material → add it to `_materials()` |
| `scripts/updater.gd` + `build_stamp.gd` | **In-game updater** (11/27): the Windows build checks `latest-windows/version.json` on the title; newer commit → "Update available!" row → downloads `TrioAdventures.pck` as `.pck.new`, writes `update.bat` (waits for the game to close, swaps it in, restarts). `build_stamp.gd` says "dev" in the repo; windows-build.yml rewrites it with the commit before exporting and uploads `TrioAdventures.pck` + `version.json` next to the zip. Engine version changed → opens the release page instead. (11/30) Also fetches any `.dll` listed in version.json `"extras"` (GDExtension add-ons like Terrain3D export one next to the .exe); a missing/changed .dll counts as "update available" even on the same commit; all files are swapped in by update.bat after the game closes |
| `scripts/progress_data.gd` | **ProgressData**: what counts toward "Outcomes x/31 · N% complete" (story outcomes 2 points each, quests 5, Chapter 1 6, Three Seals 3, Charis 3, trail loot 1 = 100) (title screen, end card). `Game.unlock(id)` / `outcomes_found()` / `completion_pct()`; saved in `user://progress.cfg` across playthroughs. `ProgressData.pick_outcome(id)` (called by dialogue.gd + dev mode when a choice with `"outcome"` is picked) also sets the **per-run** string flag `way_<scene>` (`village_skorn_king` → `way_village = "skorn_king"`), since outcomes themselves are saved across playthroughs |
| `scripts/summit.gd` + `summit_script.gd` | Scene 5 (`summit.tscn`): the climb (z +62 → plaza at -52), the mountain sculpted into Terrain3D (`summit_height`, 12/01: ravine walls off `WALL_X` growing with the climb, bays at `EVENT_SPOTS`, the east vista dip at `VISTA_Z` with `FAR_VOLCANOES`, the flat `PEAK` falling away past `MOUTH_Z`, `_void()` = an unshaded fog-free black sheet at `VOID_Y`, `_peak_rim()` stones; floor check `tools/check_summit_floor.gd` → "SUMMIT FLOOR: ALL OK"), tower (`_lair_exterior`), the hall built off to the side at `INT` (x 400, `_hall`: round wall open toward the camera, pillars, dais + throne, statues, chandeliers, alchemy + study corners, floating candles/books/orb via `floaters`). Uses Ebain's wizard-lair Poly Haven pack. **Finale:** `_begin` (arrival) → `_halfway` → `_ambush` → `_finale` → `_hard_end` / `_goblin_party` (set at `PARTY_POS`, x -400) → `_credits()` (every ending). Script steps with a `"dyn"` key get their line from `_dyn_line()` (tables `DYN_*` in summit_script: first matching flag wins). Trip look = `_take_metocy` + `TRIP_SHADER`. Test: `SUMMIT_TOUR=finale SUMMIT_FLAGS=… SUMMIT_PICKS=… [AUTOWIN=1]` (see the comment above `_finale_tour`; waits for the credits), `SUMMIT_TOUR=credits` (just the roll, made-up run) |
| `scripts/credits.gd` | **Credits**: the end credits roll (see section 5 "End credits"). `ROLL` = the scrolling text as data, `RUN_SCENES` / `ENDING_NAMES` for the run recap. CanvasLayer 96. Tours and headless runs (explorer bot) skip through it in a few frames |
| `scripts/licenses_ui.gd` | **LicensesUI** (12/02): the title menu's "Credits & licenses" page, every outside source and license (`SECTIONS` data, keep the CC-BY entries). Esc / E / Back closes |
| `scripts/summit_musical.gd` | **HymnMusical** (Ebain 12/01): the Hymn of Metocin Mattias music video, played from `summit.gd _begin` after the arrival lines if the hymn isn't heard yet. Same clock as ChudMusical (song position, capped to real time). Song map in the header (intro, hush 26.5, drop 28.4, verse 56, lift 69, build 82, big 98.2, final 124.2, outro 152). `_build_shots()`: fixed shots (`_shot`), shots riding along with the leader (`_track`, offsets written for a leader facing -Z), `_cuts()` on beat multiples from `big_set()`. `_build_events()`: title, flashes, the trio moved between scenes (`_place` walks them, `_stand_facing`), far-volcano eruptions (`summit.far_volcanoes`). Orb heartbeat light + snow round the camera. Ends with the trio back at `START`. Tests: `HYMN_SHOTS="30,60,125"` on a Summit `--shots` run under xvfb (pictures at those song times, then quits); `tools/test_hymn_cams.gd` → "HYMN CAMS: ALL OK" (fixed shots: above the terrain, aim not through terrain, lens not in a collision shape) |
| `scripts/pass_musical.gd` | **ChudMusical**: the Diddy Chud music video (cameras re-shot 12/01 for the sculpted canyon: crane in over the volcanoes, off the west rim, into the lava hollow, rise out of the canyon at the end). Everything runs off the song's clock (`t` = playback position, capped to real time): `_build_shots()` = camera shots (a new shot = a cut; `_cuts()` makes the fast drop cuts from `_drop_set()` on beat multiples), `_build_events()` = timed hits (drops, bass-cut returns), `_on_beat()` = per-section beat stuff (lava pulse, shake, geysers, lava bombs). `BEATS` = librosa beat times of the song; re-run the beat track if the song is re-rendered. `build_volcanoes()` makes the 3 background volcanoes for the whole Pass: since 12/01 they're real terrain mountains (`volcano_height()`, sculpted in by pass.gd) with a crater lava lake + lava rivers draped down the slopes (`_lava_river`, one shared `heat` material); the old smooth cones are only the no-Terrain3D fallback. The sleeping giant is a flat Sprite3D: keep cameras in front of him (z > -10), and inside the canyon (the cliffs are one-sided scans; while it plays every rock is drawn two-sided, `_rocks_two_sided`, and the camera's near plane is 0.2). Tests: `CHUD_SHOTS="27.8,88,125"` on a Pass `--shots` run under xvfb (screenshots at those song times, then quits); `godot --headless --path godot --script res://tools/test_chud_cams.gd` → "CHUD CAMS: ALL OK" (no shot inside/behind/within 0.8 m of a rock, under 0.5 m above the terrain, or aimed through terrain) |
| `scripts/pass.gd` + `pass_script.gd` | Scene 4 (`pass.tscn`): **sculpted Terrain3D canyon (rebuild 12/01, `canyon_height`)**: every open space is a box with a floor (`BASIN`, `GORGE`, `LAVA_POOL_L/R`), the ground = the lowest floor + `_wall()` profile (steep face, 4 m sandstone ledges, crags), a V-notch round the gorge so the volcanoes show, volcanoes faded out within 14 m of any floor. Floor stays flat at y 0 (same collision). Red/orange sunset sky (`SUNSET_SKY`, own sky shader), dark rock, sandy dirt floor; animated lava (`_canyon`, `_lava`), giant lying across the path (`giant_lying`, Asar's `giant_sleep.png`; `_giant_wakes` crossfades sleep → sit → standing, no black cut; the standing giant is Ebain's WanGP 3D model via `ModelBody`, the lying + sitting ones stay cards); Snore Sneak + Lore Session minigames |
| `scripts/dev_mode.gd` | **DevMode**: the Alt+F1 developer menu, dialogue modes, line viewer (see "Dev mode") |
| `scripts/combat/combat_data.gd` | all combat numbers: party moves, fights, gear, statuses, talk options, banter. Rat cave: fights `rats` (roaming) + `rat_colony` (boss, `lvl` 3) + `rat_cracker` (Bouncer Rat + guards), ai `rat`/`rat_king` (battle.gd), rat gear (thimble_helm, toothpick_spear, bottlecap_mail, lucky_crumb, bottlecap_crown, corncob_scepter), boost `cave_cheese`, talk `cheese_bribe` |
| `scripts/combat/battle.gd` | pure combat rules (turn timeline, meters, ultimates, team-ups, statuses, boss AI, talk/flee) |
| `scripts/combat/battle_view.gd` | in-world fight presentation (line-up, menus, timed ring, dice, events, results, hoverable status words, Lykor's Mog close-up `_mog_cam`). **Pull Up rams (Ebain 11/29, `_pullup_run` + `_ram_*`):** the F80 tries 16 approach angles and takes the lane with the most stuff in it (walls count double; Ebain: "mainly always ram through shit because it's funny"), then everything that was in the area before the fight and sits in that lane gets smashed as the nose reaches it: billboard cards (trees, bushes) and things up to 8 m fly off spinning with debris chunks, long/thin or huge things (walls, buildings > 10 m) burst into chunks + dust where it punches through. `_ram_restore()` in `_outro` puts everything back, so colliders never change. The car now drives at the enemies' ground height (was y 0, it floated over sunken rings). Tours print `PULLUP RAM: n things...` and save `fight_<key>_pullup_ram.png` |
| `scripts/models.gd` | **Models**: `place(parent, id, pos, rot_y, scale, collide, recolor)`, `mat(texture, tile, tint)` (triplanar PBR for any box/cylinder), `block`, `cylinder`, `patch` (soft-edged ground decal), `tint`. **Ebain's WanGP models** (11/28, `assets/wangp/*.glb`, Pixal3D, decimated to ~40K faces with 1K textures; giant 2K): `wangp(parent, id, pos, rot_y, height, width, collide)` (faces +Z, bottom on pos.y, meta `size`), `metocy(parent, size)` = the turning 3D metocy pill (Mart counter, castle hover). In the casino: `the_cage`, `squeakjack`, `brie_carat`, `rat_oulette` (`TABLE_MODELS`), `cheddar_slots` (`SLOT_H`), `cheese_wheel` (split: child `Wheel` turns around its local Z = `get_meta("cheese_wheel")`; no idle spin, its cut rim shows when turned) |
| `scripts/area_sfx.gd` | AreaSfx: per-area random one-shots (birds/owl/drips/gusts), bush rustles, the new-area sting (see the sound notes) |
| `scripts/fx.gd`, `util.gd`, `ambience.gd` | particles (flames, poof), mesh/material/sound helpers, camp fire loop + crickets + Scene 1 night bed |
| `assets/characters/`, `portraits/`, `props/`, `backdrops/`, `items/` | Ebain's art (cutouts; backdrops are reference only now) |
| `assets/models/<id>/`, `assets/textures/<id>/` | Poly Haven models (glTF) and textures (albedo/normal/rough.jpg) |
| `../tools/fetch_polyhaven.py` | `python3 tools/fetch_polyhaven.py model|texture <id>` downloads into the project |
| `../tools/key_chars.py`, `key_props.py` | green-screen cutters for Ebain's character / prop images |
| `../tools/key_grey.py`, `make_portraits.py` | (11/27) cutter for art on a plain light-grey studio backdrop (the casino art: backdrop fit from the border, floor shadow + enclosed backdrop removed, GrabCut for the two hard ones in `GRABCUT`), and square dialogue portraits from a cutout (head crop on a dark warm backdrop → `assets/portraits/`) |

### Saves, settings, controls
- **Saves:** the game autosaves when you enter an area and when free roam starts (camp after the fire, village after
  the throne). Esc → Save Game has 3 manual slots. An area in free roam resumes exactly where you stood (it implements
  `can_resume()` / `can_resume_saved()` / `_resume(r)`; see camp.gd and village.gd). Anywhere else, a save keeps the
  state from when you **entered** the area, so loading replays that area from its start instead of landing mid-cutscene.
  Only `Game` state is saved, so story facts that matter later must be `Game.flags`.
- **Playtime (11/28):** `Game.play_time` ticks in `Game._process` while an area runs (not the title, the pause menu
  = `Game.clock_paused`, or Boolage Mode). Saved as top-level `"play_time"` in each slot (not in "state", so loading
  an area snapshot doesn't rewind it). Shown on the title's Continue note, the slots list and the pause title.
- **Items are one shared party bag (11/28):** `Game.bag()` / `count(id)` / `take_item` ignore their fighter argument
  (`Game.POOL`); `fight_bags()` hands every fighter the same dictionary and battle.gd keeps it shared. Gear still has
  `gear_owner` and key items `key_owner` (story checks), but anyone can wear/use anything from the Tab page.
- **UI looks everywhere** (UI overhaul part 2): the dialogue box, choices, HUD plates (objective, toasts, leader
  portrait), minimap frame and combat menus/cards/results all use UITheme and restyle on `Game.ui_changed`. Fights
  follow the menu theme too, Parchment included (Ebain 11/24): text inside fight panels goes through
  `battle_view._pl()`/`_ink()` (dark ink, no outline on Parchment). Text size also grows the dialogue box.
  Mouse hover only moves a highlight on real mouse movement (`UITheme.hover_moved` / `key_nav`), see TIPS.
- **Graphics (11/27 shipping polish):** Low / Medium / High / **Ultra** (Ultra = SSIL bounce light, 60 m shadows, MSAA 4x), **Upscaling** Off / FSR 1 / FSR 2 + **Render scale** 50–100% (only with upscaling; FSR 2 turns MSAA off), **FPS limit** Off/30/60/120/144 (`Engine.max_fps`; **default 60** since 11/30, uncapped lagged Discord streams), **Color grading** and **Ambient particles** toggles (AreaFx). All in `Level.apply_graphics()` / `Game.apply_settings()`. **Finishing blow** (battle_view `_finisher`): the hit that wins a fight goes slow-mo with a push-in, flash and a gold label (`FINISH_LABELS`, DRAFT); `_play` marks it (`ev.finisher`). Skipped in auto-play.
- **Settings** (title + Esc menu), split into pages: **Audio** (master, music, sound effects, voice volume, voices,
  area music loop/once) · **Display & UI** (menu theme, UI size = root `content_scale_factor` 80–130%, text size 85–130%,
  menu animations Bouncy/Calm, window, VSync, graphics) · **Dialogue** (text speed, buffer, go back, dialogue speed) ·
  **Gameplay** (camera speed, difficulty, timed hits, battle speed Normal/Fast/Very fast = `Game.BATTLE_SPEED`
  multiplier on `BattleView.speed`; timed-hit rings unchanged) · **Controls** (keyboard rebinding, reset).
- **Audio buses** (made in `Game._make_buses()`, no bus layout file): `Music` and `SFX` → Master. Any new player left on
  Master is moved to SFX automatically (`Game._route_audio`), except dialogue's `_vo`. Music players must set
  `bus = &"Music"` before `add_child` (title.gd, area_music.gd, library_ui.gd do).
- **Ebain's SFX pack (11/26)** in `assets/sounds/` (from his `Downloads\sfx`; converted with trimmed silence, one-shots
  peak -1 dB, loops crossfaded so they repeat seamlessly). Helpers in `level.gd`: `play_sound(id)` (one-shot or loop),
  `play_sound_at(id, pos)` (one-shot from a spot in the world), `amb_loop(id, db, pos?)` (looping bed, 3D if given a pos).
  - **Footsteps:** `step_<grass|wood|hall>_1..8.ogg` cut from his recordings, one per footfall (`Level._on_step`, random
    pick + pitch). Each area says its floor with `floor_kind` or `floor_at(pos)`: grass outside, **wood** in village
    buildings, the Mart shop + Charis's house and on the trail bridge, **hall** (stone) in the cave, Mattias's tower and
    the Deloye library.
  - **Ambience:** `amb_campfire` (camp fire, replaces the synth crackle) + `amb_night` (Scene 1 at night, his "background
    of scene 1"), `amb_river` (trail creek, 3D), `amb_wind` (Giant's Pass, summit climb, light in the ruins), `amb_cave`
    (rat cave), `amb_aura` (hum at each Lost Page and the OG Metocy case), `amb_engine` (rises as the outhouse spins).
  - **Moments:** church bell at the coronation (lower when Skorn takes the crown) and when Mattias is beaten; goblin crowd
    cheer at the coronation, dethroning and the summit goblin party; heartbeat before the Mattias fight and in any fight
    while someone on our side is at 25% HP or less; tiger roar for the angry giant waking (slowed) and at the start of
    every rat fight (the joke); goblin evil laugh before goblin fights, playful laughs from village goblins every
    ~30 s; burp after the chug-off; fart in the outhouse; cough when the map burns at camp; boing for the troll squeezing
    into his hut, a failed run and any dice that land on 1; record scratch (`sfx_vinyl_awkward`) when Talk fails;
    record rewind when you get away; rat squeaks when rats get hit; real dice roll; cloth rustle opening the bag and
    equipping; pen scratch on a new objective and when the Scrapbook opens; `ui_switch` for menu moves (UITheme "move")
    and switching characters.
  - **Pack 2 (11/26):** `sfx_page_flip` is UITheme "page" (book pages, menus that flip), `sfx_book_close` when a lore
    book closes, `sfx_pages_rewind` (UITheme "rewind") on dialogue Backspace, `sfx_item_pickup` whenever anything lands
    in a bag (`Game.item_got` from `add_item`/`give_gear`; a burst only plays once), `sfx_level_up` on any level up
    (`Game.leveled_up` from `add_xp`), `sfx_giant_steps` when the Giant stands and walks off (and pitched up, quieter,
    for the Bridge Troll walking to his hut).
  - **Deloye library:** a magic hum on each joint piece (stops when you take it), lighter flick when Deloye sparks it
    (A) and at the start of puff puff pass (B, plus a cough), engine hum booting the Neuralink.
- **Controller:** left stick/d-pad move, right stick or LB/RB camera, A talk/confirm, B run (hold) / back in menus,
  Y switch leader, Back = party, Start = menu. Number keys 1–9 pick dialogue choices.
- **Dialogue controls** (`dialogue.gd`, Settings → Dialogue buffer / Go back / Speed mode): **E / Space / click** finishes the typing, and the next press has to wait out the **buffer** (Off/Short 0.2/Normal 0.4/Long 0.8 s) so lines can't be mashed through. **Backspace** replays the previous line (and its voice) but only if the step before it is also a plain line: it can't go back over an action (`do`) or a choice. **Dialogue speed** (Ebain 11/24: a slider at the bottom-left of the dialogue box, 0.5x–3x in 0.25 steps, no Yes/No; also Settings → Dialogue) speeds up **voices and text typing** together; the buffer is divided by it. Recorded lines play at `pitch_scale` = speed on a runtime `VoiceFast` bus whose pitch-shift is 1/speed, so they keep their pitch; the robot voice gets `rate` × speed. `Game.dlg_speed` is a float now (old ON/OFF saves load as 1.5 / 1.0). Settings are saved in `Game.dlg_buffer/dlg_back/dlg_speed`. Keyboard/mouse only: no controller button for back.

### Leveling, boss scaling, gear (Ebain 11/24)
- **Optional fights give more XP** (patrol 50, bar fight 70, troll 85) so you level before Diddy Chud. `LEVELS` curve unchanged.
- **Bosses keep up:** each boss fight has `"lvl"` (expected level: Dulbers 2, giant 3, ambush 4, Mattias 5). Every level
  you're above it gives the boss +12% HP and +6% damage, up to 4 levels (`CombatD.BOSS_SCALE`, `battle.gd boss_dmg`).
  The sim shows out-leveled bosses win/lose about the same as on-level ones.
- **Boss buffs** (`battle.gd enemy_plan`, texts # DRAFT): every boss once goes HYPED at 30% HP ("refuses to lose"), and
  every 5th turn (Mattias 7th) gets **BRACED** (new status: takes 30% less damage for 2 turns).
- **Haggle's top shelf** (`shop_ui.gd STOCK`, gear in `CombatD.GEAR`, names/descs # DRAFT): Crispy Jordan 9s 220,
  Haggle's Gold Chain 280, Goblin King's Helm 320, Designer Spoon Mail 400, The Golden Ladle 650 (the first weapon).
  No item pictures yet (placeholder crate). The shop list scrolls now.
- **Deloye Lore Neuralink** (trinket `neuralink`, the secret library's gift): `foresee` = at the start of each party turn
  battle.gd plans the next enemy's move early and shows "NEURALINK: Goblin is about to use Spoon Bonk on Xylo."
  (`_foresee()`; `enemy_plan()` hands that exact plan back unless its target died or a phase change cut in; a skipped
  enemy turn drops it), `dodge` 0.15 (a dodged hit = no damage), `start` 20. `dodge`/`foresee` aren't summed by
  `Game.gear_stats()` (game.gd was claimed), so `battle.gd _gear_perks()` reads them from the equipped gear.

### Combat in one paragraph
**Chaos Events (handoff 12/02):** besides Dulbmeethus' bolt (6.7% of fights) and the Goblin Sprint (`D.CHAOS`, 1.5% per enemy turn, a goblin throws the most hurt teammate a Beezy, not in goblin fights; Ebain 12/02 cut the other 4 old ones: job-hunt goblin, Dulbmeethus from the smoke, Mattias "Impressive", the rock), each fight rolls **once** down `D.CHAOS_FIGHT` (at most one, fires on the 2nd enemy turn, `battle.gd _chaos_fight`): **Metocy Rain** 7% (everyone, both sides, Tripping 2 turns: status `tripping`; 18–25 of the 3D metocy pills fall + a purple tint) · **Haggle's Flash Sale** 2.5% (+1 random fight item in someone's bag; a goblin card stands in for Haggle until he has art) · **Chief Bogdrinker's Stray Keg** 2% (both sides +25 HP and Buzzed; enemies can be Buzzed now) · **Unemployed Goblin Pickpocket** 2% (steals a Beezy, else Down Bad, which now halves OUR damage too) · **Deloye Floats Through** 1.5% (party Faded 2 turns, `chaos_faded`) · **John's Orb Flickers** 0.5% (Xylo: full meter + 3 Lore Stacks on every enemy; no Xylo: +50 meter each). Lines are DRAFT and voiced (12/02: each entry's `who` + `line` plays via `VoiceLines.read_aloud` when the event hits; Haggle uses the goblin voice). `CHAOS=<id>` (or `o.chaos`) forces one, `BOLT=1` the bolt. **UI** (battle_view.gd `_chaos_ui`): the first chaos event of a playthrough opens an explainer (flag `chaosExplained`; "Don't show this again" = `Game.chaos_explainer_seen` in settings.cfg, every playthrough), every other one slides a toast in at the middle right ("CHAOS EVENT / <name> · <x.x>% chance"). The explainer never shows headless, on tours, auto-play, for the explorer bot (`BOT_DIR`) or with `NO_CUTSCENE`. Test: `tools/test_chaos.gd`.
**Braindead difficulty (Ebain 12/02, 4th in Settings → Gameplay, `D.DIFFICULTY[3]`):** for a 3rd grader. Each turn = 3 big buttons (`battle_view._choose_braindead`): **ATTACK!** (the character's first ability on the weakest enemy, no targeting), **PULL UP!** (if unlocked), **HEAL** (`bd_heal`: everyone +40%, `D.BRAINDEAD_HEAL`). No timing presses (hits and blocks are always perfect), your damage ×3 (`"out"`), enemy damage ×0.35, enemy HP ×0.6, and you can't lose (`hurt()` never takes anyone below 1 HP). No items/Run/Talk/Defend menus.
Fights happen right where you're standing: `await fight("giant", { enemies = [unit], mods = { enraged = true } })`.
FFX-style turn timeline, timed hits/blocks on a shrinking ring (Auto option: T or the Esc menu), meters → ultimates
(FULL CRASH OUT, MOG SUPREME, CHUD OUT), team-ups, statuses both ways, boss phases, rare chaos events (+ **Dulbmeethus' lightning**, 6.7% of fights (`BOLT_CHANCE` in battle.gd): "Y'all could hear me doe?" on the first enemy
turn, then **Ebain's 10 s cutscene** (`assets/video/dulbmeethus_strike.ogv`, full-screen, music ducked, E/Esc skips after 0.6 s, `battle_view.gd _strike_cutscene()`; skipped in headless runs / env `NO_CUTSCENE`) that ends on a white-out which fades into a bolt on every enemy (Ebain's lightning art in `assets/vfx/`: additive bolt + impact burst + scorch on the ground, `battle_view.gd _bolt_art()`, plain `_bolt()` if the pictures are missing) with Ebain's attack clip (`assets/sounds/dulbmeethus_attack.ogg`), regular ones drop, bosses lose 40%; `battle.gd _dulbmeethus_bolt`, `BOLT=1` forces it), banter, XP +
levels (Level 3 teaches new moves), 7 gear slots per fighter (helmet/armor/shoes/shield/weapon/2 trinkets, summed by `Game.gear_stats()`), armor (**a % cut per hit since 11/26**: 3% per point, max 30%, `D.ARMOR_PCT/ARMOR_CAP`; gear damage bonuses stack with falloff, `D.POWER_FALLOFF`), Normal difficulty ×1.1 enemy HP / ×1.15 damage (11/26), roaming fights scale harder with a full party,
**Balance pass (Ebain 11/26)**, numbers in `CombatD.BALANCE` / `SALE` / `STAMPEDE`: **Downed, not out** (0 HP = Downed;
on their turn they roll a d20 death save with the dice popup, 10+ passes: 3 passes = up at 1 HP, nat 20 = up at half HP
and they act, nat 1 = two fails, 3 fails = **dead for the rest of that fight**; AoE hits on a Downed fighter = a failed
save; Items/heals revive the Downed but not the dead; new menu option **Pull Up (Charis)** (after his questline, once per fight, any fight: the F80 rams every enemy, 45% max HP / 12% on bosses × the timed press, `battle.gd pull_up()`, view `_pullup_run()`), and **Help Up** spends your turn to bring one back at
20% HP; `battle.gd downed()`, `_death_save`, `help_up`; after the fight everyone is back at 1 HP as before, **no
lasting death and no Death area: Ebain scrapped it, it would break dialogue**), **boss tempo** (phase-2 bosses get a
free second action at 40% strength, `enemy_actions()` + `begin_action()`; the view and the sim loop on it; Mattias has
`no_tempo`; the Giant's old phase-2 speed-up is gone), **Dulbers' shapeshifts are free** (`"free": true` intents),
**big telegraphed hits** (`_telegraph()`: wind up on his 3rd turn then every 5th/4th, lands on his NEXT turn, never on
the bonus action; Defend, a timed block or a stun/charm during the windup answers it: Dulbers' **CLEARANCE SALE →
EVERYTHING MUST GO**, the Rat King's **stampede**, on top of the Giant's SIT), **adds** (a fight's `adds` list joins at
the boss's phase 2, `_summon()`: two goblins in Metocy Mart vests at the Mart Dulbers fight, ai `employee`; they leave
when the boss drops; `battle_view._add_enemy()` spawns them), **every boss scales with your gear** (milder than
Mattias: `boss_drip_hp/dmg`), **comeback power** (under 25% HP the meter fills 2×), **no emergency Beezy in boss
fights**. Dulbers (Mart) got hp 300 → 240, Price Gouge 34 → 30, Bootleg Slap 36 → 30, NO REFUNDS 21 → 18 to make room.
**Strategy pass (Ebain 11/26)**: **setups & payoffs** (Hair Flip → DISTRACTED: next hit from anyone +50%;
Diddy Slap slaps twice on Mogged/Distracted/Charmed; Eldritch Blast adds LORE STACKS (max 3) that Deloye Lore cashes in
for +25% each + a sure Lore-pill; Dragon Breath on an already Cooked target explodes for 20; "on some type shi" HYPED is
now +25% damage + double break damage + the next team-up at half meter (`b.shi_discount`, `combo_cost()`)), **Throw
Sum Shi is a d6** (`D.THROW_TABLE`: boot hits Skorn, rock, conditioner/Down Bad, Beezy keg/Cooked, goblin/big break,
shopping cart/stun), **damage types + shown weaknesses** (`D.DTYPE` Skorn physical / Lykor aura / Xylo lore,
`D.WEAKNESS` by enemy ai, ×1.3 / ×0.7, WEAK/RESISTS chips on the enemy panel, "WEAK SPOT!" floats), **boss break bar**
(`D.BREAK`, gold bar under boss HP: full = BROKEN, loses the next turn even Locked In, cancels wind-ups, ×1.25
damage taken till then, +15 meter to everyone, each break needs ×1.5 more; `battle.gd _break()`), **victory grades are
back** (`battle.gd grade()`, `D.GRADES`: HP left 40 + timing 25 + no knockouts 15 + style 20 (team-ups, breaks,
payoffs, weak hits) → S +50% gold/+25% XP, A +25%/+10%, B +10% gold), and a **Combat Tutorial**
(`combat/combat_tutorial.gd`, 11 one-idea pages; offered before the first fight of a save via flag
`combatTutorialSeen`, replay from the Esc menu → Combat Tutorial or **H** in a fight). Bosses got more HP to make room
(Mart Dulbers 280, Giant 600, summit Dulbers 560, Rat King 520, Mattias 2700 with no weak spot). Sim (Normal, Mart
Dulbers): sloppy ~67% win, average ~94% with ~60% HP left, good ~100%.
**Polish pass (Ebain 11/26)**: **damage preview** in the target picker (`battle.gd estimate()` → `_est_text`: "~18-30
damage · WEAK SPOT · slaps TWICE · +12 break (40 to BREAK)"), **turn-order preview** (hovering a move re-draws the
turn bar with its effect on the likely target: delays, Chud Out stun, a break; changed portraits get a gold border;
`preview_with()`, `_tl_for()`), **battle log** (L or the log line: every line of the fight, `_log_lines`), **enemy
roles** (ai `shaman` heals, `shield` GUARDS a buddy for half damage, `bomber` lights a fuse that hits everyone next
turn (`D.BOMB`), `plague_rat` poisons (4/turn, never knocks out); goblin patrols, rat patrols and the rat colony use
them; role tints via the enemy's `tint`), **smarter enemies** (lean harder on the hurt; regular enemies kick a Downed
fighter 20% of the time = 2 failed saves; `D.ROLES`), **impact** (`_hitstop` on perfect/30+ hits, `_punch` camera
on breaks and nat 20s, `_squash` on boss hits, bigger gold PERFECT numbers), **roaming fights scale with level and
party size harder** (`D.ROAMING`), **Mattias is shorter** (hp 2200 / bolt 60 / rain 36, same odds), **new fight items**
at Haggle's Stall (`D.FIGHT_ITEMS`: Gas Station Energy Drink +50 meter, Mouthwash cleanse + 10, Bubble Wrap soaks 30;
need icons in assets/items/, the shop shows a placeholder), **S-rank trinkets** (first S on Mart Dulbers / Giant /
Rat Colony / summit Dulbers: `D.S_RANK_LOOT`, flag `srank_<fight>`), and a **sim move report** (`SIM_MOVES=1`: uses,
share of damage and damage per use for every move, plus breaks per fight). Then (11/26) a tune: roaming patrols ×0.8 HP / ×0.7 damage per extra
fighter (`D.ROAMING`), the shaman heals every other turn at most, the Rat Colony is tougher (King 640, guards 48/60,
stampede 38), and the first fight is kinder (the three goblins 26 → 22 HP; sim: sloppy Skorn wins 85%, was 70%).
**AAA polish (Ebain 11/26)**: **layered combat sounds** `assets/sounds/cmb_*.ogg` (mixed with numpy from CC0 packs on
OpenGameArt: Kenney RPG + Interface Sounds, rubberduck's "75 breaking/falling/hit" + "100 SFX" + "25 bangs", StarNinjas'
"10 impact/shield blocks"; each hit = sub thump + transient + body: `cmb_hit_phys_1-3` / `cmb_hit_aura_1-2` /
`cmb_hit_lore_1-2` picked by the attacker's damage type (`dmg` events carry `by`), `cmb_hit_big` on 30+, `cmb_perfect`,
`cmb_weak`, `cmb_whoosh_1-3` on every swing, `cmb_block`/`cmb_block_perfect`, `cmb_break`, `cmb_explode`, `cmb_downed`,
`cmb_revive`, `cmb_meter_full`, `cmb_grade_slam`, `cmb_ui_move/select/back` for the fight menu; `_impact()`),
**camera** (leans toward whoever acts, `_lean`/`_unlean`; shake scales with damage), **effects** (`_burst()` particles
per damage type: dust / sparkles / runes, sparks on blocks, gold shards on a break; `_crack_screen()` on BROKEN; a
gold flash on weak spots), **UI** (HP bars drain with a pale ghost bar, `_drain()` + `_bar(..., ghost)`; the meter
bar flashes when full; the turn bar slides in when the turn moves on; the grade letter slams in, `_slam_in()`). The
mixing script is in TIPS (re-run it to tweak a sound). **Satisfying sounds (11/26)**: new grass footsteps `step_grass_1-8.ogg` (close-mic ASMR style:
swuing's grass via congusbongus' "Footsteps on different surfaces" (CC-BY 3.0, credited) + Fantozzi sand + kdd leaves
(CC0), high-passed, presence boost, soft-compressed, matched to the wood steps' loudness), menu sounds `ui_pick` /
`ui_back` / `ui_open` (UITheme.FILES; Kenney Interface Sounds + a soft wooden "thock"), and `sfx_grab` (it was played
in 3 places but the file didn't exist). Then (11/27, Ebain approved from a preview) **remixed `sfx_pop`, `sfx_door` (trimmed 4 s → under 1 s:
latch, swing, thud), `sfx_coins`, `sfx_level_up`, `sfx_item_pickup`** (his/Asar's originals + CC0 layers, matched to the
old loudness with a soft limiter), and two new footstep floors: **`stone`** (`step_stone_1-6`, now used in the cave and
the rat-cave ruins, which fell back to grass before; the Deloye Library keeps Ebain's `hall` steps) and **`water`**
(`step_water_1-6`, ready for any wading spot: return "water" from an area's `floor_at`).
**Sound batch 4 (11/27, Ebain approved from a preview)**: `scripts/area_sfx.gd` (**AreaSfx**, added to every area by
`Level._ready`): random quiet 3D one-shots around the leader every ~9-30 s (day outdoors = `amb_bird_1/2/4` + `amb_woodpecker`,
night outdoors = `amb_owl`, cave = `amb_drip_1-3`, summit = `amb_gust_1-2`, Pass/library = nothing; paused while a BattleView
is up) and **bush rustles** (`bush_rustle_1-5` when the leader walks through any `bush_*` card; `Level.card()` fills
`Level.bush_spots`). **Stings**: `sting_area` (first visit to an area, from AreaSfx), `sting_quest` (quest done, replaced
`sfx_reward`), `sting_achievement` (achievement popup), `sting_boss` (boss fight intro, `BattleView._sting`), `sting_s_grade`
(S grade on the results screen). **Interactions**: `ui_chaching` (buying at Haggle's / any ShopUI), `ui_bag_open` (zip on
opening the inventory; Ebain's `sfx_cloth` still plays for taking gear off), `ui_equip_metal` / `ui_equip_cloth`
(`InventoryUI._metal(id)` by words in the gear id). **Master bus limiter** (AudioEffectHardLimiter, ceiling -0.5 dB, added in
`Game._make_buses`) so stacked sounds don't crackle. Mixed with numpy from CC0 packs (isaiah658/syncopika birds, qubodup
rustles, the OGA zipper, Kenney RPG, the "RPG Sound Pack"); owl, woodpecker, drips, gusts and all stings are synthesized.
**Metocin Mattias** (11/26 rebalance, Asar beat him item-less; the balance pass made him ~2× easier, so now hp 2400 /
bolt 50 / rain 30, back to the old win rates): `MATTIAS_BOSS` hp 2100 / bolt 40 / rain 24 / heal 200 and
"Out-Mogs your drip" (`drip_scale` on the fight: HP and hits grow with the party's gear score, `drip_hp`/`drip_dmg`). Sim
targets (`tools/sim_combat.gd`, `SIM_GEARED=1 SIM_PRO=1`): full gear, no items: good player ~6%, near-perfect ~40%; with items ~20% / ~80%. permanent BOOSTS items (`Game.use_boost`), gold drops (`gold` per enemy; Talk = half), Run option (Talk is off in fights since 11/25: `BattleView.TALK_IN_FIGHTS`; the TALK data stays), Chief Bogdrinker joins
as a 4th fighter when the goblins are allies. Losing = "YOU GOT COOKED" + a funny penalty (story fights retry,
roaming fights wake you at the area's `checkpoint`). **Roaming patrols** you beat or talk down stay gone for the run
(flag `roamDone_<area>_<fight>_<n>`, `level.gd spawn_roamers`; Ebain 11/24: the goblin patrol came back). Running from
one steps you back along your own trail (`_retreat_from`), not 4 m sideways (that went through the cave tunnel wall).
The battle lineup squeezes/slides to fit between walls (`battle_view.gd _fit_lineup`, raycasts), so tunnel fights
don't put anyone inside the rock. Party members' "Talk to" never wins E over anything else in reach. Fights so far: `goblins`, `dulbers`, `giant`, `bouncer`, `rats` (roaming, cave), `rat_colony` (cave boss),
`goblin_patrol` (roaming, village east road), `troll`, `dulbers_ambush` (summit, regular-size Dulbers; Mattias can join
as a 4th fighter, `CombatD.PARTY["mattias"]`), `mattias` (the sucker-punch boss; every number in `CombatD.MATTIAS_BOSS`,
balance with `SIM_ONLY=mattias godot --headless --path godot --script res://tools/sim_combat.gd`). `fight(key, { lose_ends
= true })` makes a loss return "lose" instead of the penalty + retry. Enemies show **HP x/x** in the top-right panel and a
small red bar over their heads (Asar 11/23, `battle_view.gd _head_bar/_place_head_bars`, hidden during close-up cams).

### 3D trio for walking (Asar 11/24)
Skorn, Lykor and Xylo walk around as rigged 3D models (`assets/characters3d/<id>.glb`, made in Meshy from the
arms-out references in `art_refs/3d/`, Mixamo skeleton). `Char3D` plays the GLB's `Idle` / `Walking` / `Running`
clips matched to speed and turns toward movement. Look: `shaders/char_grade.gdshader` (Meshy textures re-graded darker/punchier, no fog, faint rim; tweak its uniform defaults). Standing still it holds a pose; after 15 s of free walking time (not during dialogue) the idle clip plays once every 5 s (`IDLE_AFTER`, `IDLE_GAP`). **In fights the trio stands in 3D, moves are 2D** (Asar 11/25): `Unit._sync_body`
shows the billboard during a move (meta `attacking`, battle_view `_windup` → end of `_recover`) and faces the 3D body along meta `fight_face` (set in `_intro`); `in_fight` is still set for the fight,
when a pose picture is up (`views.front != base_tex`), or when knocked over. Everything else that pokes `u.sprite`
still works: the sprite is just hidden while the 3D body shows; hops (`sprite.position.y`) and squash are mirrored.
Night areas (`level.night`) give the models a soft glow of the `light_at` colour (`Char3D.FILL`) since the billboards
are lit that way, not by real lights. The GLBs hold only those three clips (`tools/glb_keep_anims.py` strips the rest; the combat clips we made are still in Asar's Meshy account). No GLB for an id =
plain billboard as before, so NPCs are untouched. **Sitting:** give a unit meta `sitting` = local Vector3 offset and it sits
(`Char3D.set_sitting`: the GLB's `Chair_Sit_Idle_M` clip if present (Lykor and Skorn have it), else a bent-leg bone pose); remove the meta to stand.
Village throne uses it (`SIT_ON_THRONE`, `_off_throne`). Lore book model for later: `assets/props/lore_book.glb`. Dialogue lines that run long shrink to fit the box (`Dialogue._fit_text`).

### Polish (Asar 11/22)
Village names are wooden signs (`Level.wood_sign`, art goes in `assets/signs/`, list in ASSETS_NEEDED.md). Esc ends optional
conversations in free roam (`dialogue.can_leave`, `Level.free_roam()`). The chapter title shows once at New Game
(`camp._chapter_card`) instead of on the title screen. Settings → Music: Loop / Play once (`Game.music_once`). The Pass has
a rest campfire near the entrance. Interiors (village buildings, Mart shop, Charis's house, Mattias's hall) have side walls
that run on past the door toward the camera, so walking back to the exit never shows the void (Asar 11/23).

### Walking between areas (Asar 11/22)
Once an area is finished you can walk back: Pass → Mart → Village → Trail → Camp (each area's start edge has a "Back to …"
sign), and walking forward into a finished area drops you into free roam instead of replaying it. `Game.travel(scene,
from, leader)` sets `pending_resume` with `travel: true`; the area resumes through its normal `can_resume_saved()` /
`_resume()` and `Level._resume` places you with `arrival(from)`. Areas define `back_exit()` (only in free roam) and
`arrival(from)`. "Finished" flags: `campDone`, `villageOpen`, `martDone`, `giantDone`. The empty Mart can be entered
again (Dulbers is gone in every ending). Mart and Pass now resume from saves too.

### The explorable village (after the throne scene)
Chief's Hut (closed: outside only, Asar 11/22) with a bedroll beside it (rest spot) and a Backup Conditioner pickup ·
Bar (the unemployment window + "Take a number" clerk were removed, Asar 12/02) (**Bar Tab** → bouncer fight, Gulpo **Chug Rematch**; Gorbo and his open mic were removed, Asar 11/22) · Job Board
(`scripts/job_board_ui.gd`: pinned notes you click; "Take job" starts **Lucky Spoon** / **Lore-Off** / **Chug Rematch**)
+ Grubnik (**Lucky Spoon** from the Goblin Patrol → Weighted d6) · Shaman's Tent (fortunes, **Lore-Off** → Deloye Lore
Vol. 9) · Outhouse (each of the trio goes in once) · **Haggle's Stall** (shop, `ShopUI`: beer, Chipotle Bowl, Pot Lid
Shield, Jordan 9's, Lucky Goblin Tooth, A Rock). Clank's Spoonsmithy was removed (Asar 11/22); the Goblin Patrol
now drops Spoon Mail (fight `loot` can be a list).
All this dialogue is `# DRAFT` — Ebain may rewrite it. The rooms are built from Poly Haven props.

**Goblin band** (`scripts/goblin_band.gd`, art `band_drummer/horn/lute.png`): a drummer, horn player and lute player
run in from the bar when free roam starts and follow the trio playing "The Mogging Elf" (the song only plays while
they're around). Talk to one: "Dat bih fire mud" (# Ebain) keeps them playing; "Y'all could get lost?" (# Ebain) sends
them into the bar and the song fades out. They're back on the next visit or a loaded save (not saved). While you're
in a building they wait by its door. Their replies and joke labels are # DRAFT.

---

## 5. Open items

Grab-able work is on the board in `COLLAB.md` ("Up next"). Longer-running items:
- **Village extras:** personal quests (Lykor's hair contest, Xylo's lore class for goblin kids, Skorn's job interviews).
- **Character & item art:** new named goblins (bartender, bouncer, shaman) still use recolored cutouts; cut new art with `tools/key_chars.py` into `godot/assets/characters/`. Full wishlist: `ASSETS_NEEDED.md`.
- **A step can name its own recording:** `"voice": "troll/troll_clone_aight_bet.ogg"` plays that file (for lines whose words match another character's take; voices are matched by text). `"voice": "none"` = no recording (robot).
- **Voice lines:** mix of human takes (`voice_lines.gd`) and ChatterboxTTS clones (`voice_index.gd`, via `tools/tts_batch.py`) covering Skorn, Lykor, Xylo, Narrator, Mattias, Dulbers, goblins, troll, Deloye, Charis, and rats. Lines without an audio file fall back to robot TTS; see `VOICE_LINES.md`. *(Pending branches `gemini/f80-voices` + `gemini/ruins-casino-voices` wire 47 F80 lines + 109 Ruins/Casino lines; 31 Fight Club lines in `ruins_script.gd` still need TTS.)*
- **Pronunciations (`tools/tts_batch.py`):** Lykor = `Lie-core`, Xylo = `Zy-lo`, Deloye = `Duh-loy`, metocy = `may toe see`, midtocy = `mid-toe-see`, Dulbers = `Dull-burrs`, Dulbmeethus = `Dulb-mee-thus`, bussy = `buh-see`, aight/Ight = `ah right`, wassup = `wuh sup`, Bahgoots = `Bah-goots`, Sakhir = `Sah-keer`, F80 = `F eighty`, M3 = `M three`, `$50K` = `fifty K`, compy = `com-pee`, Caelid = `Kay-lid`, Chudmoor = `Chud-more`, ts = `tee ess` (spelled out, Ebain 12/02).
- **100% song:** unlocks with the `hundred` (`pct:100`) achievement; wire into `LibraryUI.SONGS` + `Game.ach.give()` once recorded.
- **Music (all Ebain's, Google Flow Music):** in-game loops live in `assets/music/<id>.ogg` (`loop_offset` in `.import`); `<id>_full.ogg` is used by the Library and Play-once mode. Lyrics live in `scripts/lyrics.gd`.
  - **In game:** `Prophecy of Metocy` (title), `The Mogging Elf` (village), `The Hymn of Metocin Mattias` (summit), `Deloye Lore` (library), `The Tale of Diddy Chud` (Pass music video), `General Combat` (`loop_offset 25.52`), Diddy Chud boss 1+2, Metocin Mattias boss 1+2, `On Some Gambling Shi` (Rat Hawk Casino), `Fight Night` (Fight Club Arena + `BattleMusic.BOSS` for `fc_round1..3`/`fc_final`), and F80 car-exclusive tracks `OD Off That Metocy` *(pending rename → **OD**)*, `Skorn's Song` *(pending rename → **Dead on the Floor**)*, and `Lost In Chudmoor` (`"car": true`, unlocked via `CarDrive.attach()`).
  - **Still wanted:** Camp, Mart (+ warped trip), Dulbers boss (+ ambush/revenge), King Nibsworth III boss, Mountain/Pass, victory jingle, and "YOU GOT COOKED" sting.
- **End credits (`scripts/credits.gd`, Ebain 11/26, rewritten 12/02):** `Credits.roll(level, {ending, facts})`. **The roll is still `# DRAFT` until Ebain and Asar approve it (Asar sees the final roll before release).** Ebain's 12/02 answers (two tap-through questionnaires) are applied in `ROLL`:
  - Name on the roll: **Ayden (Ebain)** (`EB` const). Top billing: A GAME BY Ayden (Ebain) / CO-DEVELOPED WITH Asar. Chapter line under the logo: **"Chapter 4: Chudmoor"** (the game is chapter 4 of his AI series; the first 3 are the AI videos; the ending card still says END OF CHAPTER 1, his call if that changes). Copyright "© 2026 Ayden (Ebain) & Asar" + a parody line (not affiliated with Larian Studios or Wizards of the Coast) under "Thanks for playing!".
  - Cast jokes are his verbatim (Xylo "as himself, studying Deloye Lore", troll "bussy destroyer", Morgana "Oh hai bahgoots!"). Also Starring is in order of importance, **Dulbmeethus first**. The F80 line "0 to Chudmoor in 3.2 seconds" is my DRAFT joke that he picked.
  - Voices, one line per character: Ayden (Ebain) = Narrator, Skorn, Lykor, Xylo, Dulbers, Dulbmeethus, troll, Scrounge, Charis, Deloye; Asar = Metocin Mattias, Chief Bogdrinker, Diddy Chud; goblins = both. The Rat King's voice was left blank, so he has no VOICES row yet. No "clone" or studio lines in VOICES.
  - Music: every in-game song by title, all by Ayden (Ebain). Sound: "Sound design & mixing" Ayden (Ebain) + the Diddy Chud snoring joke. Art: items and 3D props = both; 3D trio = Asar; TV episodes = Ayden (Ebain). Design: Game design Ayden (Ebain) with help from Asar; the explorer bot line is dropped.
  - AI tools: one MADE WITH list, credit him first, tool second ("Ayden (Ebain), made with Google Flow Music"); Claude and Grok are just names in it. Short sources on the roll, the full list on **Credits & licenses** (`scripts/licenses_ui.gd`, title menu button above Quit; edit its `SECTIONS`). The CC-BY grass footsteps credit (swuing via congusbongus) stays on both.
  - Special Thanks: Mason, Charis, Asar, Justin Spradling, then "Everyone who played" and the goblins joke (kept exactly).
  - After the roll: black, Dulbmeethus says "Y\u2019all could hear me doe? I had said\u2026", then 4 s of silence (`_post_clip`, line registered in `voice_lines.gd` as `dulbmeethus/credits_post.mp3`). **The audio file isn't in the game yet** (Ebain has it from the Deloye Lore trailer); with no file the step is skipped. Roll music is Prophecy of Metocy, and the roll runs the length of the song.
- **Chapter 2+:** Dulbers returns as a villain.

## Chapter 2
Out of 1.0 (Ebain 11/30, see `RELEASE_1.0.md` A). Not for 1.0 work:
- **The Hills** (Terrain3D test area): hidden with `camp.gd HILLS_OPEN = false`; flip it to `true` to bring it back.
- Village personal side quests: Lykor's hair contest, Xylo's lore class for goblin kids, Skorn's job interviews.
- More roaming enemies (needs new creature art).
- Missing music: Camp, Mart (+ warped trip), Dulbers boss, King Nibsworth III boss, Mountain/Pass, victory jingle,
  "YOU GOT COOKED" sting.
- Dulbers' door pop-out video.
- The 100% song.

---

## 6. Working with your person

- **Ebain** types fast and loose, likes things done rather than explained, and often answers "do all of them" or
  "lets go." Give short updates with screenshots, and ask him for creative input (lines, joke names, art).
- **If you're the friend's Claude:** you're working for Ebain's friend, not Ebain. Use your person's name as your tag
  on the board, follow `CLAUDE.md`, and leave Log notes so Ebain's Claude knows what changed. Story/character
  decisions still go through Ebain.
- **If you're Grok (tag `grok`):** Ebain added you for documentation hygiene and light tasks. See "Grok's lane" in
  `CLAUDE.md`. Same workflow as everyone: pull, read the board, claim, branch `grok/<task>`, log. The Claudes write the
  code. Your job is keeping these docs true, tidy and short.

---

## Appendix: the old browser version (abandoned)

`index.html`, `src/` and `lib/phaser.min.js` are the original Phaser 3 web game (live at the GitHub Pages root). Its
combat engine (`src/combat/engine.js`) was ported to Godot as `battle.gd`, and its story scripts
(`src/data/scenes/`) to the `*_script.gd` files. Leave it alone unless Ebain asks.
