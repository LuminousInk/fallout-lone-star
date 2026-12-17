-- First Watch beats and the "next upgrade" advisor. Pure functions over the
-- camp numbers the server already replicates, so every client reads the
-- same answer and a restored save simply lands further along.
local NextStep = {}

NextStep.beats = {
	"Sign on at the Charter Board (pick billet & doctrine)",
	"Pull 3 Scrap from yard crates (30s caches)",
	"Hang your first gate at Workshop (3 Scrap)",
	"Post a hand at Workforce or sound Wave 1 at the Pump",
	"Spend your take: Enterprise bench, Freight run, or Pact",
}
NextStep.gates = { "SOUTH GATE", "EAST GATE", "WEST GATE", "SE FENCE" }

local function num(v)
	return if type(v) == "number" then v else 0
end

-- Settlers not yet on a post. Matches Enterprise.free.
function NextStep.free(s)
	return math.max(0, num(s.population) - num(s.workers) - num(s.militia) - num(s.drivers) - num(s.injured))
end

-- Beat the crew is on, 2 through 5, or nil once the strip should collapse.
-- Beat 1 belongs to the player (no trade yet) and is decided by the client.
function NextStep.beat(s)
	if num(s.wave) >= 2 or s.won then
		return nil
	end
	if num(s.gates) == 0 and num(s.wave) == 0 then
		return if num(s.scrap) < 3 then 2 else 3
	end
	local started = num(s.workers) > 0 or num(s.wave) >= 1 or num(s.remaining) > 0
	if not started then
		return 4
	end
	local spent = num(s.allies) > 0 or num(s.sold) > 0 or num(s.freight) > 0 or num(s.shift) > 0
	return if spent then nil else 5
end

-- "2/5 · Pull 3 Scrap..." for the given beat. Nil past the last one.
function NextStep.line(beat)
	local text = NextStep.beats[beat or 0]
	return if text then string.format("%d/5 · %s", beat, text) else nil
end

-- One short sentence and the reason, in priority order.
-- state: scrap, caps, hull, gates, wave, remaining, population, workers,
-- militia, drivers, injured, nextCost (caps), nextName.
function NextStep.recommend(s)
	local scrap, gates, hull = num(s.scrap), num(s.gates), num(s.hull)
	if num(s.remaining) > 0 then
		return "defend", "Hold the wire. Strip the field when the wave breaks."
	end
	if gates == 0 then
		if scrap >= 3 then
			return "gate", "Hang the SOUTH GATE at the Workshop (3 scrap)."
		end
		return "scrap", string.format("Short %d scrap for the first gate. Strip the yard crates.", 3 - scrap)
	end
	if hull < 65 then
		return "repair", string.format("Camp at %d%%. Patch the hull before the next wave.", hull)
	end
	if NextStep.free(s) > 0 then
		return "hand", string.format("%d settler idle. Post a hand at the Workforce desk.", NextStep.free(s))
	end
	if gates < 4 then
		local name = NextStep.gates[gates + 1] or "gate"
		if scrap >= 3 then
			return "gate", string.format("Next: %s (3 scrap).", name)
		end
		return "scrap", string.format("Next: %s. Short %d scrap.", name, 3 - scrap)
	end
	local cost = num(s.nextCost)
	if cost > 0 and s.nextName then
		local caps = num(s.caps)
		if caps >= cost then
			return "buy", string.format("%s is within reach (%d Caps).", s.nextName, cost)
		end
		return "caps", string.format("%s: short %d Caps.", s.nextName, cost - caps)
	end
	if num(s.wave) == 0 then
		-- The no-retry rule is the one surprise a new crew cannot undo, so say it once, up front.
		return "wave", "All four gates up. Start wave 1 at the Pump. A lost watch ends the run."
	end
	return "wave", string.format("All four gates up. Start wave %d at the Pump.", num(s.wave) + 1)
end

return NextStep
