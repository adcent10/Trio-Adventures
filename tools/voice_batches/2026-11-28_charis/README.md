# Voice batch 2026-11-28: Charis's F80 questline (Ebain)

`charis_f80.json`: the 46 lines in `godot/scripts/f80_script.gd` (Ebain's + DRAFT, all of them, Ebain asked for every
line). Charis 28, Dulbers 5, Xylo 4, narrator 4, Lykor 3, Skorn 1.

- **Charis's voice:** Ebain's "boolage_trimmed.mp3", cleaned into `tools/voice_refs/charis.wav` (16 s, mono, silences cut,
  loudnorm -18). The `refs` step copies it to `refs/charis.wav`.
- Copied to Ebain's `Downloads\trio_tts`: `charis_f80.json`, `charis_f80.bat`, `refs\charis.wav`, the per-line refs in
  `refs\lines\` and the updated `tts_batch.py` (respellings: Bahgoots, Sakhir, F80, M3, $50K, compy, Ight).
- Run `charis_f80.bat` (ChatterboxTTS loaded in Ultimate TTS Studio) → WAVs in `out_charis\<who>\`. Then
  `python3 tools/tts_batch.py pack out_charis -o charis.zip` and `python3 tools/import_voices.py charis.zip`.
- Not in the batch: Charis's "On some type shit" (voices match by text, so it would replace Lykor's take; it's
  `"voice": "none"` = robot voice for now).
- DRAFT lines get rewritten later? Regenerate just those with `--only "line text"`.
