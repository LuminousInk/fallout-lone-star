# Gemini review guide · Fallout Lone Star

**Review the 1–4 player Roblox rebuild on `fix/terrain-and-loop`.** The [current gameplay snapshot](https://github.com/LuminousInk/fallout-lone-star/tree/1110ce6f7ff70a865e1bfbc4ad80ab2021bb8e0d) is `1110ce6`, December 16, 2026. See the [65 passing checks](candidate-20261216-111104.txt) and [remaining release work](WORK-QUEUE.md). The default branch has older game files. Start with [fresh.project.json](../fresh.project.json) and [Start.server.luau](../fresh/Start.server.luau). If either is missing, report the branch or access problem before assessing the game.

## Review request

Identify the five issues most likely to spoil a four-friend play session. Prioritize lost progress, blocked objectives, server stalls and ways to bypass the economy. For each finding cite a file and symbol, describe a reproducible failure or label the risk as unverified, then propose a fix and a test. End with an ordered checklist separating headless work, Studio checks and release blockers. Keep the review read-only.

## Where to look

| Player scenario | Source | Evidence |
| --- | --- | --- |
| Four vehicles separate, then two players cross the same loading boundary. Can either lose ground or miss a stop? | [StreamPass](../fresh/StreamPass.luau), [MovingCrew](../fresh/MovingCrew.luau), [BuildSlice](../fresh/BuildSlice.luau) | [Driver simulation](../tests/moving-crew.luau), [district comparison](../tests/assembly-slices.luau) |
| The host leaves with freight and a district delivery in progress. Can the next host finish each exactly once? | [CampCheckpoint](../fresh/CampCheckpoint.luau), [Enterprise](../fresh/Enterprise.luau), [Governor](../fresh/Governor.luau) | [Host change](../tests/commerce-host.luau), [handoff](../tests/governor.luau) |
| Settlers refine scrap, load a pickup or run a caravan. Do route safety, alliances and Caps purchases matter? | [Commerce](../fresh/Commerce.luau), [Workforce](../fresh/Workforce.luau), [Pacts](../fresh/Pacts.luau), [freight](../fresh/TruckFreight.luau) | [Trade](../tests/enterprise.luau), [pact orders](../tests/pacts.luau) |
| Four players defend three approaches, lose a siege and retry. Check shared supplies, rewards and recovery. | [Loop](../fresh/Loop.luau), [Horde](../fresh/Horde.luau), [Pulse](../fresh/Pulse.luau), [Round](../fresh/Round.luau) | [Crew simulation](../tests/pulse-crew.luau), [waves](../tests/horde.luau) |
| Drive Phantom to Wattz, turn at Last Exit, then walk Rust-Maw. Check directions, support and clearance. | [GPS](../cab/Route.luau), [roads](../fresh/Plan.luau), [foundations](../fresh/DistrictKit.luau), [placement](../fresh/Ground.luau) | [Support checks](gemini-verification.txt), [visuals](#visual-evidence) |

## What the evidence supports

- **Current build** · [15 final headless checks](slices-verification.txt) passed. The second section records 15 additional checks on the preceding build. The comparison matched 10,668 parts on synthetic terrain. The 4 ms construction threshold tells the builder when to pause. It cannot establish 60 FPS.
- **Earlier builds** · [Gameplay results](pairs-verification.txt) and [the two Gemini handoffs](WORK-QUEUE.md#gemini-checklist) document the trade, route and support changes. Recheck claims affected by later edits.
- **Still open** · Four-client frame times, network behavior during host changes, full-speed vehicle contact, controller and touch input, and live economy balance. [Next steps](../README.md#next-in-order)

## Constraints

Keep the 16,384 × 16,384 heightfield independent of roads and buildings. Preserve zero terrain pads and the nine [FLS2 keys in wire order](../fresh/Slots.luau). Check the Wattz-before-Sinkhole buyout separately from the reverse order. Keep payouts, votes and combat resolution server-owned.

Use the [world book](Lone-Star-World-Book.md) for intent and the mapped Luau files for current behavior. Skip encoded mesh payloads, binary assets and old concept projects during source review. [Build instructions](../README.md#build-locally) · [Project rules](../AGENTS.md) · [Terrain guide](WASTELAND.md)

## Visual evidence

The [Studio gallery](locations/) contains earlier local captures. The [dated screenshot log](progress/) labels the Rust-Maw images as offline previews. Cite the image and build when reporting a visual defect. The [terrain survey](phase-one-relief.jpg) shows the wider map.

[Detailed engineering notes](../fresh-notes.md) · [Historical Phase 1 brief](GEMINI-PHASE-1.md)
