# Freight assets

Six static wagons adapted from [Train Kit 1.1 by Kenney](https://opengameart.org/content/train-kit), with Guus Vermeulen and Tony Schaer credited in the [CC0 license](../yard/freight/License.txt). Commercial use and adaptation are allowed. The Roblox asset delivery service returned HTTP 401 for the 14 free third-party freight models tried, so these wagons use the CC0 kit.

All GLBs include wheels. The pivot is centered between wheel bottoms, Y up, Z along the rails. Each wagon is 11.7 studs wide and 38 studs long including the couplings. The importer keeps positions, normals, indices and baked vertex colors. Each file has one identity-transform node and no external texture dependency.

| GLB | Original carriage | Height in studs | Triangles |
| --- | --- | ---: | ---: |
| box | container-red | 15 | 1,242 |
| tank | tank-large | 15 | 1,146 |
| flat | flatbed with stanchions | 10 | 1,070 |
| hopper | box, open top | 13 | 1,076 |
| coal | coal | 15 | 1,184 |
| lumber | lumber | 13 | 1,170 |

The prepared GLBs are included. To reproduce them, save the [original archive](https://opengameart.org/sites/default/files/kenney_train-kit_0.zip) at `build/freight-kenney.zip`. Run `py yard/freight/prepare.py` from the project root with Pillow installed. The converter checks the original archive hash before reading any models.
