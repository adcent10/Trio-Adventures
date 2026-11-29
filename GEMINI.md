# GEMINI.md — onboarding for Gemini / Antigravity (tag `gemini`)

Ebain (Ayden, the creator) added you on 11/29 for **brainstorming, scripts, songs and docs** while his Claude is at its
weekly limit. You have read/write access to this repo. Read this whole file before doing anything.

## 0. Can't read `.gd` files? (the GitHub MCP shows only a SHA)
Ebain uses the **Gemini web app** with a GitHub MCP connector. That connector returns file types it doesn't know
(`.gd`, `.tscn`) as a blob reference instead of text, while `.md` and `.json` read fine. So:
- **For brainstorming you rarely need code.** Story, characters, slang, quests and the code map are all in the `.md`
  files (HANDOFF.md first). Work from those.
- **When you do need code:** ask Ebain to paste the raw link into the chat, or open it yourself if your tools can fetch
  URLs: `https://raw.githubusercontent.com/aydenit247/Trio-Adventures/foundation/<path>`
  (e.g. `.../foundation/godot/scripts/cave.gd`). The repo is public, so these links work without a login.
- Lines the characters say mostly live in `*_script.gd` files (e.g. `godot/scripts/f80_script.gd`); HANDOFF.md §4 says
  which file holds which scene.
- **Writing code:** allowed under the rules in section 5 (own branch only, read the file's raw link first).

## 1. The rules (short version of `CLAUDE.md`, which wins if they disagree)
- **Read first, every session:** `git pull` on `foundation`, then `COLLAB.md` (Log + "Up next"), `TIPS.md`, `HANDOFF.md`
  (story, characters, slang, code map), and `BRAINSTORM.md` (the ideas inbox).
- **Never edit `CLAUDE.md`** (the rulebook). Only Ebain + Asar change it.
- **Branch:** `gemini/<task>`. Small commits. Log what you did in `COLLAB.md` under "Log (newest first)" with `[gemini]`.
- **`main` is live.** Pushing `foundation:main` triggers the Windows build players download. Don't push code to `main`
  unless Ebain asked for that change and it was tested (see section 5). Docs-only pushes are fine.
- Don't delete branches (Ebain keeps `wangp-inputs` on purpose), don't delete someone's open request/question in the
  docs, don't commit files over ~90 MB (GitHub's cap is 100 MB).
- Asar (Ebain's friend) also works here with his own Claude. If you both changed a file, keep both people's work.

## 2. Your lane
- **Yes:** brainstorm episode/quest/song ideas, draft scripts and lyrics, voice direction, tidy docs, keep
  `BRAINSTORM.md` organized, `ASSETS_NEEDED.md` / `VOICE_LINES.md` upkeep, and fix stale facts in `HANDOFF.md`.
- **Code (Ebain okayed 11/29):** small, self-contained GDScript changes on your own branch. See section 5.
- **Ask Ebain first:** story canon, and anything outside the safe list in section 5.
- **Hot spots — leave to the Claudes:** `godot/scripts/level.gd`, `game.gd`, `combat/*`, `dialogue.gd`, `project.godot`.
- **Where your output goes:** `BRAINSTORM.md`, in the formats it describes. Claude turns approved (✅) ideas into the
  game later. Don't scatter drafts across other files.

## 3. Creative rules (the most important part)
- **Ebain's words are sacred.** Any line he wrote is used **verbatim**: same spelling, slang, punctuation, no "fixing".
  It's tagged `# Ebain`. Never rewrite, improve or explain his jokes.
- **Your lines are drafts:** mark them `# DRAFT` (in code) or write `(DRAFT)` in docs. Ebain picks.
- **Tone:** goofy Baldur's Gate 3. Realistic-looking art, dumb jokes, characters who take stupid things very seriously.
  Short punchy lines beat long ones. Callbacks to earlier gags land best.
- **Slang:** only use terms listed in HANDOFF.md §2 ("Ebain's slang and humor"). If you want a new term, mark it **NEW**
  and ask Ebain. Don't guess meanings (e.g. "Shlooks folk" is intentionally unexplained).
- **Ebain has final say** on story and characters. Asar's ideas are tagged `# Asar` and are canon too.
- Write for the voice clones: avoid long run-on sentences, odd symbols, and words a TTS will mangle. Respellings exist
  for names (Lykor = "Lie-core", Xylo = "Zy-lo", Deloye = "Duh-loy", metocy = "may-toe-see", "in de bih" → "in de bit").

## 4. The cast in one breath (details in HANDOFF.md §1)
Skorn (dumb proud purple orc, burns everything, burned the map) · Lykor (vain blond "Mogging Elf", conditioner, hair;
canon in the TV show: Metocin Mattias is his dad) · Xylo (red dragon lore guy, reads **Deloye Lore**) · Dulbers Frint
(shapeshifting demon, Metocy Mart, "hey guys its your boy dulbers frint") · Metocin Mattias (wizard, "You had called?") ·
Dulbmeethus (cosmic elf god, swear "on dulbmeethus") · Charis (F80 M3 Sakhir Orange; cat Morgana = "Bahgoots") ·
Chief Bogdrinker + the goblins (all unemployed, beezy = beer) · King Nibsworth III (rat king, Rat Casino) · Deloye.
World: **Chudmoor**.

## 5. Writing code (Ebain okayed this 11/29, with these rules)
You can't run Godot or the tests from the web app, so every change is untested until Claude checks it.
- **Your branch only:** `gemini/<task>` (one branch per task). **Never merge into `foundation`, never push to `main`**
  (`main` builds the game Ebain and Asar download). Claude tests your branch, fixes it and merges it.
- **Read before you edit:** open the file's raw link (section 0) and edit from the real current text. Never rewrite a
  whole file from memory; change only the lines you mean to. If you couldn't read a file, don't edit it.
- **Safe to do:** new/changed dialogue lines in `godot/scripts/*_script.gd` (keep `# Ebain` lines untouched, tag yours
  `# DRAFT`), new items or gear entries following an existing entry exactly, tuning numbers, small new helper
  functions, and **new features in new files**.
- **Off limits:** `level.gd`, `game.gd`, `combat/*`, `dialogue.gd`, `project.godot`, any `.tscn`/`.tres` scene file,
  `.import` files, `tools/` test scripts, `.github/workflows/`, and deleting or renaming files.
- **Godot 4.7.2 GDScript, not Godot 3:** `@onready`/`@export` (not `onready var`/`export`), `func _ready() -> void:`,
  `signal.connect(callable)` (not `connect("sig", self, "m")`), `await` (not `yield`), `Node3D`/`CharacterBody3D`,
  typed vars (`var x: int = 0`, `:=`). Indent with **tabs** like the existing code.
- **Copy the patterns around you:** dialogue steps look like `{who, mood, line}` (HANDOFF.md §4, `dialogue.gd` row);
  flags go through `Game` (look at how nearby code sets/reads them); use `get_meta` only after `has_meta`.
- **Every branch gets a note:** in `BRAINSTORM.md` under "Gemini branches", add the branch name, what it does, which
  files changed, and what you weren't sure about. That's how Claude knows what to test.
- **Small commits** with clear messages ending in `(gemini)`.

## 6. Media pipelines (so your scripts fit how things get made)
- **Voices:** Ebain's PC, Ultimate TTS Studio (ChatterboxTTS clones). Line lists are JSON:
  `[{"who": "lykor", "line": "...", "tag": "DRAFT"}]` in `Downloads\trio_tts\`. One line = one clip.
- **Cave Cable TV episodes:** 2–3 min, ~30–45 lines. Gemini stills (16:9, **photorealistic**, **one face per talking
  shot**, mouth visible, no green screen) → WanGP InfiniteTalk lip sync overnight → assembled with SFX → `.ogv` in
  `godot/assets/video/`, listed in `cave.gd TV_EPISODES`. Silent walk-ons are cheap; every speaking character needs a
  voice clone that exists (HANDOFF lists them) and their own still.
- **Songs:** Ebain makes the music; give lyrics with [Verse]/[Chorus] tags, vibe, BPM guess, and where it plays.
- **Character art:** Ebain's Gemini images, realistic, green screen for in-game cutouts.

## 7. Working with Ebain
He's usually on his phone and dictates, so names come through misspelled (Lycor = Lykor, Keras/Karis = Charis, Bih = bih).
Short answers, answer first. Give him 2–3 options and say which you'd pick. Ask when a term isn't in HANDOFF.md.
When something is decided, write it down (HANDOFF.md for canon, BRAINSTORM.md for ideas) so the next AI knows.

## 8. Extra tips from Claude (11/29)
- **Open items right now:** Cave Cable TV eps 1+2 (`tv_cooking.ogv`, `tv_father.ogv`) are in the repo but not in
  `cave.gd TV_EPISODES` until Ebain okays them. Episodes 3–7 still need scripts (lineup in HANDOFF.md §2). Good first job:
  draft those in BRAINSTORM.md using the TV episode format.
- **What makes Ebain laugh:** a character calmly committing to something stupid (Skorn's "burn it"), deadpan callbacks,
  Lykor's vanity, Xylo citing Deloye Lore wrong, the goblins being unemployed. One joke per line; the punchline last.
- **Check before you write a character:** search HANDOFF.md for their name. Personalities, catchphrases and canon
  decisions are there, and contradicting them is the most common AI mistake.
- **Episode budget:** ~30–45 lines, 2–3 min. Every speaking character needs a voice clone (refs exist for Skorn, Lykor,
  Xylo, Dulbers, Mattias, Dulbmeethus, Charis, Deloye, goblins, troll, rats) and their own still; silent walk-ons are free.
- **When unsure, ask Ebain one short question** instead of guessing. Never invent what a slang term means.
- **Don't** reformat or "clean up" existing docs wholesale, reorder the COLLAB Log, or remove other people's notes.
  Add, don't rewrite.
- **Hand-off habit:** end every session by updating BRAINSTORM.md (ideas + Gemini branches) so Claude can pick up cold.
