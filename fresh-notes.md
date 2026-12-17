# Lone Star | Field Guide

[Current Studio location gallery](docs/locations/README.md)

## December 16 solo run

- [x] Test a first-night breach, regroup, first sale, medkit and local restore in Studio. [Screenshots and limits](docs/progress/README.md).
- [x] Separate Drive (E or X) from Ride (F or B). Aim the starter buggy south so the southwest fence leaves the exit open.
- [ ] Test a second passenger, driver handoff and reconnect. See the [release checklist](docs/WORK-QUEUE.md).

## December 16 co-op review

- [x] End a minority ballot when its proposer leaves. Keep votes that already form a majority of the remaining crew.
- [x] Notify the crew after restoration. The host retains exclusive access to camp codes. Loop already calls commerce sync after reconciling jobs.
- [x] Sample siege lane heights every two studs and interpolate between samples. Wave 20 used 1,818 queries across 7,639 movement steps in the four-player simulation. Maximum deviation across nine sampled paths was 0.017 studs rounded up against the procedural heightfield.
- [x] Report missing support separately from steep slopes. Hold the last grounded caravan pose for up to 0.35 seconds of missing samples before hiding it on the next update.
- [x] Switch both field prompts immediately on stage changes. Nearby clutter no longer blocks the interaction. Server distance, health and stage checks remain active.
- [ ] In an isolated Studio copy, drive four clients apart and across loading boundaries at Wattz, Last Exit and Rust-Maw. Measure frame times, memory and actual voxel foot placement.
- [ ] Restore after a host leaves during freight and district jobs. Test a lost wave, a second restore and simultaneous interactions at 1, 2 and 4 clients. Check payment totals, collision through walls and weapon hit validation before release.

The later living world build is `build/world-20261216-005348.rbxl`. See the [active board](docs/WORK-QUEUE.md) for the current order of work. See [the completion plan](docs/GEMINI-CARBON.md) and [terrain survey](docs/phase-one-relief.jpg). The Boneyard pass adds deadfall and scrub around six freight barricades. See the [build steps](README.md#build-locally) to reproduce it. The terrain survey below is a separate offline reference.

## Carbon pass | December 16

Headless only. No Studio playtest yet. See [the plan](docs/CARBON-0020525.md). Tests: `charter-roles`, `wave-pacing-50`, `economy-pacts-ui`.

- **Charter.** The register reads `CampFounded` and `FoundingGroup`. A late joiner sees the group on file and never a starting-scrap line. Each group keeps a doctrine all session: Settlers add a hand and mend 6 hull a win, Raiders earn a scrap every third kill and 20% on field jobs, Pilgrims halve the first breach and patch the crew, Traders add 20% to sales and freight, Soldiers add a quarter to fence cover and 4 seconds of lane warning.
- **Trades.** Scout, Guard and Mechanic each get one ability on Q, L1 or the touch button. Swap trades at the workshop between waves. Four of one trade cannot stack grit or mend past two patches a wave each.
- **Waves.** Waves 1 to 9 keep the old count. Larger waves queue behind a 14 rig field cap. Toughness scales with crew from wave 10 and 5% a wave past 50. Scrapjaw pays 12 scrap and 35 Caps at 30. Clearing 50 opens Endless Watch with the Lone Star Watch buff. A save at wave 50 or higher counts as held.
- **Game over.** Diego overrode CL-07: a failed wave ends the session. There is no retry, emergency grant, rebuild or regroup. A latch (`GameOver`, `GameOverWave`, copy attributes) shows a terminal card to every client, late joiners included. Waves, workshop builds, the save box, the restore box, pasted codes and online backups are closed for the session, for any host. Nothing touches a stored save, a backup or the online slot, so camps from other sessions are untouched. `Round.resolve` now leaves the hull at zero on a loss (wave zero is still the loss signal), and `Round.begin`, `Round.build` and `Round.repair` refuse a yard with no hull. On defeat every prompt made by the camp loop closes and stays closed, the ledger answers every order with the game-over notice, trade, swap, build and every role power are refused, and the client closes every other panel (kept closed even if a script reopens one) and passes role presses through. Nobody is kicked and nothing stored is touched; a new session starts clean. Deaths, vehicle recall, regular host saves and victories are unchanged.
- **Freight.** Each driver past the first adds 10% to new freight quotes, up to 30%, added to the charter and pact margin. A lone driver quotes as before. The map pin and driving readout show cargo, buyer and the locked payout for a hand load, and say the cargo stays on the truck if the driver leaves. The Ledger shows the dispatch crew's bonus. Field job boards state the real reward and that it pays once. Every Caps shortfall reads the same.
- **Final reconciliation.** Bullhorn now calls Tank Rats at 75% of his health and Stampede with Dog Boys together at 40%. Each reserve comes once, a boss who dies first calls the rest, and the banner reads `Stampede + Dog Boys`. Each posted yard guard mends 3 hull after a cleared wave (was 2), shown on the Ledger guard row. The in-siege fence patch is separate and still 2 per staffed fence. Drivers past the first are the trade crew: +10% each on new freight quotes, up to +30%, described on the drivers row and the residents row. Kill credit goes to the player whose hit took the last point, for the pulse, the glove and counter tools. Watch and sentry kills credit no one, so the wave card and the victory card name only tracked finishers (the victory card says "this server"). Crate restock stamps the receipt, and the client counts down after two seconds. Role presses go through one tested rule set, and the Q and L1 binding passes presses it does not use.
- **Adaptations.** Yard gates have no hull, so Hot Patch mends camp hull. Reinforcement thresholds are 75/40 as planned, with a third reserve joining the 40% call. Scout mark is about one extra point every seventh hit because hits are whole numbers. "Lowest gate" and "restock +10% per hand" and field job tiers were skipped because the game has no such thing; field jobs are two stops that pay once.
- **Uncertain.** Live gate feel, touch layout, gamepad focus, ability balance, the +3 guard mend against late waves, the 40% call arriving two clans at once, and Endless pacing need Studio. The ability server and the terminal card are tested with stand-ins only. The pre-loss backup is gone from `CampCheckpoint` and the checkpoint box: no snapshot, no selector button, no copy. The fourth wire argument to the box is reserved and always nil so the Studio QA scripts that read the online offer as the fifth keep working. Kill credit for the watch's own sentries is intentionally blank, so a crew that leans on militia will see a lower Top Watch total than the wave count.

## District loading | December 16

[Headless results](docs/slices-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

A player just outside the Starlight Diner approach could prevent a closer teammate in the same 128-stud tile from loading the stop. The server now keeps each distinct visitor and occupied chassis position for location checks. They share a single terrain budget per tile. The reproduction passed with the players in either order and with the chassis center across the threshold.

The seven district builders now add geometry in small groups. The builder checks elapsed time before each main part, ground query or prop and pauses at four milliseconds or 96 units of work. A prop costs eight units to account for copying and fitting the model. Individual operations can still exceed the time allowance. Jobs open when assembly finishes.

| Peak work between pauses | Previous build | Current build |
| --- | ---: | ---: |
| New Sinkhole parts | 909 | 96 |
| New Wattz parts | 901 | 84 |
| Wattz objects added to the scene | 1,378 | 93 |
| Perdido objects added to the scene | 1,148 | 147 |

The comparison used the two packaged sets of district builders, the same rolling test surface and a fixed clock. Position, orientation, size and collision matched for 10,668 parts across all seven landmarks and their building kits. Separate street lots and NPCs were outside this comparison. A second test exercised cold arrivals at Wattz and Sinkhole with the job prompts held until assembly finished.

Live frame times, replication and the view while a district loads still need an isolated Studio session. Watch for a gap between a structure becoming visible and its job becoming available.

## Trade routes and the gate watch | December 15

[37 headless results](docs/pairs-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

Open the desk with T. Trade shows road safety out of four. Every route to Wattz, Sinkhole and Dead Letter crosses Last Exit. Restoring its relay adds one safety point to each onward trip. Drivers, escorts and pairs of militia contribute the other points. Each load keeps its departure price through a change of day or a camp restore.

| Crew choice | What changes |
| --- | --- |
| Rangers and Sinkhole | From day 3 a different buyer pays 50% extra each day. The rotation runs from Last Exit through Wattz, Sinkhole and Dead Letter. It requires an open buyer and safety of at least three. |
| Wattz before Sinkhole | The buyout adds 50% to water quotes. Each drum still needs one scrap and spare water capacity. Signing Sinkhole first locks out Wattz. |
| Hellfighters and Ordo | During a siege choose Work at the desk. Spend one refined good to power the next three watch pulses. Each saves ammo and staggers enemies within 40 studs of the target in the same lane for two seconds. The crew can fuel the watch once per siege. |

Last Exit shows repair service, Wattz shows its unloading turn and Sinkhole shows freight access at the valet lane. Look for teal bands at Perdido and green beacons at Fort Phantom. Webb's tower and San Saba's west gallery light up when the respective jobs finish. Headless tests checked state and placement. Visibility in weather, balance on live routes and frame times still need a Studio session.

## Terrain streaming | December 15

[20 headless results](docs/rings-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

Strawn now uses one set of reusable voxel rows across tile writes. The writer returns excess rows to its own pool on descent and reuses them on the next rise. The server yields after at most four writes or once the terrain and prop pass reaches its eight millisecond budget. A single expensive tile can still overrun the budget.

Each occupied center remembers how much of its 19 by 19 terrain square is ready. The inner 11 by 11 receives scenery. A new player position can still activate a district within the same tile. Four stationary players in separate cells skipped 1,444 repeat terrain checks per sweep in the headless test. The scheduler discards a center when its last occupant leaves.

**Comparison with ef5eab5.** The test alternated between 20 sampled locations, then visited them in reverse order. Material and occupancy matched in all 1,026,048 cells across 40 writes. The streaming arrays used 4,800 distinct rows compared with 64,128 rows allocated by separate calls. To reproduce the comparison, export strawn-world/TerrainBuilder.luau from ef5eab5 into build/terrain-before-ef5eab5.luau, then run the voxel-stream command in the results.

**Timing scope.** Lune voxel-array fill only, warmed grids, 5 alternating batches of 24 tiles, median milliseconds per tile 99.705 -> 47.297. Both versions used the same precomputed noise grids and a mock terrain sink. These measurements exclude Roblox voxel writes, replication, rendering, hitch duration and actual frame rate.

## Portable district progress | December 15

[29 headless results](docs/relay-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

The host can save between collecting an item and handing it in. Restoring a camp applies completed jobs to the physical district, including the Last Exit relay and locomotive power at Strawn. Another player can finish an outstanding delivery. The map offers directions to a restored district even before its buildings load, then switches to the individual job marker. The Governor uses its dedicated map control.

STR1 and STR2 codes remain readable and unchanged when no handoff is pending. STR3 includes seven pending flags after the STR2 fields. A previous build cannot read a new STR3 code. Complete the outstanding jobs to save as STR2 again. FLS2 region order is unchanged. The repeatable Dead Letter lockbox keeps its own session timer.

Restoring older inventory preserves the furthest job stage already reached on that server. This keeps an open shop open and prevents duplicate rewards. Live testing across separate Roblox servers is still pending.

## Field equipment and freight | December 15

[36 headless results](docs/field-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Backpack.** Equip Echo Pulse for ranged attacks or Flux Glove for a close sweep. Hold the mouse button, RT or the touch action to repeat. Both tools check the equipped character, line of sight and a shared cooldown on the server. Other players can act at the same time. Echo's paid upgrade uses a shared charge when the first hit leaves a target alive. Its sight shows the remaining supply. The glove spends no ammo and can stagger up to two visible mutants within nine studs. A second target takes one point of damage. Impacts use up to eight local effects near each camera.

**Trading.** Choose Freight on the map after loading a pickup. At Wattz follow the outlet signs from the highway around the rail spur. At Sinkhole use the illuminated valet entrance. Caravan prices and travel times use the same bends. Last Exit has a striped unloading bay and a walking route to the trader.

**Field jobs.** The east fork at Phantom leads to the tape archive. Webb has a footpath from the county fork to H3 via the flight log. San Saba's wash court now connects to the causeway over a fitted ramp. At Perdido a teammate can complete the Governor handoff back at Strawn after the collector leaves. The same player can still complete both steps alone.

**Isolated QA.** Run scripts/yard-siege-qa.luau in a disposable Studio copy with one, two and four clients. The fourth player uses the glove. With one finish per player the remaining two attackers should deal 34 hull damage before two points of repairs, leaving 68 hull and one injury. Each client reports average FPS and 95th percentile frame time while the wave runs. Both embedded scripts compile and the headless model matches the expected outcome. Studio hand placement, animation, frame times and co-op play are unverified.

## Camp watch | December 15

[23 headless results](docs/watch-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Strawn.** Each signed faction posts one guard in its colors beside the workshop or south road. A purchased turret adds a gate sentry. Contract support takes a separate post for one siege. Drivers leave their posts while their caravan is away.

**T → Work.** During a siege, check staffing, ammunition, enemies stopped by the watch and damage prevented. A breach can leave a resident unavailable for 75 seconds. Use a kit to treat one injury immediately. Assign recovered residents to an open shift. After a win, the desk shows actual repairs and new residents within capacity. Restoring a checkpoint clears the report.

**Verification.** The client test exercises the desk with simulated inputs and delayed updates. The assembled yard check includes twelve residents, four allies, both sentries and all four fences. Studio appearance, phone layout, frame times and real multiplayer behavior still need verification.

## Returning to Strawn | December 15

[31 headless results](docs/return-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Siege navigation.** On M choose Defend Boneyard. The former bearing aimed through the elevated transfer bridge. Drivers now head to parking off the east, west or south lane. Exit for walking directions to the workshop. The truck route around the south end of the turntable needed more space, so the three crew cabins moved eight studs south. The offline check followed the map from all eight outside districts and swept the local approach, parking and walk against the kit and assembled yard. This checks individual route segments. It does not simulate steering, passengers leaving a seat or other traffic.

**Driving.** Shallow contact with a long wall can redirect a pickup or buggy along it. The replacement step needs ground and a clear footprint. Checks included reverse, a narrow post, a second obstruction and a drop. After loading a truck, choose Freight at the bottom of M for its buyer. The destination clears after unloading or selling. A passenger can keep their own destination.

**Trade.** Dispatched trucks carry cargo from their exit gate to the buyer, then return empty. The server draws a nonblocking vehicle near players when the ground is available. The map marker and timer continue during gaps in coverage. The ally panel now shows combined production, speed, sales and defense bonuses. Simulated host replacement after a lost wave restored both kinds of freight with one payment per delivery. Physical driving, caravan fit around bridges, real multi-client play and frame rate remain open.

## Rust-Maw and camp trade | December 15

[Two offline views](docs/progress/README.md) · [33 headless results](docs/enterprise-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Rust-Maw.** Four turns descend from the rim to the mill. The sampled western rim stands 199.4 studs above the floor. A first pass left the axle below the intended skyline. The hoist now reaches 256 studs above its base. The north landing first cut through the ridge, so the bridge apron ends three studs earlier and the transfer deck sits eleven studs east on a shelf. Final measurements put the deck 33.6 studs above the cut and leave 8.3 studs of pickup clearance in the sweep. The four skips on the new western cable are static.

**Camp.** At Strawn, walk to the ledger at X −41, Z 74. Open it with T, the Desk button or D-pad up. Start with one resident in each job. Add housing and water to recruit. At the workshop, spend two scrap per hand to produce export goods and ammunition. Militia use ammunition during a wave and repair the camp after a win. A breach can put a resident out of work for 75 seconds. The pump shows how many crew members are away.

**Trade.** Unlock a buyer by completing the corresponding job at Last Exit, Wattz, Sinkhole or Dead Letter. Dispatch a staffed caravan at the desk and follow its GPS marker on M. For a larger payout, park a pickup within 44 studs of X −237, Z −40, load from the Trade tab and park at the buyer to sell. Dispatch goods, water in a one-scrap drum if there is spare supply, or ore collected at Copper Breaks or Rust-Maw. The camp has one active shipment. Caps pay for advanced upgrades, treatment kits and siege support.

**Allies and checkpoints.** From day three, with training at ten and the district job cleared, propose a pact at the desk. The crew has 60 seconds to reach a strict majority. Unmodified camp codes stay STR1. STR2 adds the shared roster, freight, orders, upgrades and allies. Only the new build reads STR2. FLS2 region order is unchanged. Codes are portable, range-checked text and can be edited by a trusted host. They are unsuitable for a competitive economy.

The build remains local. The checks used Lune, including simulated players and timers. Studio rendering, real vehicle physics, live host migration and frame rate still need a playtest.

## Deadweight and the return routes | December 15

[29 headless results](docs/deadweight-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Deadweight Auto Salvage.** Take Strawn's west exit toward San Saba. About 885 studs after the bend, look right for a car crusher and the wrecks around it at (−1216, −551). Pull onto the apron and get out to use the valve under the amber lamp. The press flattens a stripped car, retracts and ejects the bale into the side receiver. The first activation awards the crew four scrap. The red lamp marks the shared 90-second cooldown. The control is disabled for seated players.

The nearest solid part of the site measures 55.1 studs from the road centerline. The offline sweep covered both pickup entries, the walk to the valve, the GPS route home and a pair of simultaneous claims. The animation check applied scheduled target positions to the actual mesh and measured contact. Judge motion, apparent weight and network visibility in the isolated playtest.

**Four district routes.** At San Saba follow the red hem and nine limestone flagstones around the chapel pier. The greatest sampled step was 0.274 studs in either direction. Dock 03 at Wattz now has its own ramp to parking in place of a 7.18-stud drop. Webb's job boards direct the player via the runway to avoid the engine cowling. At the Comanches garages the vehicle controller now samples the floor and approach plates. The Bay 03 crate moved out of the backing turn and two existing signs point toward Strawn.

**Before starting a siege.** The four-player wave 50 simulation recorded its first breach at 29 seconds. In a separate route survey I summed horizontal distances between successive county GPS points from each district center to Strawn. At the pickup's target speed of 45 studs per second, without allowing for acceleration, stops or slower turns, the shortest estimate was 50.3 seconds from the Comanches and the longest was 241.2 from Phantom. San Saba took 85.9 by this estimate, Wattz 164.0, Webb 198.3, Perdido 107.9 and Shaft 92 144.5. Rail dispatch is a separate option at Perdido. Actual driving times still need measurement. The subsequent camp update added an away count to the pump.

The disposable build and the previous Buzzard Cut build retained the same nine save keys and read each other's STR1 codes. Live driving, prompt visibility and multiplayer replication remain open.

## Buzzard Cut and the mine approaches | December 15

[26 headless results](docs/buzzard-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Saddle Junction to Starlite.** Follow the highway east to the break between the mesas at (1672, −3567). The old bridge has fallen into the wash south of the road. The yellow service ladder on the opposite side leads to a stranded van and four scrap under canvas. From the north lip the road is 68.9 studs below. The offline sweep found all eight pier bases seated, the nearest solid geometry 28 studs from the highway centerline and clear terrain sightlines from either approach. The ladder, canopy and crate have room for a walking route. Actual climbing, falling and vehicle physics need a local playtest.

**Rust-Maw.** The first four-arrival simulation missed Chainwalk when players were 360 studs beyond its two landings. The server measured from the middle of the bridge. Long scenery now starts preparing at least 420 studs beyond its footprint on either axis. The tile budget stays at eight per preparation pass. The rerun assembled both landings with near terrain ready. A separate check left the region and came back during cooldown. All four salvage cases paid once each and reopened after the simulated 90 seconds.

**District details.** Look for ward linen under the salvaged lamp at San Saba, a cable down the western fork at Fort Phantom and a disconnected well at Perdido. A derelict coach and passenger bench now sit on the east boulevard in Shaft 92. The offline checks included the aisle and intake turn. The follow-up path around the chapel pier is recorded above.

**Verification.** The first integration run passed 25 of 26. The county drive harness missed the stream import after stop registration moved. Both route tests now load the same server registration code. The final run passed all 26 on the same disposable build. The nine region keys and both directions of STR1 save compatibility passed against the Red Dog build. No Studio or Player session ran.

## Red Dog Lime and the cable camp | December 15

[23 headless results](docs/limeworks-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Webb to Shaft 92.** Leave the new relief tank at Webb and head past Bell Ranch. At 3,100 studs into the 5,309-stud road, look south for the two Red Dog kilns and the diagonal belt climbing into the taller one. Walk in from the shoulder to the crate beside the shed. The roller salvage uses the common four-scrap reward and 90-second crew cooldown. The terrain leaves the upper roof visible from both approaches out to 500 studs. The nearest solid geometry in the works is 49.8 studs from the road centerline.

**Rust-Maw.** Cross Chainwalk and turn west past the winch. The short ramp leads into a cut-open freight box and packing bench beside the crane. The loading deck hangs 37.4 studs above the shelf at its center. The first walking check caught the edge of the ramp. Lowering the deck by 0.75 studs cleared the step without cutting into the cliff. Look back toward the hanging sign for the winch, then take the bridge south for the weigh gate. The block and cage are stationary.

**Other districts.** A fenced strip stall sits behind the Comanches service van. At Wattz, the car shell and loose parts face two packed cases across the sorter aisle. The pickup turns and Bell Ranch tank approaches passed offline. Both builds retain the nine ordered regions and read one another's STR1 saves.

**For the isolated playtest.** Sight along the Webb road from (-1508, 4663) toward the works at (-1357, 4823), then reverse from (-1138, 4816). On the north rim try walking past the winch to (-5474, -5625) and onto the loading deck. Check actual visibility through dust, the salvage prompt for two players and the return across the cable span. No Studio captures or physics run in this pass.

## Chainwalk and the west road | December 15

[22 headless results](docs/chainwalk-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Rust-Maw.** Turn right at the crest for the four-turn descent to the mill. On foot, take the left fork past the stripped truck and shed. Chainwalk carries a steel walkway 834 studs between towers above the east side of the mine. The seized cage hangs 33.9 studs above the ground. The crate by the north winch is worth four scrap. Return across the bridge and turn left at the red sign for the weigh gate. Fort Phantom’s west fork now points southwest to the mine during all three Dead Air stages.

The first layout survey showed the upper haul stripe extending beneath the landing. Stopped the stripe at the fork without changing any heights. The offline check covered both end ramps, deck seams, tower support, sign directions, the walk from the lip and the full spiral. A 15 × 12 × 28 stud pickup envelope had at least 11.4 studs of separation from the new crossing and junction geometry. The cage is scenery. Walking and driving with Roblox physics remain unverified.

**Perdido.** The Strawn rail directions remain on both approach signs after a teammate installs the governor. Two simulated map clients agreed on the No. 6 return point. The passenger diverted to the Boneyard, resumed Mercy Run and kept that selection after the governor came online. Separate tests covered governor and field payouts. Actual passenger replication needs Studio.

**Shaft 92.** A stripped pickup under a dead elm marks the western cross street. The first offline sweep of road 60 from the Webb bend to the crater measured 5,309 studs, peak axle grade 0.136 and peak cross slope 0.115. Red Dog Lime now marks the long stretch after Bell Ranch.

The new place passed the targeted Lune runs, including a comparison against the Maw build for save compatibility. Luau compilation, Selene, source analysis and formatting passed. The live beta is unchanged.

## Rust-Maw | December 15

[17 headless results](docs/maw-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**How to get there.** Select Rust-Maw on the county map. The original ninth marker at (−5040, −4680) is still the highway junction. Head northwest under the stacked freight boxes. The steel ramp on the mine side reaches the solar watch post. Continue to the lip and turn right to descend the haul road. Look for the hoist chain crate by the shed northwest of the furnace. It pays the crew four scrap on a shared 90-second cooldown.

**Shape and scale.** The new reference and the world book both call for a working strip mine. The pit center is northwest of the gate at (−5650, −5140). The four-turn shale bench descends around a twelve-bucket excavator, an elevated conveyor and a 169-stud slag stack. Two higher cuts rise behind them. The sampled west wall rises 151.7 studs from the pit floor. This is smooth voxel terrain with no building pads. The county roads and save coordinates stayed put. The gate and mill use separate streaming jobs with local terrain bounds.

**What was checked.** The first build exposed a short gap in the debris exclusion near the junction. The second closes it. The terrain sweep reported peak longitudinal grade 0.309 and cross slope 0.098 across the entry and spiral. The gate test checked supports, lane clearance and both ends of the ramp. The mill test checked wheel and stack sightlines against terrain, grounded trestles and duplicate salvage claims. The map routed both ways and the Skyway and Maw builds read each other’s camp codes. All nine region keys matched. Compilation, Selene, Luau analysis and formatting passed.

**What remains.** The high crossing, lift and further cliff settlements are still planned. The Ironhide raid encounter is separate. Physical steering at the transition onto the bench, streaming across the pit and smoke visibility need isolated Studio play. No live release.

## Skyway Motel and a call home | December 15

[23 headless results](docs/skyway-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**From San Saba to Webb.** The clinic wall marks the south road. At the bend before the airfield, Skyway Motel sits on the east shoulder. Its two salvaged housing wings and old office step down the slope around an abandoned airport bus, stripped cars and luggage. The winged vacancy board points to Webb on one face and San Saba on the other. A propeller marks Webb Field at the runway turn. Its lower arrow points to Hangar 3 and switches to W 19 while the crew searches for the recorder.

**On I-20.** The interchange is east of Strawn on a separate road. Drivers arriving from Strawn and Wattz now see the old filling station name above the service directions. The ramp and race route kept their original alignment.

**When a wave starts out of town.** Open the county map and select **Defend Boneyard** in the upper left. The route changes only when you choose it. After the wave, **Resume** points back to your unfinished field job. A late arrival with no prior selection gets the nearest job already started by the crew. Jobs that nobody has started never take over this button. Governor tracking remains on the right. No save code, terrain height or slot order changed.

**Evidence.** The first placement check found dead branches in the shoulder. Moved them inland and separated two overlapping cargo cases. The motel sign cleared both approaches at 140–390 studs. The grade at the pickup axles peaked at 0.229 and the cross slope at 0.301 on roads 12–14. The expanded four-player simulation covered 15 stops and the west road in both directions. Its oversized pickup sweep left 17.5 studs to the nearest tested roadside obstruction on that leg. All five job simulations kept their second objective and paid once. The client checks exercised the map button, late arrival, a distant wave warning and a teammate completing work during selection.

Compilation, Selene, Luau source analysis and formatting passed on the changed code. These are offline measurements. Actual driving, map legibility on device and simultaneous clients still need isolated Studio QA.

## West freight and the industrial sidings | December 15

[19 headless results](docs/west-freight-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**San Saba approach.** North of the western crossing, a tanker lies on its side and a boxcar has slewed across the wash. Both use the existing Boneyard stock. A local terrain probe placed both in their owning tile with the nearest sampled corner over 23 studs outside the lane. Oilfield props and roadside scatter now avoid planned wrecks. Detailed train meshes inherit the rust tint from each wreck when streamed in. Intact trains still share the original finish.

**The railway.** The ridge hid the low north warning plate from the far approach, so the plate sits higher on the salvaged pole. Both directions passed the driver sightline check from 135 to 250 studs at the western and Route 5 crossings. Each rail now follows its own ground samples where the road twists. Rail tops cleared the asphalt by 0.094–0.114 studs at Wattz and 0.012–0.341 at Perdido, with ballast below the road at all six crossings. The terrain, road heights and nine FLS2 slots are unchanged.

**Perdido and freight jobs.** Moved the cargo and hydrant out of the receiving aisle, reused two oil barrels and fitted a track-end warning. The path check covers a six-stud walk to the drop pipes and the last 208 studs of siding. Back Order and Dead Air kept the second pickup marked after the starter left in simulated co-op. Both paid once.

The first build passed 19 suites. Static analysis then flagged the missing height return values on a delayed rail sample. The second build includes that fix and both western sign checks. Luau compilation, Selene, source analysis and formatting passed on the changed code. Actual streaming, vehicle handling, visual finish and two-client behavior still need isolated Studio play.

## Rural crossings and crew handoffs | December 15

[Headless results for both builds](docs/crossing-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Route 5.** The cab follows the original asphalt. South of Twin Tanks the rail tops stood up to 0.96 studs above it and the gravel bed projected as much as 0.73 studs into the lane. The rail fitter now uses the same three terrain readings to tilt the two rails with the road and lower the bed through rural crossings. The yard inside X ±512 retains its existing profile. No terrain or road elevation changed.

The double crossing near (1924, 364) now has a weathered warning on each approach, each mounted on a City Props Pack pole. The shoulders stay open. The sampled rails were 0.12–0.21 studs above the road and the highest ballast was 0.09 below it. On the three other mainline crossings the highest rail was 0.26 studs above asphalt. The Route 5 axle height difference peaked at 0.84 studs over the sampled drive. A separate local sweep of possible wrecks in tile column 15 varied the car model, offset, roll, count and direction. The nearest tested car part stayed 5.49 studs beyond the shoulder. This sweep used selected extremes of the placement ranges. Actual wheel contact, sign legibility in dust and the exact Roblox random layout still need Studio.

**Crew jobs.** At San Saba, Webb and Shaft 92 both steps were visible and within range from the tested positions using the kit meshes and sampled terrain normals. No buildings or objectives needed moving. The five field jobs now have a disconnect simulation using the server prompt handler. After the first player leaves, the active marker stays up and a second player can collect the single eight-scrap reward.

**Pickup controls.** A queued input steered someone else's truck in the simulation when the former driver's seat reference was stale. Steering now requires the current seat occupant. Disconnected players and removed characters also lose access to the boarding and recovery prompts. Twenty focused checks passed on the first build. Seven checks on the second build covered the pickup fix, recovery, race, dispatch, county drive, crossings and world data.

## Route 5 freight turn and Pump Watch | December 15

[19 targeted headless checks passed](docs/freight-turn-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**From Fort Phantom**, follow Dry Jack to the right fork at Saddle. The two water towers at the abandoned radiator shop mark the midpoint of the 2,764-stud stretch south. Cross the tracks and turn left at the tall green board for Wattz. Straight ahead takes you to the Comanches on I-20. From Wattz, follow the highway signs out of receiving. At the wrecked sedan take the right for Saddle or the left for I-20.

The scripted drive followed both directions through the turn and onward to Wattz with two drivers and two distant players. It loaded all ten selected scenes once. A 12 × 28 stud pickup sweep left 16.7 studs to the tested roadside objects on the Wattz branch. An earlier pole placement left just 1.39 studs past the shoulder. Moving the board uphill and turning it toward the road raised the minimum sampled clearance to 10.14 studs. The two towers cleared the sampled view from both approaches at 100–440 studs. Check the actual crossing, nearby train cars, dust and sign legibility in Studio. The tests cover the terrain grid and selected model bounds.

**Perdido.** A queued override from a disconnected player could still shut down Pump Watch. The same issue let a former host power the depot after rejoining under a new player object. Both now require a current player and character. The watch also abandons a warning when the target character changes. The refinery test drives both real callbacks, simulates a departure during each wait and submits two shutdown requests. The watch stops once, the boards change and the governor awards eight scrap once. The campaign test rejects the former host and a removed character before accepting the current partner.

The first asset check read an older default place and failed on the missing hydrant. The saved results explicitly target the new disposable build with its Boneyard and Creator Store kit. This pass left terrain heights, save formats, Studio and the live beta alone.

## Return directions | December 15

[All 80 headless checks passed](docs/wayfinding-verification.txt) · [Work queue](docs/WORK-QUEUE.md#next-in-order)

**Saddle Junction.** The old board showed the same instructions to both returning drivers. From Wattz that meant a misleading turn back toward Wattz. The new sign between the approaches at (1258, −3641) uses a pair of City Props Pack telephone poles. From Wattz, take the left fork for Dry Jack and the right for Starlite. From Starlite, keep right for Dry Jack or turn left for Wattz. The original west board confirms the road to Phantom via Dry Jack.

**Last shift bus.** The bounding boxes of its phone poles obscured all three sampled points on the roof from some angles. Both poles now stand nearer the highway. At least two roof targets cleared the terrain and prop bounds from both directions at 100–450 studs. The new sign cleared both approaches at 140–420 studs, and the poles left at least 11 studs beyond the shoulder. The scripted four-player drive loaded all seven stops. These checks use sampled terrain and model bounds. Real mesh visibility, dusk, fog and truck handling need Studio.

**Districts.** The reverse of the Comanches club sign points to Strawn. Wattz’s belt carries exit directions from dispatch. The company bus and corner building moved to keep the bus visible from the market crossing. At Shaft 92, the tank now clears the view from the East Bank turn. A tenement screens the distant ridge until the alley. Check the directions on the back of the saloon stair sign when returning to the valet.

## Camp recovery and oilfield paths | December 15

[All 80 headless checks passed](docs/recovery-verification.txt) · [Remaining work](docs/WORK-QUEUE.md#next-in-order)

**After an overrun**, the host can still use the Restore camp box at the depot. Even if someone starts a fresh wave and wins, the host can choose **Select pre-loss save** to bring up the earlier camp. Press **Restore** to apply it for the crew. The server keeps one extra checkpoint from the highest lost run until the crew restores it or saves at that wave or higher. It transfers to the next host on the same server. Copy the STR1 code before leaving the server to keep it elsewhere.

A new wave 50 scenario reproduced the loss of the previous camp when the crew saved a fresh run. The revised simulation covers 1, 2 and 4 players, a lower-wave save, host handoff for the co-op groups, recovery at wave 49, a workshop patch and completion of wave 50. The picker, repeated defeats and dismissal were tested separately. Save formats and FLS2 order stayed unchanged.

**Perdido.** The motor housings and wellheads now follow their full footprint. A deterministic headless survey found exposed bases under 54 of 170 motors. The new fit kept 158 sites with no sampled gap and skipped 12 severe ledges. This uses sampled terrain and a test layout. Studio placement and final counts can differ. The marked paths now avoid the tank, canopy bases and console. The southeast climb bends around the rock lip. No terrain was cut.

**Return routes.** Follow the clinic and road marker at San Saba, the Dry Jack exit at Fort Phantom and the flight log directions on Webb's Hangar 3. In Studio, inspect both faces of the fork signs and check the changed taxiway placard from inside the pickup. The recovery control still needs real touch and controller testing.

## Shaft City | December 15

[78 headless checks passed](docs/shaft-city-verification.txt) · [Work queue](docs/WORK-QUEUE.md#city-and-campaign-pass) · [Kit and weather packages](docs/COUNTY-SALVAGE.md#city-blocks-and-weather--december-15)

The city pass places 226 exterior housing stacks and 148 other kit objects in 59 blocks that can load independently. Homes keep their paired wall and pipe meshes, with varied scale, orientation and sun fading. A 25-point terrain survey supports each stack. Streets change the surface material without cutting the hillside. The map stays 16,384 studs across with the same nine FLS2 keys.

| Destination | Homes | First places to inspect |
| --- | ---: | --- |
| Comanches | 60 | Enter from Strawn at (1278, 995). Look back across the shop boulevard and uphill terraces from the cloverleaf. |
| Wattz | 60 | Follow the rail spur to the company town. Visit the bus at (5046, 272) and the freight market at (5862, 200). |
| Devil’s Sinkhole | 94 | Enter from the west at (720, 5580). The steamer crosses a 684-stud impact bowl centered at (1150, 5580). Both bridges have rescue ladders. Check the eastern street at (1920, 5599). |
| Perdido | 12 | Find the shift bus and canteen south of the Lease 17 road near (3484, 965). |

Shaft 92's green haze, luminous mist and drifting particles are visual effects. A player at Strawn keeps normal weather. WindShake moves nearby brush, and spr eases the color change. The original water channel continues east through the fault. Bridge footings now use submerged rock heights.

The earlier Shaft City trip cleared both pickups and all six original stops, with 8.1 studs of minimum clearance in the Dry Jack to Starlite sweep. The shared campaign exercised two host changes, a carrier rejoin, one eight-scrap governor reward and manual restore. **Save camp after the governor delivery to keep the scrap in your code.** The automatic checkpoint comes at wave clear. STR1 holds scrap, wave, fences and hull. Power and active jobs belong to the server session.

**Street approaches.** Follow Gate Street past the bus exchange to the Strawn fork. At Wattz, use the market path around the raised track buffer to the outlet. At Sinkhole, enter the alley from the east ridge at (2240, 5580), follow the street to the water tank and take the service crossing over the flooded shelf. Walk around the intake registry to reach the saloon and the valet. Vehicles stay on the west bank.

**Co-op arrivals.** Nearby ready blocks now load by distance to the crew. A district with its whole terrain footprint ready takes priority. In the two-player simulation, Last Fare appeared on sweep 25 and the last street on 44. Back Order appeared on sweep 30 and the last street on 45. The change moved Sinkhole’s east entrance from sweep 28 to 6 and its west entrance from 7 to 13. Both sides had safe terrain on arrival. These are simulated turns with a fixed scheduling budget. Real load times depend on the device.

For isolated testing, [street-qa](scripts/street-qa.luau) starts with six views of the new neighborhoods. [shaft-qa](scripts/shaft-qa.luau) sends a second player across to East Bank. Both scripts compiled, including their embedded client and server code. The latest streets and storm still need Studio captures, real driving, climbing, camera visibility, package motion and four-client profiling. The gallery shows earlier builds.

## Crossroads | December 15

[Gemini checklist](docs/WORK-QUEUE.md#gemini-checklist) · [74 headless checks](docs/crossroads-verification.txt)

The workshop now offers an emergency repair between waves below 25% hull. Pay one scrap per four missing points, rounded up, to return to 25%. Use F or gamepad B. Fences keep their own button. Kit explains where to get a full repair. After a loss, the host can use Restore camp at the mailboxes. STR1 and the nine FLS2 keys are unchanged.

With scripted crews of 1, 2 and 4, one Colossus at waves 5 and 25 left 14% hull from a starting 30% behind four fences. The damaged checkpoint restored and the workshop repaired it. At wave 50 an undefended camp at 1% fell after roughly 38, 35 and 29 simulated seconds respectively. Each crew recovered its checkpoint and cleared the retry using scripted defeat callbacks. This checks progression and cleanup. Real encounters and control feel need multiplayer play.

Copper Breaks, the four ore markers and other roadside stops use the same terrain queue as the districts. The client now builds freight templates on demand and releases them when a style streams out. A failed allocation keeps the collision model visible. Measure device memory and streaming delays in Studio.

| District | What changed |
| --- | --- |
| San Saba | Moved the cemetery bell off the path, uncovered ward signs and corrected clinic and delivery directions. |
| Wattz | Moved two clerks into talking range and linked Dock 03 indicators to order status. |
| Webb | Cleared the Hangar 3 aisle, faced the attendant toward arrivals and marked the shelter and return. |
| Perdido | Routed the yellow line around the terminal from Lease 17 and marked the override fork. |
| Fort Phantom | Both forks point to the current Dead Air objective and lead back to the archive after completion. |
| Devil’s Sinkhole | Added two bridge rescue ladders and marked the van and steamer boarding route. |
| Comanches | Cleared the pickup turn, marked Bay 04 and made the crown follow the displayed time. |

The first build missed the last race edit. The source comparison caught it. The second build passed all suites including the packaged source comparison. The refinery inspection test now checks the actual startup ring around Perdido instead of its previous map coordinates. The live beta and older QA places are unchanged. Check the new routes in both directions, real swimming and climbing, storm visibility and four separated clients before release.

## Lease 17 | December 15

The west approach to Perdido passes the last full-size well at (3145, 827) and the company housing at (3264, 832). Fourteen lease blocks have staggered strings of abandoned pumps. Some frames have buckled, others lost their rods. Three stripped vehicle silhouettes now appear along the roads and in the districts. The oil basin and the outlying northern and southern hills have more relief. Road paint leaves terrain height unchanged. Nine FLS2 keys remain in order.

Equip Echo Pulse and hold the mouse button, RT or the on-screen PULSE button. Amber marks a hit and shows remaining health. Mint confirms a finish. The server checks range, ownership, visibility and timing. Teammates can hit the same runner together. Reading the map or the checkpoint menu interrupts held input.

[Lease 17 gallery and seven factions](docs/locations/README.md#lease-17) · [Source models and tool review](docs/COUNTY-SALVAGE.md) · [68 headless checks](docs/lease17-verification.txt)

Both two-client Studio siege drills passed on the development copy. The second exercised explicit activation and the aimed client request in the same wave. Both clients confirmed a finish, two scrap and 64% hull. The final scenery pass was checked separately in Studio Edit and in the headless build. Studio counted 117 standard pumpjacks east of X=2100 and south of Z=0 in the loaded review tiles. This is a partial survey.

The next playtest should cover actual phone and controller input, high latency, and streaming performance with four players traveling separately. Compare the loaded refinery approach with the empty prairie. The opening class and settlement choice and the story cutscene stay deferred.

## County roads | December 15

The junction at (1094, -3819) directs crews between Starlite, Wattz and Phantom. Follow the road east to the last shift bus at (1982, -3410). The two landmarks load once on approach. They add no fast travel, map pins or save keys. The wrecks also appear at Caliche and in the roadside vehicle rotation. See the [screenshots](docs/locations/README.md#county-roads) and [66 headless results](docs/roadside-verification.txt).

In an isolated Studio copy the closest shoulder gaps were 11.88 studs at the sign and 29.40 at the bus. All 27 content requests for the seven new sources succeeded. The Caliche headless footprint check measured 10.1 studs. These are clearance and loading checks, not vehicle handling or frame-rate measurements.

On the current build, two local Studio clients each loaded their map and a different roadside landmark. Simultaneous claims at the Phantom Wash crate yielded four shared scrap once. The test moved characters directly between sites.

The first wave was exercised on earlier local builds with one, two and four scripted players. The runs ended with 64, 64 and 46 hull respectively. Remaining work includes boss pressure, recovery and hardware profiling.

## Headless handoff for isolated co-op QA

The two December 15 patch documents were adapted to the current branch. The execution ZIP and its full handoff were unavailable. The older Gemini archive was left intact. [Gate output](docs/local-play-gate.txt) includes the locally written combat and wilderness suites. The source mapping test compares every server and client script against the built place, including Cab/Wagons. Rojo already maps both directories and the Boneyard.

Route 5 leaves Fort Phantom through the east gate to avoid the reserve barracks. The saddle leads into the current Wattz freight road. Dry Jack and Starlite have their own turnouts. The supplied wash coordinates pass within 944 studs of the north crater center. The claimed 1,340-stud clearance does not hold. Road paint and the five wilderness survey pins leave terrain heights and the nine save slots unchanged.

The server prioritizes occupied cells and their neighbors, then rotates district work and limits near and distant tiles per focus. The 8 ms target applies between work units. A single terrain write or structure can exceed it. Actual frame times require profiling.

For isolated Studio QA use only a disposable copy. Start with two clients and repeat with four.

1. Split the crew between a moving pickup, the Sinkhole and Webb. Watch for missing ground during seat changes and verify distant ridges continue loading at the stationary site.
2. Toggle wilderness on the county map, select all five destinations and collect each cache. Check that two clients cannot collect the same reward at once.
3. Drive the widened interchange and follow the factory road. Inspect rail and conveyor clearances, ramp approaches, cable streaming and externally referenced textures.
4. Join during a siege. Compare lane forecasts, crew job dialogue and supplies on both clients. Test recovery after defeat and reload a pre-existing save in an isolated test environment.

## Ironhide waves and faction activity

[First-wave timing chart](docs/first-wave.png) compares uninterrupted arrivals for one and four players. Run `py scripts/horde-chart.py` to regenerate it from the Luau planner. Solo threats rotate between the three gates. Larger crews face overlapping packs. The counter includes scheduled reinforcements. A Colossus joins every fifth wave except wave 50, when Bullhorn calls in Tank Rats at 75% health, then Stampede and Dog Boys together at 40%. The crew can still use STR1 checkpoints. This is a wave adaptation of the world book, with six roles and scaled health. It does not implement the full day campaign.

Mercy Run restocks the ward. Back Order opens the Wattz repair shutter. Webb displays the recovered flight recorder and Fort Phantom restores Band 4. The Sinkhole valet acknowledges returned bags. The Ordo sanctuary gauge responds to the pump watch and the Comanche garage clocks show the shared best lap. See [district owners and follow-up work](docs/WORK-QUEUE.md).

Build 14 passed 56 headless suites. These cover simulated dispatch and wave callbacks, six rig variants, 240 planned rosters, the seven district paths, and camp compatibility. Selene and Luau analysis returned no code diagnostics on changed files. In-game timing, multiplayer replication, animation quality and vehicle handling still need live review.

## Western road and guides

West Mail and Bitter Well are selectable on the county map. See the [offline relief chart](docs/phase-one-relief.jpg) and [roadside notes](docs/ROADSIDE.md). The largest interval between named stops on a single measured road segment fell from 3,416 to 2,631 studs. This measures spacing, not total travel distance or the amount of scenery.

One missing guide module previously stopped every custom skin from loading. Each guide now falls back independently. Conversations respond to governor delivery, camp defenses and active waves. The crew HUD, workshop and ore prompts have readable separators again.

Build 12 passed 51 headless suites. Selene and Luau analysis returned no code diagnostics on changed files. Live prompts, map legibility, faces and movement still need Studio.

## Crew continuity

Respawning now retries a failed character load and ignores stale death timers. A simulated player defended the same wave after returning. Checkpoint control passes to the next crew member in join order, with no inherited restore cooldown. The last completed wave still supplies an automatic checkpoint. Dead or distant characters cannot restore. Station transfers recheck the rider after streaming so a newly seated driver stays with the vehicle.

Build 10 passed 46 headless suites, including host succession, driver changes, dispatch and map routing. Run `lune run tests/camp-compat ../County-Crew-10.rbxl ../County-Crew-06.rbxl` for the two-way STR1 and nine-key check. Selene and Luau analysis returned no code diagnostics. Simulated players and clocks do not establish live multiplayer behavior.

## Last Exit and crew recovery

Four signs and a worn return lane lead from the finish around the diner to bay 03 and back to I-20. The headless route sampled five lines across the course and ran the six gates for five scrap. The governor test now uses the current Perdido offset and checks shared prompts after the first player leaves. It counted one eight-scrap payout.

Wave 100000 produced a checkpoint the loader rejected. Saving now caps the recorded wave at 99999 while keeping STR1 unchanged. All 40 headless suites passed and changed Luau files passed analysis and lint. Driving physics, replication and live joins still need Studio.

## Three district routes

Perdido has two overhead pipe runs from the accumulator to the kilns and a lower line from the choir roof. Fort Phantom has a rooftop direction finder and five signs. The fence and sentry now leave room for the Dead Air approach. At Sinkhole the valet support moved 13 studs clear of Last Fare and the dirt path reaches the key crate.

All 37 headless suites passed, including `ordo-path`, `phantom-path` and `sinkhole-path`. Selene and Luau analysis found no code issues in the changed files. Walking, interaction prompts and skyline visibility still need live review.

## Webb to Perdido

[Webb flight line plan](docs/webb-route.png) shows the sampled route from the flight log to W 19. An attached wing projected 0.48 studs inside the marked strip. Moving that wreck 13 studs north leaves 12.54 studs of clearance. W 08 has its detached tip on the other bank. The two fuselages and separated tail have ground contact in the sampled terrain. The recorder moved clear of the recovery van. Run `lune run tests/webb-path` then `py scripts/webb-route.py` to regenerate the plan.

At Perdido the gauge works blocked the processional route. The revised aisle passes a shift bell on paired risers. The governor and override approaches were checked against the district kit, cracking unit, receiving walls and stock footprints. Moving NPCs and live vehicle handling are still unverified. County-Crew-04 completed 35 headless suites.

## Starlite and the Wattz counter

The Starlite Drive-In at (2848, -3240) marks the bend from Dry Jack toward Wattz. Route guidance includes the new pin. The map and HUD now share the current objective position even when the second prop has not streamed. At Wattz the returns desk, late shipment and two drums moved away from the cross-aisle. Follow INVOICES and PICKUP under the blue canopy.

The full County-Crew-02 pass returned success for 33 headless suites. The new tests exercise actual Echo Pulse callbacks in a simulated two-player interception and restore invisible radio proxies when a guide is unparented. Guide budget, retry, streaming loss, respawn and field objective positions were simulated. The Studio siege harness, viewport and device performance still need live QA.

## County Crew | Technical handoff

The local branch includes the 1dfc5de review plus the subsequent Webb and Wattz move. Before building, the named place and mesh files, both required model banks, all listed scripts, the seven named test files and 94 local gallery JPEGs were found. The local Catalog check passed with all nine keys. The handoff stopped mid-sentence in item 5.

- Defense uses Echo Pulse in the backpack. Face a runner and tap twice or use one close pulse. An unobstructed nearby runner can hurt a player. The server checks visibility and cooldowns. The old Repel prompt was removed.
- Choose a district on the map. Approaching it switches the guide to the active field job. Mercy Run, Back Order, Ground Crew, Dead Air and Last Fare use two stages, shared between players. Completion awards eight scrap once per server. Job progress is session-only. STR1 camp codes and the nine FLS2 keys remain unchanged.
- Empty vehicles offer recovery with R or Y. After 60 seconds unattended they can return to their parking spot when everyone is clear and the destination is safe. The GPS road graph covers all active pins.
- District preparation shares eight tile operations per pass. Only one district assembly runs at a time. Near terrain rings still run first. This is a scheduling change with no measured live timing yet.
- A loaded camp now updates the existing table in place. The reported HUD freeze was not reproduced. The prior closures shared the same variable, so the claimed explanation was unconfirmed.
- Dust now adjusts the authored Atmosphere instead of detaching it. Fixed distance fog cannot guarantee a hidden terrain edge with Atmosphere active. Test this from the crane and on fast turns. Only two nearby guide meshes are retained per client. More distant contacts use the radio proxy. The mesh stays alive for as long as its visible skin needs it. Fusion and freight are unchanged.
- The San Saba cemetery arcade blocked the southern bridge. Moving it and fitting a ramp behind the cloister gave the chapter path a largest sampled step of 0.32 studs. At Wattz, an opening and ramp now connect the outlet to the receiving side.

All 30 headless suites returned success on the County Crew pass, including pulse, field-jobs, recall, route, moving-crew, mission-path and outlet-path. The tests use simulated clients and geometry. They cannot verify live input, replication, mesh budgets, player frame times or visibility. No Roblox release. Keep Studio QA separate.

## West gate and Mission crossings

West-Gate-02 adds a sheltered weigh counter against the western container stack, a bench and freight supplies. The earlier deadfall moved clear. The crane ladder reaches 1.5 studs below the sampled surface and ends 0.4 studs above the walkway. The static route to the tank passes a three-stud width check along the jib. From the tank edge, all nine sampled positions on each east and west approach and five of nine to the south were visible in a simplified collision model. These estimates exclude dynamic objects, weather and streamed dressing.

Four timber aprons now connect the two Mission trench bridges to the banks. The largest sampled step fell from 0.97 to 0.26 studs at the west crossing and 0.65 to 0.15 at the second crossing. The check includes the SanSaba module and its solid props, not separately streamed district blocks. Walk both in Studio before accepting.

Headless checks completed for store-slice, district-size, boneyard, lookout, yard-view, mission-path, ground-fit and freight. No live tests.

## Rescue 92 and shared salvage

The rescue hoist at (-1088, 4785) breaks up the 3,918-stud stretch from Bell Ranch to the Sinkhole. Its sign points back to Webb for evacuation and warns of a collapse at Shaft 92. The closest corner of the post is 23.8 studs from the road center. The gap survey compares straight segments with known stops within 175 studs of their centerlines. Run `py scripts/road-gaps.py` after the phase survey.

Headless checks for Rescue-01 include `tests/rescue` for shoulder clearance and sign direction, `tests/paint` for stable finish variation on five imported vehicle models and `tests/claims` for competing salvage requests. Each crate now tracks its own server cooldown independently of prompt visibility. The test simulates a double claim, premature reactivation, removed prompts and separate 30- and 90-second resets. Live two-client testing and the visual inspection of vehicle finishes are pending.

## East and west relocation

Wattz (5504, -352) now receives freight from the turnout at X 4272. The route from Phantom joins the outlet road west of Mile 47. Webb (-4608, 2960) moved south and inland to preserve the runway without changing the ridge. Bell Ranch followed the rerouted road toward the Sinkhole. Last Pull remains on the mainline.

East-West-02 completed 20 headless checks. All 52 road segments passed the terrain sweep. The rebuilt freight branches connect, the nine save keys retain their original order and the peak sampled slope across the Webb runway was 8.66% (tests/airstrip). Check road crossings, placement and driving in Studio when available.

## Wilderness additions

The Last Pull build completed 19 headless checks. No Studio drive or live multiplayer session was run. Terrain geometry and the nine save keys are unchanged.

- Copper Breaks (-1430, 760). Both winch paths passed. Minimum sampled cable clearance was 15.56 studs. Run `lune run tests/ore-tram` then `py scripts/ore-profile.py` for the [section drawing](docs/ore-tram-profile.png).
- Bell Ranch (-2880, 4032). Follow the map pin to the pen. The nearest sampled footprint was 34.16 studs off the road center. Run `lune run tests/ranch`.
- Split Crown (1084, 3904). The old road ends on either side of the through lane. Both signs face incoming traffic. All 52 parts clear the 15-stud half corridor. Run `lune run tests/highway`.
- Last Pull (1088, 64). Follow the north side of the mainline to a dismantling line. This discovery is marked on the offline survey only. Run `lune run tests/breaker` for the aisle and rail clearance. Ranch and salvage crates each use the existing four-scrap reward with a shared 90-second cooldown.


Earlier build reviews are available in [the project history](https://github.com/LuminousInk/fallout-lone-star/blob/7b294c19098aa77fa866c580df1f30db69b3b181/fresh-notes.md).

## Dry Jack Fuel & Ice

Select Dry Jack on the county map. The stop sits on the north side of the Phantom–Wattz highway at (448, −4440). The shared spares crate is between the two service islands and the buildings. See the [headless site plan](docs/dry-jack-plan.png). Run `lune run tests/dry-jack` and `python scripts/dry-jack-plan.py` to regenerate it. The footprints clear the highway shoulder in the survey. Test the truck approach, kiosk collision, map selection and two simultaneous claims in Studio when allowed.

The western double track now curves through two lower saddles and the creek below Phantom has wider banks. Run `lune run tests/rail-corridor` and `lune run tests/road-corridor` for the terrain under the routes. These checks exclude model collisions. See the [active work queue](docs/WORK-QUEUE.md) for the next tasks.

## Moving terrain coverage

The near terrain loop now snapshots each crew position before requesting five rings and defers landmark work until all near rings are requested. In a simulated 2-stud crossing after ring 2 the prior loop requested 116 distinct tiles and missed a five-tile strip. The new pass requested all 121. Run `lune run tests/moving-crew` and `lune run tests/horizon`. The fog cap checks client terrain in three directions and recovers at up to 84 studs per second. Probe coverage is approximate. Verify actual streaming, district arrival latency, camera turns and the Mile 47 skyline in Studio when allowed.

## Phase 1 terrain pass

Five branching creek systems, additional ridges, ten caprock formations and an eastern dune field are in the current build. The Mile 47 north saddle was too steep. Shifting the overlapping fault tips opened a 348-stud sampled path. Run `lune run tests/field-passes` and `lune run tests/relay-rim`. The shared storm cycle, glare response and scrub patterns still need live visual inspection. Studio stays closed while headless mode is active. Earlier pictures below predate this pass.

## Mile 47

Seven fault segments form a broken ridge north of the office. Three clusters of fallen rock, scrub and deadwood line its base. Run lune run tests/relay-rim to compare the rail and station samples with the old terrain. Two Studio clients loaded the stop and shared one four-scrap award after the terrain change. The high view still shows a distant break in the western horizon. Check that view with the client fog and test the gap on foot before routing anyone through it.

Follow the main tracks east from Strawn toward the Perdido spur. Look north for the broken windmill at (3392, 294). The line office has a suspended timetable and a lit dispatch desk. Salvage wire from the crate between the porch and the pickup for four shared scrap. The crate resets after 90 seconds. This is a streamed stop, with no additional save slot. Use scripts/mile47-qa.luau in an isolated Studio copy for the two-client claim and doorway test.

## Receiving walk 03

On the return from the governor crate, look for the tall red 04 at the cross street. The stranded pickup and spilled freight frame the turn. In scripts/receiving-walk-qa.luau both Studio players walked from the pier to the governor crate and back onto the pier. This checks movement only. The prompt and handoff remain untested.

## Receiving walk 01

Follow the overhead Unit 6 board south from Receiving 04. The next two signs lead to the governor crate and the reverse faces point back to the docks. Two Studio clients walked from the pier down the ramp and finished within ten studs of the crate in scripts/receiving-walk-qa.luau. Pickup and return still need testing. This build is local.

## Co-op beta 06

The [Roblox beta](https://www.roblox.com/games/97625740054613) is private. Verify live asset and mesh permissions before inviting testers. The local 06 build includes the corrected faces and both clients loaded the five guide skins in the isolated Studio tour. See scripts/guide-qa.luau.

Start at Strawn and use T or gamepad Y to talk to Kit, Rook or Penny. Archivist Vale and Warden Sable are at the refinery. Each guide uses a simplified Tripo mesh with a radio proxy if Roblox mesh access is unavailable. Their visuals are stationary. The separate Kit-Rig-04.glb prototype includes an idle and greeting, and is excluded from this place. Its compact variant has 13,437 triangles. Version 04 replaces the waving hand, adds a forearm roll joint and reshapes the jaw. Use scripts/kit-rig.py with --compact to generate the lower-detail model.

Follow the road northwest of Strawn to the first oil lease near (-816, -80). The abandoned trucks are scenery. The pair of derailed cars east of town are near (700, 99). The rail bed now follows sampled terrain and waits for both sides of chunk boundaries. Rails can be steeper than the former 5% grade limit. No rail traffic simulation is included.

In a two-client Studio test the server registered all five guide prompts. The clients visited the yard, wrecks, first lease and Perdido. The loaded area contained eight derailed wagons, four derricks and fourteen pumpjacks. At Receiving 04, all 26 rail midpoints cleared ground and all 13 ballast spans met the terrain. The complete route still needs a visual pass. Check mesh permissions and four-client performance in the published version. Camp saves use codes.

## Perdido receiving pier

Follow the north spur to the Poseidon receiving board. The striped ramp connects the platform to the passage between the warehouse and the sawtooth hall. Two Studio players walked up together. The server checked rail clearance along the final 208 studs. The minimum streaming radius is now 384 studs. The overhead retest showed ground under the west approach. Check memory on lower-end clients and repeat with four separated players. Use scripts/perdido-pier-qa.luau in an isolated copy.

## Wattz freight access

The sign near the distribution hall points to Dock 01 and the rail spur. Pickups now follow the metal ramp and warehouse floor. In isolated two-client Studio runs, both clients loaded terrain along the final 240 studs of the spur. Studio ground measurements revealed buried track at the outlet. The revised spur rises gradually after the switch without editing terrain. Both clients checked that the rail head at each of the final 26 rail midpoints cleared the terrain. A test pickup with both players aboard entered Dock 01 and reversed back to open ground. This is a separate test from the spur survey. To repeat it, set route to "Wattz" in a disposable copy of scripts/webb-drive-qa.luau.

## Webb airfield approach

The orange windsock and runway marker stand east of Hangar 3. The concrete apron, tapered approaches and alert floor now support the vehicle wheel rays. The pickup initially stopped against the north lip. The three entrance panels now extend into the taxi lane without altering the terrain.

Use scripts/webb-drive-qa.luau in a disposable Studio copy only. The two players start at the west threshold and check client terrain along the first 240 studs. They are then positioned at a temporary pickup outside the hangar. In Studio, both clients loaded the sampled runway terrain. With both players seated, the normal driving controller moved the pickup into Hangar 3 and reversed it back onto the terrain.

## Freight bays

Webb Hangar 3 opens north toward the runway. Follow the apron centerline to the repair floor between the suspended engine and tool stations. At Wattz, enter by the west ramp at Dock 01, then turn left after the shutter into the aisle beside the picking racks. The middle shutter is closed. The dock and hangar both sit above sampled terrain. Three short courses of concrete apron panels follow the rise to the hangar. Small patches of gravel still interrupt the outer panels. Their interiors use the existing cleaned salvage kit.

Run scripts/bays-qa.luau only in a disposable Studio copy. It places two players on the ground outside each building, then walks them in and back out. Both clients completed both round trips on Freight-Bays-02. The center strip passed the terrain clearance test. No driving was tested.

## I-20 motor courts

Tumble Inn is west of Last Exit at local (-336, 160). Reel Motel faces the drive-in lot at (182, -368). Both have an open lobby. Go through the center entrance, follow the lit ramp along the rear wall, turn onto the second floor and walk out to the gallery. The numbered doors are decorative. The service counter and key rack use the same sampled slab as the building. The terrain bed and save keys are unchanged.

Use scripts/motel-qa.luau only on an isolated Studio copy. Both scripted Studio clients passed in Motor-Courts-02. One walked each motel from the ground outside the lobby up the ramp and onto the balcony.

## Shaft 92

The west bank valet and ticket windows now have shutters and salvaged props. Rounded steel edges leave room for traffic at each bridge entrance. The saloon tables have amber ceiling lamps. The upper landing has a wider turning bay. In the two-client Studio test both scripted walkers crossed from the west bank through the saloon to the east intake. One was then repositioned at the first ramp and climbed both levels. Use scripts/shaft-qa.luau only in a disposable Studio copy.

## Brazos Scorch | Terrain survey

Open Freight-Atlas.html locally to pan and zoom across all 16,384 by 16,384 studs. Toggle rail, biome colors, site anchors and planned roads separately. The cursor estimates bed elevation from an 8-stud grid. That atlas predates the Rust-Maw mine. The geographic labels are working names.

In Studio open Ordo-Terrain.rbxl and press Play. The inspection camera starts above the southern ravine. Use WASD to pan, Q and E for height, and 1 through 9 to jump between save anchors. Tiles build outward from the camera during Play. This file has no buildings or road surfacing. The separate gameplay build streams terrain near players.

To reproduce the maps, create the build directory if missing and run `lune run scripts/world-scan`, then `py scripts/terrain-atlas.py` with NumPy and Pillow installed. Outputs land one level above this directory. The unlabelled relief is for viewing. Freight-Height.png stores unsigned 16-bit samples, with bed height in studs equal to (sample minus 32768) divided by 64. Pixels are four studs apart, starting at X -8190 and Z -8190. North is negative Z. Build the inspection place with `rojo build terrain.project.json -o ../Ordo-Terrain.rbxl`.

## Freight branches

Follow the double main east from Strawn. At X 880 take the north branch to the Wattz dispatch warehouses or stay on the main until X 2944 for the south branch to the Perdido process works. Both branches have fixed stops. These tracks guide exploration on foot. There is no new train-driving system. The region anchors have moved in the world bible but the save order stays fixed.

After changing the main line, spurs, site coordinates or height sampler, run `lune run scripts/boneyard` to regenerate the yard and tracks. Build with `rojo build fresh.project.json -o build/raw.rbxl` then `lune run scripts/yard-place build/raw.rbxl ../Lone-Star-Beta-06.rbxl`. Run `lune run tests/freight ../Lone-Star-Beta-06.rbxl` to verify the connections.

## Copper Breaks

Neutral ore camp at X -1565, Z 760. Follow the western rail line out of the Boneyard to X -880. The signed dirt track starts at Z 230, turns southwest at Z 286 and bends up the east shelf past the van. Cross on foot to the assay works and recover four shared scrap from the central ore crate. The crate resets after 90 seconds. The cut and its sandstone towers come from the voxel field. No save slot was added. Earlier terrain atlas exports predate this cut.

In the original Copper Breaks two-client Studio test both players started at the rim. One walked across the 140-stud span, triggered the crate and earned four shared scrap. Measured rim-to-channel drop was 76 studs. The Ore Road revision adds four two-sided signs, a gentler trail bend below the rim, locally colored rock materials and mill equipment. The 828-stud dirt trail follows the underlying terrain. The build test now checks the sampled centerline for grades above 35%. The first scripted rail-to-camp walk reached the crate but the prompt timed out with the camera facing the mill. The revised QA view faces the crate while collecting. The repeat run passed. One scripted character walked the entire rail turnout trail, crossed the span and collected four shared scrap with two players connected. Both clients reported distance fog. Studio also logged a CreatorType warning in its own StarterScript. A full manual drive from the Boneyard to the footbridge remains unverified.

## Night Watch

Start the wave at the pump near X -13, Z 71. Hold Repel near a mutant. Attackers turn with the path and later ranks trail the leaders. The banner shows each lane's count and seconds to breach. Red warns of eight seconds or less.

In Night-Watch-02.rbxl the two-client Studio test scripts/yard-siege-qa.luau placed defenders at South and East and activated real prompts. Both clients registered moving knees and the final banner. Two attackers repelled, two through, two scrap, 64% camp, zero attackers left. This covers one scripted wave. Manual movement and later waves still need testing. Use an isolated copy for the test.

## Last Exit Run

Drive east onto the I-20 ramp at X 1422, Z 1512, west of Last Exit Market. The start gantry is 53 studs up the approach. Pass it eastbound with the elevated loop loaded. Stay on the asphalt, follow the turn arrows and descend through the finish gantry at X 1668, Z 1632. Both driver and passenger see the timer. The first eligible finish grants five shared scrap, with a 90-second crew cooldown. Another drive during cooldown still counts toward the server best. Changing drivers, leaving the deck or taking more than 75 seconds cancels the run. No changes to save codes.

The December 15 two-player Studio run completed the course in 26.30 seconds, checked both occupied seats and awarded five scrap. Manual steering and the larger pickup still need a pass.

Use scripts/ramp-qa.luau only on a disposable local copy. It stages a two-person buggy, drives using regular steering input, checks five points above the terrain, then verifies a shared payout and a return to the ground. Studio images used an isolated chase camera for inspection. Normal player camera controls are unchanged.

## Five district revisions

Open Lone-Star-Beta-06.rbxl in Studio and press Play. East-Road.png shows the route from the Boneyard through both turns to the governor crate. The Freight atlas predates the San Saba trench pass. The save order and governor position relative to Perdido are unchanged.

- Perdido has a guarded plant below the Poseidon accumulator. The shutdown panel at X 3970, Z 774 turns off both sentries for the current crew. The east highway runs outside their court.
- San Saba has a cloister, two drawbridges and a winding 26-stud-wide earthen trench. The trench follows the convent perimeter independently of pad and road masks.
- Wattz has three factory outlet departments beside the north spur and two collapsed assembly halls.
- I-20 has a signed Red Rocket garage and a looping asphalt deck. Approach the old eastbound ramp from the west at Z 1512.
- Webb runway 09/27 extends west to the foothills. The two broken airframes are at X -6200, Z 1937 and X -6530, Z 2135.

Studio views were captured during the build. The factory outlet and station closeups show the first lighting pass. The amber views show the second pass, before final changes to the refinery pipework and buggy suspension. Far terrain can still end abruptly on elevated approaches while chunks load.

## Gameplay review

Open Lone-Star-Beta-06.rbxl in Roblox Studio and press Play. The server builds the terrain around the active districts and the roadside stop at runtime. The editor opens above the untextured Boneyard. Press Play for the terrain, vehicles, interactive props and waves. The nine legacy district keys stay in order. Strawn and the seven faction sites have architecture. That beta predates the Rust-Maw mine. The older map and Tripo source files are separate.

Collect scrap at the cargo crates. Visit the black robot to spend three scrap on a fence. The nearby defense console starts a wave. Walk up to mutants and hold the Repel prompt before they reach camp. The rail dispatch prompt near spawn takes you between Strawn and Perdido. Sit in a pickup or the buggy via the Drive prompt, steer with WASD and jump to leave. Three other seats are available in each.

The host can copy a STR1 camp code from the first mailbox and paste it into Restore camp at the second mailbox between waves. Codes store scrap, completed waves, fences and camp health. Keep a copy before leaving. They are editable private game codes. This slice does not read or write FLS2 profiles, vehicle positions or personal inventory.

Build from this directory with Rojo using `rojo build fresh.project.json -o raw.rbxl`. Run `lune run scripts/yard-place.luau raw.rbxl Shaft-92.rbxl` for the review camera. The sanitized model bank is included. Do not put raw Toolbox downloads under a mapped Rojo path. See [asset credits](docs/DEPOT-SOURCES.md). The archived importer requires the original Creator Store responses and downloads in the local build directory and is unnecessary for playing or rebuilding.

For offline checks run `lune run tests/store-slice.luau Shaft-92.rbxl`, `lune run tests/ground-fit.luau Shaft-92.rbxl`, `lune run tests/road-profile.luau` and `lune run tests/fresh.luau`. The scripted Studio smoke test is scripts/depot-qa.luau. The test checks startup and a scripted market arrival. Asset rendering, driving, live combat and performance require playtesting.

## Next environment work

Work on world terrain and buildings only until Diego changes direction. The seven site modules are SanSaba, Wattz, Webb, Ordo, Phantom, Sinkhole and Comanches. The map offers bearings to all seven. Keep the single terrain writer and build each landmark after its footprint has loaded.

1. Prioritize believable lighting, rock surfaces and weathered building materials. Review the visible far terrain boundaries from elevated viewpoints. The client uses gust-dependent distance fog and removes Atmosphere during play. Review the glare on westbound approaches and check high viewpoints again.
2. Find new free exterior props or modular kits from the Creator Store and Toolbox for the refinery and loading bays. Replace bright blue freight and intact showroom vehicles with grounded, weathered alternatives where possible. Preserve static geometry only.
3. Test the governor handoff in an isolated copy and inspect the route through the refinery to the main rail line. Keep terrain independent of roads and buildings. Preserve the nine district keys.

## Studio checks

The two-player test cleared the final 310 studs into Perdido, turned and returned in 17 seconds after moving the loose cargo and sampling both sides of the vehicle. Set the workspace attribute RefineryTurnOnly to true in an isolated Studio test copy for this short route. DriveEastReturn runs the whole route. The five-district camera tour completed twice. This verifies loading, not traversal.

## Deferred gameplay work

1. Retest the entire east gate round trip using the new refinery coordinates with two players. Confirm sentry shutdown for both players. Test the I-20 loop in the longer pickup with manual steering. Check the route highlight and obstacle cue manually in Studio.
2. Test later waves, barricades and recovery with a moving party. Continue the field dressing around shipping containers without blocking the three lanes. Six small brush patches are in the current build.
3. Keep the session unlocks separate from existing STR1 codes until versioned. Preserve the nine district keys.

## TODO

- [ ] Walk the full route network and check the dry Trinity crossing, rim exits, ravine approaches and loaded terrain edges before adding more structures.

- [ ] Verify map input, waypoint readability, wagon streaming and shared key handoff in Studio.
- [ ] Check the I-20 route guidance and the next co-op objective at Perdido.


- [ ] Get Diego’s layout approval before adding finished textures or detailed trim.
- [ ] Playtest the three field approaches with 2 and 4 players. Check garage clearance, streaming and frame times.
- [ ] After layout approval, build the vehicle modification and power armor rack interactions.
- [ ] Later, let the player choose their character and class, the group they lead and the kind of settlement they establish. Starting groups include raiders, settlers, a religious group, a trading company and soldiers.
- [ ] Near the end of production, create the story introduction cutscene after the opening choices and story are locked.

## Mainline revision

Two east-west main tracks run 16,384 studs at 21-stud spacing. A passing siding branches to the north. The new repair spur runs up the west side of the garage and the ore spur angles northeast. The roundhouse roof and entrance headers are six studs higher. The yard backs directly onto the hill. Climb the south face of the crane and cross its jib to the water tower.

Play mode constructs the train from the embedded 19,498-triangle local Hugging Face mesh. Studio edit mode and clients without EditableMesh access show the old collision proxy. The review renders display the mesh. Keep the two Fusion data modules together. To regenerate from the original, place engine-test.glb at build/engine-original.glb and run scripts/fusion.py in Blender from the project root before building. For the review render alone, copy Fusion.glb to build/Fusion.glb and set SHOTS to Switchyard,TrackPlan.
