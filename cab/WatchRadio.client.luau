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

local function readable(camera, char, model)
	if not camera then
		return false
	end
	local pos = model.UpperTorso.Position
	local eye = camera.CFrame.Position
	local top = pos + Vector3.new(0, 5, 0)
	local point, visible = camera:WorldToViewportPoint(top)
	local width = camera.ViewportSize.X
	-- Allow room for the entire 288 x 60 plate, its offset and the top HUD.
	local margin = math.min(144, width * 0.45)
	if
		not visible
		or point.X < margin
		or point.X > width - margin
		or point.Y < 77 + camera.ViewportSize.Y * 0.11
		or (pos - eye).Magnitude >= 28
	then
		return false
	end
	sight.FilterDescendantsInstances = { char, model }
	return not workspace:Raycast(eye, top - eye, sight) and not workspace:Raycast(eye, pos - eye, sight)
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
		if
			active.loss ~= loss
			or active.driver ~= driver
			or age >= 8
			or distance(active.model, root) > 25
			or not readable(workspace.CurrentCamera, char, active.model)
		then
			stop()
		elseif age >= 4 and not active.reply then
			active.reply = true
			-- A glance past a post must not spend the player's one exchange.
			if loss then
				losses[active.faction] = loss
			elseif driver then
				trips[active.faction] = driver
			else
				heard[active.faction] = true
			end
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
			if readable(camera, char, model) then
				nearest, faction, range = model, i, d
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
		pair = lines[faction].loss
	elseif driver then
		local trip = lines[faction].trip
		pair = { trip[1]:gsub("{driver}", driver), (trip[2]:gsub("{driver}", driver)) }
	end
	board:show(nearest:GetAttribute("WatchName"), pair[1])
	active =
		{ faction = faction, model = nearest, start = now, board = board, pair = pair, loss = loss, driver = driver }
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
