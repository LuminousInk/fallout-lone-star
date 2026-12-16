-- Run in local Studio Edit on a disposable build. Allow 300 s for terrain
-- streaming and one real 90 s cache cycle. No shortened timers or mock rigs.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio() and not run:IsRunning(), "Local Studio Edit only")
assert(not game.ReplicatedStorage:FindFirstChild("WildlifeCheck"), "Already installed")
local studio = game:GetService("StudioTestService")
local report = Instance.new("RemoteEvent")
report.Name = "WildlifeCheck"
report.Parent = game.ReplicatedStorage
local client = Instance.new("LocalScript")
client.Name = report.Name
client.Source = [==[
local player = game.Players.LocalPlayer
if game.PlaceId ~= 0 or not game:GetService("RunService"):IsStudio() or player.UserId >= 0 then
	return
end
local storage = game.ReplicatedStorage
local channel = storage:WaitForChild("WildlifeCheck")
local prompts = game:GetService("ProximityPromptService")
local visible = {}
prompts.PromptShown:Connect(function(key) visible[key] = true end)
prompts.PromptHidden:Connect(function(key) visible[key] = nil end)
local function waitFor(seconds, label, check)
	local limit = os.clock() + seconds
	repeat
		local found = check()
		if found then return found end
		task.wait(0.1)
	until os.clock() > limit
	error("Timed out / " .. label)
end
local ok, result = pcall(function()
	local camp = workspace:WaitForChild("Strawn")
	local survey = storage:WaitForChild("CountySurvey")
	local ledger = storage:WaitForChild("CampLedger")
	local map = player:WaitForChild("PlayerGui"):WaitForChild("CountyMap")
	local route = map:WaitForChild("FindRoute")
	waitFor(90, "spawn", function()
		return camp:GetAttribute("Ready") and player.Character and player.Character.PrimaryPart
	end)
	local id = "copper_adit"
	local site
	for _, stop in game:GetService("HttpService"):JSONDecode(survey.Value).wilderness do
		if stop.id == id then site = stop end
	end
	assert(site, "Copper Breaks Adit missing")
	route:Fire(id)
	channel:FireServer("stream")
	local loot = waitFor(70, "crate position", function() return survey:GetAttribute("Loot_"..id) end)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(loot + Vector3.new(0, 5, 8), loot)
	camera.Focus = CFrame.new(loot)
	local function guide(empty)
		local title = site.name .. (if empty then " / Empty" else " / Ready")
		local delta = player.Character:GetPivot().Position - loot
		local range = Vector2.new(delta.X, delta.Z).Magnitude
		for _, item in map:GetChildren() do
			if not item:IsA("TextButton") or not item.Visible or item.Text:sub(1,#title) ~= title then continue end
			local d = tonumber(item.Text:match("(%d+) studs"))
			local row = item:FindFirstChildOfClass("TextLabel")
			if d and math.abs(d-range) < 2 and row and row.Visible and (row.Text:find("Restock ",1,true) ~= nil) == empty then
				return true
			end
		end
	end
	local function rat()
		local part = workspace:FindFirstChild("Pack rat")
		return part and part:IsA("MeshPart") and part.Transparency < 1 and (part.Position-loot).Magnitude < 25 and part
	end
	local first = waitFor(24, "approaching Pack rat", rat)
	local start = (first.Position-loot).Magnitude
	waitFor(8, "rat foraging and nearby Ready guide", function()
		return first.Parent and (first.Position-loot).Magnitude < start - 1 and guide(false)
	end)
	local before = ledger:GetAttribute("scrap")
	channel:FireServer("approach")
	local key = waitFor(14, "visible scrap hold and rat retreat", function()
		if first.Parent then return end
		for k in visible do
			if k.Enabled and k.ObjectText == site.name and k.ActionText:find("4 scrap",1,true) then return k end
		end
	end)
	local crate = key.Parent.Parent
	assert(crate:HasTag("WildernessCache") and (key.Parent.Position-loot).Magnitude < 0.1, "Wrong cache pin")
	local function choices(enabled)
		local count = 0
		for _, choice in key.Parent:GetChildren() do
			if choice:IsA("ProximityPrompt") and choice.ObjectText == site.name and choice.Enabled == enabled then
				count += 1
			end
		end
		return count == 2
	end
	assert(choices(true), "Missing alternatives")
	key:InputHoldBegin()
	task.wait(key.HoldDuration + 0.4)
	key:InputHoldEnd()
	waitFor(8, "four scrap and Empty guide", function()
		return choices(false) and crate:GetAttribute("Spent") and survey:GetAttribute("Spent_"..id)
			and ledger:GetAttribute("scrap") == before + 4 and guide(true)
	end)
	local deadline = survey:GetAttribute("Restock_"..id)
	assert(deadline and math.abs(deadline - workspace:GetServerTimeNow() - 90) < 8, "Wrong restock time")
	channel:FireServer("resetRange")
	waitFor(8, "leave wildlife radius", function() return (player.Character:GetPivot().Position-loot).Magnitude > 105 end)
	task.wait(1.5)
	channel:FireServer("returnRange")
	waitFor(8, "return to watch", function() return (player.Character:GetPivot().Position-loot).Magnitude < 55 end)
	waitFor(100, "Ready guide and two restored choices", function()
		if workspace:GetServerTimeNow() < deadline - 0.5 then
			assert(choices(false) and not rat(), "Premature restock or rat")
			return false
		end
		return choices(true) and crate:GetAttribute("Spent") == false and survey:GetAttribute("Spent_"..id) == false
			and not survey:GetAttribute("Restock_"..id) and guide(false)
	end)
	assert(waitFor(15, "fresh Pack rat after restock", rat) ~= first, "Stale animal")
	return site.name .. " / rat approach + retreat / 4 scrap / Ready > Empty > Ready / 90s / new rat"
end)
channel:FireServer("end", ok, tostring(result))
]==]
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "LocalWildlife"
server.Source = [==[
local studio = game:GetService("StudioTestService")
local channel = game.ReplicatedStorage.WildlifeCheck
local http = game:GetService("HttpService")
local function finish(ok, result)
	studio:EndTest(http:JSONEncode({ok = ok, result = result}))
end
channel.OnServerEvent:Connect(function(p, action, ok, result)
	assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio() and p.UserId < 0)
	if action == "end" then finish(ok, result) return end
	local survey = game.ReplicatedStorage.CountySurvey
	local root = p.Character.PrimaryPart
	root.Anchored = true
	if action == "stream" then
		for _, stop in http:JSONDecode(survey.Value).wilderness do
			if stop.id == "copper_adit" then
				p.Character:PivotTo(CFrame.new(stop.x, 550, stop.z))
			end
		end
		local limit = os.clock() + 70
		repeat task.wait(0.2) until survey:GetAttribute("Loot_copper_adit") or os.clock() > limit
	end
	local loot = survey:GetAttribute("Loot_copper_adit")
	if not loot then return end
	local offsets = {stream = 42, approach = 2, resetRange = 116, returnRange = 42}
	p.Character:PivotTo(CFrame.new(loot + Vector3.new(offsets[action],1,0)))
end)
task.delay(285, function() finish(false, "Wildlife QA timed out") end)
]==]
server.Parent = game.ServerScriptService
local ok, result = pcall(function()
	return studio:ExecuteMultiplayerTestAsync(1, "LocalWildlife")
end)
server:Destroy()
client:Destroy()
report:Destroy()
assert(ok, tostring(result))
return result
