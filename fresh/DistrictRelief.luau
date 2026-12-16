-- Returning crews provide a local desk for their own district's relief.
-- The ledger must recheck reach when a purchase is requested.
local tags = game:GetService("CollectionService")
local players = game:GetService("Players")
local tag = "DistrictStaff"
local roles = {
	["Recorder examiner"] = 1,
	["Fleet mechanic"] = 1,
	Courier = 2,
	["Radio operator"] = 2,
	["Ward medic"] = 3,
	["Dock operator"] = 4,
	Sorter = 5,
	["Tank operator"] = 5,
	Dispatcher = 6,
	["Tire hand"] = 6,
	["Shipping clerk"] = 7,
	Attendant = 7,
}

return function(root, prompt, event, factions)
	-- Keep the last stretch of the walk visible before the client streams
	-- the staff. An old post may be removed after its replacement arrives.
	local current, districts = {}, {}
	local keys, closed = {}, false
	local function faction(model)
		local index = roles[model:GetAttribute("DistrictRole")]
		if index and index == model:GetAttribute("DistrictFaction") then
			return index
		end
		return nil
	end
	local function nearby(player, index, target)
		local char = player.Character
		local h = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
		if player.Parent ~= players or not h or h.Health <= 0 or h.Sit or h.SeatPart or not index then
			return false
		end
		local pos = char:GetPivot().Position
		for model, key in keys do
			if
				(not target or target == model)
				and key.Enabled
				and key:IsDescendantOf(model)
				and model:IsDescendantOf(root)
				and model:IsDescendantOf(workspace)
				and model:HasTag(tag)
				and faction(model) == index
				and (model:GetPivot().Position - pos).Magnitude <= 10
			then
				return true
			end
		end
		return false
	end
	local function bind(model)
		if closed or keys[model] or not model:IsA("Model") or not model:IsDescendantOf(root) then
			return
		end
		local index = faction(model)
		if not index then
			return
		end
		local key
		key = prompt(model, model:GetAttribute("DistrictRole"), "District relief", function(player)
			if keys[model] == key and nearby(player, index, model) then
				event:FireClient(player, "", true, 3, index)
			end
		end, 10)
		key.KeyboardKeyCode = Enum.KeyCode.K
		key.GamepadKeyCode = Enum.KeyCode.DPadLeft
		keys[model] = key
		local district = factions[index].key
		current[district], districts[model] = model, district
		event:SetAttribute("ReliefRole_" .. district, model:GetAttribute("DistrictRole"))
		event:SetAttribute("ReliefPoint_" .. district, model:GetPivot().Position)
	end
	local function remove(model)
		local key = keys[model]
		if key then
			keys[model] = nil
			local district = districts[model]
			districts[model] = nil
			if current[district] == model then
				current[district] = nil
				event:SetAttribute("ReliefPoint_" .. district, nil)
				event:SetAttribute("ReliefRole_" .. district, nil)
			end
			key:Destroy()
		end
	end
	local added = tags:GetInstanceAddedSignal(tag):Connect(bind)
	local removed = tags:GetInstanceRemovedSignal(tag):Connect(remove)
	for _, model in tags:GetTagged(tag) do
		bind(model)
	end
	local links = { added, removed }
	local function close()
		if closed then
			return
		end
		closed = true
		for _, link in links do
			link:Disconnect()
		end
		for model in keys do
			remove(model)
		end
	end
	table.insert(links, root.Destroying:Once(close))
	table.insert(links, event.Destroying:Once(close))
	return nearby
end
