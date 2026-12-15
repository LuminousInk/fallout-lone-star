# Last Exit local playtest | December 15

Studio ran isolated local copies through its RunScript CLI with scripts/depot-qa.luau. No publishing. Each run used simulated players on one PC.

The original server failed on the unsupported Pebble voxel material. Switched gravel to Rock. Two clients subsequently joined and one arrived at the market after a scripted streaming request. The first four-player run passed startup but a client was still building freight when sampled. The final release uses fixed-size mesh copies and time-budgeted construction.

Final four-player result from Studio

    DEPOT_QA {"ok":true,"detail":"4 joined, 3 driver seats, 9 passenger seats, 29 prompts"}

Each client reported CountyMap, the 19,498-triangle engine and 54 wagon meshes. The logs reported completion between 7.5 and 11.8 seconds after the client probe found the map. One client warned while waiting for the locomotive to stream in. The server observed all four characters, their camp HUDs, the highway and market. One player remained on the ground after a scripted move to the market.

Roblox client logs also reported startup errors in chat, InspectAndBuy and StarterScript. One earlier run reported a missing wizard hat texture on a test avatar. No fix to built-in scripts or avatar assets was attempted.

Still needed: visual inspection of details, live interaction between different players at the relay and trader, actual driving, siege balance, frame times, reconnects and testing on separate devices. The market transaction tests ran offline using the production economy and simulated prompts. No claims about frame rate or network performance.
