-- After-action dispatch. The server builds one small table when a wave
-- resolves and fires it on DepotWaveReport. Clients only render it.
local WaveReport = {}

local function num(v)
	return if type(v) == "number" then v else 0
end

local function join(parts)
	local out = {}
	for _, part in parts do
		if part and part ~= "" then
			table.insert(out, part)
		end
	end
	return table.concat(out, " · ")
end

-- The player with the most credited finishing hits; ties go to the earlier name.
function WaveReport.top(kills)
	local topName, top = nil, 0
	for name, count in kills or {} do
		if count > top or (count == top and topName and name < topName) then
			topName, top = name, count
		end
	end
	return topName, top
end
-- "Top Watch: Laredo (7 repelled)". Empty when no kill is credited, so the card
-- never names someone for work the crew's sentries or watch did.
function WaveReport.standout(kills, scope)
	local name, count = WaveReport.top(kills)
	if not name then
		return ""
	end
	return string.format("Top Watch%s: %s (%d repelled)", if scope then " " .. scope else "", name, count)
end

-- input: wave, cleared, hull{before,after}, scrap{before,after}, caps{before,after},
-- gates, hands{posts,total}, charter, pacts{names}, kills{[name]=count}, nextUpgrade
function WaveReport.build(input)
	local hull, scrap, caps = input.hull or {}, input.scrap or {}, input.caps or {}
	local hands = input.hands or {}
	local earned = math.max(0, num(scrap.after) - num(scrap.before))
	local capsEarned = math.max(0, num(caps.after) - num(caps.before))
	local workforce = ""
	if num(hands.posts) > 0 then
		workforce = string.format("Posts %d/%d", num(hands.posts), math.max(num(hands.total), num(hands.posts)))
	end
	local pacts = input.pacts or {}
	local doctrine = join({
		if input.charter then "Charter: " .. input.charter else nil,
		if #pacts > 0 then "Pacts: " .. table.concat(pacts, ", ") else nil,
	})
	local wave = num(input.wave)
	local payoff
	if wave == 1 and input.cleared then
		payoff = {
			string.format("FIRST WATCH HELD   /   Hull %d%%", num(hull.after)),
			string.format("Gained  +%d scrap  /  +%d Caps", earned, capsEarned),
			"Unlocked  Wave 2 at the Pump",
			if input.needsScrap then "Next  Salvage a crate for your first shift."
				else "Next  Open the desk to plan a shipment.",
		}
	end
	return {
		firstWatch = payoff,
		wave = wave,
		cleared = input.cleared == true,
		hullBefore = num(hull.before),
		hullAfter = num(hull.after),
		gatesStanding = math.clamp(num(input.gates), 0, 4),
		scrapEarned = earned,
		capsEarned = capsEarned,
		workforceYieldText = workforce,
		doctrineText = doctrine,
		standoutText = WaveReport.standout(input.kills),
		nextThreatText = input.threat or "",
		voiceText = input.voice or "",
		nextUpgradeText = input.nextUpgrade or "",
	}
end

-- Title and body lines for the card. Every line is capped for a small panel.
function WaveReport.lines(report)
	local title = if report.cleared
		then string.format("WAVE %d HELD", report.wave)
		else string.format("GAME OVER / WAVE %d", report.wave)
	local hull = string.format("Hull %d%% → %d%%  /  Gates %d/4", report.hullBefore, report.hullAfter, report.gatesStanding)
	local take = join({
		string.format("+%d scrap", report.scrapEarned),
		if report.capsEarned > 0 then string.format("+%d Caps", report.capsEarned) else nil,
		report.workforceYieldText,
	})
	local lines = { title, hull, take }
	for _, extra in { report.standoutText, report.doctrineText, report.nextThreatText, report.nextUpgradeText } do
		if extra ~= "" then
			table.insert(lines, if #extra > 70 then string.sub(extra, 1, 69) .. "…" else extra)
		end
	end
	-- The voice line is a full sentence, so it keeps its own row and length.
	if report.voiceText and report.voiceText ~= "" then
		table.insert(lines, report.voiceText)
	end
	return lines
end

WaveReport.fade = 8.5

return WaveReport
