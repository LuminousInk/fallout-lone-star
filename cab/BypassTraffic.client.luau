-- The server leaves the pickup at its unloading point. Nearby clients
-- play the remaining approach once on the shared storm repair clock.
local tags = game:GetService("CollectionService")
local heartbeat = game:GetService("RunService").Heartbeat
local active = {}
local pulse

local function prepare(truck, view, now)
	local start = truck:GetAttribute("BypassStartAt")
	local seconds = truck:GetAttribute("BypassSeconds")
	local count = truck:GetAttribute("BypassCount")
	local floor = truck:FindFirstChild("FloorPanel")
	local localFloor = truck:GetAttribute("BypassFloor")
	if not (start and seconds and count and floor and localFloor) then
		return now < view.deadline
	end
	if seconds <= 0 or count < 2 or now >= start + seconds * 0.9 then
		return false
	end
	local path = table.create(count)
	for i = 1, count do
		path[i] = truck:GetAttribute("BypassPath" .. i)
		if not path[i] then
			return now < view.deadline
		end
	end
	-- A streamed model's local pivot can differ from the server's ground
	-- pivot. Reconstruct the latter from its original floor transform.
	local parked = floor.CFrame * localFloor:Inverse()
	view.offset = parked:ToObjectSpace(truck:GetPivot())
	view.start, view.seconds, view.path = start, seconds, path
	return true
end

local function move(truck, view, now)
	if not view.path and not prepare(truck, view, now) then
		return false
	end
	local path = view.path
	if path then
		local t = math.clamp((now - view.start) / view.seconds, 0, 1)
		-- Ease into the turnout without cutting across terrain samples.
		local progress = t * t * (3 - 2 * t) * (#path - 1)
		local index = math.min(math.floor(progress) + 1, #path - 1)
		local basis = if t == 1 then path[#path] else path[index]:Lerp(path[index + 1], progress - index + 1)
		truck:PivotTo(basis * view.offset)
		return t < 1
	end
	return true
end

local function idle()
	if pulse and not next(active) then
		pulse:Disconnect()
		pulse = nil
	end
end
local function update()
	local now = workspace:GetServerTimeNow()
	for truck, view in active do
		if not move(truck, view, now) then
			active[truck] = nil
		end
	end
	idle()
end
local function add(truck)
	if active[truck] then
		return
	end
	local now = workspace:GetServerTimeNow()
	local view = { deadline = now + 1 }
	if move(truck, view, now) then
		active[truck] = view
		pulse = pulse or heartbeat:Connect(update)
	end
end
local function remove(truck)
	local view = active[truck]
	if view and view.path and truck.Parent then
		truck:PivotTo(view.path[#view.path] * view.offset)
	end
	active[truck] = nil
	idle()
end

local tag = "BypassTraffic"
local added = tags:GetInstanceAddedSignal(tag):Connect(add)
local removed = tags:GetInstanceRemovedSignal(tag):Connect(remove)
for _, truck in tags:GetTagged(tag) do
	add(truck)
end
script.Destroying:Once(function()
	added:Disconnect()
	removed:Disconnect()
	for truck in active do
		remove(truck)
	end
end)
