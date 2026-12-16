-- Exercise the shipped client with an incoming host message and button presses.
local env = table.clone(require("@lune/roblox"))
local fs = require("@lune/fs")
local function signal()
	return {
		Connect = function(self, callback)
			self.fire = callback
		end,
	}
end
local submitted = {}
local remote = {
	OnClientEvent = signal(),
	FireServer = function(_, code)
		table.insert(submitted, code)
	end,
}
local parent = {
	WaitForChild = function(_, name)
		return if name == "DepotCheckpoint" then remote else {}
	end,
}
env.game = {
	GetService = function(_, name)
		return if name == "Players" then { LocalPlayer = parent } else parent
	end,
}
local buttons = {}
local field, panel
local focuses = 0
env.Instance = {
	new = function(kind)
		local obj = { Activated = signal() }
		if kind == "ScreenGui" then
			panel = obj
		elseif kind == "TextButton" then
			table.insert(buttons, obj)
		elseif kind == "TextBox" then
			field = obj
			function obj:CaptureFocus()
				focuses += 1
			end
		end
		return obj
	end,
}
require("@lune/luau").load(fs.readFile("cab/Checkpoint.client.luau"), { environment = env })()
local close, restore, swap = table.unpack(buttons)
local open = remote.OnClientEvent.fire
local latest, backup = "STR1-3-1-0-90", "STR1-10-49-4-62"
open("Restore", latest, true, backup)
assert(panel.Enabled and restore.Visible and swap.Visible and swap.Text:find("49"), "missing alternate checkpoint")
assert(field.Text == latest and focuses == 0, "mobile keyboard covers buttons")
assert(swap.Position.Y.Offset + swap.Size.Y.Offset < restore.Position.Y.Offset, "buttons overlap")
swap.Activated.fire()
assert(field.Text == backup and swap.Text:find("Wave 1$") and #submitted == 0, "selection applied without confirmation")
field.Text = "manual edit"
swap.Activated.fire()
assert(field.Text == latest, "cannot go back to latest after editing")
swap.Activated.fire()
restore.Activated.fire()
assert(#submitted == 1 and submitted[1] == backup, "wrong restore request")
open("Camp restored")
assert(not swap.Visible and not restore.Visible and not field.Visible, "stale recovery buttons")
close.Activated.fire()
assert(not panel.Enabled, "dialog stuck")
open("Copy this code", latest, false)
assert(not swap.Visible and not restore.Visible and field.Text == latest and focuses == 1, "copy flow changed")
open("Restore", latest, true)
assert(restore.Visible and not swap.Visible and field.SelectionStart == 1 and focuses == 2, "single checkpoint changed")
print("PASS choose pre-loss or latest, confirm, dismiss and return to normal copy and restore")

local e = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local r = require("../fresh/Round")
local town, run = e.new(), r.new()
local codec = e.codec(town, r)
run.wave = 7
e.clear(town, 4)
local buyer = codec.save(run)
e.beginJob(town, 5)
run.wave = 26
local midway = codec.save(run)
open("Restore", buyer, true, midway)
assert(swap.Text:find("Wave 26$") and field.Text == buyer, "missing pending job checkpoint")
swap.Activated.fire()
assert(swap.Text:find("Wave 7$") and field.Text == midway, "mixed-format switch")
restore.Activated.fire()
assert(submitted[#submitted] == midway, "pending handoff dropped")
print("PASS switching between STR2 buyer and STR3 unfinished relay")

town.caps = 10
assert(e.buyLocal(town, 2), "Wattz stock")
run.wave = 27
local shop = codec.save(run)
open("Restore", midway, true, shop)
assert(swap.Text:find("Wave 27$") and field.Text == midway, "missing shop save")
swap.Activated.fire()
restore.Activated.fire()
assert(submitted[#submitted] == shop, "counter state dropped")
print("PASS STR5 counter backup with unfinished job")

-- Verify each version as both latest and pre-loss, including an active siege.
local states = { latest, buyer, midway }
local trusted = e.new()
e.clear(trusted, 4)
trusted.goods = 1
run.wave = 24
assert(e.relations(trusted, run, 4, true), "trust fixture")
states[4] = e.codec(trusted, r).save(run)
states[5] = shop
town.goods = 1
run.scrap = 10
assert(e.relations(town, run, 4, true), "reputation fixture")
assert(e.work(town, run, "housing", 5), "custom plot")
run.wave, run.remaining = 32, 3
states[6] = codec.save(run)
run.wave, run.remaining = 33, 0
assert(e.work(town, run, "locker", 13) and e.work(town, run, "deposit"), "reserve fixture")
states[7] = codec.save(run)
e.clear(town, 3)
assert(e.allocateDressings(town, 2), "ward fixture")
run.wave = 34
states[8] = codec.save(run)
assert(e.allocateWattz(town, 2), "Wattz orders fixture")
run.wave = 35
states[9] = codec.save(run)
e.clear(town, 1)
assert(e.allocateWebb(town, 1), "Webb rescue fixture")
run.wave = 36
states[10] = codec.save(run)
e.clear(town, 2)
assert(e.allocatePhantom(town, 2), "Phantom relay fixture")
run.wave = 37
states[11] = codec.save(run)
e.clear(town, 5)
assert(e.beginJob(town, 6), "unrelated job in progress")
assert(e.allocatePerdido(town, 1), "Perdido feed fixture")
run.wave = 38
states[12] = codec.save(run)
e.clear(town, 6)
assert(e.beginJob(town, 7), "pending Sinkhole")
assert(e.allocateLoop(town, 2), "Last Exit race fixture")
run.wave = 39
states[13] = codec.save(run)
e.clear(town, 7)
assert(e.allocateSinkhole(town, 1), "Sinkhole contract fixture")
run.wave = 40
states[14] = codec.save(run)
run.wave = 41
assert(town.population == 3, "roster fixture count")
town.roster = 0x321
states[15] = codec.save(run)
assert(states[15]:match("%-801$"), "resident order missing")
run.wave, run.barricades, run.fenceMask = 42, 2, 10
states[16] = codec.save(run)
assert(states[16]:match("%-801%-10$"), "fence layout missing after roster")
local waves = { 1, 7, 26, 24, 27, 31, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42 }
for version, code in states do
	assert(code:match("^STR(%d+)%-") == tostring(version), "wrong fixture version")
	local other = if version == 6 then 16 else 6
	open("Restore", code, true, states[other])
	assert(swap.Text:find("Wave " .. waves[other] .. "$"), "backup preview " .. version)
	swap.Activated.fire()
	assert(
		field.Text == states[other] and swap.Text:find("Wave " .. waves[version] .. "$"),
		"latest preview " .. version
	)
	swap.Activated.fire()
	restore.Activated.fire()
	assert(submitted[#submitted] == code, "picker changed code " .. version)
	local saved = codec.load(code)
	assert(saved and saved.wave == waves[version], "wave preview disagrees with codec")
	codec.restore(run, saved)
	assert(run.fenceMask == (if version == 16 then 10 else nil), "stale fence layout " .. version)
	assert(codec.save(run) == code, "mixed-version restore drift")
	if version == 13 then
		assert(e.jobStage(town, 7) == 2 and town.sinkholePlan == 0, "pending Last Fare")
	end
end
assert(
	e.layout(town) == 4112
		and town.dressingPlan == 2
		and town.webbPlan == 1
		and town.phantomPlan == 2
		and town.perdidoPlan == 1
		and town.wattzOrders == 3
		and town.reserve == 3
		and e.jobStage(town, 5) == 3
		and e.jobStage(town, 6) == 3
		and town.loopPlan == 2
		and e.jobStage(town, 7) == 3
		and town.sinkholePlan == 1
		and town.rapport ~= 0
		and town.sold ~= 0
		and town.roster == 0x321,
	"STR16 lost prior fields"
)
print("PASS STR1-STR16 latest and backup waves, interrupted siege and restored plot, shop, trust, job, roster and fences")
