# Notes

Quick notes and workshop ideas from Ebain. These are not claimed work, they're possible tasks to be put on collab.md. Remove them when done and change it into weekly summary

## Open

- **Metocy Mart shop**: Add buyable things at Metocy Mart. *(Asar: skip for now. There's a village shop now, Haggle's Stall.)*
- **Deloye Lore map area**: Section of the map (possibly left of the village) focused on Xylo's Deloye Lore + a Deloye Lore song for that area. *(Built as the secret Deloye Lore library, 11/24. Still needs the song.)*
- **100% song**: Ebain makes it later; it unlocks with the "100%" achievement (see HANDOFF section 5).
- General tips / ways to work more efficiently on this project
- **Autoplay / Watch Mode (Ebain 12/02, just an idea for now):** the game plays itself for someone to watch. Reuse the headless tours (choice paths, area chains), make them watchable (real walking, smooth camera), auto-advance dialogue, random choices (different every run: Dulbers alive/dead, leader, side stuff in random order, optional random seed shown on screen), auto-combat = Braindead mode with the game pressing ATTACK/HEAL. Estimate ~2 coding chats.
- **WanGP keepers (Ebain 11/28, from the WanGP brainstorm chat):**
  - **Dulbers' door pop-out video:** InfiniteTalk lip sync of "hey guys its your boy dulbers frint" when he pops out at the Mart door (`MS.DULBERS_OUT`). 1 Gemini still (16:9, his face only), his existing line, ~2 render min, <1 MB .ogv.
  - **3D metocy pill:** the metocy is now a **round blue speckled pill scored with a cross** (Ebain 11/28, replaces the oval capsule look). Pixal3D Multi-View from Ebain's Gemini turnaround sheet. Use it everywhere the metocy shows (castle hover, items). ~1–2 MB GLB. Follow-up: the 2D icon `assets/items/metocy.png` and any "capsule" wording in dialogue/item text should match.
  - **Casino set pieces in 3D (Pixal3D):** Cheese Wheel of Fortune, Cheddar Slots, Squeakjack / Brie-carat / Rat-oulette tables, the Cage. Ebain doesn't love the casino's look yet. ~15–25 MB total, 1K textures.
  - **3D Diddy Chud Giant:** two static Pixal3D models, lying and standing, swapped in for the two cards in the existing wake-up crossfade (`pass.gd giant_lying` → `giant.sprite`). No rig. ~15–30 MB.
  - **Model per sheet:** Pixal3D Multi-View for the giant (lying + standing), Cheese Wheel, Cheddar Slots, Squeakjack, Brie-carat, the Cage, the metocy pill. Rat-oulette: its one angled view through TRELLIS.2 or Hunyuan3D 2.1 (single picture; its other views didn't match). Giant lying sheet is drawn flat on his back with the rock as a pillow: build it upright, lay it down in Godot.
  - **Status 11/28:** ~~GLBs made, decimate before importing~~ **In the game (ebain, 11/28):** casino set pieces (the Cage, both Squeakjack / Brie-carat / Rat-oulette tables, all 16 Cheddar Slots, the Cheese Wheel), the 3D metocy (Mart counter + castle hover, slowly turning; the 2D icon `metocy.png` is now a render of it), the standing giant at the Pass (fights too). Lying + sitting giant stay cards. The two "capsules" joke lines are unchanged (Ebain: leave the wording for now). Decimated to ~35–50K faces (the pill can't go lower without losing its texture; Godot LODs it), 23 MB total in `godot/assets/wangp/`. Cheese Wheel no longer idle-spins (its wheel is cut out of the scan; the edge shows when turned).
  - **Later:** Mattias talking shots (castle welcome, "You had called?") wait until his lines are voiced.
- ~~**Bug: Diddy Chud music video cameras clip into the canyon walls**~~ **Fixed (ebain 11/28):** the high-left, right-side, intro and solo-sweep shots pulled in off the cliffs, rocks drawn two-sided during the video, camera near plane 0.2. `tools/test_chud_cams.gd` checks every shot.

## Done (summarized)

- Status hover tooltips, Lykor Mog + "on some type shi" close-ups, sleeping Diddy Chud Giant (smooth wake-up), Metocy Map in inventory, Skorn facing direction, HP carries between fights + rest spots, voice no longer goes quiet after skipping a line, Dulbers turns into a demon on the Mart refuse path, Diddy Chud snore sound that gets louder the closer you get, goblin band that follows you playing the village song ("Dat bih fire mud" / "Y'all could get lost?"), Lykor no longer blocks Skorn on the throne, wooden signs instead of floating village labels, Esc ends optional conversations, chapter title shown once at New Game, Settings → Music: Play once (11/22).
