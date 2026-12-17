-- One server ledger, shared by every crew member. The client can request
-- an action but never supplies prices, positions, vote totals or rewards.
local parent = script.Parent
local Players = game:GetService("Players")
local Pacts = require(parent.Pacts)
local E = require(parent.Enterprise)(Pacts)
local Freight = require(parent.TruckFreight)
local Workforce = require(parent.Workforce)
local sites = require(parent.BuildSites)
local Round = require(parent.Round)
local Route = require(game:GetService("StarterPlayer").StarterPlayerScripts.Cab.Route)

return function(root, g, slots, state, prompt, update, roads)
	local town = E.new()
	local event = Instance.new("RemoteEvent")
	event.Name = "CampLedger"
	local atReliefPost = require(parent.DistrictRelief)(root, prompt, event, Pacts.list)
	local actions = { Sorting = "Sort scrap", Processing = "Run press", Packing = "Pack goods" }
	local stations = {}
	local team, resetTransfers, snapshotRoster, publishRoster = Workforce(root, g, sites, E.layout, function(model, stage)
		stations[stage] = { model = model, point = model:GetPivot().Position }
	end)
	local api = { codec = E.codec(town, Round, snapshotRoster) }
	local display, detour = Freight.install(root, slots, g, prompt)
	local desk = g.put(root, "Meter", -41, 74, 0, 1.6, "upright")
	local deskPoint = desk:GetPivot().Position
	-- Counter outside the east maintenance pillar, clear of the lift lanes.
	local garage = g.put(root, "Bench", -203, -55, 180, 0.87, "solid")
	local garagePoint = garage:GetPivot().Position
	local garagePrompt
	local distances, paths = {}, {}
	local data = { districts = slots, roads = roads }
	local function set(k, v)
		if event:GetAttribute(k) ~= v then
			event:SetAttribute(k, v)
		end
	end
	local function surveyPlot(i)
		local basis, size = sites.sample(g, i)
		set("plot" .. i, basis)
		set("size" .. i, size)
		return basis, size
	end
	for i = 1, 13 do
		surveyPlot(i)
	end
	local function ready(i)
		local basis, size = surveyPlot(i)
		if not basis then
			return false, "Unsupported site " .. i
		end
		if not sites.clear(basis, size, i) then
			return false, "Clear site " .. i .. " and its entrance"
		end
		return true
	end
	function api.codec.canRestore(saved)
		-- A checkpoint must not enclose a player or a parked truck.
		local added = bit32.band(E.layout(saved.town), bit32.bnot(E.layout(town)))
		for i = 1, 13 do
			if bit32.btest(added, 2 ^ (i - 1)) then
				local ok, why = ready(i)
				if not ok then
					return false, why
				end
			end
		end
		return true
	end
	for i = 1, 4 do
		local x, z, r = Freight.zone(slots, i)
		local path, length = Route.itinerary(data, { x = x, z = z, kind = "wilderness", hub = i })
		assert(path and length > 0, "Missing freight road " .. i)
		paths[i], distances[i] = path, length
		set("place" .. i, string.format("E %d  N %d   /   %d studs", x, -z, r))
		set("buyer" .. i, Vector3.new(x, 0, z))
		set("radius" .. i, r)
	end
	-- Derive both rendezvous from the original manifest. Advancing ETA
	-- consumes a pass, so restoring the camp cannot pay it a second time.
	local function pointAt(eta)
		local path = paths[town.freight]
		local progress = 1 - math.abs(1 - 2 * eta / town.trip)
		local at = progress * distances[town.freight]
		for i = 2, #path do
			local a, b = path[i - 1], path[i]
			if b.at >= at and b.at > a.at then
				local t = (at - a.at) / (b.at - a.at)
				return Vector3.new(a.x + (b.x - a.x) * t, 0, a.z + (b.z - a.z) * t)
			end
		end
	end
	local function nextPass()
		if town.eta <= 0 or town.trip < 12 then
			return nil
		end
		-- A stock pickup starts behind a same-speed caravan. Meet it
		-- coming home at roughly 75% and 33% of the road from camp.
		local far = math.floor(town.trip * 3 / 8)
		local near = math.floor(town.trip / 6)
		if town.eta > far then
			return far, 1
		elseif town.eta > near then
			return near, 2
		end
		return nil
	end
	-- The contract stays with the vehicle, not the driver. Send the physical
	-- location even when the owner left or the pickup streamed off a client.
	local manifestRevision, lastTruck, lastBuyer = 0, nil, nil
	local function trackPickup()
		local point, driver, remaining, recallState
		if town.truck > 0 then
			point, driver, remaining, recallState = Freight.locate(root, slots, town.truck)
		end
		set("loadedPoint", point)
		set("loadedDriver", driver)
		set("recallSeconds", remaining)
		set("recallState", recallState)
	end
	-- Protect the full manifest payment before paying either optional escort.
	local function escortReward()
		return math.clamp(999999 - town.caps - town.payout, 0, 2)
	end
	local function position()
		if lastTruck ~= town.truck or lastBuyer ~= town.freight then
			lastTruck, lastBuyer = town.truck, town.freight
			manifestRevision += 1
			trackPickup()
			set("manifestRevision", manifestRevision)
		end
		local pass, leg = nextPass()
		set("escortLeg", leg)
		set("caravan", if town.eta > 0 then pointAt(town.eta) else nil)
		set("escortReward", if pass then escortReward() else nil)
		set("escortPoint", if pass then pointAt(pass) else nil)
		set("escortSeconds", if pass then town.eta - pass else nil)
	end
	local function payEscort()
		local paid = escortReward()
		local point = pointAt(town.eta)
		if paid == 0 or not point then
			return
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local human = character and character.Parent and character:FindFirstChildOfClass("Humanoid")
			if human and human.Health > 0 then
				local p = character:GetPivot().Position
				if (p.X - point.X) ^ 2 + (p.Z - point.Z) ^ 2 <= 100 ^ 2 then
					town.caps += paid
					event:FireAllClients(if paid == 1 then "Caravan escort / +1 Cap" else "Caravan escort / +2 Caps")
					return
				end
			end
		end
	end
	local pump, scout, watchPoint
	local partySize = 1
	local proposer
	local choice, expires, voters = 0, 0, {}
	local last = {}
	local known, bindings = {}, {}
	local returningToPost = false
	local transferFrom
	local patient, visitingBuyer, orderPrompt, orderLabel
	local request
	local closed = false
	local locker, deposit, withdraw
	local function atLocker(char)
		return locker and locker.Parent and (char:GetPivot().Position - locker:GetPivot().Position).Magnitude <= 9
	end
	local function lockerAction(crate, action)
		return function(player)
			if locker == crate and player.Character and atLocker(player.Character) then
				request(player, action)
			end
		end
	end
	local function lockerLabel(key, verb, storing)
		local amount = E.transferAmount(town, state, storing)
		local text = verb .. " " .. amount .. " scrap"
		if key.ActionText ~= text then
			key.ActionText = text
			key.Enabled = amount > 0
		end
	end
	local function syncLocker(crate)
		if locker ~= crate then
			locker, deposit, withdraw = crate, nil, nil
			if crate then
				deposit = prompt(crate, "Reserve locker", "Deposit", lockerAction(crate, "deposit"), 7)
				deposit.KeyboardKeyCode = Enum.KeyCode.U
				deposit.GamepadKeyCode = Enum.KeyCode.ButtonL3
				deposit.UIOffset = Vector2.new(0, -78)
				withdraw = prompt(crate, "Reserve locker", "Withdraw", lockerAction(crate, "withdraw"), 7)
				withdraw.KeyboardKeyCode = Enum.KeyCode.Y
				withdraw.GamepadKeyCode = Enum.KeyCode.DPadDown
				withdraw.UIOffset = Vector2.new(0, 78)
			end
		end
		if crate then
			lockerLabel(deposit, "Deposit", true)
			lockerLabel(withdraw, "Withdraw", false)
		end
	end
	local cargoNames = { "Goods", "Water", "Ore" }
	local stalls = Freight.stalls(root, slots, g, prompt, function(player, hub)
		-- The world prompt checks distance, health and dismount. Share the
		-- desk throttle so two inputs from one player cannot buy twice.
		local now = os.clock()
		if player.Parent ~= Players or now - (last[player] or -math.huge) < 0.16 then
			return
		end
		last[player] = now
		local ok, message = E.buyLocal(town, hub)
		if ok then
			update()
			event:FireAllClients(message)
		else
			event:FireClient(player, message)
		end
	end)
	local notices = {}
	local function refreshStalls()
		for hub, base in E.offers do
			local offer = E.counterOffer(town, hub)
			set("goodsPrice" .. hub, offer.price)
			set("goodsDiscount" .. hub, base.price - offer.price)
			set("goodsSponsor" .. hub, offer.sponsor)
			set("soleSponsor" .. hub, offer.soleSponsor)
			local active = E.unlocked(town, hub)
			local point = stalls(hub, if active then offer else nil, if active then E.stock(town, hub) else 0, notices[hub])
			set("counter" .. hub, point)
		end
	end
	for hub, offer in E.offers do
		set("goodsLabel" .. hub, offer.label)
	end
	local jobIds = { exchange = 8 }
	for i, faction in Pacts.list do
		jobIds[faction.key] = i
		set("crewName" .. i, faction.stat .. "   " .. faction.name)
		set("trustMarket" .. i, E.trustMarket(i))
	end
	local function clearBallot()
		proposer = nil
		choice, expires, voters = 0, 0, {}
	end
	local function day()
		return E.day(state)
	end
	-- District decisions have independent timers, including when the crew
	-- is also voting on an alliance. Only the winning plans enter a save.
	local decisions = {
		webbPlan = {
			id = 1,
			name = "Ground Crew",
			prefix = "webb",
			choose = E.allocateWebb,
			counter = "webbWaiting",
			results = {
				"Webb / Two survivors located / Check beds and water",
				"Webb / Fleet kits 14 caps / Swaps 3 caps",
			},
		},
		sinkholePlan = {
			id = 7,
			name = "Last Fare",
			prefix = "sinkhole",
			choose = E.allocateSinkhole,
			results = { "Water contract / +4 caps on new water loads", "Open cistern / +1 resident per win if housed and supplied" },
		},
		loopPlan = {
			id = 6,
			name = "Last Exit",
			prefix = "loop",
			choose = E.allocateLoop,
			results = { "Last Exit / Caravan speed +20%", "Last Exit / Fleet top speed +10%" },
		},
		perdidoPlan = {
			id = 5,
			name = "Governor",
			prefix = "perdido",
			choose = E.allocatePerdido,
			results = { "Perdido / Each shift costs 1 less scrap", "No. 6 reserve / Breach protection online" },
		},
		phantomPlan = {
			id = 2,
			name = "Dead Air",
			prefix = "phantom",
			choose = E.allocatePhantom,
			results = { "Phantom / Route safety +1", "Phantom / 8 seconds advance warning" },
		},
		dressings = {
			id = 3,
			name = "Mercy Run",
			prefix = "dressing",
			choose = E.allocateDressings,
			results = { "Strawn dressings / Recovery in 45s", "San Saba ward / One injured resident returns per win" },
		},
		wattzPlan = {
			id = 4,
			name = "Back Order",
			prefix = "wattz",
			choose = E.allocateWattz,
			counter = "wattzOrders",
			results = {
				"Wattz line repaired / New shifts shortened",
				"Wattz / Next 3 goods shipments earn 8 extra caps each",
			},
		},
	}
	for _, decision in decisions do
		decision.ballots = {}
		decision.deadline = 0
		decision.field = decision.prefix .. "Plan"
	end
	local function refreshDistrict(decision)
		local plan = town[decision.field]
		local remaining = if decision.counter then town[decision.counter] else nil
		if decision.apply and (decision.plan ~= plan or decision.remaining ~= remaining) then
			decision.plan, decision.remaining = plan, remaining
			decision.apply(plan, remaining)
		end
	end
	function api.bindDressings(apply)
		decisions.dressings.apply, decisions.dressings.plan = apply, nil
		refreshDistrict(decisions.dressings)
	end
	function api.bindSinkhole(apply)
		decisions.sinkholePlan.apply, decisions.sinkholePlan.plan = apply, nil
		refreshDistrict(decisions.sinkholePlan)
	end
	function api.bindLoop(apply)
		decisions.loopPlan.apply, decisions.loopPlan.plan = apply, nil
		refreshDistrict(decisions.loopPlan)
	end
	function api.bindPerdido(apply)
		decisions.perdidoPlan.apply, decisions.perdidoPlan.plan = apply, nil
		refreshDistrict(decisions.perdidoPlan)
	end
	function api.bindPhantom(apply)
		decisions.phantomPlan.apply, decisions.phantomPlan.plan = apply, nil
		refreshDistrict(decisions.phantomPlan)
	end
	function api.bindWebb(apply)
		decisions.webbPlan.apply, decisions.webbPlan.plan = apply, nil
		refreshDistrict(decisions.webbPlan)
	end
	function api.bindWattz(apply)
		decisions.wattzPlan.apply, decisions.wattzPlan.plan = apply, nil
		refreshDistrict(decisions.wattzPlan)
	end
	local function districtTally(decision, players, leaving, needed)
		local first, second = 0, 0
		if os.clock() >= decision.deadline or town[decision.field] ~= 0 then
			table.clear(decision.ballots)
		else
			for _, player in players do
				if player ~= leaving then
					local side = decision.ballots[player]
					if side == 1 then
						first += 1
					elseif side == 2 then
						second += 1
					end
				end
			end
		end
		local plan = if first > second then 1 elseif second > first then 2 else 0
		local votes = math.max(first, second)
		if votes >= needed and decision.choose(town, plan) then
			table.clear(decision.ballots)
			event:FireAllClients(decision.results[plan])
			plan, votes = 0, 0
			refreshDistrict(decision)
		end
		set(decision.prefix .. "Vote", plan)
		set(decision.prefix .. "Votes", votes)
	end
	local function tally(leaving)
		local n, count = 0, 0
		local players = Players:GetPlayers()
		for _, player in players do
			if player ~= leaving then
				n += 1
				if voters[player] then
					count += 1
				end
			end
		end
		local needed = math.floor(n / 2) + 1
		for _, decision in decisions do
			districtTally(decision, players, leaving, needed)
		end
		-- Keep a surviving majority. A minority needs a new sponsor if the proposer left.
		if
			choice ~= 0
			and (
				os.clock() >= expires
				or count == 0
				or day() < 3
				or (leaving == proposer and count < needed)
				or not Pacts.can(town.allies, choice)
			)
		then
			clearBallot()
			count = 0
		end
		if choice ~= 0 and count >= needed then
			town.allies = town.allies * 10 + choice
			event:FireAllClients(Pacts.list[choice].name .. " allied")
			clearBallot()
			count = 0
		end
		set("ballotSeconds", if choice == 0 then 0 else math.max(0, math.ceil(expires - os.clock())))
		set("ballot", choice)
		set("votes", count)
		set("needed", needed)
	end
	local lanes = { "West", "South", "East" }
	local lastWave, lastParty, lastFences, lastWatch, lastWarning, firstLane
	local function labelPump(away)
		if pump then
			pump.ObjectText = if away > 0 then "Defense  /  " .. away .. " away"
				elseif firstLane then "Defense  /  " .. firstLane .. " first"
				else "Defense"
		end
	end
	local function brief()
		if not scout then
			return
		end
		if state.remaining > 0 then
			if lastWave then
				lastWave, firstLane = nil, nil
				set("siegeBrief", nil)
				set("nextWave", nil)
				set("nextAttackers", nil)
				labelPump(event:GetAttribute("away") or 0)
			end
			return
		end
		local warning = if town.phantomPlan == 2 then 8 else 0
		local staffed = town.militia > 0 or warning > 0
		local layout = state.fenceMask or (2 ^ state.barricades - 1)
		if lastWave == state.wave and lastParty == partySize and lastFences == layout
			and lastWatch == staffed and lastWarning == warning then
			return
		end
		local report = scout(partySize, warning)
		-- A fallen yard starts no wave, so there is nothing to brief.
		if not report then
			lastWave = nil
			set("siegeBrief", nil)
			set("nextWave", nil)
			set("nextAttackers", nil)
			return
		end
		lastWave, lastParty, lastFences = state.wave, partySize, layout
		lastWatch, lastWarning = staffed, warning
		-- Keep watch orders in map order. Only the staffed report is chronological.
		local order = table.clone(lanes)
		firstLane = nil
		if staffed then
			table.sort(order, function(a, b)
				local left, right = report.lanes[a].eta, report.lanes[b].eta
				return if left == right then table.find(lanes, a) < table.find(lanes, b) else left < right
			end)
			if report.lanes[order[1]].eta < report.lanes[order[2]].eta then
				firstLane = order[1]
			end
		end
		local lines = {}
		for _, side in order do
			local lane = report.lanes[side]
			local intel = if staffed then string.format("  /  %s  /  %ds", lane.role, lane.eta) else ""
			table.insert(lines, string.format("%s ×%d%s  /  cover +%d", side, lane.count, intel, lane.bonus))
		end
		set("nextWave", report.wave)
		set("nextAttackers", report.total)
		set("siegeBrief", table.concat(lines, "\n"))
		labelPump(event:GetAttribute("away") or 0)
		pump.ActionText = string.format(
			if report.wave > 50 then "Start Endless Wave %d  /  %d incoming" else "Start wave %d  /  %d incoming",
			report.wave,
			report.total
		)
	end
	local function refreshPump()
		local away = 0
		local players = Players:GetPlayers()
		partySize = math.clamp(#players, 1, 4)
		brief()
		for _, p in players do
			local c = p.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 or (c:GetPivot().Position - deskPoint).Magnitude > 300 then
				away += 1
			end
		end
		set("away", away)
		labelPump(away)
	end
	local support, wounds, nextWatch = 0, 0, 0
	local charges, fueled = 0, false
	local function guards(division)
		return town.militia + town.turret * 2 + support * 2 + division.escort
	end
	-- One shared order for the next or current defense. Keep it out of saves.
	local watchLane, watchRevision = 0, 0
	local function orderWatch(index)
		watchLane = index
		watchRevision += 1
		set("watchLane", index)
		set("watchRevision", watchRevision)
	end
	orderWatch(0)
	local stops, savedHull, repaired, arrivals = 0, 0, 0, 0
	-- The next defense clears visible cues but keeps the chance to recover.
	-- Restoring any checkpoint starts a new sequence of reports.
	local awaitingRecovery = false
	-- Use the wave clock so a paused siege cannot complete work off-screen.
	local waveTime, patchUntil, patchHull = 0, nil, 0
	local function patchSeconds()
		return if patchUntil then math.max(0, math.ceil(patchUntil - waveTime)) else 0
	end
	local function record(side, field, amount)
		if side then
			local key = side .. field
			set(key, (event:GetAttribute(key) or 0) + amount)
		end
	end
	local function clearWatchCues()
		for _, side in lanes do
			set(side .. "WatchAt", nil)
		end
	end
	local function resetReport()
		clearWatchCues()
		for _, side in lanes do
			set(side .. "Damage", 0)
			set(side .. "Stops", 0)
		end
		set("districtOutcome", nil)
		set("watchLossAt", nil)
		waveTime, patchUntil, patchHull = 0, nil, 0
		support, wounds, nextWatch = 0, 0, 0
		charges, fueled = 0, false
		stops, savedHull, repaired, arrivals = 0, 0, 0, 0
	end
	set("ammoPerGood", E.ammoPerGood)
	-- Pending repeats are session-only. Only the paid shift belongs in a save.
	local pending, handLimit = 0, 0
	local fleet, circuit = -1, false
	local lastLayout
	local freightRevision, lastFreight = 0, nil
	local lastPricing, lastJobs, lastCleared, lastDay, lastAllies, lastRapport, lastSold
	local hazardHub, clearedHub, visitor = 0, 0, nil
	local function repair(hub, when)
		if when ~= day() or E.terms(town, hub, when).delay == 0 then
			return
		end
		-- A crew on site can mark a safe lane until the next weather change.
		-- Do not rewrite a manifest that has already left camp.
		town.detourDay = when
		event:FireAllClients("Freight lane open / New caravans save 20s today")
		lastPricing = nil
		api.sync()
	end
	local function refreshMarker(today)
		if detour then
			local x, z, step = detour(hazardHub, today, repair, clearedHub, refreshMarker)
			if step == 2 and event:GetAttribute("stormStep") ~= 2 then
				event:FireAllClients("Bypass marked / Repair the signal on the shoulder")
			end
			set("stormStep", step)
			set("stormMarker", if x and z then Vector3.new(x, hazardHub, z) else nil)
		end
	end
	local finds = {}
	local function refreshFind(id)
		local quote, alternate = E.findQuote(town, state, id)
		set("find_" .. id, quote)
		local pair = finds[id]
		if not pair then
			return
		end
		if not pair.primary.Parent or not pair.other.Parent then
			finds[id] = nil
			return
		end
		local title = if state.scrap > 999995 then "Need room for 4 scrap" else pair.title
		if pair.primary.ActionText ~= title then
			pair.primary.ActionText = title
		end
		if pair.other.ActionText ~= alternate then
			pair.other.ActionText = alternate
		end
	end
	function api.bindFind(id, primary, other)
		finds[id] = { primary = primary, other = other, title = primary.ActionText }
		refreshFind(id)
	end
	local crewRevision = 0
	local refreshCrew = true
	local function crewChanged()
		return refreshCrew or event:GetAttribute("population") ~= town.population
			or event:GetAttribute("injured") ~= town.injured
			or event:GetAttribute("workers") ~= town.workers
			or event:GetAttribute("militia") ~= town.militia
			or event:GetAttribute("drivers") ~= town.drivers
			or ((event:GetAttribute("eta") or 0) > 0) ~= (town.eta > 0)
	end
	local lastGroup, charterGroup
	-- The founding group, for pact cards. Set by the loop before each sync.
	function api.charter(group)
		charterGroup = group
	end
	function api.sync()
		local newCrew = crewChanged()
		local bonus = Pacts.effects(town.allies)
		town.robots = bonus.robots
		for name, value in town do
			if name ~= "roster" then
				set(name, value)
			end
		end
		local pricingChanged = lastAllies ~= town.allies or lastRapport ~= town.rapport
		local group = charterGroup
		if lastAllies ~= town.allies or lastGroup ~= group then
			lastAllies, lastGroup = town.allies, group
			for i in Pacts.list do
				-- Confirmation card: GAIN, COMBO and COST for the next signature.
				set("pactCard" .. i, Pacts.cardText(town.allies, i, group))
				if i == 1 then
					-- Signed pacts and rivals now closed, for the map header badges.
					local signed, shut = {}, {}
					for j, faction in Pacts.list do
						if Pacts.has(town.allies, j) then
							table.insert(signed, faction.name)
						elseif Pacts.standing(town.allies, faction.key) == "rival" then
							table.insert(shut, faction.name)
						end
					end
					set("pactBadges", table.concat(signed, " · "))
					set("pactLocked", table.concat(shut, " · "))
				end
				local blocker, note = Pacts.preview(town.allies, i)
				set("feud" .. i, Pacts.standing(town.allies, Pacts.list[i].key) == "rival")
				set("pactBlock" .. i, blocker)
				set("pactNote" .. i, note)
				local order = if blocker then town.allies else town.allies * 10 + i
				set("pactPairs" .. i, Pacts.pairs(order, i))
			end
		end
		if lastJobs ~= town.activeJobs then
			lastJobs = town.activeJobs
			for i, faction in Pacts.list do
				-- No. 6 has its own dedicated objective and return pin.
				if faction.key ~= "perdido" then
					set("Resume_" .. faction.key, if E.jobStage(town, i) == 2 then true else nil)
				end
			end
		end
		local stockChanged = pricingChanged or lastSold ~= town.sold or lastCleared ~= town.cleared
		if stockChanged then
			lastSold = town.sold
			set("medStock", E.stock(town, 5))
			set("watchStock", E.stock(town, 6))
			for hub in E.offers do
				set("goodsLeft" .. hub, E.stock(town, hub))
			end
		end
		local layout = E.layout(town)
		if layout ~= lastLayout then
			lastLayout = layout
			set("locker", E.locker(town))
			for i = 1, 13 do
				set("occupied" .. i, bit32.btest(layout, 2 ^ (i - 1)))
			end
		end
		set("scrap", state.scrap)
		for _, id in E.findIds do
			refreshFind(id)
		end
		set("outputBonus", math.round(100 * bonus.production) - 100)
		set("speedBonus", math.round(100 * bonus.speed) - 100)
		set("saleBonus", math.round(100 * bonus.price) - 100)
		set("escort", bonus.escort)
		set("alliedArrivals", bonus.arrivals)
		set("armorBonus", math.round(100 * bonus.defense) - 100)
		set("kitCost", E.kitCost(town))
		refreshDistrict(decisions.webbPlan)
		set("shiftTime", E.shiftSeconds(town, bonus))
		refreshDistrict(decisions.wattzPlan)
		local cost, batch, blocker = E.previewShift(town, state, bonus)
		local stage, needed, paused, short = E.line(town, bonus)
		set("shiftShort", short)
		set("shiftStage", stage)
		local assist = if not paused and stage then stations[stage] else nil
		for name, station in stations do
			if station.key then
				local cover = stage == name and short > 0
				station.key.ActionText = if cover then "Cover shift" else actions[name]
				station.key.Enabled = cover or station == assist
			end
		end
		set("shiftAssist", if assist then stage else nil)
		set("shiftAssistPoint", if assist then assist.point else nil)
		set("shiftHands", needed)
		set("shiftPause", paused)
		set("shiftQueued", pending)
		set("shiftLimit", if pending > 0 then E.shiftCost(town, handLimit) else 0)
		set("shiftCost", cost)
		set("shiftYield", batch)
		set("shiftBlock", blocker)
		local _, reducedYield = E.previewShift(town, state, bonus, math.max(0, town.workers - 1))
		set("releaseYield", reducedYield)
		set("dispatchBonus", math.round(100 * E.dispatchBonus(town)))
		set("guardRepair", E.guardRepair)
		if town.workers < 4 then
			local _, moreYield, hold = E.previewShift(town, state, bonus, town.workers + 1)
			set("hireYield", if hold then nil else moreYield)
		else
			set("hireYield", nil)
		end
		if state.remaining == 0 and (event:GetAttribute("active") or 0) > 0 then
			clearWatchCues()
			orderWatch(0)
		end
		set("active", state.remaining)
		brief()
		set("hull", state.hull)
		if lastRapport ~= town.rapport or lastCleared ~= town.cleared then
			lastRapport = town.rapport
			lastPricing = nil
			for i in Pacts.list do
				set("trust" .. i, E.trust(town, i))
			end
		end
		local today = day()
		-- A second sponsor may keep the discount even if the first becomes
		-- a rival. Compare the actual terms once per change, never per frame.
		if pricingChanged or lastCleared ~= town.cleared or lastDay ~= today then
			for i in Pacts.list do
				set("reliefImpact" .. i, E.reliefImpact(town, i, today))
				local impact = E.pactImpact(town, i, today)
				if choice == i and impact ~= event:GetAttribute("pactImpact" .. i) then
					clearBallot()
					set("ballot", 0)
					set("ballotSeconds", 0)
					set("votes", 0)
					event:FireAllClients("Pact terms changed / Review benefits and propose again")
				end
				set("pactImpact" .. i, impact)
			end
		end
		set("day", today)
		set("buyout", bonus.buyout)
		set("overdrive", bonus.overdrive)
		-- Stock, ETA and injuries update every second. Reprice only when a
		-- buyer, route, contract, engine or crew assignment changes.
		local key = town.sinkholePlan * 10000000000
			+ town.loopPlan * 1000000000
			+ town.phantomPlan * 100000000
			+ town.wattzOrders * 10000000
			+ town.allies * 1000
			+ town.drivers * 100
			+ town.militia * 10
			+ town.engine
		local reprice = lastPricing ~= key or lastCleared ~= town.cleared or lastDay ~= today
		if reprice then
			lastPricing, lastCleared, lastDay = key, town.cleared, today
			set("jackpotHub", E.jackpotHub(town, today, bonus))
			set("nextJackpotHub", E.jackpotHub(town, today + 1, bonus))
			local dustHub, order = 0, E.order(town, today)
			-- A planning hint only. Booking always checks today's terms.
			local tomorrow = E.order(town, today + 1)
			set("nextVisitor", tomorrow and tomorrow.crew)
			set("nextOrderHub", tomorrow and tomorrow.hub)
			set("nextOrderCargo", tomorrow and tomorrow.cargo)
			set("nextOrderPremium", tomorrow and tomorrow.premium)
			for i = 1, 4 do
				local terms = E.terms(town, i, today, bonus, order or false)
				if terms.dust then
					dustHub = i
				end
				set("delay" .. i, terms.delay)
				set("safety" .. i, terms.safety)
				set("jackpot" .. i, terms.jackpot)
				local premiums = {}
				if terms.jackpot then
					table.insert(premiums, "+50%")
				end
				if terms.order then
					table.insert(premiums, cargoNames[terms.order.cargo] .. " +" .. terms.order.premium)
				end
				local notice = if #premiums > 0 then "New loads / " .. table.concat(premiums, " / ") else nil
				if terms.order then
					notice ..= "\nBuyer / " .. Pacts.list[terms.order.crew].name
				end
				notices[i] = notice
				for cargo = 1, 3 do
					local tag = cargo .. "_" .. i
					local price, seconds = E.quote(town, distances[i], false, cargo, terms)
					set("auto" .. tag, price)
					set("manual" .. tag, E.quote(town, distances[i], true, cargo, terms))
					if cargo == 1 then
						set("duration" .. i, seconds)
					end
				end
			end
			visitor = if order then order.crew else nil
			orderLabel = if order then string.format("View %s / +%d caps", cargoNames[order.cargo], order.premium) else nil
			set("visitor", visitor)
			set("orderHub", if order then order.hub else nil)
			set("orderCargo", if order then order.cargo else nil)
			set("orderPremium", if order then order.premium else nil)
			clearedHub = if town.detourDay == today then 1 + (today - 2) % 4 else 0
			set("dustHub", dustHub)
			hazardHub = if dustHub > 0 and E.terms(town, dustHub, today, bonus).delay > 0 then dustHub else 0
			refreshMarker(today)
		end
		if stockChanged or reprice then
			refreshStalls()
		end
		-- An old click must not book fresh cargo after a return, cancellation
		-- or restore, even when the new contract would pay the same amount.
		if reprice or lastFreight ~= town.freight then
			lastFreight = town.freight
			freightRevision += 1
			set("freightRevision", freightRevision)
		end
		local mask = 0
		for i = 1, 4 do
			if E.unlocked(town, i) then
				mask += 2 ^ (i - 1)
			end
		end
		set("market", mask)
		if state.remaining == 0 then
			support, charges, fueled = 0, 0, false
		end
		set("charges", charges)
		set("fueled", fueled)
		set("onWatch", support)
		set("stops", stops)
		set("savedHull", savedHull)
		set("repair", repaired)
		set("arrivals", arrivals)
		local hands = E.patchCrew(town, state)
		if state.remaining <= 0 or state.hull > 50 or hands == 0 then
			patchUntil = nil
		end
		set("patchReady", if patchHull == 0 then 2 * hands else 0)
		set("patchHull", patchHull)
		set("patchSeconds", patchSeconds())
		local waiting, buyer, crate = team(
			town, support > 0, stage, paused, visitor, returningToPost, transferFrom, if patchUntil then hands else 0
		)
		returningToPost, transferFrom = false, nil
		if newCrew then
			refreshCrew = false
			if publishRoster then
				publishRoster(set)
			end
			crewRevision += 1
			set("crewRevision", crewRevision)
		end
		syncLocker(crate)
		if visitingBuyer ~= buyer then
			visitingBuyer, orderPrompt = buyer, nil
			if buyer and visitor then
				local sponsor = visitor
				orderPrompt = prompt(buyer, Pacts.list[sponsor].name, "View freight order", function(player)
					-- The world prompt checks proximity to the buyer. Keep the same
					-- desk boundary as a shipment request and never book on contact.
					local char = player.Character
					if
						visitingBuyer == buyer
						and visitor == sponsor
						and buyer.Parent
						and char
						and (char:GetPivot().Position - deskPoint).Magnitude <= 16
					then
						event:FireClient(player, "", true, 2, sponsor)
					end
				end, 5)
				orderPrompt.KeyboardKeyCode = Enum.KeyCode.J
				orderPrompt.GamepadKeyCode = Enum.KeyCode.DPadRight
				orderPrompt.UIOffset = Vector2.new(0, -68)
			end
		end
		if orderPrompt and orderLabel and orderPrompt.ActionText ~= orderLabel then
			orderPrompt.ActionText = orderLabel
		end
		if patient ~= waiting then
			patient = waiting
			if waiting then
				-- The prompt only opens Work. Spending still requires a desk request.
				local treatmentPrompt = prompt(waiting, "Recovery", "Treatment options", function(player)
					if patient == waiting and town.injured > 0 then
						event:FireClient(player, "", true, 1)
					end
				end, 5)
				treatmentPrompt.KeyboardKeyCode = Enum.KeyCode.H
				-- Leave ButtonX free where the recovery and ledger prompts overlap.
				treatmentPrompt.GamepadKeyCode = Enum.KeyCode.ButtonR3
				treatmentPrompt.UIOffset = Vector2.new(0, -68)
			end
		end
		display(town.truck, town.freight, E.units(town, town.truck ~= 0, town.cargo), town.cargo)
		if fleet ~= town.engine or circuit ~= (town.loopPlan == 2) then
			fleet, circuit = town.engine, town.loopPlan == 2
			if garagePrompt then
				local names = { "Engine", "Hauler", "Suspension" }
				garagePrompt.ObjectText = "Maintenance / " .. (names[fleet] or "Stock")
			end
			local kit = if fleet == 2 then "Hauler" elseif fleet == 3 then "Suspension" else fleet == 1
			for _, zoneName in { slots[1].key, slots[5].key, "County salvage" } do
				local zone = root:FindFirstChild(zoneName)
				if zone then
					if zoneName == "County salvage" then
						-- Keep later stream arrivals in step with the fleet already on the road.
						zone:SetAttribute("RaceCircuit", circuit)
						zone:SetAttribute("FleetUpgrade", kit)
					end
					for _, vehicle in zone:GetChildren() do
						if vehicle.Name == "Pickup" or vehicle.Name == "Buggy" or vehicle.Name == "Jeep" or vehicle.Name == "Apocalyptic Monaco" then
							vehicle:SetAttribute("RaceCircuit", circuit)
							vehicle:SetAttribute("FleetUpgrade", kit)
						end
					end
				end
			end
		end
		position()
	end
	-- Called once when the yard falls. The ledger answers every later request
	-- with the game-over notice and changes nothing.
	function api.close()
		closed = true
	end
	function api.mine()
		town.ore = math.min(999, town.ore + 1)
	end
	-- Read-only counters for dispatches, advisors and the resolution card.
	function api.snapshot()
		return {
			caps = town.caps,
			population = town.population,
			workers = town.workers,
			militia = town.militia,
			drivers = town.drivers,
			injured = town.injured,
			goods = town.goods,
			allies = town.allies,
			sold = town.sold,
			freight = town.freight,
			shift = town.shift,
			kitCost = E.kitCost(town),
		}
	end
	-- Milestone payout. Clamped like every other Caps source.
	function api.bonus(caps)
		local room = math.max(0, 999999 - town.caps - town.payout)
		local paid = math.min(math.max(0, math.floor(caps)), room)
		if paid > 0 then
			town.caps += paid
			api.sync()
		end
		return paid
	end
	function api.recoverFind(player, id, scrap)
		local ok, receipt = E.recoverFind(town, state, id, scrap)
		if ok then
			update()
			event:FireAllClients(receipt)
		else
			event:FireClient(player, receipt)
		end
		return ok
	end
	-- Loading may precede assembly. A late district consumes the same state
	-- as a resident district, without invoking any of the payment callbacks.
	function api.bindJob(key, apply)
		local i = assert(jobIds[key], "unregistered job")
		bindings[i] = apply
		local stage = E.jobStage(town, i)
		if stage > 1 then
			apply(stage)
		end
	end
	function api.beginJob(key)
		local i = jobIds[key]
		if i and E.beginJob(town, i) then
			known[i] = 2
			api.sync()
		end
	end
	function api.clear(key)
		local i = jobIds[key]
		if not i or (i ~= 8 and E.jobStage(town, i) == 3) then
			return false
		end
		E.clear(town, i)
		known[i] = 3
		return true
	end
	function api.restored()
		lastTruck = nil
		if detour then
			detour(0, 0, repair, 0)
		end
		orderWatch(0)
		refreshCrew = true
		returningToPost, transferFrom = false, nil
		if resetTransfers then
			resetTransfers()
		end
		awaitingRecovery = false
		pending, handLimit = 0, 0
		lastPricing = nil
		resetReport()
		for _, decision in decisions do
			table.clear(decision.ballots)
		end
		clearBallot()
		tally()
		-- Preserve the furthest physical stage reached on this server. Loading
		-- an older inventory cannot relight a spent prompt or replay a reward.
		for i = 1, 8 do
			local saved = E.jobStage(town, i)
			local stage = math.max(saved, known[i] or 1)
			if stage > saved then
				if stage == 3 then
					E.clear(town, i)
				else
					E.beginJob(town, i)
				end
			end
			known[i] = stage
			if stage > 1 and bindings[i] then
				bindings[i](stage)
			end
		end
		for _, decision in decisions do
			refreshDistrict(decision)
		end
	end
	function api.trackPump(key, planner, console)
		pump, scout = key, planner
		watchPoint = console:GetPivot().Position
		local watch = prompt(console, "Gate watch", "Scout and direct", function(player)
			event:FireClient(player, "", true, 1, "watch")
		end, 6)
		watch.KeyboardKeyCode = Enum.KeyCode.B
		watch.GamepadKeyCode = Enum.KeyCode.ButtonL1
		watch.UIOffset = Vector2.new(0, 86)
		refreshPump()
	end

	function api.start()
		resetReport()
		support = town.support
		town.support = 0
		if town.phantomPlan == 2 then
			event:FireAllClients("Phantom / Incoming lanes on display / 8s to deployment")
			return 8
		end
		return 0
	end
	function api.won()
		support = 0
		local before, population, injured, scrap = state.hull, town.population, town.injured, state.scrap
		E.victory(town, state)
		if awaitingRecovery then
			awaitingRecovery = false
			set("districtOutcome", "recovery")
		end
		if state.scrap > scrap then
			event:FireAllClients("Webb salvage / +" .. (state.scrap - scrap) .. " scrap")
		end
		if town.injured < injured then
			event:FireAllClients("San Saba ward / 1 resident recovered / Assign at desk")
		end
		repaired, arrivals = state.hull - before, town.population - population
		if stops + savedHull + repaired + arrivals > 0 then
			event:FireAllClients(
				string.format(
					"Watch stopped %d  /  %d hull saved  /  +%d repair  /  +%d residents",
					stops,
					savedHull,
					repaired,
					arrivals
				)
			)
		end
	end
	function api.breach(raw, side)
		local hit, protected = E.damage(town, raw)
		record(side, "Damage", hit)
		-- Round.resolve resets hull and wave immediately on a lethal breach.
		-- Record that moment for returning crew, without putting cues in saves.
		if state.remaining > 0 and hit >= state.hull then
			awaitingRecovery = true
			set("districtOutcome", "loss")
			set("watchLossAt", workspace:GetServerTimeNow())
		end
		savedHull += raw - hit
		wounds += 1
		if wounds % 2 == 0 or hit >= 20 then
			local injured = town.injured
			E.breach(town, math.ceil(wounds / 2))
			if town.injured > injured then
				event:FireAllClients("Resident injured  /  " .. town.recovery .. "s or treat at desk")
			end
		end
		-- Round.resolve applies this hit immediately after the callback. A
		-- final or lethal breach cannot start a repair for the following wave.
		local after = state.hull - hit
		if state.remaining > 1 and after > 0 and after <= 50 and patchHull == 0 and E.patchCrew(town, state) > 0 then
			patchUntil = patchUntil or waveTime + 5
		end
		return hit, protected
	end
	-- The original saved reserve is the shared Energy pool.
	function api.energy(amount)
		if amount ~= nil then
			town.ammo = amount
			set("ammo", amount)
		end
		return town.ammo
	end
	function api.boost()
		if town.pulse == 0 or town.ammo == 0 then
			return false
		end
		town.ammo -= 1
		set("ammo", town.ammo)
		return true
	end
	function api.watch(enemies, clock, defeated, impact)
		local previous = patchSeconds()
		waveTime = clock
		if patchUntil and clock >= patchUntil then
			patchUntil = nil
			patchHull = E.fieldPatch(town, state)
			update()
			if patchHull > 0 then
				event:FireAllClients("Militia repairs / +" .. patchHull .. " hull")
			end
		elseif patchUntil and patchSeconds() ~= previous then
			set("patchSeconds", patchSeconds())
		end
		if clock < nextWatch then
			return
		end
		nextWatch = clock + 1
		local allies = Pacts.effects(town.allies)
		local strength = guards(allies)
		if strength == 0 or town.ammo == 0 and support == 0 and charges == 0 then
			return
		end
		local range = if town.turret == 1 then 220 else 156
		local target, closest = nil, range
		local preferred, nearestPreferred = nil, range
		for bot, unit in enemies do
			if unit.hp > 0 and unit.distance < range then
				if unit.distance < closest then
					target, closest = bot, unit.distance
				end
				if watchLane > 0 and unit.lane.name == lanes[watchLane] and unit.distance < nearestPreferred then
					preferred, nearestPreferred = bot, unit.distance
				end
			end
		end
		-- A runner inside the last 20 studs takes precedence on any approach.
		if preferred and closest > 90 then
			target = preferred
		end
		if not target then
			return
		end
		nextWatch = clock + math.max(1.2, 5.7 - 0.65 * strength)
		local unit = enemies[target]
		local powered = charges > 0
		if powered then
			charges -= 1
			set("charges", charges)
			-- The siege clock is relative. Enemy cooldowns use server time.
			local untilTime = os.clock() + 2
			for _, enemy in enemies do
				if enemy.lane == unit.lane and math.abs(enemy.distance - unit.distance) <= 40 then
					enemy.stun = math.max(enemy.stun, untilTime)
				end
			end
		elseif town.ammo > 0 then
			town.ammo -= 1
			set("ammo", town.ammo)
		end
		unit.hp = math.max(0, unit.hp - 1 - town.turret - support - (if powered then 1 else 0))
		-- A time per lane keeps direction and timing in one replicated change.
		if unit.lane and table.find(lanes, unit.lane.name) then
			set(unit.lane.name .. "WatchAt", workspace:GetServerTimeNow())
		end
		if impact then
			impact(target, unit.hp == 0, powered)
		end
		if unit.hp == 0 then
			record(unit.lane and unit.lane.name, "Stops", 1)
			stops += 1
			set("stops", stops)
			defeated(target)
		else
			target:SetAttribute("Vitality", unit.hp)
		end
	end
	local consign = { waterRun = 2, waterLoad = 2, oreRun = 3, oreLoad = 3 }
	local staffing = { workers = true, drivers = true, militia = true, recover = true, recoverTo = true, buyCare = true, coverShift = true }
	function request(player, action, index, quote, quotedCost)
		if type(action) ~= "string" or #action > 12 or player.Parent ~= Players then
			return
		end
		-- A fallen yard takes no more orders: no purchase, shift, vote or freight.
		if closed then
			event:FireClient(player, "Game over. This watch has fallen.")
			return
		end
		local placement = action == "housing" or action == "water" or action == "locker" or action == "moveSite"
		local limit = if action == "moveSite" then 221 elseif placement then 13 else 7
		if index ~= nil and (type(index) ~= "number" or index % 1 ~= 0 or index < -1 or index > limit) then
			return
		end
		local now = os.clock()
		if now - (last[player] or -math.huge) < 0.16 then
			return
		end
		last[player] = now
		local char = player.Character
		local h = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then
			return
		end
		local function tell(text)
			event:FireClient(player, text)
		end
		local cargo = consign[action]
		if cargo then
			action = if action:sub(-4) == "Load" then "load" else "dispatch"
		end
		if (action == "dispatch" or action == "load") and quote ~= freightRevision then
			tell("Freight changed / Review current prices and travel times")
			return
		end
		local settle = action == "sell" or action == "cancel"
		if settle and quote ~= manifestRevision then
			tell("Shipment changed / Check the loaded pickup")
			return
		end
		-- A solo escort may send a staffed caravan from the parked cab.
		-- Freight.near checks the actual driver, stopped pickup and bay.
		local fromBay = action == "dispatch" and h.SeatPart ~= nil
		if fromBay then
			local car, zone = Freight.near(player, root, slots)
			if not car or zone ~= 0 then
				tell("Park the pickup at Strawn loading to dispatch")
				return
			end
		end
		local driver = action == "load" or settle
		local coverPost = if action == "coverShift" then stations[E.line(town)] else nil
		if
			not driver
			and not fromBay
			and action ~= "vote"
			and (
				h.SeatPart
				or h.Sit
				or (
					(char:GetPivot().Position - deskPoint).Magnitude > 16
					and not (coverPost and (char:GetPivot().Position - coverPost.point).Magnitude <= 8)
					and not (action == "watchLane" and watchPoint and (char:GetPivot().Position - watchPoint).Magnitude <= 10)
					and not (
						(action == "deposit" or action == "withdraw")
						and atLocker(char)
					)
					and not ((action == "sendAid" or action == "callAid") and atReliefPost(player, index))
					and not (
						(action == "engine" or action == "fitKit")
						and (char:GetPivot().Position - garagePoint).Magnitude <= 12
					)
				)
			)
		then
			tell("Visit the desk at Strawn  /  E -41  N -74")
			return
		end
		if action == "watchLane" then
			if not index or index < 0 or index > #lanes then
				return
			end
			if quote ~= watchRevision then
				tell("Watch order changed / Review lanes")
			elseif index ~= 0 and guards(Pacts.effects(town.allies)) == 0 and town.support == 0 then
				tell("Assign a watch first")
			elseif index ~= watchLane then
				orderWatch(index)
				event:FireAllClients("Watch priority / " .. (lanes[index] or "Nearest"))
			end
			return
		end
		-- Two players may be looking at the same resident. Never spend
		-- another kit or release the next hand from a stale Work page.
		if staffing[action] and (quote ~= crewRevision or crewChanged()) then
			tell("Crew changed / Review assignments")
			return
		end
		if action == "buyCare" and quotedCost ~= E.carePrice then
			tell("Review treatment price")
			return
		end
		-- Both the bench and the desk share one fleet. An old quote must
		-- never turn a second installation into an unrequested paid swap.
		if action == "engine" or action == "fitKit" then
			if quote ~= town.engine or quotedCost ~= E.kitCost(town) then
				tell("Fleet changed / Review the new kit and price")
				return
			end
		end
		if placement then
			local dest = E.destination(town, action, index)
			if not dest then
				tell("Choose an available site")
				return
			end
			local ok, why = ready(dest)
			if not ok then
				tell(why)
				return
			end
		end
		if action == "queue2" or action == "queue3" then
			if not index or index < 1 then
				return
			end
			local balance = state.scrap
			local ok, reason = E.work(town, state, "refine", index)
			if not ok then
				tell(reason)
				return
			end
			pending = if action == "queue2" then 1 else 2
			handLimit = math.ceil((balance - state.scrap) / 2)
		elseif action == "stopQueue" then
			if pending == 0 then
				return
			end
			pending, handLimit = 0, 0
			tell("Queue canceled · paid batch continues")
		elseif action == "sendAid" or action == "callAid" then
			if quote ~= freightRevision or (action == "callAid" and quotedCost ~= state.hull) then
				tell("Relief terms changed / Review trust and repairs")
				return
			end
			local ok, msg = E.relations(town, state, index, action == "sendAid")
			if not ok then
				tell(msg)
				return
			end
			event:FireAllClients(msg)
		elseif decisions[action] then
			if index ~= 1 and index ~= 2 then
				return
			end
			local decision = decisions[action]
			if town[decision.field] ~= 0 or E.jobStage(town, decision.id) ~= 3 then
				tell(
					if town[decision.field] == 0
						then "Complete " .. decision.name .. " first"
						else decision.name .. " already decided"
				)
				return
			end
			if now >= decision.deadline then
				table.clear(decision.ballots)
			end
			if not next(decision.ballots) then
				decision.deadline = now + 60
				if #Players:GetPlayers() > 1 then
					event:FireAllClients(decision.name .. " / Vote at Strawn desk under Allies / 60s")
				end
			end
			decision.ballots[player] = index
			tally()
		elseif action == "propose" or action == "vote" then
			if not Pacts.list[index] then
				return
			end
			if action == "propose" then
				if choice ~= 0 then
					tell("Vote already open")
					return
				end
				local allowed, reason = Pacts.can(town.allies, index)
				if not allowed then
					tell(reason)
					return
				end
				if day() < 3 or town.xp < 7 or not bit32.btest(town.cleared, 2 ^ (index - 1)) then
					tell("Reach day 3, earn 7 XP and clear the district")
					return
				end
				choice, expires, proposer = index, now + 60, player
				event:FireAllClients("Vote in Desk / Allies within 60s  /  " .. Pacts.list[index].name)
			elseif index ~= choice or now >= expires then
				return
			end
			voters[player] = true
			tally()
		elseif action == "overdrive" then
			local bonus = Pacts.effects(town.allies)
			if not bonus.overdrive or state.remaining == 0 or fueled then
				return
			end
			if guards(bonus) == 0 or town.goods < 1 then
				tell("Assign a watch and refine one good")
				return
			end
			town.goods -= 1
			charges, fueled = 3, true
			event:FireAllClients("Gate overdrive  /  3 powered watch pulses")
		else
			local car, zone
			if driver then
				car, zone = Freight.near(player, root, slots)
			end
			local emergency = action == "support" and state.remaining > 0
			if emergency and support > 0 then
				tell("Support already active")
				return
			end
			local ok, msg, source = E.work(town, state, action, index, distances, car, zone, cargo)
			if ok and action == "coverShift" then
				transferFrom = source
			end
			if ok and (action == "recoverTo" or (action == "buyCare" and index ~= nil)) then
				returningToPost = true
			end
			if emergency and ok then
				support, town.support = town.support, 0
				msg = "Support deployed"
			end
			if ok and action == "dispatch" and nextPass() then
				local room = 999999 - town.caps - town.payout
				if room >= 4 then
					event:FireAllClients("Caravan dispatched / M for escort GPS / +2 Caps per meeting")
				elseif room > 0 then
					event:FireAllClients("Caravan dispatched / M for escort GPS / Room for " .. room .. (if room == 1 then " bonus Cap" else " bonus Caps"))
				else
					event:FireAllClients("Caravan dispatched / Spend Caps to make room for escort bonuses")
				end
			elseif ok and action == "buyCare" then
				local patientName = event:GetAttribute("crewPatient")
				local post = ({ "Workshop", "Militia", "Drivers" })[index] or "Unassigned"
				event:FireAllClients((patientName and patientName ~= "" and patientName or "Resident") .. " / " .. post .. " / " .. msg)
			elseif msg then
				tell(msg)
			end
			if not ok then
				return
			end
		end
		update()
	end
	-- Timer and physical packing share one settlement path, so a repeat is
	-- charged exactly once and assisting never advances an unrelated timer.
	local function refreshLine(goods, ammo, finished, returning)
		local stopped
		if finished and town.shift == 0 and pending > 0 then
			local ok, reason = E.work(town, state, "refine", handLimit)
			pending = if ok then pending - 1 else 0
			if not ok then
				stopped = reason
			end
			update()
		else
			api.sync()
		end
		if returning then
			event:FireAllClients("Residents recovered  /  Assign at desk")
		elseif town.goods > goods then
			event:FireAllClients(
				string.format("Workshop  /  +%d goods  /  +%d ammo", town.goods - goods, town.ammo - ammo)
			)
		end
		if stopped then
			event:FireAllClients("Queue stopped · " .. stopped)
		end
	end

	for stage, station in stations do
		local model = station.model
		local key = prompt(model, stage, actions[stage], function(player)
			-- Loop.prompt checks health, seat state and proximity on the server.
			local now = os.clock()
			if player.Parent ~= Players or now - (last[player] or -math.huge) < 0.16 then
				return
			end
			local char = player.Character
			if not char or (char:GetPivot().Position - station.point).Magnitude > 8 then
				return
			end
			local current, _, _, missing = E.line(town)
			if stage == current and missing > 0 then
				last[player] = now
				event:FireClient(player, "", true, 1, "cover")
				return
			end
			local goods, ammo = town.goods, town.ammo
			if not E.assist(town, stage) then
				return
			end
			last[player] = now
			refreshLine(goods, ammo, town.shift == 0, false)
		end, 6)
		-- Packing is close to the fence and repair counter. Keep its input
		-- separate so helping cannot spend the camp's repair supplies.
		key.KeyboardKeyCode = Enum.KeyCode.G
		key.GamepadKeyCode = Enum.KeyCode.ButtonY
		key.HoldDuration = 0.55
		key.Enabled = false
		station.key = key
	end
	function api.barter(counter)
		prompt(counter, "Strawn trading post", "Trade 1 good for " .. E.ammoPerGood .. " ammo", function(player)
			local ok, message = E.work(town, state, "munitions")
			if ok then
				update()
			end
			if message then
				event:FireClient(player, message)
			end
		end, 7, 0.65)
	end
	local deskPrompt = prompt(desk, "Camp ledger", "Work, trade and allies", function(player)
		event:FireClient(player, "", true)
	end, 6)
	function api.tradeGuide()
		if state.remaining == 0 and state.wave <= 2
			and town.caps == 0 and town.sold == 0 and town.freight == 0 and town.eta == 0 then
			local needsScrap = town.goods == 0 and town.shift == 0 and state.scrap < E.shiftCost(town, 1)
			return if state.wave > 0 then deskPrompt else nil, needsScrap
		end
		return nil
	end
	garagePrompt = prompt(garage, "Maintenance garage", "Fit fleet kit", function(player)
		event:FireClient(player, "", true, 2)
	end, 9)
	require(parent.FrameBay)(root, town, state, prompt, update, event)
	event.OnServerEvent:Connect(request)
	local leave = Players.PlayerRemoving:Connect(function(p)
		last[p], voters[p] = nil, nil
		for _, decision in decisions do
			decision.ballots[p] = nil
		end
		tally(p)
		api.sync()
	end)
	event.Destroying:Once(function()
		leave:Disconnect()
	end)
	tally()
	api.sync()
	event.Parent = game:GetService("ReplicatedStorage")
	require(parent.Caravan)(root, g, event, paths, Freight.loadBed)
	task.spawn(function()
		while event.Parent and root.Parent do
			task.wait(1)
			if not event.Parent or not root.Parent then
				break
			end
			refreshPump()
			if town.truck > 0 then
				trackPickup()
			end
			refreshStalls()
			if detour and (hazardHub > 0 or clearedHub > 0) then
				refreshMarker(day())
			end
			local before = town.allies
			tally()
			if town.eta > 0 or town.shift > 0 or town.recovery > 0 or town.allies ~= before then
				local returning = town.recovery == 1
				local goods, ammo = town.goods, town.ammo
				local finished = town.shift == 1
				local outbound = 2 * town.eta > town.trip
				local pass = nextPass()
				local paid = E.step(town)
				if pass and town.eta == pass then
					payEscort()
				end
				refreshLine(goods, ammo, finished, returning)
				if paid then
					event:FireAllClients("Caravan home  /  +" .. paid .. " caps")
				elseif outbound and town.eta > 0 and 2 * town.eta <= town.trip then
					event:FireAllClients(string.format("Caravan unloaded  /  +%d Caps on return in %ds", town.payout, town.eta))
				end
			end
		end
	end)
	return api
end
