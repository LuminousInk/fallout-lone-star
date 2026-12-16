# Fallout Lone Star

[**Screenshot log folder**](docs/progress/) · [**Progress and workplan**](#progress-and-workplan) · [**Latest Gemini handoffs**](docs/WORK-QUEUE.md#gemini-checklist)

[**Gemini Carbon completion brief**](docs/GEMINI-CARBON.md) · [Headless terrain survey](docs/phase-one-relief.jpg)

[**Browse all locations in Roblox Studio**](docs/locations/README.md) · [Build notes and open work](fresh-notes.md)

[![Copper Breaks suspension bridge](docs/locations/Ore-Channel.jpg)](docs/locations/README.md#copper-breaks)

This branch contains the 1–4 player rebuild. Start at the Boneyard in Strawn. Salvage scrap, build fences at the workshop and start a wave at the defense pump. Follow the western tracks to the Copper Breaks trail or head east toward the refinery.

## Progress and workplan

**December 16, 2026** · [District loading results](docs/slices-verification.txt) · [Previous build 338adab](https://github.com/LuminousInk/fallout-lone-star/commit/338adab) · [37 gameplay and world checks](docs/pairs-verification.txt) · [9 Gemini follow-up checks](docs/gemini-verification.txt)

Checked items passed their headless checks. The [screenshot log](docs/progress/) labels the two Rust-Maw previews as offline renders. The [Studio gallery](docs/locations/) covers earlier builds.

- [x] **District loading** now spreads construction over multiple frames and checks both players when they share a terrain tile. [Before and after](fresh-notes.md#district-loading--december-16)
- [x] **Terrain streaming** prioritizes occupied vehicles and players, prepares districts in batches and extends the horizon to nine rings.
- [x] **Foundations and Route 5** include supported landings, folded ramps, roof shadows, conveyor and pipe supports, and a connected route to the relocated Wattz outlet.
- [x] **Faction jobs** change all seven districts visibly. Camp codes restore completed jobs and unfinished handoffs.
- [x] **Trade and defense** connect settler shifts, cargo deliveries, route safety and alliance bonuses to Strawn's gate watch.
- [x] **Save compatibility** keeps the nine original FLS2 slots in order. Road and building placement leave the terrain heightfield unchanged.

### Next in order

- [ ] **1. Profile streaming.** In isolated Studio sessions, send four drivers in different directions. Measure frame times against the 60 FPS target and check for missing road surfaces at speed.
- [ ] **2. Inspect the route.** Drive Phantom to Wattz and Perdido, check the Comanche turn and walk the Rust-Maw crossings. Inspect supports and signs in daylight and a storm.
- [ ] **3. Play a full co-op loop.** Test solo, two-player and four-player sieges, the shared Governor handoff, freight payments, a lost wave and a host change. Check touch and controller input.
- [ ] **4. Resolve findings and record evidence.** Retest fixes, tune payouts and wave difficulty, then add dated Studio screenshots to the log. Publishing remains a separate decision.

[Detailed checklist and test evidence](docs/WORK-QUEUE.md#gemini-checklist)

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
