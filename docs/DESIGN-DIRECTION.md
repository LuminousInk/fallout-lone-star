# Design direction | Fallout Lone Star

Handoff for an implementing instance. Written 17 December 2026 from `t3/overnight-integration` at `5a8757b`, using `docs/STUDIO-QA.md`, `docs/FIRST-10-MINUTES-PUNCHLIST.md`, `docs/NPC-UI-REPORT.md` and the code. No new playtest was run for this file.

This is direction, not a spec. Each item says **what to change and why**, and ends with a **done when** you can check. Items are grouped by the design principle they serve. Tags: **[QA]** seen in the Studio pass, **[repo]** visible in code or docs, **[hyp]** a hypothesis a playtest must confirm or kill. Do not trust a [hyp] item until you have watched someone hit it.

Priority: **P1** blocks a good first session, **P2** makes it clearly better, **P3** polish or later.

## Ground rules for the implementer

- One commit per item or tight cluster, headless test where the logic allows, Studio check where it does not. Never rewrite history.
- Keep the local-assets rule, the unpublished experience, the nine save keys and their order, and the no-retry rule on a lost watch. Change how the rule is *communicated*, not the rule.
- Owner is UserId 37486049. Anything owner-only stays validated on the server by UserId.
- Fonts are now monospace and about 5% wider. Any new label must be checked at phone size.
- Record what you verified in `docs/STUDIO-QA.md` under a dated heading. Say plainly what you did not verify.

---

## A. Owner control: flight and the day/night cycle (P1, requested directly)

Today flight is a bare toggle with 10-stud speed steps, and "day" is a switch between the build's fixed 16.40 and noon. The fresh build sets `Lighting.ClockTime` once (`strawn-world/TerrainBuilder.luau:55`) and nothing advances it, so there is no cycle yet to control. The owner wants real control of both.

### A1. Make time a real server system with one owner-controllable clock (P1)
Create one server module that owns the world clock. It advances `Lighting.ClockTime` on a configurable day length, exposes `getTime`, `setTime`, `setRate`, `pause`, `resume`, and replicates the current time and rate to clients. Everything else (waves, lighting, ambience, UI) reads this module, never `Lighting` directly. This replaces the toggle in `fresh/AdminFlight.luau`, and `AdminFlight` becomes a thin owner remote that calls it.
**Done when:** with the module idle the clock advances; `setTime`, `pause` and `setRate` each change it and clients agree within one second; a headless test covers wrap past midnight and a rate of zero.

### A2. Owner day/night panel (P1)
Replace the single DAY button with a compact owner panel: a time slider (24 h, snaps on release), Pause/Resume, a speed selector (1x, 4x, 16x, 60x, Freeze), and one-tap presets: Dawn, Noon, Dusk, Midnight. Show the current in-world time. The earlier "restore the prior clock" behavior becomes an explicit **Return to cycle** button, so the owner is never stuck in a held state by accident.
**Done when:** a non-owner request to any of these is refused and logged as `[AdminFlight] denied`, and every control works on desktop, gamepad and phone.

### A3. Owner control also works from the keyboard and controller, not only buttons (P1)
Keep `N` as the quick toggle (noon and back), add `,` and `.` to nudge time by one hour while held, and give the gamepad a modifier chord (for example hold L3 plus right stick) so the panel is never the only route. List the bindings in the owner's own help line, not the player guide.
**Done when:** every panel action has a non-pointer route, and the hint text does not clip at phone width (it overflowed once already [QA]).

### A4. Smooth flight: acceleration and braking instead of instant speed (P1)
Flight currently sets velocity directly from input. Add short acceleration and deceleration (about 0.25 to 0.4 s), a brake input that stops to a hover, and camera-relative movement so "forward" follows where the owner looks. Keep the server as the authority on position and speed bounds.
**Done when:** releasing input glides to a stop, a brake stops dead in air, and a second owner request cannot exceed `Rules.MAX_SPEED`.

### A5. Speed control that matches how people really fly (P1)
Keep the 10 to 160 range but add a continuous control (mouse wheel or trigger) alongside the 10-stud bracket steps, a "boost while held" input, and four named presets: Survey (20), Cruise (60), Sprint (110), Scout-high (160). Show speed on the HUD as a number, not just a bar.
**Done when:** each preset is reachable in one input and the HUD number matches the server value after a respawn (it must survive respawn).

### A6. Altitude hold and vertical precision (P2)
Add an altitude-hold toggle (release the climb input and stay at that height), a "level off" action, and a slow vertical mode for placing the camera. **Not verified in the Studio pass:** sustained climb and descent, and a landing from high altitude [QA]. Test those first, then build on them.
**Done when:** the owner can hold altitude hands-off, and a landing from the highest reachable height still touches down cleanly.

### A7. Fly-to: jump the owner to a district from the map (P2)
Let the owner pick a district or marker on the county map and travel there at flight speed, or snap with a confirm. It collapses the QA loop (visiting seven districts to check terrain) and doubles as a cinematic tour tool.
**Done when:** choosing a map pin starts travel, the owner can cancel with any movement input, and landing at the destination uses the existing safe-landing logic.

### A8. A photo/cinematic mode for the owner (P3)
Hide the HUD on one key, lock the clock with one key, and allow slow orbit. This is how screenshots for the store page and QA get taken without editing the place.
**Done when:** one input hides all UI including owner panels and restores it exactly.

### A9. Owner allowlist, not a single hard-coded ID (P2)
Move the owner ID into a small server config list so a second QA account can be granted flight for two-client testing, still validated server-side. The two-client denial check is still unverified [QA], so test it with a non-listed account.
**Done when:** a listed account can fly, an unlisted one is denied and logged, and the list lives in one place.

### A10. Flight must never corrupt the game state (P1)
Flight should not count as a player action for waves, freight, salvage, or autosave. While flying: no prompts, no vehicle entry, no fall damage on landing, no capture of the Pump or counter. On death or respawn it clears (already proven once [QA]); extend that to disconnect, vehicle entry and revive.
**Done when:** a flying owner cannot trigger a gameplay prompt, and a headless test asserts state is clean after each exit path.

---

## B. Time of day as gameplay, not only scenery (P2)

The clock becomes a design tool once it exists. These depend on A1.

### B1. Tie the first siege to dusk
A siege that begins as light fades is readable and tense without raising enemy count. Start the day at a fixed morning, so the first watch lands near dusk by default. **[hyp]** whether this makes wave 1 easier to read; the camera missed most attackers in daylight already [QA], so test it before committing.

### B2. A readable day structure for the player
Give the player a simple rhythm: Day = salvage, build, trade; Dusk = prepare; Night = siege. Show it as a small clock or sun icon in the HUD with the next beat labelled. It replaces a lot of explanation.

### B3. Lighting that helps the siege read
Warm light at the Pump and lane markers at dusk, enemies with a rim glow or bright eyes, and lanes lit when attackers approach. Visibility is a gameplay feature here, not decoration.

### B4. Night must stay playable on a phone
Set a minimum brightness floor and test it on the phone emulator. Dark scenes are the first thing that fails on small, dim screens. **[hyp]**

### B5. Save and restore the clock with the camp
Store the in-world time with the camp save (without changing the nine save keys' order, add it inside an existing record or version it). A returning player should not always wake at the same hour.

---

## C. First minute: respect the player's time

### C1. Let the player move as soon as the spawn area exists (P1)
Already done for the yard apron. Next: show real streaming progress for the remaining tiles, and stop gating anything the player can do on the far tiles. **[QA]** Cold join reached character availability at 2.8 s in the scripted run, but human timing is unmeasured.

### C2. Measure a real first-time player once (P1)
All QA times were scripted. Run three people who have never seen the game, no coaching, and record where each stops. Nothing below ranks higher than what these three show.

### C3. One screen to start, never two (P1)
The charter card now offers defaults and Skip. Keep that, and make sure a returning player skips it entirely and a quitter who rejoins is never asked again.

### C4. The first objective is the nearest, brightest thing (P1)
The amber beam now guides beats. Add a screen-edge arrow when the target is off-screen, and test that it never overlaps a button on a phone.

### C5. Fade the guidance as skill grows (P2)
Beam and strip are for beat one to three. Reduce them once the player completes a beat without help, so veterans are not nagged and newcomers are not lost.

### C6. Teach three keys, not ten (P2)
E, C and Q teach the first loop. Defer T, J, H, K and R to the moment each becomes useful, each introduced by a single line the first time it matters.

---

## D. Make the loop legible (core game feel)

### D1. Give the siege a verb (P1)
In the QA run the avatar stood at the Pump, did not fire, repair or use Q, and the watch still held [QA]. That is a lesson, not a win. Decide what the player does during a siege (mend a fence, aim a weapon, call a reinforcement) and give each action immediate sound, motion and a number that moves.

### D2. Let a first-timer feel they could have lost (P1)
Wave 1 survived unaided with a single fence [QA]. Keep the no-retry rule honest by making a no-action player lose a lane's worth of hull and a wise player lose none. The aim is *earned*, not lucky.

### D3. Show where enemies come from, in the world (P1)
Lane timers are readable [QA], but the camera missed most attackers. Add lane arrows on the ground, a short camera pull or pan on spawn, and a distinct sound per lane.

### D4. Hull and fence state at a glance (P2)
Show hull as a bar tied to the Pump, and fence state on each fence, both visible while looking at the lane. Avoid making the player read a corner strip mid-fight.

### D5. Feedback on every action (P2)
Every build, repair, deposit and pickup needs the same three things: a sound, a small motion, a number. The punchlist already asks for "+scrap" feedback; extend it everywhere.

### D6. A payoff card that points forward (P1)
Done for wave 1 (earned, Wave 2 unlock, next goal). Add: one line on *why* the player won or lost, and a single suggested next action. After a loss, state what was lost and what carries over.

### D7. Stop the strip overlapping the last breach (P1)
The First Watch strip suggests spending before wave 1 and overlaps the last breach on clear [QA]. Hide or collapse it for the duration of combat.

---

## E. UI: clarity over atmosphere

### E1. Audit every label for the wider font (P1)
The monospace font clips unwrapped labels. Sweep Charter, Ledger, Guide, map, desk, GameOver and owner panels at desktop and phone-landscape widths, fix with wrapping or scaling, and add a test that fails when a label overflows its parent.

### E2. Fix phone landscape layout collisions (P1)
The Roblox tool bar crowds the lower register and guide buttons, and map labels are small [QA]. Reserve a safe band at the bottom, enlarge map labels to a readable minimum, and keep every touch target at 44 px or more.

### E3. Portrait phone (P2)
Not verified [QA]. Either support portrait properly or show one clear "rotate to landscape" screen. Decide, then do one well.

### E4. Controller parity for every menu (P2)
Every panel, including owner panels, must be reachable and closable with a controller. Walk each one with the thumbstick only.

### E5. Keep phosphor style, protect contrast (P2)
The Pip-Boy theme recolors aggressively. Check map pins, bars and warnings still carry meaning (amber for warning, red for danger) and meet a readable contrast against the dark green. Use the `NoPhosphor` attribute for anything that must keep its own color.

### E6. One visual language for warnings (P2)
Pick one treatment for "this can end your run": same color, same icon, same place. The no-retry warning, low hull and a lost fence should look related.

### E7. Reduce text per panel (P2)
The guide, charter and ledger are dense. Apply a hard budget (about 40 words per card, progressive reveal for the rest) and move reference content behind a "more" control.

### E8. Accessibility baseline (P2)
Text-size setting, a reduced-flash option, colorblind-safe lane colors (never only red vs green), and subtitles for any spoken guide line.

---

## F. World and characters

### F1. Get three views of every NPC type (P1)
QA covered yard, crate and workshop figures only. Capture each NPC type from three angles in each district and log T-pose, floating, sinking, scale and texture issues. Armored figures looked mottled; confirm before any change.

### F2. Real R15 rigging for the cast (P2)
The current actors are baked vertex clips, not R15 rigs. This needs Studio Import 3D and Avatar Setup by hand. Plan it as its own milestone, one character end to end first (import, rig, animate, hip height, accessories), then repeat.

### F3. One proportion standard (P2)
Keep `cab/Rthro.profiles` as the single source of body proportions. Any new NPC goes through it. Tune the guesses (head x1.12, width x1.06) from screenshots, not from taste.

### F4. Make districts distinguishable at a glance (P2)
Each district gets one silhouette, one color accent and one ambient sound, so players navigate by feel and not only by the map.

### F5. Reduce visual noise near the first objective (P3)
Props and wreckage near the yard should frame the objective, not compete with it. Use a clear sight line from spawn to the first crate.

### F6. Resolve the five terrain failures (P1 for the map owner)
`airstrip`, `city-blocks`, `dry-jack`, `lime-works` and `saddle` still fail. They are real geometry invariants (runway slope, alley height span, foundation, approach grade, sightlines). Fix the terrain, not the test. `lime-works` reports that `Strawn.LimeWorks` is missing, so confirm the district is actually in the fresh place first.

### F7. Finish the missing workshop and counter content (P1)
The server reports missing `WorkshopPayload`, and `CounterStock` and the supplied workshop package are absent from this checkout [QA]. The camp lot and service counter are unverified. Locate the package or rebuild the content, then verify in Studio.

---

## G. Co-op and persistence

### G1. Test two real clients end to end (P1)
Not verified [QA]: two-client join timing, shared dungeon entry and reload, and non-owner denial on the server log. Do this before any other co-op work.

### G2. Give each role a moment in minute one (P2)
Scout, Guard and Mechanic differ by numbers. Give each one immediate, visible thing: a faster first fetch, a sturdier hold at the Pump, a cheaper first fence. Confirm players can name their role after one minute **[hyp]**.

### G3. Make a second player's arrival matter (P2)
A joiner should see what the first player built and get a clear, small job on the next beat, not an empty tutorial.

### G4. Leaving early never loses the run (P1)
Confirm autosave for guests and hosts at minute 8. Show a short "saved" confirmation. Keep the code and online backup, but make autosave the default expectation.

### G5. Host handoff in plain language (P3)
When the host leaves, the next player gets a notice. Check the wording against a non-technical reader.

---

## H. Performance and trust

### H1. Set and hold a frame budget (P1)
Desktop reads about 53 to 57 FPS with 24 to 30 ms p95; the iPhone 17 Pro emulator read 55 to 60 FPS [QA]. These are emulator numbers on one machine. Test a real mid-range phone and a real low-end PC, and set a floor (for example 30 FPS p95 under 40 ms). Fail a build that misses it.

### H2. Reduce terrain generation cost (P2)
Sampling took 7.30 of 15.63 s in the isolated run and earlier smaller-bucket attempts did not help [repo]. Look at amortizing generation across frames and caching, not micro-tuning.

### H3. Memory ceiling (P2)
Studio traversal recorded about 2.3 GB client peak [repo]. Define a memory target for a phone, then measure on one.

### H4. Instrument once, keep it (P3)
The QA run used a temporary LocalScript for FPS and p95. Turn it into an owner-only, off-by-default debug overlay so timing is reproducible, with the same sampling method.

### H5. Make failures kind (P2)
A failed spawn, a missing asset or a failed save should say what happened and what the player can do. One unavailable content ID is still logged [QA]; resolve it or silence it with a fallback.

---

## I. Process and QA discipline

### I1. Put the Studio QA loop in one script (P2)
Building the disposable place, opening it, and running the same timed route should be one command, so the next instance can repeat the QA in minutes.

### I2. Add the missing tests to the candidate run (P2)
`scripts/fresh-candidate.ps1` runs none of the ten previously failing tests, which is why recent runs stayed green. Apply the listed harness fixes in `docs/T3-GAMEPLAY.md`, then add them.

### I3. Keep a living "not verified" list (P2)
`docs/STUDIO-QA.md` already has one. Treat it as a backlog: nothing leaves it without evidence.

### I4. Watch real people, then rank (P1)
After C2, re-rank this entire file. Items nobody hit should fall to P3.

---

## Suggested order

1. **Owner control (A1 to A5, A10).** It is directly requested and every later QA pass gets faster.
2. **Fix what blocks a first session:** F7, G1, G4, D1 to D3, D7, E1, E2, H1.
3. **Watch three newcomers (C2, I4)** and re-rank.
4. **Clock as gameplay (B1 to B5)** once the clock is stable.
5. **Characters, terrain and polish (F2, F3, F6, rest of E)** as separate milestones.

## Open decisions for Diego

- Should the owner panel stay owner-only, or should "time of day" ever be a public setting (for example the host picks a start time)?
- Does the camp save store time of day, or does every session start at a fixed morning?
- Portrait phone: support it or require landscape (E3)?
- Should siege timing follow the clock (B1), or stay on its own pacing?
