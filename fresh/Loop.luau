--!nonstrict
local Players = game:GetService("Players")
local salvageClaim = require(script.Parent.SalvageClaim)
local pulse = require(script.Parent.Pulse)
local Round = require(script.Parent.Round)
local approach = require(script.Parent.Approach)
local horde = require(script.Parent.Horde)
local rig = require(script.Parent.Runner)
local V = Vector3.new
return function(root, g, slots, installCommerce, roads)
	local state = Round.new()
	local walls = {}
	local gates = { { -15, 120, 90 }, { 122, -15, 0 }, { -122, 15, 0 }, { 15, 120, 90 } }
	local workshop, emergency, commerce
	local function patchCost()
		if state.hull >= 25 or state.remaining > 0 then
			return nil
		end
		return math.ceil((25 - state.hull) / 4)
	end
	local function update()
		if commerce then
			commerce.sync()
		end
		if workshop and emergency then
			-- An emergency patch can save a badly damaged checkpoint. The market
			-- remains the only way to repair the camp above a quarter hull.
			local patch = patchCost()
			workshop.Enabled = state.barricades < #gates
			emergency.Enabled = patch ~= nil
			if patch then
				emergency.ActionText = "Patch to 25% / " .. patch .. " scrap"
				emergency.UIOffset = Vector2.new(0, if workshop.Enabled then -86 else 0)
			end
		end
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
			if player.Parent ~= Players or not char or not char.Parent then
				return
			end
			local h = char:FindFirstChildOfClass("Humanoid")
			if
				key.Enabled
				and h
				and h.Health > 0
				and not h.Sit
				and not h.SeatPart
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
	if installCommerce then
		commerce = installCommerce(root, g, slots, state, prompt, update, roads)
	end
	local function reward(key)
		return function(amount)
			if commerce and commerce.clear(key) == false then
				return
			end
			grant(amount)
		end
	end
	require(script.Parent.LastExitRun).install(root, slots[8], grant)
	require(script.Parent.Governor).install(root, g, slots, prompt, reward("perdido"), commerce)
	require(script.Parent.Roadside).install(root, g, prompt, reward("exchange"))
	require(script.Parent.Market).install(root, g, slots[8], prompt, reward("loop"), function(cost, amount)
		if not Round.repair(state, cost, amount) then
			return false
		end
		update()
		return true
	end, commerce)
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
	workshop = prompt(station, "Workshop", "Build fence / 3 scrap", function()
		if Round.build(state) then
			rebuild()
			update()
		end
	end, 6)
	-- Separate buttons prevent two simultaneous repairs from buying a fence.
	emergency = prompt(station, "Emergency repair", "Patch hull", function()
		local cost = patchCost()
		if cost and Round.repair(state, cost, 25 - state.hull) then
			update()
		end
	end, 6)
	emergency.KeyboardKeyCode = Enum.KeyCode.F
	emergency.GamepadKeyCode = Enum.KeyCode.ButtonB
	emergency.Enabled = false
	local console = g.put(root, "Pump", -13, 71, 0, 2.5, "upright")
	local enemies = {}
	local running = false
	local queue, clock = {}, 0
	local function status()
		root:SetAttribute("Incoming", #queue)
		for _, lane in approach.lanes do
			local n, eta, active = horde.forecast(lane, approach.breach, enemies, queue, clock)
			root:SetAttribute(lane.name, n)
			root:SetAttribute(lane.name .. "ETA", eta)
			root:SetAttribute(lane.name .. "Active", active)
		end
	end
	local function deploy()
		while queue[1] and queue[1].at <= clock do
			local p = table.remove(queue, 1)
			local lane = p.lane
			local x, z = approach.point(lane, p.distance, p.offset)
			local bot, basis = g.put(nil, "Mutant", x, z, math.deg(math.atan2(-lane.x, -lane.z)), p.scale, "upright")
			p.rest = rig(bot, basis, p.index * 2.37, p.scale, p.role)
			bot:SetAttribute("Approach", lane.name)
			bot:SetAttribute("Role", p.role)
			bot:SetAttribute("Clan", p.clan)
			bot:SetAttribute("Vitality", p.hp)
			enemies[bot] = p
			bot.Parent = root
		end
	end
	status()
	local checkpointUI = Instance.new("RemoteEvent")
	checkpointUI.Name = "DepotCheckpoint"
	checkpointUI.Parent = game:GetService("ReplicatedStorage")
	local save = g.put(root, "Mail", -22, 90, 0, 1.5, "upright")
	local restore = g.put(root, "Mail", -16, 90, 0, 1.5, "upright")
	local joinCamp, saveWave, keepRetry = require(script.Parent.CampCheckpoint)(
		Players,
		state,
		checkpointUI,
		prompt,
		save,
		restore,
		function()
			root:SetAttribute("WaveDamage", 0)
			root:SetAttribute("Horn", "")
			if commerce then
				commerce.restored()
			end
			rebuild()
			update()
		end,
		commerce and commerce.codec
	)
	local function callClan(hp)
		local clan = horde.call(queue, hp, clock)
		if clan then
			root:SetAttribute("Horn", clan)
			status()
		end
	end
	local function victory()
		if commerce then
			commerce.won()
		end
		saveWave()
	end
	local function defeated(bot)
		if not enemies[bot] then
			return
		end
		local role = enemies[bot].role
		if role == "Bullhorn" then
			callClan(0)
		end
		enemies[bot] = nil
		bot:Destroy()
		status()
		if Round.resolve(state, false, role) then
			victory()
		end
		update()
	end
	local defense
	local function wave()
		if running then
			return
		end
		local party = math.min(4, #Players:GetPlayers())
		if not Round.begin(state, party) then
			return
		end
		local damage = 0
		if commerce then
			commerce.start()
		end
		root:SetAttribute("WaveDamage", 0)
		root:SetAttribute("Horn", "")
		running = true
		defense.Enabled = false
		clock = 0
		queue = horde.plan(approach, state.wave, party, state.remaining)
		deploy()
		status()
		update()
		local elapsed = 0
		while state.remaining > 0 do
			local dt = math.min(0.3, task.wait(0.05))
			if state.remaining == 0 then
				break
			end
			clock += dt
			deploy()
			if commerce then
				commerce.watch(enemies, clock, defeated, pulse.watchImpact)
			end
			local players, now = Players:GetPlayers(), os.clock()
			for bot, p in enemies do
				if state.remaining == 0 then
					break
				end
				if p.role == "Bullhorn" then
					callClan(p.hp)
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
					local hit = Round.damage(state, p.role)
					if commerce then
						hit = commerce.breach(hit)
					end
					damage += hit
					root:SetAttribute("WaveDamage", damage)
					status()
					if Round.resolve(state, true, p.role, hit) then
						victory()
					end
					update()
				else
					local nx, nz = approach.point(p.lane, p.distance - 3, p.offset)
					local y = approach.elevation(p, g.required)
					local pos = V(x, y + 0.08 + 0.085 * math.cos(1.86 * p.distance), z)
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
		table.clear(queue)
		status()
		running = false
		defense.Enabled = true
		if state.wave == 0 then
			keepRetry()
			root:SetAttribute("Horn", "")
			rebuild()
		end
	end
	defense = prompt(console, "Defense", "Start wave", wave, 6)
	if commerce then
		commerce.trackPump(defense)
	end

	update()
	return function(player)
		joinCamp(player)
		pulse.equip(player, enemies, defeated, commerce and commerce.boost)
		local playerGui = player:WaitForChild("PlayerGui", 10)
		if not playerGui or player.Parent ~= Players then
			return
		end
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
				"SCRAP %d    /    FENCES %d/4    /    CAMP %d%%    /    WAVE %d    /    MUTANTS %d",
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
		gui.Parent = playerGui
	end, function(box, location, action, onCycle)
		local mine = not location or location == "Copper Breaks" or location == "Rust-Maw Mill"
		local function collect(amount)
			if mine and commerce then
				commerce.mine()
			end
			grant(amount)
		end
		prompt(
			box,
			location or "Copper Breaks",
			if mine and commerce then "Recover ore / 4 scrap" else action or "Recover ore / 4 scrap",
			salvageClaim(box, collect, 4, 90, onCycle)
		)
	end, function(zone, site, survey)
		require(script.Parent.FieldJobs)(zone, site, prompt, reward(site.key), survey, commerce)
	end
end
