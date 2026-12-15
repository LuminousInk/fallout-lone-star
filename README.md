# Fallout Lone Star · Roundhouse

[Field gallery](Concepts/Roundhouse/Fieldbook.md) · [Full county map](Concepts/Roundhouse/County.png) · [Five new characters](Concepts/Roundhouse/CastReview/Travelers.md) · [Original four Tripo previews](Concepts/Roundhouse/CastReview/README.md) · [Road test results](reports/roundhouse-county.json)

[![Brazos Scorch road survey with nine districts, the I-20 links and roadside stops](Concepts/Roundhouse/County.png)](Concepts/Roundhouse/County.png)

The survey comes from the playable road coordinates. Ridge footprints are approximate. The Tripo gallery contains model previews only. The playable cast still uses the earlier assets.

On the in-game chart, choose a numbered pin or its matching district picture in the margin. One grid square measures 2,300 studs in either direction. The lower-left yard detail magnifies the tracks ten times and shows your position while you are inside its bounds.

The pale winding line marks the dry wash. Pick it up west of the yard where the Webb road crosses the gravel. Follow it northwest toward Mission San Saba or southeast toward the salt flats west of Devil’s Sinkhole. The orange lines are narrow links from I-20 to Perdido and the Sinkhole. Look for broken cobbles in the sand and white-tipped posts on tight bends.

The numbered flood gauges match the map. **01** marks the limestone blocks on the San Saba bypass. **02** is the wreck at the Webb road crossing. **03** marks the fallen tanks near the Sinkhole. Gaps in the banks give you room to leave the channel.

Hollow diamonds mark eight side trails. Follow the exposed stones for 375–470 studs to find the old bell court, returns dock, downed transport, tar pits, receiver array, salt pans, drive-in or ore tipple. These are places to explore. They grant no claims or supplies.

The last turnouts before each district give you a visual bearing. Look for the limestone arcade near San Saba, stacked freight near Wattz, the striped windsock near Webb and fallen pumpjacks near Perdido. Repeater masts lead to Fort Phantom, brine beds to the Sinkhole, a starting grid to the Loop and dark tailings to Rust-Maw.

The [route controls](src/shared/Highways.luau) drive the road surfaces, the in-game chart and the [printable survey](Concepts/Roundhouse/County.svg). Run `.tools/luau.exe tests/county.luau` after editing a bend. It checks pavement seams, turn radius, unintended crossings and space around terrain and roadside lots. In the private QA place, run `./scripts/county-qa.ps1` during Play to test both vehicles in both directions.

The GitHub repository is public. The Roblox co-op prototype stays unpublished and supports one to four players. The [73-hour production plan](docs/BRAZOS-73H.md) tracks the transition from the Big Spring prototype to the Brazos Scorch. See [progress](PROGRESS.md) for tested changes. The original alpha remains on main.

[Ordered checklist for the remaining run](docs/REMAINING.md) · [Plot crews and registration](Concepts/Roundhouse/Crews.md) · [Workshop and Wattz tests](Concepts/Roundhouse/Contract.md) · [Overnight screenshots](Concepts/Roundhouse/Overnight.md) · [No. 6 before and after](Concepts/Roundhouse/Pilot.md) · [Daily calls and payroll](Concepts/Roundhouse/Exchange.md)

[World, story, dialogue and mechanics](docs/Lone-Star-World-Book.md) · [First-person gallery](Concepts/Roundhouse/FieldKit.md) · [Characters and pacts](Concepts/Roundhouse/Cast.md) · [Nine-region map and gallery](Concepts/Roundhouse/Brazos.md) · [Winona and the Atlas frame](Concepts/Roundhouse/Sinkhole.md) · [Rail yard and workshop](Concepts/Roundhouse/FreightUpdate.md) · [Restoring No. 6](Concepts/Roundhouse/No6.md) · [Losses and retries](Concepts/Roundhouse/Recovery.md) · [Seven pact stations and radar](Concepts/Roundhouse/Stations.md) · [Driving](Concepts/Roundhouse/Motor.md) · [Staffed plots](Concepts/Roundhouse/Plots.md) · [Bullhorn and the Ironhides](Concepts/Roundhouse/ironhides.png) · [Development plan](docs/ROUNDHOUSE.md)

The [December 14 world bible](docs/Lone-Star-World-Book.md) now includes the human Sisters of the Dusk Bell, the ghoul-run Sinkhole Syndicate and the new center dock. The [smaller dialogue window](Concepts/Roundhouse/ticketCompact.jpg) is in the build. The [concrete shed, switch tracks and first-person workshop](Concepts/Roundhouse/FreightUpdate.md) are in the playable place. The map, field papers and seven faction contacts now use the Brazos names. On a signed channel press **Track Station** to find its radio on the apron. Use **E** at the cabinet. The Rangers add a dusk forecast on the HUD and map. Leader art, mounted support and some specialist benefits are still in development. Earlier galleries show historical builds.

## Play

Open **FalloutLoneStar-Roundhouse.rbxl** in Roblox Studio and press Play. Use the local server with two to four clients for a party. This project has no public game listing. Screenshots were taken in Studio, including staged views of the characters and yard.

1. Press Enter and choose a background. The first player names the settlement, designs the flag and sets difficulty. Guests sign on individually.
2. Hold E by the brass conductor near the bridge. Collect the cases by the tracks. Walk home to unload scrap. If you run out, open V → Pack → Track Call Job. Ring the marked phone and collect 26 scrap at the yellow pay box. Open Ledger shows pay and production. Patch the shed for 12 scrap and place a well for 14 at either highlighted spot beside the turntable. Do these in either order. Together they give you three bunks and 4 MW. Keep the well working through the night. At dawn, look inside the boxcars on the outer tracks and visit the new trader west of the bridge.
3. Find the governor at Poseidon Oil’s Perdido Refinery to the southeast. Cross the turntable bridge to the center bay. Stand at the socket on your right as you face [No. 6](Concepts/Roundhouse/No6.md). Hold E to install it. This brings base power to 12 MW. The engine stays put.
4. Secure districts, build housing and production, recruit help and vote on up to four pacts. Survive all 60 sieges. The log shows the crew's decisions and a short ending.

**Use M to pick a district.** Track a destination on foot or travel to a claimed flag during daylight or dusk. At Devil’s Sinkhole, go down the central ramp and salvage the Atlas frame to secure the area. I-20 has its own flag under the low deck. Secure it before asking Cutter Rawls for an alliance. The Loop stays open in older saves where the crew already sponsored the riders. Claiming Rust-Maw adds 60 shared scrap once. The six regional papers are shared with the whole party and filed under **N**.

**Press B for the first-person workshop.** Stay on foot, move with WASD and aim at the ground. Q and E cycle groups. The number keys 1–5 jump to a group. Scroll or use the arrow keys to change the selected piece. R rotates the preview and left click places it. Press B again to put the workshop away.

**Build a wall in one pass.** Select a barricade or reinforced wall, press **F** to pin the first section, aim to extend up to eight sections and use **R** to pivot. Click once to build. A blocked section prevents the entire charge. Press **F** again to unpin. D-pad up and the touch pin button serve the same role.

On a gamepad, press **D-pad up** for the workshop. The bumpers change groups, D-pad left and right cycle pieces, X rotates, the right trigger places and B exits. On touchscreens use **Build**, then tap the group and adjacent names. Touch controls are pending a device test.

For freight, press **5** in the workshop, check the coordinates to select a container, then aim where it should go. Towing costs no scrap. The starting work area for freight extends to 55 studs. The building radius overtakes it once the governor is installed. The turntable has eight ramps for anyone who slips into the water.

**Check the map before leaving.** A claimed stop opens once the travel timer runs out. Allow 15 seconds between trips, or 7.5 seconds with the Asphalt Comanches. The map stays open when the route is blocked.

**Set a crew to work.** In **T → Yard → Plot Crews**, compare the current shift to the dawn result. Prioritize one assigned home, water site or farm to give it first claim on a spare worker after regular jobs. The priority stays with the lot until cleared, released, destroyed or fully upgraded.

Open **Yard** with **T** and scroll to a home, water supply, greenhouse or shop. Choose **Assign worker**. One settler brings the building to tier 2 in two working dawns, then tier 3 in three more. A shop uses its regular operator. Other projects use idle residents. Keep the building online and at least half repaired. You can queue work before anyone arrives, release the worker without losing progress, or pay scrap to finish the current tier immediately.

**Line up defenses.** Place a wall, gate or container close to the end of another piece to join them. Use **R** to turn a corner. Hold **Shift** to position a piece freely. Press **Y** on the controller or tap the **Snap** control on a touchscreen to toggle alignment. Leave room around people, enemies and vehicles when placing or towing.

From day 3, secure the district and meet the leader with the matching attribute at 10. One player can sponsor the entire crew. A pact requires more than half of the deployed players. A split ballot stays open for a change of vote. Your first pact becomes primary. Check the rival shown before each vote. The decision log and ending include every pact.

**Watch the payroll in Pack → Open Ledger.** A guard costs 12 caps each dawn. The deployed leader pays. If the leader is still registering, the deployed member with the lowest user ID pays until the leader joins. The ledger shows your own share. The crew loses guards it cannot afford.

**With a Wattz pact**, open **J → Crew** during a siege. The first member to buy emergency help pays 90 personal caps for two robots at the feeder. They serve through the current attempt. They take no crew slots or wages. A saved siege keeps them on duty.

With two pacts and a staffed, powered equipment forge, the leader can open Yard at home and spend 60 scrap on the Alloy Core. On day 45 or later the next upgrade costs 90 scrap. The build radius grows from 25 to 45, 70, 95 and finally 120. The entire building has to fit inside the ring.

**Power.** No. 6 serves buildings within 44 m of the turntable center. Press B to place a 5-scrap relay pole. A pole in range extends service by 36 m. Its two upgrades extend that to 44 and 52 m. Follow the colored lines before placing a workshop. The workshop estimates both the current and night loads. Solar panels stop at night and battery banks come on. Yard shows which buildings need power, a connection or a worker.

A broken or disabled relay can strand a whole branch. Build a second route or replace the pole to reconnect it. The manual well still works during an outage. Towns from earlier versions keep their buildings and may need new relays for distant workshops.

Daylight lasts seven minutes and dusk lasts 90 seconds. Unanimous readiness skips either phase. Siege arrivals span three minutes. The crew has to clear the last hostile before dawn.

Tab opens the wrist device. M shows the map, T the yard, J the crew, P the seven radio channels, N recovered documents and K character progression. G votes to advance during preparation. L opens the guide and Studio save controls. Q backs out of the wrist device. X toggles equipment inspection. You can keep walking while inspecting. Switching equipment, aiming or sprinting returns it to the ready position.

**After a breach** the same day starts over. Watch the attempt number beside the day. You get 720 core health and keep 70% of shared scrap, rounded down, with a minimum of 35. Bring scrap to the feeder cabinet beside the bridge to repair it. A loss leaves the field cases, truck and construction progress where they were. Only a successful dawn advances staff work and calls home unattended vehicles.

**Vehicles and reconnects** — Restore a buggy or truck for 16 scrap. A second player can board as a passenger. If the driver leaves, the vehicle stops and the passenger takes the wheel. F gets you out. Select a vehicle on the map with M to track it. The truck takes up to 100 scrap from riders and unloads within 60 studs of the yard center. Saving keeps the vehicle’s position, direction, fuel, condition and cargo. An unoccupied vehicle returns to its bay at dawn and unloads any remaining cargo.

A returning guest in the same server keeps their character and remaining health. Disconnecting while down costs the same 40% of carried scrap as returning to the yard after the timer expires. A fresh server still waits for Resume.

**Saving** — In Studio, export a code from Guide and keep it before stopping play. Restore from that same panel after signing on. Roundhouse codes begin with FLS2. New mid-raid codes keep the remaining enemies and original party scaling. Older mid-raid codes return to dusk on that day because they lack a record of the remaining wave. The alpha uses a separate format. Published sessions have a separate datastore which has not yet been tested against a live Roblox backend.

## Local build

With Node.js on PATH, run `./scripts/setup.ps1` in a fresh checkout to prepare the project tools, then `./scripts/release.ps1`. The release command compiles Luau, checks the county, terrain samples and packed voxel rows, runs the rules and randomized tests, uses Rojo to build a place and uses Lune to add the edit preview. The server regenerates that world at play time. Binary place files stay local. [Progress and test limits](PROGRESS.md) are tracked with the source.

For a first-person control test, open the private disposable `LoneStarQA.rbxl` in Studio Edit mode. From the project root, run `node scripts/sync.cjs` and then `node scripts/input-probe.cjs`. The test stages five slots in a temporary Studio session, sends keyboard and mouse input, checks the camera, moving models, loaded sounds and expiring effects, then stops play. It writes [the samples](reports/roundhouse-input.json) only after the checks pass.

For the multiplayer checks, sync the same private QA copy once and leave it in Edit mode. Run `./scripts/party-qa.ps1 -Count 2` for the standard suite. Add `-Opening` for the day-one journey to Perdido. Use `-Convoy` for a separate driving, late join and restore test. Use `-Haul` for the night delivery, `-Berths` for the first settlers, `-Grid` for power loss and `-Reactor` for a breach and the late upgrades. These last four tests accelerate the clock. Add `-Calls` with `-Difficulty 1`, `2` or `3` for the spent opening, `-Shifts` for five plot dawns, `-Growth` for an interrupted circuit and `-Ledger` for three payrolls. Use `-Contract` for a waiting founder and a contested hire, `-Rebuild` for the original well through the staged day 45 upgrade, and `-Yard` for simultaneous edits and a breach in the wall. Repeat with `-Count 4`. The opening uses real travel and interaction prompts, scripted movement and game actions. It has no inventory grants or clock skips. The suites remove their Studio probes on completion.

Run `-Breach` to reproduce a loss from both sides of the emergency save, retry the same day and test a failed night 50. Run `-Seal` to walk the west bay route in the following morning, then load the older save and return. Both support two or four clients. They use staged starting saves. Only `-Breach` advances the clock to end the replayed wave.

Run `-Stations` for the two sets of installations, the crew ballot, a walk to the dish, a first arrival against the forecast and a return to day one. Run `-Relief` for the night repairs, wall care and dawn kits. Both use staged campaigns and accelerated phase changes.

Add `-Atlas` for the two- or four-player recovery, shared upgrades, travel and Syndicate vote. Add `-Regions` to play the Loop and Rust-Maw claims with a staged seven-site save. Run the two four-client walking surveys separately with `-Count 4 -Survey` and `-Count 4 -Outer`. These start with all districts claimed so walkers can check the routes and paper prompts without combat.

The [late campaign recovery check](scripts/recovery.luau) runs in the Studio client command bar at the sign-on screen of a fresh solo QA session. It replaces that session with seven staged saves and returns JSON for comparison with the [recorded result](reports/roundhouse-recovery.json).
