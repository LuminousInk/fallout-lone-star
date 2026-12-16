-- Front and rear trim is one existing mesh on each fleet model. Carry the
-- garage finish around the ends where wheels and rear fenders disappear.
local camp = workspace:WaitForChild("Strawn")
local finishes = {
	[true] = Color3.fromRGB(155, 61, 39),
	Hauler = Color3.fromRGB(198, 133, 40),
	Suspension = Color3.fromRGB(65, 139, 130),
}
local mounted = {}
local listeners = {}
local function mount(part)
	if part.Name ~= "trim_grey_dark" or mounted[part] or not part:IsA("BasePart") then
		return
	end
	local car = part.Parent
	if not car or (car.Name ~= "Pickup" and car.Name ~= "Buggy") then
		return
	end
	local base = part.Color
	local function apply()
		local finish = finishes[car:GetAttribute("FleetUpgrade")]
		part.Color = if finish then base:Lerp(finish, 0.58) else base
	end
	local changed = car:GetAttributeChangedSignal("FleetUpgrade"):Connect(apply)
	mounted[part] = function()
		changed:Disconnect()
		part.Color = base
		mounted[part] = nil
	end
	apply()
end
local function remove(part)
	if mounted[part] then
		mounted[part]()
	end
end
local function watch(zone)
	if zone.Name ~= "roundhouse" and zone.Name ~= "perdido" then
		return
	end
	table.insert(listeners, zone.DescendantAdded:Connect(mount))
	table.insert(listeners, zone.DescendantRemoving:Connect(remove))
	for _, car in zone:GetChildren() do
		local trim = car:FindFirstChild("trim_grey_dark")
		if trim then
			mount(trim)
		end
	end
end
table.insert(listeners, camp.ChildAdded:Connect(watch))
for _, zone in camp:GetChildren() do
	watch(zone)
end
script.Destroying:Connect(function()
	for _, connection in listeners do
		connection:Disconnect()
	end
	for part in mounted do
		remove(part)
	end
end)
