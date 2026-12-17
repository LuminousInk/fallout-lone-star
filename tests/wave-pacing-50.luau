-- Wave 1-50 escalation, Endless Watch, boss milestones, dispatch payloads,
-- breach recovery and the wave 50 resolution. Pure rules plus the real
-- CampCheckpoint recovery path. STR1 and the nine slots stay as they were.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local Round = require("../fresh/Round")
local Horde = require("../fresh/Horde")
local Approach = require("../fresh/Approach")
local Pacing = require("../fresh/Pacing")
local WaveReport = require("../fresh/WaveReport")
local Breach = require("../fresh/Breach")
local Resolution = require("../fresh/Resolution")
local NextStep = require("../fresh/NextStep")

-- Budget: the old ramp through wave 9, monotonic growth after, bounded forever.
for party = 1, 4 do
	local last = 0
	for wave = 1, 120 do
		local size = Pacing.budget(wave, party)
		assert(size >= last, string.format("budget fell at wave %d party %d", wave, party))
		assert(size <= 26 and size >= 3, "budget bounds")
		if wave < 10 then
			assert(size == math.min(12, 2 + party + math.floor(wave / 2)), "onboarding ramp changed")
		end
		last = size
	end
end
local table4 = {}
for _, wave in { 1, 12, 18, 25, 30, 40, 50, 60 } do
	table4[wave] = { Pacing.budget(wave, 1), Pacing.budget(wave, 4) }
	assert(table4[wave][1] <= table4[wave][2], "solo never larger than a full crew")
end
assert(table4[1][2] == 4 + 2 and table4[12][2] == 11 and table4[25][2] == 16 and table4[50][2] == 22, "tier sizes")
assert(table4[30][2] > table4[25][2] and table4[40][2] > table4[30][2] and table4[60][2] > table4[50][2], "challenge grows")
-- Round keeps its tested default; size is opt-in and never saved.
local plain, sized = Round.new(), Round.new()
plain.wave, sized.wave = 19, 19
assert(Round.begin(plain, 4) and plain.remaining == 12, "legacy cap")
assert(Round.begin(sized, 4, 15) and sized.remaining == 15 and sized.wave == 20, "sized wave")
assert(Round.save(sized) == "STR1-0-19-0-100", "unfinished wave not saved")
local paced = Pacing.wrap(Round)
local viaPace = Round.new()
viaPace.wave = 49
assert(paced.begin(viaPace, 4) and viaPace.remaining == Pacing.budget(50, 4) and paced.cover == Round.cover, "paced wrapper")

-- Roster: every wave plans exactly its budget with valid lanes and a bounded field.
local maxActive = 0
for party = 1, 4 do
	for wave = 1, 120 do
		local total = Pacing.budget(wave, party)
		local roster = Horde.plan(Approach, wave, party, total)
		assert(#roster == total, "roster size")
		local bosses = 0
		for _, unit in roster do
			assert(unit.offset and math.abs(unit.offset) <= 6, "lane offset")
			assert(unit.distance <= unit.lane.range + 15, "lane distance")
			if unit.clan == "Boss" or unit.role == "Colossus" then
				bosses += 1
			end
		end
		assert(bosses == (if wave % 5 == 0 then 1 else 0), "boss cadence at wave " .. wave)
		-- Replay the pump: spawn only while under the cap, retire at arrival.
		local queue, live, clock, spawned, peak = table.clone(roster), {}, 0, 0, 0
		while #queue > 0 or #live > 0 do
			clock += 0.25
			for i = #live, 1, -1 do
				if live[i] <= clock then
					table.remove(live, i)
				end
			end
			while queue[1] and queue[1].at <= clock and #live < Pacing.maxActive do
				local unit = table.remove(queue, 1)
				table.insert(live, clock + (unit.distance - Approach.breach) / unit.speed)
				spawned += 1
			end
			peak = math.max(peak, #live)
			assert(clock < 400, "queue stalled")
		end
		assert(spawned == total and peak <= Pacing.maxActive, "active cap")
		maxActive = math.max(maxActive, peak)
	end
end
assert(maxActive == Pacing.maxActive, "the cap is actually reached")

-- Toughness: forgiving early, party scaled from wave 10, 5% per Endless wave.
assert(Pacing.toughness(2, 9, 4) == 2 and Pacing.toughness(2, 1, 1) == 2, "early waves untouched")
assert(Pacing.toughness(8, 20, 1) == 8 and Pacing.toughness(8, 20, 4) == 12, "party scaling")
assert(Pacing.toughness(10, 60, 1) == 15 and Pacing.toughness(10, 100, 1) == 35, "endless toughness")
for party = 1, 4 do
	local last = 0
	for wave = 10, 120 do
		local hp = Pacing.toughness(10, wave, party)
		assert(hp >= last, "toughness never falls")
		last = hp
	end
end

-- Milestones: Scrapjaw 30, Bullhorn 50, mini-boss every fifth, rematch every tenth after 50.
assert(Pacing.milestone(30) == "Scrapjaw" and Pacing.milestone(50) == "Bullhorn", "boss waves")
assert(Pacing.milestone(35) == "Colossus" and Pacing.milestone(55) == "Colossus", "mini-boss")
assert(Pacing.milestone(60) == "Rematch" and Pacing.milestone(61) == nil, "rematch")
local thirty = Horde.plan(Approach, 30, 4, Pacing.budget(30, 4))
local fifty = Horde.plan(Approach, 50, 4, Pacing.budget(50, 4))
local function has(roster, role)
	for _, unit in roster do
		if unit.role == role then
			return true
		end
	end
	return false
end
assert(has(thirty, "Scrapjaw") and has(fifty, "Bullhorn") and not has(fifty, "Scrapjaw"), "boss rosters")
local sixty = Horde.plan(Approach, 60, 4, Pacing.budget(60, 4))
local fifty5 = Horde.plan(Approach, 55, 4, Pacing.budget(55, 4))
assert(Horde.rematch(sixty, 60) and has(sixty, "Scrapjaw") and not has(sixty, "Colossus"), "rematch swaps the chief")
assert(not Horde.rematch(fifty5, 55) and has(fifty5, "Colossus"), "no rematch off the tenth")
assert(not Horde.rematch(thirty, 30), "no rematch before fifty")
local reserve = Horde.plan(Approach, 50, 4, 12)
assert(#reserve == 12, "tested wave 50 roster size")

-- Forewarning strings at waves 28, 29, 48, 49 (cleared wave -> next dispatch).
assert(Pacing.threat(28) == "NEXT: Wave 29 Heavy Column (Scrapjaw in 2 waves)", Pacing.threat(28))
assert(Pacing.threat(29) == "NEXT: Wave 30 Scrapjaw. Heavy plate at the gate.", Pacing.threat(29))
assert(Pacing.threat(48) == "NEXT: Wave 49 Iron Column (Bullhorn in 2 waves)", Pacing.threat(48))
assert(Pacing.threat(49) == "NEXT: Wave 50 Bullhorn. Hold the main line.", Pacing.threat(49))
assert(Pacing.threat(26) ~= nil and Pacing.threat(10) == nil and Pacing.threat(59) ~= nil, "threat coverage")

-- Dispatch payload math and nil safety.
local report = WaveReport.build({
	wave = 12,
	cleared = true,
	hull = { before = 80, after = 64 },
	scrap = { before = 10, after = 24 },
	caps = { before = 5, after = 17 },
	gates = 3,
	hands = { posts = 4, total = 6 },
	charter = "Soldiers",
	pacts = { "Wire Law" },
	kills = { Laredo = 7, Odessa = 3 },
	threat = Pacing.threat(12),
	nextUpgrade = "Next: EAST GATE (3 scrap).",
})
assert(report.hullBefore == 80 and report.hullAfter == 64 and report.gatesStanding == 3, "hull and gates")
assert(report.scrapEarned == 14 and report.capsEarned == 12, "earned deltas")
assert(report.workforceYieldText == "Posts 4/6" and report.doctrineText == "Charter: Soldiers · Pacts: Wire Law", "workforce and doctrine")
assert(report.standoutText == "Top Watch: Laredo (7 repelled)", report.standoutText)
local empty = WaveReport.build({ wave = 3 })
assert(empty.workforceYieldText == "" and empty.doctrineText == "" and empty.standoutText == "" and empty.scrapEarned == 0, "no workforce or pacts")
local lines = WaveReport.lines(empty)
assert(lines[1] == "YARD BREACHED / WAVE 3" and #lines == 3, "breach title")
local backward = WaveReport.build({ wave = 4, cleared = true, scrap = { before = 9, after = 2 } })
assert(backward.scrapEarned == 0, "spent scrap is not a loss")
assert(WaveReport.fade == 8.5, "fade time")
-- Standout names only credited finishers; ties go to the earlier name.
assert(WaveReport.standout({}) == "" and WaveReport.standout(nil) == "", "no credited kills, no standout")
assert(WaveReport.standout({ Odessa = 4, Laredo = 4 }) == "Top Watch: Laredo (4 repelled)", "deterministic tie")
assert(WaveReport.standout({ Marta = 41, Bea = 2 }, "this server") == "Top Watch this server: Marta (41 repelled)", "scoped standout")
local topName, topCount = WaveReport.top({ A = 1 })
assert(topName == "A" and topCount == 1, "single finisher")
for _, line in WaveReport.lines(report) do
	assert(#line <= 90, "dispatch line length")
end

-- First Watch beats and the advisor.
assert(NextStep.beat({ wave = 0, scrap = 0, gates = 0 }) == 2 and NextStep.beat({ wave = 0, scrap = 3, gates = 0 }) == 3, "beats 2-3")
assert(NextStep.beat({ wave = 0, scrap = 0, gates = 1 }) == 4, "beat 4")
assert(NextStep.beat({ wave = 1, gates = 1 }) == 5 and NextStep.beat({ wave = 1, gates = 1, workers = 1, shift = 5 }) == nil, "beat 5 and spend")
assert(NextStep.beat({ wave = 2, gates = 0 }) == nil and NextStep.beat({ wave = 7 }) == nil, "restored mid-game camp collapses")
assert(NextStep.line(3) == "3/5 · Hang your first gate at Workshop (3 Scrap)", "beat text")
local kind, text = NextStep.recommend({ scrap = 1, gates = 0 })
assert(kind == "scrap" and text:find("Short 2 scrap"), text)
assert(NextStep.recommend({ scrap = 5, gates = 0 }) == "gate", "first gate")
assert(NextStep.recommend({ scrap = 9, gates = 2, hull = 40 }) == "repair", "repair before more fences")
assert(NextStep.recommend({ scrap = 9, gates = 2, hull = 90, population = 3, workers = 1 }) == "hand", "idle settler")
assert(select(2, NextStep.recommend({ scrap = 9, gates = 2, hull = 90 })) == "Next: WEST GATE (3 scrap).", "next gate")
kind, text = NextStep.recommend({ scrap = 0, gates = 4, hull = 100, caps = 6, nextCost = 20, nextName = "Fleet kit" })
assert(kind == "caps" and text == "Fleet kit: short 14 Caps.", text)
assert(NextStep.recommend({ gates = 4, hull = 100, wave = 3 }) == "wave", "pump")
assert(NextStep.recommend({ remaining = 4, gates = 0 }) == "defend", "mid-wave advice")

-- Breach flow: pending, host-only choice, Retry needs a checkpoint, idle fallback.
local now = 0
local flow = Breach.new(function()
	return now
end)
assert(not flow.pending() and not flow.choose("retry", true), "idle")
flow.open(7, true)
assert(flow.pending() and flow.wave() == 7, "opened")
assert(not flow.choose("retry", false) and flow.pending(), "guest choice ignored")
assert(not flow.choose("nonsense", true) and flow.pending(), "forged choice")
assert(flow.choose("retry", true) == "retry" and not flow.pending(), "host retry")
flow.open(7, false)
assert(not flow.choose("retry", true) and flow.choose("rebuild", true) == "rebuild", "rebuild when no checkpoint")
flow.open(9, true)
flow.hostLeft()
now = 19
assert(flow.tick() == nil and flow.pending(), "timer not yet")
now = 20
assert(flow.tick() == "retry" and not flow.pending(), "auto retry after the host leaves")
flow.open(9, false)
flow.hostLeft()
now = 41
assert(flow.tick() == "rebuild", "auto rebuild without a checkpoint")
flow.open(9, true)
flow.hostLeft()
flow.hostBack()
now = 100
assert(flow.tick() == nil, "host returned")
local lifted = Breach.lift({ hull = 10, scrap = 0 })
assert(lifted.hull == 60 and lifted.scrap == 3, "emergency floor")
assert(Breach.lift({ hull = 85, scrap = 40 }).hull == 85, "floor never lowers")
assert(Breach.canRegroup(300, false) and not Breach.canRegroup(219, false) and not Breach.canRegroup(500, true), "regroup rules")

-- Real CampCheckpoint: breach, host retry with floor, then rebuild.
local checkpointNow = 0
local env = {
	script = { Parent = { Round = Round } },
	require = function(module)
		return module
	end,
	os = {
		clock = function()
			return checkpointNow
		end,
	},
	task = { delay = function() end },
}
local install = luau.load(fs.readFile("fresh/CampCheckpoint.luau"), { environment = env })()
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
		end,
	}
end
local remote = { OnServerEvent = signal(), sent = {} }
function remote:FireClient(player, message, value)
	table.insert(self.sent, { player = player, message = message, code = value })
end
local players = { PlayerRemoving = signal() }
local function actor()
	return { Character = {} }
end
local state = Round.new()
local refreshes, blocked = 0, true
local saveBox, restoreBox = {}, {}
local function prompt(target, _, _, fn)
	target.use = fn
end
local join, saveWave, protect, capture, recover, host = install(players, state, remote, prompt, saveBox, restoreBox, function()
	refreshes += 1
end, nil, nil, function()
	return if blocked then "Yard breached. Choose Retry or Rebuild first." else nil
end)
local a, b = actor(), actor()
join(a)
join(b)
assert(host() == a, "host is first to join")
local function overrun(wave, fences, hull, scrap)
	state.scrap, state.wave, state.barricades, state.hull, state.remaining = scrap, wave, fences, hull, 0
	state.fenceMask = nil
	local slate = capture()
	assert(Round.begin(state, 2), "wave starts")
	protect(slate)
	-- The crew is overrun: Round resets everything except the scrap in the bank.
	state.hull, state.remaining, state.wave, state.barricades = 0, 0, 0, 0
	state.hull = 100
	return slate
end
-- Retry restores the pre-wave camp (wave, gates, hull, scrap) through the host path.
assert(overrun(2, 2, 90, 20) == "STR1-20-2-2-90")
local reloaded = recover(Breach.lift)
assert(reloaded and state.wave == 2 and state.barricades == 2 and state.hull == 90 and state.scrap == 20 and refreshes >= 1, "retry restored wave, gates and hull")
assert(not recover(Breach.lift), "backup is spent after a retry")
-- A badly hurt checkpoint is lifted to the 60 hull and 3 scrap floor.
overrun(4, 3, 12, 0)
assert(recover(Breach.lift) and state.hull == 60 and state.scrap == 3 and state.wave == 4 and state.barricades == 3, "emergency floor")
-- Rebuild is the plain Round reset and never touches the backup: wave zero, gates gone.
overrun(5, 1, 80, 6)
assert(state.wave == 0 and state.barricades == 0 and state.hull == 100, "rebuild from wave one")
-- No checkpoint, nothing to retry.
local _, _, protectB, _, recoverB = install({ PlayerRemoving = signal() }, Round.new(), remote, function() end, {}, {}, function() end)
assert(not recoverB(Breach.lift) and protectB, "retry without a checkpoint")
-- Codes stay locked while the yard waits: the gate message reaches the host.
assert(host() == a and blocked, "host is still the host")
saveBox.use(a)
local last = remote.sent[#remote.sent]
assert(last.message == "Yard breached. Choose Retry or Rebuild first." and last.code == nil, "save blocked while breached")
restoreBox.use(a)
assert(remote.sent[#remote.sent].message:find("Retry or Rebuild") and remote.sent[#remote.sent].code == nil, "restore box blocked")
blocked = false
saveBox.use(a)
assert(remote.sent[#remote.sent].code == Round.save(state), "codes return once the choice is made")

-- Wave 50 resolution, inference from any loaded save and Endless Watch.
assert(not Resolution.held(49, 0) and not Resolution.held(50, 4) and Resolution.held(50, 0) and Resolution.held(73, 0), "held rule")
local loaded = assert(Round.load("STR1-31-50-4-77"), "wave 50 save loads")
assert(Resolution.held(loaded.wave, loaded.remaining) and Round.save(loaded) == "STR1-31-50-4-77", "inferred without a schema change")
local endless = Round.new()
endless.wave = 50
assert(Round.begin(endless, 4, Pacing.budget(51, 4)) and endless.wave == 51 and Resolution.pump(50) == "Start Endless Wave 51", "endless start")
assert(Round.save(endless) == "STR1-0-50-0-100", "mid-wave endless save keeps the cleared count")
assert(Resolution.banner(57) == "ENDLESS WATCH · WAVE 57", "late joiner banner")
assert(Resolution.endless(50) and not Resolution.endless(49), "endless flag")
local lines2 = Resolution.epilogue("Traders", { "Wire Law", "Gauze Sisters" })
assert(#lines2 == 3 and lines2[1]:find("roundhouse lamps") and lines2[3]:find("Wire Law, Gauze Sisters"), "epilogue")
assert(Resolution.epilogue(nil, nil)[3]:find("No faction paper"), "epilogue without pacts")
local tally = Resolution.tally({ wave = 50, checkpoints = 1, gates = 9, workers = 3, goods = 120, charter = "Settlers", pacts = {} })
assert(tally.gates == 4 and Resolution.summary(tally) == "50 waves held · 1 checkpoints used · 4/4 gates · 3 hands · 120 goods", Resolution.summary(tally))
assert(Resolution.scrapjaw.scrap == 12 and Resolution.scrapjaw.caps == 35 and Resolution.buff.payout == 0.15 and Resolution.buff.armor == 1, "milestone constants")
-- Regroup is once per player per recovery, not once forever.
local ledger = Breach.ledger()
local walker, other = {}, {}
ledger.open()
assert(ledger.claim(walker) and not ledger.claim(walker) and ledger.claim(other), "one regroup per recovery")
ledger.open()
assert(ledger.claim(walker) and not ledger.claim(walker), "a new recovery grants a new regroup")
-- The resolution card re-arms below fifty and the victory code is rate limited.
assert(Resolution.sent(true, 49) == nil and Resolution.sent(true, 0) == nil, "restore below fifty re-arms")
assert(Resolution.sent(true, 50) == true and Resolution.sent(true, 62) == true and Resolution.sent(nil, 50) == nil, "wave fifty and later keep the flag")
local clockNow = 0
local allow = Resolution.limiter(function()
	return clockNow
end, Resolution.codeCooldown)
local hostKey, guestKey = {}, {}
assert(allow(hostKey) and not allow(hostKey) and allow(guestKey), "cooldown per player")
clockNow = Resolution.codeCooldown - 0.1
assert(not allow(hostKey), "still cooling")
clockNow = Resolution.codeCooldown
assert(allow(hostKey), "cooldown ends")
assert(not Resolution.held(49, 0) and not Resolution.held(50, 2), "code needs a held wave fifty")
-- Save compatibility for the largest legal wave counter.
local huge = Round.new()
huge.wave = 99999
assert(Round.load(Round.save(huge)).wave == 99999, "STR1 round trip at the cap")
print("PASS pacing 1-120 for 4 crews, 14-rig cap, bosses, Endless Watch, dispatches, recovery and resolution")
