# Gemini review guide · Fallout Lone Star

Review the working branch `fix/terrain-and-loop`. Start at [Start.server.luau](../fresh/Start.server.luau). The December 16 17:01 build passed 71 checks. A follow-up removed the custom Mawclaw substitute. Morph is wave 30, Colossus 40 and the supplied Bullhorn rig returns at 50 until the requested armored creature is supplied. The earlier gallery is historical. Rivet Camp and Forge have salvage, San Saba has two static speakers. A full playthrough remains unverified.

## December 16 placement review

Gemini received a focused code export and the standalone inventory. Its ranking favored Flight 27, Rivet Camp, Rivet Forge, the Monaco and Scrapjaw. All five were already represented. It reproduced the inventory boundaries but undercounted the 2,383 numeric entries. Treat this as a shortlist. A separate audio reference file brings the total to 2,384.

- [x] Use the supplied boss at 50 and retain reinforcement triggers.
- [x] Move the Forge salvage off the centerline. Add the existing workbench, terminal and tool case with slope checks. Use the county scanner registration path.
- [x] Move the Flight 27 assembly as one model from its exported origin. Preserve terrain samples and cargo offsets.
- [ ] Visit (-1856, -1088) in Studio. Verify desk support, scan from the terminal, strip the case, then rescan. Re-enter the tile and check for duplicates.
- [ ] Visit (832, 4160) and verify the fuselage sits on the slope and both cargo prompts work. Play waves 30, 40 and 50 with four clients.
- [ ] Verify source and permissions before replacing Bullhorn with the requested uploaded creature.

## Next review question

Read [the inventory](models/INVENTORY.txt) and [current placements](models/PLACEMENT.md). Rank five existing models by district, exact ID, approach landmark, placement offset, gameplay purpose and overlap risk. Prefer supplied assets and existing cleaned kits. No invented replacements, new downloads, scripts from models, terrain pads, save-slot changes or publishing. Give one small placement fix with file, symbol and test. Identify gaps in your evidence.

Inventory rows count descendants of the first exported root per local file. Names may be generic or duplicated. Script counts are informational. The 1,020 [previews](models/) are a search subset. Neither an inventory entry nor a preview proves permission or runtime placement. Binary kits stay local.

## Where to look

| Player scenario | Source | Evidence |
| --- | --- | --- |
| Four vehicles separate, then two players cross the same loading boundary. Can either lose ground or miss a stop? | [StreamPass](../fresh/StreamPass.luau), [MovingCrew](../fresh/MovingCrew.luau), [BuildSlice](../fresh/BuildSlice.luau) | [Driver simulation](../tests/moving-crew.luau), [district comparison](../tests/assembly-slices.luau) |
| The host leaves with freight and a district delivery in progress. Can the next host finish each exactly once? | [CampCheckpoint](../fresh/CampCheckpoint.luau), [Enterprise](../fresh/Enterprise.luau), [Governor](../fresh/Governor.luau) | [Host change](../tests/commerce-host.luau), [handoff](../tests/governor.luau) |
| Settlers refine scrap, load a pickup or run a caravan. Do route safety, alliances and Caps purchases matter? | [Commerce](../fresh/Commerce.luau), [Workforce](../fresh/Workforce.luau), [Pacts](../fresh/Pacts.luau), [freight](../fresh/TruckFreight.luau) | [Trade](../tests/enterprise.luau), [pact orders](../tests/pacts.luau) |
| Four players defend three approaches, lose a siege and retry. Check shared supplies, rewards and recovery. | [Loop](../fresh/Loop.luau), [Horde](../fresh/Horde.luau), [Pulse](../fresh/Pulse.luau), [Round](../fresh/Round.luau) | [Crew simulation](../tests/pulse-crew.luau), [waves](../tests/horde.luau) |
| Drive Phantom to Wattz, turn at Last Exit, then walk Rust-Maw. Check directions, support and clearance. | [GPS](../cab/Route.luau), [roads](../fresh/Plan.luau), [foundations](../fresh/DistrictKit.luau), [placement](../fresh/Ground.luau) | [Support checks](gemini-verification.txt), [visuals](#visual-evidence) |

## What the evidence supports

- **Historical slice checks** · [15 final headless checks](slices-verification.txt) passed. The second section records 15 additional checks on the preceding build. The comparison matched 10,668 parts on synthetic terrain. The 4 ms construction threshold tells the builder when to pause. It cannot establish 60 FPS.
- **Earlier builds** · [Gameplay results](pairs-verification.txt) and [the two Gemini handoffs](WORK-QUEUE.md#gemini-checklist) document the trade, route and support changes. Recheck claims affected by later edits.
- **Still open** · Four-client frame times, network behavior during host changes, full-speed vehicle contact, controller and touch input, and live economy balance. [Next steps](../README.md#next-in-order)

## Constraints

Keep the 16,384 × 16,384 heightfield independent of roads and buildings. Preserve zero terrain pads and the nine [FLS2 keys in wire order](../fresh/Slots.luau). Check the Wattz-before-Sinkhole buyout separately from the reverse order. Keep payouts, votes and combat resolution server-owned.

Use the [world book](Lone-Star-World-Book.md) for intent and the mapped Luau files for current behavior. Skip encoded mesh payloads, binary assets and old concept projects during source review. [Build instructions](../README.md#build-locally) · [Project rules](../AGENTS.md) · [Terrain guide](WASTELAND.md)

## Visual evidence

The [Studio gallery](locations/) contains earlier local captures. The [dated screenshot log](progress/) labels the Rust-Maw images as offline previews. Cite the image and build when reporting a visual defect. The [terrain survey](phase-one-relief.jpg) shows the wider map.

[Detailed engineering notes](../fresh-notes.md) · [Historical Phase 1 brief](GEMINI-PHASE-1.md)
