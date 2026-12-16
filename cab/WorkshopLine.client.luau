-- One local outline follows the batch as it moves from sorting to packing.
-- Occluded mode keeps it behind walls and the transparent fill preserves paint.
local tags = game:GetService("CollectionService")
local heartbeat = game:GetService("RunService").Heartbeat
local tag = "WorkshopStation"
local running = Color3.fromRGB(238, 214, 168)
local paused = Color3.fromRGB(222, 143, 53)
local stations = {}
local pulse, outline
local elapsed = 0

local function show(model)
	if not model then
		if outline then
			outline:Destroy()
			outline = nil
		end
		return
	end
	if not outline then
		outline = Instance.new("Highlight")
		outline.Name = "Workshop step"
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.FillTransparency = 1
		outline.OutlineTransparency = 0.38
	end
	outline.Adornee = model
	outline.OutlineColor = if model:GetAttribute("LinePaused") then paused else running
	outline.Parent = workspace
end

local function update(dt)
	elapsed += dt
	if elapsed < 0.25 then
		return
	end
	elapsed = 0
	local camera = workspace.CurrentCamera
	if camera then
		for model in stations do
			if
				model:GetAttribute("LineActive")
				and model:IsDescendantOf(workspace)
				and (model:GetPivot().Position - camera.CFrame.Position).Magnitude <= 100
			then
				show(model)
				return
			end
		end
	end
	show(nil)
end

local function add(model)
	stations[model] = true
	if not pulse then
		pulse = heartbeat:Connect(update)
	end
end

local added = tags:GetInstanceAddedSignal(tag):Connect(add)
local removed = tags:GetInstanceRemovedSignal(tag):Connect(function(model)
	stations[model] = nil
	if outline and outline.Adornee == model then
		show(nil)
	end
	if pulse and not next(stations) then
		pulse:Disconnect()
		pulse = nil
	end
end)
for _, model in tags:GetTagged(tag) do
	add(model)
end
script.Destroying:Once(function()
	added:Disconnect()
	removed:Disconnect()
	if pulse then
		pulse:Disconnect()
	end
	table.clear(stations)
	show(nil)
end)
