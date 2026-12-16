--!strict
local Round = {}
local MAX_SAVED_WAVE = 99999
export type State = { scrap: number, wave: number, barricades: number, remaining: number, hull: number }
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
function Round.build(s: State)
	if s.scrap < 3 or s.barricades >= 4 then
		return false
	end
	s.scrap -= 3
	s.barricades += 1
	return true
end
function Round.begin(s: State, n: number)
	if s.remaining > 0 or n < 1 or n > 4 then
		return false
	end
	s.wave += 1
	s.remaining = math.min(12, 2 + n + math.floor(s.wave / 2))
	return true
end
-- Keep the same compact camp save. Role bonuses apply only while resolving a wave.
local pressure: { [string]: number } = { Wrecker = 7, Colossus = 10, Bullhorn = 18 }
local salvage: { [string]: number } = { Brute = 2, Wrecker = 2, Colossus = 4, Bullhorn = 8 }
function Round.damage(s: State, role: string?)
	return math.min(s.hull, 18 + (pressure[role or ""] or 0) - 3 * s.barricades)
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
	if s.hull == 0 then
		s.remaining = 0
		s.wave = 0
		s.hull = 100
		s.barricades = 0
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
	current.hull, current.remaining = loaded.hull, loaded.remaining
end
return Round
