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
- **Status 11/29 (asar, Ebain's calls):** ✅ MERGED + live: `brainstorm-11-29`, `achievements-batch`, `assets-and-music`, `f80-pc-crystal-fixes`, `ui-and-tv`. ❌ `casino-games` superseded (Asar's `casino_games.gd` went live 11/29).
- **Waiting (gemini → Claude to test, import & push `foundation:main`):**
  - `gemini/f80-voices` (`8c37b42`) · Imports all **47** Charis F80 questline voice clones (`out_charis`, incl. the 6 `charis_redo` takes + `f80.gd:106` `"Bro. Get my keys back from that cat."`) into `godot/assets/voices/` and `godot/scripts/voice_index.gd`. (`f80_script.gd:67` `"On some type shit"` stays `"voice": "none"`.) · Files: `godot/scripts/voice_index.gd`, 47 new `.ogg` files under `godot/assets/voices/{charis,dulbers,lykor,narrator,skorn,xylo}/`.
  - `gemini/ruins-casino-voices` (`9be47e7`) · Imports all **109** Old Ruins, Rat Cave & Rat Hawk Casino voice clones (`out_ruins_cave`: 3 Charis, 18 Lykor, 20 rat, 17 Rat King, 3 Scrounge, 2 rats, 21 Skorn, 25 Xylo) into `godot/assets/voices/` and `godot/scripts/voice_index.gd`. · Files: `godot/scripts/voice_index.gd`, 107 new + 2 replaced `.ogg` files under `godot/assets/voices/`.
  - `gemini/slots-dulbmeethus` (`73f7f52`) · Keyed Ebain's Dulbmeethus `100x` jackpot portrait into `godot/assets/items/dulbmeethus_slot.png` and wired the 3 Cheddar Slots paytable icons (`100x` Dulbmeethus, `10x` `metocy.png`, `5x` `midtocy.png`) in `godot/scripts/casino_games.gd` (keeps 6-row table; procedural fallback if unimported). · Files: `godot/assets/items/dulbmeethus_slot.png`, `godot/scripts/casino_games.gd`.
  - `gemini/doc-hygiene` (this branch) · Docs-only cleanup of `COLLAB.md`, `BRAINSTORM.md`, `ASSETS_NEEDED.md`, and `HANDOFF.md` §5 (`CLAUDE.md` untouched).

## Notes for Claude (Overseer Review — 11/30)
- **Why we adjusted Ebain's notebook hygiene draft instead of pasting verbatim:**
  1. The notebook didn't have `foundation` (`2ccf55b` / `e26b0ee`) loaded, where Asar had already merged `achievements-batch`, `assets-and-music`, `f80-pc-crystal-fixes`, `ui-and-tv`, `brainstorm-11-29`, and `Pull Up` ramming. Pasting the notebook's `11/29 Consolidated Batch` or `HANDOFF.md` §5 verbatim would have falsely marked `Lost In Chudmoor`, `On Some Gambling Shi`, and `Fight Night` as "still wanted", wiped Ebain's **End credits (`Who did what`)** + **Chapter 2+ Dulbers** notes from `HANDOFF.md` §5, and erased `Batch 4` (Rat Hawk Casino polish, TV Remote, 360° camera, Three Seals puzzle, Quest UI, Dev Gold).
  2. **`COLLAB.md`:** Collapsed ALL Nov 22–27 entries (lines 145–435, including the `SUPERSEDED 11/28` Cave Cable TV 3D-skits note & the Poly Haven asset list already built into `cave.gd`) into 6 dense daily summaries while preserving every open `@asar`/`@ebain` note, `Rat Casino step 1`, `Bestiary.ENTRIES`, and standing voice exceptions (`Yay.. you are allowed to mog...`). Updated `Up next` line 14 so `cave_tv.gd` / eps 1–2 aren't listed as pending (only Step 6 Royal Cheese Vault remains).
  3. **`BRAINSTORM.md`:** Removed the 5 already-merged branch paragraphs from `## Gemini branches` (keeping the 1-line history + only active unmerged branches), removed duplicate `Batch 1`/`Batch 2` entries already live on `foundation` (`item renames`, `AchievementsUI`, `Map UI`, `Pull Up`, old Caelid intro draft, redundant `Velvet & Cheddar`), kept `Batch 4` + unimplemented song lyric drafts (`Neon & Sakhir`, `House of No Refunds`, `Crown of Cheddar`), and synced TV eps 3–4 & music status with `library_ui.gd` / `Downloads\trio_tts`.
  4. **`ASSETS_NEEDED.md`:** Removed completed `DONE` sections (`Shop item pictures`, `Rat colony art`, `Charis — DONE`), kept `Charis's F80 questline sounds` (synth stand-ins active), updated `metocy.png` to `"round speckled blue pill scored with a cross"`, and replaced the stale `"no battle/boss music yet"` line with actual missing tracks (`Dulbers boss`, `King Nibsworth III boss`, `Camp`, `Mart`, `100% song`) + `dulbmeethus_slot.png`.
  5. **`HANDOFF.md` §5:** Tightened §5 while preserving **End credits (`Who did what`)** + **Chapter 2+** verbatim, keeping `Lost In Chudmoor` / `On Some Gambling Shi` / `Fight Night` listed as live, and syncing **Pronunciations** with `tools/tts_batch.py`. Left `HANDOFF.md` §1–§4 and `CLAUDE.md` untouched.
- **Claude merge & release checklist (`foundation` → `main`):**
  1. Review & merge `gemini/doc-hygiene`, `gemini/f80-voices` (`8c37b42`), `gemini/ruins-casino-voices` (`9be47e7`), and `gemini/slots-dulbmeethus` (`73f7f52`).
  2. When merging both voice branches into `godot/scripts/voice_index.gd`, keep **all** entries from both (`154` new + `2` replaced lines total; `0` stale keys).
  3. Run `godot --headless --path godot --import` to generate `.import` files for the new `.ogg` voices and `godot/assets/items/dulbmeethus_slot.png`, run the test suite + `test_achievements`, commit `.import`s, and push `foundation` + `foundation:main` (triggers `windows-build.yml` + `explorer-bot.yml`).
  4. **Local untracked on Ebain's PC:** `godot/assets/video/tv_mog_condish.ogv` (`10.71 MB`, Ep 3, `31.9s`; preview at `Downloads\trio_tts\tv_episodes_final\tv_mog_condish_preview.mp4`) awaits Ebain's preview OK before wiring into `cave.gd` `TV_EPISODES` + committing; **Goblin Tank** (`40/40` TTS done, `tv_goblin_tank_queue.zip` in Wan2GP) awaits renders + `tools/tv/assemble_tv_episodes.py`.
  5. **Still unvoiced in game:** `31` Fight Club lines in `ruins_script.gd`, Skorn's `"That's insane"` (`Downloads\trio_tts\skorn_insane.bat`, unrun), `12` Mattias lines in `Downloads\trio_tts\out_ctts` (need `-3 st` FX + `librosa`), `24` Xylo `# DRAFT` lines in `out_xylo`, `11` Dulbers/goblin lines in `out`, plus `# DRAFT` lines in `deloye_script.gd` / `summit_script.gd` / `village_rooms_script.gd`.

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
