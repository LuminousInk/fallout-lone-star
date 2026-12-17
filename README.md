# Fallout Lone Star

A Roblox co-op rebuild for 1–4 players. Start at the Boneyard in Strawn, assign settlers, haul freight and defend the camp against Ironhide waves.

**[Living world board](docs/WORK-QUEUE.md)** · [1,020 model previews](docs/models/) · [Screenshot log](docs/progress/) · [Studio gallery](docs/locations/) · [Build locally](#build-locally)

## Release review · December 16

[Current handoff](docs/GEMINI-CARBON.md) · [2,384 local files indexed](docs/models/INVENTORY.txt) · [Placement map](docs/models/PLACEMENT.md)

Studio previews and local builds are separate from the public beta. The December 16 17:20 Pacific build passed 71 checks plus a separate class test. [Studio intake and workshop previews](docs/progress/) cover a solo start. Published save recovery, physical controls and sustained performance remain open.

[Start here for code review](docs/GEMINI-CARBON.md) · [Release checklist](docs/WORK-QUEUE.md) · [Previous runs](docs/checks/) · [Historical notes](docs/WORK-HISTORY.md)

**Local scenery kit** · [See the new Studio shots](docs/progress/) and [how to build the scenery](docs/models/PLACEMENT.md). The local place includes the kit. A plain Git checkout omits those third-party model files.

## Starting a camp

Choose Scout (+3 speed), Guard (+25 health) or Mechanic (+1 scrap per yard or refinery crate). The first confirmation chooses the crew charter for this server. Settlers start with 2 scrap, Traders get 1 scrap and +1 speed, Soldiers get 1 scrap and +8 health, Pilgrims get +15 health and Raiders get +2 speed. Starting scrap requires an empty camp. These choices do not change saved slots.

At the workshop, select a fence and confirm for 3 scrap. Every fence cuts breach damage by 3, plus 2 on its east or west lane or 1 on the shared south approach.

## Co-op beta

[Roblox beta for collaborators](https://www.roblox.com/games/97625740054613)

**Controller menus** · D-pad Down opens the map. Choose a county route or switch to Wilderness. Use A to select and B to close. At a locker, Down withdraws supplies while the prompt is visible. Step away to open the map. D-pad Up opens the desk. In Allies, move down from the tab to reach a pending pact vote.

**District relief** · After completing a job, keep the district selected on the map. On foot near the district, the GPS names the local relief worker when one is on duty. Hold K or D-pad Left beside them to open Allies. Down from the tab selects an available local action. Send one good to raise trust by one, or spend two trust to repair up to 12 hull. Check the displayed freight bonus and repair changes before committing. At San Saba, sending dressings to camp leaves the ward unstaffed.

**Fleet controls** · Use E to drive or F to ride. On a controller use X to drive or B to ride. Use the exit button, keyboard X or D-pad left to step onto clear ground. If both doors are blocked, move the vehicle to open ground. Jump still works.

**Caravan escort** · Open Last Exit, assign a caravan driver and refine one good. Park in the pickup bay at Strawn (E -237, N 40). In Trade, dispatch a caravan from the driver’s seat. Open the map and choose **Escort both stops**. Meet the returning truck within 100 studs at each gold diamond. Turn toward home while waiting at the first point. Each meeting pays the team up to 2 extra Caps, subject to wallet space after the delivery payment.

**Crew rescue** · If a teammate falls within 135 studs on safe ground, you have 15 seconds to reach the marker. Hold Q, the right bumper or the touch prompt for 1.5 seconds to revive them with half health. The fallen player can press R, controller Y or the return button to go back to Strawn. Solo respawns are unchanged.

The [Studio gallery](docs/locations/README.md#co-op-beta) shows the grounded siding, oil leases, derailed cars and Kit. On foot, press C or controller Y near a guide to talk. T opens the desk. At Strawn, the host can use the mailboxes to copy or restore a camp code. Keep a copy before leaving. In a published server, choose **Back up online** at Save camp to store one personal checkpoint. Replacing it requires a second press. If the backup stays unconfirmed, keep the code and check the online slot before leaving. At Restore camp, select the online wave and press **Restore** to apply it to the whole crew. When the host leaves, the next player in join order gets a brief notice and takes over camp saves. They keep the shared session and see their own online slot. Wave checkpoints stay on the server until you back them up. Studio uses codes only. The static Tripo contacts and locomotive have fallback models when mesh access is unavailable.

## Build locally

For the current branch, run `./scripts/fresh-candidate.ps1` in PowerShell with Rojo and Lune on PATH. Each run creates a separate `build/candidate-<timestamp>/Lone-Star.rbxl` and a results log with the file hash. The checks cover the packaged place and gameplay simulations. Studio playtesting is separate.

Use Rojo and Lune from the repository root. Create the build directory if needed. Choose an unused output name to preserve earlier copies.

```sh
rojo build fresh.project.json -o build/local-raw.rbxl
lune run scripts/yard-place build/local-raw.rbxl build/local-play.rbxl
lune run tests/store-slice build/local-play.rbxl
lune run tests/boneyard build/local-play.rbxl
```

Open the play file in Studio and press Play. Terrain streams during play. The full locomotive mesh needs EditableMesh access. The nine save keys retain their original order.

## Source

- [World generation and server logic](fresh/) and [voxel terrain](strawn-world/)
- [Client controls and effects](cab/)
- [Terrain and ruin guidance](docs/WASTELAND.md)

The older Roundhouse concepts document previous iterations. Use the [Studio gallery](docs/locations/README.md) for the playable locations.
