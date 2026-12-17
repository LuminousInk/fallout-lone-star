# Asset selection

[Model catalog](README.md) · [Preview the 15 requested listings](requested-links-1.md)

All 15 requested originals were present locally. The catalog includes every model result returned, including three paid listings that were skipped. It contains no model binaries. A JPG shows a store listing, not permission to reuse it or evidence of in-game placement.

## Local scenery sources

The offline importer selects static parts only. It strips scripts, seats, prompts, joints, sounds, decals and tags. The source originals and generated Roblox kit stay local.

| Source ID | Treatment |
|---|---|
| 10215182604 | Separate damaged steam locomotive and passenger car |
| 5676809254, 5681398922, 8723815280 | Flatbed, trailer, postwar jeep and loose wheel |
| 541789156 | Sign structure without the branded decal |
| 14964398708 | One generic passenger seat from the mixed pack |
| 694956988 | Workbench |
| 3313274813, 118117382562837, 438727575, 1025224738 | Table, chair, generator, crate and metal case |
| 118901277308879, 1872850558, 77481310 | Character and morph references only |
| 8221640559, 14503026369, 9529362483, 12198355361, 15948752459, 471840159 | Catalog only. Source rights, game-specific art or geometry need review before reuse. |

The original smooth terrain, crew routes and nine save slots stay in place. Review mesh access and creator rights before publishing.

## Rebuilding the private kit

Use authorized Creator Store originals from the source table above. Put the original RBXM files under `.private/fallout16/` named by numeric ID, including `694956988.rbxm`. The importer expects the Studio export wrapper around each root. Run `lune run scripts/road-stock` before `scripts/fresh-candidate.ps1`. The resulting `kit/RoadStock.rbxm` is mapped under ServerStorage. It stays out of Git. With no kit, the additional scenery is disabled.

[Roadside scenes](../../fresh/SalvageRoutes.luau) and [district scenes](../../fresh/SalvageDistricts.luau) register once per server. [SalvageWorld](../../fresh/SalvageWorld.luau) reserves footprints against procedural clutter, checks the nearby road and rail alignment and places models after terrain streams. Unstable or obstructed positions are skipped. Only larger vehicle shells receive solid collision bodies.

## Additional model review

| Catalog preview | Local parts | World use |
|---|---:|---|
| [Steam train](jpg/10215182604.jpg) | 6,397 | Selected engine and coach parts |
| [Train props](jpg/8594018469.jpg) | 19 | Reference only |
| [Transport plane](jpg/8634056928.jpg) | 73 | Reference only |
| [Brick buildings](jpg/12015661880.jpg) | 106 | Reference only |
| [Frank Horrigan](jpg/118901277308879.jpg) | 21 | Reference only |

The second placement pass proposes 136 roadside props and 87 district props. It gives existing scenes first choice of space. Terrain and collision checks can reduce the final count.

## Road kitchens and repair shelters

Run `lune run scripts/camp-stock` with the original Studio exports stored in the same private directory. The runtime uses `kit/CampStock.rbxm` alongside RoadStock. It skips these additions when the kit is absent.

| Source | Geometry selected |
|---|---|
| [8152603685](jpg/8152603685.jpg) | 70 native wood and corroded metal parts from the open shack |
| [1246570062](jpg/1246570062.jpg) | 31 parts from the cooking station and 11 from the workbench |

The importer removes third-party effects, decals, scripts and linked meshes from this kit. The game supplies the kitchen light and the shared meal cooldown.

## County road buildings

Run `lune run scripts/block-stock` with the original Studio exports in the private folder to generate `kit/BlockStock.rbxm`. Only native parts, wedges and unions are accepted. The importer removes third-party scripts, decals and linked meshes.

| Creator Store preview | Use |
|---|---|
| [6194772244](jpg/6194772244.jpg) | Brick walkup |
| [910808872](jpg/910808872.jpg) | Warehouse |
| [71104329](jpg/71104329.jpg) | Watch structure |
| [302914779](jpg/302914779.jpg) | Store shelves |
| [506878544](jpg/506878544.jpg) | Corrugated lean-to |

The survey leaves the heightfield unchanged. Floors use nine terrain samples to check support. The building is omitted if the floor crosses water or the height range exceeds 3.6 studs.

## Interior equipment

Run `lune run scripts/room-stock` with the private Creator Store exports to generate `kit/RoomStock.rbxm`. The game uses native parts and wedges from [radio](jpg/1076634711.jpg), [terminal](jpg/77664610.jpg), [cot](jpg/77665477.jpg), [nightstand](jpg/77665578.jpg) and [footlocker](jpg/77664502.jpg). The local importer strips third-party scripts and decals.

Use F at a radio or terminal to mark up to three available outdoor freight caches within 650 studs for 45 seconds. Markers are local to the player. The server checks reach and visibility for indoor salvage from the avatar's head.

### December 16 — additional store review

No confirmed Fallout 4 or 76 source among these four listings. No runtime changes.

- [Plot System](https://create.roblox.com/store/asset/98083575356220) — local archive inspected without execution. Four plots, 77 catalog entries, eight scripts including an installer and ProfileStore. Review its building preview separately. Keep the saved BuildSites indices and existing persistence.
- [Skyscraper Ruins](https://create.roblox.com/store/asset/13805682944) — creator claims original work. 77 mesh parts, 89,603 triangles. Possible single skyline landmark, lower priority.
- [Armor A](https://create.roblox.com/store/asset/8992645181) and [Armor B](https://create.roblox.com/store/asset/8992650306) — each reports 3,828 mesh parts, 698,981 triangles, zero scripts and zero animations. No wearable behavior verified. Counts from Roblox Toolbox metadata, no local model inspection for these or the ruins.

### December 16 - highway requests

All 17 local archives matched their inventory hashes. No duplicate downloads.
Run `lune run scripts/camp-trade-stock` with the local 287494442 archive to rebuild ignored kit/TradeStock.rbxm. Only 70 basic wood and metal parts are used. The original scripts, decals and meshes are excluded.

- 90406415300286 spans approximately 659 by 499 by 739 studs with 12,120 visible parts and eight scripts. No wholesale insertion.
- 543732538 is a city listing. No identifiable tiltrotor was found. 1246570062 supplied the earlier kitchen and bench components.
- 8587855708, 8812190537, 8581118227, 7730892469, 10408941057, 7924004700, 3748881717, 129964071449311, 10011663148, 106738566424528, 8603984443, 9683693178 and 8483872631 were not installed as whole packs. The airliner, power corridors, County Grocer and frame stand use separate original builds.

### December 16 - supplied station update

Extract 7924004700.rbxm from the supplied Requested-Models.zip into build/supplied/ and run `lune run scripts/comanche-station` before building. The local kit uses the weathered Red Rocket Truck Stop only. The importer excludes the embedded script and preserves the mesh and texture references. Without kit/ComancheStation.rbxm the original station remains the fallback. Run `lune run tests/comanche-path` and check for the supplied station PASS line.

### December 16 - supplied street kits

Extract the numbered files from Requested-Models.zip into build/supplied/. Run each importer with Lune before Rojo. Generated kit binaries stay local.

| Supplied files | Import command | Placement |
|---|---|---|
| 8812190537 and 12015661880 | `lune run scripts/brick-stock` | 12 shop variants, basement below street grade |
| 8587855708 | `lune run scripts/interstate-stock` | Seven types of broken interstate section beside roads |
| 10011663148 | `lune run scripts/mart-stock` | Sign, fixtures and six checkouts in the 164 by 84 market hall by Wattz |
| 8581118227 and 8603984443 | `lune run scripts/skyline-stock` | Flight 27 and intact transmission towers on three corridors |
| 129964071449311 and 8634056928 | `lune run scripts/webb-stock` | Static checkpoint vehicles and two transports at Webb |
| 8723815280 | `lune run scripts/jeep-stock` | Four-seat postwar Jeep on gentle ground. Steep sites retain static wrecks. |
| 3748881717 | `lune run scripts/frame-stock` | Garage power armor stand connected to frame service |
| 118901277308879 and 320544239 | `lune run scripts/armor-stock` | Bullhorn only. Supplied suit and local Creator Store minigun. |
| 106738566424528 | `lune run scripts/transit-stock` | Bus shelter, four lamp variants and litter along the shift bus routes |
| 113154974223040 | `lune run scripts/cavalier-stock` | Helmet-free Cavalier body morph and rack display. Reads .private/fallout16/113154974223040.rbxm. |
| 14964398708 | `lune run scripts/cavalier-stock` | Paired gauntlets only, supplied X-03 hand groups |
| 4890871181 | `lune run scripts/monaco-stock` | Four-seat Apocalyptic Monaco near the Boneyard buggy. Reads .private/fallout16/4890871181.rbxm. |
| 471840159 | `lune run scripts/transit-stock` | Usable Stimpaks on streamed bus shelter benches |
| 1199692396, 11533712815, 376735446, 2786966058 | `lune run scripts/badlands-stock` | Morph on round 30, Rivet Camp (-1984, -1088), forge (-1856, -1088), two Lead Rosary speakers at San Saba. Reads local .private/fallout16/ID.rbxm files. |

## Rivet Forge follow-up

The east side of the approach reuses RoadStock Workbench (694956988), Table (3313274813), Toolbox (1025224738) and RoomStock Terminal (77664610). Sloped sites can skip the bench or desk. The workbench is scenery. The terminal uses CountyScan and the case uses the existing salvage reward. The full local inventory is in [INVENTORY.txt](INVENTORY.txt).

## Crew register

Run `lune run scripts/register-stock` with the supplied `build/supplied/15948752459.rbxm`, RoadCrewStock and RoadStock. It copies visible parts only, including 43 wrist computer meshes. The local RegisterStock kit supplies ViewportFrames for Scout, Guard and Mechanic and three equipment references. The menu remains usable without the kit. Selecting a trade changes perks, not avatar appearance.

## Service desks

Run `lune run scripts/counter-stock` on the supplied 14964398708 and 287494442 exports under build/supplied. The generated CounterStock stays local. The desk robots use the uploaded Protectron. The requested 344676264 is not included.

Visit B01 at (-11, 94) or D01-D08 on the Wattz dock. Use C or gamepad Y. Each ordinary eligible salvage claim finds the next missing damaged item. Restore it for 40% of the listed price rounded up, or buy outright. Either includes ammo. A refill costs two shared scrap. Purchases last through respawns on this server. There is no resale or player-to-player transfer.

| Model | Ammo | Damage | Reach in studs | Delay in seconds | Scrap |
|---|---|---:|---:|---:|---:|
| BB Gun | Pistol | 1 | 50 | 0.22 | 3 |
| 10mm Pistol | Pistol | 2 | 58 | 0.34 | 5 |
| Revolver | Pistol | 3 | 68 | 0.55 | 6 |
| County Carbine | Rifle | 2 | 78 | 0.25 | 9 |
| Hunting Shotgun | Rifle | 5 | 31 | 0.81 | 8 |
| Anti-Materiel | Rifle | 6 | 82 | 1.16 | 12 |
| AER-9 | Energy | 3 | 81 | 0.35 | 10 |
| Fat Man | Explosive | 8 | 68 | 1.85 | 18 |

County Carbine is a local display name for the unnamed MeshPart in Guns fallout. The shared saved ammo field supplies Energy, Echo boosts and camp defenses. Pistol, Rifle and Explosive are personal session supplies. The basic Echo and glove stay available without buying anything. Run `lune run tests/counter` and `lune run tests/pulse-crew` to check the catalog and simulated combat.

## Boneyard perimeter and loading bay

Run `lune run scripts/yard-stock` before building with local Creator Store inputs.
The kit is local only. Without it, the base game uses its original fence positions.
Slot indices remain south, east, west and inner southeast respectively.

| Listing | Use |
| --- | --- |
| 1425380377 | Sliding workshop gates across 36, 50 and 50 stud openings |
| 7942654072 | Megaloader at the west loading bay |
| 92537461377809 | Crane and forklift at the same bay |
| 14081044642 and 14090992432 | Tool cabinets behind the loader |
| 8027789247 | Sunset vending machine beside the cabinets |
| 377135574 | Brush outside the three approaches |

The importer strips third-party code. The XP listing 11439133878 has no placeable model.
Airship 2054313308, machine 380541730 and crates 13206239330 are excluded pending uploaded source.

## Shared workshop

Run `lune run scripts/install-workshop` from the project root with the supplied 98083575356220.rbxm under build/supplied. Then run scripts/fresh-candidate.ps1. The generated kit/WorkshopPayload.rbxm is local only. The original installer never runs.

Follow the WORKSHOP marker at the Boneyard. The first connected crew member receives the tools. Press B or use Build Camp. Pass Build to Next rotates editing rights. The next available player takes over on disconnect. The shared plot belongs to the founding player's separate CampBuild_v1 profile until server shutdown. A replacement builder edits that same save. Studio uses a temporary mock. FLS2 codes do not include workshop objects. Editing closes during waves and stays closed after defeat.

Check with two players before publishing. Confirm the workshop site is clear, that only the builder can edit, and that transfer, respawn, disconnect and shutdown preserve the expected ownership. Verify persistent saves on a private test server.
