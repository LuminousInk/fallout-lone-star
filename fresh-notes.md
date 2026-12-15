# Strawn and Perdido co-op slice

Open Boneyard-Switchyard.rbxl in Roblox Studio and press Play. The server builds the terrain around the two stops at runtime. The editor opens above the untextured Boneyard. Press Play for the terrain, vehicles, interactive props and waves. The nine legacy district keys stay in order. This build only populates Strawn and Perdido. The older map and Tripo source files are separate.

Collect scrap at the cargo crates. Visit the black robot to spend three scrap on a fence. The nearby defense console starts a wave. Walk up to mutants and hold the Repel prompt before they reach camp. The rail dispatch prompt near spawn takes you between the two stops. Sit in a pickup or the buggy via the Drive prompt, steer with WASD and jump to leave. Three other seats are available in each.

The host can copy a STR1 camp code from the first mailbox and paste it into Restore camp at the second mailbox between waves. Codes store scrap, completed waves, fences and camp health. Keep a copy before leaving. They are editable private game codes. This slice does not read or write FLS2 profiles, vehicle positions or personal inventory.

Build from this directory with Rojo using `rojo build fresh.project.json -o raw.rbxl`. Run `lune run scripts/yard-place.luau raw.rbxl Boneyard-Switchyard.rbxl` for the review camera. The sanitized model bank is included. Do not put raw Toolbox downloads under a mapped Rojo path. See [asset credits](docs/DEPOT-SOURCES.md). The archived importer requires the original Creator Store responses and downloads in the local build directory and is unnecessary for playing or rebuilding.

For offline checks run `lune run tests/store-slice.luau Boneyard-Switchyard.rbxl`, `lune run tests/ground-fit.luau Boneyard-Switchyard.rbxl`, `lune run tests/road-profile.luau` and `lune run tests/fresh.luau`. The scripted Studio smoke test is scripts/depot-qa.luau. This test checks joins and setup only. Asset rendering, driving, live combat and performance require playtesting.

## Boneyard layout review

North is negative Z. Nine bays fan around the turntable. The 110-stud stalls are five times the nominal depth of the previous 22-stud shed. The central stall holds No. 6 with its nose on the bridge. Bays 2 and 7 each hold a boxcar and a flatbed. The separate, welded western shed holds West Tek tanker 17. Its doors have no interactive prompt. The machine shop farther west has a reinforced roof, two lift positions and three empty rack frames.

The model photograph supplies proportions, not surveyed dimensions. The rail yard, locomotive collision proxy, freight cars and defenses are purpose-built greybox solids. The Creator Store kit supplies runtime vehicles, the smaller shed, props and actors. The turntable, train and maintenance equipment are static for layout review. Attackers follow three fixed routes and use a placeholder mutant mesh. Fences contribute to camp defense through damage reduction.

The Blender review pictures use the baked yard geometry and an offline terrain sample. They omit runtime props and characters. Inside.png hides roof elements only for inspection. To regenerate the yard run `lune run scripts/boneyard.luau` before the Rojo build. Run `lune run tests/boneyard.luau Boneyard-Switchyard.rbxl` to check the serialized place. To regenerate the review data make a build directory, then run `lune run scripts/yard-export.luau`. The Blender script accepts SHOTS=Boneyard,No6,Inside and CUT=1 for cutaways. Run Inside separately with CUT=1.

## TODO

- [ ] Get Diegoâ€™s layout approval before adding finished textures or detailed trim.
- [ ] Playtest the three field approaches with 2 and 4 players. Check garage clearance, streaming and frame times.
- [ ] After layout approval, build the vehicle modification and power armor rack interactions.
- [ ] Later, let the player choose their character and class, the group they lead and the kind of settlement they establish. Starting groups include raiders, settlers, a religious group, a trading company and soldiers.
- [ ] Near the end of production, create the story introduction cutscene after the opening choices and story are locked.

## Mainline revision

Two east-west main tracks run 16,384 studs at 21-stud spacing. A passing siding branches to the north. The new repair spur runs up the west side of the garage and the ore spur angles northeast. The roundhouse roof and entrance headers are six studs higher. The yard backs directly onto the hill. Climb the south face of the crane and cross its jib to the water tower.

Play mode constructs the train from the embedded 19,498-triangle local Hugging Face mesh. Studio edit mode and clients without EditableMesh access show the old collision proxy. The review renders display the mesh. Keep the two Fusion data modules together. To regenerate from the original, place engine-test.glb at build/engine-original.glb and run scripts/fusion.py in Blender from the project root before building. For the review render alone, copy Fusion.glb to build/Fusion.glb and set SHOTS to Switchyard,TrackPlan.
