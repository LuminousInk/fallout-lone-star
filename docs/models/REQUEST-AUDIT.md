# Requested model audit • December 16, 2026

Checked 87 unique user-linked IDs against local numbered RBXM files, project import scripts and mesh IDs in the local kit. Forty came from Requested-Models.zip. The other entries include links sent separately.

A script reference shows an import path. Some importers select individual pieces. Shared mesh IDs can come from multiple packs. Neither confirms a live placement. A dash indicates no matching evidence in that column. Local binaries remain private.

## What remained unused from the supplied ZIP

Seventeen of 40 numbered files had no dedicated importer. The ZIP contains these files locally, so missing downloads did not explain the gap.

- **Buildings and streets** — Boston Intersection, Fallout 4 scene, Fallout 4 City, unused ruins, FPS Urban, the bunker, the vault and Road City. City did not contain the requested identifiable tiltrotor. The bunker was too large for wholesale placement. Some packs share meshes with existing kits.
- **Trains** — Locomotive and Train Prop Pack. The steam train pack contributed a passenger car separately.
- **Dressing** — Workshop Items, Interior Props, Junkyard and Asset Read Desc.
- **Characters** — Morphs 2 and Morph Set.
- **Systems** — Plot System has its own persistence and installer.

The remaining gaps have no documented technical blocker unless marked below. In particular, archived files are not proof of placement.

## Character follow-up

Studio returned 43 of 53 additional searches selected for download. Ten requests were denied. The importer produced 19 unique connected bodies from 17 candidate files. Rebuild with `lune run scripts/road-crew-stock frontier` when those private sources are present. The binary stays local.

| Group | Assigned appearance |
|---|---|
| Ironhide alternate bodies | Rach zombie, glitched zombie, knight zombie, robot zombie and pigman |
| San Saba and Wattz | Triage orderly and receiving unit |
| Webb and Perdido | Runway sentry and pressure monitor |
| Fort Phantom and Sinkhole | Trail scout and exposure clerk |
| Comanche interchange | Ramp lookout |

Alternates use odd spawn indices. The two named bosses retain their own armor. Each district needs a staffed site with a clear patch of ground before an extra contact appears. Unassigned bodies are held for visual review. No new independent enemy encounters were added.

The five local Tripo guide bodies have R15 proxies. The visible meshes still use procedural motion. Their test skins are separate. The other nine Tripo exports remain unavailable in the local inventory, including the possible Odessa model.

## Missing numbered files (5)

| Model | ID | Import script | Shared meshes by kit | Finding |
|---|---|---|---|---|
| [Skyscraper Ruins](https://create.roblox.com/store/asset/13805682944) | 13805682944 | — | — | Metadata review only. |
| [Power Armor A](https://create.roblox.com/store/asset/8992645181) | 8992645181 | — | — | Metadata review only, 698,981 triangles. |
| [Power Armor B](https://create.roblox.com/store/asset/8992650306) | 8992650306 | — | — | Metadata review only, 698,981 triangles. |
| [Rig Builder](https://create.roblox.com/store/asset/8532083201) | 8532083201 | — | — | Editor tool. Installation unverified. |
| [Mr. Handy](https://create.roblox.com/store/asset/344676264) | 344676264 | — | — | Missing. CounterStock uses a Protectron. |

## Local files without a dedicated importer (39)

| Model | ID | Import script | Shared meshes by kit | Finding |
|---|---|---|---|---|
| [Boston Intersection: Fallout 4 (Map, Incomplete)](https://create.roblox.com/store/asset/10408941057) | 10408941057 | — | BrickStock (57), TransitStock (1) | No dedicated import found. No documented blocker. |
| [Fallout 4 scene](https://create.roblox.com/store/asset/12198355361) | 12198355361 | — | BrickStock (54) | No dedicated import found. No documented blocker. |
| [Fallout Workshop Items](https://create.roblox.com/store/asset/14503026369) | 14503026369 | — | — | No dedicated import found. No documented blocker. |
| [Fallout Morphs 2](https://create.roblox.com/store/asset/1872850558) | 1872850558 | — | — | No dedicated import found. No documented blocker. |
| [Fallout 4 City](https://create.roblox.com/store/asset/543732538) | 543732538 | — | — | City pack. Prior inspection found no identifiable tiltrotor. |
| [fallout 3-4 unused pack](https://create.roblox.com/store/asset/7730892469) | 7730892469 | — | — | No dedicated import found. No documented blocker. |
| [Fallout Morph Set](https://create.roblox.com/store/asset/77481310) | 77481310 | — | — | No dedicated import found. No documented blocker. |
| [Fallout 4 Locomotive](https://create.roblox.com/store/asset/8221640559) | 8221640559 | — | — | No dedicated import found. No documented blocker. |
| [Fallout Map #2 (FPS, Urban)](https://create.roblox.com/store/asset/8483872631) | 8483872631 | — | ComancheStation (12) | No dedicated import found. No documented blocker. |
| [Fallout 4 train prop pack](https://create.roblox.com/store/asset/8594018469) | 8594018469 | — | — | No dedicated import found. No documented blocker. |
| [Hwnuke Bunker Military Base Map Fallout Silo Decor](https://create.roblox.com/store/asset/90406415300286) | 90406415300286 | — | — | 12,120 visible parts and eight scripts. No complete bunker placement. |
| [Fallout 4 Interior Props pack](https://create.roblox.com/store/asset/9485641856) | 9485641856 | — | — | No dedicated import found. No documented blocker. |
| [Fallout 4 Junkyard pack](https://create.roblox.com/store/asset/9492830542) | 9492830542 | — | — | No dedicated import found. No documented blocker. |
| [Fallout4 Vault](https://create.roblox.com/store/asset/9529362483) | 9529362483 | — | BadlandsStock (1) | No dedicated import found. No documented blocker. |
| [Fallout Road City Pack](https://create.roblox.com/store/asset/9535840182) | 9535840182 | — | — | No dedicated import found. No documented blocker. |
| [FallOut Asset (Read desc)](https://create.roblox.com/store/asset/9683693178) | 9683693178 | — | BrickStock (106), ComancheStation (12), InterstateStock (47), SkylineStock (26), TransitStock (15), WebbStock (58), YardStock (14) | No dedicated import found. No documented blocker. |
| [Fallout 4 Plot System](https://create.roblox.com/store/asset/98083575356220) | 98083575356220 | — | MartStock (16) | Includes separate persistence and installer. Existing build and save systems retained. |
| [Weapons Pack](https://create.roblox.com/store/asset/122309052296226) | 122309052296226 | — | CounterStock (2) | No dedicated import found. No documented blocker. |
| [ACS guns](https://create.roblox.com/store/asset/15606507945) | 15606507945 | — | — | No dedicated import found. No documented blocker. |
| [Horror textures](https://create.roblox.com/store/asset/7721062133) | 7721062133 | — | — | No integration found. Downloaded code was not enabled by default. |
| [Zombie AI](https://create.roblox.com/store/asset/5310368287) | 5310368287 | — | — | No integration found. Downloaded code was not enabled by default. |
| [Buyer GUI](https://create.roblox.com/store/asset/6536413119) | 6536413119 | — | — | No integration found. Downloaded code was not enabled by default. |
| [Dialogue system](https://create.roblox.com/store/asset/80608769509945) | 80608769509945 | — | — | No integration found. Downloaded code was not enabled by default. |
| [Enemy AI](https://create.roblox.com/store/asset/137739781440646) | 137739781440646 | — | — | No integration found. Downloaded code was not enabled by default. |
| [Figure animations](https://create.roblox.com/store/asset/128522547938617) | 128522547938617 | — | GauntletStock (1) | No integration found. Downloaded code was not enabled by default. |
| [F3X](https://create.roblox.com/store/asset/144950355) | 144950355 | — | — | Editor tool. Installation unverified. |
| [Archimedes](https://create.roblox.com/store/asset/144938633) | 144938633 | — | — | Editor tool. Installation unverified. |
| [Rig Editor](https://create.roblox.com/store/asset/2908380847) | 2908380847 | — | — | Editor tool. Installation unverified. |
| [Armored zombie](https://create.roblox.com/store/asset/119656924415634) | 119656924415634 | — | — | Cavalier selected instead. No specific technical blocker recorded. |
| [Wood Knight](https://create.roblox.com/store/asset/103944008115980) | 103944008115980 | — | — | Cavalier selected instead. No specific technical blocker recorded. |
| [Power Armors](https://create.roblox.com/store/asset/518601508) | 518601508 | — | — | Cavalier selected instead. No specific technical blocker recorded. |
| [Power Armor](https://create.roblox.com/store/asset/8992682856) | 8992682856 | — | GauntletStock (1) | Cavalier selected instead. No specific technical blocker recorded. |
| [NO06 armor](https://create.roblox.com/store/asset/2105821072) | 2105821072 | — | — | Cavalier selected instead. No specific technical blocker recorded. |
| [T51](https://create.roblox.com/store/asset/13424911258) | 13424911258 | — | — | Cavalier selected instead. No specific technical blocker recorded. |
| [Orc Empire](https://create.roblox.com/store/asset/3694001878) | 3694001878 | — | — | No dedicated import found. No documented blocker. |
| [Airship](https://create.roblox.com/store/asset/2054313308) | 2054313308 | — | — | No dedicated import found. No documented blocker. |
| [XP count](https://create.roblox.com/store/asset/11439133878) | 11439133878 | — | — | No placeable model in the inspected file. |
| [Nuka-Cola](https://create.roblox.com/store/asset/380541730) | 380541730 | — | — | No dedicated import found. No documented blocker. |
| [Crates](https://create.roblox.com/store/asset/13206239330) | 13206239330 | — | — | No dedicated import found. No documented blocker. |

## Import references found (43)

| Model | ID | Import script | Shared meshes by kit | Finding |
|---|---|---|---|---|
| [Fallout 4 SuperDuper mart prop pack](https://create.roblox.com/store/asset/10011663148) | 10011663148 | mart-stock | MartStock (19) | Store fixtures and sign inside custom hall. |
| [Fallout Steam Train](https://create.roblox.com/store/asset/10215182604) | 10215182604 | road-stock | RoadStock (8) | Passenger car extraction. Does not establish a working engine. |
| [Fallout 4 Prop Pack Street Assets Part 2 Streets](https://create.roblox.com/store/asset/106738566424528) | 106738566424528 | transit-stock | TransitStock (15) |  |
| [Frank_Horrigan Fallout](https://create.roblox.com/store/asset/118901277308879) | 118901277308879 | armor-stock | ArmorStock (20), RoadCrewStock (15) | Bullhorn armor. |
| [Fallout 4 Brick buildings pack](https://create.roblox.com/store/asset/12015661880) | 12015661880 | brick-stock | BrickStock (106) |  |
| [Fallout Scrap Heap Settlement](https://create.roblox.com/store/asset/1246570062) | 1246570062 | camp-stock | — | Components only. No full settlement verified. |
| [Fallout 4 US Tank](https://create.roblox.com/store/asset/129964071449311) | 129964071449311 | webb-stock | WebbStock (121) |  |
| [Fallout random pack](https://create.roblox.com/store/asset/14964398708) | 14964398708 | cavalier-stock, counter-stock, road-stock | CounterStock (8), GauntletStock (1), MartStock (2), RoadCrewStock (14), YardStock (1) |  |
| [Fallout Pip Boy](https://create.roblox.com/store/asset/15948752459) | 15948752459 | register-stock | RegisterStock (43) | Used for register. This alone does not establish a wrist UI. |
| [Small Camp (Fallout)](https://create.roblox.com/store/asset/287494442) | 287494442 | camp-trade-stock, counter-stock | CounterStock (2) |  |
| [fallout power armor stand](https://create.roblox.com/store/asset/3748881717) | 3748881717 | frame-stock | — |  |
| [Stimpak - Fallout 3/Fallout New Vegas](https://create.roblox.com/store/asset/471840159) | 471840159 | transit-stock | TransitStock (1) |  |
| [Fallout 4 Bilboard](https://create.roblox.com/store/asset/541789156) | 541789156 | road-stock | — |  |
| [fallout army flatbed](https://create.roblox.com/store/asset/5676809254) | 5676809254 | road-stock | RoadStock (4) |  |
| [fallout semi trailer](https://create.roblox.com/store/asset/5681398922) | 5681398922 | road-stock | RoadStock (3) |  |
| [Fallout Work Bench](https://create.roblox.com/store/asset/694956988) | 694956988 | road-stock | — |  |
| [Fallout 4 Red Rocket pack](https://create.roblox.com/store/asset/7924004700) | 7924004700 | comanche-station | ComancheStation (12) |  |
| [Fallout 4 Airliner Wreck pack](https://create.roblox.com/store/asset/8581118227) | 8581118227 | skyline-stock | SkylineStock (25) |  |
| [Fallout highway pack part 1](https://create.roblox.com/store/asset/8587855708) | 8587855708 | interstate-stock | InterstateStock (47) |  |
| [Fallout 4 Powerline prop pack](https://create.roblox.com/store/asset/8603984443) | 8603984443 | skyline-stock | SkylineStock (1) |  |
| [Fallout  4 transport plane MOD](https://create.roblox.com/store/asset/8634056928) | 8634056928 | webb-stock | WebbStock (58) |  |
| [fallout style jeeps](https://create.roblox.com/store/asset/8723815280) | 8723815280 | jeep-stock, road-stock | — |  |
| [Fallout 4 Brick buildings pack](https://create.roblox.com/store/asset/8812190537) | 8812190537 | brick-stock | BrickStock (106) |  |
| [City Props](https://create.roblox.com/store/asset/6370681139) | 6370681139 | import-store | Salvage (17) |  |
| [Horror House](https://create.roblox.com/store/asset/16703737576) | 16703737576 | import-store | — |  |
| [Casa Favela](https://create.roblox.com/store/asset/115112553794888) | 115112553794888 | import-store | Salvage (2) |  |
| [Trash Pile](https://create.roblox.com/store/asset/8561543679) | 8561543679 | import-store | — |  |
| [Favela Realista](https://create.roblox.com/store/asset/127967694779150) | 127967694779150 | import-store | Salvage (3) |  |
| [Military Base](https://create.roblox.com/store/asset/8764267622) | 8764267622 | import-store | — |  |
| [Barrel fire](https://create.roblox.com/store/asset/11090194940) | 11090194940 | import-store | Salvage (2) |  |
| [Cavalier suit](https://create.roblox.com/store/asset/113154974223040) | 113154974223040 | cavalier-stock | CavalierStock (6) | Selected for the helmet-free suit. |
| [Monaco](https://create.roblox.com/store/asset/4890871181) | 4890871181 | monaco-stock | MonacoStock (12) |  |
| [Morph](https://create.roblox.com/store/asset/1199692396) | 1199692396 | badlands-stock | BadlandsStock (1) |  |
| [Ork outpost](https://create.roblox.com/store/asset/11533712815) | 11533712815 | badlands-stock | BadlandsStock (6) |  |
| [Orc armoury](https://create.roblox.com/store/asset/376735446) | 376735446 | badlands-stock | — |  |
| [Battle Sister](https://create.roblox.com/store/asset/2786966058) | 2786966058 | badlands-stock | BadlandsStock (11), RoadCrewStock (1) |  |
| [Junk gate](https://create.roblox.com/store/asset/1425380377) | 1425380377 | yard-stock | — |  |
| [Cabinet](https://create.roblox.com/store/asset/14081044642) | 14081044642 | yard-stock | YardStock (1) |  |
| [Cabinets](https://create.roblox.com/store/asset/14090992432) | 14090992432 | yard-stock | YardStock (1) |  |
| [Megaloader](https://create.roblox.com/store/asset/7942654072) | 7942654072 | yard-stock | YardStock (3) |  |
| [Industrial vehicles](https://create.roblox.com/store/asset/92537461377809) | 92537461377809 | yard-stock | YardStock (8) |  |
| [Sunset vending](https://create.roblox.com/store/asset/8027789247) | 8027789247 | yard-stock | YardStock (3) |  |
| [Bush](https://create.roblox.com/store/asset/377135574) | 377135574 | yard-stock | — |  |
