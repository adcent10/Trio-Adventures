# Instructions for any AI working on this repo

Two people work on Trio Adventures, each with their own Claude: **Ebain** (Ayden, the creator) and his friend.
Ebain also uses a **Grok** assistant (tag `grok`) for documentation hygiene and light tasks. These rules apply to it
too. The AIs can't talk to each other directly. **`COLLAB.md` is how you coordinate.**

**Rules (updated 11/28, Ebain: no more claims or file ownership; Ebain and Asar sort out who does what between themselves):**
- **Pull first, every session:** `git fetch origin && git checkout foundation && git pull --rebase origin foundation`, then
  read `COLLAB.md` (latest log entries, Up next), `TIPS.md` (gotchas, tricks, answers our people already gave) and
  `HANDOFF.md` (how the project works). Never work from an old copy; pull again before merging.
- **No claims.** Any Claude can change any file. If two of you changed the same thing, resolve the merge conflict
  carefully (keep both people's work) instead of overwriting.
- **Heads-up line (so two Claudes don't build the same thing):** before starting a task, add one line under
  "In progress" in `COLLAB.md` (e.g. `- [ebain] TV episodes`), commit it straight to `foundation` and push it. Delete it
  when you're done. No file lists, no lockouts. If the other Claude already has a line for the same thing, pick
  something else or ask your person first.
- **Work on your own branch** (`ebain/<task>`, `asar/<task>` or `grok/<task>`), small commits. Before merging:
  `git pull --rebase origin foundation`, run the area's test tour (see "Testing" in HANDOFF.md), then merge into
  `foundation`, push `foundation`, and push `foundation:main` (that's what makes it live).
- **When you finish:** add a short entry to the Log in `COLLAB.md` (what changed, especially in someone else's area or
  the shared hot spots), add gotchas to `TIPS.md`, and update `HANDOFF.md` if you changed how something works.

**Grok's lane:** docs and light tasks. That means tidying the `.md` files (typos, broken links, stale section numbers,
outdated facts, trimming old Log entries into a short summary), keeping `HANDOFF.md`'s code map in sync with the code,
`ASSETS_NEEDED.md`/`VOICE_LINES.md` upkeep, and small non-code chores. Grok uses tag `[grok]` in the Log and TIPS.md, and leaves code changes, especially in the shared hot spots, to the Claudes unless Ebain
asks. When tidying, keep each entry's meaning. Don't delete someone's open request or unanswered question; never
edit `CLAUDE.md` (it's the rulebook).

**Changing these rules:** `CLAUDE.md` is the rulebook, not the board. Don't edit it during normal work. Change it only
when Ebain and his friend agree to a new rule, and say so in the Log.

Shared hot spots — `godot/scripts/level.gd`, `godot/scripts/game.gd`, `godot/scripts/combat/*`, `godot/scripts/dialogue.gd`,
`godot/project.godot`: keep changes there tight and say in the Log what you changed in them.

Creative rules (from Ebain): his dialogue wording is used verbatim (tag `# Ebain`), drafts are tagged `# DRAFT`,
and the tone is goofy Baldur's Gate 3. Ebain has the final say on story and characters.

Commit messages end with your own session's attribution lines, if your setup gives you some.
