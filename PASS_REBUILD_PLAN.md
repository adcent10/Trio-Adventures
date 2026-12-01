# The Pass rebuild: plan (Ebain 12/01) — DONE 12/01

## Why
The canyon walls looked 2D: Poly Haven `rock_face_01` scans stretched 2–4× (`pass.gd _canyon()`), plus `rock_07` spires stretched 26–40 m tall. The far volcanoes were smooth CylinderMesh cones.

## Decisions (Ebain)
- Real sculpted canyon in the Terrain3D ground; remove the stretched walls + spires; a few rocks at normal scale as detail.
- Walkable floor stays exactly where it is (story beats, giant's spot, fights, collision).
- Lava channels: keep.
- Volcanoes: real terrain mountains, still erupting in the music video.
- Colours: redder lava vibe, easy to see where you walk (deep red/orange sunset sky, dark rock, bright lava, readable floor).
- New Diddy Chud music video cameras for the new canyon; `tools/test_chud_cams.gd` must pass.
- Check-in pictures to Ebain before the music video (sent 12/01, Ebain: "Good to go").

## What was built
See HANDOFF (pass.gd / pass_musical.gd / terrain_hills.gd rows) and the 12/01 COLLAB log.

## Next
- Summit: same stretched `rock_face_01` walls (~40 along the path, `summit.gd` ~line 88). Same fix, its own chat.
- Then a 1.0 bug sweep (long explorer-bot run + fixes).
