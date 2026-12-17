--!nonstrict
local Players = game:GetService("Players")
local salvageClaim = require(script.Parent.SalvageClaim)
local pulse = require(script.Parent.Pulse)
local Round = require(script.Parent.Round)
local approach = require(script.Parent.Approach)
local horde = require(script.Parent.Horde)
local rig = require(script.Parent.Runner)
local Doctrine = require(script.Parent.Doctrine)
local Abilities = require(script.Parent.Abilities)
local NextStep = require(script.Parent.NextStep)
local Pacing = require(script.Parent.Pacing)
local WaveReport = require(script.Parent.WaveReport)
local Breach = require(script.Parent.Breach)
local Resolution = require(script.Parent.Resolution)
local Pacts = require(script.Parent.Pacts)
local V = Vector3.new
return function(root, g, slots, installCommerce, roads, countySurvey, founders, counter, yard)
	local state = Round.new()
	if yard then yard.dress(root, g) end
	local walls = {}
	local gates = {
		{ -15, 120, 90, "SW" },
		{ 122, -15, 0, "East" },
		{ -122, 15, 0, "West" },
		{ 15, 120, 90, "SE" },
	}
	if yard then gates = yard.sites end
	local workshop, emergency, commerce, picker
	local selected = Round.nextSite(state)
	local revision = 0
	local salvageBonus, charter, roles
	-- Founding doctrine and the Lone Star Watch buff. Neither is saved.
	local tracker = Doctrine.tracker(function()
		return charter and charter.group()
	end)
	local loneStar = false
	local function applyCharter()
		local group = charter and charter.group()
		local effects = Doctrine.effects(group)
		Pacts.setCharter({
			hands = effects.hands,
			price = effects.price + (if loneStar then Resolution.buff.payout else 0),
		})
	end
	local function snapshot()
		return if commerce then commerce.snapshot() else {}
	end
	local function patchCost()
		if state.hull >= 25 or state.remaining > 0 then
			return nil
		end
		return math.ceil((25 - state.hull) / 4)
	end
	local surveyed, guideOpening
	local function update()
		applyCharter()
		if commerce then
			commerce.charter(charter and charter.group())
			commerce.sync()
		end
		if workshop and emergency then
			-- An emergency patch can save a badly damaged checkpoint. The market
			-- remains the only way to repair the camp above a quarter hull.
			local patch = patchCost()
			local gate = gates[selected]
			if founders then
				root:SetAttribute("PlanRevision", revision)
				root:SetAttribute("BuiltSites", state.fenceMask or 2 ^ state.barricades - 1)
			end
			picker.Enabled = state.barricades < #gates - 1
			picker.ActionText = if gate then "Next site / " .. gate[4] else "All fences built"
			-- Publish only the next terrain sample. Preview never reserves a site
			-- or moves the actual build away from these gate coordinates.
			if surveyed ~= gate then
				local point = if gate then g.required(gate[1], gate[2]) else nil
				local bonus = if not gate then nil elseif selected == 1 or selected == 4 then "South -1" else gate[4] .. " -2"
				workshop:SetAttribute("FenceBonus", bonus)
				workshop:SetAttribute("FenceSite", point)
				surveyed = gate
			end
			workshop.Enabled = gate ~= nil
			workshop.ObjectText = string.format("Workshop %d/%d", state.barricades, #gates)
			if gate then
				local cost = if state.scrap < 3 then (3 - state.scrap) .. " scrap short" else "3 scrap"
				workshop.ActionText = gate[4] .. (yard and " / " or " fence / ") .. cost
			else
				workshop.ActionText = "All fences built"
			end
			emergency.Enabled = patch ~= nil
			if patch then
				emergency.ActionText = "Patch to 25% / " .. patch .. " scrap"
				emergency.UIOffset = Vector2.new(0, if workshop.Enabled then -86 else 0)
			end
		end
		for k, v in state do
			root:SetAttribute(k, v)
		end
		local snap = snapshot()
		root:SetAttribute("Caps", snap.caps)
		root:SetAttribute("Hands", if snap.workers then snap.workers + snap.militia + snap.drivers else nil)
		root:SetAttribute("Settlers", snap.population)
		local input = {
			scrap = state.scrap, caps = snap.caps, hull = state.hull, gates = state.barricades, wave = state.wave,
			remaining = state.remaining, population = snap.population, workers = snap.workers, militia = snap.militia,
			drivers = snap.drivers, injured = snap.injured, allies = snap.allies, sold = snap.sold,
			freight = snap.freight, shift = snap.shift, nextCost = snap.kitCost, nextName = "Fleet kit",
			won = loneStar,
		}
		local beat = NextStep.beat(input)
		root:SetAttribute("Beat", beat or 0)
		root:SetAttribute("BeatText", if beat then NextStep.beats[beat] else nil)
		local kind, advice = NextStep.recommend(input)
		root:SetAttribute("NextKind", kind)
		root:SetAttribute("NextUpgrade", advice)
		if Resolution.held(state.wave, state.remaining) then
			loneStar = true
		end
		root:SetAttribute("BullhornDefeated", if loneStar then true else nil)
		-- A restore or wipe below fifty re-arms the resolution card.
		if root:GetAttribute("ResolutionSent") then
			root:SetAttribute("ResolutionSent", Resolution.sent(true, state.wave))
		end
		-- Workshop voice for the blueprint panel.
		root:SetAttribute(
			"WorkshopVoice",
			if state.barricades == 0 then "South gate's wide open. Three scrap puts iron across the throat."
				elseif state.barricades >= #gates then "Three gates and the southeast fence holding. Save scrap for patches."
				else nil
		)
		root:SetAttribute("EndlessWatch", if Resolution.endless(state.wave) then true else nil)
		if guideOpening then
			guideOpening()
		end
	end
	local function prompt(model, label, action, callback, radius, heldSeconds)
		local p = model:FindFirstChildWhichIsA("BasePart")
		local key = Instance.new("ProximityPrompt")
		key.ObjectText = label
		key.ActionText = action
		key.RequiresLineOfSight = false
		key.HoldDuration = heldSeconds or 0.32
		key.MaxActivationDistance = radius or 10
		key.Parent = p
		local function eligible(player)
			local char = player.Character
			if player.Parent ~= Players or not char or not char.Parent then
				return
			end
			local h = char:FindFirstChildOfClass("Humanoid")
			return key.Enabled and key.Parent == p
				and h
				and h.Health > 0
				and not h.Sit
				and not h.SeatPart
				and (char:GetPivot().Position - p.Position).Magnitude <= key.MaxActivationDistance + 2
		end
		if heldSeconds then
			-- Both completion events consume the same hold. Slow clients
			-- sometimes release after a full hold without sending Triggered.
			local holds = setmetatable({}, { __mode = "k" })
			key.PromptButtonHoldBegan:Connect(function(player)
				holds[player] = if eligible(player) then { char = player.Character, start = os.clock() } else nil
			end)
			local function finish(player, triggered)
				local hold = holds[player]
				if not hold then
					return
				end
				local now = os.clock()
				local elapsed = now - hold.start
				holds[player] = nil
				if hold.char ~= player.Character or not eligible(player) or elapsed < heldSeconds - 0.15 then
					return
				end
				-- Studio can deliver HoldEnded just before Triggered in the
				-- same frame. Only a matching trigger may use the tolerance.
				if hold.released and (not triggered or now - hold.released > 0.15) then
					return
				end
				if not triggered and elapsed < heldSeconds then
					hold.released = now
					holds[player] = hold
					return
				end
				callback(player, key)
			end
			key.PromptButtonHoldEnded:Connect(function(player)
				finish(player, false)
			end)
			key.Triggered:Connect(function(player)
				finish(player, true)
			end)
		else
			key.Triggered:Connect(function(player)
				if eligible(player) then
					callback(player, key)
				end
			end)
		end
		return key
	end
	local function grant(scrap)
		state.scrap = math.min(999999, state.scrap + scrap)
		update()
	end
	if installCommerce then
		commerce = installCommerce(root, g, slots, state, prompt, update, roads)
	end
	local store = counter and counter.install(root, g, state, update, commerce)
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
		if not Round.repair(state, tracker.repair(cost), amount) then
			return false
		end
		tracker.repaired()
		update()
		return true
	end, commerce, countySurvey)
	local function rebuild()
		for i, wall in walls do
			if not Round.hasFence(state, i) then
				wall:Destroy()
				walls[i] = nil
			end
		end
		revision += 1
		selected = Round.nextSite(state)
		root:SetAttribute("fenceMask", state.fenceMask)
		for i, gate in gates do
			if not Round.hasFence(state, i) then
				continue
			end
			walls[i] = walls[i] or (yard and yard.build(root, g, i, prompt)) or g.put(root, "Fence", gate[1], gate[2], gate[3], 1, "solid")
		end
	end
	-- A full refinery sweep still pays twelve. The crew can take loose parts
	-- quickly or stay to strip heavier fittings. Each box has its own reset.
	local yardStock = { "Rail spikes", "Coupler pins", "Brake shoes" }
	local yardKeys = {}
	local refineryStock = { "Pipe clamps", "Valve stems", "Pump housing" }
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
			local refinery = site == slots[5]
			local stock = if refinery then refineryStock[i] else yardStock[i]
			local amount = if refinery then 2 + i else 2
			local tag = Instance.new("BillboardGui")
			tag.Name = "Salvage receipt"
			tag.Size = UDim2.fromOffset(178, 26)
			tag.StudsOffsetWorldSpace = V(0, 2.4, 0)
			tag.MaxDistance = 24
			tag.Enabled = false
			local receipt = Instance.new("TextLabel")
			receipt.Size = UDim2.fromScale(1, 1)
			receipt.BackgroundColor3 = Color3.fromRGB(34, 31, 24)
			receipt.BackgroundTransparency = 0.25
			receipt.Font = Enum.Font.GothamMedium
			receipt.TextColor3 = Color3.fromRGB(255, 226, 166)
			receipt.TextSize = 14
			receipt.Parent = tag
			if tag.AddTag then
				tag:AddTag("SalvageReceipt")
			end
			local function collect(value, player)
				if salvageBonus then value += salvageBonus(player) end
				if roles then value += roles.takeBonus(player.UserId) end
				local paid = math.min(value, 999999 - state.scrap)
				receipt.Text = if paid > 0 then "Stripped  /  +" .. paid .. " crew scrap" else "Scrap storage full"
				grant(paid)
				if store and paid > 0 then store.find(player) end
			end
			local key = prompt(
				box,
				stock,
				"Salvage / " .. amount .. " scrap",
				salvageClaim(box, collect, amount, 30, function(empty)
					tag.Enabled = empty
					-- The client counts the restock down from this stamp.
					tag:SetAttribute("Restock", if empty then 30 else nil)
					if not refinery and guideOpening then
						guideOpening()
					end
				end)
			)
			tag.Parent = key.Parent
			if refinery then
				key.HoldDuration = 0.32 + 0.4 * (i - 1)
			else
				yardKeys[i] = key
			end
		end
	end
	local station = g.put(root, "Scrapper", -28, 81, 180, 1, "upright")
	if station.AddTag then
		local bank = game:GetService("ServerStorage"):FindFirstChild("WorkshopStock")
		if bank then
			bank.Parent = game:GetService("ReplicatedStorage")
			station.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			station:AddTag("WorkshopActor")
		end
	end
	local function buildSite(site, expected)
		if expected ~= revision then return "Plans changed. Select a site again." end
		if not Round.build(state, site) then return "Check available scrap and site." end
		rebuild()
		update()
		if state.barricades >= #gates then
			return "Three gates and the southeast fence holding. Save scrap for patches."
		end
		local upcoming = gates[Round.nextSite(state) or 0]
		return string.format("%s HUNG (%d/%d) · Next: %s (3 scrap)", string.upper(gates[site][4]), state.barricades, #gates,
			if upcoming then string.upper(upcoming[4]) else "NONE")
	end
	local held = setmetatable({}, { __mode = "k" })
	workshop = prompt(station, "Workshop", "Build fence", function(player)
		-- A partner may have moved the survey, built or restored during this hold.
		if held[player] ~= revision then
			return
		end
		held[player] = nil
		buildSite(selected, revision)
	end, 6)
	workshop.Name = "WorkshopFence"
	if founders then
		salvageBonus, charter = founders.install(root, Players, state, grant, workshop, buildSite, update)
	end
	workshop.PromptButtonHoldBegan:Connect(function(player)
		held[player] = revision
	end)
	picker = prompt(station, "Fence site", "Next site", function()
		selected = Round.nextSite(state, selected)
		revision += 1
		update()
	end, 6)
	picker.KeyboardKeyCode = Enum.KeyCode.V
	picker.GamepadKeyCode = Enum.KeyCode.ButtonR1
	picker.UIOffset = Vector2.new(0, 86)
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
	local squad = 1
	local function liveCount()
		local n = 0
		for _ in enemies do
			n += 1
		end
		return n
	end
	local function deploy()
		-- Queued attackers wait for a free rig so the field never holds more
		-- than Pacing.maxActive models, whatever the wave budget.
		while queue[1] and queue[1].at <= clock and liveCount() < Pacing.maxActive do
			local p = table.remove(queue, 1)
			p.base = p.hp
			p.hp = Pacing.toughness(p.hp, state.wave, squad)
			p.top = p.hp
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
	-- Dispatch, recovery and resolution travel on their own remotes. The
	-- checkpoint remote keeps its original protocol.
	local reports = Instance.new("RemoteEvent")
	reports.Name = "DepotWaveReport"
	reports.Parent = game:GetService("ReplicatedStorage")
	local recovery = Instance.new("RemoteEvent")
	recovery.Name = "DepotRecovery"
	recovery.Parent = game:GetService("ReplicatedStorage")
	local resolution = Instance.new("RemoteEvent")
	resolution.Name = "DepotResolution"
	resolution.Parent = game:GetService("ReplicatedStorage")
	local checkpointUI = Instance.new("RemoteEvent")
	checkpointUI.Name = "DepotCheckpoint"
	checkpointUI.Parent = game:GetService("ReplicatedStorage")
	local save = g.put(root, "Meter", -22, 90, 0, 1.5, "upright")
	local restore = g.put(root, "Meter", -16, 90, 0, 1.5, "upright")
	-- Studio sessions never read or write a player's live backup.
	local archive
	if game.GameId and game.GameId > 0 and not game:GetService("RunService"):IsStudio() then
		local ok, store = pcall(function()
			return game:GetService("DataStoreService"):GetDataStore("StrawnCampBackup_v1")
		end)
		if ok then
			archive = require(script.Parent.CampArchive)(store)
		end
	end
	local breach = Breach.new(os.clock)
	local joinCamp, saveWave, keepRetry, captureCamp, recoverCamp, campHost = require(script.Parent.CampCheckpoint)(
		Players,
		state,
		checkpointUI,
		prompt,
		save,
		restore,
		function()
			root:SetAttribute("WaveDamage", 0)
			root:SetAttribute("LastBreach", nil)
			root:SetAttribute("LastBreachDamage", nil)
			root:SetAttribute("Horn", "")
			if commerce then
				commerce.restored()
			end
			rebuild()
			update()
		end,
		commerce and commerce.codec,
		archive,
		function()
			if breach.pending() then
				return "Yard breached. Choose Retry or Rebuild first."
			end
			return nil
		end
	)
	local kills, runKills, stats, checkpointsUsed = {}, {}, {}, 0
	local function pactNames(order)
		local names = {}
		for i, faction in Pacts.list do
			if order and Pacts.has(order, i) then
				table.insert(names, faction.name)
			end
		end
		return names
	end
	-- Victory archive: only after wave fifty is cleared, host only, rate limited.
	local codeLimit = Resolution.limiter(os.clock, Resolution.codeCooldown)
	resolution.OnServerEvent:Connect(function(player, action)
		if
			action == "Code" and player == campHost() and Resolution.held(state.wave, state.remaining)
			and not breach.pending() and codeLimit(player)
		then
			checkpointUI:FireClient(player, "Victory code. Copy and keep it.", captureCamp())
		end
	end)
	local function publishHost()
		local host = campHost()
		root:SetAttribute("HostUserId", if host then host.UserId else nil)
	end
	local function callClan(hp)
		local clan, called = horde.call(queue, hp, clock)
		if clan then
			-- Both clans of the second call show on one banner.
			root:SetAttribute("Horn", table.concat(called, " + "))
			status()
		end
	end
	local function sendReport(cleared, lost)
		local snap = snapshot()
		local names = pactNames(snap.allies)
		local input = {
			scrap = state.scrap, caps = snap.caps, hull = state.hull, gates = state.barricades, wave = state.wave,
			remaining = 0, population = snap.population, workers = snap.workers, militia = snap.militia,
			drivers = snap.drivers, injured = snap.injured, allies = snap.allies, sold = snap.sold,
			freight = snap.freight, shift = snap.shift, nextCost = snap.kitCost, nextName = "Fleet kit",
		}
		local _, advice = NextStep.recommend(input)
		local report = WaveReport.build({
			wave = if cleared then state.wave else lost,
			cleared = cleared,
			hull = { before = stats.hull, after = if cleared then state.hull else 0 },
			scrap = { before = stats.scrap, after = state.scrap },
			caps = { before = stats.caps, after = snap.caps },
			gates = if cleared then state.barricades else 0,
			hands = { posts = (snap.workers or 0) + (snap.militia or 0) + (snap.drivers or 0), total = snap.population },
			charter = charter and charter.group(),
			pacts = names,
			kills = kills,
			threat = if cleared then Pacing.threat(state.wave) else nil,
			voice = Pacing.voice(if cleared then state.wave else lost, cleared),
			nextUpgrade = advice,
		})
		reports:FireAllClients(report)
		return report
	end
	local function victory()
		if commerce then
			commerce.won()
		end
		-- Founding doctrine: Settlers mend the yard, Pilgrims patch the crew.
		local mended, mend, patch = tracker.cleared(state.hull)
		if mend > 0 then
			state.hull = mended
		end
		if patch > 0 then
			for _, player in Players:GetPlayers() do
				local char = player.Character
				local h = char and char:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then
					h.Health = math.min(h.MaxHealth, h.Health + patch)
				end
			end
		end
		if state.wave == Pacing.scrapjaw then
			root:SetAttribute("ScrapjawDown", true)
			grant(Resolution.scrapjaw.scrap)
			if commerce then
				commerce.bonus(Resolution.scrapjaw.caps)
			end
		end
		saveWave()
		update()
		local report = sendReport(true)
		if Resolution.held(state.wave, state.remaining) and not root:GetAttribute("ResolutionSent") then
			root:SetAttribute("ResolutionSent", true)
			local snap = snapshot()
			local tally = Resolution.tally({
				wave = state.wave, checkpoints = checkpointsUsed, gates = state.barricades, workers = snap.workers,
				goods = snap.goods, charter = charter and charter.group(), pacts = pactNames(snap.allies),
			})
			resolution:FireAllClients({
				title = "STRAWN HELD  /  WAVE 50",
				summary = Resolution.summary(tally),
				standout = WaveReport.standout(runKills, "this server"),
				lines = Resolution.epilogue(charter and charter.group(), tally.pacts),
				prompt = "Line's secure, ledger's square. Pull the lever if your crew wants overtime.",
				buff = "Lone Star Watch: +15% freight and job pay, +1 gate armor",
				report = report,
			})
		end
	end
	local function defeated(bot)
		if not enemies[bot] then
			return
		end
		local role = enemies[bot].role
		-- Only a player's last-point hit counts. Watch and sentry kills have no finisher.
		local killer = enemies[bot].finisher
		if role == "Bullhorn" then
			callClan(0)
		end
		if killer and killer.Name then
			kills[killer.Name] = (kills[killer.Name] or 0) + 1
			runKills[killer.Name] = (runKills[killer.Name] or 0) + 1
		end
		local streak = tracker.kill()
		if streak > 0 then
			state.scrap = math.min(999999, state.scrap + streak)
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
	local paced = Pacing.wrap(Round)
	local resolveBreach
	local function wave()
		if running or breach.pending() then
			return
		end
		local party = math.min(4, #Players:GetPlayers())
		local before = captureCamp()
		local lost = state.wave + 1
		if not paced.begin(state, party) then
			return
		end
		squad = party
		table.clear(kills)
		local snap = snapshot()
		stats.hull, stats.scrap, stats.caps = state.hull, state.scrap, snap.caps or 0
		tracker.waveStart()
		root:SetAttribute("ScrapjawDown", nil)
		local damage = 0
		local warning = (if commerce then commerce.start() else 0) + tracker.warning()
		root:SetAttribute("WaveDamage", 0)
		root:SetAttribute("LastBreach", nil)
		root:SetAttribute("LastBreachDamage", nil)
		root:SetAttribute("Horn", "")
		running = true
		defense.Enabled = false
		clock = 0
		queue = horde.plan(approach, state.wave, party, state.remaining, warning)
		horde.rematch(queue, state.wave)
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
					-- Reserve calls track the share of health left, not raw hits.
					callClan(p.hp / p.top * p.base)
				end
				if now < p.stun then
					pulse.cancelBurst(p, now)
					continue
				end
				if pulse.attack(bot, p, players, now) then
					continue
				end
				p.distance -= dt * p.speed * (if now < (p.slow or 0) then 1 - Abilities.brace.slow else 1)
				local x, z = approach.point(p.lane, p.distance, p.offset)
				if p.distance < approach.breach then
					enemies[bot] = nil
					bot:Destroy()
					local base = Round.protection(state, p.lane.name)
					local extra = tracker.protection(base) - base + (if loneStar then Resolution.buff.armor else 0)
					local hit = tracker.breach(Round.damage(state, p.role, p.lane.name, extra))
					local protected = 0
					if commerce then
						hit, protected = commerce.breach(hit, p.lane.name)
					end
					root:SetAttribute("LastReserveSave", protected)
					root:SetAttribute("LastBreach", p.lane.name)
					root:SetAttribute("LastBreachDamage", hit)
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
		if state.wave == 0 then
			keepRetry(before)
			root:SetAttribute("Horn", "")
			rebuild()
			-- Hold the camp for the host's choice instead of silently restarting.
			breach.open(lost, true)
			root:SetAttribute("RecoveryPending", true)
			root:SetAttribute("RecoveryWave", lost)
			update()
			sendReport(false, lost)
			task.spawn(function()
				while breach.pending() do
					task.wait(1)
					local auto = breach.tick()
					if auto then
						resolveBreach(auto)
					end
				end
			end)
		end
		defense.Enabled = not breach.pending()
	end
	-- Use the tracked hold so a full release can start the siege even if
	-- Triggered never arrives. Both events consume the same attempt.
	defense = prompt(console, "Defense", "Start wave", wave, 6, 0.32)
	-- Only the host picks. An absent host's seat falls to a 20 second timer.
	resolveBreach = function(choice)
		root:SetAttribute("RecoveryPending", nil)
		local label = "Rebuild"
		if choice == "retry" and recoverCamp(Breach.lift) then
			checkpointsUsed += 1
			label = "Retry"
			regroup.open()
			root:SetAttribute("RegroupUntil", workspace:GetServerTimeNow() + Breach.regroupSeconds)
		end
		recovery:FireAllClients(label)
		defense.Enabled = not running
		update()
	end
	local regroup = Breach.ledger()
	recovery.OnServerEvent:Connect(function(player, action)
		if player.Parent ~= Players then
			return
		end
		if action == "Retry" or action == "Rebuild" then
			local choice = breach.choose(string.lower(action), player == campHost())
			if choice then
				resolveBreach(choice)
			end
		elseif action == "Regroup" then
			local char = player.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			local home = root:FindFirstChildOfClass("SpawnLocation")
			if
				not h or h.Health <= 0 or not home
				or (root:GetAttribute("RegroupUntil") or 0) < workspace:GetServerTimeNow()
			then
				return
			end
			local pos = char:GetPivot().Position
			if Breach.canRegroup((pos * V(1, 0, 1)).Magnitude, h.Sit or h.SeatPart ~= nil) and regroup.claim(player) then
				char:PivotTo(CFrame.new(home.Position + V(0, 4, 0)))
			end
		end
	end)
	-- CampCheckpoint connected first, so the crew order is already updated.
	Players.PlayerRemoving:Connect(function(player)
		local leaving = root:GetAttribute("HostUserId") == player.UserId
		publishHost()
		if leaving and breach.pending() then
			breach.hostLeft()
		end
	end)
	if commerce then
		commerce.trackPump(defense, function(party, warning)
			return horde.briefing(approach, paced, state, party, warning + tracker.warning())
		end, console)
	end

	-- One shared marker follows the crew's actual supplies. Start at the
	-- closest crate, skip stripped stock and leave the pump usable throughout.
	local marker = Instance.new("BillboardGui")
	marker.Name = "First defense"
	marker.Size = UDim2.fromOffset(194, 26)
	marker.StudsOffsetWorldSpace = V(0, 4.5, 0)
	marker.MaxDistance = 95
	marker.AlwaysOnTop = true
	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.fromScale(1, 1)
	hint.BackgroundColor3 = Color3.fromRGB(34, 31, 24)
	hint.BackgroundTransparency = 0.14
	hint.Font = Enum.Font.GothamMedium
	hint.TextColor3 = Color3.fromRGB(255, 226, 166)
	hint.TextSize = 14
	hint.Parent = marker
	local function availableCrate()
		for _, i in { 3, 1, 2 } do
			if yardKeys[i].Enabled then
				return yardKeys[i]
			end
		end
		return nil
	end
	if charter then
		roles = Abilities.install(root, Players, {
			state = state,
			enemies = enemies,
			trade = charter.trade,
			depot = station:GetPivot().Position,
			update = update,
			store = store,
			target = function()
				-- Flare the front boss mid-siege, otherwise the nearest ready crate.
				local best, top = nil, 0
				for bot, p in enemies do
					local part = bot:FindFirstChild("UpperTorso")
					if part and p.hp > top then
						best, top = part.Position, p.hp
					end
				end
				if best then
					return best
				end
				local crate = availableCrate()
				return if crate then crate.Parent.Position else nil
			end,
		})
	end
	local workshopScrap = false
	guideOpening = function()
		local desk, shortage
		if commerce then
			desk, shortage = commerce.tradeGuide()
		else
			shortage = state.wave <= 2 and state.scrap < 2
		end
		-- Two crates pay for a fence but leave only one scrap. Point to
		-- the spare before the pump and after a siege with no kill rewards.
		local crate = if state.remaining == 0 then availableCrate() else nil
		local target
		workshopScrap = crate ~= nil and shortage == true and (state.wave > 0 or state.barricades > 0)
		if workshopScrap then
			target = crate
			hint.Text = "Scrap for first shift"
		elseif state.wave > 0 or state.remaining > 0 then
			target = desk
			hint.Text = "First shipment  /  Desk"
		elseif state.barricades > 0 then
			target = defense
			hint.Text = "Pump  /  Start wave 1"
		elseif state.scrap >= 3 then
			target = workshop
			hint.Text = "Build defense  /  3 scrap"
		else
			target = crate
			hint.Text = if state.scrap < 2 then "Salvage two crates" else "Salvage one more crate"
		end
		if target then
			marker.Parent = target.Parent
		end
		marker.Enabled = target ~= nil
		root:SetAttribute("OpeningScrap", workshopScrap)
	end

	update()
	return function(player)
		joinCamp(player)
		publishHost()
		pulse.equip(player, enemies, defeated, commerce and commerce.boost, store)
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
			-- Caps and hands only appear once the ledger is running.
			local caps = root:GetAttribute("Caps")
			local purse = if caps
				then string.format("  /  CAPS %d  /  HANDS %d/%d", caps, root:GetAttribute("Hands") or 0, root:GetAttribute("Settlers") or 0)
				else ""
			if state.wave == 0 and state.remaining == 0 then
				local nextStep = if workshopScrap then "Salvage one crate for the first shift"
					elseif state.barricades > 0 then "Start wave 1 at the pump"
					elseif state.scrap >= 3 then "Build defenses at the workshop"
					else "Find scrap in the west yard crates"
				label.Text = string.format("SCRAP %d  /  FENCES %d/4  /  CAMP %d%%%s  /  %s",
					state.scrap, state.barricades, state.hull, purse, nextStep)
				return
			end
			label.Text = string.format(
				"SCRAP %d    /    FENCES %d/4    /    CAMP %d%%%s    /    %s    /    MUTANTS %d",
				state.scrap,
				state.barricades,
				state.hull,
				purse,
				if state.wave > Resolution.final and root:GetAttribute("EndlessWatch")
					then Resolution.banner(state.wave) else "WAVE " .. state.wave,
				state.remaining
			)
		end
		refresh()
		local link = root.AttributeChanged:Connect(refresh)
		gui.Destroying:Once(function()
			link:Disconnect()
		end)
		gui.Parent = playerGui
	end, function(box, location, action, onCycle, id, alternative)
		local mine = not location or location == "Copper Breaks" or location == "Rust-Maw Mill"
		local keys = if id and alternative and commerce and commerce.recoverFind then {} else nil
		local indoor = box:GetAttribute("Indoor")
		local function collect(amount, player, key)
			if indoor then
				local char = player.Character
				local head = char and char:FindFirstChild("Head")
				if not head then return false end
				local delta = key.Parent.Position - head.Position
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { char, box }
				if delta.Magnitude > 7 or workspace:Raycast(head.Position, delta, params) then
					return false
				end
			end
			if keys then
				return commerce.recoverFind(player, id, key == keys[1])
			end
			if mine and commerce then
				commerce.mine()
			end
			grant(amount + (if roles then roles.takeBonus(player.UserId) else 0))
			if store then store.find(player) end
		end
		local claim = salvageClaim(box, collect, 4, 90, onCycle, keys)
		local primary = prompt(
			box,
			location or "Copper Breaks",
			if mine and commerce then "Recover ore / 4 scrap" else action or "Recover ore / 4 scrap",
			claim
		)
		if indoor then
			primary.RequiresLineOfSight = false
			primary.MaxActivationDistance = 6
		end
		if keys then
			keys[1] = primary
			local other = prompt(box, location, alternative, claim)
			keys[2] = other
			other.KeyboardKeyCode = Enum.KeyCode.F
			other.GamepadKeyCode = Enum.KeyCode.ButtonB
			other.UIOffset = Vector2.new(0, -86)
			if commerce.bindFind then
				commerce.bindFind(id, primary, other)
			end
		end
	end, function(zone, site, survey)
		local pay = reward(site.key)
		-- Raiders and the Lone Star Watch raise the clear, never the save.
		local function quote(amount)
			local total = tracker.job(amount)
			if loneStar then
				total += math.floor(amount * Resolution.buff.payout + 0.5)
			end
			return total
		end
		require(script.Parent.FieldJobs)(zone, site, prompt, function(amount)
			pay(quote(amount))
		end, survey, commerce, quote)
	end, function(stove)
		local function heal(amount, player)
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 or hum.Health >= hum.MaxHealth then
				return false
			end
			hum.Health = math.min(hum.MaxHealth, hum.Health + amount)
			return true
		end
		if stove.Name == "Stimpak" then
			local claim = salvageClaim(stove, heal, 35, 180, function(empty)
				for _, piece in stove:GetChildren() do
					if piece:IsA("BasePart") then
						piece.Transparency = if empty then 1 else piece:GetAttribute("RestTransparency")
					end
				end
			end)
			local use = prompt(stove, "Stimpak", "Use / +35 HP", claim, 7, 0.55)
			use.RequiresLineOfSight = true
			return
		end
		local key = prompt(stove, "Road kitchen", "Share a meal / +20 HP", salvageClaim(stove, heal, 20, 120, function(empty)
			local light = stove:FindFirstChild("Embers", true)
			if light then
				light.Enabled = not empty
			end
		end), 8, 1)
		key.RequiresLineOfSight = true
	end, function(counter)
		commerce.barter(counter)
	end
end
