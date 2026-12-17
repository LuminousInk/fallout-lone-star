# First 10 minutes punch list

Goal: a new player joins, understands what to do, gets a small win every minute or two, and survives the first siege feeling clever, not lucky. Branch `fix/terrain-and-loop`, written December 16 from the repo only. **No Studio playtest was run for this list.**

Each item is tagged **[repo]** when the repo itself shows it (file or note named) or **[test]** when it is a hypothesis a playtest must confirm or kill. Targets are proposals, not measured values. Order inside each block is priority order.

## Measure first (one Studio pass, 30 minutes)

Record these timestamps from a cold join, solo and then with a second client. They turn "feels slow" into numbers.

| Moment | Proposed target |
| --- | --- |
| Join to first control of the character | under 15 s |
| First control to first scrap in hand | under 60 s |
| First scrap to first fence built | under 3 min |
| First fence to wave 1 start | under 6 min |
| Wave 1 cleared | under 10 min |

Also log client FPS and frame p95 on a real device (see block 6).

## 0:00 to 1:00 | Join and load

1. **Time to first control.** [repo] `fresh/Start.server.luau` builds the home tile out to radius 4 and the oil and market tiles before it sets `Ready`; the arrival card reads "Laying track 1 of 5". Notes record 13 to 16 s terrain generation in Studio. Let the player move once the home tile and spawn area exist and finish the rest behind them. Show real progress, not a fixed card.
2. **First spawn is the least-verified step.** [repo] `Players.CharacterAutoLoads = false`, so spawn relies on `fresh/CrewSpawn.luau`. The handoff lists first spawn as unchecked. Verify spawn point, facing (toward the first objective), and that a failed spawn recovers.
3. **Camera and controls ready on arrival.** [test] Confirm default camera distance, no stuck mouse lock, touch thumbstick visible, and no UI covering the view at spawn.

## 1:00 to 3:00 | Class and charter

4. **Do not gate action behind two menus.** [repo] Beat 1 in `cab/FirstWatch.client.luau` is "Sign on at the Charter Board (pick billet and doctrine)". Offer one card with sensible defaults, a visible Skip, and make the board the nearest and brightest thing at spawn. A returning player should never see it again.
5. **Make the class choice felt in minute one.** [repo] Scout is +3 speed, Guard +25 health, Mechanic +1 scrap per crate. Those are numbers, not moments. Give each class one thing the player can do immediately (the Q ability, or a starting tool) and say so on the card. [test] whether players can tell which class they picked after one minute.
6. **Say what the charter does in one line each.** [repo] Settlers, Traders, Soldiers, Pilgrims and Raiders each change starting scrap or stats (`README.md`). Show the effect before the player confirms.

## 3:00 to 6:00 | Scavenge and build

7. **Point at the next step in the world.** [repo] The First Watch checklist is a 420 by 52 text strip at the top, scaled text with a 9 point minimum. Add a world marker or beam to the next beat, and check the strip is readable on a phone.
8. **First fence must be reachable in about 2 minutes.** [repo] A fence costs 3 scrap and a Settler starts with 2, so one salvage is forced before the first build. Put the first crate in sight of spawn, make its prompt unmissable, and keep the "+scrap" feedback.
9. **Check for blocked prompts.** [repo] `docs/WORK-QUEUE.md` still lists "walk a new player through salvage, first fence, workshop, dispatch and defense" and blocked prompts as open. Do that walk first and record every stall.
10. **Explain the workshop on first contact.** [test] Fence, build and repair choices, plus what a fence does (cuts breach damage by 3, more on its lane), should appear as a short tip the first time it opens.
11. **Keep the control list short.** [repo] The game uses E/F drive and ride, C talk, T desk, J tutorial, H map, Q ability, K relief, R return. Teach three keys in the first 3 minutes and let the J tutorial carry the rest. [test] which keys new players actually find unprompted.

## 6:00 to 10:00 | First siege

12. **Warn about the no-retry rule before wave 1.** *(Partly done: the wave 1 advice line now says a lost watch ends the run; see the report. Phone fit and a pre-start warning at the Pump are still open.)* [repo] A failed wave ends the session with no retry (the Carbon pass notes). Keep that rule, but show it before the first wave and make wave 1 a fair fight for a player who built one fence. [repo] Wave 1 is 3 attackers solo (`fresh/Pacing.luau`, `2 + party + floor(wave/2)`), so the risk is in readability and position, not count. [test] whether a first-time solo player can lose wave 1.
13. **Make the siege readable.** [repo] Studio notes record only the wave 1 flow with scripted inputs. Verify lane indicators, enemy stride animation, hull readout and what the player should do during the fight. A new player should know where enemies come from and what to shoot.
14. **Give the player something to do during the siege.** [test] If fences do all the work, the player watches. Confirm there is a clear action (shoot, mend a fence, use the Q ability) with feedback on each.
15. **A payoff moment after wave 1.** [repo] Round results exist, but the first clear should show what was earned, what it unlocked, and the next goal (a sale, the first freight run, the next district). Do not drop the player into silence.

## Across the whole 10 minutes

16. **Performance on a real device.** [repo] Studio traversal runs record a 66.7 ms median frame and about 2.3 GB client peak. In the four-client siege, three clients averaged about 13 FPS (all sharing one host machine, so this overstates the problem). Retest on separate devices, then on a mid-range phone, before drawing conclusions. Fun dies at 13 FPS.
17. **NPC models in game.** [test] Offline previews of the vendor NPC look right, but nobody has confirmed how the runtime-built NPCs look in Studio. Capture a screenshot of each NPC type near spawn (vendors, staff, patients, crew) and note any T-pose, floating, missing texture or wrong scale. This block needs your screenshots.
18. **Mobile and gamepad.** [repo] Touch and controller rescue inputs are listed unverified. The admin flight HUD has touch buttons but no gamepad binding. Check the first 10 minutes with thumbstick only.
19. **Leaving early must not lose the run.** [repo] Studio uses codes only and the online backup is optional and host-only. A player who quits at minute 8 should come back to something. Confirm the first-session autosave behaviour for guests and hosts.
20. **Admin flight, live.** [repo] Headless rules pass. Still to confirm in Studio: two-account unauthorized request, PC and mobile HUD, landing on real terrain, respawn cleanup, vehicles and revive states. Do this once so it stops being a risk for the later list.

## Suggested order of work

1. Run the measurement pass and the new-player walk (items 7, 9, 12 to 14). They are cheap and name the real blockers.
2. Fix load time and first spawn (1, 2). Everything else depends on the player getting control quickly.
3. Merge class and charter into one card, add the objective marker (4 to 7).
4. Wave 1 readability and the post-wave payoff (12 to 15).
5. Performance and NPC fixes from real captures (16, 17).

This file records no fixes. Add findings under each item and close it with the test or capture that proved it.
