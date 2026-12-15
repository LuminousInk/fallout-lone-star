# Strawn preview

Open Strawn.rbxl in Roblox Studio and press Play. The world builds at runtime. Hold the prompt on the ochre dispatch post beside spawn to visit Perdido. A second post brings you back.

This is an isolated exploration build. The nine original FLS2 positions are mapped by ID. Fort Worth stays outside the slot array. No profiles are read or saved, and the old gameplay scripts are excluded. Only the depot and refinery have structures. The roads and other district pads are terrain only. Tripo GLBs are unrigged source assets and are not spawned.

Build with `rojo build fresh.project.json -o Strawn.rbxl`. Run `lune run tests/fresh` to check the slot order against the old Catalog, tile borders, model construction and terrain buffer dimensions. The benchmark also runs when the original pack is unpacked in ../pack. The tests use simulated terrain writes and do not measure Roblox frame times.
