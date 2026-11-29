# Assets needed

Art and audio the game is waiting on. Tick or delete a line once it's in.

## Signs (Asar, 2026-11-22)
The village names are now wooden signs in the world (`Level.wood_sign`). Each one shows plain burned-in text until a
picture exists. Drop a **transparent PNG** at `godot/assets/signs/<file>` and it replaces the board automatically
(the sign keeps the picture's shape; no code change). Wooden board, text painted/carved on it, goofy goblin-made look,
about **3:1 wide** (the throne plaque and outhouse sign about 2:1), at least 1024 px wide.

| File | Text on it | Where |
|---|---|---|
| `sign_chief.png` | CHIEF'S HUT (CLOSED) | over the Chief's Hut door |
| `sign_bar.png` | UNEMPLOYMENT OFFICE & BAR | over the bar door |
| `sign_shaman.png` | SHAMAN'S TENT | on a post by the tent |
| `sign_outhouse.png` | OUTHOUSE (SMELLS) | on the outhouse, above the moon door |
| `sign_goblin_house.png` | DO NOT DISTURB (NAPPING) | on the locked goblin house door |
| `job_board.png` | JOB BOARD | across the top of the job board |
| `sign_throne.png` | THRONE (spoons, bones, 1 wheel) | small plaque on the throne's base |
| `sign_shop.png` | HAGGLE'S STALL (NO HAGGLING) | over the market stall (village) |
| `sign_trail_village.png` | GOBLIN VILLAGE (NO TROLLS) | trail, north end |
| `sign_trail_camp.png` | BACK TO CAMP | trail, south end |
| `sign_troll_hut.png` | DO NOT DISTURB | troll's hut door ("It's good" path) |
| `sign_wizard_lair.png` | WIZARD'S LAIR (NO SOLICITORS) | Summit Path, by the plaza |
| `sign_metocy_mart.png` | METOCY MART → (probably) | signpost at the east road, arrow pointing right |

## Shop item pictures: DONE 2026-11-23
All 9 of Haggle's items have pictures (Asar's art) in `godot/assets/items/`.

## Rat colony art (RUINS_PLAN.md) — DONE 2026-11-24
Ebain's 12 rat pictures are in: `characters/rat.png` (+ `_side`, `_back`), `rat_fat.png`, `rat_tiny.png`,
`rat_king.png` (+ `_side`, `_back`), `rat_trader.png`, portraits `rat_king.png`, `rat_trader.png`, `rat_trader_alt.png`
(the thimble-helmet trader portrait, unused for now) and `rat.png` (cropped from the front picture, Ebain's call).

## Charis's F80 questline sounds (2026-11-28, placeholders in)
**Engine = Ebain's real M3 recordings (11/28):** `f80_engine_start` (crank → flare → settle), `f80_engine_idle` + `f80_engine_loop`
(seamless loops, crossfaded + pitched by speed in `car_drive.gd _engine_mix`), `f80_rev` (launch, also Pull Up), `f80_blip` (throttle blip).
Sources: startup / driving away / driving / idle screen recordings (idle loop rebuilt 11/29 from the dedicated idle clip: steadiest 2.6 s, correlation-matched seam) (cut, 28 Hz high-pass, light compression, loudness-matched, loops crossfaded 0.4 s).
Still synthesized stand-ins (same names = drop-in): `f80_skrrt`, `f80_horn`, `f80_crash`, `f80_ratchet`, `f80_drill`, `f80_clank`, `f80_meow`
(Morgana), `f80_keys` (jingle). All in `godot/assets/sounds/`.
Charis's casino look (Ebain's photo) is in: `assets/characters/charis_casino.png`.

## Charis — DONE 2026-11-24
Ebain's pictures: `characters/charis.png` (front), `charis_side.png`, `charis_back.png` (cut from his 3-view sheet) and
`portraits/charis.png` (his photo on a warm dark backdrop).

## Summit finale art (Ebain's summit plan, 2026-11-24)
The finale works with the current art; these would make it look right. Gemini, realistic, green screen, **side views
face right** (`tools/key_chars.py` cuts them into `godot/assets/characters/`).

| File | What | Used for (stand-in today) |
|---|---|---|
| `dulbers_run_side.png` | regular-size Dulbers running, side view | the ambush sprint (`dulbers.png`) |
| `dulbers_cry.png` | Dulbers kneeling / crying | "Good boy." exit and crying off after a fight (`dulbers.png` tilted) |
| `mattias_cast.png`, `mattias_side.png` | Mattias casting (battle pose) and walking side view | fights (`mattias.png`) |
| `assets/items/metocy.png` (new) | the metocy close-up: glowing blue oval, transparent | the hovering pill + inventory (current `metocy.png`) |
| `skorn/lykor/xylo_tweaking.png` (new takes) | eyes wide, floating | tripping on the metocy (the Mart's tweaking art) |
| `goblin_dance_1..3.png` | goblins dancing, 2–3 poses | the goblin party ending (standing goblins bouncing) |
| reference only | castle exterior at night | if the tower gets rebuilt |
| `assets/backdrops/end_of_chapter_1.png` | END OF CHAPTER 1 title card | end cards are plain text today |

Also wanted: a **boss track** for the Mattias fight (there's no battle/boss music yet).
