# BRAINSTORM.md — ideas inbox (Grok / Gemini / Antigravity → Claude)

Ebain brainstorms here with other AIs while Claude is at its limit. Claude reads this at the start of a session,
turns the picked ideas into real work, and moves them out. **Nothing here is canon until Ebain marks it ✅.**

## Paste this to the other AI first
> You're helping brainstorm for **Trio Adventures**, a goofy Baldur's Gate 3–style RPG. Read HANDOFF.md
> (characters, slang, story) before pitching. Rules: tone is dumb-funny BG3, realistic-looking art. Ebain's own lines are
> sacred and used word for word; your lines are drafts. Only use slang/terms that are in HANDOFF.md, or flag new ones as
> NEW. Characters: Skorn (dumb proud purple orc, burns everything), Lykor (vain blond elf, conditioner, mogging, Mattias's
> son), Xylo (red dragon lore nerd, Deloye Lore), Dulbers Frint (shapeshifting demon, Metocy Mart, "hey guys its your boy
> dulbers frint"), Metocin Mattias ("You had called?"), Dulbmeethus, Charis (F80 M3 + cat Morgana "Bahgoots"), the
> unemployed goblins, King Nibsworth III (rat king). Write in the formats below so Claude can use it directly.

## Formats
**TV episode** (2–3 min, ~30–45 lines, one face per talking shot):
`### Title` · premise (1–2 lines) · cast (who talks, who's a silent walk-on) · script as `Name: line` with *(action)* notes ·
stills needed (one per talking character/angle) · sound gags.

**Song:** title · who sings · genre/vibe + BPM guess · lyrics with [Verse]/[Chorus] tags · where it plays in the game.

**Quest / scene idea:** where · who · what happens · 2–4 player choices and what each leads to · any new item/flag.

## Gemini branches (code waiting for Claude to test + merge)
<!-- branch · what it does · files changed · unsure about -->
- **Merged 12/03 (gemini → live on `foundation`/`main`):**
  - `gemini/fix-village-stuck` · Fixes Lykor (and party) freezing in place after the Goblin Village ambush / `_wake_chief()` walk because `_route()` never cleared `meta("goal")` (`level.gd` overrides WASD whenever `leader.has_meta("goal")` is true). Added `_clear_goal(u)` cleanup at `_route()`, `_wake_chief()`, `_ambush()`, and `_to_throne()`. · Files: `godot/scripts/village.gd`.
  - `gemini/per-run-lost-pages` · Makes the 5 Lost Deloye Lore Pages per-run (`Game.flag("lostpage_<area>")`, reset on New Game) while still calling `Game.unlock("lostpage_<area>")` so the `Deloye Lore Specialist` achievement unlocks. Updated `_flush_tour()` in `village.gd`. · Files: `godot/scripts/lost_pages.gd`, `godot/scripts/village.gd`.
  - `gemini/unstuck-button` · Adds Esc → `Unstuck` (`_unstuck()` in `level.gd` + `_boolage_pause()`) clearing stuck goals/sitting/driving and returning the party cleanly to `checkpoint` / `party_start[0]` (preserving leader). · Files: `godot/scripts/level.gd`.
- **Status 11/30 (asar):** ✅ all merged + live: `tv-eps-3-4` (Goblin Tank on Ch 4), `slots-dulbmeethus`, `f80-voices` (47), `ruins-casino-voices` (109; voice index now 380 lines, all files present), `doc-hygiene` (kept Batch 2's intro-cutscene notes: not done yet). Voice Lines screen got **Charis** and **Rats** tabs (`script_scan.gd`). **No Gemini branches waiting.**
- **Waiting 11/30 (gemini → Claude to test, import & merge):**
  - `gemini/trees-and-jackpot` · Adds 6 CC0 realistic 3D tree `.glb` models (`oak_tree.glb`, `silver_birch.glb`, `olive_tree.glb`, `scots_pine.glb`, `norway_spruce.glb`, `dead_quiver_trunk.glb`) + `SOURCES.md` in `godot/assets/models/trees/` for Hills Terrain3D, and encodes Ebain's Dulbmeethus `"Y'all could hear me doe?"` clip (`tv_weather/real/dulb_hear_me_doe.wav`) as `godot/assets/sounds/dulbmeethus_jackpot.ogg` (`1.30 s`, `-1.0 dB` peak, 44.1 kHz stereo Vorbis) for the Cheddar Slots 100x bonus. · Files: `godot/assets/models/trees/*.glb`, `godot/assets/models/trees/SOURCES.md`, `godot/assets/sounds/dulbmeethus_jackpot.ogg`. · Notes: Run `godot --headless --path godot --import` before merging/pushing `main`; `casino_games.gd` was left untouched so it doesn't conflict with `gemini/slots-dulbmeethus`.
- **Waiting 11/30 (gemini → Claude to test, import & merge):**
  - `gemini/fight-club-voices` · Imports all **32** remaining `ruins_script.gd` voice lines (`31` Fight Club lines + `1` reworded Wheel Host line) via `tools/import_voices.py` (`fight_club_clones.zip`): Rat Announcer on `rat.wav`, Trio on `skorn`/`lykor`/`xylo`, and all 8 fighters on distinct voice/pitch combos (Possum `charis.wav +3.5st`, Hamster `cuban.wav +4.0st`, Mole Rat `rat_trader.wav`, Squirrel `rat_mouse.wav +4.0st`, Capybara `asmr_chud.wav`, Raccoon `dulbers.wav +1.5st`, Beaver `oleary.wav -2.5st`, Rat Big Back `deloye_trailer.wav -3.5st`). · Files: `godot/scripts/voice_index.gd` (`+32` entries, index `258`), `32` new `.ogg` files under `godot/assets/voices/{lykor,rat,skorn,xylo}/`. · Notes: Keep all `voice_index.gd` entries when merging with `gemini/f80-voices` + `gemini/ruins-casino-voices` and run `godot --headless --path godot --import`.
- **Status 11/29 (asar, Ebain's calls):** ✅ MERGED + live: `brainstorm-11-29`, `achievements-batch`, `assets-and-music` (fixes on merge: bubble/energy icons mapped in `level.gd ITEM_ICON_FILES`; song shown as "Lost In Chudmoor"; the 11/29 brainstorm achievements added too, "F80" folded into On some M3 shit). ❌ `casino-games` superseded (Asar's casino games went live 11/29 in their own `casino_games.gd`). ✅ Later the same night (asar, Ebain: "take over for gemini"): `f80-pc-crystal-fixes` and `ui-and-tv` merged too (Ebain's episode titles kept).
- **Waiting 11/29–11/30 (gemini → Claude to test, import & push `foundation:main`):**
  - `gemini/tv-more-channels` · Converts & wires 4 new Cave Cable TV episodes from Ebain's Downloads into `CaveTV.CHANNELS` (`godot/scripts/cave_tv.gd`) and `TV_EPISODES` (`godot/scripts/cave.gd`) with random channel numbers: Ch 14 **Rise of Dulbmeethus** (`63.39 MB`, `4:24`), Ch 29 **The Camp Days** (`51.68 MB`, `3:41`), Ch 42 **The Chud House Reckoning** (`82.99 MB`, `8:37`, full-frame letterboxed inside `960x540` to stay under GitHub's 90 MB limit), and Ch 88 **On Some Rashaad Shi** (`9.77 MB`, `1:08`, stitched clips `1..8` with blurred-background pillarbox filling `960x540`). *(Merge note: combine `CHANNELS` + `TV_EPISODES` alongside Ch 4 from `gemini/tv-eps-3-4`, run `godot --headless --path godot --import` for `.ogv.import`/`.uid` files, and test playback.)*
  - `gemini/tv-eps-6-7` · Assembles & wires Ep 6 (**Ch 19 · Deloye Lore: The Movie**, `tv_deloye_movie.ogv`, `22.11 MB`, `85.9s`, custom `deloye_trailer` voice clone + Palatino serif gold-bloom cards + seamless xfade loops + Dulbmeethus SFX lip-sync + dead-silent cut to unmuted Xylo) and Ep 7 (**Ch 99 · Diddy Chud Sleep Sounds**, `tv_sleep_sounds.ogv`, `24.65 MB`, `91.1s`, custom `asmr_chud` voice clone + seamless forward xfade loops + mountain rain/campfire/muffled snoring) into `CaveTV.CHANNELS` (`godot/scripts/cave_tv.gd`) and `TV_EPISODES` (`godot/scripts/cave.gd`). *(Merge alongside `gemini/tv-eps-3-4` & `gemini/tv-more-channels`, run `godot --headless --path godot --import` for `.ogv.import`/`.uid` files, and live-test in Cave Cable TV.)*
  - `gemini/f80-voices` (`8c37b42`) · Imports all **47** Charis F80 questline voice clones (`out_charis`, incl. the 6 `charis_redo` takes + `f80.gd:106` `"Bro. Get my keys back from that cat."`) into `godot/assets/voices/` and `godot/scripts/voice_index.gd`. (`f80_script.gd:67` `"On some type shit"` stays `"voice": "none"`.) · Files: `godot/scripts/voice_index.gd`, 47 new `.ogg` files under `godot/assets/voices/{charis,dulbers,lykor,narrator,skorn,xylo}/`.
  - `gemini/ruins-casino-voices` (`9be47e7`) · Imports all **109** Old Ruins, Rat Cave & Rat Hawk Casino voice clones (`out_ruins_cave`: 3 Charis, 18 Lykor, 20 rat, 17 Rat King, 3 Scrounge, 2 rats, 21 Skorn, 25 Xylo) into `godot/assets/voices/` and `godot/scripts/voice_index.gd`. · Files: `godot/scripts/voice_index.gd`, 107 new + 2 replaced `.ogg` files under `godot/assets/voices/`.
  - **Claude merge / release notes before pushing `foundation:main`:**
    1. Merge `origin/gemini/f80-voices` and `origin/gemini/ruins-casino-voices` into `foundation` (both branched from `8d06f4e` and modify `godot/scripts/voice_index.gd`, `BRAINSTORM.md`, and `COLLAB.md` — keep **all** entries from both branches in `voice_index.gd`, `154` new + `2` replaced lines, or re-run `tools/import_voices.py`).
    2. Run `godot --headless --path godot --import` so Godot generates `.import` files for the `156` imported `.ogg` voice assets, run tests, commit the `.import` files, then push `foundation` and `foundation:main` (which triggers `windows-build.yml` + `explorer-bot.yml`).
    3. **Local untracked TV episode:** `godot/assets/video/tv_mog_condish.ogv` (`10.71 MB`, Ep 3 `"Mog-Condish™ by Lykor"`, `31.9s`) is sitting untracked in Ebain's local workspace (preview at `Downloads\trio_tts\tv_episodes_final\tv_mog_condish_preview.mp4`). Wait for Ebain's preview approval, then wire `"res://assets/video/tv_mog_condish.ogv"` into `cave.gd` `TV_EPISODES`, run `godot --headless --path godot --import`, and commit.
    4. **Remaining unvoiced lines (not in those 2 branches):** `31` Fight Club lines in `ruins_script.gd` (no TTS WAVs yet), Skorn's `"That's insane"` (`Downloads\trio_tts\skorn_insane.bat`, unrun), `12` Mattias lines in `Downloads\trio_tts\out_ctts` (need `-3 st` FX + `librosa`), `24` Xylo `# DRAFT` lines in `out_xylo`, `11` Dulbers/goblin lines in `out`, plus `# DRAFT` lines in `deloye_script.gd` / `summit_script.gd` / `village_rooms_script.gd`.
  - `gemini/slots-dulbmeethus` · Keyed Ebain's new Dulbmeethus `100x` jackpot portrait into `godot/assets/items/dulbmeethus_slot.png` and wired the 3 Cheddar Slots paytable icons (`100x` Dulbmeethus, `10x` `metocy.png`, `5x` `midtocy.png`) in `godot/scripts/casino_games.gd` (keeps 6-row table; fallback if unimported). · Files: `godot/assets/items/dulbmeethus_slot.png`, `godot/scripts/casino_games.gd`. (Needs `godot --headless --path godot --import` before `main`.)
- `gemini/brainstorm-11-29` · docs-only brainstorm batch (11/29): item renames + 12 art mappings + 4 S-rank trinkets, Achievements UI overhaul + renames + 6 new achievements, Cave Cable TV Interdimensional Cable controls + static/cutscene video ideas, Map UI overhaul + Chudmoor worldbuilding + Camp opening line fix + Casino music swap (no cave SFX/drips in casino, smooth saxophone jazz on entry), serious timed Caelid→Chudmoor intro script matched to Ebain's Flow Studio clips, F80/boss/casino jazz song drafts · `BRAINSTORM.md` · none (docs only)
- **`gemini/achievements-batch`** · Ebain's 11/28 achievement batch: renames `slopbowl` → **Big Back** and `tactical_retreat` → **pussy** (IDs kept so `tools/test_achievements.gd` stays green); adds 11 achievements (**Get Dug In** [hidden], **Puff Puff Pass** [hidden], **Deloye Lore Initiate**, **Deloye Lore Scholar**, **Overdressed**, **Rat Hawk Addict**, **Broke ahh jit**, **Couch Chud**, **Fentocy** [hidden], **Bahgoots** [hidden], **On some M3 shit** [hidden]). Hooks wired for 9 of 11; **Broke ahh jit** (`manual`, Casino step 3) and **Couch Chud** (`manual`, Casino step 7) stay `manual` for Asar/Claude to call when those steps land. · Files: `godot/scripts/achievements.gd`, `trail.gd`, `deloye_library.gd`, `book_ui.gd`, `bestiary.gd`, `inventory_ui.gd`, `cave.gd`, `mart.gd`, `HANDOFF.md`, `COLLAB.md`, `BRAINSTORM.md` · Notes for Claude: (1) couldn't run Godot locally — run `tools/test_achievements.tscn`, `tools/test_aaa.tscn`, and `MART_TOUR=charis` (check `Pet Morgana` at `HOUSE + (0.5, 0, -2.3)` doesn't collide with `charis_cat.glb` bounds); (2) `Overdressed` checks `Game.slots_of(to).size() >= Game.GEAR_SLOTS.size()` inside `inventory_ui.gd` because `game.gd` is off limits to Gemini; (3) `Deloye Lore Scholar` uses `Engine.get_main_loop()` to look up `Game` so `bestiary.gd` stays autoload-safe.
- `gemini/assets-and-music` · Converts & wires 3 songs (`lost_in_chudmore.ogg` F80-exclusive in `library_ui.gd`, `on_some_gambling_shi.ogg` Rat Hawk Casino music + mutes `amb_cave` inside casino/arena, `fight_night.ogg` Fight Club Arena + `BattleMusic.BOSS` for `fc_round1..3`/`fc_final`; existing `skorn_song.ogg` verified identical to `Skorn song.wav` and kept F80-exclusive) and keys all 12 item icons from Ebain's Downloads folder into `godot/assets/items/*.png` (`bottlecap_crown`, `bottlecap_mail`, `bubble_wrap`, `cave_cheese`, `championship_belt`, `corncob_scepter`, `energy_drink`, `joint`, `lucky_crumb`, `mouthwash`, `thimble_helm`, `toothpick_spear`). Skipped the 2 intro `.mp4` clips per Ebain until Narrator TTS is done. · `godot/assets/music/*.ogg`, `godot/assets/items/*.png`, `godot/scripts/library_ui.gd`, `godot/scripts/battle_music.gd`, `godot/scripts/cave.gd` · Unsure about: Claude still needs to wire any new item icons/renames in `combat/combat_data.gd` (hot spot), add loop offsets if desired on the 3 `.ogg.import` files, and live-check `cave.gd` music fade levels (`-8`/`-9` dB) in Windows build.
- `gemini/f80-pc-crystal-fixes` · Fixes Charis's PC camera (moves inside chair to monitor, stops world-cam scroll zoom, replaces "Feels Like We Only Go Backwards" with "Mind Mischief", loads real images from `godot/assets/images/f80_pics/`), lets Charis's shelf open after first warning / `f80Done` & routes Charis around the table so he doesn't snag, makes Lykor's F80 bubble and the 3-part fix cutscene trigger once, allows walking back to Goblin Village from Mart before beating Mart, hardens `CarDrive` scene-transition cleanup/spawning, and makes Shaman Wuzzle's Crystal Ball cycle fortunes even when Skorn is away. · `godot/scripts/charis_inspect.gd`, `godot/scripts/f80.gd`, `godot/scripts/mart.gd`, `godot/scripts/car_drive.gd`, `godot/scripts/village_rooms_script.gd`, `godot/scripts/village_buildings.gd`, `godot/assets/images/f80_pics/README.txt` · Unsure about: live GUI visual check of PC camera distance (`0.92`) & reproducing the live Mart/Ruins F80 exit crash with graphics/audio on Windows (sandbox only tests headless).
- `gemini/ui-and-tv` · Implements Cave Cable TV Interdimensional Cable overhaul (`CaveTV`: airs `tv_weather.ogv`, `tv_cooking.ogv`, `tv_father.ogv`, live-clock seeking, A/D/Left/Right surf + static snow shader burst, R restart, C CRT toggle, F fullscreen toggle, G channel guide, M mute, H HUD toggle, unlocks `couch_chud` when all channels tuned), Achievements UI 2-column card overhaul (`AchievementsUI`: progress bar, All/Unlocked/Locked filter tabs, live progress tags, `???` sorted to bottom), and Map UI Chudmoor polish (`WORLD MAP — CHUDMOOR`, cartography grid + compass `N`, themed legend/title colors). · `godot/scripts/cave_tv.gd` (new), `godot/scripts/achievements_ui.gd` (new), `godot/scripts/cave.gd`, `godot/scripts/title.gd`, `godot/scripts/map_ui.gd` · Unsure about: live GUI testing of video channel playback/CRT shader & AchievementsUI scrolling; `couch_chud` waits on `gemini/achievements-batch` merge into `Achievements.LIST`.

## Ideas (newest first)
<!-- Mark ✅ = Ebain approved, ❌ = cut, ? = maybe. Ebain's own wording: put "# Ebain" after the line. -->

### Cave Cable TV — status (from HANDOFF lineup)
- **Live (`cave.gd`):** 1 Cookin' in de Bih (`tv_cooking.ogv`) · 2 You ARE the Father (`tv_father.ogv`) · Ch 67 Dulbmeethus Weather (`tv_weather.ogv`)
- **Built / in pipeline (do not re-pitch):**
  - 3 **Mog-Condish™ by Lykor:** `.ogv` stitched locally (`godot/assets/video/tv_mog_condish.ogv`, `31.9s`), waiting on Ebain's preview approval (`tv_mog_condish_preview.mp4`) before wiring into `TV_EPISODES`.
  - 4 **Goblin Tank:** `40/40` TTS WAVs done, Wan2GP queue zip built (`Downloads\trio_tts\tv_goblin_tank\wangp\tv_goblin_tank_queue.zip`, `35` InfiniteTalk clips + Kevin glow I2V shot), pending render + assembly.
- **Still to make:** 5 Dulbers Home Shopping Network · 6 Deloye Lore: The Movie trailer · 7 Diddy Chud Sleep Sounds

### 2026-11-29 Batch 4 (Ebain — Rat Hawk Casino Polish, Cave Cable TV Remote, Camera/Puzzle/UI)

#### Rat Hawk Casino — Polish, Fixes & Reworks
- ✅ **King Nibsworth III First-Visit Camera (`cave.gd`):** Fix the chandelier blocking the camera angle during the opening conversation at `KING_MEET`. *(Claude note: verify clear sightline with `CASINO_VIEW=1 CASINO_LOOK=...`.)*
- ✅ **Cashier Inside 3D Cage (`cave.gd`):** Swap the WanGP Cage's auto-collider for a custom counter collider, place the Cashier behind the bars inside the cage, and keep the `E` cash-out interactable accessible from the front window.
- ✅ **Cheddar Slots Paytable Icons:** *(wired on `gemini/slots-dulbmeethus`)*
  - **100x:** New **Dulbmeethus** face icon (`godot/assets/items/dulbmeethus_slot.png`, keyed from grey studio backdrop).
  - **10x:** Existing **Metocy** icon (`assets/items/metocy.png`).
  - **5x:** Existing **Midtocy** icon (`assets/items/midtocy.png`).
- ✅ **Rat Race Fixes:**
  - Seamlessly auto-reset the track and racers right after a race finishes.
  - Clicking **Clear** resets the bet to **0 chips** (instead of 1).
- ✅ **Fight Club Rework (Announcer Options):**
  - **Spectate & Bet:** Watch NPC bracket fights play out and bet chips on the winners.
  - **1v1 Solo Signup:** Pick **one** character (Skorn, Lykor, or Xylo) instead of the full trio; all bracket matches are 1v1.
  - **Even Bracket:** When signing up, your chosen fighter replaces the opossum (the opossum stays in the bracket when spectating/betting).
- ✅ **Dynamic Betting + All-In (All Casino Games):** Scale bet button amounts as your chip count grows, and add an **All-In** button across every casino game (Rat Race, Fight Club, tables, Cheese Wheel).
- ✅ **Cave Cable TV Overhaul (`cave.gd` / `cave_tv.gd` / `TV_EPISODES`):**
  - **Fix TV Guide Layout:** Keep the on-screen TV guide completely inside viewport bounds so every channel and title is cleanly readable (no cut-off text).
  - **TV Remote UI & Playback Controls:** Style the TV overlay controls like a physical **TV remote** with **Pause/Play**, **Rewind / Scrub Slider** (timeline bar per video), **Slow-Mo**, and **Fast-Forward** buttons.
  - **Random Channel Numbers:** Assign randomized cable channel numbers to all videos (e.g., Ch. 67, Ch. 14, Ch. 88, Ch. 103) instead of sequential 1, 2, 3 so flipping feels like real channel surfing.
  - *(Claude note: `VideoStreamPlayer.stream.get_length()` returns `0` for Ogg Theora `.ogv`, so store per-episode durations in `TV_EPISODES` for the scrub slider and verify `stream_position` seeking on `.ogv` in Godot 4.7.2.)*

#### Bugs, Camera, Puzzle & UI
- ✅ **Metocy Mart Arrival Dialogue Replay Bug (`mart.gd`):** Stop the arrival banter (Xylo: *"I can feel it, the metocy is near"* / Skorn: *"You feel a store?"*) from replaying when returning to the Metocy Mart street. *(Claude note: store the gate flag in `Game.flags`, not a scene-only var, so it survives saves/reloads.)*
- ✅ **Full 360° Camera + Interior Walls:** Unlock full 360° camera rotation at all times everywhere. Replace low-cut south walls in interiors with full walls + camera-line wall hiding/fade (`Geometry2D.segment_intersects_segment`, matching `deloye_library.gd _hide_walls()`). *(Claude note: keep edge zoom-shrinking in big round rooms like Mattias's hall so the camera doesn't clip outside walls.)*
- ✅ **Three Seals Rock Puzzle Upgrade (`cave.gd`):** Keep the exact same 7-push grid, mechanics, hints, solver, and skip option, but polish it up:
  - **Spacing:** Give the crack in the wall and the reset rope more breathing room from the puzzle so nothing crowds or blocks each other.
  - **Inactive Party Positioning (`_followers_wait`):** Park the two non-active characters neatly in a corner out of the way so they never block each other, the boulders, or interactables when switching characters (`party_talk: true` so they never steal `E`).
  - **Audio & Visual Juice:** Add boulder-sliding stone rumble, impact thuds, glowing rune chimes, dust/spark particles, smooth slide feel, and nicer lighting. *(Claude note: for `CPUParticles3D` billboards, size the `QuadMesh` directly rather than `scale_amount`.)*
- ✅ **Quest UI Overhaul:** Redesign the Quests tab (`Tab` → Quests / `J`) for readability, spacing, and visual polish, themed with `UITheme` (including Parchment). *(Claude note: use `MOUSE_FILTER_PASS` on scroll rows, `UITheme.hover_moved(ev)` in `gui_input` instead of `mouse_entered`, and resettle panel height like `scrapbook_ui._resettle` so scrolling never jams.)*
- ✅ **Dev Mode (`Alt+F1`):** Add a **Give Gold** cheat button.

#### Optional Bonus Tweaks (mark ✅ or ❌)
- `?` **Dev Mode — Give Chips Button (`Alt+F1`):** Add a companion **Give Chips** button right next to **Give Gold** so testing scaled bets and All-In at Rat Hawk Casino takes one click.
- `?` **Cheddar Slots 100x Jackpot Juice:** When you hit triple Dulbmeethus (100x), play a quick purple-blue lightning flash and his *"Y'all could hear me doe?"* audio clip.

### 2026-11-29 Consolidated Batch (Deduplicated)
- **Caelid → Chudmoor Intro (Flow Studio 8s + 17s clips, serious tone, Narrator clone — DRAFT):**
  - *Media ready:* Clip A (`8s`, Caelid lava → forest) + Clip B (`17s`, scenery → trio walking ~8s → campfire ~15s). Stitch/sync with Narrator voiceover in `.ogv`, skippable with `E`, rewatchable on Boolage TV.
  - `0:00–0:04` (lava): *"Long ago, this land was called Caelid. A scorched, untamed realm of ash and fire."*
  - `0:04–0:08` (forest): *"Then, slowly, civilization took root... and spread into the wilds."*
  - `0:08–0:15` (trio walking): *"Caelid was gone. In its place rose a new realm... Chudmoor. Three travelers set out in search of one thing."*
  - `0:15–0:17` (campfire): *"The metocy."*
  - ✅ **Camp opening narrator line:** Update from `"Caelid. Night. ..."` to `"Chudmoor. Night. ..."` *(DRAFT: `"Chudmoor. Night. Everything is cold."` — check existing Narrator takes / clone cleanly).*
- **Music — Locked Titles, Pending Renames & Still Wanted:**
  - ✅ **F80 car stereo pending renames (`library_ui.gd`):** **`OD`** *(currently titled `OD Off That Metocy`)* and **`Dead on the Floor`** *(currently titled `Skorn's Song`)*. **`Lost In Chudmoor`** is already live.
  - ✅ **Rat Hawk Casino + Arena (live in `library_ui.gd`):** **`On Some Gambling Shi`** (Rat Hawk Casino, cave/drip ambience muted inside) and **`Fight Night`** (Fight Club Arena + `BattleMusic.BOSS` for `fc_round1..3`/`fc_final`).
  - **Still wanted in Flow Music:** Dulbers boss theme (+ ambush/revenge), King Nibsworth III boss theme, extra F80 tracks (e.g., Lykor *Innerspeaker*-style psych track, Rat Hawk *Views*-style track), 100% completion song, Camp, Mart (+ warped trip).
- **Charis's PC assets reminder:** Upload F80 M3 photos into `godot/assets/images/f80_pics/` (`.png`/`.jpg`/`.webp`) and `"Mind Mischief"` audio into `godot/assets/music/charis_pc/`.
- **Combat Direction (locked):** Keep Chapter 1 combat as-is; don't switch to real-time or shorten fights so much that combat items become useless.
- **`?` Unpicked pitches (mark ✅ or ❌):**
  - **Google Flow Studio clips:** CRT static bursts for TV channel surfing, Rat Hawk Casino mood loops, glowing item previews (metocy/midtocy/Neuralink/F80), short Faded/area transitions.
  - **Achievements:** *Don't Open That Mud* (Charis's PC Homework folder), *My Bad.* (Wheel Rat blackout), *Dis Shi Was Ahh* (inspect OG Metocy), *I Got Da Plug On The Way* (tell Deloye "Bad."), *Digging In Me, Folk* (Bridge Troll "It's good"), *Certified Crashout* (S-rank a boss), *Back From The Dead* (Nat 20 death save).
  - **4 S-Rank Boss Trinkets art still to make (`D.S_RANK_LOOT`, names live):** *Dulbers' "Employee of the Month" Lanyard*, *Giant's Half-Eaten Chipotle Burrito*, *King Nibsworth's Solid Gold VIP Chip*, *Dulbers' Snapped Demon Horn*.

#### Song Drafts (for Google Flow Music — unmade)

##### Neon & Sakhir (F80 Car Stereo)
- **Title:** Neon & Sakhir *(DRAFT)* · **Who sings:** Smooth male R&B / late-night cruiser vocal *(DRAFT)* · **Vibe:** ~96 BPM late-night synth-funk / trap-soul cruise
- **Lyrics:**
  ```text
  [Verse] (DRAFT)
  Sakhir Orange glowing in the dark lane
  Got the roof back, zero stress, no pain
  Metocy on my mind, we don't move slow
  Every light hit green everywhere we go

  [Chorus] (DRAFT)
  Pull up, let the engine hum low
  F80 rolling through the night on a solo
  No cap, we already know
  Whole squad riding whenever we go
  ```
- **Where it plays:** F80 car stereo (`"car": true` in `LibraryUI.SONGS`).

##### House of No Refunds (Dulbers Frint Boss Theme)
- **Title:** House of No Refunds *(DRAFT)* · **Who sings:** Dark operatic / demonic choir chant *(DRAFT)* · **Vibe:** ~138 BPM distorted dark-synth / industrial metal (Phase 2 faster/heavier)
- **Lyrics:**
  ```text
  [Verse] (DRAFT)
  Hey guys, it's your boy, step inside
  Price tag high and there's nowhere to hide
  Fake blue pill with a demon grin
  Once you take it, let the trip begin

  [Chorus] (DRAFT)
  No refunds, no way out
  Hear the shapeshifter scream and shout
  Mart's shut down, lights go red
  Pay the price or you're already dead
  ```
- **Where it plays:** Mart Dulbers / Summit Dulbers boss fight (`BattleMusic.BOSS`).

##### Crown of Cheddar (King Nibsworth III Boss Theme)
- **Title:** Crown of Cheddar *(DRAFT)* · **Who sings:** Rowdy casino hype vocals *(DRAFT)* · **Vibe:** ~132 BPM heavy brassy boom-bap / ragtime-metal (Phase 2 intensifies)
- **Lyrics:**
  ```text
  [Verse] (DRAFT)
  Thimble on the head, gold chain heavy on the chest
  King Nibsworth the Third putting fools to the test
  Chips on the table, better watch your step
  Rat Hawk running wild, ain't no time for prep

  [Chorus] (DRAFT)
  All hail the King in the underground hall
  Roll the dice now or take the fall
  Cheddar and brass when the big rats brawl
  King Nibsworth taking it all
  ```
- **Where it plays:** Rat Colony / King Nibsworth III boss fight (`BattleMusic.BOSS`, with Phase 2 for HYPED last stand).

### 2026-11-29 Batch 2 (Ebain + Gemini — Flow Studio Videos & Songs)

#### New Game Intro Cutscene — *From Caelid to Chudmoor* (Serious Tone, Timed to Flow Studio Clips)
- ✅ **Media ready:** Ebain generated two Google Flow Studio videos:
  - **Clip A (8s):** Caelid lava for ~4s, then transitions into the forest.
  - **Clip B (17s):** ~7s of scenery, trio walking around 8s, then campfire around 15s and cuts out ~1–2s later.
  - *(Claude: stitch/trim/sync with Narrator voiceover in `.ogv`, skippable with E, also rewatchable on Boolage TV.)*
- ✅ **Tone:** Serious, dramatic narration (no "stupid new realm" or "three idiots").
- **Polished Narrator Script (DRAFT — Narrator clone; respell `Caelid` = "Kay-lid", `Chudmoor` = "Chud-more", `metocy` = "may toe see"):**
  - *0:00–0:04 (Clip A — Caelid lava):*
    - Narrator (DRAFT): Long ago, this land was called Caelid.
    - Narrator (DRAFT): A scorched, untamed realm of ash and fire.
  - *0:04–0:08 (Clip A — entering the forest):*
    - Narrator (DRAFT): Then, slowly, civilization took root... and spread into the wilds.
  - *0:08–0:15 (Clip B — trio walking):*
    - Narrator (DRAFT): Caelid was gone. In its place rose a new realm... Chudmoor.
    - Narrator (DRAFT): Three travelers set out in search of one thing.
  - *0:15–0:17 (Clip B — campfire fade):*
    - Narrator (DRAFT): The metocy.

#### Google Flow Studio Video Ideas (Beyond TV Static)
- ✅ **Workflow:** Ebain likes Google Flow Studio for quick non-lip-sync / atmospheric clips.
- `?` **Ideas to pick/cut:**
  - **CRT static / channel-flip bursts** for Cave Cable TV channel surfing.
  - **Rat Hawk Casino big-screen / background loops** (e.g., fake slot/wheel/race hype reels or VIP lounge mood loops).
  - **Enchanted / cursed item or landmark previews** (e.g., glowing metocy / midtocy / Neuralink / F80 rev teaser).
  - **Status / event cutscenes** (e.g., short Faded/tripping haze or chapter/area transitions).

#### Songs to Make in Google Flow Music (F80, Bosses & Rat Hawk Jazz)
- ✅ **F80 Car Stereo (more `"car": true` songs for `LibraryUI.SONGS` + `unlock_car_songs()`):**
  - More cruising/hype tracks to join *OD Off That Metocy* and *Skorn's Song* (DRAFT titles until Ebain names them).
- ✅ **Missing Boss Themes (`BattleMusic.BOSS`):**
  - **Dulbers Frint** boss theme (plus an optional revenge/ambush variant).
  - **King Nibsworth III** boss theme (Rat Hawk Casino / Rat Colony).
- ✅ **Rat Hawk Casino — Smooth Jazz Loop:**
  - Smooth, pleasant late-night / lounge jazz track for the Rat Hawk Casino floor or VIP/bar vibe (plus `_full.ogg` for the Library if desired).

### 2026-11-29 Batch 1 (Ebain + Gemini)

#### Items — Renames, Icons & S-Rank Boss Trinkets
- ✅ **Item renames (`combat_data.gd`):** *(done 11/29)*
  - `bubble_wrap` → **Dulbers' Bootleg Forcefield** (soaks 30 dmg; bubble wrap with "$29.99 NO REFUNDS" sticker)
  - `energy_drink` → **Rhino Pill** (+50 meter)
  - `mouthwash` → **Gas Station Listerine** (cures Cooked/Poisoned + 10 HP)
  - `cave_cheese` → **Rat Hawk Buffet Floor Cheese** (permanent boost)
  - `toothpick_spear` → **Cocktail Olive Sword** (frilly cocktail toothpick with olive)
  - **Half-Eaten Casino Cracker** (`lucky_crumb`)
  - **King Nibsworth's Pimp Cane** (`corncob_scepter`)
  - **Rat Hawk Fight Club Championship Belt** (`championship_belt`)
- ✅ **12 item images generated by Ebain** (flat light-grey backdrop, ready for `tools/key_grey.py` → `godot/assets/items/<id>.png`; Ebain will hand over the folder next session): `bubble_wrap`, `energy_drink`, `mouthwash`, `cave_cheese`, `toothpick_spear`, `lucky_crumb`, `corncob_scepter`, `championship_belt`, `thimble_helm`, `bottlecap_mail`, `bottlecap_crown`, `joint`. *(Note: `bottlecap_mail` has small enclosed grey gaps between caps to key cleanly.)*
- ✅ **4 S-Rank Boss Trinkets (`D.S_RANK_LOOT`, names + art concepts):** *(names done 11/29 on the existing trinkets; art still to make)*
  - Mart Dulbers → **Dulbers' "Employee of the Month" Lanyard**
  - Diddy Chud Giant → **Giant's Half-Eaten Chipotle Burrito**
  - Rat Colony (King Nibsworth III) → **King Nibsworth's Solid Gold VIP Chip**
  - Summit Dulbers (Ambush) → **Dulbers' Snapped Demon Horn**

#### Achievements — UI Overhaul, Renames & New Entries
- ✅ **Achievements UI Overhaul:** *(done 11/29)* Replace the long flat `MenuUI` list with a dedicated `UITheme`-styled `AchievementsUI` screen: compact 2-column card grid inside a fixed-height `ScrollContainer` (`MOUSE_FILTER_PASS` on cards), `Unlocked X / N` progress bar, **All · Unlocked · Locked** filter tabs, live progress on `count:`/`all:` cards (e.g. `2/3 Bowls`), hidden `???` achievements sorted to the bottom.
- ✅ **Existing `# DRAFT` renames (`achievements.gd`):** *(done 11/29)*
  - `first_fire` → **Map? What Map?**
  - `chug_king` → **Beezy Champion**
  - `bar_tab` → **Tab Settled**
  - `diddy_slap` → **The Slap Heard Round Chudmoor**
- ✅ **New achievements (`achievements.gd`):** *(done 11/29: in the game; "F80" → On some M3 shit per Ebain)*
  - **F80** — Finish Charis's F80 questline (`flag:f80Done`)
  - **Charis Third Party** — Use Pull Up in a fight (`manual`)
  - **Just Booling** — Enter Boolage Mode (`manual`)
  - **On Some Fight Club Shi** — Win the Rat Hawk Fight Club (`flag:fightClubDone`)
  - **Channel Surfing** — Manually switch the channel on Cave Cable TV (`manual`)
  - **Puff Puff Pass** *(hidden)* — Smoke with Deloye in the secret library (`manual`)
- `?` **Unpicked achievement pitches (ask Ebain if wanted later):** Don't Open That Mud (Charis's PC Homework folder), My Bad. (Wheel Rat blackout), Dis Shi Was Ahh (inspect OG Metocy), I Got Da Plug On The Way (tell Deloye "Bad."), Digging In Me, Folk (Bridge Troll "It's good"), Certified Crashout (S-rank a boss), Back From The Dead (Nat 20 death save).

#### Cave Cable TV — Interdimensional Cable Overhaul
- ✅ **Seamless channel surfing:** *(done 11/29, cave_tv.gd)* Flip channels manually (A/D or ←/→) with a brief static burst; drops into live-airing episodes without auto-skipping unless the player flips manually.
- ✅ **Configurable & clear controls:** On-screen controls overlay (channel up/down, restart episode from start, volume/mute, fullscreen toggle, exit) plus configurable options (CRT filter toggle, channel guide).

#### Map UI Overhaul & Chudmoor Worldbuilding
- ✅ **Prettier Map UI (`map_ui.gd` + `minimap.gd`):** Visual polish pass on both the big map and minimap (nicer fantasy/parchment styling, clearer landmark icons & legend, cleaner fast-travel highlights and tab switcher).
- ✅ **Chudmoor worldbuilding (minimal effort, zero new voice takes):** *(done 11/29)*
  - World Map tab header → `WORLD MAP — CHUDMOOR`
  - New Game Chapter 1 card subtitle mentioning Chudmoor
  - 3–4 loading screen tips (`game.gd`) referencing Chudmoor / Caelid
  - Wooden welcome sign on the Trail (`WELCOME TO CHUDMOOR — MIND THE TROLL`)

#### New Game Intro Cutscene — *From Caelid to Chudmoor* (Spoiler-Free)
- ✅ **Format:** ~18–20s 3-shot Gemini video (`VideoCutscene.play()` before Camp on New Game, skippable with E, also rewatchable on Boolage TV) with cloned Narrator voiceover. Kept spoiler-free so village/Mart/casino/giant gags stay surprises.
- **Script (DRAFT — Narrator clone; respell `Caelid` = "Kay-lid", `Chudmoor` = "Chud-more", `metocy` = "may toe see"):**
  - *Shot 1 (Ancient Caelid wasteland, 5–7s):*
    - Narrator (DRAFT): Long ago, this land was called Caelid.
    - Narrator (DRAFT): A cursed, lawless wasteland. No roads. No roofs. Just rot, lava, and vibes.
  - *Shot 2 (Sweeping Chudmoor aerial, 5–7s):*
    - Narrator (DRAFT): Then, somehow, civilization took over. Caelid was gone.
    - Narrator (DRAFT): In its place stood a proud, deeply stupid new realm... Chudmoor.
  - *Shot 3 (The trio from behind walking into the woods at dusk, 5–7s → fades to Camp night):*
    - Narrator (DRAFT): And somewhere out there lies the one thing worth walking for.
    - Narrator (DRAFT): The metocy.

#### Combat Direction
- ✅ **Keep Chapter 1 combat as-is:** No overhaul to real-time/Overwatch-style, and don't shorten fights in a way that makes combat items useless.
### Claude handoff specs (11/29, from Ebain)
- **F80 `"Pull Up"` (`combat/battle.gd`, `combat/battle_view.gd` — hot spot, for Claude) ✅ *(done 11/29)*:** Make the F80 actually ram through walls and destroy whatever comes in its path (walls, cover/barriers, props, regular enemies/obstacles on impact) instead of ghosting cleanly through `mid` with a flash.
- **Rat Casino (`cave.gd` — steps 3, 4, 6) ✅:** Overhaul Rat Race visuals + make it a real playable race/betting minigame; make all casino table/slot/wheel games playable with chips; make the Fighting Arena replayable/wagerable beyond the one-time Fight Club bracket (verify exact rules with Ebain).
- **Charis's PC assets reminder:** Upload F80 M3 photos into `godot/assets/images/f80_pics/` (`.png`/`.jpg`/`.webp`) and `"Mind Mischief"` audio into `godot/assets/music/charis_pc/`.

### Cave Cable TV — still to make (from HANDOFF lineup)
- ✅ Wired on `gemini/tv-eps-3-4` (waiting for Claude `--import` + merge): 4 Goblin Tank (`tv_goblin_tank.ogv`, `228.6s`, w/ Shark Tank OST/offer chimes + 3 Mog-Condish™ by Lykor baked in as the commercial break)
- **Still to make:** 5 Dulbers Home Shopping Network · 6 Deloye Lore: The Movie trailer · 7 Diddy Chud Sleep Sounds
- ✅ Wired on Gemini branches (waiting for Claude `--import` + merge): `3 Mog-Condish™ by Lykor` (inside `4 Goblin Tank` on `gemini/tv-eps-3-4`) · `6 Deloye Lore: The Movie` & `7 Diddy Chud Sleep Sounds` (on `gemini/tv-eps-6-7`)
- **Still to make:** 5 Dulbers Home Shopping Network
