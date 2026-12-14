# Fallout Lone Star · Roundhouse

Private Roblox co-op prototype for one to four players. The [73-hour production plan](docs/BRAZOS-73H.md) tracks the transition from the Big Spring prototype to the Brazos Scorch. See [progress](PROGRESS.md) for tested changes. The original alpha remains on main.

[World, story, dialogue and mechanics](docs/Lone-Star-World-Book.md) · [First-person gallery](Concepts/Roundhouse/FieldKit.md) · [Characters and pacts](Concepts/Roundhouse/Cast.md) · [Map](Concepts/Roundhouse/map2.png) · [The yard](Concepts/Roundhouse/yard5.png) · [Bullhorn and the Ironhides](Concepts/Roundhouse/ironhides.png) · [Development plan](docs/ROUNDHOUSE.md)

## Play

Open **FalloutLoneStar-Roundhouse.rbxl** in Roblox Studio and press Play. Use the local server with two to four clients for a party. This project has no public game listing. Screenshots were taken in Studio, including staged views of the characters and yard.

1. Press Enter and choose a background. The first player names the settlement, designs the flag and sets difficulty. Guests sign on individually.
2. Hold E by the brass conductor near the bridge. Collect the cases by the tracks. Walk home to unload scrap. Patch the shed for 12 scrap and place a well for 14. Leave at least three open beds for the first band.
3. Find the governor at Poseidon Oil, southeast of the turntable. Bring it to the locomotive in the central bay. The engine stays on blocks. Its reactor powers your grid.
4. Secure districts, build housing and production, recruit help and vote on up to four pacts. Survive all 60 sieges. The log shows the crew's decisions and a short ending.

From day 3, secure the district and meet the leader with the matching attribute at 10. One player can sponsor the entire crew. A pact requires more than half of the deployed players. A split ballot stays open for a change of vote. Your first pact becomes primary. Check the rival shown before each vote. The decision log and ending include every pact.

Daylight lasts seven minutes and dusk lasts 90 seconds. Unanimous readiness skips either phase. Siege arrivals span three minutes. The crew has to clear the last hostile before dawn.

Tab opens the wrist device. M shows the map, T the yard, B construction, J the crew, P the seven radio channels, N recovered documents and K character progression. G votes to advance during preparation. L opens the guide and Studio save controls. Q backs out. X toggles equipment inspection.

**Saving** — In Studio, export a code from Guide and keep it before stopping play. Restore from that same panel after signing on. Roundhouse codes begin with FLS2. New mid-raid codes keep the remaining enemies and original party scaling. Older mid-raid codes return to dusk on that day because they lack a record of the remaining wave. The alpha uses a separate format. Published sessions have a separate datastore which has not yet been tested against a live Roblox backend.

## Local build

With Node.js on PATH, run `./scripts/setup.ps1` in a fresh checkout to prepare the project tools, then `./scripts/release.ps1`. The release command compiles Luau, runs the rules and randomized tests, uses Rojo to build a place and uses Lune to add the edit preview. The server regenerates that world at play time. Binary place files stay local. [Progress and test limits](PROGRESS.md) are tracked with the source.
