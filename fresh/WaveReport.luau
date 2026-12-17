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
	local topName, top = nil, 0
	for name, count in input.kills or {} do
		if count > top or (count == top and topName and name < topName) then
			topName, top = name, count
		end
	end
	local wave = num(input.wave)
	return {
		wave = wave,
		cleared = input.cleared == true,
		hullBefore = num(hull.before),
		hullAfter = num(hull.after),
		gatesStanding = math.clamp(num(input.gates), 0, 4),
		scrapEarned = earned,
		capsEarned = capsEarned,
		workforceYieldText = workforce,
		doctrineText = doctrine,
		standoutText = if topName then string.format("Top Watch: %s (%d repelled)", topName, top) else "",
		nextThreatText = input.threat or "",
		voiceText = input.voice or "",
		nextUpgradeText = input.nextUpgrade or "",
	}
end

-- Title and body lines for the card. Every line is capped for a small panel.
function WaveReport.lines(report)
	local title = if report.cleared
		then string.format("WAVE %d HELD", report.wave)
		else string.format("YARD BREACHED / WAVE %d", report.wave)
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
