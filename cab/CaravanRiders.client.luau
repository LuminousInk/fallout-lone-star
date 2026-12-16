-- Keep passenger geometry off the network. Only the moving pickup and
-- its roster replicate. Position from a real part, not a model pivot.
local storage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local tags = game:GetService("CollectionService")
local heartbeat = game:GetService("RunService").Heartbeat
local pose = require(script.Parent:WaitForChild("CaravanSeat"))
local seats = { "VehicleSeat", "SeatFR", "SeatRL", "SeatRR" }
local coats = {
	Color3.fromRGB(75, 129, 136),
	Color3.fromRGB(146, 108, 69),
	Color3.fromRGB(91, 96, 72),
	Color3.fromRGB(130, 74, 58),
}
local active = {}
local pulse

local function clear(view)
	if view.group then
		view.group:Destroy()
		view.group, view.last, view.lookout = nil, nil, nil
	end
end

local function board(truck, view, names, template)
	local group = Instance.new("Model")
	group.Name = "Caravan crew"
	for i, name in string.split(names, ", ") do
		if not seats[i] then
			break
		end
		local rider = template:Clone()
		rider.Name = name
		pose(rider, truck:GetAttribute(seats[i]), i)
		for _, limb in { "UpperTorso", "LeftUpperArm", "RightUpperArm" } do
			rider[limb].Color = coats[i]
		end
		if i == 2 then
			view.lookout = rider.Head
		end
		rider.Parent = group
	end
	group.WorldPivot = CFrame.new()
	group:ScaleTo(truck:GetAttribute("CaravanScale"))
	if view.lookout then
		view.rest, view.angle = view.lookout.CFrame, 0
	end
	view.group, view.names = group, names
	view.offset = truck:GetAttribute("CaravanFrame"):Inverse()
end

-- The front passenger follows a nearby escort through the windshield
-- and side window. The driver stays focused on the road.
local function glance(view, dt)
	local character = player.Character
	local target = character and character:FindFirstChild("Head")
	local desired = 0
	local rest = view.last * view.offset * view.rest
	if target then
		local delta = rest:PointToObjectSpace(target.CFrame.Position)
		-- The imported Head's LookVector faces local -Z. A positive
		-- yaw turns the passenger left, toward negative local X.
		if delta.Z < 3 and delta.Magnitude < 48 then
			desired = math.clamp(math.atan2(-delta.X, -delta.Z), -0.8, 0.8)
		end
	end
	if desired ~= view.angle then
		local step = 2.5 * dt
		view.angle += math.clamp(desired - view.angle, -step, step)
		local neck = view.lookout.Size.Y * 0.4
		view.lookout.CFrame = rest * CFrame.new(0, -neck, 0) * CFrame.Angles(0, view.angle, 0) * CFrame.new(0, neck, 0)
	end
end

local function update(dt)
	local camera = workspace.CurrentCamera
	local template = storage:FindFirstChild("CaravanRider")
	for truck, view in active do
		local frame = truck:FindFirstChild("FloorPanel")
		local names = truck:GetAttribute("CrewNames")
		local distance = if camera and frame then (camera.CFrame.Position - frame.CFrame.Position).Magnitude else math.huge
		if not template or not names or names == "" or distance > 200 or names ~= view.names then
			clear(view)
		end
		if not view.group and template and names and names ~= "" and distance < 165 then
			board(truck, view, names, template)
		end
		if view.group and view.last ~= frame.CFrame then
			view.last = frame.CFrame
			view.group:PivotTo(view.last * view.offset)
			if not view.group.Parent then
				view.group.Parent = truck
			end
		end
		if view.lookout and (distance < 80 or view.angle ~= 0) then
			glance(view, dt)
		end
	end
end

local function add(truck)
	active[truck] = active[truck] or {}
	if not pulse then
		pulse = heartbeat:Connect(update)
	end
end

local tag = "StaffedCaravan"
local added = tags:GetInstanceAddedSignal(tag):Connect(add)
local removed = tags:GetInstanceRemovedSignal(tag):Connect(function(truck)
	if active[truck] then
		clear(active[truck])
		active[truck] = nil
	end
	if pulse and not next(active) then
		pulse:Disconnect()
		pulse = nil
	end
end)
for _, truck in tags:GetTagged(tag) do
	add(truck)
end
script.Destroying:Once(function()
	added:Disconnect()
	removed:Disconnect()
	if pulse then
		pulse:Disconnect()
	end
	for _, view in active do
		clear(view)
	end
	table.clear(active)
end)
