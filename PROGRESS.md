# Roundhouse progress

## Monday, December 14 · Pacific

### 00:14 follow-up on the release

Reviewed the clean 66033a2 checkpoint with Claude in T3. Accepted both findings after checking the old restore path and measuring repeated payloads. The old restore path started a fresh raid with one player before any of the original crew could deploy. FLS2 now preserves the original scaling, ordered queue, surviving siege units and their health, positions and timers, plus the warlord's reinforcements and defeat flag. Only older raid codes without a checkpoint go back to dusk. Restarting every raid at dusk would undo the crew's progress. District patrols and loot still reset on load. Cloud DataStore behavior remains unverified.

The second finding concerned the cost of sending the entire town and decision history every 0.18 seconds. Reproduced it with 90 structures. Used snapshot comparisons and sequenced changes instead of scattered manual revision counters because several different systems can mutate the same fields. Missing packets trigger a fresh snapshot. A full state is also sent on load and every 120 updates. Studio measured 8,629 bytes for the full JSON representation, 9 when unchanged, 93 for damage to one structure and 298 for one removal. The first version still sent 6,437 bytes on removal. Deleting rows by index before merging changed rows fixed that case. [Payload and checkpoint measurements](reports/roundhouse-state.json) cover serialized data. They do not establish network speed, frame time or bandwidth in a live server.

The release tests cover 240 wave starts, a 55-to-22 partial wave, invalid boss saves, legacy compatibility, 400 randomized layout mutations and two 360-frame state comparisons. A staged day 50 restored a four-person scaling factor, two living enemies, 34 queued and a damaged boss with one call used. Restoring again after the boss fell kept him out of the wave. The defense advanced to day 51 with the orders still unopened. Checked the yard panel and save round trip after a removal from a 90-building test layout. Removed the temporary Studio fixture. The grid now updates immediately when the crew learns the production perk, and only deployed members receive district rewards. Writing, characters and terrain stayed untouched.

The final [two-client](reports/roundhouse-coop-2.json) and [four-client](reports/roundhouse-coop-4.json) private Studio runs passed 41 checks each, including switching a well off and back on, importing a raid across clients, removing one structure without disturbing its neighbor and completing a leadership handoff. Studio initially returned no test report and then lost its edit-mode connection. Verified the QA copy was clean and reran four clients separately. Both reports use accelerated phases. Controller and mobile tests, a continuous session without skips and live cloud saves remain open.

### 00:00 T3 review and first-person build

Diego put characters, terrain and story on hold. Prioritize mechanics and first-person presentation. See the [ten Studio captures](Concepts/Roundhouse/FieldKit.md) and [Blender notes](art/field/README.md). All five slots have local hard-surface meshes, baked shading, a shared wear texture and an inspection pose on X or controller Y. The renderer retains up to two castings. Native geometry stays visible during loading and on allocation failure. Verified all five meshes and the texture in desktop Studio. Physical controller and low-memory mobile tests remain open. Wrist and trim intersections are still visible from some angles.

Claude in T3 returned two independent reads. The mechanics pass correctly found lingering collision on defeated units, a stalled ready vote after a departure and a vertical mismatch with the crouched camera. Fixed all three. A Studio-only fixture checked collision removal, crouch alignment and a partial automatic refill. Preserved a server-constrained camera origin. Deferred changing network payloads until measured. The midnight review correctly identified a race in the first leadership patch and a zero clock during untimed raids. A connected leader now retains authority even if a guest enters first on a loaded save. On departure, deployed players take priority with deterministic order. Kept save ownership fixed. Retained the existing hostile count and yard health during raids and hid the countdown. No writing changes.

The phase timer pauses when everyone is in the lobby. Wave and boss scaling, production bonuses and rewards use deployed members. Readiness is recalculated as members leave or enter. Each slot has a shared refill time. An interrupted switch cannot move resources across slots. Downed players, riders and queued dialogue no longer strand the victory recap. A staged final raid with a downed player showed the end tree and retained the win after Studio save restoration. Temporary test hooks were removed. The [two-client](reports/roundhouse-coop-2.json) and [four-client](reports/roundhouse-coop-4.json) Studio runs each passed 36 checks including textured slots, exact reserve accounting, leader disconnection, handoff and phase continuity. The tests use phase advances.

Installed verified local Blink and pesde tools and integrated the MIT spr library for inspection. Diego explicitly requested use of his existing Google Cloud machines. The one available CPU VM ran two Luau shards via IAP after startup retries. Removed the temporary remote job, discarded the temporary local key and verified the VM was stopped again. Ordinary runtime charges may apply. No new VM, IAM role or firewall rule. Both [result summaries](reports/roundhouse-campaigns.json) matched local replays with the release tree. The 8,192 runs cover 491,520 simulated days of rules, procedural layouts, growth, alliance exclusions, wave composition and victory gates. They do not simulate enemy movement, client latency or real-time campaigns.

## Sunday, December 13 · Pacific

**Current private candidate** — FalloutLoneStar-Roundhouse.rbxl, built from branch roundhouse. The archive in reports/roundhouse-sha256.txt identifies the local place. Source and captured Studio screens are on the private branch. Binary places are excluded from Git. Checkpoint archives on D include the place. Main remains at the earlier alpha.

### Direction

- Big Spring after two centuries. Empty roundhouse, seized turntable, dead oil leases. Six is stationary forever. Restore its reactor after recovering a governor at Poseidon Oil. No passengers leave on a train.
- Preserve a rowdy, dangerous, physically imposing mutant warboss. Bullhorn stole the horns of the Tank Rats, Stampede and Dog Boys. They come when he calls and fight each other for his crown. Keep his orders out of shared content. They are a server-side interaction after the successful defense on day 50.
- Diego rejected the earlier sentimental backstory. Do not reintroduce it or the discarded factions and companion. Keep railroad jokes scarce outside the yard.
- Original character models, graphics, UI and text. Local game only. No public publication, unrelated places or new cloud charges.

### Coalition and character update

- Seven district contacts use one distinct maximum attribute each. The first pact is primary. Up to three more can join, and every alliance displays its one lockout. Hundred Wells respects an existing corporate contract and otherwise shuts the corporation out. The private crew votes together. When nobody signs, the independent ending remains available.
- The wrist radio can track an individual, report a teammate’s sponsorship and show the relevant rival. After a vote the log names both the ally and the foreclosed choice. The final record and epilogue scroll to fit the full coalition.
- Claude in T3 wrote both manuscripts using the installed avoid-ai-writing skill. The build validates 237 cues. Six documents unlock for the party on pickup and are carried in saves. The story and uncollected pages stay server-side.
- Contoured models include the seven delegates, eight local roles including a separate Inez, hostile collectors, the Ironhides and the player’s fitted gear. Odessa’s veil, gold-trimmed ivory layers, crown and servo draw on Diego’s supplied reference. The character builder uses built-in parametric meshes. Nonuniform Ball parts rendered as round beads in Studio even though the dimensions looked correct in an offline check.
- New tests cover 25 rig hierarchies, 5,040 pact orders, legacy save migration, all 64 discovery masks, late joins and overlapping economic perks. The multiplayer scenario now reaches day 3, uses a guest’s 10 Agility to offer the pact, checks that the host vote cannot pass alone, waits for a strict majority and checks the Republic lockout. Studio automation had to face the speaker before triggering the proximity prompt.
- Staged solo tests verified the corporate trade switch from two hostiles to two guards, a reload with four simultaneous pacts, the Cotton Gin paper, the scene camera and day 60 with four pact outcomes. The release has no staging code.

### What passed

- Luau compilation, 60 days across three difficulties in the rules suite, 8,000 randomized grid states across 2,000 layouts, Rojo build and edit-preview round trip. The release has 12,029 preview descendants.
- Two and four clients in Studio. The party synchronized the name, flag and player origins, built a wall, patched the shed, placed a well, advanced with votes, saw a live raid, received settlers and a market, made purchases and shared shot and reload state. The test advances the end of the first siege deliberately. See reports/roundhouse-coop-2.json and reports/roundhouse-coop-4.json.
- Live single-player QA on a temporary Studio test copy. Used actual sign-on, name and class, Ticket and a class response. Verified the dormant engine, installed the quest item in a staged save and observed 8 power. Verified all three new boss reinforcements, no early pack, the day 51 unopened save, reading the orders, recruiting Inez and seeing water fall from four to two, a second save and reload, day 60 victory and a completed save. A separate unread run left the motive out of the ending. Enter opens the written ending.
- Late scenarios used temporary in-memory Studio setup and accelerated wave clears. The setup never enters the place source or release. No full 60-day continuous playthrough has been performed. Staged Studio views in Concepts/Roundhouse show the actual character models, camera compositions, wrist interface and settlement.

### Review decisions

The current script supersedes the earlier draft and three-way alliance model. Keep the game-facing writing with Claude. The crew’s decision about the drivers costs water or yields scrap. The power and production bonuses still require the stationary engine.

### 11 PM review

Claude found that Inez’s display title hid her model from the scene camera. The dialogue packet now names the actual actor separately. The day skip ignores players still choosing an origin. A strict majority of deployed players can now close a pact ballot. With no majority, all votes must arrive and a tied host choice still wins. This avoids guessing who is AFK or inviting a lone player to sign for a pair. The live four-client test leaves one deployed guest silent at ratification. Follow-up edits from Claude removed dependence on an optional medical ward or a particular refugee outcome and standardized Wendell-7. Kept the late pack marker because a successful defense should lead to a findable clue. Players still need to search it.

A staged day 51 conversation in Studio confirmed the driver rig and close-up. Inez retains scout range. The final two- and four-client Studio runs each passed 28 checks. The four-player ballot passed with one idle guest. The saved [cast gallery](Concepts/Roundhouse/Cast.md) shows the in-engine models and the wrist controls.

### December 13 · 23:09 follow-up

Claude in T3 reviewed 2d06718 read-only and checked both manuscripts twice. Accepted the host vacancy and departure issue for the next networking pass. The server needs to elect a deployed leader without writing over another owner's campaign. The proposed owner change needs a separate load and access test. Kept the two-person majority requirement because one idle or downed guest should not authorize a permanent exclusive pact. The writing review found repetition in faction endings. Diego requested a hold on creative writing, so no manuscript changes. His requested [world book](docs/Lone-Star-World-Book.md) is a full-spoiler reference assembled by `.tools/lune.exe run scripts/handbook.luau` from the current sources. All 237 authored lines are included once. Gameplay documentation stays outside the game.

Diego rejected the rounded primitive models. Replacing them with skinned Blender meshes now takes visual priority. The early gallery is a historical record. New gallery captures must come from the running private place.

### December 13 · 23:46 · Skinned cast

The [gallery](Concepts/Roundhouse/Cast.md) now shows the Blender models in Studio. [Authoring notes](art/cast/README.md) cover the downloaded CC0 data, 14 editable armatures, Raea and the compressed client meshes. There are 130,592 triangles across the 14 unique human roles, including 17,499 on Odessa and 11,799 on Treadwell. The original server rigs remain functional as distant geometry and as a compatibility fallback. The player shells, robots and enemies have not received this conversion.

The first test showed stretched bones because EditableMesh requires bind poses in mesh coordinates. Native Bone instances use relative positions. A 16-actor crowd then exhausted the desktop budget with only 9 loaded. Fixed topology raised this to 15. Lowering triangle counts, removing covered surfaces and protecting the nearest actors got the final crowd to 16 of 16, including two repeated outfits sharing underlying meshes. The client reported 146,990 triangles and changed head transforms on all 16 within 0.45 seconds. The final two-client and four-client Studio runs passed 29 checks each, including a skinned emissary with face bones on every client. Those runs advance phases for testing. The on-location Odessa dialogue and staged group portraits came from the final client. Raea flagged disconnected detail pieces on all 14 assets. Reviewed the portraits, corrected the armor and hat overlap and retained the small fittings. There is still minor belt and trim clipping. Further animation, weathering, silhouette variety and testing on smaller devices remain open. No publishing or external mesh host was used.

The world book was also delivered as a private Markdown file in Diego's Drive after local links failed on his phone. Its SHA-256 matched the source and Drive reported no sharing. Keep creative writing on hold pending Diego's direction.

### Open work in priority order

1. Play a normal solo opening and group run without test skips. Tune salvage, siege pacing, recoverability, pressure on the back of the shed and AI navigation around stepped walls. Check day 50 loot access near obstacles. Verify late co-op stability and saved campaigns across host changes.
2. Hold character, terrain and story revisions until requested. Later, increase signs of abandoned domestic life around the roundhouse and make the western horizon less uniform. Improve vehicle wheel movement, character motion, facial detail, first-person surfaces and scene lighting. The human NPCs are skinned Blender meshes up close. First-person castings also use Blender geometry. The current visual target remains a work in progress.
3. When writing resumes, add deeper character-specific district quests and consequences. Working narrative beats are short text exchanges and radio captions. Sound production, a fuller campaign script and faction-specific encounter sets still need work.
4. Expand destruction beyond combat structures and marked containers. Check structure placement against decorative obstructions, progression costs, performance with 90 buildings and the full four-player late-wave budget.
5. Keep Studio save codes and live storage separate. Live datastore and Roblox public text filtering require a networked place for full verification. Never claim those have passed on the strength of a Studio test.

The hourly review script uses a single-line T3 brief, one thread per local hour, and stores critique privately. Read returned findings independently and record decisions. Use the waterfall gates in docs/ROUNDHOUSE.md for the remaining time. End scheduled work by 9 PM Pacific on December 16.
