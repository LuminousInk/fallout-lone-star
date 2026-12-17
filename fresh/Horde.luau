-- A wave owns a finite roster. Queued attackers count toward the camp total
-- but cost no models or terrain queries until their group enters the field.
local Horde = {}
local profiles = {
	Scrapper = { hp = 2, scale = 1.23, pace = 1, clan = "Ironhides" },
	Runner = { hp = 1, scale = 1.12, pace = 1.25, clan = "Dog Boys" },
	Brute = { hp = 4, scale = 1.46, pace = 0.88, clan = "Tank Rats" },
	Wrecker = { hp = 3, scale = 1.34, pace = 0.97, clan = "Stampede" },
	Colossus = { hp = 8, scale = 1.86, pace = 0.75, clan = "Tank Rats" },
	Scrapjaw = { hp = 12, scale = 2, pace = 0.74, clan = "Boss" },
	Bullhorn = { hp = 16, scale = 2.15, pace = 0.67, clan = "Boss" },
}
local clans = { "Brute", "Wrecker", "Runner" }
local offsets = { 0, -6, 6, 3 }
local function before(a, b)
	return if a.at == b.at then a.index < b.index else a.at < b.at
end
-- Bullhorn calls the last rank in two steps: Tank Rats at 75% of his health,
-- then Stampede and Dog Boys together at 40%. A boss that dies first calls
-- whatever is left. A missed threshold only delays the reserve until the boss
-- reaches the gate. Each reserve is released once. No extra reward slots.
Horde.reserve = { 0.75, 0.40, 0.40 }
-- hp is in the boss's base hits, so a crew-scaled boss passes health * base / max.
-- Returns the last clan released and every clan released by this call, in order.
function Horde.call(queue, hp, clock)
	local changed
	local released = {}
	for _, p in queue do
		if p.threshold and hp <= p.threshold then
			p.at = math.min(p.at, clock)
			p.threshold = nil
			changed = p.clan
			table.insert(released, p.clan)
		end
	end
	if changed then
		table.sort(queue, before)
	end
	return changed, released
end
function Horde.plan(approach, wave, party, total, warning)
	local roster = {}
	local pace = 6.6 + math.min(3, wave * 0.25)
	local lead = (wave - 1) % 3
	local gap = if party == 1 then 9 elseif party == 2 then 5 else 0
	for i = 1, total do
		local rank = math.floor((i - 1) / 3)
		local slot = (i - 1) % 3
		local lane = approach.lanes[(slot + lead) % 3 + 1]
		local reserve = wave == 50 and rank == 3
		local role = "Scrapper"
		if reserve then
			role = clans[slot + 1]
		elseif wave == 50 and i == 1 then
			role = "Bullhorn"
		elseif wave ~= 50 and wave % 5 == 0 and i == total then
			role = if wave == 30 then "Scrapjaw" else "Colossus"
		elseif wave >= 4 and slot == 2 and rank % 2 == 1 then
			role = "Wrecker"
		elseif wave >= 3 and slot == 0 and rank % 2 == 1 then
			role = "Brute"
		elseif wave >= 2 and slot == 1 and rank % 2 == 0 then
			role = "Runner"
		end
		local profile = profiles[role]
		local speed = pace * profile.pace
		-- Ranks past the fourth (waves over twelve attackers) reuse the rear
		-- rank's lane position and offset. Their delay comes from `at`.
		local distance = lane.range + math.min(rank, 3) * 5
		-- Space the predicted breaches, accounting for faster runners and the
		-- shorter southern route, rather than making every gate arrive together.
		local travel = (distance - approach.breach) / speed
		local target = (approach.lanes[1].range - approach.breach) / pace
			+ slot * gap
			+ rank * (if party == 1 then 5 else 3)
		local at = if reserve then 41 + slot else math.max(rank * 2, target - travel)
		table.insert(roster, {
			index = i,
			threshold = if reserve then profiles.Bullhorn.hp * Horde.reserve[slot + 1] else nil,
			clan = profile.clan,
			lane = lane,
			offset = offsets[math.min(rank, 3) + 1],
			distance = distance,
			role = role,
			hp = profile.hp,
			scale = profile.scale,
			speed = speed,
			at = at + (warning or 0),
			ready = 0,
			stun = 0,
			swipe = 0,
		})
	end
	table.sort(roster, before)
	return roster
end
-- Endless Watch: every tenth wave past fifty brings Scrapjaw back in place of
-- the mini-boss. Opt-in so the tested planner for waves 1-60 stays as it was.
function Horde.rematch(roster, wave)
	if wave <= 50 or wave % 10 ~= 0 then
		return false
	end
	local profile = profiles.Scrapjaw
	for _, unit in roster do
		if unit.role == "Colossus" then
			unit.role, unit.clan = "Scrapjaw", profile.clan
			unit.hp, unit.scale = profile.hp, profile.scale
			unit.speed = unit.speed / profiles.Colossus.pace * profile.pace
			return true
		end
	end
	return false
end
function Horde.forecast(lane, breach, enemies, queue, elapsed)
	local total, eta, active = 0, math.huge, 0
	for _, p in enemies do
		if p.lane == lane then
			total += 1
			active += 1
			eta = math.min(eta, (p.distance - breach) / p.speed)
		end
	end
	for _, p in queue do
		if p.lane == lane then
			total += 1
			eta = math.min(eta, math.max(0, p.at - elapsed) + (p.distance - breach) / p.speed)
		end
	end
	return total, if total == 0 then 0 else math.max(1, math.ceil(eta)), active
end
-- Preview the same finite roster used by the pump, without starting a wave
-- or mutating the checkpoint. Reserve calls and stuns may change later ETAs.
function Horde.briefing(approach, round, state, party, warning)
	local preview = table.clone(state)
	if not round.begin(preview, party) then
		return nil
	end
	local roster = Horde.plan(approach, preview.wave, party, preview.remaining, warning)
	local lanes = {}
	for _, lane in approach.lanes do
		local count, eta = Horde.forecast(lane, approach.breach, {}, roster, 0)
		local lead
		for _, unit in roster do
			if unit.lane == lane and (not lead or unit.hp > lead.hp) then
				lead = unit
			end
		end
		lanes[lane.name] = {
			count = count,
			eta = eta,
			role = lead and lead.role,
			bonus = round.cover(state, lane.name),
		}
	end
	return { wave = preview.wave, total = preview.remaining, lanes = lanes }
end
return Horde
