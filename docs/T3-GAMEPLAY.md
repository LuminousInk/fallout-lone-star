# T3 gameplay review | regression tests and exact fixes

Branch `fix/terrain-and-loop`, base `ca0d3d0`, reviewed December 16 with Claude Desktop's uncommitted admin flight work in the tree. Only new files were written: `tests/t3-*`, `tests/t3-helpers/` and this document. No shared file was edited, nothing was committed, pushed or published.

## How these were run

Lune 0.11.2 and Rojo 7.7.1 are not on PATH. The pinned binaries were used from the sibling project's `.tools` folder (`...\2026-12-13\fallout-lone-star-roundhouse\.tools`). A disposable place was built outside the repo: `rojo build fresh.project.json`, then `lune run scripts/yard-place`. Place-based tests take that file as the second argument.

## Baseline sweep, every file in `tests/`

On the tree with the admin flight work: 187 pass, 10 fail. The same failures reproduce on a clean `git archive HEAD` export, so none come from the flight work.

| Test | Cause | Gameplay impact |
| --- | --- | --- |
| `relations` | Stale expectation. A new camp starts with 1 guard (`Enterprise.luau:104`), so a win repairs 4 hull (3 per guard plus 1 for trust 3). The test expects 3. | None. The game behaves as designed. |
| `county-drive`, `deadweight`, `maw-stream` | Stale harness. `tests/helpers/stop-registry.luau` runs a slice of `Start.server.luau`, which now uses a `highways` local defined earlier (`Start.server.luau:39`). The slice sees `nil` and `Signs.routeFive` fails. | None. The real server defines `highways`. |
| `field-jobs` | Stale harness. The test extracts `prompt()` from `Loop.luau`, which now uses `byModel` and `fall`, both defined outside the extracted text. | None. |
| `airstrip`, `city-blocks`, `dry-jack`, `lime-works`, `saddle` | Terrain geometry. Runway slope 0.19, Sinkhole alley height span 9.0 (limit 8), shop foundation, Webb approach too steep, ridge hides motel from road 13. `lime-works` also reports `LimeWorks is not a valid member of Strawn`, so that district may not be in the fresh place. | Possible. These are the terrain invariants the handoff asks to keep, so they need a terrain owner, not a test edit. |

`scripts/fresh-candidate.ps1` runs none of the ten, which is why the 82/83 candidate runs stayed green.

## Fixes for shared files (not applied, another editor owns the tree)

1. `tests/helpers/stop-registry.luau`: after `env.root, env.cfg, env.ground = root, cfg, ground` add `env.highways = table.clone(cfg.roads)`. This restores `county-drive`, `deadweight` and `maw-stream`.
2. `tests/field-jobs.luau`: before `local bind = luau.load(source ...)` add `jobsEnv.byModel = {}` and `jobsEnv.fall = { over = function() return false end }`. This restores `field-jobs`.
3. `tests/relations.luau:23`: change the expected hull to 64, and the next line to 76 (63 plus 12 becomes 64 plus 12), or set `t.militia = 0` before the win to keep the old numbers. Decide which the design wants.
4. Add `county-drive`, `deadweight`, `maw-stream`, `field-jobs`, `relations` and the `t3-*` cases to the `$cases` list in `scripts/fresh-candidate.ps1` once 1 to 3 land.
5. **Done on `t3/overnight-integration`, untested in Studio.** Owner debug day. Add `Day` to `Rules.ACTIONS` in `src/shared/AdminFlightRules.luau` (owner-only like the rest), a server handler in `fresh/AdminFlight.luau` that sets `Lighting.ClockTime = 12` and `Lighting.TimeOfDay` lock, and a `DAY` button next to FLY in `cab/AdminFlight.client.luau`. The fresh build sets `ClockTime = 16.4` once in `strawn-world/TerrainBuilder.luau:55` and nothing else advances it, so "permanent day" is a toggle between that and 12, not a cycle to stop. `tests/admin-flight.luau` should gain a non-owner-denied case for `Day`.

## Regression tests added

| File | What it proves |
| --- | --- |
| `tests/t3-economy-fuzz.luau` | 200 seeded random sessions (about 14,000 turns) of jobs, production, trade, vehicle and repair actions plus wave begin and loss. After every turn stock, roster, caps, hull and fences stay legal. 1,369 save codes round trip byte for byte. A fallen yard (hull 0) refuses begin, build and repair. Hostile and non-string save codes are rejected without an error. |
| `tests/t3-freight-factions.luau` | Hubs 1 to 4 each have a pickup zone and a finite route. A load takes goods, a second load is refused while one is out, a sale at the wrong buyer or from another truck is refused, the right delivery pays once and cannot pay twice. The garage refuses kit work during a siege. Trust cannot go below 0 or above 3 and aid and repair are refused during a siege. |
| `tests/t3-field-jobs.luau` | `field-jobs` with the two harness lines from fix 2. Seven districts: disconnect, handoff, reload, single payout. |
| `tests/t3-relations.luau` | `relations` with the expectation from fix 3 (64, then 76). Passes. |
| `tests/t3-county-drive.luau`, `t3-deadweight.luau`, `t3-maw-stream.luau` | The three route tests, via `tests/t3-helpers/stop-registry.luau` (fix 1). |

All seven pass (exit 0) as of this writing. The economy fuzz found no rule violation, which is a result, not a gap in the test.

## Not verified

- Anything needing Studio or a live multiplayer server: join, spawn, camera, movement, class selection UI, gunplay feel, enemy AI behavior, wave pacing in play, vehicles on terrain, save and load on Roblox DataStores.
- Hubs 5 to 9 have no freight zone by design in `TruckFreight.zone`. I did not check whether that is intended.
- Round trips use the pure codec, not the live DataStore path.

## Delegated, separate branch

NPC models on an Rthro-proportioned rig and a Fallout-style UI redesign run in an isolated worktree, `t3-npc-ui-worktree`, branch `t3/npc-rthro-ui`, so they cannot race the live checkout. Its report will be `docs/NPC-UI-REPORT.md` there. The Roblox store links Diego listed are used as proportion references only. Runtime use of store assets would break the local-assets rule in `AGENTS.md`.
