# Fallout Lone Star • The Brazos Scorch

**Private Roblox build for Diego and friends · 1–4 players · December 14–17, 2026 · Pacific time**

The build window opens Monday at 12:36 a.m. and closes Thursday at 1:36 a.m. The December 14 world bible governs the setting, economy, faction roster and campaign. This is the production plan. [Progress and evidence](../PROGRESS.md) records what actually shipped. The older Big Spring brief is historical.

## What a finished run should feel like

The first visit establishes the stakes before anyone opens a menu. The roof leaks over a dead locomotive. The turntable pit catches rain. The houses are empty railcars. One player can wake Ticket, name the town and hang its flag while another hunts down enough scrap for the roof and a working well. At dusk the player should be able to point to the work they did. The first dawn should put people in the bunks they made.

By the middle of a campaign players should recognize their own yard from across the basin. A clinic or an occupied bunk car records what happened to the recovered beds. A guard post identifies a faction pact. A working distribution grid changes which routes are safe to abandon. The crew can win by investing in industry, diplomacy, mobility or fortification. The day 60 record shows who signed, who walked away, who was helped and which opportunities the crew never took.

## Delivery order

Protect the current private alpha and the last good roundhouse checkpoint at 67e412e6a867. Changes go through a local QA place. Each stage hands a playable build to the next. Work is scheduled twice an hour, with one independent T3 Claude review per clock hour. Those are opportunities to run, subject to desktop availability. A delayed start moves unfinished essentials forward ahead of optional art. At each handoff record the tested commit, the first unchecked item and any broken dependency. Do not mark a stage complete on the strength of a screenshot or a data table.

| Hours | Pacific window | Deliverable | Exit test |
|---|---|---|---|
| 0–2 | Mon 00:36–02:36 | Freeze baseline, inventory tools, confirm private backup, build lighting pipeline, reconcile world bible, fix campaign clock | Old save codes load, five meshes survive validation, all cloud jobs accounted for |
| 2–6 | Mon 02:36–06:36 | First-person response, sound lifetime, pooled effects, input and inspect, boss call timing, opening co-op route | Swap all five slots in motion, hold input, interrupt actions, die and rejoin, compare two and four clients |
| 6–11 | Mon 06:36–11:36 | No. 6, roof, well, expanding construction, power and staffing, first band | Start cold, reach each tier in order, disrupt power, repair, breach, retry, load old town |
| 11–16 | Mon 11:36–16:36 | Nine regions, travel and vehicle paths, document ownership, encounter and recovery loops | Reach and leave each zone on foot, save a party claim, verify map and destination match |
| 16–22 | Mon 16:36–22:36 | Seven alliances, frontier quests, four roles, specialist and mercenary economics | Exhaust legal pact orders and conflict cases, test majority after disconnect, observe each real benefit |
| 22–27 | Mon 22:36–Tue 03:36 | Holotable, independent squads, three clans and day 60 encounter | Distinguish all four commands on two squads, hold two lanes and survive interrupted orders |
| 27–32 | Tue 03:36–08:36 | Story state, Ticket callbacks, six field papers, dilemmas and final decision ledger | Play days 49–51, read and skip branches, verify no early marker or leaked text, replay both endings |
| 32–39 | Tue 08:36–15:36 | Environment pass from hub outward, district landmarks, road silhouettes, atmosphere and lighting | Compare fixed cameras at three times of day, walk routes, check low-quality silhouettes and cover |
| 39–45 | Tue 15:36–21:36 | Cast, original leader looks, body and gear variation, gait, gestures, vehicle and machine animation | Close-ups, turnarounds and movement clips on uneven ground. Check silhouettes against the supplied reference |
| 45–50 | Tue 21:36–Wed 02:36 | Wrist UI, map, placement, squad shortcuts, impact and audio mix, accessibility | Finish the opening and a siege without debug tools. Check mouse, pad and touch layouts |
| 50–56 | Wed 02:36–08:36 | Balance, income and difficulty sweeps, destructive stress, obstacle recovery | All party sizes and difficulties complete accelerated days 1–60, plus real-time opening and late siege |
| 56–63 | Wed 08:36–15:36 | Four-client regression, save migration, device budgets, patch priority defects | No state divergence on import, host handoff, missed delta, death, breach or victory. Record costs and frame times |
| 63–68 | Wed 15:36–20:36 | Feature freeze, final optimized art, build candidate, capture the actual place | Rebuild from source, compare images with baseline, inspect logs, retest worst scene and cold-start fallback |
| 68–72 | Wed 20:36–Thu 00:36 | Final release qualification and recovery drill | Load a previous campaign and fresh one. Exercise finale. Reopen a backup. Verify branch and D-drive hashes |
| 72–73 | Thu 00:36–01:36 | Closeout, instructions, evidence, omissions, cloud audit and stop | No temporary workers or private fixtures, original alpha untouched, latest passing build and report accessible |

## Campaign contract

* The server owns clock, raid queue, damage, recovery, crafting, contracts, purchases, progression, interactions and victory. Clients draw their own models, lighting, effects and responsive view motion. Never award anything based solely on a client hit, price or claimed target.
* Daylight lasts 420 seconds. Dusk lasts 90. Only unanimous votes by deployed players skip either. Recalculate when someone joins, leaves or changes their vote. Pause while no player is deployed. Night lasts at least 180 seconds and ends only after the queue and living siege roster empty. No night skip in the player build. A breach takes precedence over simultaneous victory.
* Sixty unskipped days take at least 11 hours 30 minutes. Keep the campaign playable in short sessions. Carry the pending raid, wave scale, health, timers, remaining night, boss calls and defeat across a restore. Preserve validated FLS2 imports. Version new fields and exercise archives from earlier checkpoints. Never overwrite a failed cloud read.
* Keep numeric save IDs stable. Every region has a separate immutable key. Migrate the initial morning into daylight, keep previous claims intact and append new claims. Version and sanitize oversized, sparse and inconsistent data. Leave owner-only import and recovery in private Studio.
* A loss resets the same day with emergency reserves. Keep irreversible choices and physical rebuilds consistent. Prevent double payout for an order, paper, pact, Ticket gift, companion or victory. Separate the persistent owner from the current session leader. Freeze the decision graph after the final night.

## No. 6 and the settlement

Wrap nine stalls in a semicircle around a 90-stud flooded pit. Keep the bridge clear and leave No. 6 in the center stall. Use the orange train reference for the tall cab, stepped panels and paired wheel groups. The new 30,660-square-stud floor exceeds the sixfold minimum. The old fan covered about 3,000. The workshop and bunkhouse flank the locomotive. Keep lights dead until repaired. Check each rear exit and reopen the interrupted road approaches as districts move.

Use a concrete roundhouse with full-height piers, plinths, overhead beams, braced corners and functional repair gaps. The lead off the bridge must meet the main line on a curve. Place a passing loop and freight sidings parallel to the main. Include a switch cabin and a freestanding water tower. The abandoned tank supplies no drinking water.

Use B for a stand-alone first-person workshop. Keep walking and looking around while the piece is active. Keep construction out of the wrist menu. Use Q/E or 1–5 for groups, scroll for items, R for rotation and the primary click to place. Keep the selected piece and cost legible without covering the preview. Yard retains staffing and service commands.

Lay overturned cars along a broken semicircle. Allow players to pick up and rotate existing shipping containers in build mode. Preserve identity and damage on relocation. Validate occupied space and cost on the server, including simultaneous co-op edits. Test moving a wall, losing it, repairing it and reloading. Allow adjacent walls, gates and cargo to line up or meet at a corner within three studs. Holding Shift bypasses alignment. Keep the authoritative footprint check for all placements.

The Yard page lets the crew assign one worker to any of ten housing, water, food, trade, care and manufacturing plots. Staff production and defense first, then assign idle workers to remaining projects by lot number. A business operator can improve that same business. Count two successful dawns for tier 2 and three more for tier 3. Pause on loss of staffing or power, shutdown, or damage below half. Preserve partial progress on release and save. Preserve the damage fraction on completion, refresh the kit and recalculate housing, water and production before the next shift. A voluntary paid upgrade still finishes a tier immediately. Scaffolds, a working resident and stacked planks show work at the site.

The [dawn forecast](../Concepts/Roundhouse/Growth.md) shows how many people can stay through the night. Capacity is the lowest of beds, water and food, up to 30. An unpatched roof reduces capacity to zero. The first group brings up to three people. Later groups bring one, plus two if the Syndicate signed. A shortage costs one resident at the next successful dawn. Settle power, labor, plot work, trade and factory production on the night shift. Bring the new staff and improved facilities online for the next day. A failed defense and the final victory pay no dawn rewards.

Balanced allocates power to greenhouses, purifiers and apartments first. Defense prioritizes towers and turrets. Industry and Commerce each prioritize their own workplaces. Keep real-time service controls in Yard and show next dawn's population with each valid first-person placement. Flag interrupted connections before recommending extra construction.

Frame the yard with multiple ridgelines and distant Texas escarpments. Keep Perdido’s stacks visible above the horizon from the approach. Leave pumpjacks broken and refinery stacks cold. Test landmarks at low draw distance and on the return drive at dusk.

| Tier | Required event | Build radius | Base grid | Physical change |
|---|---|---:|---:|---|
| 0 | New settlement | 25 | 0 | Rain, broken roof, empty bays and an unpowered well site |
| 1 | Patch roof for 12 scrap and build a 14-scrap manual well | 45 | 4 | Roof sheets, working lamps, three bunks |
| 2 | Return with the governor from Perdido | 70 | 12 | Turntable lighting, running core and outer concrete options |
| 3 | Alloy core plus two active alliances | 95 | 24 | White vents, forge expansion, heavy pads and visible pact stations |
| 4 | Day 45 or later plus masterwork capacitors | 120 | 40 | Basin floodlights and outer defense positions |

Use one horizontal map unit per authored radius unit. Before enabling radius enforcement, test the entire rotated footprint for a reachable well at tier zero. Keep a clear path between depot, entrance, services and vehicle spawn. Extend old towns without demolishing valid existing placements. At full radius the I-20 approach nearly touches the boundary. Reserve its roadway, contacts and hostile entrances before placing structures. Move siege spawns outside the full build ring.

The [east feeder](../Concepts/Roundhouse/Feeder.md) at (10.5, 8) is the visible siege objective. It shares No. 6’s health and leaves the bridge approach clear. The dial works before power. The lamp requires pilot power. Damage below half triggers smoke and a red warning. Once the roof is patched, any crew member can repair the core there. One scrap restores up to 28 health. A breach clears the siege and restarts daylight with 720 core health and 70% of town scrap rounded down, with at least 35 scrap. No dawn rewards are due until the crew wins that night.

**Construction and economy.** Keep preview, snap, turn, confirm, repair, upgrade, disable, remove, obstruction and refund calculations consistent across the ghost, server and save decoder. Maintain separate placement and service authorization. On destruction retire collision immediately, leave bounded local debris and recalculate connected power and pathing. Town utilities have visible working, idle and damaged states. Preview a brownout before committing a load. Trace the feeder from No. 6 to the turntable junction. Simulate local circuits, generation, batteries, staff preference and day/night changes.

| Group | Scrap prices and outputs |
|---|---|
| Perimeter | Barricade 6, reinforced wall 14, gate 16, tower 28 with one staff, arc turret 32 with two power, additional pact structures |
| Utilities | Well 14 gives four water, purifier 27 takes two power and gives eight, generator 24 gives six power, solar 17 gives five by day, battery 18 gives four at night |
| Housing and trade | Homestead 22 gives three beds, apartments 40 give six for one power, greenhouse 22 gives six food for one, trading post 32 takes one, clinic 26 takes two |
| Industry | Ammo works 30 takes two, equipment forge 40 takes three, motor pool 36 takes two. Test staffed production, Atlas upgrades, vehicle service, fuel and storage limits |

Arrival capacity is constrained by beds, water and food. Attract the first small band, caravans and specialists as conditions improve. Track caps separately from communal scrap. Measure trade, rents, exports, quests, bounties, contracts and dividends. Test a recovery path after all three starting difficulties waste their first purchases. No infinite refund, production or rejoin rewards.

## Map and factions

Set the landscape in North-Central Texas in 2294. Build pale limestone cuts, dry creek beds, low oak and mesquite, weathered brick, shallow floodwater, snapped pumpjacks, dead service roads and a cracked interstate. The refinery stays dark. Smoke belongs to ground vents. Restrict new electric light to a supported local source. Keep rail imagery concentrated at home. Let the radar, interchange, flooded sink and open mine tell players where they are before they check their wrist.

| Bible region and (X, Z) | Stable save slot | Contact, gate and strategic reward | Art or encounter test |
|---|---:|---|---|
| Roundhouse (0, 0) | 1 | Ticket, gifts, naming, town ledger | Walk from the turntable to the trading pitch and the west boundary |
| Perdido Refinery (220, 110) | 5 | Odessa Lamb, INT, Ordo Machina. Governor, five power, doubled factory output and repair support | Derelict cracking towers above tar, industrial shrine and original articulated loader silhouette |
| Mission San Saba (−190, −100) | 2 | Prioress Dolores, END, Sisters of the Dusk Bell (human). Wall recovery, daily care, clinic and three steadfast Sisters | Shuttered limestone, refugee beds and bell silhouette |
| Wattz Distribution (155, −180) | 3 | District Manager Dale, CHA. 45 caps per dawn, friendly patrols, emergency contract and automated defense | Preserved showroom behind a ruined yard. Verify patrol allegiance changes on signing |
| Webb Airfield (−300, 120) | 4 | Sergeant Lupe Haskell, STR, 312th Hellfighters. 40% wall and gate bonus, rescue bays and two heavy responders | Rescue hangar, apron wreckage, humanitarian aid equipment |
| Fort Phantom (−95, −300) | 6 | Captain Quanah Cole, PER, Texas Republic Rangers. 50% fortification bonus, 90-second warning and two marksmen | Cliffside dish, thinly held post and accurate approach prediction |
| I-20 Loop (90, 80) | 8 | Cutter Rawls, AGI, Asphalt Comanches. Half travel cooldown, double fuel economy and fast outriders | Multilevel collapsed interchange. Route under decks and avoid stalls on ramps |
| Devil's Sinkhole (40, 310) | 7 | Winona Pruitt, LCK, Devil’s Sinkhole Syndicate. Ghoul mobsters, thugs and hired mercenaries. Double trade, two extra arrivals within capacity, 15% defensive luck | Catwalks over water and a difficult Atlas frame recovery route |
| Rust-Maw (−280, −260) | 9 | Ironhides. Heavy salvage, bounties and enemy stronghold | Readable bucket wheel, terraced mine routes, retreat with loot |

[Region gallery and map](../Concepts/Roundhouse/Brazos.md) · The save field `regions=1` records nine claims. Save positions follow the second column. Old seven-site saves retain their first seven flags, discovery bits and taken supplies. An existing vote sponsorship or pact with the riders opens the Loop on migration. The mine always starts closed on migration. The first successful mine claim pays the town 60 scrap. The Loop has three guards of its own. The Wattz collection patrol uses a separate roster which resets at dawn until the crew signs with Dale.

**Diplomacy.** Require day three, a captured foothold and a living deployed sponsor with the relevant attribute at ten. Distinguish sponsorship from final consent. Recount a strict crew majority with disconnects. The first signed pact is primary. Enforce STR versus CHA, END versus INT and PER versus AGI in both directions. LCK first blocks CHA. CHA first permits LCK and blocks STR. Limit the crew to four. Validate chronology after a save round trip. Each pact adds a visible fixture, support unit, working benefit and actual refusal by the rival. Test attempted simultaneous rival votes and duplicate rewards.

**[Motor pool](../Concepts/Roundhouse/Motor.md).** Each vehicle costs 16 scrap to restore and carries a driver and one passenger. The truck can take 100 scrap from riders’ packs. It unloads within 60 studs of the yard center. Both vehicles retain their field position on reload. Unoccupied vehicles return to their bays at dawn and the truck unloads then, even if nobody boards. Reserve the bays and the actual parked footprints during construction and container moves. The wet turntable is closed to vehicles except for the fixed bridge. The map tracks both vehicles. Check the camera from both seats after turning.

**Travel.** Walk or drive out at daylight. Clear guards, earn shared map claims and district papers, recover finite supplies, return safely and unlock travel to known destinations. Test solo and split parties, return paths, map pins, passenger exits, fuel, collision, recovery and an interrupted return at night. Six supplied papers belong at Perdido, San Saba, Wattz, Webb, Fort Phantom and the Sinkhole. Missing text stays with Claude for a checked pass. Keep the party archive server-gated.

## Character progression and presentation

| Origin | Persistent distinction | Once per player at Ticket |
|---|---|---|
| Wrecker | STR +3, carry 30 more | 12 communal scrap |
| Ranger | PER +3, ten percentage points of critical chance | Mark Mission San Saba |
| Old Timer | END +3, ghoul with 45 extra health | Two field kits |
| Smooth Talker | CHA +3, 12% discount | 40 caps |
| Egghead | INT +3, 15% cheaper construction | Mark Perdido |
| Caballero | AGI +3, Ember bonus of 40% | 45 reserve units |
| Gambler | LCK +3, rare-find bonus of 18% | One seeded 15 or 65 cap result |
| Shelter Dweller | Seven flexible points and double field-kit recovery | Three field kits |
| Rust Bucket | Original robot chassis, 18% damage reduction | One plate |

Start all seven stats at three and cap at ten. Keep carry, damage, perception, endurance, charisma, building, production, mobility, pulse scaling and loot visibly distinct. Test one exclusive origin response and repeat interaction per origin. Prevent point or gift duplication on reconnect. Verify XP gain, perk spending, downed state, revive, carried salvage limits and Atlas recovery, upgrades and equip state.

**First-person art.** Reconcile the existing Ember, Rattler, Sundog, Arcwell and Zenith with the supplied game values. Keep the five designs original. Review their silhouettes at idle, inspect, sprint, aim, interrupted use, equip and recovery in actual Studio frames. Separate large casting geometry, moving indicators, hands, emissive accents and material wear. Use baked cavity shading sparingly. Preserve silhouette and moving indicators in a low-memory fallback. Avoid hand clipping at narrow and wide fields of view. Measure camera response with frame-time spikes, rapid changes and repeated actions. Respect reduced motion and volume.

**Cast and motion.** Preserve editable Blender sources and author fitted clothing and varied anatomy over skinned rigs. For Odessa use the supplied image for the halo, veil, asymmetry and articulated industrial shapes. Check side view, facial profile, hand alignment, knee and shoulder deformation. Give men distinct proportions, age and clothing silhouettes. Differentiate ghoul, machine, human, armored and hulking figures at distance. Keep separate walk, idle, point, work, stagger, fall and recovery poses. Animate rotating parts and body weight in three dimensions. If a mesh allocation fails, retain a readable native silhouette. Budget full detail near the viewer and reduce distant joints and mesh work.

## Orders, encounters and endings

1. **Holotable.** Select a squad and ground target, preview its lane and issue HOLD, COUNTER_CHARGE, SALVAGE or OVERWATCH without pausing the party. Each squad needs replicated intent, an unreachable-target recovery, a return rule and a cooldown. HOLD defends an anchor. COUNTER_CHARGE moves out briefly then returns. SALVAGE secures a genuine finite pickup. OVERWATCH prioritizes distant threats from cover. Check independent orders for two squads and two commanders at once.
2. **Combat director.** Tune three difficulty presets and one to four deployed players. Mix Scrappers, Runners, Howlers, Brutes and Wreckers. Introduce haulers on day two, walkers on day fifteen and a Colossus every fifth day. Vary lanes and pacing, respect fortification damage and keep spawns off player structures. Test one surviving or unreachable unit after timeout, a pause while the lobby empties, and loss at the instant a wave clears.
3. **Bullhorn.** Bind the supplied radio beats to days 1, 2 with a wall, 6, 15, 30, 49 and 50. Use 1,600 base health before scaling. Trigger blue Tank Rats at 75%, then red Stampede and white Dog Boys together at 40%, once each even across a large hit or reload of the campaign. Verify the correct allied clan, visual signal and audio cooldown.
4. **Shed 9.** Stage the sealed corrugated barn and covered car in the west from day one. Use neutral client-visible geometry. Keep revealing identifiers, story data and prompts server-side. No inspection, pin, target, quest spoiler, speech or ending disclosure before a day 50 defeat, cleared siege and explicit read. A missed box must persist. Test late join, death, save, restart and deliberate refusal to read.
5. **Companions.** Ticket is reactivated and runs the ledger. Mara offers beds for a ward with one free kit per dawn or two refugee bunks. June supports industry. Hollis improves warning and observation. Inez appears only after the orders. Accepting the travelers consumes two water capacity and grants motor pool staff and final approaches. Refusal grants 120 scrap once. Prove both paths through props, resources and decision history.
6. **Three-Crown finale.** On day 60 challenge the yard from north, east and west simultaneously. Track the three claimants, rival aggression, convoy targets, local defenders and core breach independently. Keep the unopened branch free of disclosures. Victory requires resolution of every siege unit. The crew can inspect a dated decision tree with primary and secondary alliances, refusals, choices and outcomes, with undiscovered branches concealed.

## Tools from the supplied repository guide

| Work | Selected path | Adoption check |
|---|---|---|
| Source and Studio | Git, Rokit, Rojo, Lune, private Studio MCP | Reproducible sourcemap and place. Scope every Studio action to the already-open LoneStarQA file |
| Static checks | Luau compiler, luau-lsp with Roblox types, Selene, StyLua | Compile all sources, lint touched logic, distinguish existing warnings, skip formatting generated blobs |
| Packaging | pesde staged, pinned vendored modules with licenses | Validate source hashes and require paths. No dependency on online asset downloads during play |
| First person and FX | [spr](https://github.com/Fraktality/spr) for inspect motion, [Janitor](https://github.com/howmanysmall/Janitor/tree/v1.17.0) for ownership, a bounded local effect pool | Compare active instance counts through sustained bursts and expiry. Clean up after camera replacement and respawn |
| Models and lighting | Blender, Python, editable source meshes, portable Go ray tracer, Node compression, Roblox EditableMesh and EditableImage | Inspect decoded index ranges, validate geometry byte for byte, compare five studio views. Retain native fallback |
| Animation | Existing skinned rigs and client posing. Evaluate Raea, Blender animation tooling and foot placement on a disposable rig | Adopt only if bones, weights, root motion and export round-trip cleanly |
| Networking | Existing state diffs with full recovery, Blink staged for an isolated typed packet comparison | Measure size and rejection cases before changing any live schema. Keep FLS2 migration and live ownership rules intact |
| Optional experiments | Compare an isolated collision or lighting problem against the guide's geometry, shading, fracture and ECS examples | Require a working source, license, Studio measurement and rollback. Skip redundant bridges, broad framework changes and unverified plugins |
| Writing and review | T3 Code with Claude, two writing passes using the installed writing skill, separate hourly read-only engineering review | Use supplied prose directly where valid. Keep unpublished story text server-side. Record accepted and declined feedback with evidence |

**Render policy.** Keep Studio available for private playtests. Batch independent, original mesh data only. Use local hardware for iteration. Use verified trial capacity only to clear necessary render work on the deadline. Never upgrade billing, request paid quota, open firewall rules or send repository secrets. Put short lifetimes on temporary workers, hash both transfers and return the existing worker to its original state. Check instance and disk lists on completion. Ignore speculative cloud acceleration when the bottleneck is Roblox upload, Studio drawing or design review.

## Release evidence

- Run the manuscript generator and tests, equipment and cast checks, Luau compilation, simulations, raid import, faction permutation tests, replication deltas and Rojo build via `scripts/release.ps1`. Add a regression for each fixed defect.
- In LoneStarQA, test two clients and four separately. Use real ready votes and restore a live siege. Inspect the wrist interface and measure object count, frame time percentiles, payload sizes, memory trend, late joins, deltas and shutdown. Save actual logs. Separate accelerated tests from real-time tests and Studio results from published behavior.
- Target 60 FPS on the available desktop and a reduced-quality route at 30 FPS. These are design goals. Only report measured performance with device, graphics level, player count, scene and sample duration. Check readable contrast, safe areas, text scaling, audio ducking and input prompts. Flag untested hardware.
- Capture matching shots of the dead yard and each upgrade, seven leaders, nine locations, five first-person models, siege lanes and outcome graph. Label offline art separately. Remove all temporary probes and test grants. Keep original private alpha, build the roundhouse candidate and verify its SHA-256.
- Commit verified changes on roundhouse. Run `scripts/checkpoint.ps1` to verify a D-drive bundle, build hash and private remote head. Revert a failed experiment within its own scope. Preserve the last passing build if a release test fails. The closing report must distinguish playable, staged, blocked and untested work.
