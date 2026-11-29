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
- **`gemini/achievements-batch`** · Ebain's 11/28 achievement batch: renames `slopbowl` → **Big Back** and `tactical_retreat` → **pussy** (IDs kept so `tools/test_achievements.gd` stays green); adds 11 achievements (**Get Dug In** [hidden], **Puff Puff Pass** [hidden], **Deloye Lore Initiate**, **Deloye Lore Scholar**, **Overdressed**, **Rat Hawk Addict**, **Broke ahh jit**, **Couch Chud**, **Fentocy** [hidden], **Bahgoots** [hidden], **On some M3 shit** [hidden]). Hooks wired for 9 of 11; **Broke ahh jit** (`manual`, Casino step 3) and **Couch Chud** (`manual`, Casino step 7) stay `manual` for Asar/Claude to call when those steps land. · Files: `godot/scripts/achievements.gd`, `trail.gd`, `deloye_library.gd`, `book_ui.gd`, `bestiary.gd`, `inventory_ui.gd`, `cave.gd`, `mart.gd`, `HANDOFF.md`, `COLLAB.md`, `BRAINSTORM.md` · Notes for Claude: (1) couldn't run Godot locally — run `tools/test_achievements.tscn`, `tools/test_aaa.tscn`, and `MART_TOUR=charis` (check `Pet Morgana` at `HOUSE + (0.5, 0, -2.3)` doesn't collide with `charis_cat.glb` bounds); (2) `Overdressed` checks `Game.slots_of(to).size() >= Game.GEAR_SLOTS.size()` inside `inventory_ui.gd` because `game.gd` is off limits to Gemini; (3) `Deloye Lore Scholar` uses `Engine.get_main_loop()` to look up `Game` so `bestiary.gd` stays autoload-safe.

## Ideas (newest first)
<!-- Mark ✅ = Ebain approved, ❌ = cut, ? = maybe. Ebain's own wording: put "# Ebain" after the line. -->

### Cave Cable TV — still to make (from HANDOFF lineup)
- 3 Mog-Condish™ by Lykor · 4 Goblin Tank · 5 Dulbers Home Shopping Network · 6 Deloye Lore: The Movie trailer · 7 Diddy Chud Sleep Sounds
