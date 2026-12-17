# Codex handoff | Studio verification and first-ten-minutes implementation

For an agent with computer use on Diego's Windows machine. Work in this worktree only: `C:\Users\diazd\Documents\Codex\2026-12-14\attaching-fallout-lone-star-v3-complete\t3-integration`, branch `t3/overnight-integration`. Never edit the sibling `rebuild` checkout (Claude Desktop may be using it). No Roblox publishing, no live place edits, never touch `D:\CodexBackups`, `.private`, existing `build/candidate-*` folders or other `.rbxl` files. Pushing to `origin t3/overnight-integration` is allowed (Diego authorized it); do not push to `main` or `fix/terrain-and-loop`. Keep FLS2 `Slots[1..9]` order, local assets only (no Roblox store assets as runtime dependencies), and terrain invariants.

## State of the branch

Built and tested headlessly only; **nothing has been seen in Studio**. Lune 0.11.2 and Rojo 7.7.1 are at `C:\Users\diazd\Documents\Codex\2026-12-13\fallout-lone-star-roundhouse\.tools` (prepend to PATH). `build/` data files (yardlist.luau and friends) are gitignored and were copied into this worktree; if they are missing, copy them from the `rebuild\build` folder. Compile check of all 518 Luau files passes. Test status: everything passes except the five terrain tests `airstrip`, `city-blocks`, `dry-jack`, `lime-works`, `saddle`.

Disposable place: `rojo build fresh.project.json -o <temp>\raw.rbxl`, then `lune run scripts/yard-place <temp>\raw.rbxl <temp>\RigQA.rbxl`. Open that single copy in Studio so no `.rbxl.lock` collides with another session. Tests: `lune run tests/<name> <temp>\RigQA.rbxl`. Commit after each verified slice with the trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` or your own, never rewrite history.

## What changed that has never been seen in a live session

1. **Owner admin flight and debug day** (`fresh/AdminFlight.luau`, `cab/AdminFlight.client.luau`, `src/shared/AdminFlightRules.luau`). Owner is UserId 37486049 only. Keys: V fly, N day/night, `[` `]` speed, Space/Shift climb/descend. Gamepad: Select fly, L3 day, bumpers speed, A/B climb/descend while flying. Phone buttons: FLY/LAND, `-`, `+`, UP, DN, DAY.
2. **Rthro-fit NPC proportions** (`cab/Rthro.luau`, `WorkerMesh`, `WorkshopMesh`, `TripoContacts.client`). Models are baked vertex clips, not R15 rigs.
3. **Pip-Boy phosphor UI** (`cab/AmberUI.luau`, `cab/PipBoyTheme.client.luau`). A `NoPhosphor` attribute on a ScreenGui opts out.
4. **First-watch warning** (`fresh/NextStep.luau`): wave 1 advice now says a lost watch ends the run.

## Task A | Verify in Studio, record results, fix what breaks (highest priority)

Take screenshots into `docs/qa/` (new folder) and write findings into `docs/STUDIO-QA.md` with a pass/fail line per item. Fix defects you can fix and re-run the headless tests.

1. **Cold join timing.** Record join to first control, first control to first scrap, first scrap to first fence, first fence to wave 1 start, wave 1 cleared. Targets in `docs/FIRST-10-MINUTES-PUNCHLIST.md`.
2. **First spawn.** `Players.CharacterAutoLoads = false`, spawn depends on `fresh/CrewSpawn.luau`. Check spawn point, facing, camera distance, mouse lock, and that a failed spawn recovers.
3. **Flight.** As DiegoDZ: V toggles, speed steps, climb/descend, safe landing on terrain, N day then N again restores the previous clock, death and respawn cleanup, no flight left on after respawn. Then with a second account (Studio Test, 2 players): confirm its Toggle/Speed/Move/Day requests are refused and the server logs `[AdminFlight] denied`. Check the HUD on a phone emulator (Studio device emulator) and that the hint text is not clipped.
4. **UI.** With the Pip-Boy theme: open the Charter, Ledger, Field Guide (J), map (H), desk (T), GameOver. Look for clipped labels from the wider monospace font, unreadable colors, or elements recolored wrongly. Check phone emulator and controller layout.
5. **NPCs.** Screenshot every NPC type near spawn and in each district (vendors, staff, patients, crew, guides) from 3 angles. Note T-pose, floating, sinking, wrong scale, missing texture. Proportions come from `cab/Rthro.profiles`, adjust those constants if they look wrong.
6. **Wave 1.** Can a first-time solo player lose it? Are lane indicators, hull readout and enemy motion readable? Record what the player does during the siege.
7. **Performance.** Client FPS and frame p95 near spawn and during wave 1, in Studio and the phone emulator.

## Task B | Implement from `docs/FIRST-10-MINUTES-PUNCHLIST.md`, after A

Do these in order, one commit each, each verified in Studio plus a headless test where the logic can be tested without Studio. Do not start a slice you cannot verify.

1. Let the player move once the home tile and spawn area exist and finish the other tiles behind them; show real progress (item 1).
2. One charter card with defaults and a visible Skip; show each charter effect before confirming (items 4 to 6).
3. A world marker or beam to the next First Watch beat (item 7).
4. A pre-start warning at the Pump that a lost watch ends the run, fit for a phone (item 12).
5. A payoff card after wave 1 clears: what was earned, what it unlocked, the next goal (item 15).

## Not to do

- No publishing, no `main` or `fix/terrain-and-loop` pushes, no place edits other than your disposable `RigQA.rbxl`.
- Do not try to fix the five terrain tests unless Diego asks, they are the terrain invariants.
- Do not claim anything works without a screenshot or test output. Put untested items under `## Not verified` in `docs/STUDIO-QA.md`.
