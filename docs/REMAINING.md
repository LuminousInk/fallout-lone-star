# Lone Star remaining work

**Monday December 14 to Thursday December 17, 2026 · Pacific time**

The roundhouse branch is public on GitHub. Keep the Roblox experience unpublished. The final cutoff is **Thursday at 1:36 a.m.** Times are targets. Move unfinished playability and save fixes ahead of optional polish. Keep the final qualification and recovery window.

**Terrain comes first.** The dated production windows below are the original plan. Campaign work remains on hold while the map takes priority.

## Current priority, December 14

Follow the [terrain plan](TERRAIN-PLAN.md) before further buildings. Fort Worth replaces Mineral Wells. The northeast is a terrain reservation and the existing damaged pump house remains accessible. Earlier references to expanding the resort no longer apply.

- [x] Match rail head, web and foot along the westbound, all yard tracks, switches, turntable and nine bays.
- [x] Extend native relief from Fort Phantom to the Trinity approach and check all routes.
- [ ] Reduce terrain generation cost before the next rollout. Check material blends from driver height. Budget for streaming on a real low-end device.
- [x] Shape the western mine and reserve the dry cut through Rust-Maw. Test mill access and the haul-road stream.
- [x] Connect Rust-Maw to Fort Phantom across the divide and check both the dry footpath and the haul road.
- [x] Shape the San Saba limestone bluff and dry channel. Check the mission footprint, all three ford centers and the outer yard road grades.
- [x] Keep the runway and hangar annex level, shape the western notch and test the dry drainage east of Webb.
- [x] Connect the two western terrain patches through the 1,792-stud gap and soften the apron edge. Preserve the wash.
- [x] Repeat startup timing in isolation and measure sampling, packing and terrain writes separately. Sampling took 7.30 of 15.63 seconds. Smaller corridor buckets and row pooling failed to improve total time.
- [x] First pass on native banks at ford 01, sand streaks on the Webb–San Saba road and twin tire tracks at wreck stops. Added 121 wash sections to regression checks.
- [x] Remove the leftover wedge beside the western wash, lighten the sediment stripe, break up tire tracks and blend the cattle pen entrance. The preview dropped from 58,797 to 57,251 objects.
- [x] Trial the supplied terrain handoff in the western district. Test both crater exits and compare the road, pasture, turnout and ford in [Studio](../Concepts/Roundhouse/Fieldbook.md).
- [x] Lift western shadow detail and carry sediment beds across steep terrain faces. Compare the crater, eastern cliff, road bend and turnout from the same cameras.
- [ ] Verify the new erosion breaks in the pale rock seam with matched Studio views when available. Reduce repetitive flat tops beyond the pilot. Reduce sampling and scene cost before extending the native footprint.
- [ ] Complete west, south, east and central terrain passes and walk both proposed city approaches.
- [ ] After terrain approval in QA, build a skeletal skyline and gutted industrial blocks. Leave every building broken open.

## District follow-up

- [x] Enlarge all seven faction grounds by 3–4 times their former bounding area, preserve door scale and keep the original flags.
- [x] Add Mineral Wells in the northeast, nine guarded interiors, daily salvage, route QA and a new survey.
- [ ] Test two real clients entering and reloading the same dungeon. Simulated competing claims passed.
- [ ] Recheck streaming after each terrain pass. Soften abrupt transitions from sand to limestone.

## Next terrain pass, in order

- [x] Rebuild the Fort Phantom bend as a native Roblox Terrain test. Start with the [Terrain Editor](https://create.roblox.com/docs/studio/terrain-editor) heightmap and material workflow. Compare [ShiroKSH terrain_generate](https://glama.ai/mcp/servers/ShiroKSH/skills/tools/terrain_generate), [Worldloop](https://worldloop.io/learn/roblox-terrain-generator), [Roblox Build coverage](https://www.theverge.com/games/1051753/roblox-build-ai-game-making-tool-us) and [Nilo MCP](https://mcp.nilo.io/mcp) for repeatable edits on a small private test area.
- [x] Give the pilot hills sloping approaches, dry channels, sand and exposed rock bands. Preserve the curve, turnouts and side trail.
- [x] Compare [three matched camera views](../Concepts/Roundhouse/Fieldbook.md), check grade and off-road samples, and repeat the Phantom streaming run with memory readings. The earlier Webb test recorded frame times only.
- [x] Lighten dark road shoulders and match the streaming underlay to county sand. Check the creek gravel color and the upper edge of the side road at distance. Record startup and terrain memory separately before extending the pilot.

The [local generator](../src/server/Phantom.luau) samples the current road and turnout coordinates directly. It writes heights and materials in 128-stud squares. ShiroKSH exposes terrain through a Studio plugin and Worldloop describes voxel and building placement. Roblox Build covers mobile creation. [Nilo's setup guide](https://help.nilo.io/en/articles/7622575-how-to-setup-nilo-mcp) describes work in a Nilo world. This was a documentation comparison. No external map service received the private place.

## County and character checklist

- [x] Check 26 district approaches and all 60 branch arrows against the curved roads, then run both vehicle classes in both directions.
- [x] Give the wash raised banks and recognizable crossings. Keep its center passable and clear of road traffic.
- [x] Give each outbound road a different side destination. Test access and room to turn at all eight.
- [x] Vary the smaller roadside lots by district and approach. Add outcrop deposits independently of floor tiles.
- [x] Break up open flats with scattered vegetation, gravel shoulders and distant ridge silhouettes. Check streaming on Webb.
- [ ] Inspect sediment seams and skyline transitions in motion. Soften the straight cliff edges and vary the level ground away from driving routes.
- [x] Restore equal chart scale on both axes and check district labels, road samples and pin positions in Studio.
- [ ] Check actual touch targets, moving vehicle pins and road sign readability on small screens.
- [ ] Add district outskirts to connect the mission, refinery and airfield to their surroundings. Check the horizon from high ground.
- [x] Replace road paint and asphalt on all 17 routes with broken cobblestone, drifting sand and loose stones. Recheck both vehicles and the wash.
- [x] Generate five Tripo character designs and backgrounds, then obtain actual GLBs using the HD v2.5 export route.
- [ ] Inspect the mesh backs, props and joints, then rig, animate and test each in private Studio.

The [production plan](BRAZOS-73H.md) gives the full design and numbers. The [progress log](../PROGRESS.md) records evidence. Check a box only after its listed behavior is verified. A check on one test does not mean every path works.

## Starting point · Monday 9 a.m.

- [x] Private alpha preserved. The latest pre-pause build is backed up on D and the private branch at `e43277a`.
- [x] In Studio, exercise settlement recovery, power failure and restoration, two and four players sharing a call, and three forecast payrolls.
- [x] Open the nine regions, six field records and seven pact channels. Check the possible alliance orders offline.
- [x] Run 96 accelerated campaign simulations. These test rules. A full 60-day cooperative playthrough is still outstanding.

## 1. Monday 9 a.m. to 11:36 a.m. · Settlement and economy

- [x] Make the payroll preview agree with the actual payer if the founder is absent, a member is undeployed or leadership changes. Test unaffordable guards and all three recipes.
- [x] Deliver the Wattz emergency contract. Check alliance, siege, price, shared purchase limit, immediate help, expiry and import. Reject simultaneous duplicate charges.
- [x] Play the opening through Ticket, a chosen name and flag, a dry yard, a roof, water, pilot power, settlers and trade. The [two-player test](../reports/roundhouse-calls-2.json) set the name and flag through the deployment action and kept the same difficulty through a spent start.
- [x] Repeat with the same difficulty from registration through trade on all three settings. Check the actual name and flag controls.
- [x] Exercise a single town through all five reactor states, governor retrieval, the two-pact gate, the day 45 gate, a breach and a retry.
- [x] Check first-person movement and construction together. Exercise rotation, snapping, free alignment, cargo towing, contested claims, repair, refund, destruction and reloading.
- [x] Verify the ten managed plots, worker priority, disconnected power, storage and production caps, settler losses and recovery. Compare the preview with actual dawn output.

[Workshop, contracts and reactor evidence](../Concepts/Roundhouse/Contract.md) · Day 1 used scripted travel and live interactions. The test advanced the first night, then jumped from day 2 to day 44 in the same save. The ledger and contracts used staged towns. The 27 spent starts passed offline. [Studio results](../Concepts/Roundhouse/Crews.md) cover all three settings with two and four players and the ten plot types across five working nights. The tests stage lost supplies and advance the night clock. Physical gamepad and phone checks remain in step 7.

- [x] Verify the [single-track bridge, six sidings and first-person wall runs](../Concepts/Roundhouse/FreightUpdate.md) in private Studio.

## 2. Monday 11:36 a.m. to 4:36 p.m. · Travel and recovery

- [x] Remove I-20 flyovers and broken spans. Verify ground crossing clearance.
- [x] Verify 16,384-stud county coverage and the nine district anchors in the serialized test place.
- [x] Verify the buggy and truck can follow eight approaches and seven outer links in both directions in accelerated Studio tests. Check the native terrain seams and local rail crossing separately.
- [ ] **First priority** Drive the new county in private Studio and refine the sparse outside districts. Keep the settlement scale and verify drive and walk times, road continuity, map, quests, return routes and streaming.
- [x] Verify four clients split between all eight claimed districts, respect travel cooldown and regroup at the yard in local Studio.
- [ ] Enter and return from each district in solo and split parties. Match the map, road phone, meeting point, claimed site, field paper and travel cooldown to the actual location.
- [ ] Check finite loot, quest ownership, bounty payments, dungeons, enemy strongholds and the Atlas recovery and upgrade path. Try leaving and resuming with partial progress.
- [x] Recheck the truck with a live passenger, dismount, driver disconnect, passenger handoff, replacement client and restoration of the parked truck on the expanded map.
- [ ] Drive both vehicles with a passenger. Verify fuel, cargo, dismount, parked construction exclusion, stalled recovery, passenger handoff and night return.
- [ ] Exercise a player death, rescue, late join, failed trip and an interrupted trip across export and import. Prevent duplicate loot or missing vehicles.

[58 solo checks](../reports/roundhouse-timetable.json) cover eight outbound trips on a staged claim list, six phone pins, immediate return denials and two timed journeys home. The other six returns, site interactions and split-party trips remain open.

## 3. Monday 4:36 p.m. to 10:36 p.m. · Role-playing and diplomacy

- [ ] Play all nine origins. Check the unique reply and one-time gift, then level stats and perks. Verify the effects of all seven attributes.
- [ ] Check each faction’s local quest and recruitment gate, ten-point sponsor, majority vote, disconnect, first allegiance, three rival pairs, the directional Syndicate rule and four-ally limit.
- [ ] Confirm all seven benefits in play, including patrol allegiance, medical aid, advance warning, commerce, repairs, vehicle support, fortification bonuses and contractor costs.
- [ ] Check companion recruitment and unique bonuses. Test Mara, June, Hollis and Inez separately. Confirm hiring, wages and dismissals for mercenaries.
- [ ] Reconcile agreement, refusal and radio lines with actual outcomes. Route new creative text to Claude in T3 for drafting and revision.

## 4. Monday 10:36 p.m. to Tuesday 3:36 a.m. · Squad command and siege director

- [ ] Replace the single shared order with independent squad selection, a target and cooldown per squad. Keep the party clock running in the tactical view.
- [ ] Implement Hold, Countercharge, Salvage and Overwatch. Test a blocked destination, return orders, finite pickups, two commanders and two simultaneous lanes.
- [ ] Use existing units for patrols, relief and mobile support. Verify deployment, recall, guard priorities and cleanup on a lost night.
- [ ] Verify escalating waves, three clans, the day 2 and day 15 unlocks, every fifth-night boss, surviving stragglers and blocked spawns.
- [ ] Check Bullhorn’s radio timing and all three threshold calls across large damage changes, a pause, a wipe and a reload. Give a breach priority over a simultaneous clear.

## 5. Tuesday 3:36 a.m. to 8:36 a.m. · Story and ending

- [ ] Play the day 49 to 51 transition. Keep the sealed objective private until the required defeat, full clear and deliberate read. Exercise late discovery, refusal, death and reconnect.
- [ ] Verify both outcomes for the beds and the travelers. Check resource effects, the motor pool, warnings, one-time rewards and dated journal entries.
- [ ] Check the three-way day 60 finale, independent approaches and competing leaders. Resolve every remaining opponent before awarding the win.
- [ ] Finish the decision tree with primary and secondary allies, locked rivals, quest choices and missed branches. Avoid disclosing unread secrets. Freeze it after victory and retest a reload.

## 6. Tuesday 8:36 a.m. to 9:36 p.m. · Extra gameplay time from the art pause

- [ ] Connect all milestones in one playable campaign. Run a continuous start-to-finish test with the clock mode and interventions recorded. A full unskipped campaign needs at least 11 hours 30 minutes. Record honestly if only accelerated runs finish.
- [ ] Compare a solo setup with split co-op roles. Check that travel, trade, engineering and commanding squads are each useful. Exercise leader loss while another player is away.
- [ ] Close missing quest links and remove soft locks. Check onboarding, objective priority, navigation, return routes, stranded allies, repeat purchases and late recruitment.
- [ ] Repeat the most fragile save transitions and measure server/client costs with the existing assets. Reserve these hours for bugs if the earlier milestones overrun.

## 7. Tuesday 9:36 p.m. to Wednesday 2:36 a.m. · Controls and feedback

- [ ] Check first-person camera feel, interactions, movement, action interruptions, input latency, downed and recovery states. Test continued input through blocked actions, menus, vehicle seats and respawns.
- [ ] Keep construction separate from the wrist interface. Check compact dialogue, controller focus, touch targets, safe areas, map, tactical commands and button prompts.
- [ ] Test sound priorities, overlapping calls, effect cleanup, volume and reduced motion. Distinguish Studio emulation from physical device testing.

## 8. Wednesday 2:36 a.m. to 8:36 a.m. · Balance and stress

- [ ] Run days 1–60 for all 12 combinations of party size and difficulty. Track losses, time, salvage, caps, utilities, population, support and final outcomes.
- [ ] Test heavy construction, mass damage, debris cleanup, simultaneous edits, broken power routes, crowded roads, long sessions and network recovery.
- [ ] Play an opening and a late siege at normal speed. Compare difficulty, accessibility and pacing. Fix unfair stalls and repeat affected scenarios.

## 9. Wednesday 8:36 a.m. to 3:36 p.m. · Co-op and persistence

- [ ] Run the final two- and four-client suites. Check late join, handoff, resync, missing updates, death, revive, raid resume, retry, travel and victory.
- [ ] Import older saves. Reject malformed saves, prevent stale overwrites, preserve the original owner, and test failed write acknowledgements and failed reads.
- [ ] Profile frame time, memory, replication and cleanup on available hardware. Record unsupported hardware and live-service gaps. Fix the highest-impact regressions first.

## 10. Wednesday 3:36 p.m. to Thursday 12:36 a.m. · Freeze and recovery

- [ ] Freeze new features. Rebuild the private place from committed source. Run compilation, lint, manuscript checks, serialized source checks and the full logic suite.
- [ ] Start fresh and restore an older campaign from the candidate. Repeat the worst failure case, the final siege and decision history.
- [ ] Verify the private branch, source bundle and place hashes. Reopen a recovered copy only in the authorized QA workflow. Keep the original alpha intact.

## 11. Thursday 12:36 a.m. to 1:36 a.m. · Delivery

- [ ] Prepare the latest passing place, controls, co-op startup and save recovery notes. Provide evidence for completed work and rank every unresolved issue.
- [ ] Remove temporary QA fixtures from the deliverable. Check temporary cloud workers, costs and backup locations. Do not publish.
- [ ] At the final scheduled check, report the tested build, what remains, and stop the automation by 1:36 a.m.

## Every handoff

Keep one editor in the working tree. Request one independent read-only Claude review per clock hour and log which suggestions were accepted. Test the change, record limitations, commit, verify the D backup and push the private branch. If a provider is unavailable, keep working on the independent items.
