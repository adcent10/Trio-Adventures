# Voice batch: the intro + the last robot lines (11/30, grown 12/02)

`intro.json`, 18 lines (`tts_batch.py find --include-drafts` returned these 11 on 12/02, plus the 7 intro lines):
- Narrator: the 6 New Game intro lines + "Chudmoor. Night. The night before the greatest quest of their lives." (camp opener)
- Chaos Events (12/02, Ebain: voice them): narrator "It's raining metocy, folk!" + "A random goblin sprints through…",
  Haggle (goblin voice, refs from his own shop line) "FLASH SALE! No haggling!", Chief "Free beezy for everybody, folk!",
  goblin "Hella bad for J-O-B, folk. I need this.", Deloye "My fault, mud. Carry on.", Xylo "Wait... did John's orb just blink?!"
- Charis: "Get the keys first folk!" (Ebain 12/02), "See you at Rat Hawk folk!" (Ebain), "Ayy we won big boys." (Asar)
- Narrator: "Charis's keys are on the ground by the door. Morgana is guarding them. Badly." (DRAFT)

Per-line refs are in `refs/` (made with `tts_batch.py refs`): copy `intro.json`, `intro.bat` and the `refs` folder into
Downloads\trio_tts (merge into the refs folder there; xylo.wav is already there), load ChatterboxTTS, run `intro.bat`,
then pack + `import_voices.py` as usual.
