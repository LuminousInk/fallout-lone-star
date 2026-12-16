-- Five stationary guides. The baked radio proxy stays usable when the client
-- lacks mesh permissions. Only server-validated prompts open a conversation.
local tags = game:GetService("CollectionService")
local contacts = {
	{
		0,
		5,
		-11,
		13,
		5,
		4,
		6.8,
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
		6.2,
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
		6.6,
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
		5.9,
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
		6.1,
		"Penny",
		"Save your camp at the mailboxes before setting out. Keep the checkpoint code.",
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
	elseif id == 3 and (root:GetAttribute("barricades") or 0) >= 4 then
		return "All four fences are up. Keep your scrap for camp repairs."
	elseif id == 4 and (root:GetAttribute("remaining") or 0) > 0 then
		return "The mailboxes are locked during a wave. Hold the camp to save your progress."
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
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Talk"
		prompt.ObjectText = name
		prompt.MaxActivationDistance = 7
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.T
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.Parent = anchor
		prompt.Triggered:Connect(function(player)
			local char = player.Character
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 or not prompt.Enabled then
				return
			end
			local gui = player:FindFirstChildOfClass("PlayerGui")
			if not gui or (char:GetPivot().Position - anchor.CFrame.Position).Magnitude > prompt.MaxActivationDistance + 2 then
				return
			end
			local prior = gui:FindFirstChild("DepotConversation")
			if prior then
				prior:Destroy()
			end
			local board = Instance.new("BillboardGui")
			board.Name = "DepotConversation"
			board.Adornee = anchor
			board.Size = UDim2.fromOffset(264, 88)
			board.StudsOffsetWorldSpace = Vector3.new(0, height / 2 + 1.6, 0)
			board.MaxDistance = 19
			board.AlwaysOnTop = true
			local text = Instance.new("TextLabel")
			text.Size = UDim2.fromScale(1, 1)
			text.BackgroundColor3 = Color3.fromRGB(35, 31, 24)
			text.BackgroundTransparency = 0.1
			text.TextColor3 = Color3.fromRGB(249, 218, 161)
			text.TextSize = 16
			text.Font = Enum.Font.GothamMedium
			text.TextWrapped = true
			text.Text = name .. "\n" .. advice(root, id, line)
			text.Parent = board
			board.Parent = gui
			game:GetService("Debris"):AddItem(board, 7)
		end)
		tags:AddTag(anchor, "DepotContact")
	end
end
