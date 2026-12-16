-- Only replace synthetic factory hands. Purchased guards keep their own rigs.
local tags = game:GetService("CollectionService")
local run = game:GetService("RunService")
local display = require(script.Parent.WorkerDisplay)
local actors = {}
local function drop(model)
	local r = actors[model]
	if r then
		display.release(r)
		actors[model] = nil
	end
end

local removed = tags:GetInstanceRemovedSignal("FactoryDrone"):Connect(drop)
local elapsed = 0
local heartbeat = run.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 24 then
		return
	end
	elapsed = 0
	local camera = workspace.CurrentCamera
	for _, model in tags:GetTagged("FactoryDrone") do
		local home = model:GetAttribute("PostBasis")
		if not camera or not home or not model:IsDescendantOf(workspace) then
			drop(model)
			continue
		end
		local distance = (home.Position - camera.CFrame.Position).Magnitude
		if distance > 120 then
			drop(model)
			continue
		end
		local r = actors[model]
		if not r then
			r = { model = model, drone = true, home = home, seed = home.X * 0.47 }
			actors[model] = r
		end
		display.update(r, distance, os.clock())
	end
end)
script.Destroying:Connect(function()
	heartbeat:Disconnect()
	removed:Disconnect()
	for model in actors do
		drop(model)
	end
end)
