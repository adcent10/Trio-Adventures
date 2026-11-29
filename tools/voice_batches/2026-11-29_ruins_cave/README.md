# Voice batch 2026-11-29: Old Ruins + Rat Cave (Ebain asked)

`ruins_cave.json`: every line in `ruins_script.gd`, `ruins.gd` and `cave.gd` with no voice yet (Asar's lines + DRAFTs):
109 lines. Xylo 25, Skorn 21, rat 20, Lykor 18, rat_king 17, rat_trader 3, Charis 3, rats 2.
- Rat voices (Ebain's refs 11/29): King Nibbsworth = `refs/rat_king.wav` ("king nibbsworth reference"), Scrounge =
  `refs/rat_trader.wav` ("mouse or rat reference 2", the deep gravelly one: one distinct, dead-serious rat), every other
  rat + the rat crowd = `refs/rat_mouse.wav` ("mouse reference"), the podcast rat's 2 lines = `refs/rat.wav` (Squeak Easy).
- New respellings in `tts_batch.py` (Ebain 11/29): metocy = "may toe see", aight / Ight = "ah right", wassup = "wuh sup".
- Run `ruins_cave.bat` → `out_ruins_cave\<who>\`, then pack + `import_voices.py` as usual.
