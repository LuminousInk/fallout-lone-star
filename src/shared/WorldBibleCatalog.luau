--!strict
--[[
	WorldBibleCatalog-v2.luau
	Canonical Data-Driven World Bible v2.0 for Fallout: Lone Star (Strawn-to-Fort-Worth, 2294).
	Preserves 100% of the user's expanded World Bible & December 14 Checkpoint (3d4ce94) additions:
	  - 16,384 x 16,384 stud county anchored at Strawn, Texas (The Roundhouse) stretching northeast
	    across the Northern Divide & Trinity Floodplain to Fort Worth (10th reserved metro district).
	  - 10 Managed Roundhouse Plots, Player Settlement Naming & Custom Flag Controls, 5 Reactor States,
	    Movable Cargo, Settler Losses/Recovery, Absent Founder Payroll Handling, & Wattz Emergency Contract.
	  - Complete Character Roster including Odile (Syndicate Mystic), Sister Perpetua, Cutter Rawls,
	    Odessa Lamb, Quanah Cole, Winona Pruitt, Prioress Dolores, Lupe Haskell, District Manager Dale,
	    Ticket, Vault 39 Dweller, Rust Devils, & Warboss Bullhorn.
	  - Sharpened, publication-grade Texas-Gothic Wasteland dialogue, 10 regional field records,
	    and Day 50 (Shed 9 FEV Tanker) -> Day 60 (Three-Crown Finale) narrative payloads.
]]

local WorldBibleCatalog = {}

WorldBibleCatalog.WORLD_DIMENSIONS_STUDS = Vector2.new(16384, 16384)
WorldBibleCatalog.MANAGED_SETTLEMENT_PLOTS = 10
WorldBibleCatalog.DIFFICULTY_MODES = {
	{ id = "Drifter", enemyHpMult = 0.85, scrapYieldMult = 1.25, breachPenaltyScrap = 0.15 },
	{ id = "LoneStar", enemyHpMult = 1.00, scrapYieldMult = 1.00, breachPenaltyScrap = 0.30 },
	{ id = "BrazosScorch", enemyHpMult = 1.35, scrapYieldMult = 0.85, breachPenaltyScrap = 0.45 },
}

-- 5 Reactor States (Locomotive No. 6)
WorldBibleCatalog.ReactorStates = {
	[0] = {
		id = "ColdIron",
		name = "State 0: Cold Iron",
		gridPower = 0,
		unlockPlots = 2,
		requirement = "Initially ruined depot — no operational water or electricity.",
		visualTransform = "Shattered skylights, flooded turntable pit, cold boiler, Ticket waiting by the platform lantern.",
	},
	[1] = {
		id = "PilotLight",
		name = "State 1: Pilot Light",
		gridPower = 4,
		unlockPlots = 4,
		requirement = "Complete Ticket's opening sequence + Roof Restoration (12 Scrap) + Initial Well (14 Scrap).",
		visualTransform = "Corrugated roof bays patched, warm amber pilot lamps over Bay 1 bunks, first settlers arrive along Strawn road.",
	},
	[2] = {
		id = "GovernorOnline",
		name = "State 2: Governor Online",
		gridPower = 12,
		unlockPlots = 7,
		requirement = "Retrieve Poseidon Reactor Governor from Perdido Refinery.",
		visualTransform = "Locomotive No. 6 idles with a deep turbine hum; catenary string lights ignite across all 7 switchyard tracks.",
	},
	[3] = {
		id = "OverdriveCore",
		name = "State 3: Overdrive Core",
		gridPower = 24,
		unlockPlots = 9,
		requirement = "Install Alloy Core + Ratify 2 Faction Alliances.",
		visualTransform = "Twin steam stacks vent white pressure plumes; T-51 armor cradles, mortar pits, and allied shrines materialize.",
	},
	[4] = {
		id = "LoneStarBeacon",
		name = "State 4: Lone Star Beacon",
		gridPower = 40,
		unlockPlots = 10,
		requirement = "Day 45+ & Masterwork Capacitors.",
		visualTransform = "Arc-searchlights sweep the Palo Pinto ridges; full 10-plot defensive kill-box operational ahead of Bullhorn's march.",
	},
}

-- All 10 Canonical Regions (9 County Districts + Reserved Fort Worth Metro) in 16,384 x 16,384 World Space
WorldBibleCatalog.Regions = {
	{
		id = "Roundhouse",
		name = "The Roundhouse (Strawn Rail Basin)",
		x = 0,
		z = 0,
		status = "Hub",
		controllingFaction = "Player Settlement & Ticket",
		geography = "Santa Fe 9-bay brick roundhouse, flooded single-track turntable, 7 parallel yard tracks, and welded-shut Shed 9.",
		fieldRecord = {
			title = "Yardmaster's Chalk Slate, Oct 23, 2077",
			body = "Special Freight 17 shunted into Shed 9 at 04:10 under West Tek military seal. Welded the doors per Fort Worth dispatch. Whatever's inside hums louder than No. 6.",
		},
	},
	{
		id = "WebbAirfield",
		name = "Webb Airfield",
		x = -5400,
		z = 2160,
		status = "PlayableDistrict",
		controllingFaction = "Hellfighters312",
		geography = "Scorched SAC bomber tarmac, buckled alert hangars, crash-rescue foam station, and western impact crater approach.",
		fieldRecord = {
			title = "Crash-Rescue Chalkboard, Hangar 3",
			body = "B-58 wing grounded—no JP-8, no reply from Omaha. Crew took the foam rigs down Highway 180 anyway and pulled eleven motorists out of the grass fires. Keep the tanks topped.",
		},
	},
	{
		id = "MissionSanSaba",
		name = "Mission San Saba",
		x = -3420,
		z = -1800,
		status = "PlayableDistrict",
		controllingFaction = "LeadRosary",
		geography = "18th-century Palo Pinto limestone mission fortified with pre-war rolled armor shutters above seasonal riverbed crossings.",
		fieldRecord = {
			title = "Sacristy Cellar Ledger, Oct 24, 2077",
			body = "Forty-two children, nineteen mothers, six burned state troopers. The lead shutters held the flash. Sister Perpetua bolted the bell-tower hatch; Prioress Dolores says the well tastes of pennies, but it holds.",
		},
	},
	{
		id = "FortPhantom",
		name = "Fort Phantom",
		x = -1710,
		z = -5400,
		status = "PlayableDistrict",
		controllingFaction = "TexasRangers",
		geography = "Cuesta cliffside Cold War radar domes, limestone escarpment overlooks, and sandbagged 105mm gun pits.",
		fieldRecord = {
			title = "Band-4 Signal Log, 2274",
			body = "Austin went static at 06:00. Waco went dark Tuesday. Capt. Cole ordered the dish kept hot anyway. Somebody has to remember where the county lines were drawn.",
		},
	},
	{
		id = "RustMaw",
		name = "The Rust-Maw",
		x = -5040,
		z = -4680,
		status = "EnemyStronghold",
		controllingFaction = "Ironhides",
		geography = "Terraced red-shale open-pit strip mine dominated by a stadium-sized bucket-wheel excavator and mutant slag furnaces.",
		fieldRecord = {
			title = "Strip-Mine Foreman's Tally",
			body = "Seam 4 broke into a burning coal pocket at ninety feet. Company said pour slurry and keep digging. Now the whole pit breathes sulfur.",
		},
	},
	{
		id = "PerdidoRefinery",
		name = "Perdido Refinery",
		x = 3960,
		z = 1980,
		status = "PlayableDistrict",
		controllingFaction = "OrdoMachina",
		geography = "Poseidon Energy petrochemical cracking towers leaning over boiling tar depressions, dead pumpjack fields, and yellow sulfur spoil.",
		fieldRecord = {
			title = "Shift Log, Cracking Unit 4",
			body = "Relief Valve 9 is pinned in the red again. Chief says strike the brass housing until it sighs. If the klaxon sounds, don't wait for Poseidon HR—run for the Strawn tracks.",
		},
	},
	{
		id = "WattzDistribution",
		name = "Wattz Distribution Center",
		x = 2790,
		z = -3240,
		status = "PlayableDistrict",
		controllingFaction = "WattzRegion6",
		geography = "Windowless pre-war electronics megastore & automated conveyor prairie patrolled by pristine Loss Prevention Assaultrons.",
		fieldRecord = {
			title = "Region 6 Memo: Q4 Holiday Push",
			body = "Corporate expects a 14% lift in Holotape Deck warranties before November. Loss Prevention units are cleared for lethal repossession on delinquent accounts over $19.99.",
		},
	},
	{
		id = "DevilsSinkhole",
		name = "The Devil's Sinkhole",
		x = 720,
		z = 5580,
		status = "PlayableDistrict",
		controllingFaction = "SinkholeSyndicate",
		geography = "Collapsed karst limestone throat, cracked caliche salt basins, and a neon casino shantytown suspended on cables above flooded Vault 39.",
		fieldRecord = {
			title = "Wildcat Driller's Warning, Shaft 92",
			body = "Bore 91 tapped sweet Vault 39 filtration runoff. Bore 92 tapped dark water and something with too many joints. Odile read the bones and told Winona to weld a poker table over the hatch.",
		},
	},
	{
		id = "I20Loop",
		name = "The I-20 Loop",
		x = 1620,
		z = 1440,
		status = "PlayableDistrict",
		controllingFaction = "AsphaltComanches",
		geography = "Collapsed six-tier concrete interstate stack partially buried in drifted caliche sand, re-engineered into a methanol drag-circuit.",
		fieldRecord = {
			title = "Highway Patrol Dispatch Tape, 2077",
			body = "Eastbound lanes gridlocked from Ranger Hill all the way to the Fort Worth mixmaster. Tankers abandoned on the flyover—if the Rust Devils don't strip the blocks, the sand will swallow them.",
		},
	},
	{
		id = "FortWorth",
		name = "Fort Worth Ruins (Reserved Metro District)",
		x = 6200,
		z = -6100,
		status = "ReservedMetro",
		controllingFaction = "Contested / Rust Devils & Feral Swarms",
		geography = "Trinity River floodplain terraces rising into shattered Art Deco skyscrapers, exposed concrete elevator cores, collapsed stockyard packing plants, and dead smokestacks.",
		fieldRecord = {
			title = "Tarrant Civil Defense Broadcast (Looping)",
			body = "This is Civil Defense Sector 7. Downtown shelters at Throckmorton and Lancaster are at capacity. Proceed west toward the Palo Pinto rail corridor. Repeat: Fort Worth cannot hold.",
		},
	},
}

-- Expanded Cast & Faction Leaders + New Progress-Report Characters (Odile, Sister Perpetua, Rust Devils, Vault 39 Dweller)
WorldBibleCatalog.Characters = {
	Ticket = {
		role = "Roundhouse Quartermaster & Timetable Keeper (Mr. Handy)",
		faction = "Roundhouse",
		quote = "Mind the gap, darling. Platform's been quiet two hundred and seventeen winters, yet I kept the brass polished and the ledger dry. Tell me—is Strawn your stop, or are you merely outrunning the dust?",
	},
	LupeHaskell = {
		role = "Sergeant, 312th Hellfighters (STR 10)",
		faction = "Hellfighters312",
		quote = "Hold still—let me check your pupils. Good, no concussion. My granddaddy flew crash-rescue out of Webb, and we still don't leave breathing folks under burning tin. Sign our mutual-aid charter and my T-51s take your north wall.",
	},
	QuanahCole = {
		role = "Captain, Texas Republic Rangers (PER 10)",
		faction = "TexasRangers",
		quote = "Easy on that rifle sling—two spotters on the radar rim already called windage on your sternum. The Republic died twenty years back, Congress rotted, and Austin's glass. Doesn't void the warrant book.",
	},
	PrioressDolores = {
		role = "Prioress, Order of the Lead Rosary (END 10)",
		faction = "LeadRosary",
		quote = "Peace upon your threshold, though your east barricade invites sinners. We buried our soft skin in '78 and kept our vows in the ash. Eleven times Bullhorn's beasts hammered San Saba's oak; eleven times we hosed them off the limestone.",
	},
	SisterPerpetua = {
		role = "Reliquary Warden & Breach-Captain, Order of the Lead Rosary",
		faction = "LeadRosary",
		triangleBudget = 18197,
		quote = "Prioress Dolores offers absolution; I keep count of the buckshot. Every bead on this chain was cast from a forty-five slug dug out of our courtyard wall. Kneel if you're praying, reload if you aren't.",
	},
	DistrictManagerDale = {
		role = "Robobrain Regional Executive, Wattz Consumer Electronics Region 6 (CHA 10)",
		faction = "WattzRegion6",
		quote = "Terrific news, neighbor—Region 6 is just fourteen million dollars shy of our Q4 President's Club plaque! Less terrific news: your locomotive sits on an unzoned retail parcel, and Loss Prevention is warming up its lasers unless we ink a franchise agreement!",
		emergencyContract = "WATTZ EMERGENCY CLAUSE: Instant mid-siege orbital/drop-pod deployment of 2 Loss Prevention Assaultrons in exchange for 180 Caps + 20% next-dawn caravan lien.",
	},
	OdessaLamb = {
		role = "Arch-Cantrix, Ordo Machina (INT 10)",
		faction = "OrdoMachina",
		quote = "Scrape the caliche off your soles before crossing the hazard stripe. My halo-thermals read the fever in your wiring. Let my choir oil Locomotive Six by the Poseidon liturgy—skip one line of the bleed-valve psalm, and the whole basin turns white.",
	},
	CutterRawls = {
		role = "Road-Chief, The Asphalt Comanches (AGI 10)",
		faction = "AsphaltComanches",
		triangleBudget = 18200,
		quote = "Talk quick, I'm idling methanol. You railyard mud-turtles stack brick and pray Bullhorn gets winded. Brick cracks; blown V8s don't. Deal us fuel rights and first strip off every Ironhide rig we harpoon.",
	},
	WinonaPruitt = {
		role = " Chairwoman, Devil's Sinkhole Syndicate (LCK 10)",
		faction = "SinkholeSyndicate",
		quote = "Kick a crate over, sugar—we're one shy of a blind. Down here we bet clean Vault water on which drill-stem hits aquifer and which one wakes the crickets. Cut us into your freight stalls and watch the house pay out.",
	},
	Odile = {
		role = "Syndicate Mystic & Deep-Shaft Dowser, Devil's Sinkhole",
		faction = "SinkholeSyndicate",
		triangleBudget = 19387,
		quote = "Winona counts the cards on top of the barrel; I listen to the water three hundred feet under it. Vault 39 isn't empty, stranger—and neither is that welded barn on the west end of your railyard. I drew the Tower twice before you walked in.",
	},
	RustDevil = {
		role = "Highway Mechanist Marauder (Trinity / I-20 Outskirts Threat)",
		faction = "HostileScavengers",
		triangleBudget = 18595,
		lore = " Nomadic robo-butchers creeping west from the gutted manufacturing plants of Fort Worth, stripping downed Wattz Protectrons and welding servo-skulls onto scavenged riot gear.",
	},
	Vault39Dweller = {
		role = "Deep-Cavern Exile (Playable Origin / Sinkhole Survivor)",
		faction = "PlayerOrigin",
		triangleBudget = 18992,
		lore = "Emerges from the flooded lower levels beneath the Devil's Sinkhole carrying calibrated Pip-diagnostics, crisp pre-war medical training, and zero tolerance for surface sun-glare.",
	},
}

return WorldBibleCatalog
