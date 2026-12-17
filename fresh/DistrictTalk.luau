-- Faction work crews share the live stage. A visitor arriving late hears
-- what remains to be done rather than the initial assignment.
local talk = require(script.Parent.Talk)
local lines = {
	mission = {
		"Nurse Odessa Pruitt",
		"West bridge, then south. Fetch dressings from the clinic past the well.",
		"Leave the dressings in the chest under the oak, just inside the west gate.",
		"Three beds ready. Mind the third one. The spring’s loose.",
	},
	wattz = {
		"Hollis Brandt",
		"Pull the invoice from the invoice tray at Dock 01. Dale wants both copies.",
		"Stamped shipment sits at Dock 03 marked PICKUP.",
		"Repairs are open. Bring your own fuses.",
	},
	webb = {
		"Wren Castellano",
		"Grab the flight log by the hangar before the wind does. Look for W 19.",
		"Head west to the broken bomber. Bring back the recorder.",
		"The recorder is in Hangar 3. Nobody's volunteered to play it yet.",
	},
	phantom = {
		"Deputy Lupe Armistead",
		"Find the signal crate west of the fort. Band 4 went quiet again.",
		"Take the trail east to the listening post. We need its radio parts.",
		"Band 4 is back. We heard Austin for eleven seconds this morning.",
	},
	sinkhole = {
		"Tuck Abernathy",
		"Keys are in the crate beside the east key booth, sir. Mind the lid.",
		"Find the van west of the crossing. Your luggage is still inside.",
		"Bags checked in. Don’t ask why they were so heavy.",
	},
	perdido = {
		"Dolores Kimbrough",
		"Follow the yellow marks to the override. The pump watch is still active.",
		"Watch is down. The governor crate is east of the sanctuary.",
		"The governor belongs at No. 6 in Strawn. The rail terminal will take you there.",
		"No. 6 sings again. Needle’s steady for once.",
	},
	loop = {
		"Dub Yoakum",
		"Start west of the interchange. Take the ramp east, then hold right through the bend.",
		"Best lap is %.1f seconds. Follow the pit signs back to the start.",
		"Salvage that sign relay at the Last Exit Market under the east deck.",
		"Fit the relay to the market sign beside the wreck and stand clear.",
	},
}
-- Sonnet return lines. Read the live district choice on every visit.
local visits = {
	mission = {
		field = "DressingPlan",
		desk = "Strawn ledger / Allies - Camp dressings or ward stock",
		[1] = "Dressings went to camp. I counted the cart twice and it still felt short.",
		[2] = "Ward's stocked. I labeled every shelf, mostly so I'd stop pacing.",
		other = {
			"Quicker healing means fewer folks laid up when the next raid hits.",
			"One hurt neighbor gets the ward's care after we win. Just the one.",
		},
		loss = "I'm rolling every bandage I can and prepping cots.",
		recovery = "Heard it and sat down hard. Then I finally ate the sandwich from noon.",
	},
	wattz = {
		field = "WattzPlan",
		desk = "Strawn ledger / Allies - Repair line or priority freight",
		[1] = "Belt line's patched. Nobody's cussed at it since Tuesday.",
		[2] = "Freight orders are priority. Crates move first and the rest wait their turn.",
		other = {
			"Belt's mended, so shifts run quicker. Same crew, less waiting around.",
			"All three priority crates are stamped delivered in my ledger.",
		},
		loss = "Left my coffee on the dock rail and never went back for it.",
		recovery = "Slept through the whistle, first time in years. Wife let me.",
	},
	webb = {
		field = "WebbPlan",
		desk = "Strawn ledger / Allies - Find survivors or salvage parts",
		[1] = "Recorder found both survivors. I played the tape three times to be sure.",
		[2] = "Salvaged parts came in, so truck kits cost less. Bolts sorted by size.",
		other = {
			"Two folks need a bed and water.",
			"I'll have parts on hand, so refits run cheaper. Nothing fancy, just fair.",
		},
		loss = "Dropped my wrench and just stood there looking at it a minute.",
		recovery = "Whistled over the engine block, which Marge says I never do.",
	},
	phantom = {
		field = "PhantomPlan",
		desk = "Strawn ledger / Allies - Caravan channel or early warning",
		[1] = "Caravan coverage is up. I keep the dial warm with a thumb on the knob.",
		[2] = "Siege warnings go out early now. Headset's been stuck to my ears since.",
		other = {
			"Dust's thick out there. Routes get safer, and the haulers sleep easier.",
			"Eight seconds is all you get, but it's enough to get your people set.",
		},
		loss = "Turned the volume down and just let the static hum for a bit.",
		recovery = "Channel's buzzing. Tell the camp to stand easy a moment.",
	},
	sinkhole = {
		field = "SinkholePlan",
		desk = "Strawn ledger / Allies - Water contract or open cistern",
		[1] = "Water contract's signed. Payment runs richer and the front desk smiles about it.",
		[2] = "Cistern's open, sir, but it needs both housing and water to hold folks.",
		other = {
			"Every water shipment pays four caps more. Adds up faster than you'd think.",
			"Win, and someone new moves in, if you've got a bed and water for them.",
		},
		loss = "I'll keep the lobby quiet and the keys close.",
		recovery = "Sir, I finally took my cap off and put my feet up behind the desk.",
	},
	perdido = {
		field = "PerdidoPlan",
		desk = "Strawn ledger / Allies - Workshop feed or No. 6 reserve",
		[1] = "Workshop shifts get the refinery output. Pipes tick like a clock now.",
		[2] = "No. 6 got the output for breach protection. Welded the seam myself twice.",
		other = {
			"Each shift costs one less scrap. Over a season that's a lot of scrap saved.",
			"Reserve power keeps the train hull standing. A better reactor stretches it.",
		},
		loss = "Night shift's on edge. I'm walking the line myself.",
		recovery = "Hummed a little hymn at the valve wheel. Don't tell the crew.",
	},
	loop = {
		field = "LoopPlan",
		desk = "Strawn ledger / Allies - Freight lane or race circuit",
		[1] = "Caravan freight's rolling. Counted axles at dawn, all of them came home.",
		[2] = "Racing circuit's open. Chalked the start line crooked, nobody argued.",
		loss = "Check your fuel lines. We might need to run hard.",
		recovery = "Bought the whole bar a round, then checked my wallet. Worth it.",
	},
}
local reactions = {
	webb = { ally = "We saved the thick plate for your gates.", rival = "Wattz got your signature. We got the bill." },
	phantom = {
		ally = "Deputy rides your caravan. I’ve got the radio.",
		rival = "Pit crew got you first. Dispatch still goes out.",
	},
	mission = {
		ally = "Sister Reyes is on your roster. Let her sleep between shifts.",
		rival = "Intake’s open. You wait the same as anyone.",
	},
	wattz = {
		ally = "That robot’s on loan. Keep it out of the rain.",
		rival = "I had a unit set aside for you. It’s back on the shelf.",
	},
	perdido = {
		ally = "Check the tally at shift change. That extra batch is yours.",
		rival = "You went with the sisters. I’ll tell the night shift.",
	},
	loop = {
		ally = "Your haul moves first. We know a shortcut.",
		rival = "Road’s open. Your cargo rides with everyone else.",
	},
	sinkhole = { ally = "Two new faces headed your way. Save them a bunk." },
}
return function(root, zone, key, standing)
	local scriptLines = lines[key]
	if not scriptLines then
		return 0
	end
	local visit = visits[key]
	local cursors = setmetatable({}, { __mode = "k" })
	local function reply(player)
		local source = zone
		local summary
		if key == "perdido" then
			source = root
			local stage = root:GetAttribute("GovernorStage")
			if stage == "deliver" then
				return scriptLines[4]
			elseif stage ~= "online" then
				return scriptLines[if zone:GetAttribute("PumpWatchOffline") then 3 else 2]
			end
			summary = scriptLines[5]
		elseif key == "loop" then
			-- Timed laps are independent of the sign relay repair.
			local market = root:FindFirstChild("Last Exit Market")
			local stage = market and market:GetAttribute("Stage")
			if stage == "wreck" or stage == "relay" then
				return scriptLines[if stage == "wreck" then 4 else 5]
			end
			source = market
			local best = root:GetAttribute("LastExitBest")
			summary = if type(best) == "number" then string.format(scriptLines[3], best) else scriptLines[2]
		else
			local step = zone:GetAttribute("FieldStep") or 1
			if step < 3 then
				return scriptLines[1 + step]
			end
			summary = scriptLines[4]
		end

		local relation, outcome = "neutral", nil
		if standing then
			relation, outcome = standing(key)
		end
		local plan = source and source:GetAttribute(visit.field)
		local options = {}
		if outcome == "loss" or outcome == "recovery" then
			table.insert(options, visit[outcome])
		end
		if plan == 0 then
			table.insert(options, visit.desk)
		elseif plan == 1 or plan == 2 then
			local soldOut = key == "wattz" and plan == 2 and source:GetAttribute("WattzOrders") == 0
			table.insert(options, if soldOut then visit.other[2] else visit[plan])
		end
		local reaction = reactions[key][relation]
		if reaction then
			table.insert(options, reaction)
		end
		if visit.other and (plan == 1 or plan == 2) and not (key == "wattz" and plan == 2) then
			table.insert(options, visit.other[plan])
		end
		-- Some original completion lines go stale after the vote, especially
		-- Webb's unopened recorder. Keep race times accessible independently.
		if #options == 0 or key == "loop" or plan == 0 then
			table.insert(options, summary)
		end
		if not player then
			return options[1]
		end
		local last = cursors[player]
		local index = 1
		if last and last.plan == plan and last.relation == relation and last.outcome == outcome then
			index = last.index % #options + 1
		end
		cursors[player] = { index = index, plan = plan, relation = relation, outcome = outcome }
		return options[index]
	end
	local count = 0
	for _, model in zone:GetDescendants() do
		if model.Name ~= "Scrapper" or not model:IsA("Model") then
			continue
		end
		local part = model:FindFirstChild("UpperTorso") or model:FindFirstChildWhichIsA("BasePart")
		if not part or not part:IsA("BasePart") then
			continue
		end
		talk(part, if count == 0 then scriptLines[1] else scriptLines[1] .. " · Radio", 4, reply)
		count += 1
	end
	return count
end
