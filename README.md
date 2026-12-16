# Fallout Lone Star

[**Gemini Carbon completion brief**](docs/GEMINI-CARBON.md) · [Headless terrain survey](docs/phase-one-relief.jpg)

[**Browse all locations in Roblox Studio**](docs/locations/README.md) · [Build notes and open work](fresh-notes.md)

[![Copper Breaks suspension bridge](docs/locations/Ore-Channel.jpg)](docs/locations/README.md#copper-breaks)

This branch contains the 1–4 player rebuild. Start at the Boneyard in Strawn. Salvage scrap, build fences at the workshop and start a wave at the defense pump. Follow the western tracks to the Copper Breaks trail or head east toward the refinery.

## Co-op beta

[Roblox beta for collaborators](https://www.roblox.com/games/97625740054613)

The [Studio gallery](docs/locations/README.md#co-op-beta) shows the grounded siding, oil leases, derailed cars and Kit. On foot, press T near a guide to talk. Use the mailboxes to copy and restore your camp code. The static Tripo contacts and locomotive have fallback models when mesh access is unavailable.

## Build locally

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
