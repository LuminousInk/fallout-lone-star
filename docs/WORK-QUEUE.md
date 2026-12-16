# Lone Star | Active work queue

Work down the list without waiting for routine input. Start by checking Git, current files, running builds and the last evidence. Finish the next useful steps in the same session. Split broad tasks into a survey, a grounded placement or gameplay change, integration and a focused check. Record failures and work around blockers. Use the [completion brief](GEMINI-CARBON.md) for district requirements and [field guide](../fresh-notes.md) for evidence. Keep Studio and Player untouched during headless work. No online release or spending.

## Gemini checklist

The two supplied patches are `server_streaming_scheduler_compound_orchestrator.md` and `architectural_foundation_plinth_skirt_collapsed_support_patch.md`. Use current slot positions and module names. The original snippets predate the moves of Wattz, Webb and Perdido. The checklist incorporates the five priorities in the accompanying technical director handoff.

### December 15 handoff report

[Current workplan](../README.md#next-in-order) · [Screenshot log folder](progress/) · [9 focused checks](gemini-verification.txt) · [37 build checks](pairs-verification.txt)

Both handoffs are implemented against [build 338adab](https://github.com/LuminousInk/fallout-lone-star/commit/338adab). The two lists below separate the headless evidence from what still needs a live run.

#### Server streaming and compound scheduling

- [x] Prioritize players and occupied vehicles before scenery. [StreamPass](../fresh/StreamPass.luau) covers the occupied tile and its neighbors first. Scenery reaches ring five, with terrain only through ring nine. The [project](../fresh.project.json) requests a 1,152-stud streaming radius.
- [x] Share preparation across districts, Copper Breaks and roadside stops. [MovingCrew](../fresh/MovingCrew.luau) rotates through sites, checks an 8 ms deadline and stops after eight new tiles per pass. One deferred builder assembles ready sites. The [terrain writer](../fresh/Start.server.luau) yields after four writes or its own 8 ms threshold.
- [x] Exercise four simulated players, occupied seats, paused work, repeated visits and horizon recovery. Across 40 writes, 1,026,048 cells matched the [previous terrain writer](https://github.com/LuminousInk/fallout-lone-star/blob/ef5eab5/strawn-world/TerrainBuilder.luau).
- [ ] Measure the slowest tile and district assembly in Studio, especially Sinkhole. A single operation can exceed the time between budget checks. Frame rate and memory with four clients remain unmeasured.

#### Architectural supports and Route 5

- [x] [Ground](../fresh/Ground.luau) gives buildings solid, queryable foundations and desaturates salvage crates. It keeps authored rock textures apart from the known pale fallback atlas and unskinned shale.
- [x] [DistrictKit](../fresh/DistrictKit.luau) adds retaining pilasters, supports the collapsed landing, places rubble on its deck and folds longer entrances along the wall. The support test also covers roof shadows at the relay and ore camp.
- [x] The longest tested Wattz conveyor span is 129 studs against the handoff's 160-stud limit. All five Perdido court lines have supports at all three gantries. The local changes include Phantom's ribbed radomes, San Saba's limestone cupola and the Comanche turn with 18 curve sections and a 32-stud deck.
- [x] [Route 5](../fresh/Plan.luau) crosses Phantom Wash and the saddle, then joins the freight road to the relocated Wattz outlet. The original handoff ended at the old location. The tested section to the junction peaked at 9.45% grade. The county routing test reached all stops in both directions.
- [x] Starlight Diner, Phantom Wash Bypass and Caliche Wrecker Yard use separate wilderness pins. The build check confirmed nine save keys and 19,652 unchanged height samples.
- [ ] Check real pickup clearance, foundation contact, roof shadows and loading at road speed in an isolated Studio copy. Capture the results in the screenshot log.

### Implemented and checked headlessly

- [x] **Combat and jobs.** Exercise the opening, five district jobs, governor and Last Exit. Retain shared rewards, host authority and automatic camp checkpoints. Simulate a damaged camp at waves 5 and 25 and an overrun and retry at 50 with parties of 1, 2 and 4. See `opening-controls`, `horde`, `siege-hud`, `field-jobs` and `governor`.
- [x] **Terrain scheduling.** Cover occupied cells and their first ring first. Feed districts, Copper Breaks, its road markers and county stops through one shared queue. Limit preparation to eight new tiles per pass and check elapsed time between calls. Give nearby terrain and the distant horizon separate passes. See `moving-crew`, `roadside-stream` and `horizon`. The writer checks for a yield after 8 ms. Actual frame time needs a device measurement.
- [x] **Restore, directions and vehicles.** Restore into the active state, keep the host and shared contract state consistent, test empty vehicle recovery and occupant changes. See `checkpoint-host`, `camp-recovery`, `camp-compat`, `driver-swap`, `recall` and `route`.
- [x] **Mesh lifetime.** Keep at most two detailed guides. Share each freight template across streamed cars, dispose of it when the last car leaves and keep the proxy on failure. See `guide-budget` and `freight-budget`. The locomotive uses its own template.
- [x] **Atmosphere, Route 5 and survey.** Preserve authored sky and moving dust. Connect the Phantom road to the freight junction. Keep wilderness pins separate from FLS2, and keep hills unchanged under roads, rails and foundations. See `road-profile`, `saddle`, `wilderness-map`, `store-slice` and `fresh`.
- [x] **Foundation patch.** Check slope-fitted footings, rock normals, salvage color, retaining supports, broken landings, roof shadows, conveyor piers, pipe clamps, weathered domes and the long pickup route. See `ground-fit`, `structure-support`, `industrial-support`, `cracking-unit`, `comanche-path` and the district tests.

### City and campaign pass

[All 78 headless checks passed](shaft-city-verification.txt) on the third Shaft City build. In-game checks are still pending.

- [x] **County drive.** Trace Dry Jack to Starlite through both Saddle Junction turns with a moving driver, a second driver approaching Lease 17 and two distant players. Report any missed near tiles, duplicated stops or blocked vehicle turns. Separate the scripted route from actual vehicle physics.
- [x] **Shared campaign.** Run the full opening, salvage, build, wave, dispatch, governor return, checkpoint and host change in one session. Check what persists on rejoin and document camp code limits.
- [x] **Faction follow-up.** Keep the seven districts independent. Test arrival during a job, completion by a second player, departure and return. Check the physical signs, directions and rewards agree. Keep the shared integration build separate.
- [x] **City blocks.** Place the two inspected favela kits and street props at Comanches, Wattz, Shaft 92 and the smaller Perdido shift settlement. Check foundations, highway margins, local streets, streaming and reserved lots.
- [x] **Shaft 92.** Open a flooded impact bowl beneath the steamer and preserve both rescue ladders. Extend the bridge seats down to rock. Add a local green storm, vents over the water and wind response.
- [x] **Street approaches.** Connect Gate Street to the Strawn fork and Wattz housing to the market. Follow the path around the rail stop. Check both Lease 17 highway exits and the new eastern foot crossing at Shaft 92. See the four district path tests.
- [x] **Co-op arrival.** Simulate opposite approaches, departure during assembly and return. Check both safety rings, job order, street visibility and duplicate prevention. See [arrival results and tradeoffs](../fresh-notes.md#shaft-city--december-15) and `tests/city-arrival.luau`.

### Camp recovery and oilfield pass

- [x] Protect a lost run if the next wave clears or a new host saves a fresh camp. Reproduce the loss at 50, select the earlier save at the depot, repair and win with 1, 2 and 4 simulated players. See [recovery notes](../fresh-notes.md#camp-recovery-and-oilfield-paths--december-15) and [80 headless results](recovery-verification.txt).
- [x] Fit pumpjack motor bases and wellheads to rough ground. Follow the painted trails at Perdido and route the southeast climb around the ledge. Keep terrain and building elevations independent of paths.
- [x] Check the return from the west bridge at San Saba, the archive at Fort Phantom and the taxiway at Webb. Reorient or add directions at the hard-to-see turns.

### Return directions

- [x] W5 Review the Wattz fork, the last shift bus and both return lanes on Route 5. Separate the directions from Wattz and Starlite. Check reverse landmarks through Comanches, the company town and the East Bank. See [field notes](../fresh-notes.md#return-directions--december-15) and [headless results](wayfinding-verification.txt).

### Next in order

- [ ] **Street views.** In an isolated local copy after the current play session, capture the six new views from `scripts/street-qa.luau`. Check street visibility from both entrances, the green plume and foliage motion. Update the gallery with real captures.
- [ ] **East Bank crossing.** Use `scripts/shaft-qa.luau` on that copy. Inspect the approach from the ridge, the tank footing, the ramp landing and the return around the registry with two players.
- [ ] **Isolated Studio.** Drive and walk the routes. Inspect signs and ladder exits, look for terrain gaps during a storm, check guide faces and hands, exercise real phone and controller input, measure frame times and memory on four separated clients. Keep publishing separate.

## Factions and Ironhides, December 15

First-pass assignments are listed below. Use isolated local Studio copies for co-op tests and captures. Keep the live beta separate.

| District | Agent | First pass |
| --- | --- | --- |
| San Saba | convent | Mercy Ward, refectory, memorial, restock on Mercy Run |
| Wattz | wattzcrew | Retail staff, Dale ledger, order boards, truck turns |
| Webb | webbcrew | 312th clinic, depot access, highway clearance |
| Perdido | ordoindustrial | Valve 9 gauge, Poseidon shift book, acolytes and vigil cells |
| Fort Phantom | phantomcrew | Warrant office, Band 4, retired buoy station, gate access |
| Devil's Sinkhole | sinkcrew | Pruitt counter, water treatment, Shaft 92 gambling |
| Asphalt Comanches | comanchecrew | Pit bots, service lifts, record boards, pickup clearance |

- [x] H1 Give solo players time between breaches and force crews to divide across gates. Forecast delayed arrivals and preserve active wave saves.
- [x] H2 Scale the salvaged rig by rank, fit pickup panels, dispatch Bullhorn reserves at health thresholds and test recovery from defeat.
- [x] H3 Verify actual replicated HUD behavior on late join, changed rank and gate, boss horns, map suppression and death. Give feedback for incoming packs before they deploy.
- [x] H4 Verify the siege routes with every role, especially the large models at the gate and late ranks on rail crossings. Check collision, movement and ground support in headless geometry.
- [x] H5a Run the first siege wave with 1, 2 and 4 scripted Studio players. Check the warning displays and movement.
- [x] H5b Simulate pressure and recovery at waves 5, 25 and 50 for 1/2/4 players. Add a workshop patch below 25% hull. Live balance remains open.
- [x] F2 Connect each district job to a visible world response. Check shared updates and no duplicate payments.
- [x] F3 Have the faction agents inspect their actual player approaches and repair missing faction cues or inaccessible interactions. Keep paths unique and avoid filling unused space with generic clutter.
- [x] F4 Integrate all seven with the horde. [All 74 headless checks passed](crossroads-verification.txt) on the second Crossroads build. Use the Gemini checklist above for remaining live checks.

## Terrain and travel

- [x] Check six natural passes, widen the Mile 47 saddle and verify rail heights.
- [x] Add storm timing, varied planting and terrain-aware fog. Correct missing rings during movement.
- [x] Sample all 44 highway segments and 2,219 rail spans. Widen the Phantom creek banks and route both tracks through the western saddles. Rebake the yard.
- [x] Add Dry Jack with an inset service yard, shared spares and map pin. Verify premade footprints.
- [ ] Studio only, deferred. Walk and drive the network, check horizon gaps and glare in a full storm cycle, verify streaming on fast turns and isolated multiplayer clients.

## Wilderness

- [x] C1 Survey opposite ledges at Copper Breaks. Preserve the original bridge route.
- [x] C2 Add the ore tram, platforms, weathered material and evidence of the last shift. Keep the existing ore reward unique.
- [x] C3 Reserve the approaches from scatter. Verify tower grounding, suspended clearance and both foot approaches. Document coordinates and a headless view.
- [x] R1 Survey a ranch site between Webb and the Sinkhole. Test the road shoulder, building slope and tile bounds.
- [x] R2 Add a ruined ranch house and broken stock pen with a pump, water trough and a low-key discovery.
- [x] R3 Integrate proximity loading, reservations and a shared reward. Verify kit bounds and a safe way through the pen.
- [x] H1 Locate a highway gap and measure traffic width. Plan a collapsed diversion with one intact route and a visible exit.
- [x] H2 Build the broken span over a clear through route. Check both signs, full shoulder widths and lane grades. Actual driving remains in QA.
- [x] S1 Survey an industrial spur for a salvage yard. Keep rolling stock and quest access clear.
- [x] S2 Use approved kit meshes for a dismantling line, sorted scrap, scaled debris clusters and one recovery opportunity.
- [x] Move Wattz east and Webb south. Rebuild the spur, move Bell Ranch, reroute district roads and resample the runway and world map.
- [x] S3a Measure the longest road stretches without a recognizable landmark. Choose the most isolated approach.
- [x] S3b Give that approach a visible clue to its destination. Reserve the footprint and test shoulder clearance.
- [x] S3c Vary condition and paint on recovered vehicles. Preserve original meshes and keep the aisle open.
- [x] S3d Exercise the shared salvage cooldown with two simultaneous claims, one stale prompt and a second claim at 90 seconds. Fix any duplicate payout.

## Technical handoff | December 15

- [x] Audit local files omitted from the older archive and check the nine-key Catalog against the current build.
- [x] Replace prompt-only defense with Echo Pulse and runner contact. Add five shared field jobs with duplicate payout protection.
- [x] Schedule district tile batches around the crew. Verify all county routes, empty vehicle recovery and in-place camp restore.
- [x] Limit live guide skins and retain the authored sky. Keep guide proxy fallbacks.
- [x] T1 Exercise the actual pulse activation callback with mock characters and blocked sightlines. Simulate death, respawn and the two-player interception scenario. The Studio harness itself remains pending.
- [x] T2 Simulate guide eviction, fallback, retry and streaming loss. Check map guidance with an unstreamed second objective.
- [x] T3 Survey the Phantom junction at (2790,-3240). It connects two road segments in the updated layout. Add a recognizable wayfinding landmark at the bend without changing road height.
- [ ] Live QA later. Measure four separated clients, terrain seams, Atmosphere, guide memory and wave UI in isolated copies after headless restrictions change.

## District and gameplay passes

Work through the district table in the completion brief. For each site inspect the approach, repair the largest visual or interaction gap, then run footprint and traversal checks. Defer final trim until layout approval.

- [x] D1a Verify Boneyard crane ladder contact with the ground, ladder exit and the clear walk to the water tower.
- [x] D1b Review Boneyard hillside, sightlines and rail defense gaps, then improve the most exposed approach without blocking its travel lane.
- [x] D2a Fit both Mission drawbridges to the banks and check the west entrance.
- [x] D2b Trace the path from both crossings around the courtyard font to the chapter house, including separate district blocks. Correct obstructions or poor wayfinding.
- [x] D3a Open the Wattz receiving wall and fit the service ramp to the dock approach.
- [x] D3b Check the Wattz field job and loading approach against the complete DistrictKit, then review ruined factory wayfinding.
- [x] D4a Trace Ground Crew between the hangar log and the bomber recorder using streamed Webb geometry. Check access and add clues.
- [x] D4b Check wreck supports, wing silhouettes and ground clearance alongside the runway. Keep the entire strip open.
- [x] D5a Clear the Perdido processional aisle and verify walking access to the override and governor.
- [x] D5b Review overhead pipe density around the sanctuary, improve the industrial skyline and preserve the new walking route.
- [x] D6a Assemble Fort Phantom with its kit, trace the two Dead Air stops and verify the listening post entry.
- [x] D6b Strengthen the waterfront silhouette and add wayfinding for the radio crew.
- [x] D7 Clear the Last Fare path to the key crate and check support across both bridges.
- [x] D8a Trace the Comanche start ramp, elevated cloverleaf and finish with kit collisions. Check road joins, barriers and both timing gates.
- [x] D8b Trace the return from the finish through the garages to the start. Improve route cues and clear obstructions.

- [x] G1 Run governor handoff logic for two players, duplicate claims, late join and missing carrier. Confirm one award and persistent session state.
- [x] G2a Test party scaling, repairs, loss recovery and maximum wave saves.
- [x] G2b Check player respawn during a wave.
- [x] G2c Check saved camp codes across old and new builds with exactly nine keys.
- [x] G3a Test host departure, reconnect order, restore requests and driver swaps. Recheck passenger state before station transfer.
- [x] G3b Exercise map directions for the eight active districts, five road stops and both governor stops in both directions. Rust-Maw was activated in M1 below.
- [x] G3c Exercise helper prompts, guide fallbacks, missing assets and streaming re-entry. Keep separate Kit rig experiments out of the runtime until visually checked.
- [x] W1 Break up the two longest remaining western road segments. Survey clearances, place West Mail and Bitter Well, add map destinations and verify routing.
- [x] W2 Inspect the Dry Jack to Starlite trip via the saddle and its two turnouts for existing traffic, roadside scenery and sightlines. Use a distinct environmental story where the drive feels empty. Keep road centers open.
- [x] W3 Review the Split Crown approach on road 49 and landmark visibility from the I-20 turn. Check nearby reward spacing before adding more stops.
- [x] W4 Trace the playable opening from first spawn through both mailboxes and the dispatch terminal. Check overlapping controls and signs, including a late join during a siege.
- [x] W6 Continue the Route 5 survey from the saddle through the Wattz freight turn. Added Twin Tanks, both directions at the junction and the approaches from Fort Phantom, Wattz and the I-20 Loop. See [field notes](../fresh-notes.md#route-5-freight-turn-and-pump-watch--december-15) and [19 targeted results](freight-turn-verification.txt).
- [x] G4 Drive the real Pump Watch and governor callbacks with simulated players. Reproduced and fixed stale terminal and depot input and checked both watch delays, duplicate shutdown, status changes and a single handoff payment.
- [x] W7 Fit the iron to four rural highway crossings without moving the asphalt. Check axle height, clearances, wreck alternatives and both Route 5 warnings. See [field notes](../fresh-notes.md#rural-crossings-and-crew-handoffs--december-15) and [results](crossing-verification.txt).
- [x] G5 Verify prompt range and eye height for both job steps at San Saba, Webb and Shaft 92. Disconnect the starter on all five jobs and check the next player can finish exactly once.
- [x] G6 Reproduce an old driver steering a pickup after a seat swap. Guard the controls, boarding and recovery against stale occupants and departures.
- [x] W8 Added a tanker and boxcar derailment on the San Saba approach, two warnings and persistent weathering. Fitted both industrial spur crossings and cleared the west pier aisle at Perdido. See [field notes](../fresh-notes.md#west-freight-and-the-industrial-sidings--december-15) and [19 results](west-freight-verification.txt).
- [x] G7 Checked Back Order and Dead Air pickup sightlines, distance, crew handoffs and single payouts headlessly.
- [x] W9 Trace San Saba to Webb and the separate I-20 interchange approaches. Build the Skyway Motel on the airfield bend, mark both ends of the road and restore the station name on the inbound mast. See [field notes](../fresh-notes.md#skyway-motel-and-a-call-home--december-15) and [23 headless results](skyway-verification.txt).
- [x] G8 Offer the Boneyard route during a siege and resume interrupted field work afterward. Check all five jobs, simultaneous jobs, late arrivals, a changed target during input and another player completing the task.
- [x] M1 Rust-Maw. Use the open-pit reference and the world book for the Ironhides’ strip mine. Keep slot nine at the highway entrance. Check the spiral descent, gatehouse clearance, smoking mill, wheel and shared salvage. See [field notes](../fresh-notes.md#rust-maw--december-15) and [17 results](maw-verification.txt).
- [x] M2 Added Chainwalk, a suspended cage, two salvage landings, a winch pickup and the signed turn to the Rust-Maw haul road. The old road paint no longer runs under the bridge shed. See [field notes](../fresh-notes.md#chainwalk-and-the-west-road--december-15) and [22 results](chainwalk-verification.txt).
- [x] G9 Check two map clients during governor delivery. Keep the passenger's resumed field route after the driver finishes, and retain the rail return directions on both Perdido boards. Test eight-scrap payouts separately.
- [x] W10 Added Red Dog Lime between Bell Ranch and Shaft 92, the Webb relief tank, a fenced vehicle stall at the Comanches garages and a strip aisle at Wattz. Checked both crater approaches, the kiln sightlines, road slopes and the walk to salvage.
- [x] M3 Built the cliff loading camp at the north winch. Checked the freight deck, return cue, winch route, both forks, wheel view and four spiral turns. See [field notes](../fresh-notes.md#red-dog-lime-and-the-cable-camp--december-15) and [23 results](limeworks-verification.txt).
- [x] G10 Reproduced and fixed late Chainwalk preparation on both rims. Used actual stop registrations, server scheduler and kit to test four arrival positions, terrain readiness, departure, return and four salvage cooldowns.
- [x] W11 Added Buzzard Cut on the Starlite road. Fit the broken viaduct to two rock shelves, left the highway below clear and added a service ladder and relay salvage. See [field notes](../fresh-notes.md#buzzard-cut-and-the-mine-approaches--december-15) and [26 results](buzzard-verification.txt).
- [x] G11 Opened the Mercy Run walking line around the chapel pier with nine limestone flagstones. Checked the route both ways before and after delivery. Also fixed the Dock 03 drop, the Webb recorder directions and the Comanche garage surfaces and reversing turn.
- [x] W12 Added Deadweight Auto Salvage between the Boneyard and Palo Pinto Ranch with a shared crusher, press cycle and four-scrap recovery. Checked both approaches, walking room, seated guard, shutdown, cooldown and siege directions. See [field notes](../fresh-notes.md#deadweight-and-the-return-routes--december-15) and [29 results](deadweight-verification.txt).
- [x] G12 Show the number of missing, downed or distant players at the pump and desk without changing the start action. Exercised returns, late joins, absent characters and recovery. The count refreshes once a second.
- [x] W13 Add a western ore line, headframe, paired cranes and ridgeline at Rust-Maw. Refit the Chainwalk landing to the cliff and check pickup clearance, cargo platform and foot access. [Offline previews](progress/README.md)
- [x] G14 Run the first headless pass on work assignments, injuries, processing, truck and caravan sales, votes, four buyers and camp codes. [33 results](enterprise-verification.txt)
- [x] G13 Route occupied pickups to three parking shoulders and dismounted players around the turntable to the workshop. Reproduced the blocked south approach and adjusted through traffic for all four buyers. The offline check uses the assembled yard, maximum crew housing and four fences. See [31 headless results](return-verification.txt).
- [x] G15a Simulate a lost wave and a replacement host with a loaded pickup or active caravan. Restore manual, automatic and STR1 codes. Check the map controls for a late passenger, a canceled delivery and an interrupted objective. Exercise all seven factions and both orders of five compatible pairs.
- [x] G16 Add allied watch posts, contract relief, a gate sentry and a defense report. Run the desk with simulated keyboard, gamepad and late updates. Check recovery, repairs, full staffing, arrival caps and purchases without caps. [23 headless results](watch-verification.txt)
- [x] G17 Equip Echo Pulse and Flux Glove, bind both across input types and check the mixed four-defender boss encounter, ownership, obstruction, swaps, shared supplies, respawn and effect cleanup. [Headless results](field-verification.txt)
- [x] W15 Connect the shipment route at Wattz and Sinkhole, mark Last Exit unloading, open Phantom, Webb and San Saba foot access and exercise the Perdido recovery with a replacement player. [Field notes](../fresh-notes.md#field-equipment-and-freight--december-15)
- [x] G18 Save and resume all seven district handoffs. Check first loads before and after streaming, older saves, restored power and trader state, host changes and payouts. [29 headless results](relay-verification.txt)
- [x] W16 Reuse row storage for the terrain writer and retain progress around occupied cells. Check voxel equivalence, driver coverage, four distant players, background district work and the nine terrain rings. [20 headless results](rings-verification.txt)
- [x] G19 Add Last Exit route protection, rotating Ranger and Syndicate jackpot buyers, the Wattz water premium and once-per-siege Hellfighter and Ordo gate overdrive. Check pricing across a day change and restore, simultaneous purchases and all seven district signals. [37 headless results](pairs-verification.txt)
- [x] W17 Pace construction inside all seven landmark builders and share terrain work without dropping a second visitor's location. Reproduce the Starlight Diner threshold case in both player orders and with an occupied vehicle. Compare geometry and cold arrival behavior. [Results](slices-verification.txt)
- [ ] W17b On a cold drive toward Wattz and Sinkhole, measure the slowest frames during landmark construction. Check for unfinished crossings, late collision or prompts appearing before the job is ready.
- [ ] G19b In isolated co-op play, compare a water and ore sale on two consecutive days. Confirm the changing buyer, check the seven district signals from traffic in haze, and observe the charged gate effect and stagger from both clients.
- [ ] W16b Profile the first trip from Strawn to the oilfield and the return in an isolated server. Measure terrain writes, district assembly and client frame times with four players apart. Inspect the horizon after fast turns.
- [ ] G18b In isolated Studio sessions, transfer a camp with a relay in transit and two outstanding district jobs into a fresh server. Have the replacement host restore it. Check both clients see the correct prompts, then deliver each item once.
- [ ] G17b Run the isolated siege drill with one, two and four real clients. Verify both grips, aim, shared feedback, movement and per-client frame samples. Check pickup arrivals and the three marked buyer approaches, including the turn into the Sinkhole valet lane. Capture the next Studio gallery entry.
- [ ] G16b Inspect the watch posts in Studio during a wave. Check visibility, badge placement, injury notices and the end report at phone and desktop sizes.
- [ ] G15 Test the new desk with two real clients. Cover an interrupted truck sale, an in-flight caravan across host migration, a split vote, the Wattz buyout and the effect of joining late. Check small-screen controls, character movement and prompt overlap. Check relative prices against actual route times. Exercise pair bonuses and adjust the siege curve before balancing the economy.
- [ ] W14 Check the new Rust-Maw profile in Studio, both gate lamps at dusk, the view down from Chainwalk and the actual prefab silhouettes. Inspect distant terrain streaming and ground contact on both cable towers.
- [ ] Complete the live co-op matrix, including host recovery after a lost boss fight and a fresh win, driving the Dry Jack to Starlite route, inspecting the oilfield climb and profiling slower hardware. Keep private beta release separate. Leave class choice and story intro for later.
