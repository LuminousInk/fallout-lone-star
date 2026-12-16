-- Run from Edit on an unpublished, disposable local candidate. A staged
-- workforce isolates the visual transitions from the full siege and UI tests.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit only")
local studio = game:GetService("StudioTestService")
local source = game.ServerScriptService.Strawn.Workforce
local wrapper = Instance.new("ModuleScript")
wrapper.Name = "Workforce"
wrapper.Source = [==[
local base = require(script.Parent.OriginalCrew)
local economy = require(script.Parent.Enterprise)(require(script.Parent.Pacts))
local state = require(script.Parent.Round).new()
local town = economy.new()
town.medkits, town.shift, town.batch = 1, 18, 1
return function(...)
	local update, reset, snapshot, publish = base(...)
	local phase = "Sorting"
	local function show()
		local stage = if phase == "Sorting" then phase else "Processing"
		return update(town, false, stage, false, nil, false, nil, if phase == "Recovery" then 1 else 0)
	end
	game.ReplicatedStorage.PressCheck.OnServerEvent:Connect(function(p, nextPhase, report)
		if p.UserId >= 0 or game.PlaceId ~= 0 then return end
		if nextPhase == "end" then
			game:GetService("StudioTestService"):EndTest(report)
			return
		elseif phase == "Sorting" and nextPhase == "Processing" then
			town.shift = 9
		elseif phase == "Processing" and nextPhase == "Recovery" then
			economy.breach(town, 1)
		elseif phase == "Recovery" and nextPhase == "Return" then
			assert(economy.work(town, state, "recoverTo", 1))
			assert(town.medkits == 0 and town.injured == 0)
		else
			error("Unexpected transition " .. tostring(nextPhase))
		end
		phase = nextPhase
		show()
	end)
	return show, reset, snapshot, publish
end
]==]
local client = Instance.new("LocalScript")
client.Name = "PressCheck"
client.Source = [==[
local remote = game.ReplicatedStorage:WaitForChild("PressCheck")
local function waitFor(reason, read)
	local limit = os.clock() + 24
	repeat
		task.wait(0.03)
		local result = read()
		if result then return result end
	until os.clock() > limit
	error(reason)
end
local ok, result = pcall(function()
	local camp = workspace:WaitForChild("Strawn", 45)
	local crew = camp:WaitForChild("Workforce", 35)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local function focus(point)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(point + Vector3.new(0, 2, 9), point)
		camera.Focus = CFrame.new(point)
	end
	local function actor(role)
		local slot = crew:FindFirstChild(role)
		if slot then return slot:FindFirstChild("Scrapper") end
	end
	local function plate(body)
		return body:FindFirstChild("ResidentPlate", true)
	end
	local function caption(body, expected)
		local label = body.UpperTorso:FindFirstChildWhichIsA("TextLabel", true)
		return label and label.Text:find(expected, 1, true) and not plate(body)
	end
	local worker = waitFor("no porter", function() return actor("Workshop") end)
	local name = worker:GetAttribute("ResidentName")
	local function check(body, stage)
		local sign = plate(body)
		local target = sign and sign.Adornee
		if not target then
			focus(body.UpperTorso.Position)
			return
		end
		focus(target.Position)
		if target ~= body.UpperTorso and sign.TextLabel.Text == name .. "  /  " .. stage then
			assert(not sign.AlwaysOnTop and sign.Enabled, "nameplate depth")
			return sign
		end
	end
	waitFor("sorter label", function() return check(worker, "Sorting") end)
	remote:FireServer("Processing")
	local clearance = waitFor("no parcel or carrying label", function()
		local sign = check(worker, "Carrying")
		local box = sign and sign.Adornee:FindFirstChild("Work in progress")
		if box then
			local y = sign.Adornee.Position.Y + sign.StudsOffsetWorldSpace.Y
			return y - box.Position.Y - box.Size.Y / 2
		end
	end)
	assert(clearance > 0, "nameplate below box")
	local label = waitFor("no press label", function() return check(worker, "Processing") end)
	local point = label.Adornee.Position + label.StudsOffsetWorldSpace
	local wall = Instance.new("Part")
	wall.Size = Vector3.new(8, 8, 1)
	wall.Anchored, wall.CanCollide = true, false
	wall.CFrame = CFrame.new(point:Lerp(camera.CFrame.Position, 0.5))
	wall.Parent = workspace
	task.wait(0.4)
	assert(table.find(camera:GetPartsObscuringTarget({point}, {}), wall) and not label.AlwaysOnTop, "wall depth")
	wall:Destroy()
	local guard = waitFor("no guard", function() return actor("Militia") end)
	focus(guard.UpperTorso.Position)
	waitFor("no guard plate", function() return plate(guard) end)
	remote:FireServer("Recovery")
	waitFor("competing repair label", function() return caption(guard, "Patching hull") end)
	waitFor("patient identity or label", function()
		local patient = actor("Recovery")
		if patient then
			focus(patient.UpperTorso.Position)
			return not actor("Workshop") and patient:GetAttribute("ResidentName") == name and caption(patient, name)
		end
	end)
	remote:FireServer("Return")
	local mid = false
	waitFor("return walk or press label", function()
		local body = actor("Workshop")
		if not body or body:GetAttribute("ResidentName") ~= name then return end
		local origin = body:GetAttribute("WalkFrom")
		if not origin then return end
		local delta = body:GetAttribute("PostBasis").Position - origin
		local fraction = (body.LowerTorso.Position - origin):Dot(delta.Unit) / delta.Magnitude
		if fraction > 0.15 and fraction < 0.85 then mid = true end
		return check(body, "Processing") and mid and not actor("Recovery")
	end)
	focus(guard.UpperTorso.Position)
	waitFor("guard plate not restored", function() return not guard:GetAttribute("Patching") and plate(guard) end)
	return string.format("%s / %.2f studs above parcel / wall in sightline / patch / recovery / walked back to press", name, clearance)
end)
remote:FireServer("end", game.HttpService:JSONEncode({ok = ok, result = tostring(result)}))
]==]
local event = Instance.new("RemoteEvent")
event.Name = client.Name
local server = Instance.new("Script")
server.Name = "PressTimeout"
server.Source = [[
task.wait(140)
game:GetService("StudioTestService"):EndTest("Press check timed out")
]]
local ok, result = pcall(function()
	source.Name = "OriginalCrew"
	wrapper.Parent = source.Parent
	event.Parent = game.ReplicatedStorage
	client.Parent = game.StarterPlayer.StarterPlayerScripts
	server.Parent = game.ServerScriptService
	return studio:ExecuteMultiplayerTestAsync(1, "PressCheck")
end)
wrapper:Destroy()
source.Name = "Workforce"
server:Destroy()
event:Destroy()
client:Destroy()
assert(ok, tostring(result))
return result
