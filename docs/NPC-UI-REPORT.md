# NPC Rthro fit and Pip-Boy UI report

Branch `t3/npc-rthro-ui`. No Studio, Blender or computer-use session was used. Nothing here was seen on screen.

## 1. NPC bodies

### Findings (measured from the shipped data with a script, not guessed)
- Guides (`cab/TripoData0-4`): soles are exactly at y=0 and crowns at 32000 for all five, and the client already centres them, so the data itself does not float. If a guide still floats in game, look at the server proxy placement (`ground.put` in `fresh/TripoActors.luau`) or terrain, not the mesh.
- Guide heights were inconsistent: 5.9 to 6.8 studs for guides against 5.5 for workers and vendors.
- Footprints differ a lot: Warden Sable spans 0.70 of her height across (arms out), Rook 0.55, Kit 0.51; Quaternius workers are about 0.38 wide, Rocketbox vendors about 0.32.
- Worker and vendor soles sit at y=0 in every clip. Worker walk clips dip the crown to about 0.96 of height.
- Rocketbox crew and vendors are narrow, small-headed realistic humans; Quaternius workers are chunky. That is the visible inconsistency.

### What changed
- New `cab/Rthro.luau`: one standing height (5.5 studs), per-role height scales, profiles (`stylized`, `realistic`, `tripo`, `identity`) with HeadScale/WidthScale-style numbers, a head blend above the neck with crown renormalised so soles and crown stay put, and a span cap (width 0.60 and depth 0.45 of height) so spread arms never read wider than an Rthro shoulder line.
- `WorkerMesh` (stylized, numerically unchanged), `WorkshopMesh` (realistic: head x1.12, width x1.06, span cap from the first idle pose) and `TripoContacts.client` (tripo: head x1.06, span cap) go through it. Kit stays on the identity fit because `KitMotion` poses from raw coordinates.
- Guide heights in `fresh/TripoActors.luau` now come from the Rthro table: Vale 5.83, Rook 5.5, Sable 5.94, Kit 5.28, Penny 5.39.
- Tests: new `tests/rthro-fit.luau` (maths, plus the five real guide meshes decoded from the repo and the height list kept in step with the server file). `worker-mesh`, `workshop-mesh` and `guide-budget` got the Rthro module stub; `workshop-mesh` builds with the identity profile so its exact-geometry checks stay exact.

### Not done / limits
- The Rthro numbers are design targets, not extracted from Diego's store references (Bacon Girl, Rthro Templates, Soldier, Summer R15, Malty, Robot, Protectron, power-armour zombie, Zomboss). I could not fetch them and added none as a runtime dependency. Head x1.12 and width x1.06 are guesses; they are single constants in `Rthro.profiles`.
- These are baked vertex clips, not R15 rigs. I did not build real R15 MeshParts with Motor6Ds, HumanoidDescription scales, HipHeight calibration or Accessory attachments. Pipeline A (headless Blender prep, then Studio Avatar Setup) was not run. Needs Diego: Studio Import 3D, Avatar Setup auto-rig, and a 3-angle Play-mode screenshot of an R15 run/aim animation.
- Creature refs (robot, Protectron, zombies) are not touched; the rat and drones use the `stylized` identity fit.
- Worker walk strides in `WorkerDisplay` assume 5.5 studs, which is unchanged.

## 2. Pip-Boy UI

### What changed
- `cab/AmberUI.luau` is the shared theme: phosphor green text on near-black green glass, amber and rust kept for warnings, `Code` body and `RobotoMono` headings, hairline strokes. Existing names (`fill`, `cream`, `amber`, ...) are kept so Dispatch, FirstWatch, GameOver and RoleKit restyle without edits.
- `UI.tone` maps any colour into the palette: neutrals and desaturated or dark warm tones become green; saturated amber, reds and blues keep their meaning. It is idempotent.
- `UI.skin`/`UI.watch` recolour, retype, square the corners and add corner brackets plus 4 px scanlines (a shared EditableImage tile, brackets only if it is unavailable) to solid card panels that have no layout child. A layout added later removes the chrome.
- New `cab/PipBoyTheme.client.luau` watches every ScreenGui in PlayerGui (Ledger, Charter, FieldGuide, County, Siege, Echo and the src/client panels included) and re-applies the palette when panel code recolours. Opt out with a `NoPhosphor` attribute.
- Sizes, text, controls, 44 px targets and gamepad logic are untouched. Fonts change to monospace (about 5% wider per character), so unwrapped labels could clip.
- Test: `tests/pipboy-theme.luau`.

### Untested
- Appearance in Studio on any device, scanline texture creation (EditableImage, `ImageLabel.ImageContent`), Interactable behaviour of the chrome, mobile and controller layouts, and whether any intentionally coloured element (map pins, bars) is recoloured too aggressively. Stencil lettering is not available as a Roblox font; RobotoMono headings are the substitute.

## Test results
Run against a place built from this branch (`rojo build fresh.project.json`, then `scripts/yard-place`).
- Pass before and after: worker-display, worker-mesh, workshop-actor, workshop-mesh, workshop-line, vendor-pose, vendor-stream, characters, kit-motion, guide-talk, game-over-client, ledger-client, charter-roles, cache-wildlife, site-preview, economy-pacts-ui, place-map, replication. Guide-budget passes after a harness fix.
- New and passing: rthro-fit, pipboy-theme.
- Failing in a full sweep: the known airstrip, city-blocks, dry-jack, lime-works, saddle, county-drive, deadweight, maw-stream, field-jobs, relations, plus breaker, ore-tram and ranch, which stop with "cannot find the path" because the worktree has no `build/` folder. I did not investigate any of them.
