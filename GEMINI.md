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
- **Writing:** only write `.md` files through the connector (BRAINSTORM.md, docs). Leave `.gd` and scene files to
  Claude, since you can't read them back to check your edit.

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
- **Ask Ebain first:** any change to `.gd` code, `project.godot`, scenes, assets, or story canon.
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

## 5. If Ebain asks you to touch code
- Engine: **Godot 4.7.2**, GDScript. Main code in `godot/scripts/`; the code map is HANDOFF.md §4.
- Test before merging: headless tours (HANDOFF.md §3 "Testing"), e.g.
  `godot --headless --path godot --audio-driver Dummy --script res://tools/test_f80.gd` → prints "ALL OK".
  After adding assets: `godot --headless --path godot --import` once.
- Gotchas worth knowing up front (more in TIPS.md): `get_meta(k, null)` still errors on a missing key, use `has_meta`;
  a new `class_name` needs one `--import` before scripts see it; `--script` tools can't see autoloads like `Game`,
  load scripts with `load(path).new()`; tour logs print "resources still in use at exit", which is harmless.
- After pushing `main`, check GitHub → Actions → "Windows build" goes green.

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
