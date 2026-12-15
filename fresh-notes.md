# Strawn and Perdido co-op slice

Open Lone-Star-Depot.rbxl in Roblox Studio and press Play. The server builds the terrain around the two stops at runtime. The editor starts empty. The nine legacy district keys stay in order. This build only populates Strawn and Perdido. The older map and Tripo source files are separate.

Collect scrap at the cargo crates. Visit the black robot to spend three scrap on a fence. The nearby defense console starts a wave. Walk up to rogue drones and hold the Disable prompt before they reach camp. The rail dispatch prompt near spawn takes you between the two stops. Sit in a pickup or the buggy via the Drive prompt, steer with WASD and jump to leave. Three other seats are available in each.

The host can copy a STR1 camp code from the first mailbox and paste it into Restore camp at the second mailbox between waves. Codes store scrap, completed waves, fences and camp health. Keep a copy before leaving. They are editable private game codes. This slice does not read or write FLS2 profiles, vehicle positions or personal inventory.

Build from this directory with Rojo using `rojo build fresh.project.json -o Lone-Star-Depot.rbxl`. The sanitized model bank is included. Do not put raw Toolbox downloads under a mapped Rojo path. See [asset credits](docs/DEPOT-SOURCES.md). The archived importer requires the original Creator Store responses and downloads in the local build directory and is unnecessary for playing or rebuilding.

For offline checks run `lune run tests/store-slice.luau Lone-Star-Depot.rbxl`, `lune run tests/ground-fit.luau Lone-Star-Depot.rbxl`, `lune run tests/road-profile.luau` and `lune run tests/fresh.luau`. The scripted Studio smoke test is scripts/depot-qa.luau. This test checks joins and setup only. Asset rendering, driving, live combat and performance require playtesting.
