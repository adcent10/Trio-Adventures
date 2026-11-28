# Notes

Quick notes and workshop ideas from Ebain. These are not claimed work, they're possible tasks to be put on collab.md. Remove them when done and change it into weekly summary

## Open

- **Metocy Mart shop**: Add buyable things at Metocy Mart. *(Asar: skip for now. There's a village shop now, Haggle's Stall.)*
- **Deloye Lore map area**: Section of the map (possibly left of the village) focused on Xylo's Deloye Lore + a Deloye Lore song for that area. *(Built as the secret Deloye Lore library, 11/24. Still needs the song.)*
- **100% song**: Ebain makes it later; it unlocks with the "100%" achievement (see HANDOFF section 5).
- General tips / ways to work more efficiently on this project
- **WanGP keepers (Ebain 11/28, from the WanGP brainstorm chat):**
  - **Dulbers' door pop-out video:** InfiniteTalk lip sync of "hey guys its your boy dulbers frint" when he pops out at the Mart door (`MS.DULBERS_OUT`). 1 Gemini still (16:9, his face only), his existing line, ~2 render min, <1 MB .ogv.
  - **3D metocy pill:** the metocy is now a **round blue speckled pill scored with a cross** (Ebain 11/28, replaces the oval capsule look). Pixal3D Multi-View from Ebain's Gemini turnaround sheet. Use it everywhere the metocy shows (castle hover, items). ~1–2 MB GLB. Follow-up: the 2D icon `assets/items/metocy.png` and any "capsule" wording in dialogue/item text should match.
  - **Casino set pieces in 3D (Pixal3D):** Cheese Wheel of Fortune, Cheddar Slots, Squeakjack / Brie-carat / Rat-oulette tables, the Cage. Ebain doesn't love the casino's look yet. ~15–25 MB total, 1K textures.
  - **3D Diddy Chud Giant:** two static Pixal3D models, lying and standing, swapped in for the two cards in the existing wake-up crossfade (`pass.gd giant_lying` → `giant.sprite`). No rig. ~15–30 MB.
  - **Model per sheet:** Pixal3D Multi-View for the giant (lying + standing), Cheese Wheel, Cheddar Slots, Squeakjack, Brie-carat, the Cage, the metocy pill. Rat-oulette: its one angled view through TRELLIS.2 or Hunyuan3D 2.1 (single picture; its other views didn't match). Giant lying sheet is drawn flat on his back with the rock as a pillow: build it upright, lay it down in Godot.
  - **Status 11/28:** GLBs made (Pixal3D Native PBR, ~25 MB / ~500K faces each, Rat-oulette 9 MB / 40K): the Cage, Brie-carat, Squeakjack, Cheddar Slots, Cheese Wheel, metocy pill, giant standing, Rat-oulette. On Ebain's PC in `Downloads\Trio 3D sheets\models\`. Decimate before importing (props ~20–50K faces, pill ~2K, keep textures). **Giant lying scrapped for now** (Ebain: didn't look right); keep the lying card for the wake-up.
  - **Later:** Mattias talking shots (castle welcome, "You had called?") wait until his lines are voiced.
- **Bug: Diddy Chud music video cameras clip into the canyon walls** (Ebain 11/28): the mountains look half see-through. Likely the "high left over the lava" (-8.5, 8.5, 4) and "right side" (11, 4.5, -1.5) shots in `pass_musical.gd _drop_set()` sit inside the rock faces/spires. Pull them in, or hide rocks near the camera during the video. Coding chat.

## Done (summarized)

- Status hover tooltips, Lykor Mog + "on some type shi" close-ups, sleeping Diddy Chud Giant (smooth wake-up), Metocy Map in inventory, Skorn facing direction, HP carries between fights + rest spots, voice no longer goes quiet after skipping a line, Dulbers turns into a demon on the Mart refuse path, Diddy Chud snore sound that gets louder the closer you get, goblin band that follows you playing the village song ("Dat bih fire mud" / "Y'all could get lost?"), Lykor no longer blocks Skorn on the throne, wooden signs instead of floating village labels, Esc ends optional conversations, chapter title shown once at New Game, Settings → Music: Play once (11/22).
