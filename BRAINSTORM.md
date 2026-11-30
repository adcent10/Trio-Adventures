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
- `gemini/ui-and-tv` · Implements Cave Cable TV Interdimensional Cable overhaul (`CaveTV`: airs `tv_weather.ogv`, `tv_cooking.ogv`, `tv_father.ogv`, live-clock seeking, A/D/Left/Right surf + static snow shader burst, R restart, C CRT toggle, F fullscreen toggle, G channel guide, M mute, H HUD toggle, unlocks `couch_chud` when all channels tuned), Achievements UI 2-column card overhaul (`AchievementsUI`: progress bar, All/Unlocked/Locked filter tabs, live progress tags, `???` sorted to bottom), and Map UI Chudmoor polish (`WORLD MAP — CHUDMOOR`, cartography grid + compass `N`, themed legend/title colors). · `godot/scripts/cave_tv.gd` (new), `godot/scripts/achievements_ui.gd` (new), `godot/scripts/cave.gd`, `godot/scripts/title.gd`, `godot/scripts/map_ui.gd` · Unsure about: live GUI testing of video channel playback/CRT shader & AchievementsUI scrolling; `couch_chud` waits on `gemini/achievements-batch` merge into `Achievements.LIST`.

## Ideas (newest first)
<!-- Mark ✅ = Ebain approved, ❌ = cut, ? = maybe. Ebain's own wording: put "# Ebain" after the line. -->

### Cave Cable TV — still to make (from HANDOFF lineup)
- 3 Mog-Condish™ by Lykor · 4 Goblin Tank · 5 Dulbers Home Shopping Network · 6 Deloye Lore: The Movie trailer · 7 Diddy Chud Sleep Sounds
