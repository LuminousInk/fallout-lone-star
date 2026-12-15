# Brazos Scorch terrain plan

The playable county is a fictional compression of North Central Texas. Keep the Roundhouse near Strawn. Approach Fort Worth from the west through a widening prairie, with the Trinity basin in the northeast. Distances, compass bearings and the shape of the river serve the game. No change to existing claim IDs, roads, saves or the scale of the yard.

## Work order

1. Establish the land and its drainage. Use one continuous height function across each shared tile edge. Sample roads, trail nodes, watercourses, rail rights of way, quest pads and expanded district grounds before writing voxels. Preserve the Sinkhole opening and flooded turntable. Keep the existing road surface over the graded route.
2. Compare silhouettes at eye level, at a driver's height and from the air. A skyline should reveal the next district before the map label appears. Lower a ridge or open a saddle wherever it hides every landmark.
3. Check vehicle travel, foot shortcuts, guard routes, spawning, streaming, memory and boot time. Retest after each new native district. Optimize generation before adding more territory. Reuse the county sampler for the map. Mark unbuilt areas as reservations.
4. Finish all terrain districts before constructing the Fort Worth skyline. Walk the empty city footprint, check approaches with both vehicles and validate two exits from each block before adding a shell.

## December 14 handoff pilot

Use [MapLayout](../src/server/MapLayout.luau) for the authored western geology and the existing County plan for roads, protected sites, drainage and approaches. Keep the road material and daily lighting cycle. The handoff's asphalt and fixed clock would conflict with those choices. The western test uses fractional voxel occupancy, a warped three-octave base, weighted ridges, terracing and slope-based rock selection. The 120 detailed chunks yield every four writes. Do not extend this cadence to the whole county until startup has been measured.

Inspect the [paired cameras](../Concepts/Roundhouse/Fieldbook.md) before reusing the method. Keep the ash floor free of scrub. Sample both exits over 12 studs of width and a 148-stud run with a maximum grade of 0.75. Check distances against the real road spline. Next, improve the shadow detail and turn the disconnected slope colors into continuous rock beds. Keep native materials until suitable texture assets are available. Architecture remains after county QA.

## District passes

| Order | Area | Landform and navigational cue | Traversal choice |
|---|---|---|---|
| 1 | Phantom to Trinity | Layered limestone, a cut through a high saddle, prairie tributaries and the first view of the floodplain | Follow the longer graded bend or cross on the creek shelf |
| 2 | West divide and Rust-Maw | Fractured sandstone shelves above a descending fan of mine tailings | A visible rim walk and a sheltered ravine floor meet at the mill |
| 3 | Mission to Webb | Oak breaks give way to eroded pasture around a long, level airfield | Follow the wash to three existing crossings or take the higher ranch road |
| 4 | South and Sinkhole | Pale caliche ridges, dissolution hollows and the exposed lip of the underground gallery | Maintain a flat bypass around the open shaft and two approach paths |
| 5 | Perdido and Loop | Low black spoil banks, buckled clay and windblown sand around dead machinery | Two breaks in the spoil crest frame the silent refinery from the road |
| 6 | Wattz and Roundhouse | Shallow terraces between the industrial prairie and the rail basin | Protect the seven tracks, fan, turntable and settlement build area |
| 7 | Trinity floodplain | Two eroded banks, a broad dry channel with occasional dark pools and a low industrial terrace | A truck route on the west bank and a pedestrian cut through the channel |

## Fort Worth reservation

The existing destination at (6900, -6900) is a route and dungeon anchor. The dashed outline on the county survey marks the central reservation. Keep the damaged pump house playable. The city will extend outward with the terrain, with boundaries adjusted after the drive test.

- **South approach** at (6900, -6480). A low rise hides the lower floors. The first view is the irregular upper outline of two broken tower cores. Avoid a skyline of equal-height rectangles.
- **West industrial bank** near (6590, -6890). Stripped factories, partial trusses and cold stacks align with freight spurs. Roof falls open the long sheds to the sky. Leave a broad loading court for turning a truck.
- **Channel** from (6570, -7240) past (6790, -7010) to (7120, -6690). Leave the active dungeon's entrance and the southern highway accessible. Test alternate crossing grades before carving the surface. No overpasses.
- **Downtown** around (7070, -7160). Reserve a broken core, one leaning frame and shorter slabs with missing floors and exposed columns. Stagger heights, separate silhouettes and keep a sightline down to the floodplain. No intact towers, hotels, shops or factories.
- **East fringe** near (7300, -6820). Use rubble fans and the remains of factory footings to feather into eroded terrain. Reserve a loop back to the main road to avoid a single long dead end.

The new skyline is deferred. Keep all scene work unpublished and use the private QA place.
