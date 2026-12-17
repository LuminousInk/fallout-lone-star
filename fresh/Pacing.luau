-- Wave size, toughness and milestone text beyond the tested Round ramp.
-- Waves 1-9 keep the original onboarding count. Later waves grow through
-- tiers while at most Pacing.maxActive rigs stand in the field at once.
local Pacing = {}
Pacing.maxActive = 14
Pacing.scrapjaw = 30
Pacing.bullhorn = 50

local function early(wave, party)
	return 2 + party + math.floor(wave / 2)
end
-- { first wave, last wave, size at first, size at last }
local tiers = {
	{ 10, 19, 11, 15 },
	{ 20, 29, 15, 18 },
	{ 30, 49, 19, 22 },
}
-- Total attackers for the wave. Solo crews face up to three fewer in the
-- larger tiers; the rest of the difference comes from toughness.
function Pacing.budget(wave: number, party: number): number
	party = math.clamp(math.floor(party), 1, 4)
	if wave < 10 then
		return math.min(12, early(wave, party))
	end
	local size
	if wave >= Pacing.bullhorn then
		size = math.min(26, 22 + math.floor((wave - Pacing.bullhorn) / 5))
	else
		for _, t in tiers do
			if wave >= t[1] and wave <= t[2] then
				size = t[3] + math.floor((t[4] - t[3]) * (wave - t[1]) / (t[2] - t[1]))
				break
			end
		end
	end
	return (size or 22) - (4 - party)
end

-- Hits to stop one attacker. Party scaling starts at wave 10 so the first
-- watches stay forgiving; Endless Watch adds five percent per wave past 50.
function Pacing.toughness(hp: number, wave: number, party: number): number
	party = math.clamp(math.floor(party), 1, 4)
	local scale = 1
	if wave >= 10 then
		scale *= 1 + 0.18 * (party - 1)
	end
	if wave > Pacing.bullhorn then
		scale *= 1 + 0.05 * (wave - Pacing.bullhorn)
	end
	return math.max(hp, math.floor(hp * scale + 0.5))
end

-- A boss wave: Scrapjaw at 30, Bullhorn at 50, a rematch every tenth wave
-- after that and a mini-boss every fifth.
function Pacing.milestone(wave: number): string?
	if wave == Pacing.scrapjaw then
		return "Scrapjaw"
	elseif wave == Pacing.bullhorn then
		return "Bullhorn"
	elseif wave > Pacing.bullhorn and wave % 10 == 0 then
		return "Rematch"
	elseif wave % 5 == 0 then
		return "Colossus"
	end
	return nil
end

-- Dispatch line for the wave after `cleared`. Nil when nothing needs a warning.
function Pacing.threat(cleared: number): string?
	local nextWave = cleared + 1
	if nextWave >= 27 and nextWave <= 30 then
		local away = Pacing.scrapjaw - cleared
		if away <= 1 then
			return "NEXT: Wave 30 Scrapjaw. Heavy plate at the gate."
		end
		return string.format("NEXT: Wave %d Heavy Column (Scrapjaw in %d waves)", nextWave, away)
	elseif nextWave >= 47 and nextWave <= 50 then
		local away = Pacing.bullhorn - cleared
		if away <= 1 then
			return "NEXT: Wave 50 Bullhorn. Hold the main line."
		end
		return string.format("NEXT: Wave %d Iron Column (Bullhorn in %d waves)", nextWave, away)
	elseif nextWave > Pacing.bullhorn and Pacing.milestone(nextWave) == "Rematch" then
		return string.format("NEXT: Wave %d Rematch. Scrapjaw returns.", nextWave)
	elseif Pacing.milestone(nextWave) == "Colossus" then
		return string.format("NEXT: Wave %d Colossus", nextWave)
	end
	return nil
end

-- Rail-town voice for the dispatch card. `cleared` is the wave just held.
Pacing.voices = {
	warning = "Track iron's humming west of the cut. Scrapjaw's bringing heavy plate on Wave 30.",
	scrapjaw = "Scrapjaw's cold scrap on the ballast. Strip the plating — Bullhorn's main column marches at fifty.",
	bullhorn = "Fifty watches and the roundhouse lamps never went dark. Bullhorn's banner is rags; Strawn owns the main line.",
	endless = "Line's secure, ledger's square. Pull the lever if your crew wants overtime.",
	breach = "Perimeter buckled and the yard took fire. Roll back to the last watch slate, or clear the ash and start fresh.",
}
function Pacing.voice(cleared: number, held: boolean): string?
	if not held then
		return Pacing.voices.breach
	elseif cleared == Pacing.scrapjaw then
		return Pacing.voices.scrapjaw
	elseif cleared == Pacing.bullhorn then
		return Pacing.voices.bullhorn
	elseif cleared > Pacing.bullhorn then
		return Pacing.voices.endless
	elseif cleared >= 26 and cleared <= 28 then
		return Pacing.voices.warning
	end
	return nil
end

-- Drop-in for Round.begin that applies the budget. Shares the Round API so
-- Horde.briefing previews the same wave the pump will start.
function Pacing.wrap(round)
	return setmetatable({
		begin = function(state, party)
			return round.begin(state, party, Pacing.budget(state.wave + 1, party))
		end,
	}, { __index = round })
end

return Pacing
