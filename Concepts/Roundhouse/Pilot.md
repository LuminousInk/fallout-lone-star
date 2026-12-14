# No. 6 · Front casting study

**December 14, 8:57 AM Pacific** · Private Roblox Studio · [Overnight gallery](Overnight.md) · [Exchange and payroll](Exchange.md)

![New cab, pilot and nose with the yard power restored](six-copper.jpg)

## Same camera, same daylight, cold start

### Before

![Original pilot assembled from straight strips and two flat plates](six-original.jpg)

### After

![Swept replacement with flared, curved ribs and a raised number six](six-pilot.jpg)

Each rib curves forward at the bottom. The bumper turns back around the sides. The number has a cutout through the raised metal, and the glass has a stepped lens. Paint has worn through on the steel, the orange panels and the cream edges.

![Rib profile and raised orange end beam from a low angle](six-cheeks.jpg)

![Restored inspection lights after dark](six-beam.jpg)

The original cab and bumper looked flat from the bridge. The first mesh pass also lost the stem of the number six. Reversing the winding on that cut brought it back. The shots above come from Play mode with a fixed camera. Power was restored with a staged save. The side machinery, wheels, characters and surrounding structures still use their previous models.

## How to reproduce it

The [source](../../art/coach/pilot.py) builds the new surfaces, the number casting, a weather tile and a GLB for inspection. The shape follows the supplied orange train reference. The machine has Intel Arc graphics. I used [Manifold](https://github.com/elalish/manifold) for the raised numeral and [Trimesh](https://github.com/mikedh/trimesh) to calculate normals and verify the export. [TripoSR](https://github.com/VAST-AI-Research/TripoSR) remains an option for an isolated object. The single low-angle train image leaves the opposite side and much of the wheel assembly hidden. [TRELLIS](https://github.com/microsoft/TRELLIS) specifies an NVIDIA GPU with at least 16 GB. No inference service or cloud worker was used.

```powershell
python -m venv .tools/coach
.\.tools\coach\Scripts\python.exe -m pip install --only-binary=:all: -r art/coach/requirements.txt
.\.tools\coach\Scripts\python.exe art/coach/pilot.py
node tests/pilot.cjs
```

The GLB in `build/SixPilot.glb` contains the colored mesh. The game applies the separate weather tile. The client reads 15,300 vertices, 13,912 triangles and a 256 × 256 RGBA texture from the place. A local mesh replaces the covered surfaces within 235 studs, then releases past 350. Studio confirmed the texture, unload and reload. The original shapes keep handling collisions. Edit view and clients without a mesh allocation retain the original front. Mobile memory and frame time still need measurement.
