# Voice batch 2026-11-30: the last robot lines (Ebain asked: "finish all the remaining robot voicelines")

`rest.json`: every spoken line with no voice file, DRAFTs included (Ebain 11/30: "Everything"): 142 lines.
Mattias 33, Skorn 30, rat 25, Xylo 23, Lykor 10, Dulbers 8, goblin 7, goblins 2, rat_king 3, troll 1.
- `find` now also catches combat BANTER shouts, speech bubbles, `"who": leader.id` lines, the summit's per-run lines
  (all 7 Xylo arrivals, both Dulbers ambushes, every Mattias welcome) and Fight Club `{name}` lines (one take each for
  Skorn / Lykor / Xylo, Ebain's pick).
- Refs: per-line samples from each character's real takes (refs/lines/...), Xylo = refs/xylo.wav (his 11/27 voice),
  Fight Club announcer = refs/rat.wav, other rats = refs/rat_mouse.wav, the Possum = refs/charis.wav +3.5 st (pack
  applies the per-line `st`), rat_king = refs/rat_king.wav. Mattias gets FX -3 st in pack as usual.
- The old Mattias/Dulbers/goblin test clones in `out/` were never approved, so these are fresh takes.
- Run `rest.bat` → `out_rest\<who>\`, then pack + `import_voices.py` as usual.
