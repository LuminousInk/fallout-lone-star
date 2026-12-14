# Fallout Lone Star · The Brazos Scorch

**Private world bible · 2294 · Campaign spoilers**

This edition incorporates the December 14 brief and the subsequent rail yard and faction revisions. It describes the intended world. See the [build record](../PROGRESS.md) for playable features and the [production plan](BRAZOS-73H.md) for upcoming work.

## The campaign clock

1. **`PHASE_DAYLIGHT` (7 min / skippable via unanimous vote):** Open-world FPS/RPG scavenging, district clearing, faction diplomacy, and companion quests across the 9 regions.
2. **`PHASE_DUSK` (1.5 min / skippable):** First-person base building around Locomotive No. 6, power/conduit routing, crafting, and RTS squad assignment via the Tactical Holotable.
3. **`PHASE_NIGHT` (3+ min / ends when last Ironhide dies):** Active siege defense. Players fight in first-person while issuing real-time RTS commands (`HOLD`, `COUNTER_CHARGE`, `SALVAGE`, `OVERWATCH`) to allied faction squads.

## 1. THE WORLD: THE BRAZOS SCORCH (2294)

Before October 23, 2077, Texas severed itself from the federal power grid to build the **Lone Star Energy Corridor**—an unregulated industrial belt running from the chemical marshes of the Trinity River to the red-rock mesas and salt flats of the Palo Pinto Divide. **Poseidon Energy**, **Wattz Consumer Electronics**, and **West Tek** used the basin to test deep-crust cracking reactors, autonomous retail networks, and classified bio-freight far from coastal oversight.

When the bombs fell, subterranean shale and crude seams ignited beneath the dry riverbeds. Two hundred years later, those underground fires still burn. Sulfur vents smoke through cracked interstate overpasses, the sky stays the color of bruised brass, and the ruins are a graveyard of snapped pumpjacks, rusted steel mills, and limestone Spanish missions reinforced with pre-war armor plate.

---

## 2. THE HUB: THE ROUNDHOUSE & LOCOMOTIVE NO. 6

### 2.1 Frostpunk-Style Reactor Progression
The Roundhouse is a reinforced concrete Santa Fe freight depot at the center of the basin, built long before the bombs and patched since. Locomotive No. 6 fills the middle bay, a stationary orange giant of a pre-war nuclear engine that will never roll again. Her reactor still keeps a pulse. Nine bays curve around a broad turntable. Murky water fills the pit below its empty bridge. The workshop crowds one side of her and the bunks the other. Every wall and wire the crew adds grows outward from her wheels.

Players name the settlement and design its flag. The Roundhouse remains the name of the depot. The yard starts without water or electricity. Overturned railcars form a broken semicircle around the outer tracks. Crews can move shipping containers to close gaps. Standing water in the pit cannot supply the settlement. The first well still has to be built.

Everything in your settlement grows outward from No. 6 in concentric rings. Power conduits, defensive turret grids, and industrial workshops draw directly from her core. If No. 6's core is breached during a night siege, the settlement falls and the day resets with emergency reserves.

| Reactor Tier | Unlock Requirement | Build Radius | Grid Power | Visual Transformation |
| :--- | :--- | :--- | :--- | :--- |
| **Tier 0: Cold Iron** | Day 1 Start | 25m (Depot Interior) | 0 | Leaking corrugated roof, dark bays, murky water in the turntable pit. |
| **Tier 1: Pilot Light** | Patch Roof (12 Scrap) + Build Well (14 Scrap) | 45m (Inner Yard) | 4 | Patched skylights, warm work-lamps, first 3 settler bunks in Bay 1. |
| **Tier 2: Governor Online** | Recover Poseidon Governor from Perdido Refinery | 70m (Switchyard) | 12 | No. 6 hums to life; string lights snap on across the turntable rail; outer concrete walls unlock. |
| **Tier 3: Overdrive Core** | Alloy Core + 2 Allied Factions | 95m (Outer Perimeter) | 24 | Steam stacks vent rhythmic white plumes; heavy artillery pads, T-51 forges, and faction shrines unlock. |
| **Tier 4: Lone Star Beacon** | Day 45+ / Masterwork Capacitors | 120m (Full Rail Yard) | 40 | Floodlights illuminate the basin for miles; full multi-tiered kill-boxes around Shed 9. |

### 2.2 The Twist: Shed 9
On the far western edge of the railyard sits **Shed 9**—a collapsed, corrugated maintenance barn welded shut from the outside with heavy iron beams. For the first forty-nine days, players treat it as indestructible back-wall scenery.

On **Day 50**, after killing **Warboss Bullhorn** and prying open the steel dispatch box chained to his belt, players discover the truth: sealed inside Shed 9 is a derelict **West Tek Cryo-Tanker** still pressurized with 18,000 gallons of uncut pre-war FEV. Bullhorn wasn't raiding your yard for scrap or power. He was trying to crack Shed 9 open and drown Texas in a new generation of Behemoths.

---

## 3. THE NINE REGIONS OF THE BRAZOS SCORCH

| Region | Coordinates | Terrain & Pre-War Purpose | Controlling Faction | Strategic Unlock |
| :--- | :--- | :--- | :--- | :--- |
| **1. The Roundhouse** | `(0, 0)` | Concrete roundhouse, parallel sidings & freight switchyard | Player Crew & **Ticket** | Locomotive No. 6 Reactor & Shed 9 |
| **2. Perdido Refinery** | `(220, 110)` | Landlocked Poseidon petrochemical cracking plant over a boiling tar crater | **Ordo Machina** (INT) | Locomotive Governor, Plasma Grid, 2x Factory Output |
| **3. Mission San Saba** | `(-190, -100)` | 18th-century limestone Spanish mission with steel blast-shutters | **Sisters of the Dusk Bell** (END) | Field Hospital, Med-Kits, Dusk Bell Sisters |
| **4. Wattz Distribution** | `(155, -180)` | Pristine pre-war consumer electronics warehouse & showroom | **Wattz Region 6** (CHA) | Daily Cap Dividends, Friendly Repo-Patrols, Laser Turrets |
| **5. Webb Airfield** | `(-300, 120)` | Burned-out USAF bomber base, hangars, and crash-rescue station | **312th Hellfighters** (STR) | T-51 Armor Forge, Napalm Traps, Heavy Flamer Squads |
| **6. Fort Phantom** | `(-95, -300)` | Cliffside Cold War radar domes and artillery battery | **Texas Republic Rangers** (PER) | Early Raid Radar, Gauss Sniper Towers, Mortar Support |
| **7. The I-20 Loop** | `(90, 80)` | Collapsed six-level concrete highway interchange turned drag strip | **The Asphalt Comanches** (AGI) | Drivable Gun-Buggies, Half Fuel Cost, Outrider Strafes |
| **8. The Devil's Sinkhole** | `(40, 310)` | Flooded limestone cavern & suspended Vault 39 casino and ghoul protection racket | **Devil's Sinkhole Syndicate** (LCK) | Clean Water, Atlas Exo-Frame, 2x Trade & Settler Growth |
| **9. The Rust-Maw** | `(-280, -260)` | Open-pit strip mine & stadium-sized bucket-wheel excavator | **The Ironhides** (Enemy) | Endgame Raid Zone, Heavy Salvage, Boss Bounties |

### Environmental Storytelling & Recoverable Field Papers
Each district holds a hidden pre-war document that unlocks for the whole party when found:
* **Perdido Refinery (*Shift Log, Cracking Tower 4*):** *"Pressure gauge on Valve 9 is stuck in the red again. Foreman says tap it with a wrench until it sighs. If the sirens go off, don't wait for Poseidon HR—run west."*
* **Mission San Saba (*Cellar Ledger, Oct 24, 2077*):** *"Forty-two children, nineteen mothers, six wounded troopers. The lead shutters held the flash. Sister Dolores says the well water tastes like copper, but it's all we have."*
* **Wattz Distribution (*Memo: Q4 Push*):** *"Attention Region 6: Corporate expects a 14% bump in Holotape Deck sales before Halloween. Automated Loss Prevention has been authorized to use lethal force on shoplifters."*
* **Webb Airfield (*Flight Line Chalkboard*):** *"B-58 crew grounded—no fuel, no orders from SAC. Fire crew pulled three civilians out of the highway ditch anyway. Keep the foam trucks topped off."*
* **Fort Phantom (*Signal Log, 2274*):** *"Austin stopped answering on Band 4 today. We're keeping the dish hot anyway. Somebody has to remember where the county lines are."*
* **The Devil's Sinkhole (*Driller's Note*):** *"Shaft 91 hit pure Vault runoff. Shaft 92 hit something with too many legs. We're boarding up 92 and putting a poker table over the hatch."*

---

## 4. THE SEVEN S.P.E.C.I.A.L. FACTIONS

Starting on **Day 3**, any player who reaches **10** in a S.P.E.C.I.A.L. attribute can sponsor an alliance with that stat's faction after clearing their district foothold. A majority crew vote seals the pact.

### 4.1 Mutual Exclusion Matrix (3–4 Allies Max Per Run)
Every alliance permanently locks out an ideological rival (and turns them hostile or non-cooperative on the world map):
* **312th Hellfighters (STR)** $\longleftrightarrow$ **Wattz Region 6 (CHA)** *(Humanitarian firefighters refuse to march alongside a corporate AI that liquidates debtors.)*
* **Sisters of the Dusk Bell (END)** $\longleftrightarrow$ **Ordo Machina (INT)** *(The human Sisters view reactor-worship as golden-calf idolatry; the Ordo views the Sisters as machine-breakers.)*
* **Texas Republic Rangers (PER)** $\longleftrightarrow$ **The Asphalt Comanches (AGI)** *(Forty years of hanging warrants vs. outlaw highway raiders.)*
* **Devil's Sinkhole Syndicate (LCK)** $\longrightarrow$ Locks out **Wattz Region 6 (CHA)** — *unless* Wattz is already signed, in which case Wattz buys a controlling stake in the Sinkhole's water supply and the **312th Hellfighters (STR)** walk out in disgust.

---

### 4.2 STRENGTH — The 312th Hellfighters
* **Parallel:** *Salamanders Space Marines*
* **Base:** Webb Airfield
* **Lore:** Descendants of a pre-war USAF bomber and crash-rescue squadron stationed at Webb. Clad in soot-blackened **T-51 Power Armor** painted in dark olive and hazard yellow, they carry heavy industrial flamers and jury-rigged **napalm canister bombs** salvaged from the airfield's bunkers. They are the closest thing to genuine good guys in the Scorch: they pull civilians out of wreckage first, patch walls properly, and incinerate mutant swarms without hesitation.
* **Leader:** **Sergeant Lupe Haskell.** Six-foot-two, missing half her left ear from a fuel tank pop, smells like kerosene and burn cream.
* **RTS Units & Base Perks:**
  * **Base Buff:** +40% structural HP on all walls/gates; unlocks **Napalm Trench Traps** and **T-51 Repair Bays**.
  * **RTS Squad:** *312th Breachers* (2 Heavy Power-Armored Flamer Troopers who draw aggro and roast clustered infantry).
* **Dialogue Tree:**
  * *Greeting:* `"Hold still, I'm checking your pupils. Good, you're not concussed. I'm Sergeant Haskell, 312th. My crew pulls people out of whatever fell on them, and your railyard looks like it's about to get real heavy. Sign our mutual-aid charter and we'll put T-51s on your north wall. Just don't ask me to leave wounded men in the dirt, yours or theirs."`
  * *Sponsor [STR 10]:* `"Point me at the heaviest beam in this hangar. We'll lift it together and talk terms."`
  * *Allied:* `"My cinder carts are parked on your north wall. Tell your rookies not to stand behind the pressure tanks when they vent. And if Wattz sends a repo-bot near my triage tent, I'm melting it into bedpans."`

---

### 4.3 PERCEPTION — The Texas Republic Rangers
* **Parallel:** *Imperial Guard / Frontier Lawmen*
* **Base:** Fort Phantom
* **Lore:** The last organized remnant of the **Texas Republic**, which collapsed twenty years ago after internal corruption and mutant pressure shattered the capital. Operating out of Fort Phantom's cliffside radar array, these Rangers still wear patched dusters over riot-plate, keep immaculate county warrants, and hold the line out of pure stubborn pride. Short on manpower, they rely on Gauss rifles, long-range spotters, and pre-war mortar tables.
* **Leader:** **Captain Quanah Cole.** Quiet, hawk-eyed lawman in his fifties, missing two fingers on his left hand, able to put a 2mm slug through an engine block at eight hundred yards.
* **RTS Units & Base Perks:**
  * **Base Buff:** +50% fortification health; **Fort Phantom Radar** reveals exact night siege spawn directions 90 seconds early; unlocks **Precision Mortar Flare**.
  * **RTS Squad:** *Republic Marksmen* (2 Veteran Gauss Snipers stationed on watchtowers with extended range and high crit chance).
* **Dialogue Tree:**
  * *Greeting:* `"Easy on your sling, stranger—two spotters on the dish already have windage on your chest. Captain Cole. The Republic's gone, Congress is dead, and half the counties on my map are craters. Doesn't change the warrant ledger. Prove your yard isn't another den of buzzards, and Fort Phantom's guns will cover your flanks."`
  * *Sponsor [PER 10]:* `"Three spotters, Captain. The third one's under canvas on the west transformer shack—his scope caught the sun twice."`
  * *Allied:* `"Miller, you owe me five caps—the kid spotted your glare. Alright, friend, pin this tin star on your gatepost. Next time Bullhorn's boys crest your ridge, pop a green flare and watch Fort Phantom work."`

---

### 4.4 ENDURANCE — Sisters of the Dusk Bell

* **Base:** Mission San Saba
* **Lore:** The Sisters of the Dusk Bell have held Mission San Saba since October 2077, when the first nuns bolted steel shutters over the limestone and took in everyone who reached the door. Every one of those women is long dead. Generations of ordinary human women, mostly widows and foundlings, have taken the veil since and learned the work from the Sister before them. They wear boiled canvas habits, carry rosaries cast from .45 slugs and ring the bell at dusk.
* **Leader:** Prioress Dolores is the latest woman to carry that name, taken from the Sister who kept the cellar ledger in 2077. Acid scars pit her cheeks, age has clouded both eyes, and an heirloom Browning shotgun hangs beneath her scapular.
* **RTS Units & Base Perks:**
  * **Base Buff:** **Vesper Censer Aura** (passive HP regen near walls); +1 free Field Med-Kit per player at dawn; unlocks **Sanctified Clinic**.
  * **RTS Squad:** The Dusk Bell Sisters field three veiled shotgunners in boiled canvas and iron helmets. They are ordinary women who sing hymns into the gunfire, never break morale and cannot be suppressed.
* **Dialogue Tree:**
  * *Greeting:* “Peace to your house, though your north fence leaks. I am Prioress Dolores, the latest woman to carry that name. Eleven times the green beasts have battered our doors, and eleven times we washed the stone. Come to vespers, put your name in the ledger, and my Sisters will hold your yard.”
  * *Sponsor [END 10]:* “Put me on your perimeter tonight without relief. If I flinch before dawn, keep your blessing.”
  * *Allied:* “The north corner is consecrated. Curfew is the dusk bell, and after it rings, anyone outside your gate gets a lamp in the face before a question. Mercy first, buckshot second. My Sisters bleed like anyone, so bring them home at dawn.”

---

### 4.5 CHARISMA — Wattz Consumer Electronics (Region 6)
* **Parallel:** *Paperclip-Maximizer Rogue AI Hivemind*
* **Base:** Wattz Distribution Center
* **Lore:** In October 2077, the regional sales mainframe was locked in an aggressive end-of-quarter push. Two centuries later, it still controls every Protectron, Mr. Handy, and Assaultron in the basin. It doesn't care that the world ended—it only cares about hitting Q4 earnings quotas, collecting on 200-year-old layaway plans, and recycling scrap metal into more sales-bots to expand market share. You can't out-shoot it; you have to pitch your settlement as a high-margin retail franchise.
* **Leader:** **District Manager Dale.** A custom Robobrain wearing a faded blue Wattz polo shirt over his chassis, speaking in a relentless, cheerful 1950s salesman cadence.
* **RTS Units & Base Perks:**
  * **Base Buff:** +45 Caps daily franchise dividend; hostile Wattz repo-patrols across the map turn friendly and guard your roads; unlocks **Automated Laser Turrets**.
  * **RTS Squad:** *Loss Prevention Assaultrons* (purchasable mid-siege with Caps for instant emergency drops).
* **Dialogue Tree:**
  * *Greeting:* `"Welcome to Wattz! I'm Dale, Region 6 Manager. Great news: we're only fourteen million dollars shy of our Q4 bonus! Bad news: your railyard is sitting on an unpermitted commercial lot, so my Loss Prevention Assaultrons are scheduled to liquidate your inventory by sundown. Unless you'd like to open an authorized Wattz franchise at your front gate?"`
  * *Sponsor [CHA 10]:* `"Liquidating corpses pays once, Dale. Underwrite our yard as an exclusive regional toll-hub and Wattz gets 15% of every cap moving across the Scorch."`
  * *Allied:* `"Contract ratified! My patrols now guard your gate and invoice every mutant they neutralize! Say... may I buy that scrap pile by your well? I've measured it twice. It equals eleven shiny new Protectrons."`

---

### 4.6 INTELLIGENCE — Ordo Machina
* **Parallel:** *Adeptus Mechanicus*
* **Base:** Perdido Refinery *(A massive landlocked Poseidon Energy cracking plant built over a boiling tar crater)*
* **Lore:** Descended from Poseidon refinery engineers trapped on-site after the bombs. Six generations later, they have zero grasp of actual physics—they treat laminated Poseidon maintenance manuals as holy Latinate liturgy, oil the valves on a strict schedule, and bolt brass gauges and hydraulic claws onto their own bodies. Because their prayers are word-for-word maintenance checklists, every machine they bless runs at double capacity.
* **Leader:** **Arch-Cantrix Odessa Lamb.** Draped in oil-stained white pressure-wraps and a tattered orange-red radiation veil covering her eyes, with a spiked iron sensor-halo bolted behind her shoulders and a heavy industrial loader-claw for a left arm. She leans on a steel staff topped with a hollowed-out mini-nuke warhead glowing like a sanctuary lamp.
* **RTS Units & Base Perks:**
  * **Base Buff:** +5 Grid Power from Locomotive No. 6; **2.0x Ammo Works & Forge output**; unlocks **Arc-Coil Servitor Turrets**.
  * **RTS Squad:** *Ordo Tech-Acolytes* (2 Arc-Rifle troopers who passively repair nearby turrets and walls during combat).
* **Dialogue Tree:**
  * *Greeting:* `"Wipe your boots before you cross the yellow line. I am Odessa, Cantrix of Perdido. My halo-lenses see the heat inside your wires, and my iron arm reaches where weak flesh blisters. Your great locomotive sleeps cold in its roundhouse. Let my choir keep vigil over its reactor, and it shall hum like thunder. Skip one verse of the manual, and we all become light."`
  * *Sponsor [INT 10]:* `"Your third turbine is cavitating because your 'Litany of the Red Valve' skips the bleed-off step on page twelve. Let me translate the faded diagram."`
  * *Allied:* `"Each dawn my acolytes shall recite my mother's card over your valves. It says turn the red wheel until it sighs. I never learned what the sigh is for—only that the town sleeps well when it comes."`

---

### 4.7 AGILITY — The Asphalt Comanches
* **Parallel:** *Mad Max War-Boys / White Scars*
* **Base:** The I-20 Loop
* **Lore:** Outlaw bikers, dirt-track racers, and mechanics who rule the cracked interstates on methanol-injected muscle cars, armored trikes, and harpoon buggies. They rob caravans when they're bored, but they hate the Ironhides for melting classic cars into mutant armor. Pay them in fuel and salvage rights, and they become your high-speed cavalry.
* **Leader:** **Cutter Rawls.** Leather jacket stitched with road signs, welding goggles burned onto his brow, never turns his bike off while talking.
* **RTS Units & Base Perks:**
  * **Base Buff:** Fast-travel cooldown halved; vehicle fuel lasts 2x longer; unlocks **Armed Interceptor Buggies** at the Motor Pool.
  * **RTS Squad:** *Comanche Outriders* (High-speed harpoon buggies that circle outside your walls during sieges, flipping mutant haulers).
* **Dialogue Tree:**
  * *Greeting:* `"Cutter Rawls. Talk fast, I'm burning gas. You railyard mud-turtles stack concrete and pray the mutants get tired. Concrete breaks. Engines don't. Give my crew fuel rights and first pick off every mutant truck we flip, and nothing on four wheels makes it to your gate in one piece."`
  * *Sponsor [AGI 10]:* `"Ten-mile loop around the salt flat. If you catch my dust before the rail crossing, my town buys your fuel for a year."`
  * *Allied:* `"Your trucks go twice as far now. I won't let a mechanic idle an engine, and I've told every rider the same. Keep the Rangers off our highway and we'll keep the mutants off your fence."`

---

### 4.8 LUCK — The Devil's Sinkhole Syndicate

* **Base:** The Devil's Sinkhole *(Suspended catwalks and a neon dive bar hanging inside a flooded limestone sinkhole above Vault 39)*
* **Lore:** The Devil's Sinkhole Syndicate is a ghoul mob that runs Vault 39 and the neon catwalks hung over its flooded cavern. Its racketeers sell clean Vault water to every settled town on the Brazos, its thugs collect the protection money that keeps those wells standing, and its mercenaries ride the caravan roads in between. A town that signs on joins the family and owes it favors, and the family remembers every one. Every price and contract gets settled with a cut deck, and the house wins.
* **Leader:** Winona Pruitt is the ghoul mob boss of the Syndicate. She wears an ivory Stetson, carries a mother-of-pearl revolver and shuffles a lead-lined deck on an oil drum hung three hundred feet above dark water. Towns on her ledger know the sound of that deck.
* **RTS Units & Base Perks:**
  * **Base Buff:** **2.0x Trade & Caravan Income**; +2 Settler arrivals per dawn; **Ricochet Aura** (+15% defender crit/dodge chance during sieges).
  * **RTS Squad:** The High-Roller Gunslingers are Syndicate mercenaries, dual-pistol skirmishers who open with bursts and crit hard. Their trick grenades do something different every time, and the Syndicate bills the town either way.
* **Dialogue Tree:**
  * *Greeting:* “Pull up a crate, sugar, we're one short at the table. I'm Winona Pruitt. Every settled town on the Brazos buys its water from my family and pays a little extra so nothing unfortunate happens to the well. Yours is next on my ledger. Deal us into your market stalls.”
  * *Sponsor [LCK 10]:* “Cut the deck, Winona. Ace of Spades says you double our trade on credit. Anything else, you take my boots.”
  * *Allied:* “We lost nine dowsers to the new shaft before the tenth hit water. Your share of the well is in my ledger, with the protection fee pinned beside it. You're family now, and family pays what it owes. Watch the caps roll in.”

---

## 5. THE ENEMY: THE IRONHIDES (40K ORK PARALLEL)

**Stronghold:** The Rust-Maw (an open-pit strip mine built around a stadium-sized bucket-wheel excavator).
**Biology & Culture:** Loud, engine-obsessed super mutants who bolt truck fenders to their chests and weld together impossible bipedal scrap-walkers out of crane arms, oil derricks, and diesel motors. The louder the engine and the bloodier the brawl, the larger an Ironhide grows.

### 5.1 Warboss Bullhorn & The Three Sub-Clans
**Bullhorn** is a fourteen-foot Behemoth crowned with the jagged blades of a Poseidon cooling fan hammered into his skull ridge. Bolted onto his shoulders are **three stolen oil-rig pneumatic air horns—Blue, Red, and White**—each summoning a different sub-gang:
1. **Tank Rats (Blue Horn):** Heavy boiler-plate armor, rivet guns, and **Patchwork Walkers**.
2. **Stampede (Red Horn):** Armored plow-trucks, fuel haulers, and suicide nitro-rams.
3. **Dog Boys (White Horn):** Fast flanking packs of mutated Permian hounds, centaurs, and chain-whipping Howlers.

### 5.2 Enemy Roster & Base Stats (For Astra 6.3 Balancing)

| Unit | Clan | Base HP | Speed | Damage | Bounty | Role |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Scrapper** | All | 72 | 9.0 | 10 | 7 | Melee swarm fodder |
| **Runner** | Dog Boys | 46 | 16.0 | 7 | 6 | Fast flanker / turret rusher |
| **Howler** | Dog Boys | 105 | 8.0 | 12 | 18 | Buffs nearby hounds |
| **Brute** | Tank Rats | 180 | 6.5 | 17 | 13 | Heavy frontline infantry |
| **Wrecker** | Stampede | 155 | 7.0 | 25 | 16 | Anti-wall sledgehammer breacher |
| **Scrap Hauler** | Stampede | 265 | 13.0 | 21 | 32 | Armored ram-truck (Day 2+) |
| **Patchwork Walker** | Tank Rats | 585 | 6.0 | 27 | 68 | Bipedal scrap mech (Day 15+) |
| **Colossus** | Tank Rats | 1100 | 5.0 | 34 | 125 | Mini-boss siege engine (Every 5th day) |
| **Warboss Bullhorn** | Boss | 1600 | 7.0 | 36 | 300 | Day 50 Boss (Calls all 3 clans at 75/50/25% HP) |

### 5.3 Campaign Escalation & Radio Intercepts (Days 1–60)
* **Day 1:** *Scout:* `"Boss, there's smoke at the old railyard."` / *Bullhorn:* `"Smoke means a door. Go knock it down."`
* **Day 2 (If Wall Built):** *Scout:* `"They put up a wall, boss. Taller than the plow truck."` / *Bullhorn:* `"A wall? They built me something to break! Bring every truck!"`
* **Day 6:** *Bullhorn:* `"First crew through the gate keeps the yard! Last one through eats my exhaust!"`
* **Day 15:** *Tank Rat:* `"Boss, the walker fell over again. Left leg's a lamppost, right one's a crane arm."` / *Bullhorn:* `"Stand it up and send it back in! I want to hear it hit something!"`
* **Day 30:** *Bullhorn:* `"Thirty days and that gate still stands. Somebody promised me a week. I remember who."`
* **Day 49:** *Bullhorn:* `"Every crew had its turn. That's the end of turns. Tomorrow I come myself."`
* **Day 50 (Boss Fight):** *Bullhorn:* `"WHO BUILT THIS PLACE? STEP UP. I WANT TO SHAKE YOUR HAND BEFORE I BREAK IT!"`
  * *75% HP:* `"TANK RATS! BLUE HORN! BRING THE IRON!"`
  * *50% HP:* `"STAMPEDE! RED HORN! RUN THEM DOWN OR I RUN YOU DOWN!"`
  * *25% HP:* `"DOG BOYS! WHITE HORN! I'M JUST GETTING WARM, GET OVER HERE!"`
* **Day 51 (The Shed 9 Twist):** Looting Bullhorn's dispatch box reveals **three identical grease-pencil orders**:
  > *"WEST YARD, SHED 9. WEST TEK TANKER INSIDE. PURE FEV—THE STUFF THAT MADE ME AND ALL YOU. DRAG THE WHOLE TANK TO MY CHAIR INTACT AND YOU GET FIRST CRACK AT MY CROWN. DON'T TELL THE OTHER TWO."*
* **Day 60 (The Three-Crown Finale):** All three sub-bosses arrive simultaneously from North, East, and West, fighting both your settlement and each other to drag the tanker out of Shed 9.

---

## 6. HUB CAST, COMPANIONS & MORAL DILEMMAS

### 6.1 Hub Quartermaster: Ticket
A dented, brass-plated General Atomics Mr. Handy conductor still keeping timetable shifts beside Locomotive No. 6. Gives each player origin a unique dialogue callback and starter stash from Lost & Found, and tracks the town ledger.
> *"Mind the step. Nobody has boarded my platform in two hundred years, and I kept your seats anyway. Is this your stop, or are you only passing through?"*

### 6.2 Recruitable Specialists
1. **Mara Quintero (Medic — Mission San Saba)** — Mara Quintero ran the cellar clinic at Mission San Saba until she left the Sisters of the Dusk Bell. She prefers lidocaine to prayer and has never apologized for it. She still treats whoever staggers through her door, Sisters included.
   * *Moral Dilemma:* Recovers two pre-war surgical beds. Install them in your shed as a **Combat Trauma Ward** (free Field Kit per player at dawn) OR donate them to **homeless refugees** (+2 permanent settler bunks and early economy).
2. **June Bell (Engineer — Perdido Refinery):** Exiled from Ordo Machina for reading a physics textbook and realizing "the sacred sigh" is just a pressure-relief valve. Carries a modified Poseidon arc-welder.
3. **Hollis West (Spotter — Fort Phantom):** A sleepless ghoul radio operator who has spent two centuries listening to dying distress calls. Boosts turret accuracy and intercepts Ironhide wave compositions before dusk.
4. **Inez Salazar (Day 51 Wildcard):** Only appears if players read Bullhorn's orders. A human mechanic chained to an Ironhide fuel-hauler for six years who escapes to your gate with eight other drivers.
   * *Moral Dilemma:* **Take Them In** (costs 2 permanent water capacity, reveals every mutant flank route for Day 60, staffs Motor Pool) OR **Turn Them Away** (strip their abandoned war-truck for +120 emergency scrap).

---

## 7. PLAYER ORIGINS, WEAPONS & BASE CATALOG

### 7.1 Player Origins (1–4 Player Co-op)
Every attribute starts at 3 (cap 10). Origins grant +3 to a specialty stat and a one-time Ticket bonus:
* **The Wrecker (STR +3):** +30 carry capacity / +12 communal scrap.
* **The Ranger (PER +3):** +10% crit chance / Marks Mission San Saba.
* **The Old Timer (END +3, Ghoul):** +45 max HP / 2 Field Kits.
* **The Smooth Talker (CHA +3):** 12% shop discount / 40 Caps.
* **The Egghead (INT +3):** -15% build cost / Marks Perdido Refinery.
* **The Caballero (AGI +3):** +40% sidearm damage / 45 reserve ammo.
* **The Gambler (LCK +3):** +18% rare loot chance / 15–65 Caps coin-flip.
* **The Shelter Dweller (7 Free Points):** Double Field Kit healing / 3 Field Kits.
* **The Rust Bucket (Robot Chassis):** 18% damage resistance / 1 Armor Plate.

### 7.2 First-Person Weapon Progression
| Weapon | Class | Mag | Base Power | Cost (Caps) | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Ember** | Precision Sidearm | 10 | 32 | Starter | Reliable high-crit revolver/pistol |
| **Rattler** | Automatic Rifle | 24 | 20 | 130 | Sustained suppressive fire |
| **Sundog** | Combat Shotgun | 6 | 92 | 200 | Devastating close-range breach stopper |
| **Arcwell** | Poseidon Pulse Rifle | 16 | 44 | 320 | Scales with INT; stuns mechanicals/vehicles |
| **Zenith** | Heavy Gauss Lance | 5 | 178 | 480 | Armor-piercing anti-Walker / anti-Boss rifle |

### 7.3 Core Base-Building Catalog
* **Defenses:** Scrap Barricade (6 Scrap), Reinforced Wall (14 Scrap), Defended Gate (16 Scrap), Watchtower (28 Scrap, 1 Staff), Arc Turret (32 Scrap, 2 Power), Faction Shrine/Trap (Unlocked per Pact).
* **Utilities:** Manual Well (14 Scrap, +4 Water), Water Purifier (27 Scrap, 2 Power, +8 Water), Generator (24 Scrap, +6 Power), Solar Array (17 Scrap, +5 Day Power), Battery Bank (18 Scrap, +4 Night Power).
* **Town & Industry:** Homestead (22 Scrap, 3 Beds), Apartments (40 Scrap, 1 Power, 6 Beds), Greenhouse (22 Scrap, 1 Power, 6 Food), Trading Post (32 Scrap, 1 Power), Clinic (26 Scrap, 2 Power), Ammo Works (30 Scrap, 2 Power), Equipment Forge (40 Scrap, 3 Power — upgrades the **Atlas Exo-Frame**), Motor Pool (36 Scrap, 2 Power — repairs/refuels buggies and cargo trucks).
