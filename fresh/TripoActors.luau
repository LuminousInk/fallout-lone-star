local talk = require(script.Parent.Talk)
-- Five stationary guides. The baked radio proxy stays usable when the client
-- lacks mesh permissions. Only server-validated prompts open a conversation.
local tags = game:GetService("CollectionService")
-- Heights are Rthro.standing (5.5) times the per-guide scale in cab/Rthro.luau;
-- tests/rthro-fit.luau keeps both lists in step.
local contacts = {
	{
		0,
		5,
		-11,
		13,
		5,
		4,
		5.83,
		"Archivist Vale",
		"The governor went missing at the cracking unit. Bring it back to the depot.",
	},
	{
		1,
		1,
		-13,
		82,
		-19,
		78,
		5.5,
		"Rook",
		"Ready for a fight? Start the wave at the pump by the tracks. Keep the lanes clear.",
	},
	{
		2,
		5,
		19,
		3,
		5,
		6,
		5.94,
		"Warden Sable",
		"The north rail spur ends at Receiving 04. Take the striped ramp into the works.",
	},
	{
		3,
		1,
		-25,
		85,
		-19,
		78,
		5.28,
		"Kit",
		"Check the cargo crates for scrap. Three pieces buy a fence from the workshop robot.",
	},
	{
		4,
		1,
		-42,
		85,
		-34,
		83,
		5.39,
		"Penny",
		"Save your camp at the relay panels before setting out. Keep the checkpoint code.",
	},
}
local function advice(root, id, line)
	local stage = root:GetAttribute("GovernorStage")
	if id == 0 then
		if stage == "online" then
			return "No. 6 is running again. Listen for the shift bell at the refinery."
		elseif stage == "deliver" then
			return "Your crew sent the governor ahead. Ride back to Strawn and fit it at No. 6."
		end
	elseif id == 1 and (root:GetAttribute("remaining") or 0) > 0 then
		return "The wave is underway. Watch the south, east and west approaches."
	elseif id == 3 and (root:GetAttribute("hull") or 100) < 25 and (root:GetAttribute("remaining") or 0) == 0 then
		return "The workshop can patch the hull to 25%. For a full repair, take scrap to the market at the interchange."
	elseif id == 3 and (root:GetAttribute("barricades") or 0) >= 4 then
		return "All four fences are up. Keep your scrap for camp repairs."
	elseif id == 4 and (root:GetAttribute("remaining") or 0) > 0 then
		return "The relay panels are locked during a wave. Hold the camp to save your progress."
	end
	return line
end
return function(root, ground, slots)
	for _, record in contacts do
		local id, district, x, z, tx, tz, height, name, line = table.unpack(record)
		local site = slots[district]
		local proxy, cf = ground.put(root, "Scrapper", site.x + x, site.z + z, 0, 0.82, "upright")
		proxy.Name = name
		local base = cf.Position
		local pose = CFrame.lookAt(base, Vector3.new(site.x + tx, base.Y, site.z + tz))
		proxy:PivotTo(pose)
		require(script.Parent.BodyRig).standing(proxy, pose)
		proxy.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		for _, part in proxy:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			end
		end
		local anchor = Instance.new("Part")
		anchor.Name = "Contact"
		anchor.Size = Vector3.one
		anchor.Anchored = true
		anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
		anchor.Transparency = 1
		anchor.CFrame = pose * CFrame.new(0, height / 2, 0)
		anchor:SetAttribute("TripoIndex", id)
		anchor:SetAttribute("Height", height)
		anchor.Parent = proxy
		talk(anchor, name, height, function()
			return advice(root, id, line)
		end)
		tags:AddTag(anchor, "DepotContact")
	end
end
