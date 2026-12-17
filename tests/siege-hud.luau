-- Run the actual LocalScript on a controlled clock with independently arriving attributes.
local rb = require("@lune/roblox")
local env = table.clone(rb)
local function signal()
	local s = {}
	function s:Connect(fn)
		s.fire = fn
		return {
			Disconnect = function()
				s.fire = nil
			end,
		}
	end
	s.Once = s.Connect
	return s
end
local depot = { Destroying = signal() }
local panel = { Visible = false }
local gui =
	{ CountyMap = {
		FindFirstChildOfClass = function()
			return panel
		end,
	}, Checkpoints = { Enabled = false } }
function gui:WaitForChild()
	return depot
end
function gui:FindFirstChild(k)
	return self[k]
end
local camp = {
	ChildAdded = signal(),
	ChildRemoved = signal(),
	remaining = 3,
	East = 2,
	EastETA = 33,
	EastActive = 1,
	South = 1,
	SouthETA = 48,
	SouthActive = 0,
}
local signals = {}
function camp:GetAttribute(k)
	return self[k]
end
function camp:GetAttributeChangedSignal(k)
	signals[k] = signal()
	return signals[k]
end
function camp:GetChildren()
	return {}
end
env.workspace = {
	WaitForChild = function()
		return camp
	end,
}
local character = {}
local ledger = { GetAttribute = camp.GetAttribute }
env.game = {
	GetService = function(_, service)
		if service == "ReplicatedStorage" then
			return {
				FindFirstChild = function(_, key)
					return if key == "CampLedger" then ledger else nil
				end,
			}
		end
		return { LocalPlayer = {
			Character = character,
			WaitForChild = function()
				return gui
			end,
		} }
	end,
}
local boards = {}
env.Instance = {
	new = function()
		local obj = {
			Destroy = function(self)
				self.removed = true
			end,
		}
		return setmetatable(obj, {
			__newindex = function(t, k, v)
				if k == "Parent" and t.Name then
					v[t.Name] = t
					boards[t.Name] = t
				end
				rawset(t, k, v)
			end,
		})
	end,
}
local now = 0
env.os = {
	clock = function()
		return now
	end,
}
local thread
env.task = {
	defer = function(fn)
		thread = coroutine.create(fn)
	end,
	wait = coroutine.yield,
}
local function step(seconds)
	now += seconds
	local ok, err = coroutine.resume(thread)
	assert(ok, tostring(err))
end
local position = rb.Vector3.zero
function character:GetPivot()
	return rb.CFrame.new(position)
end
require("@lune/luau").load(require("@lune/fs").readFile("cab/Siege.client.luau"), { environment = env })()
step(0)
assert(coroutine.status(thread) == "dead", "incomplete replication should sleep")
camp.hull = 100
signals.hull.fire()
step(0)
camp.wave = 50
signals.wave.fire()
step(0)
local bar = boards.SiegeAlert
assert(bar.Visible and bar.Text:find("IRONHIDES"), "late join")
local function add(x, role)
	local actor = { Name = "Mutant", Approach = "East", Role = role, Vitality = 4, GetAttribute = camp.GetAttribute }
	function actor:IsA()
		return true
	end
	function actor:FindFirstChildWhichIsA()
		return self
	end
	function actor:GetPivot()
		return rb.CFrame.new(x, 0, 0)
	end
	camp.ChildAdded.fire(actor)
	return actor
end
local far = add(315, "Brute")
local near = add(200, "Runner")
step(2.1)
local marker = boards.Front_East
assert(marker.Adornee == near and not marker.ResetOnSpawn and marker.Readout.Text:find("RUNNER"), "wrong front")
assert(bar.Text:find("due 48s"), "queued pack")
ledger.watchLane = 3
camp.West, camp.WestETA, camp.WestActive = 2, 6, 1
step(0.25)
assert(bar.Text:find("WATCH EAST") and marker.Readout.Text:find("WATCH EAST"), "watch not shown")
assert(bar.Text:find("WEST x2 !6s") and bar.Text:find("due 48s") and #bar.Text <= 60, "priority hid urgent lane")
ledger.watchLane = 2
step(0.25)
assert(bar.Text:find("WATCH SOUTH") and not marker.Readout.Text:find("WATCH"), "watch did not move")
ledger.watchLane = 0
camp.West = 0
step(0.25)
assert(not bar.Text:find("WATCH"), "nearest retained watch")
camp.ChildRemoved.fire(near)
step(0.25)
assert(marker.Adornee == far and marker.Readout.Text:find("BRUTE"), "stale front")
panel.Visible = true
step(0.25)
assert(not bar.Visible and not marker.Enabled, "map overlap")
panel.Visible = false
gui.Checkpoints.Enabled = true
step(0.25)
assert(not bar.Visible, "checkpoint overlap")
gui.Checkpoints.Enabled = false
camp.Horn = "Tank Rats"
step(0.25)
assert(bar.Text:find("TANK RATS"), "boss horn")
camp.LastReserveSave = 2
camp.WaveDamage = 54
camp.LastBreach, camp.LastBreachDamage = "South", 54
camp.hull = 46
ledger.patchSeconds, ledger.patchReady = 5, 4
step(0.25)
assert(bar.Text:find("No. 6 saved 2", 1, true), "missing reserve credit")
assert(bar.Text:find("SOUTH BREACH") and bar.Text:find("Patch +4 in 5s", 1, true), "breach and patch")
ledger.patchSeconds, ledger.patchReady = 4, 2
step(0.25)
assert(bar.Text:find("Patch +2 in 4s", 1, true), "stale repair during breach")
ledger.patchSeconds = 3
step(2)
assert(bar.Text:find("due 48s"), "repair displaced incoming lane")
ledger.patchSeconds, ledger.patchReady = 0, 0
step(0.25)
assert(not bar.Text:find("Patch"), "stale patch")
camp.WaveDamage, camp.LastBreach, camp.LastBreachDamage = 93, "East", 15
step(0.25)
assert(not bar.Text:find("No. 6 saved", 1, true), "merged hits misattributed")
assert(bar.Text:find("^BREACH") and bar.Text:find("-39 hull", 1, true), "multiple breaches blamed on East")
camp.remaining = 0
camp.hull = 7
step(0.25)
assert(bar.Text:find("Workshop patch") and not marker.Enabled, "recovery hint")
position = rb.Vector3.new(-4608, 10, 2960)
camp.remaining = 1
step(0.25)
assert(bar.Text:find("Open map to defend Boneyard"), "Webb missed return cue")
camp.remaining = 0
camp.hull = 100
camp.wave = 0
step(0.25)
assert(bar.Text:find("GAME OVER") and bar.Text:find("No retry") and not bar.Text:find("restore") and not marker.Enabled, "loss")
step(5)
assert(coroutine.status(thread) == "dead" and not bar.Visible, "idle refresh")
depot.Destroying.fire()
assert(marker.removed and not signals.hull.fire and not camp.ChildAdded.fire, "cleanup")
print("PASS late replication, gate leads, queued packs, horn, map, Webb detour alert, defeat and cleanup")
