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
- `gemini/assets-and-music` · Converts & wires 3 songs (`lost_in_chudmore.ogg` F80-exclusive in `library_ui.gd`, `on_some_gambling_shi.ogg` Rat Hawk Casino music + mutes `amb_cave` inside casino/arena, `fight_night.ogg` Fight Club Arena + `BattleMusic.BOSS` for `fc_round1..3`/`fc_final`; existing `skorn_song.ogg` verified identical to `Skorn song.wav` and kept F80-exclusive) and keys all 12 item icons from Ebain's Downloads folder into `godot/assets/items/*.png` (`bottlecap_crown`, `bottlecap_mail`, `bubble_wrap`, `cave_cheese`, `championship_belt`, `corncob_scepter`, `energy_drink`, `joint`, `lucky_crumb`, `mouthwash`, `thimble_helm`, `toothpick_spear`). Skipped the 2 intro `.mp4` clips per Ebain until Narrator TTS is done. · `godot/assets/music/*.ogg`, `godot/assets/items/*.png`, `godot/scripts/library_ui.gd`, `godot/scripts/battle_music.gd`, `godot/scripts/cave.gd` · Unsure about: Claude still needs to wire any new item icons/renames in `combat/combat_data.gd` (hot spot), add loop offsets if desired on the 3 `.ogg.import` files, and live-check `cave.gd` music fade levels (`-8`/`-9` dB) in Windows build.

## Ideas (newest first)
<!-- Mark ✅ = Ebain approved, ❌ = cut, ? = maybe. Ebain's own wording: put "# Ebain" after the line. -->

### Cave Cable TV — still to make (from HANDOFF lineup)
- 3 Mog-Condish™ by Lykor · 4 Goblin Tank · 5 Dulbers Home Shopping Network · 6 Deloye Lore: The Movie trailer · 7 Diddy Chud Sleep Sounds
