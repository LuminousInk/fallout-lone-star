# Lone Star | Living world board

**Branch** `fix/terrain-and-loop` · [Build](../README.md#build-locally) · [Evidence](progress/README.md) · [Design](Lone-Star-World-Book.md) · [Earlier work](WORK-HISTORY.md)

This is the single ordered work queue. Start with the lowest open number in each lane whose dependencies are ready. Each change needs one owner, a playable outcome and evidence. A checked code task means its headless test passed. Visual checks and release decisions have their own rows.

## Noon Pacific release target · December 16, 2026

- [x] Recover after an extended spawn outage or character removal. [Spawn tests](../tests/crew-spawn.luau).
- [x] Offer a 15-second field rescue when a teammate is nearby. [Server checks](../tests/crew-rescue.luau) cover competing helpers, obstructions, departure and crew wipe. [Landing](../tests/rescue-site.luau), [return controls](../tests/rescue-client.luau) and [respawn](../tests/crew-spawn.luau) cover safe ground, fallback and duplicate prevention.
- [x] Two local Studio clients at the south gate. [Rescue test](../scripts/crew-rescue-qa.luau) passed again from the rebuilt `d580e04` QA copy at 05:04 Pacific. The helper saw the prompt, the casualty respawned exactly once, 0.0 studs from the recorded point, with both tools restored. On the initial run the helper was five studs away but the avatar obscured its own prompt. A second run showed a 2.46-second hold ending without a Triggered event. The server now accepts a full release once and still checks sightlines.
- [x] [Two-client siege](../scripts/yard-siege-qa.luau) on `fe88331`. Two confirmed finishes, both HUDs and enemy strides, 2 scrap and 68 hull. Client 1 averaged 59.7 FPS over 3,060 frames (p95 19.2 ms). Client 2 averaged 13.4 over 626 (p95 68.2 ms). Both clients shared the Studio host. Retest on separate devices before drawing performance conclusions.
- [x] Four-client [Studio siege](../scripts/yard-siege-qa.luau) on `d580e04`, 05:04 Pacific. All four clients saw the HUD and animated movement. Three ranged finishes and one glove finish left 68 hull and 4 scrap. Local clients averaged 59.3, 13.0, 12.3 and 13.0 FPS (p95 19.9, 70.2, 72.3 and 71.5 ms). This covers the first wave with test positioning and scripted inputs.
- [x] [Road rescue](../scripts/road-rescue-qa.luau) on `d580e04` with two clients. Both saw the pickup at Last Exit (1560, 1362). One revive returned the player 0.0 studs away with 52 HP and both tools.
- [x] [Host change](../scripts/host-change-qa.luau) on the same build. The guest was denied the private save, inherited the live four-scrap camp after host departure, then restored the two-scrap snapshot via the mailbox.
- [x] [Governor split and race](../scripts/governor-handoff-qa.luau) on `d4bca6a`. Two local Studio clients completed a cross-map relay, then contested the final interaction in a separate run. Each paid eight scrap, lit three lights and removed both prompts.
- [x] [Three Studio clients](../scripts/rescue-qa.luau) on `b65cce3`. Helper holds began 0.300 seconds apart. One marker, one respawn at the recorded spot and cleanup on all clients.
- [ ] Verify touch and physical controller rescue inputs.
- [x] Guide the first salvage, fence and pump actions from the yard. [Opening tests](../tests/opening-controls.luau).
- [x] Retain a separate pre-deployment snapshot on defeat, including changes since the last mailbox save. Verify first-wave loss and host succession in [checkpoint tests](../tests/checkpoint-host.luau). Keep a code before closing the server.
- [x] Add optional online backup to the host mailbox. [Storage tests](../tests/camp-archive.luau) simulate competing writes, wrong owners and lost acknowledgments. [Host tests](../tests/archive-host.luau) cover slow reads, takeover, private selection and local fallback. [Picker tests](../tests/checkpoint-picker.luau) cover replacement confirmation and alternate saves.
- [ ] In a published QA place, back up a camp with an active delivery. Rejoin a new server and restore it. Check one payment, the roster and custom fence positions. Verify the successor sees only their own online slot. Studio deliberately skips live storage.
- [x] Build an isolated candidate and run [the headless gate](../scripts/fresh-candidate.ps1). [58/58 passed at 06:03 Pacific](candidate-20261216-060349.txt) on `fbe5158`. Rerun after gameplay changes.
- [x] [Studio yard pass](progress/README.md) on `eb75535`. Correct buried rail spans, align the turntable and inspect No. 6. Retest return clearance using the voxel surface measured in Studio.
- [x] [Starter buggy](progress/README.md) in Studio after building the southwest fence. Verified driver entry, forward travel and reverse. Driver and passenger prompts have separate keys.
- [x] Sweep the first buggy route across the tracks and through the container gap with the starter fence in place. Guide drivers to parking at Last Exit before walking to the taxi. Neutralize inputs while reading menus. Check late backpack delivery and replacement.
- [x] [Drive to Last Exit](progress/README.md) from the starter buggy in Studio. Crossed the south container gap, drove 2,258 studs in 64 seconds and parked three studs from the target. Dismounted, walked to the taxi and opened the market for +2 scrap.
- [x] [Loaded pickup](progress/README.md) on `7516fea` cleared the maintenance garage and freight counter and paid 15 Caps once. Repeated the sale request with the same manifest. Hat visibility recovered on exit.
- [ ] Inspect front tire contact, passenger input and physical controller behavior across rails.
- [ ] In isolated Studio play, complete #12 and #34. Check mobile and controller prompts, movement, blocked sightlines, NPC animation, loading stalls and frame time. Record gameplay stills.
- [ ] Resolve observed blockers and retest before calling the build playable. Keep the live place unchanged during QA.

## Now

| Owner | Area | Next handoff |
|---|---|---|
| Integration | World state, pacing, releases | Connect decisions to what players see and hear. Build one isolated place per milestone. |
| Exploration | Travel, scavenging, vehicles, building | Give the player a reason to detour, then a reason to return. |
| Workforce | Settlement, trade, shop, factions | Make the cost of every choice visible before committing. |
| Actors | Characters, animation, art | Show who is working, what changed and why. |
| Writing | T3 and Claude Sonnet drafts, integration edits | Check every route, name and promise against the game. |

These are ownership assignments. During an active run, split independent files across available workers. Return shared files to integration before another owner edits them. Move blocked work to the next independent item. Record what is actually running in the session.

## Next in order

### 1 · First trip and first hard choice

- [x] 01 Exploration · Six salvage prompts identify the find, payout and shared depletion. Check duplicate collection and reset in `opening-controls`.
- [x] 02 Exploration · At Dead Letter Exchange choose 6 scrap or a 12-second priority run for 8 or 3. Preserve ordinary deliveries. Check `roadside`.
- [x] 03 Exploration · Show the next gate, count and scrap shortfall before construction. Check all four gates and restore in `opening-controls`.
  - [x] Choose West, South, East or Nearest beside Militia on the Work page. The [shared watch](../tests/commerce-host.luau) covers the closest threat within 90 studs regardless of the order. Orders clear on victory, defeat or restore. The [siege banner](../tests/siege-hud.luau) marks the priority and identifies single breaches. [Work](../tests/ledger-client.luau) shows watch stops and hull damage by lane until the next siege or restore.
  - [x] At the pump, B or left bumper opens the Work tab at the watch controls. Review lane counts and fence coverage before starting. Militia or the Phantom warning relay identify the toughest attacker on each approach and estimate the first unchecked breach. Orders work at the pump and desk. [6,400 comparisons](../tests/siege-briefing.luau) cover waves 1–50, four party sizes, 16 fence layouts and both warning timings. [Crew tests](../tests/commerce-host.luau) cover arrivals, departures and relay votes.
  - [ ] In Studio check three simultaneous approaches on a narrow screen. Have two players change priority during a wave, then compare the order and lane report on both clients.
  - [x] Militia patch hull once per siege after a surviving breach at 50 hull or less. Five seconds of work restore 2 per staffed fence, up to 8. No supplies consumed. [Host](../tests/commerce-host.luau) and [banner](../tests/siege-hud.luau) checks cover changing staff, repeat hits and interrupted repairs. Check animations at the watch posts in Studio.
- [x] 04 Workforce · Preview hands, costs, goods, ammo and time. Explain a blocked assignment in `ledger-client`.
- [x] 05 Workforce · Choose between exporting a finished good and spending it for six ammo. Test both orders and restore with `commerce-host`.
- [x] 06 Workforce · Show shop prices, shortages, owned upgrades and available support. Check `ledger-client`.
- [x] 07 Exploration · Show the active stock or tuned speed limit at boarding and while driving. Check seat swaps in `driver-swap`.
- [x] 08 Workforce · Show rival lockouts, the final ally slot and the water contract before signing. Check both pact orders in `pacts` and `ledger-client`.
- [x] 09 Actors · Give six enemy roles different movement and a resting pose. Check `ironhide-kit` and inspect the [offline study](progress/README.md).
- [x] 10 Actors · Show batch size, time remaining and finished goods at the depot. Check completion and restore in `workforce`.
- [x] 11 Writing + Integration · Give each district a named speaker. Keep directions available and react to alliances and rivals after the errand.
  - [x] [Studio solo recovery](progress/README.md) on `2d4eec9` through a breached first night, injury, work, trade, medkit purchase and local restore. Transport skipped the highway. Some actions used client requests.
- [ ] 12 Integration · Play a fresh solo camp through salvage, first fence, assignment, shipment, purchase and a defended night. Record time to each decision and where a player waits with nothing to do.
  - [x] Studio solo on `b65cce3`, recorded in seconds since the first crate, including test setup. **0–9** three salvage holds and southwest fence. **131** Last Exit relay restored after a 64-second drive. **321** workshop started back at camp. **336** two workers and caravan dispatched. **350** one worker returned to watch. **441** the shipment paid 9 Caps and a 6-Cap medkit left 3. Defended night one with 88 hull. Used scripted walking, driving, aiming and ledger requests. The driver reversed at the counter and finished on foot after hitting the south containers. The 104-second shipment leaves time for an escort, scavenging or building.
  - [x] [Fresh solo defense](../scripts/first-night-qa.luau) on `1e81a56` at 05:57 Pacific. Six shots, three downs in 58.5s, 100 hull, 3 Scrap and 2 XP. The test follows the remaining attackers so militia finishes count too.

### 2 · Make returning worth the trip

  - [x] Run the [solo rules trace](../tests/solo-economy.luau). The workshop finished in 12 ticks. The caravan took another 104 ticks and paid 9 Caps. A 6-Cap medkit covered an injury. Walking, fighting and menu time still need a playthrough.
- [x] 13 Exploration · Add approach signs and GPS to Last Pull, Deadweight and Copper Breaks Mill. Keep the adit separate. Eight destinations pass the [map routing test](../tests/wilderness-map.luau).
  - [x] Browse all five stops at the bottom of Work and select Salvage GPS. [Desk](../tests/ledger-client.luau) and [map](../tests/wilderness-map.luau) show current rewards, missing equipment or shared restock time. The [crate prompts](../tests/commerce-host.luau) follow live camp supplies. A [rejected scrap claim](../tests/salvage-choice.luau) leaves both choices available.
  - [x] [Two Studio clients](../scripts/cache-qa.luau) on `b65cce3` tracked unloaded Copper Breaks. The scout collected 4 Scrap. Simultaneous Phantom choices paid only 6 ammo. Both countdowns advanced.
  - [x] Five caches offer four scrap or a local benefit. Check shared cooldowns, refusal without spending, receipts and map countdowns. Test simultaneous inputs in Studio next.
- [x] 14 Integration · After day one, rotate a dust front across buyer roads. Show the affected open market on the county map and apply a 20-second delay to new caravans below safety 2. Let crews drive or provide an escort. Preserve existing shipment terms. Check the dust radius, route, time and saved shipment.
  - [x] The map offers bypass directions unless a truck is loaded. Repaired lanes show a parked pickup unloading. [Four approaches](../tests/dust-detour.luau) and [GPS handoff](../tests/wilderness-map.luau) pass offline. Live traffic and Studio clearance remain open.
  - [x] Mark a bypass on foot at the affected buyer to remove the 20-second penalty for new caravans that day. [Detour test](../tests/dust-detour.luau). Alternate road geometry, traffic and Studio review remain open.
  - [x] Check the bypass against district buildings and parked props at [Comanche](../tests/comanche-path.luau), [Wattz](../tests/outlet-path.luau), [Sinkhole](../tests/sinkhole-path.luau) and [Dead Letter](../tests/bypass-exchange.luau). Blocked approaches can shift inward. Some props use approximate bounds. Check streaming and moving vehicles in Studio.
  - [x] Mark the mailbox, follow [GPS](../tests/wilderness-map.luau) along the same shoulder and repair the signal. A staffed pickup [drives in](../tests/bypass-traffic.luau) and parks at the buyer. [Four terrain routes](../tests/bypass-ground.luau) checked with the current pickup, plus [duplicate interactions and day rollover](../tests/dust-detour.luau). The 20-second saving applies only to new caravans that day.
  - [ ] In Studio check buyer structures and player traffic against both shoulder options. Have a second player finish the repair and compare both views of the pickup arriving.
- [x] 15 Workforce · Expose beds, water and injured workers together. Move a settler between watch, workshop and caravan and show the lost output before confirmation.
- [ ] 16 Actors · Walk named workers to real posts. Use carrying, tool, lookout and rest motions. Stop activity on injury and clean up when a district unloads.
  - [x] Show nearby residents by name and job. Keep names through job changes, injury, treatment and caravan trips. The first injured resident gets the next kit. [Roster and label tests](../tests/workforce.luau) cover all twelve posts and a two-patient queue. Resident names use permanent identifiers independent of the nine map slots.
  - [x] Preserve the treatment queue, assigned posts, free hands and absent drivers across saves. STR15 adds the crew order only when it differs from the default. [75 permutations](../tests/roster-save.luau), [two host changes](../tests/checkpoint-host.luau), [backup selection](../tests/checkpoint-picker.luau) and [one payment on return](../tests/workforce.luau) passed offline. STR1 through STR14 still load with the original ordering.
  - [x] Show names on the [Work page](../tests/ledger-client.luau) and the [county map](../tests/wilderness-map.luau) during caravan trips. Identify the next patient, free hand and resident leaving a post. [Concurrent requests](../tests/commerce-host.luau) against an outdated roster cannot spend a second medkit or remove a second worker.
  - [ ] In Studio, save a reassigned crew with a caravan out. Have the host leave, restore from the next player's mailbox and verify both clients see the same driver return once.
  - [ ] In Studio, follow one resident from the press to recovery and back. Check the label stays above the carried crate, yields to the repair label and stays hidden behind walls.
  - [x] A resident beside the desk shows the injured count and shared recovery timer. Open treatment there or in Work. One kit can restore one resident directly to a job between sieges. [Rules](../tests/treatment.luau), [two-player requests](../tests/commerce-host.luau) and [crowded camp placement](../tests/workforce.luau) passed offline.
  - [ ] In Studio, check the treatment prompt beside the packing station, path to all three jobs, and simultaneous treatment from both clients.
  - [x] Link two premade workshop workers to idle, walk and pickup on clients with mesh support. [Offline poses](progress/README.md) show stylized proportions. Check playback on device and find more realistic replacements before rollout.
  - [x] Animate reassigned staff between posts and rest during a production pause. [Simulated path and cleanup test](../tests/workforce.luau). Actual pathfinding still needs Studio review.
  - [x] Animate the upper body at watch, workshop and driver posts. Test shift transitions, camera distance and cleanup with [workforce](../tests/workforce.luau). Check timing and whole-body motion in Studio.
  - [x] Turn the [workshop porter](../tests/worker-display.luau) with the crate and face each station on arrival.
- [x] 17 Exploration · Choose a build site for housing, water or salvage storage. Preview grounded footprint, cost and access. Reject overlaps, restore supported pieces and allow recovery from a poor choice.
  - [x] Five cabin and five cistern sites with entry previews, free relocation and STR6 recovery. All 676 legal layouts round-trip. [Two-client Studio check](../scripts/build-sites-qa.luau) on `7516fea` rejected a blocked entrance without charging, built at 4/10/13, moved the buildings to 5/9/12 and restored the original positions and five stored scrap. The fixture started with 15 scrap from a local code.
  - [x] Build one shared reserve locker for 3 scrap at one of three surveyed sites. Deposit or withdraw up to five at the desk or directly at the crate, including during a siege. Hold U or click the left stick to deposit. Hold Y or D-pad down to withdraw. [Host tests](../tests/commerce-host.luau) cover partial transfers, competing withdrawals, reach, relocation and restore. Check touch prompt spacing at the depot in Studio. Reserve up to 30 against automatic workshop spending. Moving is free. STR7 stores the site and balance. Older saves restore without a locker. [Shared camp tests](../tests/commerce-host.luau).
  - [x] Preview the next fence at its sampled site while the workshop prompt is visible. Check keyboard, touch, controller and restore in [opening-controls](../tests/opening-controls.luau). Use V or the right bumper to cycle open sites. Each fence reduces every hit by 3. East and West reduce local hits by another 2 each. Both southern sites reduce southern hits by 1 apiece. A partner moving the survey cancels an in-progress purchase. [All 16 layouts](../tests/fence-save.luau) restore with the crew roster. Custom layouts use STR16. Original build order keeps older codes.
  - [ ] In Studio verify right bumper and touch selection, co-op hold cancellation, and preview alignment on all four approaches. Placement is limited to surveyed sites.
- [x] 18 Workforce · Connect sorting, processing and packing with a small batch queue. Show stock, blocked output and labor demand. Pause safely when a worker leaves. Restore without replaying output.
  - [x] Carry the parcel between stations using the premade worker and a scaled packing crate. [Aisle clearance](../tests/workforce.luau) and [delivery, pause and cleanup](../tests/worker-display.luau) passed offline.
  - [ ] Check [hand contact](progress/20261216-0246-workshop.jpg) in Studio and watch two players advance stages while a parcel is moving.
  - [x] Show sorting, processing and packing. Pause on short labor or full storage and retain paid work through restore. [Co-op ledger test](../tests/commerce-host.luau).
  - [x] Cover a paid shift from Work with a free hand, a guard or an available driver. The assigned resident stays at the workshop. [Transfer tests](../tests/shift-cover.luau) and [shared ledger](../tests/commerce-host.luau) cover a breach, checkpoint restore and simultaneous attempts to fill the last vacancy.
  - [x] Charge only for the hands needed to fill remaining storage. [3,432 combinations](../tests/shift-capacity.luau) checked against an independent calculation of the cheapest batch with the same yield.
  - [x] [Two-client Studio shift](../scripts/shift-qa.luau) on `7516fea`. The breach injured the worker and paused paid work at nine seconds. Both clients saw the driver walk to the workshop after the siege. One good and three ammo came out, with no extra charge or duplicate batch.
  - [x] Queue up to three production batches. Charge at start, allow cancellation of unpaid repeats and clear unpaid orders on restore. Check the [server ledger](../tests/commerce-host.luau). Paid work keeps its current stage.
  - [x] Help at three physical stations. Hold G or gamepad Y at the active fixture to finish the current stage. Sorting uses a salvaged rack at E -41 N -88, processing a power box at E -38 N -83 and packing a crate at E -31 N -77. Missing labor or full storage still pauses the line. [Two-player settlement](../tests/commerce-host.luau) and [streaming outline](../tests/workshop-line.luau) passed headlessly.
  - [ ] Check interaction reach, touch controls, visibility beside the fence counter and manual versus automatic shift pacing in Studio.
- [ ] 19 Exploration · At the garage choose hauling capacity, suspension or speed. Show handling and load differences on the same route, persist the installed kit and inspect its visible fittings.
  - [x] [Two Studio clients](../scripts/fleet-qa.luau) on `eb6cdb5` confirmed a single paid installation, rejected stale quotes, replicated pickup limits of 40, 45 and 51, and restored the Hauler with 12 Caps. The server found four vehicles including the Perdido buggy.
  - [x] Place a [premade mechanic](progress/20261216-0308-mechanic.jpg) at the bench. Show kit advice and react to installations. Refuse conflicting fleet changes from outdated quotes at either counter. [Shared balance tests](../tests/commerce-host.luau) cover concurrent purchases and price changes.
  - [x] The maintenance counter at E -203 N 55 and the camp ledger fit a fleet kit for 24 Caps or swap for 6. The engine raises top speed to 51 and caravan speed by 12%. The Hauler runs at 40 with two goods per pickup order. Suspension runs at 45 with less roll and tighter steering on uneven ground. [Four freight routes](../tests/garage.luau), [shared purchases](../tests/commerce-host.luau), [handling](../tests/driver-swap.luau) and [crate stacks](../tests/truck-freight.luau) pass headlessly.
  - [x] [Studio runs](progress/README.md) in the starter buggy from Strawn to Last Exit. Engine 56.6s, suspension 63.9s, hauler 71.9s. Fenders and side steps changed with each kit.
  - [ ] Inspect two loaded Hauler crates against the garage, pickup paint, wheel trim and road clearance in Studio.
- [x] 20 Workforce · Give shops local stock, restock conditions and posted buy prices. Test buying supplies before a siege versus saving for vehicle or reactor upgrades.
  - [x] [Four physical counters](../tests/market-stalls.luau) sell ammunition or medkits. Trade shows price, stock, upgrade shortfalls and Shop GPS. A delivery replenishes one unit at its destination and one medkit at Strawn. Winning a siege fills camp medicine and support. [Stock and spending tests](../tests/supply-stock.luau) cover manual and crewed sales, cancellations, concurrent last-box requests in [commerce-host](../tests/commerce-host.luau), and STR5 restore. Prior checkpoint formats remain readable. Check actual counter clearance and prompt visibility in Studio.
  - [x] Offer immediate treatment for 6 shared Caps at Strawn when out of kits. Show the crew who returned and where they went. [Two-player requests](../tests/commerce-host.luau) charge once. [Solo simulations](../tests/solo-orders.luau) ended night two at 69 hull and 6 ammo with either 13 Caps after treatment or 19 after waiting 75 ticks.
  - [ ] Check the treatment buttons on a phone and confirm both clients see the patient return to the same post in Studio.
- [ ] 21 Integration · Compare three solo starts with different job orders. Tune first income, travel gaps, loss recovery and the second night's pressure from those runs.
  - [x] Add two optional return-trip escort stops. M opens the map with a gold diamond and Escort GPS. Meet the caravan within 100 studs for 2 shared Caps per pass. [Host tests](../tests/commerce-host.luau) cover crew overlap, death, range, save/load and unchanged payout. Ideal stock drive to the first point takes 45 of 65 seconds at Last Exit, 124 of 199 at Wattz, 116 of 185 at Sinkhole and 63 of 95 at Dead Letter.
  - [x] Show one to four named drivers inside the moving caravan. Seat the [existing crew mesh](../tests/caravan-seat.luau) in the actual pickup. The front passenger watches nearby escorts. [Rider tests](../tests/caravan-riders.luau) cover slopes, revised assignments, range and teardown. [Server tests](../tests/caravan.luau) cover same-trip crew changes without restarting movement.
  - [ ] Check steering wheel, glass, floor and roof clearance from a second pickup at highway speed in Studio. Check the head turn, stream-out and a restore with a different crew.
  - [ ] Time a real pickup run after dispatch and check both escort markers and controller use in Studio.
  - [x] Simulate three starts. Water pays 6 Caps after 104 production ticks. Gate and factory pay 9 after 116. Travel and menus excluded.
  - [x] Keep the agreed Caps and return time visible on the county map and ledger. Notify the crew at unloading. A new dust delay applies only to a future dispatch.
  - [x] Track loaded pickups independently of buyer directions. Show the driver or return timer and reject stale sale and cancellation requests after a load changes.
  - [ ] In Studio, disconnect the driver and have another player recover the delivery. Verify both pickup homes, blocked returns and GPS after recall.
  - [x] Show goods, water and ore in both pickup beds and on the automated caravan. Check [clearance and swaps](../tests/truck-freight.luau), [same-ETA restore](../tests/caravan.luau) and [full stores](../tests/garage.luau).
  - [ ] Inspect the three loads from road level and check the map on a phone during turnaround.
  - [x] Offer first trade on days 1–3 without overriding siege alerts or active jobs. Guide crews from the defense pump to the desk, then to the workshop, staffing, Last Exit taxi or fastest open goods buyer. The [desk shortcut](../tests/ledger-client.luau) only changes navigation. Players approve spending separately.
  - [x] [Four solo openings](../tests/solo-after-siege.luau) through first defense, freight and medicine cover a clean win, waiting for recovery, transferring a guard and resuming a paused shift. Real movement and combat timing still need Studio.
  - [ ] Check treatment with R3 beside the desk with X. Verify first-sale scrolling and map return on controller and phone.
  - [x] Track the Last Exit taxi and relay in sequence and resolve the Wattz turn loop. All four buyer routes complete in tests/first-travel. Ideal driving times range from 60 to 165 seconds. Physical clearance still needs playtesting.
  - [x] [Three solo openings](../tests/solo-orders.luau) at two breaches per night. A second gate saved 12 hull by night two. Extra workshop labor saved 12 ticks on shipment two. Water paid 6 Caps after 104 ticks versus 9 after 116 for goods. Preserve these opening tradeoffs until a timed playthrough covers travel and loss recovery.

### 3 · Factions remember

- [ ] 22 Writing · Reconcile [name candidates](NAMES.md) with map scale, signs and spoken directions. Migrate display text across map, prompts, ledger, subtitles and signs together. Keep old aliases searchable.
  - [x] Use the seven local crew names in the ledger, ballots and opposition messages. Keep charter names alongside them. Use district names on GPS and preserve short map labels.
- [x] 23 Integration · Persist reputation independently of alliance status. Explain each change, preview thresholds and provide recovery through work. Round-trip old saves before introducing new fields.
  - [x] District relief in Allies gives each cleared crew 1 trust. Send 1 good for another point. Spend 2 for up to 12 hull or keep 3 for +1 hull per win. Rival signatures suspend relief. [Seven-crew and STR1 through STR4 tests](../tests/relations.luau).
- [x] 24 Workforce · Tie standing to contracts, visitors and prices. Preserve exclusions, SPECIAL ordering, four-ally limit and Wattz-first water buyout. Verify reversed order too.
  - [x] [Two Studio clients](../scripts/pact-qa.luau) on `eb6cdb5` blocked the reverse signing order. Wattz followed by Sinkhole raised a 10-Cap water booking to 20. Restoring the pact brought back the watch posts and robot.
  - [x] Rotate the Ranger and Sinkhole jackpot among open buyers from day 3. Trade shows today's route, the safety requirement and tomorrow's projection. Counter signs show bonuses on new loads. [Market tests](../tests/enterprise.luau) cover all 16 route combinations. [Server checks](../tests/commerce.luau) compare the signs with the payout for a caravan already on the road.
  - [x] Require current freight quotes for all six pickup and caravan orders. Reject stale clicks after crew changes, deliveries and restores before taking cargo. [Desk tests](../tests/ledger-client.luau) and [shared orders](../tests/commerce-host.luau).
  - [ ] Verify both clients see the new buyer and counter sign when a siege ends during a shipment. Check readability at each market.
  - [x] Show all six [paired faction benefits](../tests/pacts.luau) before and after signing. Preview [lost repair aid, shipment premiums and market discounts](../tests/pact-impact.luau). Allies opens at the pending pact with a countdown. A change to projected losses cancels the vote. [Desk checks](../tests/commerce.luau) include unchanged terms, restored alliances and approval by a majority.
  - [x] Work forecasts how many allied arrivals and cistern settlers can join after a win. Show bed and water shortages and warn if settling consumes the last exportable water. Test the four-person intake and twelve-resident cap in [ledger-client](../tests/ledger-client.luau).
  - [ ] Check the longest pact preview on a phone and verify ballot changes with two clients in Studio.
  - [x] At trust 3, each crew saves the camp 1 Cap per purchase at its preferred friendly market. Two sponsors keep the same price. Allies shows when calling for repairs will end the discount. The ledger, GPS and counter use the same server price and shared stock. [Sponsor tests](../tests/trust-prices.luau) cover all seven crews, rivals and restore.
  - [ ] In Studio, have one player hold Buy while another spends the last sponsor’s trust on repairs. Verify that the higher price requires a fresh hold and both players see the new quote. Check sold-out GPS and map text on a phone.
  - [x] Rotate one premade buyer at Strawn among eligible crews. Matching shipments earn 3 extra Caps at trust 2 or 5 at trust 3. [168 quotes](../tests/visiting-orders.luau), [roster](../tests/workforce.luau) and [two-player desk](../tests/commerce-host.luau) tested offline. Review visitor position in Studio.
- [ ] 25 Actors + Writing · Give each allied crew a recognizable camp station, short ambient exchange and a reaction to a failed defense.
  - [x] Each faction brings a crew member in its colors and a distinct premade fixture. [Workforce checks](../tests/workforce.luau) cover coalition changes and removal. [Seven guard and dispatcher exchanges](../cab/WatchLines.luau) now change for 75 seconds after a defense fails. These are captions only. [Radio checks](../tests/watch-radio.luau) cover range, combat interruption, restore, repeats and stream cleanup.
  - [ ] Review caption readability and occlusion in Studio at the four possible watch posts. Check the closest post from the ledger and from the south road.
  - [x] [Watch signals](../tests/workforce.luau) follow the ordered lane during a siege. When the watch diverts, militia point and allies signal toward the actual approach for 1.15 seconds. [Server tests](../tests/commerce-host.luau) check which approach receives the cue and when it clears. Check nearby fixtures during turns in Studio.
  - [x] [Allied camp crews](../tests/workforce.luau) check radios and lower their heads after a failed defense. Stagger by post and use server time to avoid replaying on stream-in.
- [ ] 26 Integration · Give each district a dilemma with a visible later consequence. Work through these in order.
  - [x] Animate the existing models for 21 return-visit roles across seven districts. At trust 3, nearby staff nod once per approach. Rival crews turn away instead. The marshal signals drivers and the Dock 03 operator rests once the priority queue empties. [Motion and cleanup tests](../tests/district-staff.luau) use the actual Scrapper kit.
  - [x] [Twelve staff posts](../tests/district-relief.luau) across seven districts offer local relief. Recheck range and faction at purchase. Eleven premade character appearances cover those posts, including the [Webb examiner](progress/20261216-0317-pilot.jpg) and [Wattz operator](progress/20261216-0317-operator.jpg). Test the close-up appearance, fallback and cleanup in [district-look](../tests/district-look.luau).
  - [ ] In Studio, test K and D-pad left after each outcome, including an absent ward after choosing camp dressings. Verify only the local crew accepts aid.
  - [ ] Review gesture timing, wrist and prop clearance, and approach sightlines in Studio. Compare the same crew before and after spending trust and signing a rival pact.
  - [x] After Mercy Run, vote at the Strawn ledger under Allies. Extra dressings at camp cut recovery from 75 to 45 seconds. Stocking the ward returns one injured resident after each win and adds a medic and patient to San Saba. A majority locks the plan into STR8. [Rules](../tests/dressings.luau), [voting and restore](../tests/commerce-host.luau) and [clinic changes](../tests/mission-path.luau) passed headlessly.
  - [x] After Back Order, the crew votes under Allies at Strawn. Repairing the line cuts two seconds from future shifts, with a three-second minimum. Priority freight pays 8 extra Caps on each of the next three new goods shipments to Wattz. A Hauler counts once. Cancellation keeps the order. Existing loads keep their price. The dock displays line equipment or the remaining crates. [STR9 and order tests](../tests/wattz-orders.luau), [concurrent ballots](../tests/commerce-host.luau) and [dock checks](../tests/outlet-path.luau) passed headlessly.
  - [x] Ground Crew can rescue two survivors within water and bed limits or cut kit prices to 14 Caps and refits to 3. Each waiting survivor earns one Scrap per victory. [Outcomes](../tests/webb-decision.luau) and [H3](../tests/webb-path.luau).
  - [x] Dead Air majority vote assigns Phantom to caravan traffic (+1 safety up to 4) or advance warnings (all lanes visible 8 seconds earlier relative to deployment). [Relay tests](../tests/phantom-decision.luau) and [courier or lookout](../tests/phantom-path.luau).
  - [x] After fitting the Governor, route Perdido output to the workshop (one Scrap saved per paid shift) or No. 6 (one less hull damage per breach, two with the paid reactor, minimum damage one). [Decision](../tests/perdido-decision.luau), [handoff](../tests/governor.luau) and [refinery crews](../tests/ordo-path.luau).
  - [x] After Last Exit opens, vote for the freight lane (+20% automated caravan driving speed) or race circuit (+10% top speed on all four vehicles). [Shipment timing](../tests/loop-decision.luau), [fleet handling](../tests/driver-swap.luau) and [crew placement](../tests/comanche-path.luau).
  - [x] Last Fare opens a vote on a water contract (+4 Caps per new water shipment after the Wattz buyout if active) or a public cistern (+1 resident per win with free beds and water). [All 128 district combinations](../tests/sinkhole-decision.luau), [voting](../tests/commerce-host.luau) and [water desk](../tests/sinkhole-path.luau).
  - [ ] Visit the Sinkhole canopy in Studio. Check access to the van and freight lane for both crews and compare the ledger quote with a delivered water shipment.
  - [ ] Drive the interchange in Studio after each choice. Check sightlines at the start, pit lane and unloading stripe, then compare dashboard speeds and dispatch times.
  - [ ] Verify the Governor handoff in Studio with one player at the refinery and another at Strawn. Compare signs, crew placement, queue prices and hull loss on both paths.
  - [ ] Visit Phantom after both decisions in Studio. Confirm the courier and patrol clear the route and the first siege countdown remains visible for all players.
  - [ ] Inspect Webb H3 after both choices in Studio and check returning saves with waiting crew.
  - [ ] Visit Dock 03 after both outcomes in Studio. Check the scale, operator, order count and pickup access. Compare the two choices in a timed run.
  - [ ] Check clinic signs, cot placement, voting on mobile and post-siege staffing during an isolated Studio run.

| District | Crew decision | Visible return visit |
|---|---|---|
| San Saba | Reserve dressings for camp or stock the ward | Updated clinic signs or a staffed ward and occupied cot |
| Wattz | Repair the production line or take three priority orders | Operator and line controls or a shrinking queue at Dock 03 |
| Webb | Use the W19 recorder to find two crew or salvage parts | H3 investigation and evacuees or mechanic and service van |
| Phantom | Relay caravan calls or warn the camp | Freight courier or tower lookout with radio patrol |
| Perdido | Feed the works or divert output to No. 6 | Scrap sorters and cheaper shifts or guarded fuel reserve and hull protection |
| Interchange | Open a trade lane or keep the circuit running | Freight loaders and faster caravans or a race crew and faster player vehicles |
| Sinkhole | Honor a water contract or open the cistern | Freight clerks and sealed cases or a public tank and travelers |

- [x] 27 Writing · Test first meeting, unfinished work, success, rival, alliance, loss and recovery lines. Remove directions to missing props. Vary repeat visits without hiding objectives.
  - [x] [Seven district conversations](../tests/district-talk.luau) respond to the current decision, pact standing, an overrun and the first win afterward. [Private replies](../tests/talk-private.luau) advance separately for each player. The east key booth, Dock 03 pickup and Last Exit relay now take priority over unrelated directions.
  - [ ] Verify legibility on mobile and gamepad in Studio, especially the radio names and longer replies.
- [ ] 28 Integration · After the loop works, prototype character/class and founding group selection. Raiders, settlers, religious community, traders and soldiers need different starts. Leave the opening cutscene until the story and routes settle.

### 4 · Art, evidence and release

- [ ] 29 Actors · Inspect one source character in Blender. Check normals, eye and mouth surfaces, wrist orientation, thumb side, skin weights and scale before copying fixes to the rest.
  - [x] Replace the duplicate courier at Last Exit and Sinkhole with the [dispatcher and clerk](progress/README.md#december-16-2026---347-am-pacific---freight-staff). Check both and a [medical candidate](rocketbox-body.json) in Blender. Rest-pose checks cover eye and lip surfaces, hands, scale, weights and normals. Side lighting and motion review remain open.
  - [x] [Inspect Kit and replace the fused right glove](progress/README.md) on a separate local rig. Reimport and verify both poses. The earlier rig is retained for comparison.
  - [x] Rebuild Kit from the Tripo source with paired gloves, a revised face and toned-down chest plate. Wire the [right-hand greeting](progress/20261216-0419-kit-offline.jpg) into the streamed guide. [Motion](../tests/kit-motion.luau) and [cleanup](../tests/guide-budget.luau) tests cover re-entry, rest and stream-out.
  - [ ] Verify Kit at Strawn under game lighting. Check the sleeve at the elbow, shoulder silhouette, neck and face from both sides, and verify her talk prompt during the wave.
  - [x] [Source ten premade NPCs and check idle deformation offline](progress/README.md). Local files in `build/npc-stock-20261216/Cast`.
  - [x] [14 more people, two robots and a fox](NPC-SOURCES.md) downloaded. Blender motion checks passed. Keep existing actors until the Studio import trial.
  - [x] Download seven realistic [Rocketbox civilians](NPC-SOURCES.md#rocketbox-civilians), isolate their casual clothing and check both hands during idle, walk and talk in Blender.
  - [x] Download six more [Rocketbox professions](NPC-SOURCES.md#profession-rigs) and three [animated enemy candidates](NPC-SOURCES.md#creature-candidates). Blender checked 42 creature clips. Studio review pending.
  - [x] Give Sinkhole’s attendant the premade chef mesh with idle and talk. [Offline preview](progress/20261216-0344-attendant.png).
  - [x] Download and convert [12 profession rigs](NPC-SOURCES.md#profession-rigs). Blender reopened all twelve with both hands weighted and 40 embedded textures across the set. Motion and Studio review remain open.
  - [x] [Medic at recovery](progress/20261216-0300-medic.jpg) uses the downloaded medical uniform and animated greeting. Checked patient counts, visit reset, release and fallback headlessly. Verify alongside the recovery prompt in Studio.
  - [x] [Visiting buyer](progress/20261216-0303-courier.jpg) shows the sponsor, cargo and bonus. Open the quote without dispatching. Checked all seven sponsors, invalidated offers, controller focus, local cargo selection and fallback. Studio check pending.
  - [x] Download [18 field NPCs](NPC-SOURCES.md#field-cast) and check all 18 rigs and eight embedded idles in Blender.
  - [x] Assign the premade farmer to the lead caravan post. Tie his stride to walking distance. Preserve available workers on caravan return and cancel obsolete transfers on checkpoint load.
  - [x] Retarget the farmer's idle and walk in Blender. [Pose previews](progress/README.md).
  - [x] Attach the downloaded flying drone to pact factory posts with idle, production and packing motion. Keep existing sentries on mesh failure.
  - [ ] Review drone clearance and shift changes in Studio. Inspect the driver in motion at Strawn. Retarget remaining human roles and inspect the refinery walker.
  - [x] Pull [30 more premade NPCs](NPC-SOURCES.md#additional-premade-cast) and check them offline in Blender.
  - [x] Route all five wilderness pins to the crate when assembled and show shared Ready or Empty status. A [premade rat](NPC-SOURCES.md#cache-wildlife) forages at stocked crates and flees on approach or collection. Headless checks cover path choice, restocking and stream cleanup.
  - [x] Add four [textured freight merchants](NPC-SOURCES.md#freight-merchants) with supported posts and reactions to sales and restocking. Headless coverage includes all four footprints, streaming and mesh allocation failure.
  - [ ] Trial the four merchants and a roadside animal in isolated Studio. Check wrists, clothing, foot placement, animation transitions and streaming before replacing live actors.
  - [x] Package Andre for the Strawn workshop in Studio. [Offline textured preview](progress/20261216-0151-andre-offline.png) and [mesh checks](../tests/workshop-mesh.luau).
  - [x] [Inspect Andre and sample his original greeting](progress/20261216-0208-andre-greeting.png). The Studio workshop trial turns toward approaching players on foot. [Client tests](../tests/workshop-actor.luau) cover cooldown, turning, seated players and stream cleanup. Review the flagged shading normals in Studio.
  - [ ] Trial the pack dog in isolated Studio. Check paws, scale, turns and follow behavior. Inspect Andre at the workshop in Studio. Check hands, face, scale, clothing and prompt access before enabling the swap outside Studio.
- [ ] 30 Actors · Test that character in [Roblox Avatar Setup](https://create.roblox.com/docs/avatar-setup) as a development avatar, then inspect idle, walk, reach, carry and turn poses in an isolated place. Check the [Roblox Blender plugin](https://github.com/Roblox/roblox-blender-plugin) against the installed version before use.
- [ ] 31 Actors · Compare one licensed premade prop with one original mesh on silhouette, UVs, collisions and time to finish. [TRELLIS.2](https://github.com/microsoft/TRELLIS.2) is an optional remote trial for original references. The local PC has Intel Arc graphics and the official setup needs Linux and an NVIDIA GPU with at least 24 GB.
- [ ] 32 Exploration · Inspect Phantom to Wattz, Perdido, the interchange, Rust-Maw and East Bank on foot and by car. Check surface contact, signage, sightlines and storm visibility against [terrain guidance](WASTELAND.md).
- [ ] 33 Integration · After each visual milestone log 2–4 dated 1280×720 JPGs with build, location, action and visible outcome. Label offline studies separately. Never pass a mockup off as gameplay.
- [ ] 34 Integration · After solo pacing, check split crews, Governor handoff, race, restore, host departure, simultaneous claims, device input, frame time and memory. Use the [historical QA cases](WORK-HISTORY.md) for detail.
- [ ] 35 Integration · Fix blockers, retest and summarize known gaps. Publishing requires a separate decision.

## Boundaries

Use `fresh.project.json`. Keep the nine FLS2 slots and internal keys stable. No terrain pads or road-driven height edits. Reuse inspected art without embedded scripts. Preserve private assets and live places. Keep local QA separate from a running Roblox player. Never upload private project data to a new service as part of a modeling trial.
