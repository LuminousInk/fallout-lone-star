-- Each player hears only the nearest allied post. Streaming a post back
-- in must not repeat a conversation the player has just passed.
local tags = game:GetService("CollectionService")
local player = game:GetService("Players").LocalPlayer
local heartbeat = game:GetService("RunService").Heartbeat
local ledger = game:GetService("ReplicatedStorage"):WaitForChild("CampLedger", 90)
if not ledger then
	return
end
local lines = require(script.Parent.WatchLines)
local caption = require(script.Parent.WatchCaption)
local posts, heard, losses = {}, {}, {}
local trips = {}
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.RespectCanCollide = true
local listener, active
local elapsed, quietUntil = 0, 0

local function stop()
	if active then
		active.board:destroy()
		active = nil
	end
end

local function distance(model, root)
	local torso = model:FindFirstChild("UpperTorso")
	if not torso or not model:IsDescendantOf(workspace) then
		return math.huge
	end
	return (root.Position - torso.Position).Magnitude
end

local function tickRadio(dt)
	elapsed += dt
	if elapsed < 0.25 then
		return
	end
	elapsed = 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local human = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not human or human.Health <= 0 or (ledger:GetAttribute("active") or 0) > 0 then
		stop()
		return
	end
	local now = workspace:GetServerTimeNow()
	local loss = ledger:GetAttribute("watchLossAt")
	if loss and now - loss > 75 then
		loss = nil
	end
	-- Dispatch moves the lead resident off their post. Manual freight
	-- leaves the crew at home and should never trigger an absent driver.
	local driver
	if not loss and (ledger:GetAttribute("eta") or 0) > 0 and ledger:GetAttribute("caravan") then
		driver = string.match(ledger:GetAttribute("crewDrivers") or "", "^[^,]+")
	end
	if active then
		local age = now - active.start
		if active.loss ~= loss or active.driver ~= driver or age >= 8 or distance(active.model, root) > 25 then
			stop()
		elseif age >= 4 and not active.reply then
			active.reply = true
			active.board:show("Strawn radio", active.pair[2])
		end
		return
	end
	if now < quietUntil then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local nearest, faction, range = nil, nil, 19
	for model in posts do
		local i = model:GetAttribute("WatchFaction")
		local d = distance(model, root)
		if d < range and lines[i] and model:GetAttribute("WatchName") then
			local pos = model.UpperTorso.Position
			local top = pos + Vector3.new(0, 3, 0)
			local _, visible = camera:WorldToViewportPoint(top)
			if visible and (pos - camera.CFrame.Position).Magnitude < 28 then
				-- Do not consume the one local exchange through a wall.
				sight.FilterDescendantsInstances = { char, model }
				-- A low barrier can leave the caption exposed above a hidden speaker.
				local eye = camera.CFrame.Position
				if not workspace:Raycast(eye, top - eye, sight) and not workspace:Raycast(eye, pos - eye, sight) then
					nearest, faction, range = model, i, d
				end
			end
		end
	end
	if not nearest then
		return
	end
	local repeated = if loss then losses[faction] == loss elseif driver then trips[faction] == driver else heard[faction]
	if repeated then
		return
	end
	local board = caption(nearest)
	if not board then
		return
	end
	local pair = lines[faction].idle
	if loss then
		losses[faction] = loss
		pair = lines[faction].loss
	elseif driver then
		trips[faction] = driver
		local trip = lines[faction].trip
		pair = { trip[1]:gsub("{driver}", driver), (trip[2]:gsub("{driver}", driver)) }
	else
		heard[faction] = true
	end
	board:show(nearest:GetAttribute("WatchName"), pair[1])
	active = { model = nearest, start = now, board = board, pair = pair, loss = loss, driver = driver }
	quietUntil = now + 12
end

local function add(model)
	posts[model] = true
	if not listener then
		listener = heartbeat:Connect(tickRadio)
	end
end
local added = tags:GetInstanceAddedSignal("AlliedWatch"):Connect(add)
local removed = tags:GetInstanceRemovedSignal("AlliedWatch"):Connect(function(model)
	posts[model] = nil
	if active and active.model == model then
		stop()
	end
	if listener and not next(posts) then
		listener:Disconnect()
		listener = nil
	end
end)
for _, post in tags:GetTagged("AlliedWatch") do
	add(post)
end
script.Destroying:Once(function()
	added:Disconnect()
	removed:Disconnect()
	if listener then
		listener:Disconnect()
	end
	stop()
	table.clear(posts)
end)
