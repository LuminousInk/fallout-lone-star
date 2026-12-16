-- Faction work crews share the live stage. A visitor arriving late hears
-- what remains to be done rather than the initial assignment.
local talk = require(script.Parent.Talk)
local lines = {
	mission = {
		"Dusk Bell orderly",
		"Cross the west bridge, then head south to the clinic past the well. We need dressings.",
		"Leave the dressings in the chest under the oak, just inside the west gate.",
		"Three beds made up. Sister says the next one is mine if I keep working doubles.",
	},
	wattz = {
		"Region 6 clerk",
		"Dale counts every box twice. Start with the invoice in the mail slot.",
		"Invoice accepted. Collect your shipment from receiving.",
		"Repairs are open. Please disregard the date on your warranty.",
	},
	webb = {
		"312th duty crew",
		"Check the flight log by the hangar. W 19 never made it back.",
		"Head west to the broken bomber. Bring back the recorder.",
		"The recorder is in Hangar 3. Nobody's volunteered to play it yet.",
	},
	phantom = {
		"Ranger operator",
		"Find the signal crate west of the fort. Band 4 went quiet again.",
		"Take the trail east to the listening post. We need its radio parts.",
		"Band 4 is back. We heard Austin for eleven seconds this morning.",
	},
	sinkhole = {
		"Syndicate porter",
		"Keys first. Check the crate by the valet stand.",
		"Find the van west of the crossing. Your luggage is still inside.",
		"Bags checked in. Pruitt charges by the pound, even for water.",
	},
	perdido = {
		"Ordo attendant",
		"Follow the yellow marks to the override. The pump watch is still active.",
		"Watch is down. The governor crate is east of the sanctuary.",
		"The governor belongs at No. 6 in Strawn. The rail terminal will take you there.",
		"The engine sings again. The order has recorded your service.",
	},
	loop = {
		"Comanche pit crew",
		"Start west of the interchange. Take the ramp east, then hold right through the bend.",
		"Best lap is %.1f seconds. Follow the pit signs back to the start.",
	},
}
return function(root, zone, key)
	local scriptLines = lines[key]
	if not scriptLines then
		return 0
	end
	local function reply()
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
		talk(part, scriptLines[1], 4, reply)
		count += 1
	end
	return count
end
