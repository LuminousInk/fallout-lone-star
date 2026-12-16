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
		"Pull the invoice from the mail slot at Dock 01. Dale wants both copies.",
		"Stamped. Collect your shipment at receiving, Dock 03.",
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
		"Keys are in a crate at the valet stand. Keep your hat low.",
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
	local function reply()
		-- Never displace unfinished directions. The ledger can change after
		-- the zone loads, including when a host restores an older pact order.
		local done = if key == "perdido"
			then root:GetAttribute("GovernorStage") == "online"
			elseif key == "loop" then type(root:GetAttribute("LastExitBest")) == "number"
			else zone:GetAttribute("FieldStep") == 3
		if done and standing then
			local reaction = reactions[key][standing(key)]
			if reaction then
				return reaction
			end
		end
		if key == "perdido" then
			local stage = root:GetAttribute("GovernorStage")
			if stage == "online" then
				return scriptLines[5]
			end
			if stage == "deliver" then
				return scriptLines[4]
			end
			return scriptLines[if zone:GetAttribute("PumpWatchOffline") then 3 else 2]
		elseif key == "loop" then
			local best = root:GetAttribute("LastExitBest")
			return if type(best) == "number" then string.format(scriptLines[3], tonumber(best) or 0) else scriptLines[2]
		end
		return scriptLines[1 + (zone:GetAttribute("FieldStep") or 1)]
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
