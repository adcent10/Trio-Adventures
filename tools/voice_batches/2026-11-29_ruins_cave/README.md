# Voice batch 2026-11-29: Old Ruins + Rat Cave (Ebain asked)

`ruins_cave.json`: every line in `ruins_script.gd`, `ruins.gd` and `cave.gd` with no voice yet (Asar's lines + DRAFTs):
109 lines. Xylo 25, Skorn 21, rat 20, Lykor 18, rat_king 17, rat_trader 3, Charis 3, rats 2.
- The rat king, Scrounge (rat_trader) and the rat crowd have no voice sample of their own, so they use `refs/rat.wav`
  (Asar's rat voice). Send a sample per rat and I'll split them.
- New respellings in `tts_batch.py` (Ebain 11/29): metocy = "may toe see", aight / Ight = "ah right", wassup = "wuh sup".
- Run `ruins_cave.bat` → `out_ruins_cave\<who>\`, then pack + `import_voices.py` as usual.
