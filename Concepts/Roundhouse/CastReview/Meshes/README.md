# Character mesh review

These are local HD v2.5 exports reduced in Blender. Each file contains a texture. All five passed Blender reimport and the [triangle check](../../../../reports/roundhouse-cast.json). They have no skeleton or animation yet. Roblox Studio import and movement tests remain open.

| Download GLB | Source triangles | Final triangles including optics | Tripo source ID |
|---|---:|---:|---|
| [Odile](oracle.glb) | 19,979 | 19,387 | 01a276da-9233-7741-bc09-7b00b7799cde |
| [Sister Perpetua](sistermesh.glb) | 79,774 | 18,197 | 01a276de-3a08-70e4-bb30-1402685cb616 |
| [Cutter Rawls](bikermesh.glb) | 79,984 | 18,200 | 01a276dd-5b8c-7678-90ae-232e9993427a |
| [Vault Dweller](vaultmesh.glb) | 79,992 | 18,992 | 01a276db-c461-7c3e-af81-8884c35c1f04 |
| [Rust Devil](devilmesh.glb) | 79,996 | 18,595 | 01a276dc-895d-735b-b388-0af3e616d3f2 |

## Blender close-ups

| Initial reduction | Face pass |
|---|---|
| ![Perpetua before](sistermesh-before.png) | ![Perpetua after](sistermesh-face.png) |
| ![Cutter before](bikermesh-before.png) | ![Cutter after](bikermesh-face.png) |
| ![Odile before](oracle-before.png) | ![Odile after](oracle-face.png) |
| ![Vault Dweller before](vaultmesh-before.png) | ![Vault Dweller after](vaultmesh-face.png) |
| ![Rust Devil before](devilmesh-before.png) | ![Rust Devil after](devilmesh-face.png) |

The second pass welded seams before reduction and protected vertices on the front of the head. Perpetua, Cutter and Odile have face textures baked from their sheets. The lenses on Odile, the Vault Dweller and Rust Devil are separate geometry. Bind them to the head during rigging. Odile's mouth remains soft, Perpetua's fringe crosses the eyes at an angle and the Rust Devil's crest meets the lens housing. Check these in profile. The gear held in the generated hands also needs separation for animation.

[Character backgrounds and preview renders](../Travelers.md) · [World gallery](../../Fieldbook.md)
