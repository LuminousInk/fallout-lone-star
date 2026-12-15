# Lone Star county field plan

The current slice has two populated district centers, Strawn and Perdido. Dead Letter Exchange is a roadside stop on the way to Perdido. Roads and terrain already reach the remaining seven anchors. Their landmark buildings and encounters are proposals. Numbers identify existing save slots and never change with build order.

## First drive

Leave Strawn by the east or south road. Both lead to the future I-20 interchange. Turn east toward Perdido. At **2752, 1242** look north for the bus shelter, stranded van and post shop at Dead Letter Exchange. Salvage there before continuing round the bend near **3654, 1170** to the refinery. Rail dispatch between the two district centers skips this detour. The stop has no district slot.

## Placement by build priority

Coordinates use X, Z in studs. North is negative Z. Keep the anchor clear for arrival and place each structure on its own sampled footprint. Move a structure along the contour or extend its supports where necessary. Never cut a flat bowl into the landscape for a building or road.

| Slot | Anchor | Arrival and landmark placement | Proposed objective |
|---|---|---|---|
| 1 | Strawn Â· 0, 0 | Existing nine-bay roundhouse against the north ridge. Preserve the west repair spur, eastern ore spur, south double track and three open approaches. | Ticket starts roof repairs and the well. Bring No. 6 to Pilot Light. Leave Shed 9 sealed. |
| 8 | I-20 Â· 1620, 1440 | Build the first broken ramp southeast of the junction. Leave both Strawn approaches unobstructed. Put the market under the ramp facing the eastbound Perdido turn. | Restore the road signs and choose between the refinery run, Wattz or the southern basin. |
| 5 | Perdido Â· 3960, 1980 | Keep the existing shop and shed. Place Cracking Unit 4 on the west lip of the tar basin centered at 4130, 1934. Put dead pumpjacks beyond the east lip. | Recover the governor and return to No. 6 for Governor Online. |
| 2 | San Saba Â· âˆ’3420, âˆ’1800 | Follow Strawnâ€™s west road northwest. Put the chapel uphill of the crossing, the well inside the court and the bell tower facing the Webb road. | Restore drinking water for the Lead Rosary and open an alliance route. |
| 4 | Webb Â· âˆ’5400, 2160 | Approach from San Saba via the bend at âˆ’3429, âˆ’171. Put Hangar 3 west of the road and the foam station beside the southeast exit to the sinkhole. | Recover a rescue rig with the Hellfighters and bring it to the Strawn garage. |
| 7 | Devilâ€™s Sinkhole Â· 720, 5580 | Bring both roads to the west rim. Keep footings beyond the 106-stud karst radius around 900, 5580. Suspend a casino deck above the drop. | Find Vault 39â€™s runoff intake and negotiate access with the Syndicate. |
| 3 | Wattz Â· 2790, âˆ’3240 | Take the north road from I-20. Orient the returns dock south and run overhead conveyors toward the northwest departure for Phantom. | Exchange recovered stock for emergency supplies and source capacitors. |
| 6 | Fort Phantom Â· âˆ’1710, âˆ’5400 | Put radar domes on the high shoulder above the east road. Leave the southwest bend at âˆ’3223, âˆ’4336 open for the Rust-Maw descent. | Restore the Rangersâ€™ relay so the camp receives regional warnings. |
| 9 | Rust-Maw Â· âˆ’5040, âˆ’4680 | Arrive from Phantom in the east or the mission in the south. Put the bucket wheel on the far northwest skyline and the furnace yard beside the mine floor. | Retrieve the Alloy Core. Two ratified alliances are also needed for Overdrive. |

Fort Worth at **6200, âˆ’6100** remains reserved. Keep it outside the nine-slot array and leave its future road connection unbuilt. The district order above is a development recommendation. Players can follow existing roads in either direction.

## Rebuild the field sheet

Run `py scripts/county-plan.py` from the rebuild directory with Lune on PATH, Windows Arial and Consolas fonts, Python, Pillow and NumPy. The script samples the runtime height function every 32 studs and draws the road segments, mainline alignment, district anchors and roadside stop. It saves `County-Plan.png` one directory above the repository. Relief is illustrative at county scale. The paired rails use an enlarged symbol for legibility. The map omits local switches and buildings.
