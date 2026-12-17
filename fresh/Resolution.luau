-- Wave 50 resolution and Endless Watch. Nothing here is saved: a camp that
-- loads at wave 50 or higher already counts as held, so STR1 is unchanged.
local Resolution = {}
Resolution.final = 50
Resolution.buff = { payout = 0.15, armor = 1 }

-- Wave fifty cleared and no attackers left. Also true for any loaded save at
-- fifty or beyond, since the camp only reaches that count by clearing the wave.
function Resolution.held(wave, remaining)
	return wave >= Resolution.final and remaining == 0
end

-- The card shows once per run to fifty. A restore or wipe below fifty
-- re-arms it; mid-wave fifty and later waves leave it as it was.
function Resolution.sent(sent, wave)
	if wave < Resolution.final then
		return nil
	end
	return sent
end

-- Per-key cooldown for the victory code. `allow` records the use.
function Resolution.limiter(clock, seconds)
	local last = setmetatable({}, { __mode = "k" })
	return function(key)
		local now = clock()
		if last[key] and now - last[key] < seconds then
			return false
		end
		last[key] = now
		return true
	end
end
Resolution.codeCooldown = 5

function Resolution.endless(wave)
	return wave >= Resolution.final
end

-- Prompt text for the pump once the finale is cleared.
function Resolution.pump(wave)
	return string.format("Start Endless Wave %d", wave + 1)
end

function Resolution.banner(wave)
	return string.format("ENDLESS WATCH · WAVE %d", wave)
end

local charterLines = {
	Settlers = "The benches never went cold and every hand in the ledger has a bunk.",
	Raiders = "What fell at the wire got stripped and sold before the dust settled.",
	Pilgrims = "The wire held steady and the crew walked off the wall on their own legs.",
	Traders = "The waybills balanced and the spur ran fat with freight.",
	Soldiers = "The firing lines held and the gates took every hit the plains could throw.",
}

-- Three short lines: the victory, the charter, the paper on the post.
function Resolution.epilogue(charter, pacts)
	local names = pacts or {}
	local lines = {
		"Fifty watches and the roundhouse lamps never went dark. Bullhorn's banner is rags; Strawn owns the main line.",
		charterLines[charter or ""] or "No charter on file, and the line held anyway.",
	}
	if #names > 0 then
		table.insert(lines, string.format("The post lists %s. Their paper is good on the spur.", table.concat(names, ", ")))
	else
		table.insert(lines, "No faction paper on the post. Strawn answers to its own bell.")
	end
	return lines
end

-- Survival tally for the card. All fields are optional and default to zero.
function Resolution.tally(input)
	local function num(v)
		return if type(v) == "number" then v else 0
	end
	return {
		waves = num(input.wave),
		checkpoints = num(input.checkpoints),
		gates = math.clamp(num(input.gates), 0, 4),
		workforce = num(input.workers),
		goods = num(input.goods),
		charter = input.charter or "None",
		pacts = input.pacts or {},
	}
end

function Resolution.summary(tally)
	return string.format(
		"%d waves held · %d checkpoints used · %d/4 gates · %d hands · %d goods",
		tally.waves,
		tally.checkpoints,
		tally.gates,
		tally.workforce,
		tally.goods
	)
end

-- Boneyard milestone paid for Scrapjaw at wave 30.
Resolution.scrapjaw = { scrap = 12, caps = 35 }

return Resolution
