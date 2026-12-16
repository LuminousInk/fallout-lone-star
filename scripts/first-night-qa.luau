-- Paste this entire installer into the Edit command bar of an unpublished
-- disposable place. One Studio client walks from spawn to the pump and
-- holds Start wave 1. Leave movement and tools alone until EndTest.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local name = "FirstNightCheck"
assert(not game.ReplicatedStorage:FindFirstChild(name), "Test already installed")
local client = Instance.new("LocalScript")
client.Name = name
client.Source = [==[
local player = game.Players.LocalPlayer
local run = game:GetService("RunService")
if not run:IsStudio() or game.PlaceId ~= 0 then return end
local report = game.ReplicatedStorage:WaitForChild("FirstNightCheck")
local camera = workspace.CurrentCamera
local V = Vector3.new
local walk, look
local ok, result = pcall(function()
	local camp = workspace:WaitForChild("Strawn", 90)
	repeat task.wait(0.1) until camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
	local char = player.Character
	local humanoid = char:WaitForChild("Humanoid")
	local head = char:WaitForChild("Head")
	local tool = player:WaitForChild("Backpack"):WaitForChild("Echo Pulse", 10)
	local echo = assert(tool and tool:WaitForChild("Echo", 5), "Missing Pulse")
	local start = os.clock()
	local pump
	for _, key in camp:GetDescendants() do
		if key:IsA("ProximityPrompt") and key.ActionText:match("^Start wave 1 ") then
			pump = key
			break
		end
	end
	assert(pump and pump.Enabled and camp:GetAttribute("wave") == 0, "Fresh pump missing")
	local function delta()
		local pos = char:GetPivot().Position
		return V(walk.X - pos.X, 0, walk.Z - pos.Z)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	run:BindToRenderStep("NightGuide", Enum.RenderPriority.Camera.Value + 1, function()
		if not char.Parent or humanoid.Health <= 0 then return end
		-- Apply ordinary walking input each frame. No world or character transforms.
		local step = if walk then delta() else V(0, 0, 0)
		humanoid:Move(if step.Magnitude > 0.8 then step.Unit else V(0, 0, 0), false)
		local focus = look or walk
		if focus and (focus - head.Position).Magnitude > 0.1 then
			local eye = head.Position + V(0, 2, 0) - (focus - head.Position).Unit * 5
			camera.CFrame = CFrame.lookAt(eye, focus)
			camera.Focus = CFrame.new(focus)
		end
	end)
	local function alive()
		assert(char == player.Character and humanoid.Health > 0, "Lost defender")
		assert(os.clock() - start < 90, "Defense timed out")
	end
	look = pump.Parent.Position
	walk = look + V(0, 0, 2)
	repeat
		alive()
		assert(os.clock() - start < 12, "Start wave pump out of range from " .. tostring(char:GetPivot().Position))
		task.wait(0.05)
	until (char:GetPivot().Position - look).Magnitude < math.min(4.25, pump.MaxActivationDistance - 0.5)
	walk = nil
	-- Let the proximity prompt settle after crossing the ledger area.
	task.wait(1.2)
	pump:InputHoldBegin()
	task.wait(pump.HoldDuration + 0.4)
	pump:InputHoldEnd()
	local launch = os.clock()
	repeat
		task.wait(0.1)
		assert(os.clock() - launch < 5, "Pump hold failed")
	until camp:GetAttribute("wave") == 1 and camp:GetAttribute("remaining") == 3
	humanoid:EquipTool(tool)
	local hits, down, shots = 0, 0, 0
	echo.OnClientEvent:Connect(function(message)
		if message == "Hit" then hits += 1 end
		if message == "Down" then down += 1 end
	end)
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.FilterDescendantsInstances = {char}
	local nextShot = 0
	-- Cover the south approach from the pump, then cross the turntable
	-- between the two side attacks. Move only while out of firing position.
	for index, lane in {"South", "East", "West"} do
		local station = ({V(0, 0, 89), V(35, 0, 9), V(-34, 0, 2)})[index]
		walk, look = station, nil
		-- The watch may finish a target before the player lands the last hit.
		while camp:GetAttribute("remaining") > 3 - index do
			alive()
			local enemy, torso
			for _, model in camp:GetChildren() do
				if model:GetAttribute("Approach") == lane then
					enemy, torso = model, model:FindFirstChild("UpperTorso")
					break
				end
			end
			if torso then
				look = torso.Position
				local shot = look - head.Position
				if shot.Magnitude < 80 and shot.Magnitude > 0.1 and os.clock() >= nextShot then
					local wall = workspace:Raycast(head.Position, shot, rays)
					if not wall or wall.Instance:IsDescendantOf(enemy) then
						assert(tool.Parent == char, "Pulse unequipped")
						echo:FireServer(shot.Unit)
						shots += 1
						nextShot = os.clock() + tool:GetAttribute("Interval") + 0.08
					end
				end
			end
			assert((camp:GetAttribute("WaveDamage") or 0) == 0, lane .. " breached at " .. tostring(char:GetPivot().Position) .. " shots " .. shots .. " downs " .. down)
			task.wait(0.06)
		end
	end
	assert(shots > 0 and hits + down > 0, "No player contribution")
	report:FireServer(true, string.format("%d shots, %d hits, %d downs in %.1fs", shots, hits, down, os.clock() - start))
end)
run:UnbindFromRenderStep("NightGuide")
camera.CameraType = Enum.CameraType.Custom
if not ok then report:FireServer(false, tostring(result)) end
]==]
local report = Instance.new("RemoteEvent")
report.Name = name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalFirstNight"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local status, detail
game.ReplicatedStorage.FirstNightCheck.OnServerEvent:Connect(function(player, passed, message)
	if player.Parent == game.Players and status == nil then status, detail = passed, message end
end)
local ok, result = pcall(function()
	assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local test only")
	local deadline = os.clock() + 200
	repeat task.wait(0.15) until status ~= nil or os.clock() > deadline
	assert(status == true, detail or "Solo client timed out")
	local camp = workspace.Strawn
	local ledger = game.ReplicatedStorage.CampLedger
	assert(#game.Players:GetPlayers() == 1, "Not solo")
	assert(camp:GetAttribute("wave") == 1 and camp:GetAttribute("remaining") == 0, "Unfinished wave")
	assert(camp:GetAttribute("WaveDamage") == 0 and camp:GetAttribute("hull") == 100, "Damaged camp")
	assert(camp:GetAttribute("scrap") == 3 and ledger:GetAttribute("xp") == 2, "Missing salvage or victory XP")
	for _, actor in camp:GetChildren() do
		assert(not actor:GetAttribute("Approach"), "Stale attacker")
	end
	return "Solo first night, 100 hull, 3 scrap, 2 XP / " .. detail
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok, result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(1, "LocalFirstNight")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
