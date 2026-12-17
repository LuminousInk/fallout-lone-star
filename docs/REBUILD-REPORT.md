# Rebuild report | owner-only admin flight and playability triage

Branch `fix/terrain-and-loop`, base `ca0d3d0`. Nothing committed, published or edited in the live place.

## Done in this pass

**Owner-only admin flight** for UserId 37486049 (DiegoDZ).

- `src/shared/AdminFlightRules.luau` holds the pure rules: owner check, action allowlist, speed clamp and steps, move clamp and diagonal normalization, lift clamp, and the landing step.
- `fresh/AdminFlight.luau` is the server. Every `AdminFlight` remote request is checked by UserId before any handler runs. Non-owner requests are dropped, and the server logs a warning. The flight loop moves the root by setting its velocity each heartbeat. Toggle off starts a settle that descends at 30 studs per second and releases on a raycast ground hit 3 studs up. If no ground is found within 2000 studs, flight ends where the root is. Death, respawn, character removal and leaving all clear the flight. The chosen speed persists across respawns.
- `cab/AdminFlight.client.luau` builds the HUD only for the owner's client. Desktop keys: V toggles, `[` and `]` change speed, Space climbs and Shift descends. Touch buttons: FLY/LAND, `-`, `+`, UP, DN. Movement uses `Humanoid.MoveDirection`, which covers WASD, thumbstick and touch. Intent is sent at about 20 Hz.
- `fresh.project.json` maps only `src/shared/AdminFlightRules.luau` into `ReplicatedStorage.Shared`. The fresh build did not map `src/shared` at all, so this exposes just that file.
- `fresh/Start.server.luau` calls `AdminFlight.install()` once, after the sky rigs.
- `tests/admin-flight.luau` checks the rules headlessly: every non-owner variant denied on every action, unknown actions, speed and vector validation, lift clamps, and landing convergence.

## Verification status

| Check | Result |
| --- | --- |
| `tests/admin-flight.luau` (Lune 0.11.2) | **Pass.** Run with the pinned binary from a sibling project's `.tools` folder (no download). |
| Full Lune candidate list (83 cases, same list as `scripts/fresh-candidate.ps1`, plus admin-flight) | **83/83 pass** against a disposable place built from this tree. |
| Rojo build of `fresh.project.json` (Rojo 7.7.1) | **Pass.** Written to the scratchpad, not `build/`. |
| `scripts/yard-place` on the disposable build | **Pass** (10,410 yard instances). |
| Live server handler for non-owner remote requests | **Not tested.** Needs a Studio play session with two accounts. |
| Client HUD, mobile layout, safe landing against terrain, respawn cleanup | **Not tested.** Needs Studio. |
| Gamepad controls | **Not implemented.** The HUD has no controller binding. |

Static review found and fixed one defect: speed and HUD state drifted after respawn, and the heartbeat re-sent status every frame for characterless players. Both are fixed in the current code.

## Housekeeping

- `src/server/Session.server.luau` had a whitespace-only diff from the earlier edit tool. It is restored with `git checkout`, so the working tree now holds only the admin flight changes.

## Not done: gameplay rebuild

The request to rebuild all gameplay mechanics for a playable first ten minutes is **not done**. This session has no Studio access, no Rojo or Lune on PATH, and the codebase has 212 files in `fresh/` and `cab/` alone. I did not diagnose the blockers in join, spawn, camera, movement, UI, class selection, gunplay, building, trading, vehicles, enemy AI, waves or saving. Those need live playtests before anyone can name the cause.

Starting points for the next pass:

- `fresh/Start.server.luau` sets `Players.CharacterAutoLoads = false`. Spawn and class selection depend on manual `LoadCharacter` calls. Check that path first, because the handoff reports first spawn as a QA item.
- The entry script that runs in the published place is `fresh/Start.server.luau`, not `src/server/Session.server.luau`. The `src/server` tree looks like an older or parallel server. Confirm which one the published place uses before editing either.
- The handoff notes that live multiplayer is unverified, and that save recovery, physical controls and sustained performance are open.

## Untested items to carry forward

- Admin flight end to end in Studio, including the speed HUD and both platforms.
- Admin flight against the real Humanoid while in vehicles, while down (the revive flow), and during siege or wave teleports, since `Session` and `Siege` move characters with `PivotTo`.
- A non-owner request actually reaching the server remote and being dropped.
- The candidate script `scripts/fresh-candidate.ps1` was not run end to end. It writes to `build/`, which this pass avoided. Its case list was run by hand instead.

## Handoff reconciliation (read in this pass)

Read `Handoff.md` in `C:\Users\diazd\OneDrive\Desktop\Lone Star Handoff 20261216-212031`. It only lists metadata and paths; `Files.csv` was not opened, to keep the private index private. Its suggested QA, all still live-only and untested here:

- First spawn, tutorial dismissal and reopening (J), garage map legibility (H near the armor stand), in `fresh/GarageMap.luau` and `cab/FieldGuide.client.luau`.
- Builder role, first-wave defeat ending the run, save/load in isolated multiplayer.

Not covered by this pass, and no evidence exists: co-op builder, AI, settlement jobs, production, vehicles, upgrades, trading, factions, progression, saving/loading. Each needs a Studio run before any change is justified. Live multiplayer remains unverified.

## Change: no-retry warning before wave 1

`fresh/NextStep.luau` now ends the wave 1 advice with "A lost watch ends the run." Later waves read as before. `tests/next-step-warning.luau` checks the text, that later waves are unchanged for waves 1 to 60, and that an active siege and the first gate still take priority. Related checks (opening-controls, economy-pacts-ui, wave-pacing-50, siege-hud, siege-briefing, commerce-host, fresh, solo-orders, first-travel) passed on a fresh disposable build. Whether the line fits the 52 px strip on a phone is untested. The pump prompt text was left alone because tests pin it.
