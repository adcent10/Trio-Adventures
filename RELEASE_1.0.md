# RELEASE_1.0.md — finishing Trio Adventures (Ebain 11/30)

Ebain wants to **wrap Chapter 1 up as a true 1.0**: finishing touches, a polishing run, nothing half-built showing.
This file is the plan. Any AI picking up 1.0 work reads this after `CLAUDE.md`, `COLLAB.md`, `TIPS.md`, `HANDOFF.md`.
Tick items here (`[x]`) as they land and log them in COLLAB.md as usual.

## Where things stand (11/30)
- Chapter 1 is playable start to finish: Camp → Goblin Village → Trail + Bridge Troll → Metocy Mart (+ Charis's house
  and the F80 questline) → Ruins + Rat Cave / **Rat Hawk Casino** (6 games, chips, Fight Club) → Giant's Pass → Summit /
  Mattias, plus the secret Deloye Lore library, Boolage Mode, 3 endings + credits roll, 43 achievements.
- **Cave Cable TV:** 10+ channels with a remote panel (`cave_tv.gd`, list in `cave.gd TV_EPISODES`).
- **New since 11/29:** 360° camera with fading walls (`level.gd`), Terrain3D add-on + **the Hills test area** south of
  the camp, 3D trees, ~400+ cloned voice lines, casino polish, Quests page redesign, Fight Club 1v1/spectate.
- **Repo moved:** `adcent10/Trio-Adventures` (old `aydenit247` URLs redirect). A Claude session must attach
  **adcent10/Trio-Adventures**; an old checkout named `trio-adventures` from aydenit247 blocks attaching the new one.
- **TV episode factory** (Ebain, 11/30): `Downloads\trio_tts\tv_factory.py` on Ebain's PC. One command: episode JSON
  (`[{who, line, bg?, still?}]`) → TTS → stills (auto cutout on backgrounds) → WanGP queue (`--fast`/`--sharp`) or
  Ken Burns (`--mode kenburns`) → `--stitch` → `.ogv` in `tv_episodes_final`. It needs Ebain's local GPU apps
  (Ultimate TTS Studio, WanGP), so it runs **in Antigravity on his PC**, not from a Claude cloud session. A Claude
  session can still write episode JSONs/scripts for it and wire finished `.ogv` files into `TV_EPISODES`.

## 1.0 checklist (suggested order)

### A. Scope — Ebain's answers (11/30)
- **Terrain3D rolls out to the rest of the outdoor areas** (the Hills was only a test). First fix the trees (below),
  then convert one area at a time with a tour + screenshot check each.
- **Tree bug (diagnosed 11/30):** each tree `.glb` is dozens to hundreds of separate meshes (trunk, branches, leaves;
  `oak_tree.glb` has 625 nodes). Terrain3D's instancer only uses the **first mesh** in the scene, and in every file the
  first mesh is a leaf/foliage one, so only floating leaves show. Fix: merge each tree into **one mesh with one surface
  per material** (Godot tool or `gltf-transform` flatten + join), save it, point the mesh asset at that, and generate
  LODs. Also fixes performance (fewer draw calls). Check the leaf materials use alpha scissor, not alpha blend.
  **FIXED 11/30:** `tools/merge_trees.gd` → `assets/models/trees/merged/<tree>.scn` (one mesh per LOD, `<tree>LOD0..3`,
  one surface per material, leaves alpha scissor + no culling; ~50k → ~2k triangles at LOD3). The **oak is dropped**:
  625 tiny leaf pieces, can't be simplified under ~190k triangles. Hills uses the merged trees.
- **Terrain3D rollout: IN (11/30), Ebain picked "textured ground + 3D trees", will judge in game.** `terrain_hills.gd`
  on camp, trail, village, mart, ruins, summit, boolage: Terrain3D textured ground, hills past the walkable edge, tree
  cards → 3D trees. Play space stays flat (no positions moved). The Pass too (11/30): dry golden ground, rocky slopes, Poly Haven quiver trees. Known weak spot: the
  CC0 tree models only have 64×64 color swatches (look plain next to the painted cards) and ~20k tris each; better
  textured tree models would fix both (11/30 try: Poly Haven's leafy trees are film assets, 41-949 MB, and lose their leaves when shrunk; only the desert ones work). Easy rollback per area: `terrain_hills = false`.
- **Intro cutscene: in 1.0. BUILT 11/30:** Ebain's 2 Flow clips → `intro_caelid.ogv` on New Game, serious script (approved) as subtitles. **Waiting on:** Ebain runs `Downloads\trio_tts\intro.bat` (6 Narrator lines + the new "Chudmoor. Night." camp opener), then import.
- **The Hills test area: hidden until Chapter 2** (Ebain 11/30). `camp.gd HILLS_OPEN = false` removes the sign, the
  gap in the trees and the exit; `hills.tscn` stays in the repo. Terrain3D still rolls out to the existing areas.
- **Out of 1.0:** village personal side quests, the missing music, roaming enemies, Dulbers' door pop-out video, the
  100% song, the Hills. → `## Chapter 2` list in HANDOFF §5.
- **Content freeze:** no date. Ebain is playing it by ear.
- **Credits:** Ebain does them in a separate chat.
- **Release:** GitHub download (the existing `latest-windows` release + a `v1.0` tag). No itch.io.
- **Deadline:** none, "as quick as possible".

### A2. Older scope list (for reference)
- [x] **In or out for 1.0:** *(all answered 11/30, see A)* the Hills test area (finish it, or hide the sign until 2.0), Batch 2 intro cutscene (not
  built), village personal side quests (Lykor's hair contest, Xylo's lore class, Skorn's interviews), roaming enemies,
  Dulbers' door pop-out video, missing music (Camp, Mart + trip, Dulbers boss, Rat King boss, Pass, victory jingle,
  "YOU GOT COOKED" sting), the 100% song. Anything "out" goes to a `## Chapter 2` list in HANDOFF §5.
- [x] **Content freeze date** so new ideas wait for 2.0. *(no date: Ebain plays it by ear)*

### B. Bug sweep — DONE (Ebain 12/02: mark it done; the unticked items below are closed, not pending)
- [x] Run every area's headless tour + `tools/test_*.gd` (HANDOFF §3 Testing); fix every SCRIPT ERROR. *(11/30 night: all 7 test scripts + ~60 tour variants (every choice in every area, casino, TV, F80, fights) green, 0 script errors. Fixed on the way: the AAA test's Rat King bestiary match.)*
- [ ] Explorer bot runs green on `main` several times in a row (GitHub Actions); clear old `Crash Reports/` items. *(11/30 night: 3 local runs, ~6 h of play, Chapter 1 finished 4x, no game problems; fixed a bot bug in the library. GitHub runs keep getting cancelled by back-to-back pushes.)*
- [ ] Full playthrough per ending (3) on a fresh save + a save from an older version (save compatibility). *(Ebain 11/30: hold the manual checks until after 1.0)*
- [x] All 43 achievements actually obtainable: `python3 godot/tools/check_achievements.py` → ACH CHECK: ALL OK (11/30).
- [ ] Softlock hunt: every interactable, every door both ways, every cutscene skip (Hold E), Boolage Mode, the casino
  with 0 chips / max chips, F80 driving into every area.
- [ ] 360° camera: no wall left un-faded, no camera inside geometry (interiors especially).

### C. Polish run
- [x] UI consistency pass (ebain 12/01): same open/close motion + hover/press feel on every screen, two-page Achievements + Voice Lines, toasts fit their text, game font on the "Back to…" signs, **map + minimap overhaul** (real painted top-down map, round minimap, zoomable Area map, parchment World map). Controller: not a 1.0 goal (Ebain 12/01).
- [ ] Typo/text pass on all non-Ebain text (never touch `# Ebain` lines).
- [ ] Audio mix pass: voice vs music vs SFX levels per area, no clipping, every line that has a file plays.
- [ ] Settings defaults sane on a mid-range PC; shader warm-up; load times; low graphics preset playable.
- [x] Title screen shows **v1.0** (footer: `v1.0 (build <commit>) · by Ebain ...`; `project.godot` `config/version`, exe file/product version 1.0.0.0). First-run prompts: not re-checked.

### D. Words and credits
- [x] ~~**DRAFT review:**~~ *Ebain 11/30: not needed for 1.0.* (was: list every `# DRAFT` line (dialogue map tool, `tools/dialogue_map`) for Ebain to approve,
  rewrite, or cut. Approved lines get his tag; voice any that change.
- [x] **Credits:** (12/02: roll rewritten from Ebain's answers, Credits & licenses screen added; still DRAFT until he and Asar approve; Dulbmeethus clip file + Rat King voice credit open)  apply Ebain's 11/27 attribution answers (HANDOFF §5 "End credits"), add the TV episodes, music,
  CC-BY sound credits (HANDOFF lineup bullet + `assets/models/trees/SOURCES.md`), "Made with" tools, and **ask Ebain
  for Special Thanks**. Remove `# DRAFT` from the roll once approved.

### E. Ship it
- [x] Size check (11/30): zip 1.27 GB, `.pck` 1.42 GB (GitHub's limit is 2 GB per release file: watch it). Video 531 MB,
  models/props ~430 MB. Re-encoding the TV `.ogv`s isn't worth it (already 960x540 ~1.3-1.9 Mbps; q4 saves ~12% and
  softens). No big unused assets found (the flagged ones load by pattern).
- [ ] Tag `v1.0` on `main` (waiting for Ebain's go). [x] `RELEASE_NOTES.md` for players, [x] `README.md` rewritten for players (download, SmartScreen, controls, saves, crash reports) + a developer section.
- [ ] Ask Ebain + Asar before deleting stale branches (dozens of old `asar/*`, `gemini/*`; Ebain keeps `wangp-inputs`).
- [ ] Optional: itch.io page (screenshots, trailer from the TV/cutscene clips).

## How to start a 1.0 chat
Paste to Claude: *"Coding chat, 1.0 polish. Attach adcent10/Trio-Adventures with push access. Follow CLAUDE.md, then
read RELEASE_1.0.md and do section A with me first."*
