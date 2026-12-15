# Lone Star | Field Guide

[Current Studio location gallery](docs/locations/README.md)

Open Field-Guide.rbxl and press Play. The latest Boneyard pass adds deadfall and scrub around six freight barricades. See the [build steps](README.md#build-locally) to reproduce it. The terrain survey below is a separate offline reference.

## Brazos Scorch | Terrain survey

Open Freight-Atlas.html locally to pan and zoom across all 16,384 by 16,384 studs. Toggle rail, biome colors, site anchors and planned roads separately. The cursor estimates bed elevation from an 8-stud grid. Rust-Maw is a reserved site. The geographic labels are working names.

In Studio open Ordo-Terrain.rbxl and press Play. The inspection camera starts above the southern ravine. Use WASD to pan, Q and E for height, and 1 through 9 to jump between save anchors. Tiles build outward from the camera during Play. This file has no buildings or road surfacing. The separate gameplay build streams terrain near players.

To reproduce the maps, create the build directory if missing and run `lune run scripts/world-scan`, then `py scripts/terrain-atlas.py` with NumPy and Pillow installed. Outputs land one level above this directory. The unlabelled relief is for viewing. Freight-Height.png stores unsigned 16-bit samples, with bed height in studs equal to (sample minus 32768) divided by 64. Pixels are four studs apart, starting at X -8190 and Z -8190. North is negative Z. Build the inspection place with `rojo build terrain.project.json -o ../Ordo-Terrain.rbxl`.

## Freight branches

Follow the double main east from Strawn. At X 880 take the north branch to the Wattz dispatch warehouses or stay on the main until X 2944 for the south branch to the Perdido process works. Both branches have fixed stops. These tracks guide exploration on foot. There is no new train-driving system. The region anchors have moved in the world bible but the save order stays fixed.

After changing the main line, spurs, site coordinates or height sampler, run `lune run scripts/boneyard` to regenerate the yard and tracks. Build with `rojo build fresh.project.json -o build/raw.rbxl` then `lune run scripts/yard-place build/raw.rbxl ../Field-Guide.rbxl`. Run `lune run tests/freight ../Field-Guide.rbxl` to verify the connections.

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

Open Field-Guide.rbxl in Studio and press Play. East-Road.png shows the route from the Boneyard through both turns to the governor crate. The Freight atlas predates the San Saba trench pass. The save order and governor position relative to Perdido are unchanged.

- Perdido has a guarded plant below the Poseidon accumulator. The shutdown panel at X 3970, Z 774 turns off both sentries for the current crew. The east highway runs outside their court.
- San Saba has a cloister, two drawbridges and a winding 26-stud-wide earthen trench. The trench follows the convent perimeter independently of pad and road masks.
- Wattz has three factory outlet departments beside the north spur and two collapsed assembly halls.
- I-20 has a signed Red Rocket garage and a looping asphalt deck. Approach the old eastbound ramp from the west at Z 1512.
- Webb runway 09/27 extends west to the foothills. The two broken airframes are at X -6200, Z 1937 and X -6530, Z 2135.

Studio views were captured during the build. The factory outlet and station closeups show the first lighting pass. The amber views show the second pass, before final changes to the refinery pipework and buggy suspension. Far terrain can still end abruptly on elevated approaches while chunks load.

## Gameplay review

Open Field-Guide.rbxl in Roblox Studio and press Play. The server builds the terrain around the active districts and the roadside stop at runtime. The editor opens above the untextured Boneyard. Press Play for the terrain, vehicles, interactive props and waves. The nine legacy district keys stay in order. Strawn and the seven faction sites have architecture. Rust-Maw is still planned. The older map and Tripo source files are separate.

Collect scrap at the cargo crates. Visit the black robot to spend three scrap on a fence. The nearby defense console starts a wave. Walk up to mutants and hold the Repel prompt before they reach camp. The rail dispatch prompt near spawn takes you between Strawn and Perdido. Sit in a pickup or the buggy via the Drive prompt, steer with WASD and jump to leave. Three other seats are available in each.

The host can copy a STR1 camp code from the first mailbox and paste it into Restore camp at the second mailbox between waves. Codes store scrap, completed waves, fences and camp health. Keep a copy before leaving. They are editable private game codes. This slice does not read or write FLS2 profiles, vehicle positions or personal inventory.

Build from this directory with Rojo using `rojo build fresh.project.json -o raw.rbxl`. Run `lune run scripts/yard-place.luau raw.rbxl Shaft-92.rbxl` for the review camera. The sanitized model bank is included. Do not put raw Toolbox downloads under a mapped Rojo path. See [asset credits](docs/DEPOT-SOURCES.md). The archived importer requires the original Creator Store responses and downloads in the local build directory and is unnecessary for playing or rebuilding.

For offline checks run `lune run tests/store-slice.luau Shaft-92.rbxl`, `lune run tests/ground-fit.luau Shaft-92.rbxl`, `lune run tests/road-profile.luau` and `lune run tests/fresh.luau`. The scripted Studio smoke test is scripts/depot-qa.luau. The test checks startup and a scripted market arrival. Asset rendering, driving, live combat and performance require playtesting.

## Boneyard layout review

North is negative Z. Nine bays fan around the turntable. The 110-stud stalls are five times the nominal depth of the previous 22-stud shed. The central stall holds No. 6 with its nose on the bridge. Bays 2 and 7 each hold a boxcar and a flatbed. The separate, welded western shed holds West Tek tanker 17. Its doors have no interactive prompt. The machine shop farther west has a reinforced roof, two lift positions and three empty rack frames.

The model photograph supplies proportions, not surveyed dimensions. The rail yard, locomotive and freight collision proxies and defenses are purpose-built greybox solids. The Creator Store kit supplies runtime vehicles, the smaller shed, props and actors. The turntable, train and maintenance equipment are static for layout review. Attackers follow three fixed routes and use a placeholder mutant mesh. Fences contribute to camp defense through damage reduction.

The Blender review pictures use the baked yard geometry and an offline terrain sample. They omit runtime props and characters. Inside.png hides roof elements only for inspection. To regenerate the yard run `lune run scripts/boneyard.luau` before the Rojo build. Run `lune run tests/boneyard.luau Shaft-92.rbxl` to check the serialized place. To regenerate the review data make a build directory, then run `lune run scripts/yard-export.luau`. The Blender script accepts SHOTS=Boneyard,No6,Inside and CUT=1 for cutaways. Run Inside separately with CUT=1.

## Junction revision

Press M or tap Map. Select a gold stop to see compass direction and straight-line distance. Tap the distance to clear it. Grey labels mark proposed districts. The numbered [county plan](docs/COUNTY-PLAN.md) follows the legacy save order.

At [Dead Letter Exchange](docs/ROADSIDE.md), one player can search the mail van and another can use the recovered key at the crate. The crew shares six scrap and the stop restocks after 75 seconds. Take the east or south road from Strawn toward I-20 and continue toward Perdido. Rail dispatch skips this stop.

The car visuals use six [Kenney freight models](docs/FREIGHT.md) and four paint variations. Play mode builds local reusable meshes. The editor and clients with insufficient mesh access or memory retain the simple collision models. Run py scripts/pack-wagons.py before regenerating the Blender review pictures, then use SHOTS=Freight,Junction. Runtime scenery and characters are omitted in these renders.

## Last Exit

Select I-20 on the map for a bearing to the trading post. Follow the road from Strawn to the fractured overpass. Its west ramp is walkable. Look for the taxi under the east deck. Salvage its relay, light the sign for two shared scrap and trade with the robot for camp repairs. Four scrap restores up to 18 hull. The shop unlock is session-local. See [market notes](docs/MARKET.md).

## Pilot Light

Press M and select Track to find the governor. Follow seven new signs along the driving route or take rail dispatch to Perdido. Recover the governor by the cracking tower and fit it at the turntable control. Any teammate can finish the installation. The map follows the shared objective. Power and market unlocks last for the server session. [Mission details](docs/GOVERNOR.md).

Two Roblox Studio clients completed the scripted handoff on the Pilot Light build. The first player recovered the governor, the second installed it, the team gained eight scrap, and the first player then arrived at Last Exit Market. These tests move characters to each location, so actual driving and visual inspection are still needed. The four-player startup result in docs/LAST-EXIT-QA.md covers the earlier build.

For the Blender previews, use Lune to run scripts/site-export followed by scripts/yard-export powered. Run scripts/yard-render.py from the project root in Blender with SITE and SHOTS both set to CrackingUnit or Flyover. For the powered yard set SHOTS to Online and leave SITE unset. The pictures use sampled terrain and geometry with illustrative lighting. They omit runtime kit props.

## Road Trip

Studio QA drive02 took two seated players from Strawn via I-20 to Perdido in 116 seconds with scripted steering. Final HUD changes came afterward.

The four-seat buggy starts beside the south gate at X -22, Z 110 facing the rail crossing. The pickup remains at the west garage. M opens the survey. Select a gold destination or the shared governor objective. In a vehicle, driver and passengers see the next steering direction relative to the vehicle. Reopen the survey to see the road highlighted in cyan. Distance is straight-line distance to the destination. Walkers still get compass bearings. If the chassis meets a slope or obstacle, reverse and choose a new line.

The printable Drive-Guide.png comes from scripts/drive-guide.py using the actual terrain, roads and stops. The optional scripts/drive-qa.luau runs on a disposable Studio copy. It seats a passenger and a driver, replaces keyboard input only in the test session, and sends throttle and steering through the normal CabInput remote. No position changes are scripted once the crew has boarded.

## Seven Sites

Work on world terrain and buildings only until Diego changes direction. The seven site modules are SanSaba, Wattz, Webb, Ordo, Phantom, Sinkhole and Comanches. On first approach within 825 studs east-west and 780 north-south the existing terrain writer finishes the footprint before placing the landmark. A site stays on the server and streams to clients. The map offers bearings to all seven. Road turn instructions still cover the original corridor only. Faction objectives are future work.

Six more meshes from the local Roblox Creator Store nature pack add gravel, scree, boulder clusters, dead birch, branches and talus. Seven new fault scarps use the smooth terrain generator. Neither rail nor bridge curb changes material when the locomotive powers up.

For architecture previews run lune run scripts/site-export then run scripts/yard-render.py in Blender with SITE and SHOTS set to the same module name. These are geometry reviews with illustrative lighting. They omit Studio-only stock meshes, painted signs and terrain scatter. Run scripts/district-qa.luau on a disposable Studio copy to check server placement on two scripted visits.

## County Yards

Read [the terrain handoff](docs/WASTELAND.md) before continuing. Seven independent Blocks layouts feed DistrictPlan and DistrictKit. Plan paths paint gravel without moving the road or building foundations. The seven sites have 195 additional structural footprints including ruined buildings, towers and open shelters. Run lune run tests/district-size for the spans, convex hull areas, roof rectangles and nearest highway centerline. The hull includes open courtyards. Keep the full built envelope larger than the Boneyard. Rust-Maw is outside this assignment.

Use scripts/district-qa.luau on a disposable local Studio copy for server placement. This is a scripted survey. It does not confirm all mesh downloads, traversal or final appearance. Previews from scripts/site-export and scripts/yard-render.py omit runtime meshes, crew and clutter. The latest images use SUFFIX=-Yards. The local shell kit remains provisional. The eight modular GLBs, custom PBR maps, animated cloth and Studio eye-level art review are outstanding. WindShake tags alone do not animate a mesh.

The County Yards Studio survey on December 15 used two simulated players and visited each location twice. It found 6,474 parts and 704 premade placements across the seven district models. The QA script moves players between sites. It does not prove the return drive or real-world frame rates.

## Street review

Two isolated Studio camera runs covered all seven sites, followed by repeat views at I-20, Webb and the Sinkhole. scripts/street-qa.luau runs a single local test client with a temporary scripted camera. It does not alter the shipped camera. Player-height shots verify composition only. Finish a walking test for slopes, deck edges, entrances and elevated galleries.

The pool fills only empty cells in the deep karst throat. The boardwalk has painted edges. Talus and small clusters break up the bank. A broken ridge behind the plant reduces the visible gap between generated terrain islands from the western approach. High views may still show gaps beyond local generation. The first QA jump to Perdido briefly showed unloaded ground. The review camera now requests streaming at its destination. Keep dispatch's existing destination streaming request.

The I-20 forecourt has asphalt traces, a queue of salvaged vehicles and scrub. The price sign has been moved in front of its mast. Webb has staged freight and the hangar number now reads correctly from the apron. The hangar gable infill and last road clearance adjustment were made after the pictures.

## Next environment work

1. Prioritize believable lighting, rock surfaces and weathered building materials. Review the visible far terrain boundaries from elevated viewpoints. The client uses gust-dependent distance fog and removes Atmosphere during play. Review the glare on westbound approaches and check high viewpoints again.
2. Find new free exterior props or modular kits from the Creator Store and Toolbox for the refinery and loading bays. Replace bright blue freight and intact showroom vehicles with grounded, weathered alternatives where possible. Preserve static geometry only.
3. Walk the motel gallery ramps, hangar, dock and Shaft 92 bridge on live clients. Inspect underfoot ground loading and edge support. Keep terrain independent of roads and buildings. Preserve the nine district keys.

## Studio checks

The two-player test cleared the final 310 studs into Perdido, turned and returned in 17 seconds after moving the loose cargo and sampling both sides of the vehicle. Set the workspace attribute RefineryTurnOnly to true in an isolated Studio test copy for this short route. DriveEastReturn runs the whole route. The five-district camera tour completed twice. This verifies loading, not traversal.

## Deferred gameplay work

1. Retest the entire east gate round trip using the new refinery coordinates with two players. Confirm sentry shutdown for both players. Test the I-20 loop in the longer pickup with manual steering. Check the route highlight and obstacle cue manually in Studio.
2. Test later waves, barricades and recovery with a moving party. Dress the bare approach fields and shipping containers without blocking the three lanes.
3. Keep the session unlocks separate from existing STR1 codes until versioned. Preserve the nine district keys.

## TODO

- [ ] Walk the full route network and check the dry Trinity crossing, rim exits, ravine approaches and loaded terrain edges before adding more structures.

- [ ] Verify map input, waypoint readability, wagon streaming and shared key handoff in Studio.
- [ ] Add route guidance at the I-20 junction and the next co-op objective at Perdido. Keep remaining districts on the survey until the crew loop is playable.


- [ ] Get Diego’s layout approval before adding finished textures or detailed trim.
- [ ] Playtest the three field approaches with 2 and 4 players. Check garage clearance, streaming and frame times.
- [ ] After layout approval, build the vehicle modification and power armor rack interactions.
- [ ] Later, let the player choose their character and class, the group they lead and the kind of settlement they establish. Starting groups include raiders, settlers, a religious group, a trading company and soldiers.
- [ ] Near the end of production, create the story introduction cutscene after the opening choices and story are locked.

## Mainline revision

Two east-west main tracks run 16,384 studs at 21-stud spacing. A passing siding branches to the north. The new repair spur runs up the west side of the garage and the ore spur angles northeast. The roundhouse roof and entrance headers are six studs higher. The yard backs directly onto the hill. Climb the south face of the crane and cross its jib to the water tower.

Play mode constructs the train from the embedded 19,498-triangle local Hugging Face mesh. Studio edit mode and clients without EditableMesh access show the old collision proxy. The review renders display the mesh. Keep the two Fusion data modules together. To regenerate from the original, place engine-test.glb at build/engine-original.glb and run scripts/fusion.py in Blender from the project root before building. For the review render alone, copy Fusion.glb to build/Fusion.glb and set SHOTS to Switchyard,TrackPlan.
