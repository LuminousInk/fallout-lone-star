-- Pure crew rules. Stock, contracts and upgrades belong to the camp.
-- Server interactions supply validated vehicle zones and crew membership.
return function(pacts)
	local E = { ammoPerGood = 6 }
	local costs = { pulse = 24, turret = 36, reactor = 48, medkits = 6, support = 15 }
	local fields = {
		"population",
		"housing",
		"water",
		"militia",
		"workers",
		"drivers",
		"injured",
		"recovery",
		"goods",
		"ammo",
		"caps",
		"cleared",
		"xp",
		"allies",
		"medkits",
		"reactor",
		"turret",
		"engine",
		"pulse",
		"support",
		"freight",
		"truck",
		"eta",
		"payout",
		"shift",
		"batch",
		"trip",
		"ore",
		"cargo",
	}
	local limits = {
		12,
		12,
		12,
		4,
		4,
		4,
		11,
		75,
		999,
		999,
		999999,
		255,
		7,
		9999,
		9,
		1,
		1,
		3, -- fleet kit. Old stock and engine saves still use 0 and 1.
		1,
		1,
		4,
		2,
		1800,
		200,
		12,
		18,
		1800,
		999,
		3,
	}
	local hubs = { 6, 4, 7, 8 }
	local function marked(mask, i)
		return bit32.btest(mask, bit32.lshift(1, i - 1))
	end
	-- Append-only STR11..14 suffix order. The ids are SPECIAL indices,
	-- independent of the map's saved slot order.
	local channels = {
		{ field = "phantomPlan", id = 2 },
		{ field = "perdidoPlan", id = 5 },
		{ field = "loopPlan", id = 6 },
		{ field = "sinkholePlan", id = 7 },
	}
	-- Hull each posted guard mends after a cleared wave.
	E.guardRepair = 3
	function E.new()
		local t = {
			roster = 0,
			activeJobs = 0,
			rapport = 0,
			sold = 0,
			plots = 0,
			reserve = 0,
			dressingPlan = 0,
			wattzPlan = 0,
			wattzOrders = 0,
			wattzTicket = false,
			webbPlan = 0,
			webbWaiting = 0,
		}
		for _, channel in channels do
			t[channel.field] = 0
		end
		for _, name in fields do
			t[name] = 0
		end
		t.population, t.housing, t.water = 3, 3, 3
		t.workers, t.militia, t.drivers = 1, 1, 1
		return t
	end
	function E.unlocked(t, hub)
		return hubs[hub] ~= nil and marked(t.cleared, hubs[hub])
	end
	-- One stock ledger shared by the crew. Store quantities sold so legacy
	-- checkpoints start with full counters. Each counter has two bits.
	E.offers = {
		{ label = "6 ammo", key = "ammo", count = 6, price = 4 },
		{ label = "12 ammo", key = "ammo", count = 12, price = 7 },
		{ label = "Medkit", key = "medkits", count = 1, price = 4 },
		{ label = "Medkit", key = "medkits", count = 1, price = 5 },
	}
	local campCounter = { medkits = 5, support = 6 }
	E.carePrice = costs.medkits
	local function capacity(i)
		return if i == 6 then 1 else 2
	end
	function E.stock(t, i)
		return capacity(i) - bit32.extract(t.sold, 2 * (i - 1), 2)
	end
	local function sellOne(t, i)
		t.sold = bit32.replace(t.sold, capacity(i) - E.stock(t, i) + 1, 2 * (i - 1), 2)
	end
	local function replenish(t, i)
		if E.stock(t, i) < capacity(i) then
			t.sold -= bit32.lshift(1, 2 * (i - 1))
		end
	end
	-- Called by the physical counter only. The ledger remote cannot select
	-- a district, supply a price or purchase from another player's position.
	-- One voice for every Caps shortfall, so the bill and the fix read the same.
	function E.shortfall(missing)
		return string.format("Short %d Caps on the bill. Run a freight load down the spur or work a field contract.", missing)
	end
	function E.buyLocal(t, hub)
		local offer = E.counterOffer(t, hub)
		if not offer or not E.unlocked(t, hub) then
			return false, "Clear this route first"
		end
		if E.stock(t, hub) == 0 then
			return false, "Sold out / Deliver freight here"
		end
		if t.caps < offer.price then
			return false, E.shortfall(offer.price - t.caps)
		end
		if t[offer.key] + offer.count > (if offer.key == "ammo" then 999 else 9) then
			return false, "No room for " .. offer.label
		end
		t.caps -= offer.price
		t[offer.key] += offer.count
		sellOne(t, hub)
		return true, offer.label .. " / -" .. offer.price .. " caps / " .. E.stock(t, hub) .. " left"
	end
	function E.clear(t, index)
		t.activeJobs = bit32.band(t.activeJobs, bit32.bnot(bit32.lshift(1, index - 1)))
		if not marked(t.cleared, index) then
			t.cleared = bit32.bor(t.cleared, bit32.lshift(1, index - 1))
			t.xp = math.min(7, t.xp + 1)
		end
	end
	-- Two bits per SPECIAL district, relative to the first completed job.
	-- Existing camps start at trust 1 with every district they already helped.
	function E.trust(t, i)
		if not pacts.list[i] or not marked(t.cleared, i) then
			return 0
		end
		return (bit32.extract(t.rapport or 0, 2 * (i - 1), 2) + 1) % 4
	end
	function E.relations(t, s, i, send)
		local crew = pacts.list[i]
		if not crew or not marked(t.cleared, i) then
			return false, "Clear the district first"
		end
		if pacts.standing(t.allies, crew.key) == "rival" then
			return false, "Rival pact blocks aid"
		end
		if s.remaining > 0 then
			return false, "Finish the siege first"
		end
		local trust = E.trust(t, i)
		local reason
		if send then
			if trust >= 3 or t.goods < 1 then
				return false, "Need 1 good and space for trust"
			end
			t.goods -= 1
			trust += 1
			reason = "1 good sent"
		else
			if trust < 2 or s.hull >= 100 then
				return false, "Need 2 trust and hull damage"
			end
			local repair = math.min(12, 100 - s.hull)
			s.hull += repair
			trust -= 2
			reason = "+" .. repair .. " hull"
		end
		t.rapport = bit32.replace(t.rapport, (trust - 1) % 4, 2 * (i - 1), 2)
		return true, crew.name .. " / " .. reason .. " / Trust " .. trust .. "/3"
	end
	function E.free(t)
		return t.population - t.workers - t.militia - t.drivers - t.injured
	end
	-- Portable job bits follow the seven pact IDs, independent of map slots.
	-- The eighth job is a repeatable lockbox, with no permanent pending state.
	function E.jobStage(t, index)
		if marked(t.cleared, index) then
			return 3
		end
		return if marked(t.activeJobs, index) then 2 else 1
	end
	function E.beginJob(t, index)
		if index < 1 or index > 7 or E.jobStage(t, index) ~= 1 then
			return false
		end
		t.activeJobs = bit32.bor(t.activeJobs, bit32.lshift(1, index - 1))
		return true
	end
	-- Five cabin and cistern choices each, three mutually exclusive lockers. Zero means the legacy consecutive sites,
	-- so old camps keep their exact code until someone chooses another layout.
	local function initial(t)
		return (2 ^ (t.housing / 3 - 1) - 1) + 32 * (2 ^ (t.water / 3 - 1) - 1)
	end
	function E.layout(t)
		return if (t.plots or 0) == 0 then initial(t) else t.plots
	end
	local function setLayout(t, mask)
		t.plots = if mask == initial(t) then 0 else mask
	end
	local function validLayout(t)
		if t.plots == 0 then
			return true
		end
		local beds, water = 3, 3
		for i = 1, 10 do
			if marked(t.plots, i) then
				if i <= 5 then
					beds += 3
				else
					water += 3
				end
			end
		end
		return beds == t.housing and water == t.water and t.plots ~= initial(t)
	end
	function E.locker(t)
		for i = 11, 13 do
			if marked(t.plots, i) then
				return i
			end
		end
		return 0
	end

	-- Preview and collection share the same capacity and equipment checks.
	E.findIds = { "copper_adit", "palo_pinto_ranch", "brazos_diner", "phantom_diversion", "caliche_salvage" }
	local function alternate(t, state, id)
		if id == "copper_adit" then
			if t.ore >= 999 then
				return nil, "Ore storage full"
			end
			return 1, "1 ore"
		elseif id == "palo_pinto_ranch" then
			if E.locker(t) == 0 then
				return nil, "Build a reserve locker first"
			elseif t.reserve + 6 > 30 then
				return nil, "Need room for 6 reserve scrap"
			end
			return 6, "6 reserve scrap"
		elseif id == "brazos_diner" then
			if t.injured == 0 or t.recovery <= 0 then
				return nil, "No settlers recovering"
			end
			local seconds = math.min(30, t.recovery)
			return seconds, seconds .. "s care"
		elseif id == "phantom_diversion" then
			if t.ammo + 6 > 999 then
				return nil, "Need room for 6 ammo"
			end
			return 6, "6 ammo"
		elseif id == "caliche_salvage" then
			if t.engine ~= 2 then
				return nil, "Install the hauler kit first"
			elseif state.scrap + 7 > 999999 then
				return nil, "Need room for 7 camp scrap"
			end
			return 7, "7 camp scrap"
		end
		return nil, "Unknown find"
	end
	function E.findQuote(t, state, id)
		local amount, label = alternate(t, state, id)
		if state.scrap > 999995 then
			return if amount then label .. " / Need room for 4 scrap" else "Need room for 4 scrap / " .. label, label
		end
		return (if amount then "4 scrap or " else "4 scrap / ") .. label, label
	end
	function E.recoverFind(t, state, id, scrap)
		if scrap and table.find(E.findIds, id) then
			if state.scrap > 999995 then
				return false, "Need room for 4 camp scrap"
			end
			state.scrap += 4
			return true, "+4 camp scrap"
		end
		local amount, label = alternate(t, state, id)
		if not amount then
			return false, label
		end
		if id == "copper_adit" then
			t.ore += amount
		elseif id == "palo_pinto_ranch" then
			t.reserve += amount
		elseif id == "brazos_diner" then
			t.recovery -= amount
			if t.recovery == 0 then
				t.injured = 0
			end
			return true, "Recovery shortened by " .. amount .. "s"
		elseif id == "phantom_diversion" then
			t.ammo += amount
		elseif id == "caliche_salvage" then
			state.scrap += amount
		end
		return true, "+" .. label
	end

	function E.destination(t, action, index)
		local mask = E.layout(t)
		if index ~= nil and (type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > 221) then
			return nil
		end
		if action == "moveSite" then
			if not index then
				return nil
			end
			local from, to = math.floor(index / 16), index % 16
			if from < 1 or from > 13 or to < 1 or to > 13 or math.ceil(from / 5) ~= math.ceil(to / 5) then
				return nil
			end
			if marked(mask, from) and not marked(mask, to) then
				return to, from
			end
		elseif action == "locker" and E.locker(t) == 0 then
			if index and index >= 11 and index <= 13 then
				return index
			end
		elseif action == "housing" or action == "water" then
			local first = if action == "housing" then 1 else 6
			for i = first, first + 4 do
				if (not index or i == index) and not marked(mask, i) then
					return i
				end
			end
		end
		return nil
	end
	function E.allocateDressings(t, plan)
		if t.dressingPlan ~= 0 or not marked(t.cleared, 3) or (plan ~= 1 and plan ~= 2) then
			return false
		end
		t.dressingPlan = plan
		if plan == 1 then
			t.recovery = math.min(t.recovery, 45)
		end
		return true
	end
	-- Rescue seats are reserved for the two missing airfield hands. They
	-- stay at Webb until both a bed and water are available at Strawn.
	local function settleWebb(t)
		if t.webbPlan ~= 1 or t.webbWaiting == 0 then
			return
		end
		local count = math.min(t.webbWaiting, math.min(t.housing, t.water) - t.population)
		t.webbWaiting -= count
		t.population += count
	end
	local function allocator(channel)
		return function(t, plan)
			if t[channel.field] ~= 0 or not marked(t.cleared, channel.id) or (plan ~= 1 and plan ~= 2) then
				return false
			end
			t[channel.field] = plan
			return true
		end
	end
	E.allocatePhantom = allocator(channels[1])
	E.allocatePerdido = allocator(channels[2])
	E.allocateLoop = allocator(channels[3])
	E.allocateSinkhole = allocator(channels[4])
	function E.allocateWebb(t, plan)
		if t.webbPlan ~= 0 or not marked(t.cleared, 1) or (plan ~= 1 and plan ~= 2) then
			return false
		end
		t.webbPlan = plan
		if plan == 1 then
			t.webbWaiting = 2
			settleWebb(t)
		end
		return true
	end
	function E.kitCost(t)
		if t.webbPlan == 2 then
			return if t.engine == 0 then 14 else 3
		end
		return if t.engine == 0 then 24 else 6
	end
	function E.allocateWattz(t, plan)
		if t.wattzPlan ~= 0 or not marked(t.cleared, 4) or (plan ~= 1 and plan ~= 2) then
			return false
		end
		t.wattzPlan = plan
		t.wattzOrders = if plan == 2 then 3 else 0
		return true
	end
	function E.shiftSeconds(t, bonus)
		return math.max(3, math.ceil(12 / bonus.production) - (if t.wattzPlan == 1 then 2 else 0))
	end
	-- 1 repaired line, 2..5 freight with 0..3 orders left. 6..8 mark a
	-- premium manifest in transit with 1..3 left. An older load keeps its price.
	local function outletCode(t)
		if t.wattzPlan ~= 2 then
			return t.wattzPlan
		end
		return (if t.wattzTicket then 5 else 2) + t.wattzOrders
	end
	local function healthy(t)
		for _, channel in channels do
			if t[channel.field] ~= 0 and not marked(t.cleared, channel.id) then
				return false
			end
		end
		if
			t.population < 1
			or t.population > math.min(t.housing, t.water)
			or t.injured >= t.population
			or E.free(t) < 0
			or t.housing % 3 ~= 0
			or t.water % 3 ~= 0
			or not pacts.valid(t.allies)
			or (t.injured == 0) ~= (t.recovery == 0)
			or (t.dressingPlan ~= 0 and not marked(t.cleared, 3))
			or (t.dressingPlan == 1 and t.recovery > 45)
			or (t.webbPlan ~= 0 and not marked(t.cleared, 1))
			or (t.webbWaiting > 0 and t.population < math.min(t.housing, t.water))
			or (t.wattzPlan ~= 0 and not marked(t.cleared, 4))
			or (t.wattzTicket and (t.freight ~= 2 or t.cargo ~= 1 or t.payout <= 8))
			or (t.wattzPlan == 2 and t.wattzOrders > 0 and t.wattzOrders < 3 and t.freight == 2 and t.cargo == 1 and not t.wattzTicket)
			or (t.shift == 0) ~= (t.batch == 0)
		then
			return false
		end
		for i = 1, 7 do
			if pacts.has(t.allies, i) and (not marked(t.cleared, i) or t.xp < 7) then
				return false
			end
		end
		if t.eta > t.trip or (t.eta == 0 and t.trip ~= 0) then
			return false
		end
		if t.freight == 0 then
			return t.eta == 0 and t.truck == 0 and t.payout == 0 and t.cargo == 0
		end
		return E.unlocked(t, t.freight)
			and t.payout > 0
			and t.cargo > 0
			and (t.truck > 0 and t.eta == 0 or t.truck == 0 and t.eta > 0 and t.drivers > 0)
	end
	-- STR1 and STR2 keep their exact encodings. Only a pending handoff needs
	-- STR3, which adds a single active job mask after all the STR2 fields.
	-- Do not serialize votes, references to players, or process clock times.
	-- One nibble per resident, up to 48 bits. Check uniqueness before
	-- allowing a code to replace the crew. Default order needs no suffix.
	local function validRoster(order, population)
		local seen, changed = {}, false
		for i = population, 1, -1 do
			local id = order % 16
			if id == 0 or id > population or seen[id] then
				return false
			end
			seen[id] = true
			changed = changed or id ~= i
			order = math.floor(order / 16)
		end
		return changed and order == 0
	end
	function E.codec(t, round, currentRoster)
		local function save(s)
			local core = round.save(s)
			local order = if currentRoster then currentRoster(t) else t.roster
			local default = E.new()
			local suffix = {}
			local changed = false
			for _, name in fields do
				changed = changed or default[name] ~= t[name]
				table.insert(suffix, string.format("%d", t[name]))
			end
			-- Each optional field adds one version. Emit through the last
			-- applicable one, retaining older codes byte for byte.
			-- 1..3 record rescue with zero, one or two waiting. 4 is fleet salvage.
			local webb = if t.webbPlan == 1 then 1 + t.webbWaiting elseif t.webbPlan == 2 then 4 else 0
			local extra = { t.activeJobs, t.rapport, t.sold, t.plots, t.reserve, t.dressingPlan, outletCode(t), webb }
			for _, channel in channels do
				table.insert(extra, t[channel.field])
			end
			if (order and order ~= 0) or s.fenceMask then
				table.insert(extra, string.format("%.0f", order or 0))
			end
			if s.fenceMask then
				table.insert(extra, s.fenceMask)
			end
			local last = if E.locker(t) ~= 0 then 5 else 0
			for i, value in extra do
				if value ~= 0 then
					last = math.max(last, i)
				end
			end
			if not changed and last == 0 then
				return core
			end
			for i = 1, last do
				table.insert(suffix, tostring(extra[i]))
			end
			return "STR" .. (last + 2) .. string.sub(core, 5) .. "-" .. table.concat(suffix, "-")
		end
		local function load(code)
			if type(code) ~= "string" or #code > 256 then
				return nil
			end
			local legacy = round.load(code)
			if legacy then
				legacy.town = E.new()
				return legacy
			end
			local version, core, suffix = code:match("^STR([1-9]%d?)%-(%d+%-%d+%-%d+%-%d+)%-([%d%-]+)$")
			if not core then
				return nil
			end
			local state = round.load("STR1-" .. core)
			local nums = string.split(suffix, "-")
			if not state or #nums ~= #fields + (tonumber(version) - 2) then
				return nil
			end
			local town = E.new()
			-- STR16 uses four bits in workshop site order. A prefix of
			-- occupied sites already follows from the legacy fence count.
			if version == "16" then
				local encoded = table.remove(nums)
				local mask = tonumber(encoded)
				if not mask or mask < 1 or mask > 14 or tostring(mask) ~= encoded then
					return nil
				end
				local count = 0
				for bit = 0, 3 do
					count += bit32.extract(mask, bit)
				end
				if count ~= state.barricades or mask == 2 ^ count - 1 then
					return nil
				end
				state.fenceMask = mask
			end
			if version == "15" or version == "16" then
				local order = table.remove(nums)
				local defaultOrder = version == "16" and order == "0"
				if #order > 15 or (not defaultOrder and not order:match("^[1-9]%d*$")) then
					return nil
				end
				town.roster = tonumber(order)
			elseif tonumber(version) > 10 + #channels or version == "1" then
				return nil
			end
			-- STR11 onward appends one channel per decision. Empty earlier
			-- channels are allowed only if a later decision needs the space.
			for i = math.min(tonumber(version) - 10, #channels), 1, -1 do
				local choice = tonumber(table.remove(nums))
				if not choice or choice > 2 or (choice == 0 and i == tonumber(version) - 10) then
					return nil
				end
				town[channels[i].field] = choice
			end
			if tonumber(version) >= 10 then
				local webb = tonumber(table.remove(nums))
				if not webb or (webb == 0 and version == "10") or webb > 4 then
					return nil
				end
				town.webbPlan = if webb == 4 then 2 elseif webb > 0 then 1 else 0
				town.webbWaiting = if webb == 0 or webb == 4 then 0 else webb - 1
			end
			if tonumber(version) >= 9 then
				local deal = tonumber(table.remove(nums))
				if not deal or (deal == 0 and version == "9") or deal > 8 then
					return nil
				end
				town.wattzPlan = math.min(deal, 2)
				town.wattzTicket = deal >= 6
				town.wattzOrders = if deal < 2 then 0 elseif deal >= 6 then deal - 5 else deal - 2
			end
			if tonumber(version) >= 8 then
				local plan = tonumber(table.remove(nums))
				if not plan or plan > 2 or (version == "8" and plan == 0) then
					return nil
				end
				town.dressingPlan = plan
			end
			if tonumber(version) >= 7 then
				local reserve = tonumber(table.remove(nums))
				if not reserve or reserve > 30 then
					return nil
				end
				town.reserve = reserve
			end
			if tonumber(version) >= 6 then
				local plots = tonumber(table.remove(nums))
				if not plots or (plots == 0 and tonumber(version) < 8) or plots >= 8192 then
					return nil
				end
				local lockers = math.floor(plots / 1024)
				if lockers == 0 then
					if version == "7" or town.reserve > 0 then
						return nil
					end
				elseif version == "6" or (lockers ~= 1 and lockers ~= 2 and lockers ~= 4) then
					return nil
				end
				town.plots = plots
			end
			if tonumber(version) >= 5 then
				local sold = tonumber(table.remove(nums))
				if not sold or (sold == 0 and version == "5") or sold >= 2048 then
					return nil
				end
				town.sold = sold
			end
			if tonumber(version) >= 4 then
				local mask, bits = tonumber(nums[#nums - 1]), tonumber(nums[#nums])
				if not mask or mask > 127 or not bits or (bits == 0 and version == "4") or bits >= 16384 then
					return nil
				end
				town.activeJobs, town.rapport = mask, bits
			elseif version == "3" then
				local mask = tonumber(nums[#nums])
				if not mask or mask < 1 or mask > 127 then
					return nil
				end
				town.activeJobs = mask
			end
			for i, k in fields do
				local value = tonumber(nums[i])
				if not value or value > limits[i] then
					return nil
				end
				town[k] = value
			end
			for i = 1, 7 do
				if not marked(town.cleared, i) and bit32.extract(town.rapport, 2 * (i - 1), 2) ~= 0 then
					return nil
				end
			end
			for i = 1, 6 do
				local remaining = E.stock(town, i)
				if remaining < 0 or (i <= 4 and remaining < 2 and not E.unlocked(town, i)) then
					return nil
				end
			end
			if town.roster ~= 0 and not validRoster(town.roster, town.population) then
				return nil
			end
			if bit32.btest(town.activeJobs, town.cleared) or not healthy(town) or not validLayout(town) then
				return nil
			end
			state.town = town
			return state
		end
		local function restore(state, saved)
			round.restore(state, saved)
			t.detourDay = nil
			t.roster = saved.town.roster or 0
			t.plots = saved.town.plots or 0
			t.reserve = saved.town.reserve or 0
			t.dressingPlan = saved.town.dressingPlan or 0
			t.wattzPlan = saved.town.wattzPlan or 0
			t.wattzOrders = saved.town.wattzOrders or 0
			t.wattzTicket = saved.town.wattzTicket or false
			t.webbPlan = saved.town.webbPlan or 0
			for _, channel in channels do
				t[channel.field] = saved.town[channel.field] or 0
			end
			t.webbWaiting = saved.town.webbWaiting or 0
			t.sold = saved.town.sold or 0
			t.rapport = saved.town.rapport or 0
			t.activeJobs = saved.town.activeJobs
			for _, k in fields do
				t[k] = saved.town[k]
			end
		end
		return { save = save, load = load, restore = restore }
	end
	-- One sealed load. Water needs spare tank capacity and a scrap drum.
	-- Ore is recovered at the mine. Neither can be manufactured by a driver.
	local rate = { 1, 0.65, 1.4 }
	function E.day(state)
		return state.wave + (if state.remaining > 0 then 0 else 1)
	end
	-- Preferred buyer and commodity for each SPECIAL crew. A visitor can
	-- redirect freight to another open market but never through a rival.
	local preferred = { 4, 4, 3, 2, 2, 1, 3 }
	-- Each crew can vouch for customers at its regular market. One cap
	-- per purchase, even when two friendly crews share the same counter.
	function E.trustMarket(i)
		return preferred[i]
	end
	function E.counterOffer(t, hub)
		local base = E.offers[hub]
		if not base or not E.unlocked(t, hub) then
			return base
		end
		local buyer = pacts.list[hubs[hub]]
		if buyer and pacts.standing(t.allies, buyer.key) == "rival" then
			return base
		end
		local offer
		for i, market in preferred do
			local crew = pacts.list[i]
			if market == hub and E.trust(t, i) == 3 and pacts.standing(t.allies, crew.key) ~= "rival" then
				if offer then
					offer.soleSponsor = nil
					break
				end
				offer = table.clone(base)
				offer.sponsor = crew.name
				offer.soleSponsor = i
				offer.price -= 1
			end
		end
		return offer or base
	end
	local demand = { 1, 1, 2, 3, 3, 1, 2 }
	function E.order(t, day)
		if not t.rapport or t.rapport == 0 then
			return nil
		end
		local available = {}
		for i, crew in pacts.list do
			if E.trust(t, i) >= 2 and pacts.standing(t.allies, crew.key) ~= "rival" then
				for n = 0, 3 do
					local hub = 1 + (preferred[i] - 1 + n) % 4
					local buyer = pacts.list[hubs[hub]]
					if
						E.unlocked(t, hub)
						and (
							not buyer
							or (
								pacts.standing(t.allies, buyer.key) ~= "rival"
								and pacts.standing(i, buyer.key) ~= "rival"
							)
						)
					then
						table.insert(
							available,
							{ crew = i, hub = hub, cargo = demand[i], premium = if E.trust(t, i) == 3 then 5 else 3 }
						)
						break
					end
				end
			end
		end
		return if #available == 0 then nil else available[1 + (day - 1) % #available]
	end
	local function victoryAid(t)
		local aid = 0
		for i, crew in pacts.list do
			if E.trust(t, i) == 3 and pacts.standing(t.allies, crew.key) ~= "rival" then
				aid += 1
			end
		end
		return aid
	end
	local markets = { "Last Exit", "Wattz", "Sinkhole", "Dead Letter" }
	local products = { "Goods", "Water", "Ore" }
	-- Trust changes can rotate today's buyer even when a different district
	-- receives the goods. Compare the route, cargo and price before spending.
	function E.reliefImpact(t, index, day)
		local trust = E.trust(t, index)
		if not pacts.list[index] or not marked(t.cleared, index)
			or pacts.standing(t.allies, pacts.list[index].key) == "rival" then
			return ""
		end
		local current = E.order(t, day)
		local changes = {}
		local function preview(change, action)
			local nextTrust = trust + change
			local proposed = table.clone(t)
			proposed.rapport = bit32.replace(t.rapport or 0, (nextTrust - 1) % 4, 2 * (index - 1), 2)
			local order = E.order(proposed, day)
			local details = {}
			if trust == 3 or nextTrust == 3 then
				table.insert(details, if nextTrust == 3 then "+1 hull per win" else "-1 hull per win")
			end
			local same = current and order and current.hub == order.hub and current.cargo == order.cargo
			if current and not same then
				table.insert(details, products[current.cargo] .. " to " .. markets[current.hub] .. " bonus ends")
			end
			if order and (not same or current.premium ~= order.premium) then
				table.insert(details, products[order.cargo] .. " to " .. markets[order.hub] .. " +" .. order.premium .. " Caps")
			end
			if #details > 0 then
				table.insert(changes, action .. " / " .. table.concat(details, ", "))
			end
		end
		if trust < 3 then
			preview(1, "Send goods")
		end
		if trust >= 2 then
			preview(-2, "Call repairs")
		end
		return table.concat(changes, "\n")
	end
	-- Compare actual benefits rather than counting rivals. A second sponsor
	-- can preserve a price, and a new visitor can offer the same terms.
	function E.pactImpact(t, index, day)
		if not pacts.can(t.allies, index) or t.rapport == 0 then
			return ""
		end
		local proposed = table.clone(t)
		proposed.allies = t.allies * 10 + index
		local changes = {}
		local lost = victoryAid(t) - victoryAid(proposed)
		if lost > 0 then
			table.insert(changes, "Trust repairs -" .. lost .. " hull per win")
		end
		for hub, market in markets do
			if E.counterOffer(proposed, hub).price > E.counterOffer(t, hub).price then
				table.insert(changes, market .. " counter +1 Cap")
			end
		end
		local current = E.order(t, day)
		if current then
			local replacement = E.order(proposed, day)
			local same = replacement and current.cargo == replacement.cargo and current.hub == replacement.hub
			local loss = current.premium - (if same then replacement.premium else 0)
			if loss > 0 then
				local route = products[current.cargo] .. " to " .. markets[current.hub]
				table.insert(changes, route .. " bonus -" .. loss .. " Caps on new loads today")
			end
		end
		return table.concat(changes, " / ")
	end
	-- The buyer depends only on the open routes and day. Moving a guard
	-- changes whether the crew qualifies, never which buyer is paying.
	function E.jackpotHub(t, day, effects)
		if day < 3 or not (effects or pacts.effects(t.allies)).jackpot then
			return 0
		end
		local buyers = {}
		for hub = 1, #hubs do
			if E.unlocked(t, hub) then
				table.insert(buyers, hub)
			end
		end
		return if #buyers == 0 then 0 else buyers[1 + (day - 3) % #buyers]
	end
	-- All three onward routes pass through the Last Exit junction. Clearing the
	-- crossing protects those loads, without counting the local buyer twice.
	-- Drivers past the one a caravan needs each add 10% to new freight quotes,
	-- capped at +30%. Added to the pact and charter margin, never multiplied.
	function E.dispatchBonus(t)
		return 0.10 * math.clamp(t.drivers - 1, 0, 3)
	end
	function E.terms(t, hub, day, effects, visit)
		local bonus = effects or pacts.effects(t.allies)
		local crossing = if hub and hub ~= 1 and E.unlocked(t, 1) then 1 else 0
		local relay = if t.phantomPlan == 1 then 1 else 0
		local safety = math.min(4, crossing + relay + t.drivers + bonus.escort + math.floor(t.militia / 2))
		-- Use the saved day so reloading cannot reroll the buyer. The contract
		-- stores the final quote, even if the crew survives a siege in transit.
		local jackpot = safety >= 3 and hub ~= 0 and hub == E.jackpotHub(t, day, bonus)
		-- A dust front crosses one buyer's road each day after the first win.
		-- Escort strength only affects new quotes. Departed trucks keep their manifest.
		local order = if visit ~= nil then visit elseif hub then E.order(t, day) else nil
		local dust = day >= 2 and t.detourDay ~= day and hub == 1 + (day - 2) % 4 and E.unlocked(t, hub)
		return {
			order = if order and order.hub == hub then order else nil,
			priority = hub == 2 and t.wattzPlan == 2 and t.wattzOrders > 0,
			dust = dust,
			delay = if dust and safety < 2 then 20 else 0,
			safety = safety,
			jackpot = jackpot,
			price = (bonus.price + E.dispatchBonus(t)) * (0.70 + 0.1 * safety) * (if jackpot then 1.5 else 1),
			water = if bonus.buyout then 1.5 else 1,
			speed = bonus.speed,
		}
	end
	-- The installed kit is locked while freight is out. This makes the
	-- manifest quantity deterministic even across a host change.
	function E.units(t, manual, cargo)
		return if manual and (cargo or 1) == 1 and t.engine == 2 then 2 else 1
	end
	function E.quote(t, dist, manual, cargo, terms)
		local deal = terms or E.terms(t, nil, 1)
		local cargoRate = rate[cargo or 1] * (if cargo == 2 then deal.water else 1)
		local value = math.floor((8 + dist / 600) * cargoRate * deal.price * (if manual then 1.65 else 1))
		-- Flat caps come after all price multipliers, including the manual bonus.
		if deal.order and deal.order.cargo == (cargo or 1) then
			value += deal.order.premium
		end
		-- Only the driving leg changes. A departed caravan keeps its saved ETA.
		local lane = if not manual and t.loopPlan == 1 then 1.2 else 1
		local travel = math.ceil(dist * 2 / (45 * deal.speed * (if t.engine == 1 then 1.12 else 1) * lane))
		local premium = if deal.priority and (cargo or 1) == 1 then 8 else 0
		if cargo == 2 and t.sinkholePlan == 1 then
			premium += 4
		end
		return value * E.units(t, manual, cargo) + premium, travel + (if manual then 0 else deal.delay or 0)
	end
	local function close(t)
		t.wattzTicket = false
		t.freight, t.truck, t.eta, t.payout, t.trip, t.cargo = 0, 0, 0, 0, 0, 0
	end
	local function deliver(t)
		local price = math.min(t.payout, 999999 - t.caps)
		if t.wattzTicket then
			t.wattzOrders -= 1
		end
		replenish(t, t.freight)
		replenish(t, campCounter.medkits)
		t.caps += price
		close(t)
		return price
	end
	-- Inverse of floor(hands * production + 0.5) + reactor. Use the same
	-- threshold both when charging for the last shelf and after a reload.
	local function handsFor(batch, reactor, production)
		return math.max(1, math.ceil((batch - reactor - 0.5) / production))
	end
	-- The paid batch and remaining time are already in all workshop saves.
	-- Derive the crew required to finish it at today's productivity.
	function E.line(t, bonus)
		if t.shift == 0 then
			return nil, 0, nil, 0
		end
		bonus = bonus or pacts.effects(t.allies)
		local hands = handsFor(t.batch, t.reactor, bonus.production)
		local stage = if t.shift > 6 then "Sorting" elseif t.shift > 2 then "Processing" else "Packing"
		local blocked
		-- Charter hands count as workers for shift output, never as robot actors.
		local short = math.max(0, hands - t.workers - bonus.robots - (bonus.hands or 0))
		if short > 0 then
			blocked = if short == 1 then "Need 1 more hand" else "Need " .. short .. " more hands"
		elseif t.shift <= 2 and t.goods + t.batch > 999 then
			blocked = "Ship goods to free storage"
		end
		return stage, hands, blocked, short
	end
	local function progress(t, remaining)
		t.shift = remaining
		if remaining == 0 then
			t.goods = math.min(999, t.goods + t.batch)
			t.ammo = math.min(999, t.ammo + 3 * t.batch)
			t.batch = 0
		end
	end

	-- Only the station currently holding a paid batch can advance it. Moving
	-- to the next stage invalidates a simultaneous second interaction.
	local afterStage = { Sorting = 6, Processing = 2, Packing = 0 }
	function E.assist(t, station)
		local stage, _, blocked = E.line(t)
		if not stage or stage ~= station or blocked then
			return false
		end
		progress(t, afterStage[stage])
		return true
	end

	function E.step(t)
		if t.recovery > 0 then
			t.recovery -= 1
			if t.recovery == 0 then
				t.injured = 0
			end
		end
		local _, _, paused = E.line(t)
		if t.shift > 0 and not paused then
			progress(t, t.shift - 1)
		end
		if t.eta > 0 then
			t.eta -= 1
			if t.eta == 0 then
				return deliver(t)
			end
		end
		return nil
	end
	-- The desk quotes the same batch the server will accept. Recheck at click time
	-- since a second player can spend scrap or reassign a hand in the meantime.
	function E.shiftCost(t, hands)
		return 2 * hands - (if hands > 0 and t.perdidoPlan == 1 then 1 else 0)
	end
	function E.previewShift(t, state, bonus, workers)
		if t.shift > 0 then
			return 0, t.batch, "Shift already running"
		end
		if t.goods >= 999 then
			return 0, 0, "Ship goods to free storage"
		end
		local hands = (workers or t.workers) + bonus.robots + (bonus.hands or 0)
		if hands == 0 then
			return 0, 0, "Assign a worker first"
		end
		local minimum = E.shiftCost(t, 1)
		if state.scrap < minimum then
			return 0, 0, "Bring " .. minimum .. " scrap to start"
		end
		local affordable = 1 + math.floor((state.scrap - minimum) / 2)
		local room = 999 - t.goods
		-- Use the same rounded yield threshold as E.line. Even a reactor
		-- needs one hand, but extra hands cannot fill an already full shelf.
		local toFill = handsFor(room, t.reactor, bonus.production)
		local count = math.min(hands, affordable, toFill)
		local batch = math.min(room, math.floor(count * bonus.production + 0.5) + t.reactor)
		return E.shiftCost(t, count), batch, nil
	end

	local posts = { "workers", "militia", "drivers" }
	local function assign(t, state, role, delta, returning)
		if delta ~= 1 and delta ~= -1 then
			return false
		end
		if state.remaining > 0 or (role == "drivers" and t.eta > 0) then
			return false, "Shift in progress"
		end
		if delta == 1 and E.free(t) + returning <= 0 then
			return false, "Reassign or recruit a settler"
		end
		if t[role] + delta < 0 or t[role] + delta > 4 then
			return false, "Role limit"
		end
		t[role] += delta
		return true
	end

	local kits = { "Engine", "Hauler", "Suspension" }
	function E.transferAmount(t, state, storing)
		return if storing
			then math.min(5, state.scrap, 30 - t.reserve)
			else math.min(5, t.reserve, 999999 - state.scrap)
	end

	function E.work(t, state, action, index, distances, car, zone, cargo)
		if action == "engine" or action == "fitKit" then
			local target = if action == "engine" then 1 else index
			if not kits[target] then
				return false, "Unknown fleet kit"
			end
			if t.freight ~= 0 then
				return false, "Finish or unload freight first"
			end
			if state.remaining > 0 then
				return false, "Garage closed during siege"
			end
			if target == t.engine or (action == "engine" and t.engine ~= 0) then
				return false, "Kit already installed"
			end
			local cost = E.kitCost(t)
			if t.caps < cost then
				return false, E.shortfall(cost - t.caps)
			end
			t.caps -= cost
			t.engine = target
			return true, kits[target] .. " installed / " .. cost .. " caps"
		elseif action == "sell" then
			if t.freight == 0 or t.truck == 0 or t.truck ~= car or t.freight ~= zone then
				return false, "Park the loaded pickup at its buyer"
			end
			return true, "Delivered  +" .. deliver(t) .. " caps"
		elseif action == "dispatch" or action == "load" then
			if t.freight ~= 0 then
				return false, "One shipment is already out"
			end
			if not E.unlocked(t, index) then
				return false, "Clear the buyer's route first"
			end
			cargo = cargo or 1
			local units = E.units(t, action == "load", cargo)
			if not rate[cargo] then
				return false
			elseif cargo == 1 and t.goods < units then
				if t.shift > 0 then
					local stage, _, blocked = E.line(t)
					if blocked then
						return false, stage .. " paused / " .. blocked
					elseif t.goods + t.batch >= units then
						return false, stage .. " / Goods ready in " .. t.shift .. "s"
					end
				end
				return false, if units == 2 then "Hauler needs 2 goods" else "Refine scrap first"
			elseif cargo == 2 and (t.water <= t.population or state.scrap == 0) then
				return false, "Need spare water capacity and 1 scrap"
			elseif cargo == 3 and t.ore == 0 then
				return false, "Recover ore at Rust-Maw or Copper Breaks"
			end
			local manual = action == "load"
			if manual and (not car or zone ~= 0) then
				return false, "Park a pickup at Strawn loading"
			end
			if not manual and t.drivers == 0 then
				return false, "Assign a driver first"
			end
			local terms = E.terms(t, index, E.day(state))
			local amount, seconds = E.quote(t, distances[index], manual, cargo, terms)
			if t.caps + amount > 999999 then
				return false, "Spend Caps before shipping"
			end
			t.wattzTicket = terms.priority and cargo == 1
			t.cargo = cargo
			if cargo == 1 then
				t.goods -= units
			elseif cargo == 2 then
				state.scrap -= 1
			else
				t.ore -= 1
			end
			t.freight, t.truck, t.eta, t.payout =
				index, if manual then car else 0, if manual then 0 else seconds, amount
			t.trip = t.eta
			return true, if manual then "Loaded  /  " .. amount .. " caps on delivery" else "Caravan dispatched"
		elseif action == "cancel" then
			if t.freight == 0 then
				return false, "No shipment"
			end
			-- Only cancel a physical delivery back at the loading point.
			if t.truck == 0 or t.truck ~= car or zone ~= 0 then
				return false, "Return the loaded truck to Strawn"
			end
			if t.cargo == 1 then
				local units = E.units(t, true, t.cargo)
				if t.goods + units > 999 then
					return false, "Free room for " .. units .. " goods before unloading"
				end
				t.goods += units
			elseif t.cargo == 2 then
				if state.scrap >= 999999 then
					return false, "Free room for 1 scrap before unloading"
				end
				state.scrap += 1
			else
				if t.ore >= 999 then
					return false, "Free room for 1 ore before unloading"
				end
				t.ore += 1
			end
			close(t)
			return true, "Unloaded at Strawn"
		elseif action == "coverShift" then
			-- No unassigned interval between the two jobs. A second player
			-- requesting the same last vacancy must leave the source untouched.
			local _, _, _, short = E.line(t)
			if short == 0 then
				return false, "No workshop vacancy"
			end
			if index == 1 then
				return assign(t, state, "workers", 1, 0)
			end
			local source = if index == 2 then "militia" elseif index == 3 then "drivers" else nil
			if not source or t[source] < 1 then
				return false, "Select a staffed post"
			end
			if source == "drivers" and t.eta > 0 then
				return false, "Caravan on the road"
			end
			local ok, message = assign(t, state, "workers", 1, 1)
			if not ok then
				return false, message
			end
			t[source] -= 1
			return true, nil, source
		elseif action == "workers" or action == "drivers" or action == "militia" then
			return assign(t, state, action, index, 0)
		elseif action == "locker" then
			if state.remaining > 0 then
				return false, "Finish the siege first"
			end
			local site = E.destination(t, action, index)
			if not site or state.scrap < 3 then
				return false, if site then "Need 3 scrap" else "Choose an available locker site"
			end
			setLayout(t, E.layout(t) + 2 ^ (site - 1))
			state.scrap -= 3
			return true, "Reserve locker built / 30 scrap capacity"
		elseif action == "deposit" or action == "withdraw" then
			if E.locker(t) == 0 then
				return false, "Build a reserve locker first"
			end
			local storing = action == "deposit"
			local amount = E.transferAmount(t, state, storing)
			if amount <= 0 then
				if storing then
					return false, if t.reserve >= 30 then "Locker full" else "No scrap to store"
				end
				return false, if t.reserve == 0 then "Locker empty" else "Camp scrap full"
			end
			local delta = if storing then amount else -amount
			state.scrap -= delta
			t.reserve += delta
			return true,
				(if storing then "Stored " else "Withdrew ") .. amount .. " scrap / " .. t.reserve .. " in reserve"
		elseif action == "moveSite" then
			if state.remaining > 0 then
				return false, "Finish the siege first"
			end
			local to, from = E.destination(t, action, index)
			if not to then
				return false, "Choose an occupied site and an empty site of the same type"
			end
			setLayout(t, E.layout(t) - 2 ^ (from - 1) + 2 ^ (to - 1))
			return true, "Moved to site " .. to
		elseif action == "housing" or action == "water" or action == "recruit" then
			local cost = if action == "housing" then 4 elseif action == "water" then 3 else 2
			if state.scrap < cost then
				return false, "Need " .. cost .. " scrap"
			end
			if action == "recruit" then
				if t.population >= math.min(t.housing, t.water) then
					return false, "Need both water and housing"
				end
				t.population += 1
			elseif t[action] >= 12 then
				return false, "Capacity reached"
			else
				if state.remaining > 0 then
					return false, "Finish the siege first"
				end
				local to = E.destination(t, action, index)
				if not to then
					return false, "Choose an empty site"
				end
				local mask = E.layout(t) + 2 ^ (to - 1)
				t[action] += 3
				setLayout(t, mask)
				settleWebb(t)
			end
			state.scrap -= cost
		elseif action == "munitions" then
			-- Only finished stock can be diverted. A shift or loaded vehicle
			-- already owns its batch, and a full pack must fit before charging.
			if t.goods < 1 then
				return false, "Refine a good before converting it"
			end
			if t.ammo + E.ammoPerGood > 999 then
				return false, "Not enough ammo storage"
			end
			t.goods -= 1
			t.ammo += E.ammoPerGood
			return true, "Converted 1 good to " .. E.ammoPerGood .. " ammo"
		elseif action == "refine" then
			local bonus = pacts.effects(t.allies)
			local cost, batch, blocker = E.previewShift(t, state, bonus)
			if blocker then
				return false, blocker
			end
			-- Repeat orders carry a ceiling in hands, never a client price.
			if index ~= nil and cost > E.shiftCost(t, index) then
				return false, "Workshop cost rose above the order limit"
			end
			state.scrap -= cost
			t.batch = batch
			t.shift = E.shiftSeconds(t, bonus)
		elseif action == "recover" or action == "recoverTo" or action == "buyCare" then
			local paid = action == "buyCare"
			if t.injured == 0 then
				return false, "No injured residents"
			elseif paid then
				if t.medkits > 0 then
					return false, "Use the camp medkit first"
				elseif E.stock(t, campCounter.medkits) == 0 then
					return false, "Sold out / Deliver freight or win a siege"
				elseif t.caps < E.carePrice then
					return false, E.shortfall(E.carePrice - t.caps)
				end
			elseif t.medkits == 0 then
				return false, "Need a kit and an injured settler"
			end
			-- Validate the destination before taking any shared supplies.
			if action == "recoverTo" or (paid and index ~= nil) then
				local role = posts[index]
				if not role then
					return false, "Unknown post"
				end
				-- The treated resident fills the post without consuming a free hand.
				local ok, reason = assign(t, state, role, 1, 1)
				if not ok then
					return false, reason
				end
			end
			if paid then
				sellOne(t, campCounter.medkits)
				t.caps -= E.carePrice
			else
				t.medkits -= 1
			end
			t.injured -= 1
			if t.injured == 0 then
				t.recovery = 0
			end
			if paid then
				return true, "Treated / " .. E.carePrice .. " Caps spent / " .. t.caps .. " left"
			end
		elseif costs[action] then
			local counter = campCounter[action]
			if counter and E.stock(t, counter) == 0 then
				return false,
					if action == "medkits"
						then "Sold out / Deliver freight or win a siege"
						else "Support unavailable until a siege win"
			end
			if t[action] >= (if action == "medkits" then 9 else 1) then
				return false, "Already stocked"
			end
			if t.caps < costs[action] then
				return false, "Sell goods for caps"
			end
			if counter then
				sellOne(t, counter)
			end
			t.caps -= costs[action]
			t[action] += 1
		else
			return false
		end
		return true
	end
	function E.damage(t, amount)
		local e = pacts.effects(t.allies)
		local reserve = if t.perdidoPlan == 2 then 1 + t.reactor else 0
		local exposed = math.max(1, math.ceil((amount - 2 * t.reactor - t.militia) / e.defense))
		local protected = math.min(reserve, exposed - 1)
		return exposed - protected, protected
	end
	-- The siege controller owns the once-per-wave limit. Recheck staffing
	-- at completion so injured residents no longer count toward repairs.
	function E.patchCrew(t, state)
		return math.clamp(math.min(t.militia, state.barricades), 0, 4)
	end
	function E.fieldPatch(t, state)
		if state.remaining <= 0 or state.hull < 1 or state.hull > 50 then
			return 0
		end
		local gain = 2 * E.patchCrew(t, state)
		state.hull += gain
		return gain
	end
	function E.breach(t, wounds)
		-- A staffed infirmary absorbs the first wound. Keep the last hand
		-- available and never strand a caravan without a driver.
		if wounds <= pacts.effects(t.allies).medics or t.population <= t.injured + 1 then
			return
		end
		if E.free(t) == 0 then
			if t.workers > 0 then
				t.workers -= 1
			elseif t.militia > 0 then
				t.militia -= 1
			elseif t.drivers > 1 or t.eta == 0 then
				t.drivers -= 1
			else
				return
			end
		end
		t.injured += 1
		t.recovery = if t.dressingPlan == 1 then 45 else 75
	end
	function E.victory(t, s)
		if t.webbPlan == 1 and t.webbWaiting > 0 then
			s.scrap = math.min(999999, s.scrap + t.webbWaiting)
		end
		if t.dressingPlan == 2 and t.injured > 0 then
			t.injured -= 1
			if t.injured == 0 then
				t.recovery = 0
			end
		end
		-- Reset only Strawn's two counters. Districts need a real delivery.
		t.sold = bit32.band(t.sold, 255)
		local e = pacts.effects(t.allies)
		t.xp = math.min(7, t.xp + 2)
		local cistern = if t.sinkholePlan == 2 then 1 else 0
		t.population = math.min(t.population + e.arrivals + cistern, t.housing, t.water)
		s.hull = math.min(100, s.hull + t.militia * E.guardRepair + e.medics * 3 + victoryAid(t))
	end
	return E
end
