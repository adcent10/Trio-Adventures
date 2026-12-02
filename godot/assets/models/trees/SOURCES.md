# Hills 3D Trees (`godot/assets/models/trees/`)

Realistic `.glb` tree models for Terrain3D planting in the Hills. All models are **CC0 (Public Domain)** — free for personal and commercial use with no attribution required.

| File | Category | Native Height | Size | Source | License |
|---|---|---:|---:|---|---|
| `oak_tree.glb` | Big leafy (Oak) | ~8.6 m | 6.18 MB | [Innerscene — Oak street tree, detailed leaves](https://www.innerscene.com/tools/library/3d-parts/oak-street-tree-detailed-leaves-a273fef9) | CC0 |
| `silver_birch.glb` | Big leafy (Birch) | ~14.2 m | 4.90 MB | [Innerscene — Mature silver birch tree](https://www.innerscene.com/tools/library/3d-parts/mature-silver-birch-tree-8e297753) | CC0 |
| `olive_tree.glb` | Big leafy (Gnarled broadleaf) | ~6.1 m | 4.21 MB | [Innerscene — Mature olive tree](https://www.innerscene.com/tools/library/3d-parts/mature-olive-tree-bc261a43) | CC0 |
| `scots_pine.glb` | Pine | ~17.4 m | 2.11 MB | [Innerscene — Mature Scots pine tree](https://www.innerscene.com/tools/library/3d-parts/mature-scots-pine-tree-280307e1) | CC0 |
| `norway_spruce.glb` | Pine / Evergreen | ~16.0 m | 2.07 MB | [Innerscene — Mature Norway spruce tree](https://www.innerscene.com/tools/library/3d-parts/mature-norway-spruce-tree-48c2566f) | CC0 |
| `dead_quiver_trunk.glb` | Dead / Spooky | ~2.0 m (scale up 2–3×) | 2.27 MB | [Poly Haven — Dead Quiver Trunk](https://polyhaven.com/a/dead_quiver_trunk) (1k glTF packed into single `.glb`) | CC0 |

Notes:
- Run `godot --headless --path godot --import` (or open in the Godot editor) so `.import` files are generated before pushing to `main`.

## Poly Haven trees (11/30, ebain) — `ph/<name>/textures/` + `merged/<name>.scn`
Real-textured CC0 models from Poly Haven, merged + simplified by `tools/merge_trees.gd` (MERGE_SRC=res://assets/models/trees/ph,
MERGE_MAX=25000). Only the 1k textures are in git; re-download the `_1k.gltf` + `.bin` from Poly Haven to re-merge.

| Name | Used in | Source | License |
|---|---|---|---|
| `quiver_tree_01` | the Pass hills | [Poly Haven — Quiver Tree 01](https://polyhaven.com/a/quiver_tree_01) | CC0 |
| `quiver_tree_02` | the Pass hills | [Poly Haven — Quiver Tree 02](https://polyhaven.com/a/quiver_tree_02) | CC0 |
| `searsia_lucida` | the Pass hills (scrub) | [Poly Haven — Searsia Lucida](https://polyhaven.com/a/searsia_lucida) | CC0 |

Tried and dropped: Pine Tree 01 (949 MB geometry) and Fir Tree 01 (478 MB) are film assets; Island Trees 01/02 and Tree
Small 02 lose most of their leaves when simplified to a game budget.

## Generated trees (12/01, ebain) — `gen/` textures + `merged/<name>.scn`
`broadleaf_a`, `broadleaf_b`, `spruce_gen`, `pine_gen`, `fir_young` are grown by `tools/make_trees.gd` (bark tubes +
alpha leaf cards, 4 LODs, ~1–11k tris at LOD0). They replace the Innerscene trees on every Terrain3D area (FOREST,
card trees); the Innerscene `.glb`s stay for `hills.gd`.

| File | What | Source | License |
|---|---|---|---|
| `gen/bark_brown_02_*_1k.jpg` | broadleaf bark | [Poly Haven — Bark Brown 02](https://polyhaven.com/a/bark_brown_02) | CC0 |
| `gen/pine_bark_*_1k.jpg` | conifer bark | [Poly Haven — Pine Bark](https://polyhaven.com/a/pine_bark) | CC0 |
| `gen/leaf_card_broad.png` | leafy sprig card: leaves cut out of Poly Haven's Island Tree 03 leaf texture, arranged on drawn twigs | [Poly Haven — Island Tree 03](https://polyhaven.com/a/island_tree_03) | CC0 |
| `gen/leaf_card_needle.png` | fir spray card, drawn (Python, made for the game) | — | ours |
