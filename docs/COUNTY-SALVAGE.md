# Lease 17 | Creator Store inventory

December 15, 2026. Studio exported 22 free models into private local storage. Inspection found zero scripts in the exported copies. The importer selects static parts from 13 models and two previously acquired favela sources. Raw exports stay outside the place. The build uses the sanitized kit in ServerStorage. Studio reported 36 successful content requests and no failures when preloading the 16 selected pieces. Live experience permissions remain unverified.

| Creator Store model | Creator | Placement or decision |
|---|---|---|
| [Rusted Car](https://create.roblox.com/store/asset/2778622343) | hpzeledon | Oxide shell at the well, Caliche and roadside wrecks |
| [Abandoned Rusty Car #1](https://create.roblox.com/store/asset/8614631575) | xavier2007 | Reserve. Uploader disclaims ownership |
| [Burnt car](https://create.roblox.com/store/asset/12181677045) | pizzapresident3000 | Reserve. Uploader disclaims the base model |
| [rusted truck](https://create.roblox.com/store/asset/4843731877) | letsplayfallout4 | Reserve. 32 parts for one truck |
| [apocalypse pickup decor](https://create.roblox.com/store/asset/8178175195) | fgfgfggfgfg7447 | Abandoned pickups at Lease 17 and across the county |
| [Prop Junk Car Shell](https://create.roblox.com/store/asset/475503981) | Drifting_Cosmo | Seatless, bare-metal shells and the Comanche trophy |
| [Burned Out Car](https://create.roblox.com/store/asset/612770743) | porw2 | Reserve. Alternate burned body |
| [Destroyed sedan](https://create.roblox.com/store/asset/2762685852) | blackcat1407 | Reserve. 76 parts for one car |
| [Oil Rig / Pumpjack](https://create.roblox.com/store/asset/15192621369) | sadfiacs | Last well on the approach to Lease 17. The distant rigs reuse the crane steel |
| [Realistic Oil Pumpjack](https://create.roblox.com/store/asset/13525922265) | Unit5532 | Reserve. 172 parts |
| [Oil Derrick](https://create.roblox.com/store/asset/14143379767) | CarwashJack | Reserve. 497 parts |
| [DeadTree](https://create.roblox.com/store/asset/2545831518) | Viljah | Reserve. Too tall for the camp |
| [Desert Tumbleweed](https://create.roblox.com/store/asset/390052645) | ErickThePresident | Windblown debris at the camp and well |
| [Old Water Tower](https://create.roblox.com/store/asset/18929036939) | OIJULES | Lease 17 water supply |
| [corrugated metal panels (has rusty variants)](https://create.roblox.com/store/asset/18507598434) | Goongys | One corrugated sheet by the cistern |
| [Rubble Pile](https://create.roblox.com/store/asset/11164381023) | PollllloPL2 | Failed masonry on the west end of the row |
| [Old Tire](https://create.roblox.com/store/asset/8130199601) | Trickshotblaster | Loose wheels by the wrecks |
| [Broken Rusty Gas Tank](https://create.roblox.com/store/asset/11651897148) | RealTrey_YT | Broken gas tank beside the well |
| [Modular Industrial Pipes 01](https://create.roblox.com/store/asset/12308956771) | Elttob | One valve from the pipe kit |
| [Better Rust Barrel](https://create.roblox.com/store/asset/13955261499) | Johnny_D3pp | Rusty drums in the oilfields |
| [dead tree 2](https://create.roblox.com/store/asset/13776550029) | Der_Mais | Dead elm beside the east block |
| [Power Box (Mesh)](https://create.roblox.com/store/asset/2545473484) | 980246 | Reserve. The favela meter fits the pole better |

The [Favela Realista](https://create.roblox.com/store/asset/127967694779150) walls and plumbing share their original relative positions. The cistern and electrical meter come from [Casa Favela](https://create.roblox.com/store/asset/115112553794888). These are exterior scenery. The street through the row is open.

## Tools for gameplay work

No third-party plugin was installed. The project already has Rojo, Luau analysis, Selene, Lune, and disposable Studio multiplayer tests.

- [Network Simulator](https://create.roblox.com/docs/studio/network-simulator) is the first choice for testing held input and hit feedback with latency and packet loss. This Studio beta still needs a separate trial.
- [Streaming Debugger](https://create.roblox.com/store/asset/5313525182) could help inspect disappearing scenery on the drive between districts. The store update dates to 2021. Check compatibility before enabling it.
- [Rojo 7](https://create.roblox.com/store/asset/6415005344) could speed up live source edits in a disposable place. Reproducible builds here use the command line.
- [Tag Editor](https://create.roblox.com/store/asset/948084095) is useful when authoring tagged props by hand. The game already adds FieldRunner and CountyDeck in code.
- [Network Debugger](https://create.roblox.com/store/asset/424469275) was last updated in 2016. Prefer the Studio simulator for the first pass.

## City blocks and weather | December 15

The housing uses the sanitized wall and plumbing pair from [Favela Realista](https://create.roblox.com/store/asset/127967694779150) and equipment from [Casa Favela](https://create.roblox.com/store/asset/115112553794888). The two-part housing model spans about 25.4 × 33.9 × 27.4 studs at unit scale. Streets reuse the imported city props, shop fronts, derelicts, tanker equipment and vegetation. The block loader takes objects from the local kit only. All housing is exterior scenery.

| Package | Integration |
| --- | --- |
| [WindShake](https://github.com/boatbomber/WindShake/tree/c2161ba08c1974fbb7716cb83b643097ba72f896) · [MIT license](../licenses/windshake.txt) | Pinned source under `vendor/WindShake`. Rojo maps the entry module, settings and spatial index to StarterPlayerScripts. Nearby brush responds to local storm intensity. Local changes cover a missing camera, per-object cleanup, type annotations and formatting. |
| [spr](https://github.com/Fraktality/spr) · [MIT license](../licenses/spr.txt) | Reuse the existing `src/client/spr.luau` for the Shaft 92 color transition, with three local type annotations corrected. |

Both packages ship with the build. No Studio plugin installation, in-game HTTP download or new account permission is required by these integrations. The headless checks cover source mapping, mesh tags, placement, weather math and cleanup with simulated services. Check actual motion, rendering and frame times in an isolated client.
