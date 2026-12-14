# Brazos · Character production

[Studio captures](../../Concepts/Roundhouse/Cast.md) · [Blender sources](models) · [Rig checks](../../reports/roundhouse-raea.json)

The 21 skinned actors cover five human faction leaders, the ghoul Winona Pruitt, eight original human roles and seven additional settlement residents. Up to eight residents have individual bodies, clothes and rigs. The rest of the town still contributes to staffing, development and income. Ticket, Wendell-7, the Ironhides, the combat machines and player costumes still use their own rigs. Envoy5 is Odessa and Envoy2 is the Republic officer. [Envoy7](../../Concepts/Roundhouse/Sinkhole.md) uses a reshaped face, a fitted ivory hat and a charcoal jacket with a pair of cards in the breast pocket. There is no Envoy4 mesh in this set because that role is a robot.

## Runtime

The place contains compressed triangle, joint, vertex weight and color data in the Mesh modules in src/shared. CastSkin creates one local MeshPart per nearby actor using Roblox EditableMesh. All duplicates of the same character share geometry. Each instance has independent bones, blink timing, movement and jaw motion. The gameplay rig still receives server poses and supplies interaction points. The cosmetic mesh has no collision, touch or query participation.

The live path loads one model at a time, nearest first, within 145 studs. The client releases the model past 180 studs. It keeps an unused template for at most 18 seconds and drops idle entries early under memory pressure. Fixed topology reduces the steady-state memory cost. The older geometry remains visible until a complete replacement exists. Slow devices, disabled mesh APIs or an exhausted budget may leave the lower-detail version visible.

The [Roblox EditableMesh reference](https://create.roblox.com/docs/reference/engine/classes/EditableMesh) describes restrictions on published experiences. This build was tested in the local Studio QA place only. No remote asset upload or live setting change is required for the tested workflow. Materials use vertex colors, baked contact shadows and real-time Roblox lighting. Pocket, garment, belt, hair and boot clearances still warrant inspection during extreme poses. Mouth motion is timed to captions. There is no voice-driven lip sync.

## Regeneration

The regular release uses the committed Luau payloads. It needs Node with Zstd support. Blender and Raea are only needed for asset work. The authoring machine used Blender 5.3, Node 24.22.2 and Raea 0.2.0 for Windows.

```powershell
.\art\cast\fetch.ps1
New-Item -ItemType Directory -Force -Path build | Out-Null
$blender = 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe'
& $blender --background --factory-startup -t 6 --python-exit-code 1 --python art/cast/export.py
node tests/cast.cjs
.\art\cast\check.ps1
```

Append `-- Envoy5 Envoy2` to the Blender invocation for a partial export. The generator always writes the affected Luau files. It stages the .blend and .glb files under build. Review them before copying .blend files to models. These are editable armatures and separate material slots. Exporting again from the scripts does not read manual edits from a .blend.

- anatomy.py reads the downloaded data, selects adult shapes and derives joint centers.
- sculpt.py poses the limbs, builds the gloved and clothed surfaces and prepares a reduced mesh.
- tailoring.py adds the faces, drapery, structured clothing, leatherwork, insignia and mechanical assemblies.
- export.py creates Blender armatures, triangulates the surface, samples occlusion and saves the game mesh and interchange files. encode.cjs packs the result. The bind frames in the data are absolute. Bone instances use local offsets.
- tests/cast.cjs checks the compressed payloads, indices, bone membership, grounding, blended influences and size budgets for every model.
- check.ps1 runs the local [Raea Windows release](https://github.com/shinyobjectz/raea/releases/tag/v0.2.0) from .tools/raea-0.2.0/raea/bin/raea.exe with networking disabled. The release archive was checked against SHA-256 `e7f038a32f76c66bd3f396d70181e7ac7c9e5edb8db9638b5c69940b43555286`. Its rig and triangle checks pass. Every figure triggers a warning for small disconnected pieces. The faces and clothing use separate details, including eyes, studs and fittings. Automatic removal would also delete intentional parts. These are open game surfaces and are unsuitable as printable solids.

## Asset provenance

The base topology, deformation targets, game rig data and initial skin weights came from the [MakeHuman community MPFB repository](https://github.com/makehumancommunity/mpfb2/tree/0bf1118c5918b60c6f86c7ad7f05fa3cf1012613/src/mpfb/data) under its [CC0 asset terms](https://github.com/makehumancommunity/mpfb2/blob/0bf1118c5918b60c6f86c7ad7f05fa3cf1012613/LICENSE.ASSETS.md). The source credits Data Collection AB, Joel Palmius and Jonas Hauquier. assets.lock fixes each input by Git object hash. The fetch script downloads data only. The character builder does not embed third-party plugin code. Odessa’s mask, veil, halo and equipment interpret the reference supplied for this project.
