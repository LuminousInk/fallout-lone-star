-- Run in Edit mode on a fresh, unpublished Studio copy. Leave both clients idle.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit mode only")
local studio = game:GetService("StudioTestService")
local name = "PassengerCheck"
assert(not game.ReplicatedStorage:FindFirstChild(name), "Passenger test already installed")
local client = Instance.new("LocalScript")
client.Name = name
client.Source = [==[
local p = game.Players.LocalPlayer
local run = game:GetService("RunService")
if not run:IsStudio() or game.PlaceId ~= 0 then return end
local report = game.ReplicatedStorage:WaitForChild("PassengerCheck")
local input = game.ReplicatedStorage:WaitForChild("CabInput")
local camp = workspace:WaitForChild("Strawn")
local route = require(p:WaitForChild("PlayerScripts"):WaitForChild("Cab"):WaitForChild("Route"))
local prompts = game:GetService("ProximityPromptService")
local visible = {}
prompts.PromptShown:Connect(function(key) visible[key] = true end)
prompts.PromptHidden:Connect(function(key) visible[key] = nil end)
local V = Vector3.new
local data, car, h
local function board(driver)
	local target = if driver then "Drive" else "Ride"
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local limit = os.clock() + 12
	run:BindToRenderStep("CabBoard", Enum.RenderPriority.Camera.Value + 1, function()
		local pivot = car:GetPivot()
		local at = p.Character:GetPivot().Position
		local goal = pivot * V(if driver then -4.5 else 4.5, 0, -1)
		local d = V(goal.X - at.X, 0, goal.Z - at.Z)
		h:Move(if d.Magnitude > 1 then d.Unit else V(0, 0, 0), false)
		local focus = pivot.Position + V(0, 3, 0)
		camera.CFrame = CFrame.lookAt(focus + V(0, 10, -11), focus)
		camera.Focus = CFrame.new(focus)
	end)
	local key
	-- Settle beside the door first. Two passenger prompts compete for F
	-- as the avatar passes the rear seats on the way to the front.
	task.wait(2.5)
	repeat
		task.wait(0.06)
		for prompt in visible do
			if prompt.ActionText == target and prompt.Enabled and prompt:IsDescendantOf(car)
				and (prompt.Parent.Position - p.Character:GetPivot().Position).Magnitude < 6.3 then
				key = prompt
				break
			end
		end
	until key or os.clock() > limit
	run:UnbindFromRenderStep("CabBoard")
	h:Move(V(0, 0, 0), false)
	assert(key, "No visible " .. target .. " at " .. tostring(p.Character:GetPivot().Position))
	task.wait(0.4)
	assert(visible[key], target .. " prompt switched before boarding")
	key:InputHoldBegin()
	task.wait(key.HoldDuration + 0.3)
	key:InputHoldEnd()
	camera.CameraType = Enum.CameraType.Custom
	task.wait(1.5)
	assert(h.SeatPart, target .. " failed at " .. tostring(p.Character:GetPivot().Position)
		.. " key " .. tostring(key.Parent.Position) .. " visible " .. tostring(visible[key]))
end
local function steer()
	local seat = assert(h.SeatPart, "Driver missing")
	local braking = false
	local limit = os.clock() + 28
	run:BindToRenderStep("PassengerRoute", Enum.RenderPriority.Last.Value, function()
		local cf = car:GetPivot()
		local pos = cf.Position
		if pos.Z >= 320 then braking = true end
		local target = if pos.Z < 270 then route.next(data, pos, data.districts[8]) else nil
		local aim = if target then V(target.x, pos.Y, target.z) else V(0, pos.Y, 350)
		local d = cf:VectorToObjectSpace(aim - pos)
		-- Let the production Cab.Input heartbeat send the actual driver axes.
		seat.SteerFloat = if braking then 0 else math.clamp(math.atan2(d.X, -d.Z) * 2, -1, 1)
		seat.ThrottleFloat = if braking then 0 elseif pos.Z > 270 then 0.35 else 0.58
	end)
	repeat task.wait(0.1) until braking or not h.SeatPart or os.clock() > limit
	run:UnbindFromRenderStep("PassengerRoute")
	seat.SteerFloat, seat.ThrottleFloat = 0, 0
	assert(braking and h.SeatPart == seat, "Drive stalled at " .. tostring(car:GetPivot().Position))
end
report.OnClientEvent:Connect(function(action, when)
	local ok, reason = pcall(function()
		if action == "driver" or action == "rider" then
			board(action == "driver")
		elseif action == "probe" then
			assert(h.SeatPart and h.SeatPart.Name == "Passenger", "Not passenger")
			for _ = 1, 10 do
				input:FireServer(-1, 1)
				task.wait(0.08)
			end
			report:FireServer("probe")
		elseif action == "drive" then
			steer()
			report:FireServer("braking")
		elseif action == "exit" then
			repeat task.wait() until workspace:GetServerTimeNow() >= when
			local seat = assert(h.SeatPart, "Lost seat before exit")
			local gui = p.PlayerGui:FindFirstChild("CabExit")
			assert(gui and gui.Enabled, "Missing exit control")
			input:FireServer("exit", seat)
			local deadline = os.clock() + 5
			repeat task.wait(0.1) until (not h.SeatPart and not h.Sit and not gui.Enabled) or os.clock() >= deadline
			assert(not h.SeatPart and not h.Sit and not gui.Enabled, "Client still seated or exit UI visible")
			report:FireServer("walking")
		end
	end)
	if not ok then report:FireServer("error", tostring(reason)) end
end)
repeat task.wait(0.2) until camp:GetAttribute("Ready") and p.Character and p.Character.PrimaryPart
data = game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage:WaitForChild("CountySurvey").Value)
car = camp:WaitForChild("roundhouse"):WaitForChild("Buggy")
h = p.Character:WaitForChild("Humanoid")
report:FireServer("ready")
]==]
local report = Instance.new("RemoteEvent")
report.Name = name
report.Parent = game.ReplicatedStorage
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalPassenger"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local channel = game.ReplicatedStorage.PassengerCheck
local progress, exits, failure = {}, {}, nil
channel.OnServerEvent:Connect(function(p, message, detail)
	if message == "error" then failure = detail end
	progress[p] = message
end)
local function waitFor(timeout, check, reason)
	local limit = os.clock() + timeout
	repeat
		assert(not failure, tostring(failure))
		if check() then return end
		task.wait(0.08)
	until os.clock() >= limit
	error(reason)
end
local ok, result = pcall(function()
	assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local test only")
	waitFor(95, function()
		local crew = game.Players:GetPlayers()
		if #crew ~= 2 then return false end
		for _, p in crew do
			assert(p.UserId < 0, "Simulated clients only")
			if progress[p] ~= "ready" then return false end
		end
		return true
	end, "Two clients required")
	local driver, rider = table.unpack(game.Players:GetPlayers())
	local car = workspace.Strawn.roundhouse.Buggy
	local start = car:GetPivot()
	assert(car.Cab.MaxSpeed == 45 and start.Z < 135 and not car:GetAttribute("FleetUpgrade"), "Stock buggy required")
	local function board(p, role, name)
		channel:FireClient(p, role)
		waitFor(16, function()
			local h = p.Character.Humanoid
			return h.SeatPart and h.SeatPart.Parent == car and h.SeatPart.Name == name and h.SeatPart.Occupant == h
		end, "Boarding " .. role)
		return p.Character.Humanoid.SeatPart
	end
	local cab = board(driver, "driver", "Cab")
	local passenger = board(rider, "rider", "Passenger")
	local messages = 0
	game.ReplicatedStorage.CabInput.OnServerEvent:Connect(function(p, gas, turn)
		if gas == "exit" and turn == (if p == driver then cab else passenger) then
			exits[p] = os.clock()
			task.delay(0.15, function()
				exits[p.Name .. "point"] = car:GetPivot():PointToObjectSpace(p.Character:GetPivot().Position)
			end)
		elseif p == rider and gas == -1 and turn == 1 then
			messages += 1
		end
	end)
	channel:FireClient(rider, "probe")
	waitFor(5, function() return progress[rider] == "probe" and messages == 10 end, "Missing passenger inputs")
	assert((car:GetPivot().Position - start.Position).Magnitude < 0.05, "Passenger moved buggy")
	channel:FireClient(driver, "drive")
	local crossed = false
	waitFor(32, function()
		assert(cab.Occupant == driver.Character.Humanoid and passenger.Occupant == rider.Character.Humanoid, "Lost rider")
		local pos = car:GetPivot().Position
		if pos.Z >= 228 and pos.Z <= 260 and math.abs(pos.X) < 15 then crossed = true end
		return progress[driver] == "braking"
	end, "No driver crossing")
	task.wait(2)
	local parked = car:GetPivot()
	task.wait(0.35)
	assert(crossed and parked.Z >= 310 and (car:GetPivot().Position - parked.Position).Magnitude < 0.05, "Not parked beyond rails")
	channel:FireAllClients("exit", workspace:GetServerTimeNow() + 0.75)
	waitFor(8, function()
		return exits[driver] and exits[rider] and progress[driver] == "walking" and progress[rider] == "walking"
	end, "Both exits required")
	assert(math.abs(exits[driver] - exits[rider]) < 0.4, "Exit requests too far apart")
	task.wait(1)
	assert(not cab.Occupant and not passenger.Occupant, "Seat still occupied")
	local span = car:GetAttribute("Span") * car:GetScale()
	local function foot(p)
		local h = p.Character.Humanoid
		assert(not h.SeatPart and not h.Sit and h.Health > 0 and h.FloorMaterial ~= Enum.Material.Air, "Unstable exit")
		local point = p.Character:GetPivot().Position
		local localPoint = parked:PointToObjectSpace(point)
		assert(math.abs(localPoint.X) > span.X / 2 or math.abs(localPoint.Z) > span.Z / 2, "Inside vehicle " .. p.Name .. " " .. tostring(localPoint) .. " span " .. tostring(span) .. " at release " .. tostring(exits[p.Name .. "point"]))
		assert(localPoint.Magnitude < 20, "Respawn or remote exit")
		return point
	end
	local gap = (foot(driver) - foot(rider)).Magnitude
	assert(gap > 3, "Overlapping exits")
	return string.format("Stock buggy, passenger input rejected, rails cleared to Z %.1f, exits %.2fs apart, gap %.1f",
		parked.Z, math.abs(exits[driver] - exits[rider]), gap)
end)
studio:EndTest(game:GetService("HttpService"):JSONEncode({ok=ok, result=tostring(result)}))
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(2, "LocalPassenger")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
