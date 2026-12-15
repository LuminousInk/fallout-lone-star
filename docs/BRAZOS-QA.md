# Brazos Scorch terrain QA

Open Brazos-Scorch.rbxl privately and press Play to see the native terrain. The edit preview uses proxies. The main project keeps its existing game systems and structures for route checks. The isolated Strawn demo uses fresh.project.json and strawn-world. Its replacement buildings are outside this build.

The western survey covers 2,048 studs square around the impact basin and ranch road, north up. It uses the server elevation field at four-stud centers, an approximate ground palette and directional relief shading. It excludes buildings, road decks, client vegetation, voxel smoothing and Roblox lighting.

Run the county and phantom tests with Luau codegen. Run tests/voxel-rows.luau, tests/road.luau and tests/fresh.luau with Lune. The cell comparison checked 8,453,120 cells in 479 sampled tiles of 3,174, including all 120 western pilot tiles. Offline sampling took 18.81 seconds versus 21.42 seconds at baseline. This excludes native engine writes and cannot be compared directly to Studio timing.

Still pending in private Studio are the matched western camera views, low-end streaming, memory, frame times and two-player traversal. Keep the Fort Worth skyline on hold. No changes to the save format, road layout, district indexes or daily clock.
