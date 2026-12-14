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
foreach ($slot in 1..5) { node art/cast/encode.cjs "build/Relic$slot.bin" }
node art/field/patina.cjs
node tests/relics.cjs
```

The binary payload holds vertex and triangle counts, a palette and indexed triangles. Positions are signed shorts in units of 1/8192 stud. Per-vertex shading and one shared 256×256 scratch texture add wear. The client builds fixed-topology meshes from the compressed payloads. The active and previous slots share one texture. Denied image allocation leaves the vertex finish intact. Failed mesh allocation leaves the animated native model in place.

Inspection uses [spr](https://github.com/Fraktality/spr/tree/665be1721c2a85e5cdfd9d44888d85dfc920626a) under its [MIT license](../../licenses/spr.txt). The checked-in source allows a local build without contacting GitHub. Optional development tools in scripts/stack.ps1 stay under .tools. No asset publishing is required.

[Studio screenshots](../../Concepts/Roundhouse/FieldKit.md)
