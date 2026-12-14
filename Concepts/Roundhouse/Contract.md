# Workshop and Wattz tests

December 14 · Unpublished Studio sessions. The images below are from a solo day 7 test save. The reports use separate groups of two and four Studio clients. All tests use existing assets.

## One purchase per siege attempt

With a Wattz pact, press **J** and open **Crew** during an attack. The test price is **90 personal caps**. Whoever hires the pair spends the money. The group shares their help until the end of this attempt. The two robots protect the yard feeder, even when you issue orders to the rest of the crew.

| Before | After |
| --- | --- |
| ![The Crew tab offers two robots for 90 caps.](contract-hire.jpg) | ![The balance drops from 95 to 5 caps and the hire closes.](contract-paid.jpg) |

In the group tests everyone tried to hire at once. Only one player paid. The pair resumed duty after a reload and both engaged during an attack. Dawn released both without a wage deduction or permanent hire. The offline rules also test a breach and a retry.

[Two players](../../reports/roundhouse-contract-2.json) · [Four players](../../reports/roundhouse-contract-4.json)

## Guard wages

The ledger deducts 12 caps per paid guard from the person who will pay at dawn. The other players see their own earnings. A registering leader keeps the town but hands wages to the deployed member with the lowest user ID. When the leader joins, the next bill goes back to them.

In one test the acting payer had zero caps, eight guards and 35 caps coming in. They could keep two guards for 24 caps. They had 11 left at dawn. Each other deployed player received 35. In the separate day 7 example below the payer keeps 147 of the posted 159 caps after paying one guard.

![Ledger showing the guard wage and the expected dawn income.](contract-ledger.jpg)

[Three production recipes with two players](../../reports/roundhouse-ledger-2.json) · [Four players](../../reports/roundhouse-ledger-4.json)

## First-person placement

The test steered the view from the player’s normal eye position and used keyboard and mouse inputs. **B** opened the workshop. **R** turned the barricade. The first piece was placed at (−12, 48). Aiming at (−12, 57) aligned the next piece at (−12, 58). Holding **Shift** revealed the one-stud overlap. Releasing it restored alignment. The two pieces cost 12 scrap total.

| Aligned | Same aim with Shift held |
| --- | --- |
| ![Workshop confirms alignment.](contract-snap.jpg) | ![The footprint overlaps when free alignment is active.](contract-free.jpg) |

**5** selected the first container. The server moved it from (−42, 21) to (−20, 50) and advanced its revision once. It kept the same ID, health and 130 shared scrap. Walking sideways with the workshop open moved the player over nine studs. The camera stayed in first person. A separate removal refunded three scrap. Restoring a damaged copy and repairing 169 health cost seven scrap. Reloading the original export brought back both pieces and the moved container.

| Before the tow | After the tow and the sideways step |
| --- | --- |
| ![Tow preview next to the clinic.](contract-tow.jpg) | ![The container is in place and an overlap is blocked.](contract-after.jpg) |

Keyboard and mouse were tested in Studio. **Y** on a gamepad and the touch snap control are implemented. Physical controller and phone checks are outstanding.

In the multiplayer tests, simultaneous requests moved one container, built one barricade and charged for one piece. The leader removed it for a single refund. The test then loaded a damaged copy and sent competing repair requests. Repairs were charged once. In a second staged save a live raider destroyed the weakened wall for two scrap in salvage. A stale request could not claim the scrap again. Reloading the last good checkpoint restored the repair and the tow.

[Two players](../../reports/roundhouse-yard-2.json) · [Four players](../../reports/roundhouse-yard-4.json)

## The same well through day 45

Each party started from the unpowered yard, repaired the roof, built the well, revived a co-op partner at Perdido, recovered the governor and got the first settlers and trade. The test advanced the phase clock for dawn. It kept this town and staged the intervening days to 44 with two sponsors, claimed districts, scrap and a nearly lost siege. The breach was real. The original well, first settlers and governor survived.

The party repaired the yard and built a forge. A single pact failed the upgrade check. Two pacts unlocked 24 MW. The beacon stayed locked until the next dawn. On day 45 the party paid 90 scrap for 40 MW, saved, disabled water and reloaded. The same well came back on. The test covers progression gates and recovery. It skips the intervening campaign.

[Two players](../../reports/roundhouse-rebuild-2.json) · [Four players](../../reports/roundhouse-rebuild-4.json)
