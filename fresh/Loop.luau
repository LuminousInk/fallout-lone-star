--!nonstrict
local Players = game:GetService("Players")
local salvageClaim = require(script.Parent.SalvageClaim)
local pulse = require(script.Parent.Pulse)
local Round = require(script.Parent.Round)
local approach = require(script.Parent.Approach)
local rig = require(script.Parent.Runner)
local V = Vector3.new
return function(root, g, slots)
	local state = Round.new()
	local checkpoint = Round.save(state)
	local host
	local walls = {}
	local gates = { { -15, 120, 90 }, { 122, -15, 0 }, { -122, 15, 0 }, { 15, 120, 90 } }
	local function update()
		for k, v in state do
			root:SetAttribute(k, v)
		end
	end
	local function prompt(model, label, action, callback, radius)
		local p = model:FindFirstChildWhichIsA("BasePart")
		local key = Instance.new("ProximityPrompt")
		key.ObjectText = label
		key.ActionText = action
		key.RequiresLineOfSight = false
		key.HoldDuration = 0.32
		key.MaxActivationDistance = radius or 10
		key.Parent = p
		key.Triggered:Connect(function(player)
			local char = player.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			if
				key.Enabled
				and h
				and h.Health > 0
				and (char:GetPivot().Position - p.Position).Magnitude <= key.MaxActivationDistance + 2
			then
				callback(player, key)
			end
		end)
		return key
	end
	local function grant(scrap)
		state.scrap = math.min(999999, state.scrap + scrap)
		update()
	end
	require(script.Parent.LastExitRun).install(root, slots[8], grant)
	require(script.Parent.Governor).install(root, g, slots, prompt, grant)
	require(script.Parent.Roadside).install(root, g, prompt, grant)
	require(script.Parent.Market).install(root, g, slots[8], prompt, grant, function(cost, amount)
		if not Round.repair(state, cost, amount) then
			return false
		end
		update()
		return true
	end)
	local function rebuild()
		for _, wall in walls do
			wall:Destroy()
		end
		table.clear(walls)
		for i = 1, state.barricades do
			local gate = gates[i]
			walls[i] = g.put(root, "Fence", gate[1], gate[2], gate[3], 1, "solid")
		end
	end
	for _, site in { slots[1], slots[5] } do
		for i, offset in { { -7, 10 }, { -13, -6 }, { 18, 18 } } do
			local box = g.put(
				root,
				"Crate",
				site.x + offset[1] - (if site == slots[1] then 57 else 0),
				site.z + offset[2] + (if site == slots[1] then 79 else 0),
				12 * i,
				0.8,
				"solid"
			)
			local amount = if site == slots[5] then 4 else 2
			prompt(box, "Salvage", "Collect scrap", salvageClaim(box, grant, amount, 30))
		end
	end
	local station = g.put(root, "Scrapper", -28, 81, 180, 1, "upright")
	prompt(station, "Workshop", "Build fence · 3 scrap", function()
		if Round.build(state) then
			rebuild()
			update()
		end
	end)
	local console = g.put(root, "Pump", -13, 71, 0, 2.5, "upright")
	local enemies = {}
	local running = false
	local function status()
		for _, lane in approach.lanes do
			local n, eta = 0, math.huge
			for _, p in enemies do
				if p.lane == lane then
					n += 1
					eta = math.min(eta, (p.distance - approach.breach) / p.speed)
				end
			end
			root:SetAttribute(lane.name, n)
			root:SetAttribute(lane.name .. "ETA", if n == 0 then 0 else math.max(1, math.ceil(eta)))
		end
	end
	status()
	local function defeated(bot)
		if not enemies[bot] then
			return
		end
		enemies[bot] = nil
		bot:Destroy()
		status()
		if Round.resolve(state, false) then
			checkpoint = Round.save(state)
		end
		update()
	end
	local function wave()
		if running then
			return
		end
		local party = math.min(4, #Players:GetPlayers())
		if not Round.begin(state, party) then
			return
		end
		local damage = 0
		root:SetAttribute("WaveDamage", 0)
		running = true
		local count = state.remaining
		for i = 1, count do
			local lane = approach.lanes[(i - 1) % 3 + 1]
			local rank = math.floor((i - 1) / 3)
			local offset = ({ 0, -6, 6, 3 })[rank + 1]
			local distance = lane.range + rank * 5
			local x, z = approach.point(lane, distance, offset)
			local bot, basis = g.put(nil, "Mutant", x, z, math.deg(math.atan2(-lane.x, -lane.z)), 1.23, "upright")
			local rest = rig(bot, basis, i * 2.37)
			bot:SetAttribute("Approach", lane.name)
			bot.Parent = root
			enemies[bot] = {
				hp = 2,
				ready = 0,
				swipe = 0,
				stun = 0,
				lane = lane,
				offset = offset,
				distance = distance,
				rest = rest,
				speed = (6.6 + math.min(3, state.wave * 0.25)) * (1 - rank * 0.052),
			}
		end
		status()
		update()
		local elapsed = 0
		while state.remaining > 0 do
			local dt = math.min(0.3, task.wait(0.05))
			local players, now = Players:GetPlayers(), os.clock()
			for bot, p in enemies do
				if state.remaining == 0 then
					break
				end
				if now < p.stun then
					continue
				end
				pulse.attack(bot, p, players, now)
				p.distance -= dt * p.speed
				local x, z = approach.point(p.lane, p.distance, p.offset)
				if p.distance < approach.breach then
					enemies[bot] = nil
					bot:Destroy()
					damage += math.min(state.hull, 18 - 3 * state.barricades)
					root:SetAttribute("WaveDamage", damage)
					status()
					if Round.resolve(state, true) then
						checkpoint = Round.save(state)
					end
					update()
				else
					local nx, nz = approach.point(p.lane, p.distance - 3, p.offset)
					local pos = g.required(x, z) + V(0, 0.08 + 0.085 * math.cos(1.86 * p.distance), 0)
					bot.LowerTorso.CFrame = CFrame.lookAt(pos, pos + V(x - nx, 0, z - nz)) * p.rest
				end
			end
			elapsed += dt
			if elapsed >= 0.25 then
				status()
				elapsed = 0
			end
		end
		for bot in enemies do
			bot:Destroy()
		end
		table.clear(enemies)
		status()
		running = false
		if state.wave == 0 then
			rebuild()
		end
	end
	prompt(console, "Defense", "Start wave", wave)
	local checkpointUI = Instance.new("RemoteEvent")
	checkpointUI.Name = "DepotCheckpoint"
	checkpointUI.Parent = game:GetService("ReplicatedStorage")
	local save = g.put(root, "Mail", -22, 90, 0, 1.5, "upright")
	local restore = g.put(root, "Mail", -16, 90, 0, 1.5, "upright")
	local function allowed(player)
		if player ~= host then
			checkpointUI:FireClient(player, "Only the host can manage checkpoints")
			return false
		end
		if state.remaining > 0 then
			checkpointUI:FireClient(player, "Finish the wave first")
			return false
		end
		return true
	end
	prompt(save, "Party checkpoint", "Save camp", function(player)
		if not allowed(player) then
			return
		end
		checkpoint = Round.save(state)
		checkpointUI:FireClient(player, "Copy this code to keep your camp", checkpoint, false)
	end)
	prompt(restore, "Party checkpoint", "Restore camp", function(player)
		if allowed(player) then
			checkpointUI:FireClient(player, "Paste a camp code or use the last checkpoint", checkpoint, true)
		end
	end)
	local last = 0
	checkpointUI.OnServerEvent:Connect(function(player, code)
		if player ~= host or state.remaining > 0 or type(code) ~= "string" or #code > 40 or os.clock() - last < 0.4 then
			return
		end
		local char = player.Character
		if not char or (char:GetPivot().Position - restore:GetPivot().Position).Magnitude > 14 then
			return
		end
		last = os.clock()
		local loaded = Round.load(code)
		if not loaded then
			checkpointUI:FireClient(player, "Invalid camp code", code, true)
			return
		end
		Round.restore(state, loaded)
		checkpoint = code
		rebuild()
		update()
		checkpointUI:FireClient(player, "Camp restored")
	end)
	update()
	Players.PlayerRemoving:Connect(function(player)
		if player == host then
			host = nil
			for _, other in Players:GetPlayers() do
				if other ~= player then
					host = other
					break
				end
			end
		end
	end)
	return function(player)
		host = host or player
		pulse.equip(player, enemies, defeated)
		local gui = Instance.new("ScreenGui")
		gui.Name = "Depot"
		gui.ResetOnSpawn = false
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(0.86, 0, 0, 38)
		label.Position = UDim2.fromScale(0.07, 0.02)
		label.BackgroundColor3 = Color3.fromRGB(34, 31, 24)
		label.BackgroundTransparency = 0.16
		label.Font = Enum.Font.GothamMedium
		label.TextColor3 = Color3.fromRGB(255, 226, 166)
		label.TextSize = 15
		label.TextWrapped = true
		label.Parent = gui
		local function refresh()
			label.Text = string.format(
				"SCRAP %d    •    FENCES %d/4    •    CAMP %d%%    •    WAVE %d    •    MUTANTS %d",
				state.scrap,
				state.barricades,
				state.hull,
				state.wave,
				state.remaining
			)
		end
		refresh()
		local link = root.AttributeChanged:Connect(refresh)
		gui.Destroying:Once(function()
			link:Disconnect()
		end)
		gui.Parent = player:WaitForChild("PlayerGui")
	end, function(box, location, action)
		prompt(box, location or "Copper Breaks", action or "Recover ore · 4 scrap", salvageClaim(box, grant, 4, 90))
	end, function(zone, site, survey)
		require(script.Parent.FieldJobs)(zone, site, prompt, grant, survey)
	end
end
