--!strict
local Round = {}
local MAX_SAVED_WAVE = 99999
export type State = { scrap: number, wave: number, barricades: number, fenceMask: number?, remaining: number, hull: number }
function Round.new(): State
	return { scrap = 0, wave = 0, barricades = 0, remaining = 0, hull = 100 }
end
function Round.repair(s: State, cost: number, amount: number)
	if s.hull >= 100 or s.hull <= 0 or s.scrap < cost or cost <= 0 or amount <= 0 then
		return false
	end
	s.scrap -= cost
	s.hull = math.min(100, s.hull + amount)
	return true
end
-- Legacy camps filled SW, East, West, SE in order. Only other layouts need a mask.
local function layout(s: State): number
	return s.fenceMask or (2 ^ s.barricades - 1)
end
function Round.hasFence(s: State, site: number): boolean
	return bit32.btest(layout(s), 2 ^ (site - 1))
end
function Round.nextSite(s: State, after: number?): number?
	for step = 0, 3 do
		local site = ((after or 0) + step) % 4 + 1
		if not Round.hasFence(s, site) then
			return site
		end
	end
	return nil
end
function Round.build(s: State, requested: number?)
	-- A yard with no hull has fallen. Nothing is built on it.
	if s.hull <= 0 then
		return false
	end
	local site = requested or Round.nextSite(s)
	if not site or site % 1 ~= 0 or site < 1 or site > 4 or Round.hasFence(s, site) then
		return false
	end
	if s.scrap < 3 or s.barricades >= 4 then
		return false
	end
	local mask = layout(s) + 2 ^ (site - 1)
	s.scrap -= 3
	s.barricades += 1
	s.fenceMask = if mask == 2 ^ s.barricades - 1 then nil else mask
	return true
end
-- The default size is the original onboarding ramp, capped at twelve. Pacing
-- passes `size` for later waves. Saves never store it, so STR1 is unchanged.
function Round.begin(s: State, n: number, size: number?)
	-- A fallen yard (hull zero) never starts another wave.
	if s.remaining > 0 or s.hull <= 0 or n < 1 or n > 4 then
		return false
	end
	s.wave += 1
	s.remaining = if size then math.clamp(math.floor(size), 1, 60) else math.min(12, 2 + n + math.floor(s.wave / 2))
	return true
end
-- Keep the same compact camp save. Role bonuses apply only while resolving a wave.
local pressure: { [string]: number } = { Wrecker = 7, Colossus = 10, Bullhorn = 18, Scrapjaw = 14 }
local salvage: { [string]: number } = { Brute = 2, Wrecker = 2, Colossus = 4, Bullhorn = 8, Scrapjaw = 6 }
function Round.cover(s: State, lane: string?): number
	local protection = 0
	if lane == "South" then
		if Round.hasFence(s, 1) then
			protection += 1
		end
		if Round.hasFence(s, 4) then
			protection += 1
		end
	elseif (lane == "East" and Round.hasFence(s, 2)) or (lane == "West" and Round.hasFence(s, 3)) then
		protection += 2
	end
	return protection
end
-- Standing fences soak this much of a hit. Doctrine may add to it via `extra`.
function Round.protection(s: State, lane: string?): number
	return 3 * s.barricades + Round.cover(s, lane)
end
function Round.damage(s: State, role: string?, lane: string?, extra: number?)
	local protection = Round.protection(s, lane) + (extra or 0)
	local hit = 18 + (pressure[role or ""] or 0) - protection
	-- Doctrine armor can blunt a breach but never erase it.
	return math.min(s.hull, if extra and extra > 0 then math.max(1, hit) else hit)
end
function Round.resolve(s: State, breach: boolean, role: string?, mitigated: number?)
	if s.remaining <= 0 then
		return false
	end
	s.remaining -= 1
	if breach then
		s.hull -= mitigated or Round.damage(s, role)
	else
		s.scrap = math.min(999999, s.scrap + (salvage[role or ""] or 1))
	end
	if s.hull <= 0 then
		-- The yard fell. Wave zero is the loss signal; the hull stays at zero
		-- and nothing here ever grants a new one.
		s.remaining = 0
		s.wave = 0
		s.hull = 0
		s.barricades = 0
		s.fenceMask = nil
		return false
	end
	return s.remaining == 0
end
function Round.save(s: State)
	return string.format(
		"STR1-%d-%d-%d-%d",
		s.scrap,
		math.clamp(s.wave - (if s.remaining > 0 then 1 else 0), 0, MAX_SAVED_WAVE),
		s.barricades,
		s.hull
	)
end
function Round.load(code: string): State?
	local a, b, c, d = string.match(code, "^STR1%-(%d+)%-(%d+)%-(%d+)%-(%d+)$")
	if not a then
		return nil
	end
	local s = Round.new()
	s.scrap = tonumber(a) or -1
	s.wave = tonumber(b) or -1
	s.barricades = tonumber(c) or -1
	s.hull = tonumber(d) or -1
	if
		s.scrap < 0
		or s.scrap > 999999
		or s.wave < 0
		or s.wave > MAX_SAVED_WAVE
		or s.barricades < 0
		or s.barricades > 4
		or s.hull < 1
		or s.hull > 100
	then
		return nil
	end
	return s
end
function Round.restore(current: State, loaded: State)
	current.scrap, current.wave, current.barricades = loaded.scrap, loaded.wave, loaded.barricades
	current.fenceMask = loaded.fenceMask
	current.hull, current.remaining = loaded.hull, loaded.remaining
end
return Round
