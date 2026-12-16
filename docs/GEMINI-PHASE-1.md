# Lone Star | Completion brief for Gemini Carbon

**15 December 2026 · Pacific time · Roblox co-op for 1–4 friends**

[Working branch](https://github.com/LuminousInk/fallout-lone-star/tree/fix/terrain-and-loop) · [Phase 1 source snapshot](https://github.com/LuminousInk/fallout-lone-star/tree/05a8ccea674dc41916e442735152f6610a017b70) · [Studio gallery](locations/README.md) · [Field notes](../fresh-notes.md)

> Archived scope. [Current Gemini review guide](GEMINI-CARBON.md)

## December 15 handoff

Use the [Gemini checklist](WORK-QUEUE.md#gemini-checklist) for current status and the [field guide](../fresh-notes.md) for build evidence. The older Phase 1 checklist below records its original scope. Echo Pulse, district jobs, vehicle recovery, the terrain queue and emergency camp repairs now have separate checks. Live four-client testing remains open.

## Progress since the Phase 1 source snapshot

Use the [active work queue](WORK-QUEUE.md) and the current working branch for implementation. The streaming loop now holds terrain rings fixed across yields and samples local terrain coverage for fog. Two new bends take the western mainlines through lower saddles. Wider banks below Phantom resolved a local road grade warning. The headless corridor tests sampled 52 road segments and 2,219 rail spans including the spurs. No sampled water or terrain slopes above 35% remained. These are terrain tests only. Live views, collisions and driving are still open.

[Dry Jack Fuel & Ice](dry-jack-plan.png) is a new salvage stop and map destination at (448, −4440). Its footprint and reward binding passed headless checks. Inspect both in play. The original results below describe the earlier snapshot.

## Request to Gemini Carbon

Read the working branch, including [project rules](../AGENTS.md), [terrain guidance](WASTELAND.md), [world bible](../src/shared/WorldBibleCatalog.luau), [asset credits](DEPOT-SOURCES.md) and [active project](../fresh.project.json). Tell Codex exactly how to finish a playable beta. Return a prioritized engineering and art plan in Markdown. Cite actual paths and symbols at the reviewed commit. State any files you could not access. Treat the older concept builds as history.

1. Begin with the five biggest blockers to a successful evening with four friends, ranked by impact. Distinguish observations from hypotheses.
2. For each work item give a short ID, priority, dependencies, owner, files, exact steps, expected result, test command or Studio procedure, failure thresholds, recovery action and estimated effort. Identify which work is safe to parallelize without editing the same file.
3. For physical changes specify world X/Z, footprint, elevation sampling, street and rail clearance, sightlines, reused asset source and part budget. Use marked-up maps or coordinates for visual instructions. Identify unsupported or floating geometry from evidence.
4. For co-op changes specify authoritative server state, client feedback, duplicate claims, disconnects, reset rules, abuse checks and save compatibility. Give repeatable one-, two- and four-player tests.
5. Divide the response into headless work now, tasks requiring Studio later, release blockers and optional polish. Recommend a cut line if time runs short. Finish with a copyable ordered checklist for Codex. Do not publish, change permissions, spend money or run outside services.

## What exists

The active rebuild uses [fresh](../fresh/) for server logic, [cab](../cab/) for controls, HUD and effects, [strawn-world](../strawn-world/) for terrain, [kit](../kit/) for the sanitized model bank and [yard](../yard/) for the rail yard. The Rojo project maps WorldBibleCatalog from src/shared. Check the project file before suggesting edits to any older src systems.

The initial loop starts at Strawn. Collect scrap, build fences, trigger a wave at the pump, repel attackers and maintain the camp. Travel by foot or truck. The rails are route guides. No train driving is implemented. The Wattz spur starts at X 880, Perdido at X 2944. The refinery governor crate is at (4088, 843). Its shared objective advances from recover to deliver to online at No. 6 in Strawn, with eight scrap on completion. Verify this across clients. Five Tripo guides are stationary. Kit's separate glove, jaw and greeting rig prototype is outside the playable NPC system.

The [Roblox beta](https://www.roblox.com/games/97625740054613) was last confirmed private on build 06. The Creator Dashboard required sign-in. This branch contains newer local work. GitHub updates do not deploy to Roblox. Live join access, eligibility, mesh permissions and performance remain unverified.

![Offline relief derived from the Phase 1 height function](phase-one-relief.jpg)

*Offline map sampled every 32 studs, north up. Shows main corridors and selected stops. Earlier Studio photos in the gallery predate the latest landscape and lighting changes.*

## Constraints and schedule

- Phase 1 target is 8 PM Pacific December 15. The original work window ends at 12:05 AM Pacific December 17. This is a work window, not a promise that every feature will ship.
- Headless only while Diego plays. Leave Roblox Studio and Player alone. Use lightweight local checks. Later use isolated Studio copies when authorized. One integration build at a time.
- Work on fix/terrain-and-loop. Preserve local meshes, ignored files, builds, private assets, earlier places and backups. Never touch D:\CodexBackups. Keep external downloads and unreviewed scripts outside the mapped tree. Do not publish or spend money during scheduled work.
- Keep the 16,384 × 16,384 world. One yielding smooth voxel writer. No stacked terrain parts or road and building depressions. Fit foundations, wheels, rails and entrances to existing heights. No glowing rails. Preserve three open approaches to the Boneyard and the protected hill behind it.
- Preserve this FLS2 key order exactly — roundhouse, mission, wattz, webb, perdido, phantom, sinkhole, loop, rustmaw. STR1 camp codes are separate. They do not restore personal inventory, vehicle positions or FLS2 profiles. Version any extension before adding data. No new district slots for minor stops.
- Prefer owned Tripo meshes, approved static models and new free Creator Store or Toolbox kits. Record ID, author, usage terms, dimensions and permissions. Inspect scripts and strip executable content. Avoid tiny shadow casters and unnecessary touch/query/collision. Use modern task APIs and clean up events.
- Prioritize original, grounded Texas wasteland scenery, asymmetrical aged structures, sun-bleached roads, broken industrial silhouettes and readable routes. Keep the seven faction sites individually recognizable and at least as large as the Boneyard. Diego's layout approval precedes final trim.

## Ordered work plan

### 1 · Terrain and wilderness

- [x] Add five branching dry drainage systems, ridge spurs, ten caprock formations and eastern dunes in fresh/Plan.luau. Adjust the overlapping Mile 47 faults to open a pass.
- [x] Vary moisture, scrub density, fallen wood and rock pockets in fresh/Ground.luau within the eight-model scatter budget per tile. Preserve exclusions around rails, roads and entrances.
- [x] Implement shared six-minute storm timing, moving dust, sun-glare response and a maximum clear fog distance of 608 studs in cab/Dust.client.luau.
- [x] Check six terrain paths headlessly, track elevations, road profiles, voxel seams, grounding and save order. The table below records the results.
- [ ] Inspect visible gaps at high viewpoints, the western horizon at Mile 47, fast travel and separated clients. Compare clear weather and a full storm. Fix actual streaming holes if present. Fog alone cannot establish continuous terrain.
- [ ] Walk the sampled paths in both directions with collision enabled. Check for snagging, water, rock placement, abrupt material edges and readability at dusk. Record paired views at player height and above the ridges.

### 2 · Wilderness destinations

- [ ] Walk the full network before adding major structures. Identify long empty intervals on the map. Prioritize gaps between existing attractions.
- [x] Headless placements include the Copper Breaks ore tram, Dry Jack, Bell Ranch, Split Crown and Last Pull.
- [ ] Play through the bridge reward and both highway approaches. Confirm vehicle handling and multiplayer claims in QA.
- [ ] Cluster derricks, broken pumpjacks, derailed freight, vehicles and barrels around use sites. Replace pristine freight and showroom vehicles. Keep the center of roads, sidings and attack lanes clear.
- [ ] Give each stop a visible approach, a discovery or shared reward and a way out. Verify simultaneous claims and cooldowns. Avoid duplicated rewards or new save indices.

### 3 · District and hub passes

| Site and world X/Z | Next work and acceptance criteria |
|---|---|
| Strawn (0, 0) | Preserve the large roundhouse, turntable, fusion mesh, two boxcars, two flatbeds, separate tanker shed, solid garage and crane walkway to the water tower. Check the south, east and west approach lanes, double tracks, irregular sidings and lookout access. Keep rails out from behind the shed. |
| Mission San Saba (−3420, −1800) | Fortified convent with a large courtyard, cloister, trenches and defensible gates. Check accessible entrances from the west bank. |
| Wattz (5504, −352) | Factory outlet, dispatch warehouses, broken industrial park and collapsed infrastructure. Confirm Dock 01 aligns with the freight spur and two pickups can turn. |
| Webb (−4608, 2960) | Preserve runway scale and Hangar 3 taxi access. Add ruined bomber silhouettes and apron debris outside the driving line. |
| Perdido (4032, 864) | Dense pipe racks, blocky plant buildings, stacks and a lived-in Ordo Machina core using salvaged Poseidon technology. Preserve Dock 04 sightlines. Verify the shared sentry encounter and governor recovery. |
| Fort Phantom (−1710, −5400) | Occupied fortifications, shoreline infrastructure and clear paths between the gate, watch positions and interiors. |
| Devil’s Sinkhole (720, 5580) | Retain a ravine between opposing ridges. Check bridge approaches, Shaft 92, saloon, upper ramps and exits from below. |
| Asphalt Comanches (1620, 1440) | Ruined interchange and race ramps anchored by a retro service stop, garages, motels and market. Test the longer pickup with manual steering on Last Exit Run. |
| Rust Maw (−5040, −4680) | The ninth legacy anchor is the highway entrance to the Ironhides’ strip mine. The pit, mill and gate stream separately from the seven settlement builds. Follow [the mine pass](../fresh-notes.md#rust-maw--december-15) for upper ledges and later raid work. |

### 4 · Playable co-op loop

- [ ] Verify spawn, rejoin, controls, map bearings, waypoint readability, guide prompts, vehicle seats and passenger replication. Verify the same visible quest state for late joiners.
- [ ] Run a two-player governor handoff. One player recovers, another installs. Verify one eight-scrap award, restored lights, no duplicate payout and correct behavior on reconnect. Inspect fresh/Governor.luau and fresh/Loop.luau.
- [ ] Test scavenging, barricade costs, repair, later waves, defeat and recovery in fresh/Round.luau and fresh/Loop.luau. Current Repel prompts are an early combat mechanic. Specify the remaining gameplay work honestly.
- [ ] Verify checkpoint restore and invalid codes. Test host departure and concurrent save requests. Keep transient unlocks separate from STR1.
- [ ] Inspect each guide face, wrist, elbow and hand in motion before integrating idle and greeting animations. Preserve a fallback when mesh access fails.

### 5 · QA and release

- [ ] Use isolated Studio copies and scripts/mile47-qa.luau, receiving-walk-qa.luau, perdido-pier-qa.luau, webb-drive-qa.luau, shaft-qa.luau and guide-qa.luau under scripts/. Check each test's assumptions first.
- [ ] Play through spawn → salvage → build → defend → travel → restore power → save → rejoin. Repeat with 1, 2 and 4 players, including four separated districts. Record device, frame times, memory, streaming stalls, errors and reproduction steps. Do not infer performance from static checks.
- [ ] Resolve Creator Dashboard login and audience requirements with Diego. Verify the correct place, listing, content rating, assets, moderation and rollback copy. Only use the authorized release process. Confirm a real non-editor can join before reporting public access.

### 6 · Deferred until the basic loop is stable

- [ ] After layout sign-off, add vehicle modification and armor rack interactions.
- [ ] Later add character/class selection and founding group choices — raiders, settlers, religious group, trading company or soldiers. Do not start this during the terrain pass.
- [ ] Produce the story introduction after the opening choices and narrative are locked.

## Evidence and reproduction

Phase 1 was built locally with Rojo and Lune, without opening Studio. The new pass initially failed at Mile 47. Moving the fault tips reduced the maximum sampled grade on the resulting path to 28.1%. The ground-fit test was updated to expect upright oak trunks like the existing snag and pole rule. Its alignment tolerance was retained.

| Headless check | Observed result |
|---|---|
| field-passes | Mile 47 north saddle 348 studs, Trinity gravel reach 1,088, Sinkhole west/east 328 and 336, north crater exits 416 each. Six paths passed. |
| relay-rim | Station and rail samples unchanged from the terrain without the relay ridge. Maximum added rise in the sampled area was 157.8 studs. |
| road-profile and freight | Maximum longitudinal grade 31.74% over 52 road segments. Wattz 90 spans and Perdido 81 spans connected. |
| store-slice and ground-fit | 19,652 unchanged elevation comparisons, 1,125 road samples, nine slot keys and 68 placement transforms on a synthetic slope. |
| boneyard and district-size | Three lane clearance checks, nine stalls, two boxcars, two flatbeds, six derailed cars, twelve containers and seven district footprint checks. |
| scatter and fresh | Exclusions, deterministic tile budget, rocky terrain, seams, slots and voxel buffers passed. |

Use [the build instructions](../README.md#build-locally) on a fresh output path. From the repository root with the build directory present, run the following in PowerShell. Use Python with Pillow and NumPy for the optional relief chart.

```powershell
foreach ($test in 'store-slice','boneyard','ground-fit','district-size','freight','field-passes','relay-rim','scatter','road-profile','fresh','road-corridor','rail-corridor','moving-crew','horizon','dry-jack','route') {
    lune run "tests/$test" build/local-play.rbxl
    if ($LASTEXITCODE -ne 0) { throw "Failed $test" }
}
lune run scripts/phase-survey
python scripts/phase-map.py
```

The earlier Studio tests established two-client movement to the governor and back, one shared four-scrap award at Mile 47 and access to the line office. They do not establish completion of the governor exchange, four-player performance or public availability.
