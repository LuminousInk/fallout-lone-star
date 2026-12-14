# Dryline art

The [Blender file](Dryline.blend) contains the five editable castings. The game adds separate moving dials, light segments, hands and base geometry in FPSRig. These are original fictional game props.

| Slot | Casting | Vertices | Triangles |
| --- | --- | ---: | ---: |
| 1 | Ember | 6,858 | 11,104 |
| 2 | Rattler | 7,814 | 12,892 |
| 3 | Sundog | 10,215 | 16,904 |
| 4 | Arcwell | 10,824 | 18,658 |
| 5 | Zenith | 9,272 | 15,212 |

Run from the project root with Blender 5.3 and Node 24. These commands regenerate the game files from the Python source and write a fresh editable copy in build. Save any manual edits separately.

```powershell
blender --background --factory-startup --python-exit-code 1 --python art/field/export.py
.\scripts\render-tools.ps1
.\scripts\bake.ps1
node art/field/patina.cjs
node tests/relics.cjs
```

The portable Go renderer traces 2,048 occlusion samples per vertex. The [offline plates](../../Concepts/Roundhouse/Bakes/README.md) show the casting alone. The lighting importer rejects changed geometry, topology and materials before encoding any slot. [Baked payload hashes](../../reports/roundhouse-bakes.json) allow comparison with a local run. To compile the render binary for an isolated Linux worker set GOOS to linux, GOARCH to amd64 and CGO_ENABLED to 0, then build art/field/bake.go. The worker needs that executable and the individual exported binary only. Run `./bake Relic1.bin Lit1 2048` for slot one and change both numbers for the remaining slots. Return .bin and .png files to build and run `node art/field/apply.cjs`.

The binary payload holds vertex and triangle counts, a palette and indexed triangles. Positions are signed shorts in units of 1/8192 stud. Per-vertex shading and one shared 256×256 scratch texture add wear. The client builds fixed-topology meshes from the compressed payloads. The active and previous slots share one texture. Denied image allocation leaves the vertex finish intact. Failed mesh allocation leaves the animated native model in place.

Inspection uses [spr](https://github.com/Fraktality/spr/tree/665be1721c2a85e5cdfd9d44888d85dfc920626a) under its [MIT license](../../licenses/spr.txt). The checked-in source allows a local build without contacting GitHub. Optional development tools in scripts/stack.ps1 stay under .tools. No asset publishing is required.

[Studio screenshots](../../Concepts/Roundhouse/FieldKit.md)
