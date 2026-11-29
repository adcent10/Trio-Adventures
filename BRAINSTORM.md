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
- `gemini/f80-pc-crystal-fixes` · Fixes Charis's PC camera (moves inside chair to monitor, stops world-cam scroll zoom, replaces "Feels Like We Only Go Backwards" with "Mind Mischief", loads real images from `godot/assets/images/f80_pics/`), lets Charis's shelf open after first warning / `f80Done` & routes Charis around the table so he doesn't snag, makes Lykor's F80 bubble and the 3-part fix cutscene trigger once, allows walking back to Goblin Village from Mart before beating Mart, hardens `CarDrive` scene-transition cleanup/spawning, and makes Shaman Wuzzle's Crystal Ball cycle fortunes even when Skorn is away. · `godot/scripts/charis_inspect.gd`, `godot/scripts/f80.gd`, `godot/scripts/mart.gd`, `godot/scripts/car_drive.gd`, `godot/scripts/village_rooms_script.gd`, `godot/scripts/village_buildings.gd`, `godot/assets/images/f80_pics/README.txt` · Unsure about: live GUI visual check of PC camera distance (`0.92`) & reproducing the live Mart/Ruins F80 exit crash with graphics/audio on Windows (sandbox only tests headless).

## Ideas (newest first)
<!-- Mark ✅ = Ebain approved, ❌ = cut, ? = maybe. Ebain's own wording: put "# Ebain" after the line. -->

### Claude handoff specs (11/29, from Ebain)
- **F80 `"Pull Up"` (`combat/battle.gd`, `combat/battle_view.gd` — hot spot, for Claude) ✅:** Make the F80 actually ram through walls and destroy whatever comes in its path (walls, cover/barriers, props, regular enemies/obstacles on impact) instead of ghosting cleanly through `mid` with a flash.
- **Rat Casino (`cave.gd` — steps 3, 4, 6) ✅:** Overhaul Rat Race visuals + make it a real playable race/betting minigame; make all casino table/slot/wheel games playable with chips; make the Fighting Arena replayable/wagerable beyond the one-time Fight Club bracket (verify exact rules with Ebain).
- **Charis's PC assets reminder:** Upload F80 M3 photos into `godot/assets/images/f80_pics/` (`.png`/`.jpg`/`.webp`) and `"Mind Mischief"` audio into `godot/assets/music/charis_pc/`.

### Cave Cable TV — still to make (from HANDOFF lineup)
- 3 Mog-Condish™ by Lykor · 4 Goblin Tank · 5 Dulbers Home Shopping Network · 6 Deloye Lore: The Movie trailer · 7 Diddy Chud Sleep Sounds
